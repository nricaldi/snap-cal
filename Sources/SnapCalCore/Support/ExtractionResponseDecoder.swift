import Foundation

public enum EventParsingError: Error, LocalizedError, Sendable {
    case missingConfiguration(String)
    case invalidResponse(String)
    case network(String)
    case api(statusCode: Int, body: String)

    public var errorDescription: String? {
        switch self {
        case .missingConfiguration(let message):
            return message
        case .invalidResponse(let message):
            return message
        case .network(let message):
            return message
        case .api(let statusCode, _):
            return "The backend returned status code \(statusCode)."
        }
    }
}

enum ExtractionResponseDecoder {
    private struct ParseEventsResponse: Decodable {
        var events: [ExtractedEvent]
    }

    static func decodeBackendResponse(from data: Data) throws -> [ExtractedEvent] {
        do {
            let response = try JSONDecoder().decode(ParseEventsResponse.self, from: data)
            return deduplicatedEvents(from: response.events)
        } catch let error as EventParsingError {
            throw error
        } catch {
            throw EventParsingError.invalidResponse("The backend response was not valid event JSON.")
        }
    }

    static func decodeEvents(from content: String) throws -> [ExtractedEvent] {
        let sanitized = sanitizedJSON(from: content)

        guard let data = sanitized.data(using: .utf8) else {
            throw EventParsingError.invalidResponse("The event JSON could not be decoded as UTF-8.")
        }

        let topLevelObject = try JSONSerialization.jsonObject(with: data)
        guard topLevelObject is [Any] else {
            throw EventParsingError.invalidResponse("The event JSON was not a JSON array.")
        }

        let decoded = try JSONDecoder().decode([ExtractedEvent].self, from: data)
        return deduplicatedEvents(from: decoded)
    }

    private static func deduplicatedEvents(from events: [ExtractedEvent]) -> [ExtractedEvent] {
        var seen = Set<ExtractedEvent>()
        var deduped: [ExtractedEvent] = []

        for event in events.map({ $0.normalized() }) {
            guard seen.insert(event).inserted else { continue }
            deduped.append(event)
        }

        return deduped
    }

    private static func sanitizedJSON(from content: String) -> String {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)

        guard trimmed.hasPrefix("```") else {
            return trimmed
        }

        let lines = trimmed.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.count >= 3 else {
            return trimmed
        }

        return lines.dropFirst().dropLast().joined(separator: "\n")
    }
}
