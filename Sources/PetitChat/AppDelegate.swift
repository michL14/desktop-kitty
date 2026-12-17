import AppKit
import ChatCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let catView = CatView(frame: NSRect(origin: .zero, size: CatMotion.defaultSize))
    private let calendarMonitor = CalendarMonitor()
    private var panel: NSPanel!
    private var timer: Timer?
    private var motion: CatMotion?
    private var suspendedSleep: CatMotion?
    private var sleepHoverCounter = SleepHoverCounter()
    private var sleepContactTime: TimeInterval?
    private var walkCycle = WalkCycle()
    private var reminderPresentation = ReminderPresentation()
    private var screenFrame = CGRect.null
    private var dockFrame = CGRect.null
    private var lastTick = ProcessInfo.processInfo.systemUptime
    private var lastGeometryCheck = 0.0
    private let statusItem = NSMenuItem(title: "Recherche du Dock…", action: nil, keyEquivalent: "")
    private let calendarStatusItem = NSMenuItem(title: "Agenda : initialisation…", action: nil, keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        configureMenu()
        panel = NSPanel(contentRect: catView.frame, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.contentView = catView
        calendarMonitor.onStatusChange = { [weak self] status in self?.calendarStatusItem.title = status }

        if !DockGeometry.isAuthorized {
            let alert = NSAlert()
            alert.messageText = "Autoriser l’accès au Dock"
            alert.informativeText = "Petit Chat utilise l’accessibilité pour repérer les limites du Dock et ne jamais marcher dedans. Sans cette autorisation, le chat reste masqué. Activez Petit Chat dans Réglages Système > Confidentialité et sécurité > Accessibilité."
            alert.addButton(withTitle: "Continuer")
            alert.runModal()
            DockGeometry.requestAccess()
        }
        calendarMonitor.start()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        calendarMonitor.stop()
    }

    private func configureMenu() {
        let main = NSMenu()
        let item = NSMenuItem()
        main.addItem(item)
        let menu = NSMenu()
        statusItem.isEnabled = false
        menu.addItem(statusItem)
        calendarStatusItem.isEnabled = false
        menu.addItem(calendarStatusItem)
        let calendarItem = NSMenuItem(title: "Choisir l’agenda…", action: #selector(chooseCalendar), keyEquivalent: "")
        calendarItem.target = self
        menu.addItem(calendarItem)
        let dockItem = NSMenuItem(title: "Autoriser l’accès au Dock", action: #selector(requestAccess), keyEquivalent: "")
        dockItem.target = self
        menu.addItem(dockItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quitter Petit Chat", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.submenu = menu
        NSApp.mainMenu = main
    }

    @objc private func requestAccess() {
        DockGeometry.requestAccess()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func chooseCalendar() {
        calendarMonitor.chooseCalendarOrRequestAccess()
    }

    private func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let delta = now - lastTick
        lastTick = now
        let date = Date()
        calendarMonitor.updateIfNeeded(now: date)
        if now - lastGeometryCheck >= 0.25 {
            lastGeometryCheck = now
            refreshGeometry()
        }
        guard var currentMotion = motion else {
            if suspendedSleep != nil {
                sleepHoverCounter.pause()
            } else {
                sleepHoverCounter.reset()
            }
            return
        }
        let presentation = reminderPresentation.update(reminder: calendarMonitor.activeReminder(at: date), uptime: now)
        let isPausedForReminder = presentation != .normal
        let previousX = currentMotion.x
        let wasWalking = currentMotion.pose == .walking
        currentMotion.update(delta: delta, screen: screenFrame, dock: dockFrame, meetingActive: isPausedForReminder)
        if wasWalking && currentMotion.pose == .walking {
            walkCycle.advance(displacement: currentMotion.x - previousX)
        }
        if currentMotion.pose == .sleeping && !isPausedForReminder {
            let mouse = NSEvent.mouseLocation
            let local = NSPoint(x: mouse.x - currentMotion.frame.minX, y: mouse.y - currentMotion.frame.minY)
            if sleepHoverCounter.observe(isOverCat: catView.containsSleepingCat(local)) {
                currentMotion.wakeUp()
            }
            if sleepHoverCounter.didEnter {
                sleepContactTime = now
            }
        } else if currentMotion.pose == .sleeping {
            sleepHoverCounter.pause()
            sleepContactTime = nil
        } else {
            sleepHoverCounter.reset()
            sleepContactTime = nil
        }
        motion = currentMotion
        catView.pose = presentation == .sitting && currentMotion.pose != .jumping ? .sitting : currentMotion.pose
        catView.direction = currentMotion.direction
        catView.walkFrame = walkCycle.frame
        if case .meeting(let reminder) = presentation, currentMotion.pose != .jumping {
            catView.meetingReminder = reminder
        } else {
            catView.meetingReminder = nil
        }
        if let contact = sleepContactTime, currentMotion.pose == .sleeping,
           !isPausedForReminder, now - contact < 0.3 {
            let elapsed = now - contact
            catView.sleepShakeOffset = CGFloat(sin(elapsed * 60) * 2 * (1 - elapsed / 0.3))
        } else {
            catView.sleepShakeOffset = 0
        }
        var panelFrame = currentMotion.frame
        if catView.meetingReminder != nil {
            panelFrame.size.height += min(40, max(0, screenFrame.maxY - panelFrame.maxY))
        }
        panel.setFrame(panelFrame, display: true)
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    private func refreshGeometry() {
        guard DockGeometry.isAuthorized else {
            hideCat(status: "Autorisation d’accessibilité nécessaire")
            return
        }
        guard let screen = NSScreen.screens.first, let dock = DockGeometry.frame(on: screen) else {
            hideCat(status: "Position du Dock indisponible : chat masqué")
            return
        }
        let screenBounds = screen.frame
        if screenBounds == screenFrame, dock == dockFrame, motion != nil { return }

        let width = CatMotion.defaultSize.width
        let leftAvailable = dock.minX - screenBounds.minX >= width + 8
        let rightAvailable = screenBounds.maxX - dock.maxX >= width + 8
        guard leftAvailable || rightAvailable else {
            hideCat(status: "Pas assez de place à côté du Dock")
            return
        }
        screenFrame = screenBounds
        dockFrame = dock
        if var sleeping = motion.flatMap({ $0.pose == .sleeping ? $0 : nil }) ?? suspendedSleep {
            if !screenBounds.contains(sleeping.frame) || sleeping.frame.intersects(dock) {
                sleeping.relocateWhileSleeping(screen: screenBounds, startAtRight: !leftAvailable)
            }
            motion = sleeping
            suspendedSleep = nil
        } else {
            motion = CatMotion(screen: screenBounds, startAtRight: !leftAvailable)
        }
        statusItem.title = "Le chat se promène"
    }

    private func hideCat(status: String) {
        if let motion, motion.pose == .sleeping {
            suspendedSleep = motion
        }
        motion = nil
        screenFrame = .null
        dockFrame = .null
        statusItem.title = status
        panel.orderOut(nil)
    }
}
