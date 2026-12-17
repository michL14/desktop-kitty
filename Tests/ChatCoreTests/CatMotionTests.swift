import CoreGraphics
import XCTest
@testable import ChatCore

final class CatMotionTests: XCTestCase {
    private let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
    private let dock = CGRect(x: 350, y: 0, width: 300, height: 90)

    func testCrossesDockInBothDirectionsWithoutEnteringIt() {
        var cat = CatMotion(screen: screen, sleepAfter: 10_000, sitAfter: 10_000)
        var crossedRight = false
        var crossedLeft = false
        var dockLandings = 0
        var edgeJumps = 0
        for _ in 0..<4_000 {
            let previous = cat
            cat.update(delta: 0.05, screen: screen, dock: dock)
            XCTAssertFalse(cat.frame.intersects(dock), "Cat entered the Dock at \(cat.frame)")
            XCTAssertGreaterThanOrEqual(cat.frame.minX, screen.minX)
            XCTAssertLessThanOrEqual(cat.frame.maxX, screen.maxX)
            if cat.pose == .walking && cat.y == dock.maxY {
                XCTAssertGreaterThanOrEqual(cat.frame.minX, dock.minX - 0.0001)
                XCTAssertLessThanOrEqual(cat.frame.maxX, dock.maxX + 0.0001)
            }
            if previous.pose == .jumping && cat.pose == .walking && cat.y == dock.maxY {
                dockLandings += 1
            }
            if previous.pose == .walking && previous.y == dock.maxY && cat.pose == .jumping {
                let leadingEdge = cat.direction > 0 ? cat.frame.maxX : cat.frame.minX
                let dockEdge = cat.direction > 0 ? dock.maxX : dock.minX
                XCTAssertEqual(leadingEdge, dockEdge, accuracy: 0.0001)
                edgeJumps += 1
            }
            if cat.frame.minX >= dock.maxX && cat.y == screen.minY { crossedRight = true }
            if crossedRight && cat.frame.maxX <= dock.minX && cat.y == screen.minY { crossedLeft = true }
        }
        XCTAssertGreaterThanOrEqual(dockLandings, 2)
        XCTAssertGreaterThanOrEqual(edgeJumps, 2)
        XCTAssertTrue(crossedRight)
        XCTAssertTrue(crossedLeft)
    }

    func testTurnsAroundWhenDockIsTooNarrowToLandOn() {
        let narrowDock = CGRect(x: 475, y: 0, width: 50, height: 90)
        var cat = CatMotion(screen: screen, sleepAfter: 10_000, sitAfter: 10_000)
        var turned = false
        for _ in 0..<1_000 {
            cat.update(delta: 0.05, screen: screen, dock: narrowDock)
            XCTAssertFalse(cat.frame.intersects(narrowDock))
            XCTAssertNotEqual(cat.pose, .jumping)
            if cat.direction < 0 { turned = true }
        }
        XCTAssertTrue(turned)
    }

    func testUncrossableDockMakesCatTurnAround() {
        let edgeDock = CGRect(x: 850, y: 0, width: 150, height: 90)
        var cat = CatMotion(screen: screen, sleepAfter: 10_000, sitAfter: 10_000)
        var turned = false
        for _ in 0..<1_000 {
            cat.update(delta: 0.05, screen: screen, dock: edgeDock)
            XCTAssertFalse(cat.frame.intersects(edgeDock))
            if cat.direction < 0 { turned = true }
        }
        XCTAssertTrue(turned)
    }

    func testSleepsOnGroundNearDock() {
        var cat = CatMotion(screen: screen, sleepAfter: 0.01, sitAfter: 10_000)
        for _ in 0..<1_000 where cat.pose != .sleeping {
            cat.update(delta: 0.05, screen: screen, dock: dock)
        }
        XCTAssertEqual(cat.pose, .sleeping)
        XCTAssertEqual(cat.y, screen.minY)
        XCTAssertLessThanOrEqual(dock.minX - cat.frame.maxX, 90)
        XCTAssertFalse(cat.frame.intersects(dock))

        for _ in 0..<2_990 {
            cat.update(delta: 0.1, screen: screen, dock: dock)
        }
        XCTAssertEqual(cat.pose, .sleeping)
        for _ in 0..<3_000 {
            cat.update(delta: 0.1, screen: screen, dock: dock, meetingActive: true)
        }
        XCTAssertEqual(cat.pose, .sleeping)
        cat.relocateWhileSleeping(screen: screen, startAtRight: true)
        for _ in 0..<12 {
            cat.update(delta: 0.1, screen: screen, dock: dock)
        }
        XCTAssertEqual(cat.pose, .curious)
    }

    func testWakeUpSitsAndDoesNotImmediatelyGoBackToSleep() {
        var cat = CatMotion(screen: screen, sleepAfter: 0.01, sitAfter: 10_000)
        for _ in 0..<1_000 where cat.pose != .sleeping {
            cat.update(delta: 0.05, screen: screen, dock: dock)
        }
        XCTAssertEqual(cat.pose, .sleeping)
        cat.wakeUp()
        XCTAssertEqual(cat.pose, .sitting)
        for _ in 0..<120 where cat.pose == .sitting {
            cat.update(delta: 0.05, screen: screen, dock: dock)
        }
        XCTAssertEqual(cat.pose, .walking)
        cat.update(delta: 0.1, screen: screen, dock: dock)
        XCTAssertEqual(cat.pose, .walking)
    }

    func testSitsAndResumesWithoutSleeping() {
        var cat = CatMotion(screen: screen, sleepAfter: 10_000, sitAfter: 0)
        cat.update(delta: 0.05, screen: screen, dock: dock)
        XCTAssertEqual(cat.pose, .sitting)
        let sittingX = cat.x
        for _ in 0..<120 where cat.pose == .sitting {
            cat.update(delta: 0.05, screen: screen, dock: dock)
        }
        XCTAssertEqual(cat.pose, .walking)
        XCTAssertEqual(cat.x, sittingX)
        cat.update(delta: 0.05, screen: screen, dock: dock)
        XCTAssertGreaterThan(cat.x, sittingX)
    }

    func testWalksFasterOnDockThanOnGround() {
        var cat = CatMotion(screen: screen, sleepAfter: 10_000, sitAfter: 10_000)
        let startX = cat.x
        cat.update(delta: 0.05, screen: screen, dock: dock)
        let groundStep = cat.x - startX
        for _ in 0..<1_000 where cat.y != dock.maxY || cat.pose != .walking {
            cat.update(delta: 0.05, screen: screen, dock: dock)
        }
        XCTAssertEqual(cat.y, dock.maxY)
        let dockX = cat.x
        cat.update(delta: 0.05, screen: screen, dock: dock)
        XCTAssertEqual(cat.x - dockX, groundStep * 1.5, accuracy: 0.001)
    }

    func testMeetingPausesWalkingUntilItStarts() {
        var cat = CatMotion(screen: screen, sleepAfter: 10_000, sitAfter: 10_000)
        let start = cat.frame
        cat.update(delta: 0.1, screen: screen, dock: dock, meetingActive: true)
        XCTAssertEqual(cat.frame, start)
        cat.update(delta: 0.1, screen: screen, dock: dock)
        XCTAssertGreaterThan(cat.x, start.midX)
    }

    func testMeetingLetsJumpFinishBeforePausing() {
        var cat = CatMotion(screen: screen, sleepAfter: 10_000, sitAfter: 10_000)
        for _ in 0..<1_000 where cat.pose != .jumping {
            cat.update(delta: 0.05, screen: screen, dock: dock)
        }
        XCTAssertEqual(cat.pose, .jumping)
        for _ in 0..<100 where cat.pose == .jumping {
            cat.update(delta: 0.05, screen: screen, dock: dock, meetingActive: true)
            XCTAssertFalse(cat.frame.intersects(dock))
        }
        XCTAssertEqual(cat.pose, .walking)
        let restingFrame = cat.frame
        cat.update(delta: 0.1, screen: screen, dock: dock, meetingActive: true)
        XCTAssertEqual(cat.frame, restingFrame)
    }
}
