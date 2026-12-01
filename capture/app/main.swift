// Arabica menu bar app: pick the spoken language, toggle recording, start/stop
// captions. It runs the Python engine (.venv/bin/arabica) as a child process;
// the engine shows the caption bar and writes sessions/<date>/.
//
// Built into Arabica.app by ./build.sh together with ControlView.swift.

import AppKit
import ServiceManagement
import SwiftUI

enum Lang: String, CaseIterable {
    case ar, it, auto
    var title: String {
        switch self {
        case .ar: return "Arabic"
        case .it: return "Italian"
        case .auto: return "Auto-detect (Arabic / Italian)"
        }
    }
    var short: String {
        switch self {
        case .ar: return "Arabic"
        case .it: return "Italian"
        case .auto: return "Arabic / Italian"
        }
    }
}

enum EngineState: Equatable {
    case idle, loading, live, failed(String)
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let defaults = UserDefaults.standard
    var statusItem: NSStatusItem!
    var engine: Process?
    var stoppingForRestart = false
    var state: EngineState = .idle { didSet { refresh() } }
    var lastSession: URL?
    var logHandle: FileHandle?

    lazy var root: URL = {
        if let p = Bundle.main.object(forInfoDictionaryKey: "ArabicaProjectRoot") as? String {
            return URL(fileURLWithPath: p)
        }
        return Bundle.main.bundleURL.deletingLastPathComponent()
    }()
    var sessionsDir: URL { root.appendingPathComponent("sessions") }

    var lang: Lang {
        get { Lang(rawValue: defaults.string(forKey: "lang") ?? "") ?? .ar }
        set { defaults.set(newValue.rawValue, forKey: "lang") }
    }
    var record: Bool {
        get { defaults.bool(forKey: "record") }
        set { defaults.set(newValue, forKey: "record") }
    }

    // MARK: lifecycle

    func applicationDidFinishLaunching(_ n: Notification) {
        // New menu bar icons go to the far left of the icon area, which on a
        // crowded notched Mac is hidden behind the notch. Ask for a slot near
        // the clock instead (points from the right edge); ⌘-drag overrides it.
        let posKey = "NSStatusItem Preferred Position ArabicaStatusItem"
        if defaults.object(forKey: posKey) == nil { defaults.set(260, forKey: posKey) }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.autosaveName = "ArabicaStatusItem"
        wireModel()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        refresh()
        installReopenHandler()
        // Show the control window when opened by hand, not when started at login.
        let ev = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = ev?.eventID == AEEventID(kAEOpenApplication)
            && ev?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
               == OSType(keyAELaunchedAsLogInItem)
        if !atLogin { showWindow() }
        let env = ProcessInfo.processInfo.environment
        if env["ARABICA_AUTOSTART"] == "1" { startEngine() }
        if env["ARABICA_SHOWMENU"] == "1" {  // used to take README screenshots
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.statusItem.button?.performClick(nil) }
        }
    }

    func applicationWillTerminate(_ n: Notification) {
        stopEngine(wait: true)
    }

    func menuNeedsUpdate(_ menu: NSMenu) { buildMenu(menu) }

    // Opening Arabica again (Finder, Spotlight, `open`) pops the menu up at the
    // mouse pointer — works even when the menu bar icon is hidden by the notch.
    func installReopenHandler() {
        NSAppleEventManager.shared().setEventHandler(
            self, andSelector: #selector(handleReopen(_:reply:)),
            forEventClass: AEEventClass(kCoreEventClass), andEventID: AEEventID(kAEReopenApplication))
    }

    @objc func handleReopen(_ event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
        DispatchQueue.main.async { self.showWindow() }
    }

    // MARK: control window (same controls as the menu; reachable even if the
    // menu bar icon is hidden behind the notch)

    var window: NSWindow?
    let model = Model()

    func wireModel() {
        model.onLang = { [weak self] l in
            guard let self, l != self.lang else { return }
            self.lang = l
            self.restartIfRunning()
            self.refresh()
        }
        model.onRecord = { [weak self] on in
            guard let self, on != self.record else { return }
            self.toggleRecord()
        }
        model.onToggle = { [weak self] in self?.toggleEngine() }
        model.onOpenSessions = { [weak self] in self?.openSessions() }
        model.onOpenLast = { [weak self] in self?.openLastSession() }
        model.onPermissions = { NSWorkspace.shared.open(URL(string:
            "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!) }
    }

    @objc func showWindow() {
        if window == nil {
            let host = NSHostingController(rootView: ControlView(m: model))
            let w = NSWindow(contentViewController: host)
            w.styleMask = [.titled, .closable, .fullSizeContentView]
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.title = "Arabica"
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    // MARK: menu

    func buildMenu(_ menu: NSMenu) {
        menu.removeAllItems()

        let status = NSMenuItem(title: statusText(), action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)

        let running = state == .loading || state == .live
        let toggle = NSMenuItem(title: running ? "Stop Captions" : "Start Captions",
                                action: #selector(toggleEngine), keyEquivalent: "s")
        toggle.target = self
        menu.addItem(toggle)
        menu.addItem(.separator())

        let header = NSMenuItem(title: "Spoken language", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for l in Lang.allCases {
            let item = NSMenuItem(title: l.title, action: #selector(pickLang(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = l.rawValue
            item.state = l == lang ? .on : .off
            item.indentationLevel = 1
            menu.addItem(item)
        }
        let target = NSMenuItem(title: "Captions in: English", action: nil, keyEquivalent: "")
        target.isEnabled = false
        menu.addItem(target)
        menu.addItem(.separator())

        let rec = NSMenuItem(title: "Record Audio + Original Text", action: #selector(toggleRecord),
                             keyEquivalent: "r")
        rec.target = self
        rec.state = record ? .on : .off
        menu.addItem(rec)

        let show = NSMenuItem(title: "Show Arabica Window…", action: #selector(showWindow), keyEquivalent: ",")
        show.target = self
        menu.addItem(show)

        let openLast = NSMenuItem(title: "Open Last Session", action: #selector(openLastSession),
                                  keyEquivalent: "")
        openLast.target = self
        openLast.isEnabled = latestSession() != nil
        menu.addItem(openLast)

        let openAll = NSMenuItem(title: "Open Sessions Folder", action: #selector(openSessions),
                                 keyEquivalent: "o")
        openAll.target = self
        menu.addItem(openAll)
        menu.addItem(.separator())

        let login = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        let log = NSMenuItem(title: "Show Log", action: #selector(showLog), keyEquivalent: "")
        log.target = self
        menu.addItem(log)

        let quit = NSMenuItem(title: "Quit Arabica", action: #selector(NSApplication.terminate(_:)),
                              keyEquivalent: "q")
        menu.addItem(quit)
    }

    func statusText() -> String {
        switch state {
        case .idle: return "Arabica — stopped"
        case .loading: return "Starting… (loading model)"
        case .live: return record ? "● Live & recording — \(lang.short) → English"
                                  : "Live — \(lang.short) → English"
        case .failed(let why): return "⚠︎ \(why)"
        }
    }

    func refresh() {
        guard let button = statusItem?.button else { return }
        let running = state == .loading || state == .live
        let name = running ? "captions.bubble.fill" : "captions.bubble"
        let img = NSImage(systemSymbolName: name, accessibilityDescription: "Arabica")
        img?.isTemplate = true
        button.image = img
        button.contentTintColor = (state == .live && record) ? .systemRed : nil
        button.appearsDisabled = state == .loading
        button.toolTip = statusText()

        model.lang = lang
        model.record = record
        model.state = state
        model.hasSessions = latestSession() != nil
    }

    // MARK: actions

    @objc func toggleEngine() {
        if engine != nil { stopEngine() } else { startEngine() }
    }

    @objc func pickLang(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let l = Lang(rawValue: raw),
              l != lang else { return }
        lang = l
        restartIfRunning()
    }

    @objc func toggleRecord() {
        record.toggle()
        restartIfRunning()
        refresh()
    }

    @objc func openSessions() {
        try? FileManager.default.createDirectory(at: sessionsDir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(sessionsDir)
    }

    @objc func openLastSession() {
        if let s = lastSession ?? latestSession() { NSWorkspace.shared.open(s) }
    }

    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            alert("Couldn't change login item", error.localizedDescription)
        }
    }

    @objc func showLog() { NSWorkspace.shared.open(logURL) }

    // MARK: engine

    var logURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/Arabica.log")
    }

    func latestSession() -> URL? {
        let items = (try? FileManager.default.contentsOfDirectory(
            at: sessionsDir, includingPropertiesForKeys: nil)) ?? []
        return items.filter { $0.hasDirectoryPath }.max { $0.lastPathComponent < $1.lastPathComponent }
    }

    func restartIfRunning() {
        guard engine != nil else { return }
        stoppingForRestart = true
        stopEngine(wait: true)
        stoppingForRestart = false
        startEngine()
    }

    func startEngine() {
        let exe = root.appendingPathComponent(".venv/bin/arabica")
        guard FileManager.default.isExecutableFile(atPath: exe.path) else {
            state = .failed("Engine not installed")
            alert("Arabica engine not found",
                  "Expected \(exe.path).\nRun ./build.sh in \(root.path) first.")
            return
        }
        var args = ["--from", lang.rawValue]
        if record { args.append("--record") }

        let p = Process()
        p.executableURL = exe
        p.arguments = args
        p.currentDirectoryURL = root
        var env = ProcessInfo.processInfo.environment
        env["PYTHONUNBUFFERED"] = "1"
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:" + (env["PATH"] ?? "")
        p.environment = env

        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        FileManager.default.createFile(atPath: logURL.path, contents: nil)
        logHandle = try? FileHandle(forWritingTo: logURL)
        logHandle?.write("=== \(Date()) arabica \(args.joined(separator: " "))\n".data(using: .utf8)!)

        var buffer = ""
        pipe.fileHandleForReading.readabilityHandler = { [weak self] h in
            let data = h.availableData
            guard !data.isEmpty, let chunk = String(data: data, encoding: .utf8) else { return }
            self?.logHandle?.write(data)
            buffer += chunk.replacingOccurrences(of: "\r", with: "\n")
            while let nl = buffer.firstIndex(of: "\n") {
                let line = String(buffer[..<nl])
                buffer = String(buffer[buffer.index(after: nl)...])
                DispatchQueue.main.async { self?.engineSaid(line) }
            }
        }
        p.terminationHandler = { [weak self] proc in
            pipe.fileHandleForReading.readabilityHandler = nil
            DispatchQueue.main.async { self?.engineExited(proc) }
        }

        do {
            try p.run()
            engine = p
            state = .loading
        } catch {
            state = .failed("Couldn't start engine")
            alert("Couldn't start Arabica", error.localizedDescription)
        }
    }

    func engineSaid(_ line: String) {
        if line.hasPrefix("Ready") {
            state = .live
        } else if line.hasPrefix("Saving to ") {
            let path = line.dropFirst("Saving to ".count)
                .components(separatedBy: "  (").first ?? ""
            lastSession = URL(fileURLWithPath: path)
        } else if line.contains("Screen & System Audio Recording") || line.contains("failed to start") {
            state = .failed("Needs Screen & System Audio Recording permission")
            stopEngine()
            permissionAlert()
        }
    }

    func engineExited(_ proc: Process) {
        guard proc === engine else { return }
        engine = nil
        try? logHandle?.close()
        logHandle = nil
        if stoppingForRestart { return }
        if case .failed = state { return }
        // 0 = normal exit (caption bar closed); SIGINT/SIGTERM = we stopped it
        let normal = proc.terminationStatus == 0 || proc.terminationReason == .uncaughtSignal
        state = normal ? .idle : .failed("Engine stopped unexpectedly — see Show Log")
    }

    func stopEngine(wait: Bool = false) {
        guard let p = engine, p.isRunning else { engine = nil; return }
        p.interrupt()  // SIGINT -> engine closes the session files cleanly
        if wait {
            let deadline = Date().addingTimeInterval(4)
            while p.isRunning && Date() < deadline { usleep(50_000) }
            if p.isRunning { p.terminate() }
            p.waitUntilExit()
            engine = nil
            if !stoppingForRestart { state = .idle }
        }
    }

    // MARK: alerts

    func alert(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }

    func permissionAlert() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = "Arabica needs permission to hear system audio"
        a.informativeText = "Open System Settings → Privacy & Security → Screen & System Audio Recording, turn on Arabica, then quit and reopen Arabica."
        a.addButton(withTitle: "Open System Settings")
        a.addButton(withTitle: "Later")
        if a.runModal() == .alertFirstButtonReturn {
            NSWorkspace.shared.open(URL(string:
                "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)  // menu bar only, no Dock icon
let delegate = AppDelegate()
app.delegate = delegate
app.run()
