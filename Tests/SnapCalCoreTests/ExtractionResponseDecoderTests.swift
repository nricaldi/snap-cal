import XCTest
@testable import SnapCalCore

final class ExtractionResponseDecoderTests: XCTestCase {
    func testDuplicateEventsAreDeduplicated() throws {
        let content = """
        [
          {
            "title": "Work",
            "date": "2026-03-17",
            "start_time": "08:00",
            "end_time": null,
            "is_all_day": false,
            "location": null,
            "notes": "8:00AM-Miranda"
          },
          {
            "title": " Work ",
            "date": "2026-03-17",
            "start_time": "08:00",
            "end_time": null,
            "is_all_day": false,
            "location": "",
            "notes": "8:00AM-Miranda"
          }
        ]
        """

        let events = try ExtractionResponseDecoder.decodeEvents(from: content)

        XCTAssertEqual(events.count, 1)
    }

    func testInvalidTopLevelJSONThrows() {
        let content = """
        {
          "title": "Work"
        }
        """

        XCTAssertThrowsError(try ExtractionResponseDecoder.decodeEvents(from: content)) { error in
            guard case LLMExtractionError.invalidResponse = error else {
                return XCTFail("Expected invalidResponse, got \(error)")
            }
        }
    }

    func testEmptyArrayIsAllowed() throws {
        let events = try ExtractionResponseDecoder.decodeEvents(from: "[]")
        XCTAssertTrue(events.isEmpty)
    }
}
