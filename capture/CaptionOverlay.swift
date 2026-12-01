// Floating caption bar. Reads JSON lines on stdin:
//   {"type": "partial" | "final" | "status", "text": "..."}
// Borderless, always on top, visible on every Space including full-screen
// Zoom/Teams. Drag to move · scroll to resize text · double-click or × to quit.
//
// Build: swiftc -O -o bin/arabica-overlay capture/CaptionOverlay.swift

import AppKit

// args: history-lines font-size status-text badge-text ["rec"]
let badgeArg = CommandLine.arguments.count > 4 ? CommandLine.arguments[4] : ""
let recArg = CommandLine.arguments.count > 5 && CommandLine.arguments[5] == "rec"
let historyArg = CommandLine.arguments.dropFirst().first.flatMap(Int.init) ?? 2
var fontSize: CGFloat = CommandLine.arguments.dropFirst(2).first.flatMap(Double.init).map { CGFloat($0) } ?? 26

final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
}

final class CaptionView: NSView {
    var onScroll: ((CGFloat) -> Void)?
    var onDoubleClick: (() -> Void)?
    override func scrollWheel(with e: NSEvent) { onScroll?(e.scrollingDeltaY) }
    override func mouseDown(with e: NSEvent) {
        if e.clickCount == 2 { onDoubleClick?() } else { window?.performDrag(with: e) }
    }
}

final class Controller: NSObject, NSApplicationDelegate {
    var panel: Panel!
    let label = NSTextField(wrappingLabelWithString: "")
    var lines: [String] = []
    var partial = ""
    var status = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "Arabica · listening…"

    func applicationDidFinishLaunching(_ n: Notification) {
        let screen = NSScreen.main!.visibleFrame
        let w = screen.width * 0.7
        let h = fontSize * 1.6 * CGFloat(historyArg + 2) + 40
        let frame = NSRect(x: screen.midX - w / 2, y: screen.minY + 40, width: w, height: h)

        panel = Panel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                      backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false

        let content = CaptionView(frame: NSRect(origin: .zero, size: frame.size))
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor(white: 0.06, alpha: 0.88).cgColor
        content.layer?.cornerRadius = 18
        content.layer?.borderWidth = 1
        content.layer?.borderColor = NSColor(white: 1, alpha: 0.10).cgColor
        content.onScroll = { [weak self] dy in
            guard dy != 0 else { return }
            fontSize = max(12, min(64, fontSize + (dy > 0 ? 1 : -1)))
            self?.render()
        }
        content.onDoubleClick = { NSApp.terminate(nil) }
        panel.contentView = content

        label.isEditable = false
        label.isSelectable = false
        label.drawsBackground = false
        label.isBordered = false
        label.alignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(label)

        let close = NSButton(title: "×", target: NSApp, action: #selector(NSApplication.terminate(_:)))
        close.isBordered = false
        close.attributedTitle = NSAttributedString(string: "×", attributes: [
            .foregroundColor: NSColor(white: 0.55, alpha: 1), .font: NSFont.systemFont(ofSize: 18)])
        close.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(close)

        // Top-left badge: "☕ ARABIC → ENGLISH" and a red REC dot when recording.
        let badge = NSTextField(labelWithString: "")
        let b = NSMutableAttributedString(string: "☕︎  " + badgeArg.uppercased(), attributes: [
            .font: NSFont.systemFont(ofSize: 10.5, weight: .semibold),
            .foregroundColor: NSColor(red: 0.85, green: 0.70, blue: 0.52, alpha: 1),
            .kern: 0.8])
        if recArg {
            b.append(NSAttributedString(string: "    ● REC", attributes: [
                .font: NSFont.systemFont(ofSize: 10.5, weight: .bold),
                .foregroundColor: NSColor.systemRed, .kern: 0.8]))
        }
        badge.attributedStringValue = b
        badge.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(badge)

        NSLayoutConstraint.activate([
            badge.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 16),
            badge.topAnchor.constraint(equalTo: content.topAnchor, constant: 9),
            label.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28),
            label.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -28),
            label.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -14),
            label.topAnchor.constraint(greaterThanOrEqualTo: content.topAnchor, constant: 26),
            close.topAnchor.constraint(equalTo: content.topAnchor, constant: 4),
            close.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -8),
        ])
        // Clip old lines off the top rather than growing the window.
        label.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        content.layer?.masksToBounds = true

        render()
        panel.orderFrontRegardless()
        readStdin()
    }

    func render() {
        let s = NSMutableAttributedString()
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        para.paragraphSpacing = fontSize * 0.25
        func add(_ t: String, _ font: NSFont, _ color: NSColor) {
            if s.length > 0 { s.append(NSAttributedString(string: "\n")) }
            s.append(NSAttributedString(string: t, attributes: [
                .font: font, .foregroundColor: color, .paragraphStyle: para]))
        }
        let regular = NSFont.systemFont(ofSize: fontSize * 0.85)
        let bold = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
        let italic = NSFontManager.shared.convert(NSFont.systemFont(ofSize: fontSize), toHaveTrait: .italicFontMask)

        if lines.isEmpty && partial.isEmpty {
            add(status, NSFont.systemFont(ofSize: fontSize * 0.7), NSColor(white: 0.6, alpha: 1))
        }
        for (i, l) in lines.enumerated() {
            let newest = i == lines.count - 1 && partial.isEmpty
            add(l, newest ? bold : regular, newest ? .white : NSColor(white: 0.78, alpha: 1))
        }
        if !partial.isEmpty { add(partial, italic, NSColor(white: 0.62, alpha: 1)) }
        label.attributedStringValue = s
    }

    func handle(_ line: String) {
        guard let data = line.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = obj["type"] as? String else { return }
        let text = (obj["text"] as? String) ?? ""
        switch type {
        case "partial": partial = text
        case "final":
            partial = ""
            if !text.isEmpty { lines.append(text) }
        case "status":
            lines.append(text)
        default: return
        }
        if lines.count > historyArg { lines.removeFirst(lines.count - historyArg) }
        render()
    }

    func readStdin() {
        Thread.detachNewThread {
            while let line = readLine() {
                DispatchQueue.main.async { self.handle(line) }
            }
            DispatchQueue.main.async { NSApp.terminate(nil) }  // parent exited
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)  // no Dock icon
let controller = Controller()
app.delegate = controller
app.run()
