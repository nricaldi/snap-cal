import Foundation

enum AppConfiguration {
    static func backendConfiguration(bundle: Bundle = .main) throws -> BackendConfiguration {
        let baseURLString = (bundle.object(forInfoDictionaryKey: "BACKEND_BASE_URL") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "https://example.com"

        guard let baseURL = URL(string: baseURLString) else {
            throw EventParsingError.missingConfiguration("`BACKEND_BASE_URL` is not a valid URL.")
        }

        return BackendConfiguration(baseURL: baseURL)
    }
}
