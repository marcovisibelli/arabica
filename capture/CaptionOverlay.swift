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

/// Caption area: rows are pinned to the bottom and grow upward; older rows
/// scroll off the top under a fade.
final class ClipView: NSView {
    let fade = CAGradientLayer()
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = true
        fade.colors = [NSColor.black.cgColor, NSColor.black.cgColor, NSColor.clear.cgColor]
        fade.locations = [0, 0.66, 1]
        fade.startPoint = CGPoint(x: 0.5, y: 0)  // layer y grows upward: bottom opaque, top clear
        fade.endPoint = CGPoint(x: 0.5, y: 1)
        layer?.mask = fade
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layout() {
        super.layout()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        fade.frame = bounds
        CATransaction.commit()
    }
    // Let clicks and scrolls fall through to the caption view (drag, resize).
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
}

enum RowKind { case final, partial, status }

final class Row {
    let field = NSTextField(wrappingLabelWithString: "")
    var kind: RowKind
    var text: String
    init(_ kind: RowKind, _ text: String) {
        self.kind = kind
        self.text = text
        field.isEditable = false
        field.isSelectable = false
        field.drawsBackground = false
        field.isBordered = false
        field.alignment = .center
        field.translatesAutoresizingMaskIntoConstraints = false
        field.setContentCompressionResistancePriority(.required, for: .vertical)
    }
}

final class Controller: NSObject, NSApplicationDelegate {
    var panel: Panel!
    let clip = ClipView(frame: .zero)
    let stack = NSStackView()
    var rows: [Row] = []
    let visibleLines = max(1, historyArg) + 1  // older lines + the current one
    let keepRows = max(1, historyArg) + 4      // a few more scroll out under the fade
    var status = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "Arabica · listening…"

    var lineHeight: CGFloat { ceil(fontSize * 1.25) }
    func panelHeight() -> CGFloat { 34 + lineHeight * CGFloat(visibleLines) + fontSize * 0.25 * CGFloat(visibleLines - 1) + 22 }

    func applicationDidFinishLaunching(_ n: Notification) {
        let screen = NSScreen.main!.visibleFrame
        let w = min(screen.width * 0.62, 1100)
        let frame = NSRect(x: screen.midX - w / 2, y: screen.minY + 48, width: w, height: panelHeight())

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
        content.layer?.cornerRadius = 20
        content.layer?.borderWidth = 1
        content.layer?.borderColor = NSColor(white: 1, alpha: 0.10).cgColor
        content.layer?.masksToBounds = true
        content.onScroll = { [weak self] dy in
            guard dy != 0 else { return }
            fontSize = max(12, min(64, fontSize + (dy > 0 ? 1 : -1)))
            self?.fontChanged()
        }
        content.onDoubleClick = { NSApp.terminate(nil) }
        panel.contentView = content

        let close = NSButton(title: "×", target: NSApp, action: #selector(NSApplication.terminate(_:)))
        close.isBordered = false
        close.attributedTitle = NSAttributedString(string: "×", attributes: [
            .foregroundColor: NSColor(white: 0.55, alpha: 1), .font: NSFont.systemFont(ofSize: 18)])
        close.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(close)

        // Top-center badge: "☕ ARABIC → ENGLISH" and a red REC dot when recording.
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

        clip.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(clip)
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = fontSize * 0.25
        stack.wantsLayer = true
        stack.translatesAutoresizingMaskIntoConstraints = false
        clip.addSubview(stack)

        NSLayoutConstraint.activate([
            badge.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            badge.topAnchor.constraint(equalTo: content.topAnchor, constant: 10),
            close.centerYAnchor.constraint(equalTo: badge.centerYAnchor),
            close.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -10),
            clip.topAnchor.constraint(equalTo: content.topAnchor, constant: 30),
            clip.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -18),
            clip.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 48),
            clip.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -48),
            // pinned to the bottom, free to grow upward past the top edge
            stack.bottomAnchor.constraint(equalTo: clip.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: clip.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: clip.trailingAnchor),
        ])

        append(Row(.status, status), animated: false)
        panel.orderFrontRegardless()
        readStdin()
    }

    // MARK: rows

    func style(_ row: Row, age: Int) {
        let font: NSFont
        let color: NSColor
        switch row.kind {
        case .status:
            font = NSFont.systemFont(ofSize: fontSize * 0.7)
            color = NSColor(white: 0.6, alpha: 1)
        case .partial:
            font = NSFont.systemFont(ofSize: fontSize, weight: .medium)
            color = NSColor(white: 1, alpha: 0.62)
        case .final:
            font = NSFont.systemFont(ofSize: fontSize, weight: .medium)
            color = NSColor(white: 1, alpha: age == 0 ? 1 : max(0.38, 0.72 - 0.14 * CGFloat(age - 1)))
        }
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        para.lineBreakMode = .byWordWrapping
        row.field.attributedStringValue = NSAttributedString(string: row.text, attributes: [
            .font: font, .foregroundColor: color, .paragraphStyle: para])
    }

    func restyle() {
        // age 0 = newest finished line (a live partial below it doesn't age it)
        var age = 0
        for row in rows.reversed() {
            if row.kind == .partial { style(row, age: 0); continue }
            style(row, age: age)
            age += 1
        }
    }

    func append(_ row: Row, animated: Bool = true) {
        rows.append(row)
        stack.addArrangedSubview(row.field)
        row.field.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        if animated {
            row.field.alphaValue = 0
            NSAnimationContext.runAnimationGroup { $0.duration = 0.35; row.field.animator().alphaValue = 1 }
        }
    }

    func remove(_ row: Row) {
        stack.removeArrangedSubview(row.field)
        row.field.removeFromSuperview()
        rows.removeAll { $0 === row }
    }

    /// Applies a change and slides the stack up from where it was, so new text
    /// rises from the bottom and older lines scroll toward the top.
    func update(_ change: () -> Void) {
        while rows.count > keepRows { remove(rows[0]) }  // off-screen already
        clip.layoutSubtreeIfNeeded()
        let before = stack.frame.height
        change()
        while rows.count > keepRows { remove(rows[0]) }
        restyle()
        clip.layoutSubtreeIfNeeded()
        let delta = stack.frame.height - before
        guard delta > 0.5, let layer = stack.layer else { return }
        let a = CABasicAnimation(keyPath: "transform.translation.y")
        a.fromValue = -delta
        a.toValue = 0
        a.duration = 0.32
        a.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(a, forKey: "scroll")
    }

    func fontChanged() {
        stack.spacing = fontSize * 0.25
        restyle()
        var f = panel.frame
        f.size.height = panelHeight()
        panel.setFrame(f, display: true)
    }

    func handle(_ line: String) {
        guard let data = line.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = obj["type"] as? String else { return }
        let text = ((obj["text"] as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        update {
            // the "Listening…" hint goes away once captions start
            if type != "status", let first = rows.first, first.kind == .status, rows.count == 1 { remove(first) }
            let last = rows.last
            switch type {
            case "partial":
                guard !text.isEmpty else { return }
                if let last, last.kind == .partial { last.text = text } else { append(Row(.partial, text)) }
            case "final":
                if let last, last.kind == .partial {
                    if text.isEmpty { remove(last) } else { last.kind = .final; last.text = text }
                } else if !text.isEmpty {
                    append(Row(.final, text))
                }
            case "status":
                if let last, last.kind == .partial { remove(last) }
                append(Row(.status, text))
            default: return
            }
        }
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
