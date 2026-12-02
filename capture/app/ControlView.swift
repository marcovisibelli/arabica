// SwiftUI control window for the Arabica menu bar app.

import AppKit
import SwiftUI

struct AudioInput: Hashable {
    let id: String
    let name: String
}

final class Model: ObservableObject {
    @Published var lang: Lang = .ar
    @Published var record = false
    @Published var state: EngineState = .idle
    @Published var hasSessions = false
    @Published var input = "system"  // "system", "mic" or "mic:<device id>"
    @Published var mics: [AudioInput] = []

    var onLang: (Lang) -> Void = { _ in }
    var onRecord: (Bool) -> Void = { _ in }
    var onInput: (String) -> Void = { _ in }
    var onToggle: () -> Void = {}
    var onOpenSessions: () -> Void = {}
    var onOpenLast: () -> Void = {}
    var onPermissions: () -> Void = {}

    var running: Bool { state == .installing || state == .loading || state == .live }
    var usesMic: Bool { input.hasPrefix("mic") }
    var inputTitle: String {
        if !usesMic { return "System audio (calls, videos)" }
        let id = String(input.dropFirst(4))
        return mics.first { $0.id == id }?.name ?? "Default microphone"
    }

    var busy: Bool { state == .installing || state == .loading }
}

let coffee = Color(red: 0.42, green: 0.23, blue: 0.12)
let coffeeLight = Color(red: 0.80, green: 0.60, blue: 0.40)

struct StatusPill: View {
    let state: EngineState
    let record: Bool

    var body: some View {
        let (text, color): (String, Color) = {
            switch state {
            case .idle: return ("Stopped", .gray)
            case .installing: return ("Setting up…", .orange)
            case .loading: return ("Starting…", .orange)
            case .live: return record ? ("Live · REC", .red) : ("Live", .green)
            case .failed: return ("Needs attention", .red)
            }
        }()
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
                .shadow(color: color.opacity(state == .live ? 0.8 : 0), radius: 4)
            Text(text).font(.system(size: 12, weight: .semibold))
        }
        .padding(.horizontal, 10).padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.14)))
        .overlay(Capsule().strokeBorder(color.opacity(0.35)))
    }
}

struct ControlView: View {
    @ObservedObject var m: Model

    var logo: NSImage {
        NSImage(named: "logo") ?? NSApp.applicationIconImage
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack(spacing: 12) {
                Image(nsImage: logo).resizable().interpolation(.high)
                    .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Arabica").font(.system(size: 22, weight: .bold, design: .rounded))
                    Text("Free live captions")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(state: m.state, record: m.record)
            }

            // Audio source
            VStack(alignment: .leading, spacing: 8) {
                Text("LISTEN TO")
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                Menu {
                    pick("System audio (calls, videos)", id: "system")
                    Divider()
                    pick("Default microphone", id: "mic")
                    ForEach(m.mics, id: \.id) { mic in pick(mic.name, id: "mic:" + mic.id) }
                } label: {
                    dropdown(icon: m.usesMic ? "mic.fill" : "speaker.wave.2.fill", title: m.inputTitle)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .frame(maxWidth: .infinity)
            }

            // Language
            VStack(alignment: .leading, spacing: 8) {
                Text("SPOKEN LANGUAGE")
                    .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                Menu {
                    ForEach(Lang.allCases, id: \.self) { l in
                        if l == .auto { Divider() }
                        Button { m.onLang(l) } label: {
                            if l == m.lang { Label(l.title, systemImage: "checkmark") } else { Text(l.title) }
                        }
                    }
                } label: {
                    dropdown(icon: m.lang == .auto ? "sparkles" : "globe", title: m.lang.title)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .frame(maxWidth: .infinity)
                HStack(spacing: 6) {
                    Image(systemName: "captions.bubble")
                    Text("Captions appear in **English**")
                }
                .font(.system(size: 12)).foregroundStyle(.secondary)
            }

            // Recording
            HStack(alignment: .center) {
                Image(systemName: m.record ? "record.circle.fill" : "record.circle")
                    .font(.system(size: 22))
                    .foregroundStyle(m.record ? Color.red : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(m.usesMic ? "Record" : "Record the call").font(.system(size: 13, weight: .medium))
                    Text("Saves audio, original text and subtitles")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: Binding(get: { m.record }, set: { m.onRecord($0) }))
                    .toggleStyle(.switch).labelsHidden()
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.05)))

            if case .failed(let why) = m.state {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(why).font(.system(size: 12))
                        if why.localizedCaseInsensitiveContains("permission") {
                            Button("Open Privacy Settings", action: m.onPermissions)
                                .buttonStyle(.link).font(.system(size: 12))
                        }
                    }
                }
            }

            // Start / Stop
            Button(action: m.onToggle) {
                HStack(spacing: 8) {
                    if m.busy {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: m.running ? "stop.fill" : "play.fill")
                    }
                    Text(m.state == .installing ? "First-run setup… (click to cancel)"
                         : m.state == .loading ? "Loading model…"
                         : m.running ? "Stop Captions" : "Start Captions")
                        .font(.system(size: 14, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(m.running ? Color.red.opacity(0.85) : coffee))
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .keyboardShortcut(.defaultAction)

            // Footer
            HStack {
                Button { m.onOpenSessions() } label: {
                    Label("Sessions folder", systemImage: "folder")
                }
                Spacer()
                if m.hasSessions {
                    Button { m.onOpenLast() } label: {
                        Label("Last session", systemImage: "doc.text")
                    }
                }
            }
            .buttonStyle(.borderless)
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 24)
        .padding(.top, 34)
        .padding(.bottom, 20)
        .frame(width: 420)
    }

    func pick(_ title: String, id: String) -> some View {
        Button { m.onInput(id) } label: {
            if id == m.input { Label(title, systemImage: "checkmark") } else { Text(title) }
        }
    }

    func dropdown(icon: String, title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(coffeeLight).frame(width: 18)
            Text(title).font(.system(size: 14, weight: .medium)).lineLimit(1)
            Spacer()
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 9).fill(Color.primary.opacity(0.07)))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.primary.opacity(0.10)))
        .contentShape(Rectangle())
    }
}
