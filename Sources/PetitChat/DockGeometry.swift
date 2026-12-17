import AppKit
import ApplicationServices

enum DockGeometry {
    static var isAuthorized: Bool { AXIsProcessTrusted() }

    static func requestAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func frame(on screen: NSScreen) -> CGRect? {
        guard isAuthorized,
              let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first,
              let primary = NSScreen.screens.first else { return nil }
        let application = AXUIElementCreateApplication(dock.processIdentifier)
        return findDockList(in: application, screen: screen.frame, primaryTop: primary.frame.maxY, depth: 0)
    }

    private static func findDockList(
        in element: AXUIElement,
        screen: CGRect,
        primaryTop: CGFloat,
        depth: Int
    ) -> CGRect? {
        guard depth < 5 else { return nil }
        var role: CFTypeRef?
        if AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role) == .success,
           role as? String == kAXListRole as String,
           let rect = rectangle(of: element, primaryTop: primaryTop),
           rect.width > 40, rect.height > 10, rect.width < screen.width,
           rect.intersects(screen), rect.minY <= screen.minY + 20 {
            return rect.insetBy(dx: -4, dy: -4)
        }
        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children) == .success,
              let elements = children as? [AXUIElement] else { return nil }
        for child in elements {
            if let rect = findDockList(in: child, screen: screen, primaryTop: primaryTop, depth: depth + 1) {
                return rect
            }
        }
        return nil
    }

    private static func rectangle(of element: AXUIElement, primaryTop: CGFloat) -> CGRect? {
        var position: CFTypeRef?
        var size: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &position) == .success,
              AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &size) == .success,
              let position, let size,
              CFGetTypeID(position) == AXValueGetTypeID(),
              CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        var dimensions = CGSize.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &point),
              AXValueGetValue(size as! AXValue, .cgSize, &dimensions) else { return nil }
        return CGRect(x: point.x, y: primaryTop - point.y - dimensions.height,
                      width: dimensions.width, height: dimensions.height)
    }
}
