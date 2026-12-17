import CoreGraphics
import Foundation

public enum CatPose: Hashable {
    case walking
    case jumping
    case sitting
    case sleeping
    case curious
}

public struct CatMotion {
    public static let defaultSize = CGSize(width: 108, height: 94)

    public private(set) var x: CGFloat
    public private(set) var y: CGFloat
    public private(set) var direction: CGFloat = 1
    public private(set) var pose: CatPose = .walking

    private enum Phase {
        case walking
        case jumpingOn(startX: CGFloat, targetX: CGFloat, startY: CGFloat, targetY: CGFloat, elapsed: TimeInterval)
        case jumpingOff(startX: CGFloat, targetX: CGFloat, startY: CGFloat, targetY: CGFloat, elapsed: TimeInterval)
        case sitting(remaining: TimeInterval, thenSleep: Bool)
        case sleeping(remaining: TimeInterval)
        case curious(remaining: TimeInterval)
    }

    private var phase: Phase = .walking
    private var walkUntilSleep: TimeInterval
    private var walkUntilSit: TimeInterval
    public let size: CGSize
    private let speed: CGFloat = 64

    public init(
        screen: CGRect,
        size: CGSize = CatMotion.defaultSize,
        startAtRight: Bool = false,
        sleepAfter: TimeInterval = 20,
        sitAfter: TimeInterval = Double.random(in: 8...16)
    ) {
        self.size = size
        self.x = startAtRight ? screen.maxX - size.width / 2 - 8 : screen.minX + size.width / 2 + 8
        self.y = screen.minY
        self.direction = startAtRight ? -1 : 1
        self.walkUntilSleep = sleepAfter
        self.walkUntilSit = sitAfter
    }

    public var frame: CGRect {
        CGRect(x: x - size.width / 2, y: y, width: size.width, height: size.height)
    }

    public mutating func relocateWhileSleeping(screen: CGRect, startAtRight: Bool) {
        precondition(pose == .sleeping)
        x = startAtRight ? screen.maxX - size.width / 2 - 8 : screen.minX + size.width / 2 + 8
        y = screen.minY
        direction = startAtRight ? -1 : 1
    }

    public mutating func wakeUp() {
        guard pose == .sleeping else { return }
        phase = .sitting(remaining: Double.random(in: 2...5), thenSleep: false)
        pose = .sitting
        walkUntilSleep = Double.random(in: 18...35)
    }

    public mutating func update(delta: TimeInterval, screen: CGRect, dock: CGRect?, meetingActive: Bool = false) {
        if meetingActive && pose != .jumping { return }
        let dt = min(max(delta, 0), 0.1)
        let halfWidth = size.width / 2
        let left = screen.minX + halfWidth
        let right = screen.maxX - halfWidth
        guard right > left else { return }

        switch phase {
        case .sitting(let remaining, let thenSleep):
            if remaining <= dt {
                if thenSleep {
                    phase = .sleeping(remaining: 300)
                    pose = .sleeping
                } else {
                    phase = .walking
                    pose = .walking
                    walkUntilSit = Double.random(in: 8...16)
                }
            } else {
                phase = .sitting(remaining: remaining - dt, thenSleep: thenSleep)
            }
            return
        case .sleeping(let remaining):
            if remaining <= dt {
                phase = .curious(remaining: 1.5)
                pose = .curious
            } else {
                phase = .sleeping(remaining: remaining - dt)
            }
            return
        case .curious(let remaining):
            if remaining <= dt {
                phase = .walking
                pose = .walking
                walkUntilSleep = Double.random(in: 18...35)
                walkUntilSit = Double.random(in: 8...16)
            } else {
                phase = .curious(remaining: remaining - dt)
            }
            return
        case .jumpingOn(let startX, let targetX, let startY, let targetY, let elapsed):
            let progress = min((elapsed + dt) / 0.9, 1)
            if progress < 0.45 {
                x = startX
                y = startY + (targetY - startY) * smooth(progress / 0.45)
            } else {
                let movement = (progress - 0.45) / 0.55
                x = startX + (targetX - startX) * smooth(movement)
                y = targetY + 20 * CGFloat(sin(.pi * movement))
            }
            if progress == 1 {
                x = targetX
                y = targetY
                phase = .walking
                pose = .walking
            } else {
                phase = .jumpingOn(startX: startX, targetX: targetX, startY: startY,
                                   targetY: targetY, elapsed: elapsed + dt)
            }
            return
        case .jumpingOff(let startX, let targetX, let startY, let targetY, let elapsed):
            let progress = min((elapsed + dt) / 0.9, 1)
            if progress < 0.55 {
                let movement = smooth(progress / 0.55)
                x = startX + (targetX - startX) * movement
                y = startY + 20 * movement
            } else {
                x = targetX
                y = startY + 20 + (targetY - startY - 20) * smooth((progress - 0.55) / 0.45)
            }
            if progress == 1 {
                x = targetX
                y = targetY
                phase = .walking
                pose = .walking
            } else {
                phase = .jumpingOff(startX: startX, targetX: targetX, startY: startY,
                                    targetY: targetY, elapsed: elapsed + dt)
            }
            return
        case .walking:
            break
        }

        walkUntilSleep -= dt
        walkUntilSit -= dt
        let isNearDock = dock.map {
            (frame.maxX <= $0.minX && $0.minX - frame.maxX <= 90)
                || (frame.minX >= $0.maxX && frame.minX - $0.maxX <= 90)
        } ?? false
        if walkUntilSleep <= 0, y == screen.minY, isNearDock {
            phase = .sitting(remaining: 1.5, thenSleep: true)
            pose = .sitting
            return
        }
        if walkUntilSit <= 0, y == screen.minY {
            phase = .sitting(remaining: Double.random(in: 2...5), thenSleep: false)
            pose = .sitting
            return
        }

        if x <= left, direction < 0 { direction = 1 }
        if x >= right, direction > 0 { direction = -1 }
        let isOnDock = dock.map { $0.intersects(screen) && y >= $0.maxY && $0.maxY > screen.minY } ?? false
        let currentSpeed = isOnDock ? speed * 1.5 : speed
        var nextX = min(max(x + direction * currentSpeed * CGFloat(dt), left), right)

        if let dock, dock.intersects(screen), dock.maxY > screen.minY {
            let onTop = y >= dock.maxY
            if onTop {
                let edge = direction > 0 ? dock.maxX - halfWidth : dock.minX + halfWidth
                let approachingEdge = direction > 0 ? nextX >= edge : nextX <= edge
                if approachingEdge {
                    x = edge
                    let landing = direction > 0 ? dock.maxX + halfWidth : dock.minX - halfWidth
                    phase = .jumpingOff(startX: x, targetX: landing, startY: y,
                                        targetY: screen.minY, elapsed: 0)
                    pose = .jumping
                    return
                }
                if nextX == left || nextX == right {
                    direction *= -1
                    nextX = x
                }
            } else if y == screen.minY {
                let approaching = direction > 0
                    ? x + halfWidth <= dock.minX && nextX + halfWidth >= dock.minX
                    : x - halfWidth >= dock.maxX && nextX - halfWidth <= dock.maxX
                if approaching {
                    let canCross = dock.minX - size.width >= screen.minX
                        && dock.maxX + size.width <= screen.maxX
                        && dock.width >= size.width
                        && dock.maxY + size.height + 20 <= screen.maxY
                    if canCross {
                        x = direction > 0 ? dock.minX - halfWidth : dock.maxX + halfWidth
                        let landing = direction > 0 ? dock.minX + halfWidth : dock.maxX - halfWidth
                        phase = .jumpingOn(startX: x, targetX: landing, startY: y,
                                           targetY: dock.maxY, elapsed: 0)
                        pose = .jumping
                    } else {
                        direction *= -1
                    }
                    return
                }
            }
        }
        x = nextX
    }

    private func smooth(_ progress: TimeInterval) -> CGFloat {
        let value = CGFloat(progress)
        return value * value * (3 - 2 * value)
    }
}
