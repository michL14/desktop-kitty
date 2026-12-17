import AppKit
import ChatCore
import EventKit

final class CalendarMonitor {
    private let store = EKEventStore()
    private let selectionKey = "selectedCalendarIdentifier"
    private var eventStarts: [Date] = []
    private var nextRefresh = Date.distantPast
    private var observer: NSObjectProtocol?
    var onStatusChange: ((String) -> Void)?

    func start() {
        observer = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged, object: store, queue: .main
        ) { [weak self] _ in
            self?.refresh()
        }
        let status = EKEventStore.authorizationStatus(for: .event)
        if status == .notDetermined {
            requestAccess()
        } else if hasAccess {
            if selectedCalendar == nil, UserDefaults.standard.string(forKey: selectionKey) == nil {
                chooseCalendar()
            } else {
                refresh()
            }
        } else {
            onStatusChange?("Agenda : accès refusé ou indisponible")
        }
    }

    func stop() {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    func chooseCalendarOrRequestAccess() {
        if hasAccess {
            chooseCalendar()
        } else if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
            requestAccess()
        } else if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }

    func updateIfNeeded(now: Date) {
        if now >= nextRefresh { refresh(now: now) }
    }

    func activeReminder(at now: Date) -> MeetingReminder? {
        MeetingReminder.active(at: now, eventStarts: eventStarts)
    }

    private var hasAccess: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(macOS 14.0, *) {
            return status == .fullAccess
        }
        return status == .authorized
    }

    private var selectedCalendar: EKCalendar? {
        guard let identifier = UserDefaults.standard.string(forKey: selectionKey) else { return nil }
        return store.calendar(withIdentifier: identifier)
    }

    private func requestAccess() {
        let completion: (Bool, Error?) -> Void = { [weak self] granted, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if let error { NSLog("Accès à l’agenda impossible : %@", error.localizedDescription) }
                if granted && self.hasAccess {
                    if self.selectedCalendar == nil,
                       UserDefaults.standard.string(forKey: self.selectionKey) == nil {
                        self.chooseCalendar()
                    } else {
                        self.refresh()
                    }
                } else {
                    self.eventStarts = []
                    self.onStatusChange?("Agenda : accès refusé ou indisponible")
                }
            }
        }
        if #available(macOS 14.0, *) {
            store.requestFullAccessToEvents(completion: completion)
        } else {
            store.requestAccess(to: .event, completion: completion)
        }
    }

    private func chooseCalendar() {
        let calendars = store.calendars(for: .event).sorted {
            ($0.source.title, $0.title) < ($1.source.title, $1.title)
        }
        guard !calendars.isEmpty else {
            onStatusChange?("Agenda : aucun calendrier disponible")
            return
        }
        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 430, height: 26), pullsDown: false)
        popup.addItem(withTitle: "Sélectionner un agenda…")
        for calendar in calendars {
            popup.addItem(withTitle: "\(calendar.source.title) — \(calendar.title)")
        }
        let alert = NSAlert()
        alert.messageText = "Choisir l’agenda Google"
        alert.informativeText = "Choisis uniquement ton agenda Google synchronisé dans Calendrier macOS. Seuls les événements de cet agenda seront lus."
        alert.accessoryView = popup
        alert.addButton(withTitle: "Utiliser cet agenda")
        alert.addButton(withTitle: "Plus tard")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn, popup.indexOfSelectedItem > 0 else {
            refresh()
            return
        }
        let calendar = calendars[popup.indexOfSelectedItem - 1]
        UserDefaults.standard.set(calendar.calendarIdentifier, forKey: selectionKey)
        refresh()
    }

    private func refresh(now: Date = Date()) {
        nextRefresh = now.addingTimeInterval(30)
        guard hasAccess else {
            eventStarts = []
            onStatusChange?("Agenda : accès refusé ou indisponible")
            return
        }
        guard let calendar = selectedCalendar else {
            eventStarts = []
            onStatusChange?(UserDefaults.standard.string(forKey: selectionKey) == nil
                ? "Agenda : aucun calendrier sélectionné"
                : "Agenda sélectionné introuvable")
            return
        }
        let predicate = store.predicateForEvents(
            withStart: now.addingTimeInterval(-86_400),
            end: now.addingTimeInterval(630),
            calendars: [calendar]
        )
        eventStarts = store.events(matching: predicate)
            .filter { $0.status != .canceled && $0.startDate > now }
            .map(\.startDate)
        onStatusChange?("Agenda : \(calendar.source.title) — \(calendar.title)")
    }
}
