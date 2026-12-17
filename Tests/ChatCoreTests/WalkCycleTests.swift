import XCTest
@testable import ChatCore

final class WalkCycleTests: XCTestCase {
    func testFramesAdvanceWithDistanceInEitherDirectionAndLoop() {
        var cycle = WalkCycle()
        XCTAssertEqual(cycle.frame, 0)
        cycle.advance(displacement: 8)
        XCTAssertEqual(cycle.frame, 1)
        cycle.advance(displacement: -8)
        XCTAssertEqual(cycle.frame, 2)
        cycle.advance(displacement: 8)
        XCTAssertEqual(cycle.frame, 3)
        cycle.advance(displacement: 8)
        XCTAssertEqual(cycle.frame, 4)
        cycle.advance(displacement: 8)
        XCTAssertEqual(cycle.frame, 5)
        cycle.advance(displacement: 8)
        XCTAssertEqual(cycle.frame, 0)
    }

    func testFrameRemainsStillWithoutMovement() {
        var cycle = WalkCycle()
        cycle.advance(displacement: 12)
        let frame = cycle.frame
        cycle.advance(displacement: 0)
        XCTAssertEqual(cycle.frame, frame)
    }
}
