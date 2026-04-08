import XCTest
@testable import SnapCalCore

final class RuleBasedScheduleExtractorTests: XCTestCase {
    func testNameLineMatchIsIncluded() {
        let ocrText = """
        March 2026
        17
        7:30AM-Ana, Melanie
        8:00AM-Miranda
        9:00AM-Megan, Sherri
        """

        let events = RuleBasedScheduleExtractor.extractEvents(from: ocrText, targetPerson: "Miranda")

        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events.first?.date, "2026-03-17")
        XCTAssertEqual(events.first?.start_time, "08:00")
        XCTAssertNil(events.first?.end_time)
    }

    func testMeIsTreatedAsTargetPerson() {
        let ocrText = """
        March 2026
        18
        3PM - me
        """

        let events = RuleBasedScheduleExtractor.extractEvents(from: ocrText, targetPerson: "Miranda")

        XCTAssertEqual(events.first?.start_time, "15:00")
        XCTAssertEqual(events.first?.date, "2026-03-18")
    }

    func testClearlyOtherPeopleAreExcluded() {
        let ocrText = """
        March 2026
        17
        7:30AM-Ana, Melanie
        9:00AM-Megan, Sherri
        """

        let events = RuleBasedScheduleExtractor.extractEvents(from: ocrText, targetPerson: "Miranda")

        XCTAssertTrue(events.isEmpty)
    }

    func testAmbiguousTimedLineIsIncluded() {
        let ocrText = """
        March 2026
        19
        7AM Shift
        """

        let events = RuleBasedScheduleExtractor.extractEvents(from: ocrText, targetPerson: "Miranda")

        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events.first?.start_time, "07:00")
    }

    func testDateWithoutTimeBecomesAllDay() {
        let ocrText = """
        March 2026
        20
        Miranda PTO
        """

        let events = RuleBasedScheduleExtractor.extractEvents(from: ocrText, targetPerson: "Miranda")

        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events.first?.date, "2026-03-20")
        XCTAssertNil(events.first?.start_time)
        XCTAssertTrue(events.first?.is_all_day == true)
    }
}
