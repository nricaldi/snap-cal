import EventKit
import Foundation

struct CalendarService {
    enum CalendarServiceError: LocalizedError {
        case permissionDenied
        case missingDate
        case invalidTimeRange

        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return "Calendar access is required to save events."
            case .missingDate:
                return "One or more events are missing a date."
            case .invalidTimeRange:
                return "One or more events have an end time that is earlier than the start time."
            }
        }
    }

    private let store = EKEventStore()

    func save(events: [EventDraft]) async throws -> SaveSummary {
        try await requestAccessIfNeeded()

        var savedCount = 0
        var failures: [SaveFailure] = []

        for event in events {
            switch event.validationState {
            case .missingDate:
                failures.append(SaveFailure(title: event.title, reason: "Missing date"))
                continue
            case .missingStartTime:
                failures.append(SaveFailure(title: event.title, reason: "Missing start time"))
                continue
            case .invalidTimeRange:
                failures.append(SaveFailure(title: event.title, reason: "End time must be after start time"))
                continue
            case .valid:
                break
            }

            do {
                let calendarEvent = EKEvent(eventStore: store)
                calendarEvent.calendar = store.defaultCalendarForNewEvents
                calendarEvent.title = event.title
                calendarEvent.location = event.location.isEmpty ? nil : event.location
                calendarEvent.notes = event.notes.isEmpty ? event.sourceNotes ?? nil : event.notes

                if event.isAllDay {
                    guard let date = event.date else {
                        throw CalendarServiceError.missingDate
                    }

                    guard let startDate = Calendar.current.date(from: date),
                          let endDate = Calendar.current.date(byAdding: .day, value: 1, to: startDate) else {
                        throw CalendarServiceError.missingDate
                    }

                    calendarEvent.isAllDay = true
                    calendarEvent.startDate = startDate
                    calendarEvent.endDate = endDate
                } else if let range = event.eventTimeRange() {
                    calendarEvent.isAllDay = false
                    calendarEvent.startDate = range.start
                    calendarEvent.endDate = range.end
                } else {
                    throw CalendarServiceError.invalidTimeRange
                }

                try store.save(calendarEvent, span: .thisEvent)
                savedCount += 1
            } catch {
                failures.append(SaveFailure(title: event.title, reason: error.localizedDescription))
            }
        }

        return SaveSummary(savedCount: savedCount, failures: failures)
    }

    private func requestAccessIfNeeded() async throws {
        let granted = try await store.requestFullAccessToEvents()
        guard granted else {
            throw CalendarServiceError.permissionDenied
        }
    }
}
