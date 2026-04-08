import Foundation

public struct LLMConfiguration: Hashable, Sendable {
    public var endpoint: URL
    public var apiKey: String
    public var model: String

    public init(endpoint: URL, apiKey: String, model: String) {
        self.endpoint = endpoint
        self.apiKey = apiKey
        self.model = model
    }
}

public final class LLMExtractionService: Sendable {
    private let configuration: LLMConfiguration
    private let session: URLSession

    public init(configuration: LLMConfiguration, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
    }

    public func extractEvents(from request: LLMExtractionRequest) async throws -> [ExtractedEvent] {
        let urlRequest = try makeURLRequest(for: request)

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            throw LLMExtractionError.network(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw LLMExtractionError.invalidResponse("The extraction service did not return an HTTP response.")
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw LLMExtractionError.api(statusCode: httpResponse.statusCode, body: body)
        }

        let content = try decodeAssistantContent(from: data)
        return try ExtractionResponseDecoder.decodeEvents(from: content)
    }

    func makeURLRequest(for request: LLMExtractionRequest) throws -> URLRequest {
        var urlRequest = URLRequest(url: configuration.endpoint)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(configuration.apiKey)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = try JSONEncoder().encode(
            ChatCompletionsRequest(
                model: configuration.model,
                temperature: 0,
                messages: [
                    .init(role: "system", content: ExtractionPrompt.system),
                    .init(role: "user", content: ExtractionPrompt.userMessage(for: request))
                ]
            )
        )
        return urlRequest
    }

    func decodeAssistantContent(from data: Data) throws -> String {
        let response = try JSONDecoder().decode(ChatCompletionsResponse.self, from: data)

        guard let content = response.choices.first?.message.content,
              !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw LLMExtractionError.invalidResponse("The model response was empty.")
        }

        return content
    }
}

private struct ChatCompletionsRequest: Encodable {
    struct Message: Encodable {
        let role: String
        let content: String
    }

    let model: String
    let temperature: Double
    let messages: [Message]
}

private struct ChatCompletionsResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let content: String?
        }

        let message: Message
    }

    let choices: [Choice]
}
