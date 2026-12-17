import XCTest
@testable import ChatCore

final class SleepHoverCounterTests: XCTestCase {
    func testWakesOnlyAfterThreeSeparateEntries() {
        var counter = SleepHoverCounter()
        XCTAssertFalse(counter.observe(isOverCat: true))
        XCTAssertFalse(counter.didEnter)
        for _ in 0..<2 {
            XCTAssertFalse(counter.observe(isOverCat: false))
            XCTAssertFalse(counter.observe(isOverCat: true))
            XCTAssertTrue(counter.didEnter)
            XCTAssertFalse(counter.observe(isOverCat: true))
            XCTAssertFalse(counter.didEnter)
        }
        XCTAssertFalse(counter.observe(isOverCat: false))
        XCTAssertTrue(counter.observe(isOverCat: true))
        XCTAssertTrue(counter.didEnter)
        XCTAssertFalse(counter.observe(isOverCat: true))
    }

    func testPausePreservesEntriesButRequiresLeavingAgain() {
        var counter = SleepHoverCounter()
        XCTAssertFalse(counter.observe(isOverCat: false))
        XCTAssertFalse(counter.observe(isOverCat: true))
        counter.pause()
        XCTAssertFalse(counter.observe(isOverCat: true))
        XCTAssertFalse(counter.observe(isOverCat: false))
        XCTAssertFalse(counter.observe(isOverCat: true))
        XCTAssertFalse(counter.observe(isOverCat: false))
        XCTAssertTrue(counter.observe(isOverCat: true))
    }

    func testResetStartsANewSleep() {
        var counter = SleepHoverCounter()
        for _ in 0..<2 {
            XCTAssertFalse(counter.observe(isOverCat: false))
            XCTAssertFalse(counter.observe(isOverCat: true))
        }
        counter.reset()
        XCTAssertFalse(counter.observe(isOverCat: false))
        XCTAssertFalse(counter.observe(isOverCat: true))
    }
}
