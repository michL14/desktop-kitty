import AppKit
import ChatCore

final class CatView: NSView {
    var pose: CatPose = .walking { didSet { needsDisplay = true } }
    var direction: CGFloat = 1 { didSet { needsDisplay = true } }
    var walkFrame = 0 { didSet { needsDisplay = true } }
    var meetingReminder: MeetingReminder? { didSet { needsDisplay = true } }
    var sleepShakeOffset: CGFloat = 0 { didSet { needsDisplay = true } }

    private let images: [CatPose: NSImage] = [
        .jumping: loadImage("jump"),
        .sitting: loadImage("sit"),
        .sleeping: loadImage("sleep-zzz"),
        .curious: loadImage("curious"),
    ]
    private let walkImages = (1...6).map { loadImage("gait\($0)") }
    private let meetingImage = loadImage("meeting")

    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let image: NSImage
        if meetingReminder != nil {
            image = meetingImage
        } else if pose == .walking {
            image = walkImages[walkFrame]
        } else if let poseImage = images[pose] {
            image = poseImage
        } else {
            preconditionFailure("Missing image for \(pose)")
        }
        let destination = imageFrame(for: image)

        let transform = NSAffineTransform()
        let flip = direction < 0 && meetingReminder == nil && pose != .sleeping
        transform.translateX(by: flip ? bounds.width : 0, yBy: 0)
        transform.scaleX(by: flip ? -1 : 1, yBy: 1)
        if pose == .sleeping && meetingReminder == nil {
            transform.translateX(by: sleepShakeOffset, yBy: 0)
        }
        NSGraphicsContext.saveGraphicsState()
        transform.concat()
        NSGraphicsContext.current?.imageInterpolation = .none
        image.draw(in: destination)
        NSGraphicsContext.restoreGraphicsState()
        if let meetingReminder {
            drawMeetingBubble(minutes: meetingReminder.minutes)
        }
    }

    func containsSleepingCat(_ point: NSPoint) -> Bool {
        guard let image = images[.sleeping] else { return false }
        var catFrame = imageFrame(for: image)
        catFrame.size.height *= 0.7
        return catFrame.contains(point)
    }

    private func imageFrame(for image: NSImage) -> NSRect {
        let availableHeight = min(bounds.height, CatMotion.defaultSize.height)
        let scale = min(bounds.width / image.size.width, availableHeight / image.size.height)
        let width = image.size.width * scale
        let height = image.size.height * scale
        return NSRect(x: (bounds.width - width) / 2, y: 0, width: width, height: height)
    }

    private func drawMeetingBubble(minutes: Int) {
        let rect = NSRect(x: bounds.width - 66, y: bounds.height - 37, width: 64, height: 35)
        let bubble = NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4)
        NSColor.white.setFill()
        bubble.fill()
        NSColor.black.setStroke()
        bubble.lineWidth = 1.5
        bubble.stroke()
        let tail = NSBezierPath()
        tail.move(to: NSPoint(x: rect.minX + 8, y: rect.minY))
        tail.line(to: NSPoint(x: rect.minX + 3, y: rect.minY - 7))
        tail.line(to: NSPoint(x: rect.minX + 18, y: rect.minY))
        tail.close()
        NSColor.white.setFill()
        tail.fill()
        NSColor.black.setStroke()
        tail.stroke()
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: 8),
            .foregroundColor: NSColor.black,
            .paragraphStyle: paragraph,
        ]
        ("Réunion\ndans \(minutes) min !" as NSString).draw(in: rect.insetBy(dx: 2, dy: 3), withAttributes: attributes)
    }

    private static func loadImage(_ name: String) -> NSImage {
        let resources: Bundle
        if Bundle.main.bundleURL.pathExtension == "app" {
            guard let url = Bundle.main.url(forResource: "PetitChat_PetitChat", withExtension: "bundle"),
                  let bundle = Bundle(url: url) else {
                preconditionFailure("Missing cat resource bundle")
            }
            resources = bundle
        } else {
            resources = Bundle.module
        }
        guard let url = resources.url(forResource: name, withExtension: "png"),
              let image = NSImage(contentsOf: url) else {
            preconditionFailure("Missing cat image: \(name).png")
        }
        return image
    }
}
