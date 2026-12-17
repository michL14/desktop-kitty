import Foundation
import XCTest
@testable import ChatCore

final class MeetingReminderTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000_000)

    func testTenMinuteReminderLastsExactlyOneMinute() {
        XCTAssertNil(MeetingReminder.active(at: start.addingTimeInterval(-601), eventStarts: [start]))
        XCTAssertEqual(MeetingReminder.active(at: start.addingTimeInterval(-600), eventStarts: [start]), .tenMinutes)
        XCTAssertEqual(MeetingReminder.active(at: start.addingTimeInterval(-541), eventStarts: [start]), .tenMinutes)
        XCTAssertNil(MeetingReminder.active(at: start.addingTimeInterval(-540), eventStarts: [start]))
    }

    func testFiveMinuteReminderContinuesUntilMeetingStarts() {
        XCTAssertNil(MeetingReminder.active(at: start.addingTimeInterval(-301), eventStarts: [start]))
        XCTAssertEqual(MeetingReminder.active(at: start.addingTimeInterval(-300), eventStarts: [start]), .fiveMinutes)
        XCTAssertEqual(MeetingReminder.active(at: start.addingTimeInterval(-1), eventStarts: [start]), .fiveMinutes)
        XCTAssertNil(MeetingReminder.active(at: start, eventStarts: [start]))
    }

    func testOverlappingRemindersPrioritizeTheSoonerMeeting() {
        let next = start.addingTimeInterval(120)
        let later = start.addingTimeInterval(400)
        XCTAssertEqual(MeetingReminder.active(at: start, eventStarts: [start, next]), .fiveMinutes)
        XCTAssertEqual(MeetingReminder.active(at: start.addingTimeInterval(-180), eventStarts: [start, later]), .fiveMinutes)
        XCTAssertNil(MeetingReminder.active(at: next, eventStarts: [start, next]))
        XCTAssertNil(MeetingReminder.active(at: start, eventStarts: []))
    }

    func testTenMinuteReminderEndsWithBriefSitting() {
        var presentation = ReminderPresentation()
        XCTAssertEqual(presentation.update(reminder: .tenMinutes, uptime: 100), .meeting(.tenMinutes))
        XCTAssertEqual(presentation.update(reminder: .tenMinutes, uptime: 159.9), .meeting(.tenMinutes))
        XCTAssertEqual(presentation.update(reminder: nil, uptime: 160), .sitting)
        XCTAssertEqual(presentation.update(reminder: nil, uptime: 161.9), .sitting)
        XCTAssertEqual(presentation.update(reminder: nil, uptime: 162), .normal)
    }

    func testFiveMinuteReminderResumesNormallyAndNewReminderTakesPriority() {
        var presentation = ReminderPresentation()
        XCTAssertEqual(presentation.update(reminder: .fiveMinutes, uptime: 100), .meeting(.fiveMinutes))
        XCTAssertEqual(presentation.update(reminder: nil, uptime: 101), .normal)
        XCTAssertEqual(presentation.update(reminder: .tenMinutes, uptime: 102), .meeting(.tenMinutes))
        XCTAssertEqual(presentation.update(reminder: nil, uptime: 103), .sitting)
        XCTAssertEqual(presentation.update(reminder: .fiveMinutes, uptime: 104), .meeting(.fiveMinutes))
        XCTAssertEqual(presentation.update(reminder: nil, uptime: 105), .normal)
    }
}
