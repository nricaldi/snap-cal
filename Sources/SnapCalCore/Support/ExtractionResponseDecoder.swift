import Foundation

public enum LLMExtractionError: Error, LocalizedError, Sendable {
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
            return "The extraction service returned status code \(statusCode)."
        }
    }
}

enum ExtractionResponseDecoder {
    static func decodeEvents(from content: String) throws -> [ExtractedEvent] {
        let sanitized = sanitizedJSON(from: content)

        guard let data = sanitized.data(using: .utf8) else {
            throw LLMExtractionError.invalidResponse("The model response could not be decoded as UTF-8.")
        }

        let topLevelObject = try JSONSerialization.jsonObject(with: data)
        guard topLevelObject is [Any] else {
            throw LLMExtractionError.invalidResponse("The model response was not a JSON array.")
        }

        let decoded = try JSONDecoder().decode([ExtractedEvent].self, from: data)
        var seen = Set<ExtractedEvent>()
        var deduped: [ExtractedEvent] = []

        for event in decoded.map({ $0.normalized() }) {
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
