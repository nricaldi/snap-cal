import Foundation

public struct ExtractedEvent: Codable, Hashable, Sendable, Identifiable {
    public var id: String {
        [
            title,
            date ?? "",
            start_time ?? "",
            end_time ?? "",
            is_all_day ? "1" : "0",
            location ?? "",
            notes ?? ""
        ].joined(separator: "|")
    }

    public var title: String
    public var date: String?
    public var start_time: String?
    public var end_time: String?
    public var is_all_day: Bool
    public var location: String?
    public var notes: String?

    enum CodingKeys: String, CodingKey {
        case title
        case date
        case start_time
        case end_time
        case is_all_day
        case location
        case notes
    }

    public init(
        title: String,
        date: String? = nil,
        start_time: String? = nil,
        end_time: String? = nil,
        is_all_day: Bool = false,
        location: String? = nil,
        notes: String? = nil
    ) {
        self.title = title
        self.date = date
        self.start_time = start_time
        self.end_time = end_time
        self.is_all_day = is_all_day
        self.location = location
        self.notes = notes
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        date = try container.decodeIfPresent(String.self, forKey: .date)
        start_time = try container.decodeIfPresent(String.self, forKey: .start_time)
        end_time = try container.decodeIfPresent(String.self, forKey: .end_time)
        is_all_day = try container.decodeIfPresent(Bool.self, forKey: .is_all_day) ?? false
        location = try container.decodeIfPresent(String.self, forKey: .location)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
    }

    public func normalized() -> ExtractedEvent {
        let normalizedTitle = DateParsing.trimmedOrNil(title) ?? "Work"
        let normalizedDate = DateParsing.normalizedDateString(date)
        let normalizedStart = DateParsing.normalizedTimeString(start_time)
        let normalizedEnd = DateParsing.normalizedTimeString(end_time)
        let normalizedLocation = DateParsing.trimmedOrNil(location)
        let normalizedNotes = DateParsing.trimmedOrNil(notes)
        let hasTimes = normalizedStart != nil || normalizedEnd != nil
        let normalizedAllDay = hasTimes ? false : (normalizedDate != nil ? true : is_all_day)

        return ExtractedEvent(
            title: normalizedTitle,
            date: normalizedDate,
            start_time: normalizedStart,
            end_time: normalizedEnd,
            is_all_day: normalizedAllDay,
            location: normalizedLocation,
            notes: normalizedNotes
        )
    }
}
