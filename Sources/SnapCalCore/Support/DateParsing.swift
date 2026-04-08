import Foundation

enum DateParsing {
    private static let monthMap: [String: Int] = [
        "january": 1, "jan": 1,
        "february": 2, "feb": 2,
        "march": 3, "mar": 3,
        "april": 4, "apr": 4,
        "may": 5,
        "june": 6, "jun": 6,
        "july": 7, "jul": 7,
        "august": 8, "aug": 8,
        "september": 9, "sep": 9, "sept": 9,
        "october": 10, "oct": 10,
        "november": 11, "nov": 11,
        "december": 12, "dec": 12
    ]

    static func trimmedOrNil(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func normalizedDateString(_ value: String?) -> String? {
        guard let value = trimmedOrNil(value) else { return nil }

        if let components = dateComponents(from: value) {
            return isoDateString(from: components)
        }

        return nil
    }

    static func normalizedTimeString(_ value: String?) -> String? {
        guard var value = trimmedOrNil(value) else { return nil }
        value = value.replacingOccurrences(of: " ", with: "")
        value = value.uppercased()

        if let match = value.firstMatch(of: /^(\d{1,2}):(\d{2})$/) {
            guard
                let hour = Int(match.1),
                let minute = Int(match.2),
                (0...23).contains(hour),
                (0...59).contains(minute)
            else {
                return nil
            }

            return String(format: "%02d:%02d", hour, minute)
        }

        if let match = value.firstMatch(of: /^(\d{1,2})(?::(\d{2}))?(AM|PM)$/) {
            guard
                let rawHour = Int(match.1),
                let minute = Int(match.2 ?? "0"),
                (1...12).contains(rawHour),
                (0...59).contains(minute)
            else {
                return nil
            }

            var hour = rawHour % 12
            if match.3 == "PM" {
                hour += 12
            }

            return String(format: "%02d:%02d", hour, minute)
        }

        return nil
    }

    static func dateComponents(from value: String?) -> DateComponents? {
        guard let value = trimmedOrNil(value) else { return nil }

        if let match = value.firstMatch(of: /^(\d{4})-(\d{2})-(\d{2})$/) {
            guard
                let year = Int(match.1),
                let month = Int(match.2),
                let day = Int(match.3)
            else {
                return nil
            }

            return DateComponents(year: year, month: month, day: day)
        }

        if let monthYear = monthYear(in: value),
           let day = firstMatch(in: value, pattern: #"\b(\d{1,2})\b"#).flatMap(Int.init) {
            return DateComponents(year: monthYear.year, month: monthYear.month, day: day)
        }

        return nil
    }

    static func timeComponents(from value: String?) -> DateComponents? {
        guard let normalized = normalizedTimeString(value) else { return nil }
        guard let match = normalized.firstMatch(of: /^(\d{2}):(\d{2})$/),
              let hour = Int(match.1),
              let minute = Int(match.2) else {
            return nil
        }

        return DateComponents(hour: hour, minute: minute)
    }

    static func monthYear(in line: String) -> (month: Int, year: Int)? {
        let lowered = line.lowercased()

        for (token, month) in monthMap {
            guard lowered.contains(token) else { continue }
            if let year = firstMatch(in: lowered, pattern: #"\b(20\d{2})\b"#).flatMap(Int.init) {
                return (month, year)
            }
        }

        return nil
    }

    static func dayNumber(in line: String) -> Int? {
        guard let trimmed = trimmedOrNil(line),
              let match = trimmed.firstMatch(of: /^(\d{1,2})$/),
              let day = Int(match.1),
              (1...31).contains(day) else {
            return nil
        }

        return day
    }

    static func isoDateString(month: Int, year: Int, day: Int) -> String? {
        guard (1...12).contains(month), (1...31).contains(day) else { return nil }
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func isoDateString(from components: DateComponents) -> String? {
        guard let year = components.year, let month = components.month, let day = components.day else {
            return nil
        }

        return isoDateString(month: month, year: year, day: day)
    }

    static func date(from components: DateComponents?) -> Date? {
        guard let components else { return nil }
        return Calendar(identifier: .gregorian).date(from: components)
    }

    static func containsWord(_ word: String, in line: String) -> Bool {
        let pattern = "\\b\(NSRegularExpression.escapedPattern(for: word))\\b"
        return line.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    static func allTimeTokens(in line: String) -> [String] {
        let pattern = #"\b\d{1,2}(?::\d{2})?\s?(?:AM|PM)\b|\b\d{1,2}:\d{2}\b"#
        guard let expression = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return []
        }

        let range = NSRange(line.startIndex..., in: line)
        return expression.matches(in: line, range: range).compactMap { match in
            Range(match.range, in: line).map { String(line[$0]) }
        }
    }

    private static func firstMatch(in text: String, pattern: String) -> String? {
        guard let expression = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }

        let range = NSRange(text.startIndex..., in: text)
        guard let match = expression.firstMatch(in: text, range: range),
              match.numberOfRanges > 1,
              let captureRange = Range(match.range(at: 1), in: text) else {
            return nil
        }

        return String(text[captureRange])
    }
}
