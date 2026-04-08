import XCTest
@testable import SnapCalCore

final class LLMExtractionServiceTests: XCTestCase {
    func testRequestBodyIncludesTargetPersonAndOCRText() throws {
        let service = LLMExtractionService(
            configuration: LLMConfiguration(
                endpoint: URL(string: "https://example.com/v1/chat/completions")!,
                apiKey: "test-key",
                model: "test-model"
            )
        )

        let request = try service.makeURLRequest(
            for: LLMExtractionRequest(
                targetPerson: "Miranda",
                ocrText: "March 2026\n17\n8:00AM-Miranda"
            )
        )

        let body = try XCTUnwrap(request.httpBody)
        let json = try JSONSerialization.jsonObject(with: body) as? [String: Any]
        let messages = try XCTUnwrap(json?["messages"] as? [[String: String]])

        XCTAssertEqual(messages.count, 2)
        XCTAssertTrue(messages[1]["content"]?.contains("TARGET_PERSON: \"Miranda\"") == true)
        XCTAssertTrue(messages[1]["content"]?.contains("OCR_TEXT:\nMarch 2026") == true)
    }

    func testAssistantResponseDecodesFirstChoiceContent() throws {
        let service = LLMExtractionService(
            configuration: LLMConfiguration(
                endpoint: URL(string: "https://example.com/v1/chat/completions")!,
                apiKey: "test-key",
                model: "test-model"
            )
        )

        let payload = """
        {
          "choices": [
            {
              "message": {
                "content": "[]"
              }
            }
          ]
        }
        """

        let content = try service.decodeAssistantContent(from: Data(payload.utf8))
        XCTAssertEqual(content, "[]")
    }
}
