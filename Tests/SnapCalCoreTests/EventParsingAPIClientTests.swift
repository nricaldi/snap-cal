import XCTest
@testable import SnapCalCore

final class EventParsingAPIClientTests: XCTestCase {
    func testRequestPostsOCRTextAndTargetPersonToBackend() throws {
        let client = EventParsingAPIClient(
            configuration: BackendConfiguration(baseURL: URL(string: "https://example.com")!)
        )

        let request = try client.makeURLRequest(
            for: EventParsingRequest(
                targetPerson: "Miranda",
                ocrText: "March 2026\n17\n8:00AM-Miranda"
            )
        )

        XCTAssertEqual(request.url?.absoluteString, "https://example.com/parse-events")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))

        let body = try XCTUnwrap(request.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: String])
        XCTAssertEqual(json["target_person"], "Miranda")
        XCTAssertEqual(json["ocr_text"], "March 2026\n17\n8:00AM-Miranda")
    }

    func testBackendResponseDecodesEventsEnvelope() throws {
        let payload = """
        {
          "events": [
            {
              "title": "Work",
              "date": "2026-03-17",
              "start_time": "08:00",
              "end_time": null,
              "is_all_day": false,
              "location": null,
              "notes": "8:00AM-Miranda"
            }
          ]
        }
        """

        let events = try ExtractionResponseDecoder.decodeBackendResponse(from: Data(payload.utf8))

        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events.first?.title, "Work")
        XCTAssertEqual(events.first?.date, "2026-03-17")
    }
}
