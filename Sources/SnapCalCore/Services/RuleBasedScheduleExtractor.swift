import Foundation

public enum RuleBasedScheduleExtractor {
    public static func extractEvents(from ocrText: String, targetPerson: String) -> [ExtractedEvent] {
        let lines = ocrText
            .components(separatedBy: .newlines)
            .compactMap(DateParsing.trimmedOrNil)

        let normalizedTarget = targetPerson.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var monthContext: (month: Int, year: Int)?
        var currentDay: Int?
        var seen = Set<ExtractedEvent>()
        var events: [ExtractedEvent] = []

        for line in lines {
            if let monthYear = DateParsing.monthYear(in: line) {
                monthContext = monthYear
                continue
            }

            if let day = DateParsing.dayNumber(in: line) {
                currentDay = day
                continue
            }

            guard isRelevant(line: line, targetPerson: normalizedTarget) else {
                continue
            }

            let times = DateParsing.allTimeTokens(in: line).compactMap(DateParsing.normalizedTimeString(_:))
            let date = currentDay.flatMap { day in
                monthContext.flatMap { DateParsing.isoDateString(month: $0.month, year: $0.year, day: day) }
            }

            let normalized = ExtractedEvent(
                title: inferredTitle(from: line),
                date: date,
                start_time: times.first,
                end_time: times.count > 1 ? times[1] : nil,
                is_all_day: date != nil && times.isEmpty,
                location: inferredLocation(from: line),
                notes: line
            ).normalized()

            guard seen.insert(normalized).inserted else { continue }
            events.append(normalized)
        }

        return events
    }

    private static func isRelevant(line: String, targetPerson: String) -> Bool {
        if targetPerson.isEmpty {
            return false
        }

        let lowered = line.lowercased()

        if matchesTargetPerson(targetPerson, in: line) || DateParsing.containsWord("me", in: lowered) {
            return true
        }

        if lineContainsClearlyDifferentPeopleOnly(line) {
            return false
        }

        return !DateParsing.allTimeTokens(in: line).isEmpty || lowered.contains("shift") || lowered.contains("work")
    }

    private static func matchesTargetPerson(_ targetPerson: String, in line: String) -> Bool {
        let tokens = targetPerson
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
            .filter { !$0.isEmpty }

        guard !tokens.isEmpty else {
            return false
        }

        return tokens.allSatisfy { token in
            DateParsing.containsWord(token, in: line)
        }
    }

    private static func lineContainsClearlyDifferentPeopleOnly(_ line: String) -> Bool {
        let candidatePortion: String

        if let separatorIndex = line.lastIndex(of: "-") {
            candidatePortion = String(line[line.index(after: separatorIndex)...])
        } else {
            candidatePortion = line
        }

        let pieces = candidatePortion
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard pieces.count >= 1 else {
            return false
        }

        let looksLikeNames = pieces.allSatisfy { piece in
            let tokens = piece.split(separator: " ")
            return !tokens.isEmpty && tokens.allSatisfy { token in
                token.first?.isUppercase == true || token.lowercased() == "me"
            }
        }

        return looksLikeNames
    }

    private static func inferredTitle(from line: String) -> String {
        let lowered = line.lowercased()

        if lowered.contains("meeting") {
            return "Meeting"
        }

        if lowered.contains("class") {
            return "Class"
        }

        if lowered.contains("appointment") {
            return "Appointment"
        }

        return "Work"
    }

    private static func inferredLocation(from line: String) -> String? {
        if let atRange = line.range(of: " at ", options: [.caseInsensitive]) {
            return DateParsing.trimmedOrNil(String(line[atRange.upperBound...]))
        }

        if let symbolRange = line.range(of: "@") {
            return DateParsing.trimmedOrNil(String(line[symbolRange.upperBound...]))
        }

        return nil
    }
}
