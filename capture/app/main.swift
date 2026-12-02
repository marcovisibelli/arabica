// Arabica menu bar app: pick the spoken language, toggle recording, start/stop
// captions. It runs the Python engine (.venv/bin/arabica) as a child process;
// the engine shows the caption bar and writes sessions/<date>/.
//
// Built into Arabica.app by ./build.sh together with ControlView.swift.

import AppKit
import AVFoundation
import ServiceManagement
import SwiftUI

enum Lang: String, CaseIterable {
    case ar, it, es, pt, zh, ja, en, auto
    var title: String {
        switch self {
        case .auto: return "Auto-detect"
        default: return short
        }
    }
    var short: String {
        switch self {
        case .ar: return "Arabic"
        case .it: return "Italian"
        case .es: return "Spanish"
        case .pt: return "Portuguese"
        case .zh: return "Chinese"
        case .ja: return "Japanese"
        case .en: return "English"
        case .auto: return "Any language"
        }
    }
}

enum EngineState: Equatable {
    case idle, installing, loading, live, failed(String)
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let defaults = UserDefaults.standard
    var statusItem: NSStatusItem!
    var engine: Process?
    var stoppingForRestart = false
    var state: EngineState = .idle { didSet { refresh() } }
    var lastSession: URL?
    var logHandle: FileHandle?

    // Built by ./build.sh from a checkout: Info.plist names the project folder and
    // the engine runs from there. Released build (scripts/release.sh): the engine,
    // helpers and uv are inside the app, and Python is installed on first start.
    lazy var devRoot: URL? = {
        guard let p = Bundle.main.object(forInfoDictionaryKey: "ArabicaProjectRoot") as? String
        else { return nil }
        return URL(fileURLWithPath: p)
    }()
    var res: URL { Bundle.main.resourceURL! }
    lazy var support: URL = {
        let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Arabica")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()
    var venv: URL { support.appendingPathComponent("venv") }
    var sessionsDir: URL {
        if let devRoot { return devRoot.appendingPathComponent("sessions") }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Arabica")
    }
    var installer: Process?

    var lang: Lang {
        get { Lang(rawValue: defaults.string(forKey: "lang") ?? "") ?? .ar }
        set { defaults.set(newValue.rawValue, forKey: "lang") }
    }
    var record: Bool {
        get { defaults.bool(forKey: "record") }
        set { defaults.set(newValue, forKey: "record") }
    }
    /// "system", "mic" (default microphone) or "mic:<device id>".
    var input: String {
        get { defaults.string(forKey: "input") ?? "system" }
        set { defaults.set(newValue, forKey: "input") }
    }
    var usesMic: Bool { input.hasPrefix("mic") }
    var inputName: String {
        if !usesMic { return "System audio" }
        let id = String(input.dropFirst(4))
        return microphones().first { $0.id == id }?.name ?? "Default microphone"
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
        if !atLogin {
            let hold = Double(ProcessInfo.processInfo.environment["ARABICA_SPLASH_SECONDS"] ?? "") ?? 2.6
            splash.show(seconds: hold) { [weak self] in self?.showWindow() }
        }
        let env = ProcessInfo.processInfo.environment
        if env["ARABICA_AUTOSTART"] == "1" { startEngine() }
        if env["ARABICA_SHOWMENU"] == "1" {  // used to take README screenshots
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.statusItem.button?.performClick(nil) }
        }
    }

    func applicationWillTerminate(_ n: Notification) {
        installer?.terminate()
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
    let splash = SplashController()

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
        model.onInput = { [weak self] i in
            guard let self, i != self.input else { return }
            self.input = i
            self.restartIfRunning()
            self.refresh()
        }
        model.onToggle = { [weak self] in self?.toggleEngine() }
        model.onOpenSessions = { [weak self] in self?.openSessions() }
        model.onOpenLast = { [weak self] in self?.openLastSession() }
        model.onPermissions = { [weak self] in self?.openPrivacy() }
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

        let running = state == .installing || state == .loading || state == .live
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

        let listen = NSMenuItem(title: "Listen to", action: nil, keyEquivalent: "")
        listen.isEnabled = false
        menu.addItem(listen)
        let sources = [AudioInput(id: "system", name: "System Audio (calls, videos)"),
                       AudioInput(id: "mic", name: "Default Microphone")]
            + microphones().map { AudioInput(id: "mic:" + $0.id, name: $0.name) }
        for src in sources {
            let item = NSMenuItem(title: src.name, action: #selector(pickInput(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = src.id
            item.state = src.id == input ? .on : .off
            item.indentationLevel = 1
            menu.addItem(item)
        }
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
        case .installing: return "First-run setup… (installing Python engine)"
        case .loading: return "Starting… (first run downloads the 3 GB model)"
        case .live: return (record ? "● Live & recording — " : "Live — ")
            + "\(lang.short) → English · \(inputName)"
        case .failed(let why): return "⚠︎ \(why)"
        }
    }

    func refresh() {
        guard let button = statusItem?.button else { return }
        let running = state == .installing || state == .loading || state == .live
        let name = running ? "captions.bubble.fill" : "captions.bubble"
        let img = NSImage(systemSymbolName: name, accessibilityDescription: "Arabica")
        img?.isTemplate = true
        button.image = img
        button.contentTintColor = (state == .live && record) ? .systemRed : nil
        button.appearsDisabled = state == .loading || state == .installing
        button.toolTip = statusText()

        model.lang = lang
        model.record = record
        model.input = input
        model.mics = microphones()
        model.state = state
        model.hasSessions = latestSession() != nil
    }

    // MARK: actions

    @objc func toggleEngine() {
        if let i = installer { i.terminate(); return }
        if engine != nil { stopEngine() } else { startEngine() }
    }

    @objc func pickLang(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let l = Lang(rawValue: raw),
              l != lang else { return }
        lang = l
        restartIfRunning()
    }

    @objc func pickInput(_ sender: NSMenuItem) {
        guard let i = sender.representedObject as? String, i != input else { return }
        input = i
        restartIfRunning()
        refresh()
    }

    func microphones() -> [AudioInput] {
        AVCaptureDevice.DiscoverySession(deviceTypes: [.microphone, .external], mediaType: .audio,
                                         position: .unspecified)
            .devices.map { AudioInput(id: $0.uniqueID, name: $0.localizedName) }
    }

    func openPrivacy() {
        let pane = usesMic ? "Privacy_Microphone" : "Privacy_ScreenCapture"
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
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

    /// Released app: is the Python environment installed and matching this build?
    var engineInstalled: Bool {
        let stamp = support.appendingPathComponent("installed.lock")
        let lock = res.appendingPathComponent("engine/uv.lock")
        return FileManager.default.isExecutableFile(atPath: venv.appendingPathComponent("bin/python").path)
            && FileManager.default.contentsEqual(atPath: stamp.path, andPath: lock.path)
    }

    /// First start of the released app: `uv sync` the locked dependencies (and a
    /// Python 3.12 if needed) into ~/Library/Application Support/Arabica/venv.
    func installEngine() {
        let fm = FileManager.default
        let spec = support.appendingPathComponent("spec")
        try? fm.removeItem(at: spec)
        try? fm.createDirectory(at: spec, withIntermediateDirectories: true)
        for f in ["pyproject.toml", "uv.lock"] {
            try? fm.copyItem(at: res.appendingPathComponent("engine/\(f)"), to: spec.appendingPathComponent(f))
        }
        let p = Process()
        p.executableURL = res.appendingPathComponent("bin/uv")
        p.arguments = ["sync", "--frozen", "--no-install-project", "--python", "3.12", "--quiet"]
        p.currentDirectoryURL = spec
        var env = ProcessInfo.processInfo.environment
        env["UV_PROJECT_ENVIRONMENT"] = venv.path
        env["UV_PYTHON_PREFERENCE"] = "managed"
        p.environment = env
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        openLog("uv sync (first-run setup)")
        pipe.fileHandleForReading.readabilityHandler = { [weak self] h in
            let d = h.availableData
            if !d.isEmpty { self?.logHandle?.write(d) }
        }
        p.terminationHandler = { [weak self] proc in
            pipe.fileHandleForReading.readabilityHandler = nil
            DispatchQueue.main.async {
                guard let self, proc === self.installer else { return }
                self.installer = nil
                if proc.terminationStatus == 0 {
                    try? fm.removeItem(at: self.support.appendingPathComponent("installed.lock"))
                    try? fm.copyItem(at: self.res.appendingPathComponent("engine/uv.lock"),
                                     to: self.support.appendingPathComponent("installed.lock"))
                    self.startEngine()
                } else if proc.terminationReason == .uncaughtSignal {
                    self.state = .idle
                } else {
                    self.state = .failed("First-run setup failed — check your internet, then Show Log")
                }
            }
        }
        do {
            try p.run()
            installer = p
            state = .installing
        } catch {
            state = .failed("Couldn't run setup: \(error.localizedDescription)")
        }
    }

    func openLog(_ what: String) {
        if !FileManager.default.fileExists(atPath: logURL.path) {
            FileManager.default.createFile(atPath: logURL.path, contents: nil)
        }
        logHandle = try? FileHandle(forWritingTo: logURL)
        logHandle?.seekToEndOfFile()
        logHandle?.write("=== \(Date()) \(what)\n".data(using: .utf8)!)
    }

    func startEngine() {
        // Ask for the microphone from the app itself so the prompt names Arabica.
        if usesMic {
            switch AVCaptureDevice.authorizationStatus(for: .audio) {
            case .authorized: break
            case .notDetermined:
                AVCaptureDevice.requestAccess(for: .audio) { _ in
                    DispatchQueue.main.async { self.startEngine() }
                }
                return
            default:
                state = .failed("Needs Microphone permission")
                permissionAlert()
                return
            }
        }
        var args = ["--from", lang.rawValue]
        if usesMic {
            args += ["--input", "mic"]
            if input.hasPrefix("mic:") { args += ["--mic", String(input.dropFirst(4))] }
        }
        if record { args.append("--record") }
        var env = ProcessInfo.processInfo.environment
        env["PYTHONUNBUFFERED"] = "1"
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:" + (env["PATH"] ?? "")

        let p = Process()
        if let devRoot {
            let exe = devRoot.appendingPathComponent(".venv/bin/arabica")
            guard FileManager.default.isExecutableFile(atPath: exe.path) else {
                state = .failed("Engine not installed")
                alert("Arabica engine not found",
                      "Expected \(exe.path).\nRun ./build.sh in \(devRoot.path) first.")
                return
            }
            p.executableURL = exe
            p.arguments = args
            p.currentDirectoryURL = devRoot
        } else {
            guard engineInstalled else { installEngine(); return }
            p.executableURL = venv.appendingPathComponent("bin/python")
            p.arguments = ["-m", "arabica.app"] + args
            p.currentDirectoryURL = support
            env["PYTHONPATH"] = res.appendingPathComponent("engine").path
            env["ARABICA_BIN"] = res.appendingPathComponent("bin").path
            env["ARABICA_SESSIONS"] = sessionsDir.path
        }
        p.environment = env

        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        openLog("arabica \(args.joined(separator: " "))")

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
        } else if line.contains("No microphone found") || line.contains("Can't use microphone") {
            state = .failed("Microphone not available — pick another input")
            stopEngine()
        } else if line.contains("Grant permission") || line.contains("failed to start") {
            state = .failed(usesMic ? "Needs Microphone permission"
                                    : "Needs Screen & System Audio Recording permission")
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
        a.messageText = usesMic ? "Arabica needs permission to use the microphone"
                                : "Arabica needs permission to hear system audio"
        a.informativeText = "Open System Settings → Privacy & Security → "
            + (usesMic ? "Microphone" : "Screen & System Audio Recording")
            + ", turn on Arabica, then quit and reopen Arabica."
        a.addButton(withTitle: "Open System Settings")
        a.addButton(withTitle: "Later")
        if a.runModal() == .alertFirstButtonReturn { openPrivacy() }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)  // menu bar only, no Dock icon
let delegate = AppDelegate()
app.delegate = delegate
app.run()
