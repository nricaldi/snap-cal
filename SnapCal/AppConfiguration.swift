import Foundation

enum AppConfiguration {
    static func llmConfiguration(bundle: Bundle = .main) throws -> LLMConfiguration {
        let apiKey = (bundle.object(forInfoDictionaryKey: "LLM_API_KEY") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let model = (bundle.object(forInfoDictionaryKey: "LLM_MODEL") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let endpointString = (bundle.object(forInfoDictionaryKey: "LLM_ENDPOINT") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? "https://api.openai.com/v1/chat/completions"

        guard !apiKey.isEmpty else {
            throw LLMExtractionError.missingConfiguration("Add `LLM_API_KEY` to Info.plist before using the network extractor.")
        }

        guard !model.isEmpty else {
            throw LLMExtractionError.missingConfiguration("Add `LLM_MODEL` to Info.plist before using the network extractor.")
        }

        guard let endpoint = URL(string: endpointString) else {
            throw LLMExtractionError.missingConfiguration("`LLM_ENDPOINT` is not a valid URL.")
        }

        return LLMConfiguration(endpoint: endpoint, apiKey: apiKey, model: model)
    }
}
