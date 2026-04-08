import XCTest
@testable import SnapCalCore

final class EventDraftTests: XCTestCase {
    func testEventDraftNormalizesTimesAndDate() {
        let event = ExtractedEvent(
            title: "Work",
            date: "2026-03-17",
            start_time: "7:30AM",
            end_time: "3PM",
            is_all_day: false
        )

        let draft = EventDraft(extractedEvent: event)

        XCTAssertEqual(draft.date?.year, 2026)
        XCTAssertEqual(draft.date?.month, 3)
        XCTAssertEqual(draft.date?.day, 17)
        XCTAssertEqual(draft.startTime?.hour, 7)
        XCTAssertEqual(draft.startTime?.minute, 30)
        XCTAssertEqual(draft.endTime?.hour, 15)
        XCTAssertEqual(draft.endTime?.minute, 0)
        XCTAssertFalse(draft.isAllDay)
    }

    func testSingleTimeLeavesEndTimeNil() {
        let event = ExtractedEvent(
            title: "Work",
            date: "2026-03-17",
            start_time: "08:00",
            end_time: nil,
            is_all_day: false
        )

        let draft = EventDraft(extractedEvent: event)

        XCTAssertNotNil(draft.startTime)
        XCTAssertNil(draft.endTime)
    }

    func testAllDayDraftRequiresDateButNoTimes() {
        let event = ExtractedEvent(
            title: "Work",
            date: "2026-03-17",
            start_time: nil,
            end_time: nil,
            is_all_day: true
        )

        let draft = EventDraft(extractedEvent: event)

        XCTAssertTrue(draft.isAllDay)
        XCTAssertEqual(draft.validationState, .valid)
    }
}
