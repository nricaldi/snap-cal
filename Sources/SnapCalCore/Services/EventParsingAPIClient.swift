import Foundation

public struct BackendConfiguration: Hashable, Sendable {
    public var baseURL: URL

    public init(baseURL: URL) {
        self.baseURL = baseURL
    }
}

public struct EventParsingRequest: Hashable, Sendable, Encodable {
    public var targetPerson: String
    public var ocrText: String

    enum CodingKeys: String, CodingKey {
        case targetPerson = "target_person"
        case ocrText = "ocr_text"
    }

    public init(targetPerson: String, ocrText: String) {
        self.targetPerson = targetPerson
        self.ocrText = ocrText
    }
}

public final class EventParsingAPIClient: Sendable {
    private let configuration: BackendConfiguration
    private let session: URLSession

    public init(configuration: BackendConfiguration, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
    }

    public func parseEvents(from request: EventParsingRequest) async throws -> [ExtractedEvent] {
        let urlRequest = try makeURLRequest(for: request)

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            throw EventParsingError.network(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw EventParsingError.invalidResponse("The backend did not return an HTTP response.")
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw EventParsingError.api(statusCode: httpResponse.statusCode, body: body)
        }

        return try ExtractionResponseDecoder.decodeBackendResponse(from: data)
    }

    func makeURLRequest(for request: EventParsingRequest) throws -> URLRequest {
        let url = configuration.baseURL.appending(path: "parse-events")
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(request)
        return urlRequest
    }
}
