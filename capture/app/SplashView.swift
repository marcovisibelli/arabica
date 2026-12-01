// Launch splash: logo, name, tagline and key facts, shown for ~2 s when the
// app is opened by hand (not at login), then fades into the control window.

import AppKit
import SwiftUI

struct SplashView: View {
    @State private var logoIn = false
    @State private var textIn = false
    @State private var progress: CGFloat = 0

    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    var logo: NSImage { NSImage(named: "logo") ?? NSApp.applicationIconImage }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.17, green: 0.09, blue: 0.05),
                                    Color(red: 0.31, green: 0.17, blue: 0.09)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            // soft glow behind the logo
            Circle()
                .fill(RadialGradient(colors: [Color(red: 0.85, green: 0.6, blue: 0.38).opacity(0.35), .clear],
                                     center: .center, startRadius: 0, endRadius: 170))
                .frame(width: 340, height: 340)
                .offset(y: -46)
                .opacity(logoIn ? 1 : 0)

            VStack(spacing: 0) {
                Image(nsImage: logo).resizable().interpolation(.high)
                    .frame(width: 132, height: 132)
                    .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
                    .scaleEffect(logoIn ? 1 : 0.72)
                    .rotationEffect(.degrees(logoIn ? 0 : -14))
                    .opacity(logoIn ? 1 : 0)
                    .padding(.top, 38)

                Text("Arabica")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.97, green: 0.93, blue: 0.87))
                    .padding(.top, 18)
                Text("Free AI live captions for your Mac")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color(red: 0.89, green: 0.79, blue: 0.65))
                    .padding(.top, 4)

                HStack(spacing: 8) {
                    chip("🧠  On-device AI")
                    chip("🌍  99 languages → English")
                    chip("🔒  Private")
                }
                .padding(.top, 18)

                Spacer()

                // progress line + version
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10)).frame(height: 3)
                    Capsule().fill(Color(red: 0.85, green: 0.6, blue: 0.38))
                        .frame(width: 220 * progress, height: 3)
                }
                .frame(width: 220)
                Text(version.isEmpty ? "Whisper · MLX · Apple Silicon" : "v\(version) · Whisper · MLX · Apple Silicon")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.45))
                    .padding(.top, 10)
                    .padding(.bottom, 22)
            }
            .opacity(textIn ? 1 : 0.0001)
        }
        .frame(width: 560, height: 420)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .strokeBorder(Color.white.opacity(0.08)))
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.72)) { logoIn = true }
            withAnimation(.easeOut(duration: 0.5).delay(0.15)) { textIn = true }
            withAnimation(.easeInOut(duration: 1.9).delay(0.1)) { progress = 1 }
        }
    }

    func chip(_ s: String) -> some View {
        Text(s)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color(red: 0.97, green: 0.93, blue: 0.87))
            .padding(.horizontal, 11).padding(.vertical, 6)
            .background(Capsule().fill(Color.white.opacity(0.09)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.12)))
    }
}

final class SplashController {
    private var panel: NSPanel?

    /// Shows the splash, then calls `done` after it fades out. Click to skip.
    func show(seconds: Double = 2.2, done: @escaping () -> Void) {
        let size = NSSize(width: 560, height: 420)
        let p = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .floating
        p.isMovableByWindowBackground = true
        let host = NSHostingView(rootView: SplashView())
        host.frame = NSRect(origin: .zero, size: size)
        p.contentView = host
        p.center()
        p.alphaValue = 0
        p.orderFrontRegardless()
        panel = p
        NSAnimationContext.runAnimationGroup { $0.duration = 0.25; p.animator().alphaValue = 1 }

        var finished = false
        let finish = { [weak self] in
            guard !finished, let p = self?.panel else { return }
            finished = true
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.35; p.animator().alphaValue = 0 },
                                                 completionHandler: {
                p.orderOut(nil)
                self?.panel = nil
                done()
            })
        }
        let click = NSClickGestureRecognizer(target: ClickTarget.shared, action: #selector(ClickTarget.fire))
        ClickTarget.shared.action = finish
        host.addGestureRecognizer(click)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { finish() }
    }
}

private final class ClickTarget: NSObject {
    static let shared = ClickTarget()
    var action: (() -> Void)?
    @objc func fire() { action?() }
}
