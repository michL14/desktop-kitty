import Foundation

public enum MeetingReminder: Equatable {
    case tenMinutes
    case fiveMinutes

    public var minutes: Int {
        switch self {
        case .tenMinutes: return 10
        case .fiveMinutes: return 5
        }
    }

    public static func active(at now: Date, eventStarts: [Date]) -> MeetingReminder? {
        if eventStarts.contains(where: { start in
            let remaining = start.timeIntervalSince(now)
            return remaining > 0 && remaining <= 300
        }) {
            return .fiveMinutes
        }
        if eventStarts.contains(where: { start in
            let remaining = start.timeIntervalSince(now)
            return remaining > 540 && remaining <= 600
        }) {
            return .tenMinutes
        }
        return nil
    }
}

public enum ReminderPresentationState: Equatable {
    case normal
    case sitting
    case meeting(MeetingReminder)
}

public struct ReminderPresentation {
    private var previous: MeetingReminder?
    private var sittingUntil: TimeInterval?

    public init() {}

    public mutating func update(reminder: MeetingReminder?, uptime: TimeInterval) -> ReminderPresentationState {
        if previous == .tenMinutes && reminder == nil {
            sittingUntil = uptime + 2
        } else if reminder != nil {
            sittingUntil = nil
        }
        previous = reminder
        if let reminder { return .meeting(reminder) }
        if let sittingUntil, uptime < sittingUntil { return .sitting }
        sittingUntil = nil
        return .normal
    }
}
