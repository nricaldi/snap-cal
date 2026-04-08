import Foundation

public struct EventDraft: Hashable, Sendable, Identifiable {
    public enum ValidationState: Hashable, Sendable {
        case valid
        case missingDate
        case missingStartTime
        case invalidTimeRange
    }

    public var id: UUID
    public var title: String
    public var date: DateComponents?
    public var startTime: DateComponents?
    public var endTime: DateComponents?
    public var isAllDay: Bool
    public var location: String
    public var notes: String
    public var sourceNotes: String?

    public init(
        id: UUID = UUID(),
        title: String = "Work",
        date: DateComponents? = nil,
        startTime: DateComponents? = nil,
        endTime: DateComponents? = nil,
        isAllDay: Bool = false,
        location: String = "",
        notes: String = "",
        sourceNotes: String? = nil
    ) {
        self.id = id
        self.title = DateParsing.trimmedOrNil(title) ?? "Work"
        self.date = date
        self.startTime = startTime
        self.endTime = endTime
        self.isAllDay = isAllDay
        self.location = location
        self.notes = notes
        self.sourceNotes = sourceNotes
    }

    public init(extractedEvent: ExtractedEvent) {
        let normalized = extractedEvent.normalized()
        let parsedDate = DateParsing.dateComponents(from: normalized.date)
        let parsedStartTime = DateParsing.timeComponents(from: normalized.start_time)
        let parsedEndTime = DateParsing.timeComponents(from: normalized.end_time)
        let hasTimes = parsedStartTime != nil || parsedEndTime != nil

        self.init(
            title: normalized.title,
            date: parsedDate,
            startTime: parsedStartTime,
            endTime: parsedEndTime,
            isAllDay: hasTimes ? false : (parsedDate != nil ? true : normalized.is_all_day),
            location: normalized.location ?? "",
            notes: normalized.notes ?? "",
            sourceNotes: normalized.notes
        )
    }

    public static func blank() -> EventDraft {
        EventDraft(isAllDay: true)
    }

    public var validationState: ValidationState {
        guard date != nil else {
            return .missingDate
        }

        guard !isAllDay else {
            return .valid
        }

        guard let startTime else {
            return .missingStartTime
        }

        guard let endTime else {
            return .valid
        }

        let startMinutes = (startTime.hour ?? 0) * 60 + (startTime.minute ?? 0)
        let endMinutes = (endTime.hour ?? 0) * 60 + (endTime.minute ?? 0)
        return endMinutes > startMinutes ? .valid : .invalidTimeRange
    }

    public var canSave: Bool {
        validationState == .valid
    }

    public func eventTimeRange(calendar: Calendar = .current, defaultDurationHours: Int = 1) -> (start: Date, end: Date)? {
        guard !isAllDay, let date else {
            return nil
        }

        guard let resolvedStartTime = startTime else {
            return nil
        }

        var startComponents = date
        startComponents.hour = resolvedStartTime.hour
        startComponents.minute = resolvedStartTime.minute

        guard let startDate = calendar.date(from: startComponents) else {
            return nil
        }

        if let resolvedEndTime = endTime {
            var endComponents = date
            endComponents.hour = resolvedEndTime.hour
            endComponents.minute = resolvedEndTime.minute

            guard let endDate = calendar.date(from: endComponents), endDate > startDate else {
                return nil
            }

            return (startDate, endDate)
        }

        guard let endDate = calendar.date(byAdding: .hour, value: defaultDurationHours, to: startDate) else {
            return nil
        }

        return (startDate, endDate)
    }
}
