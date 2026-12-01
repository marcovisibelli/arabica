// Launch splash / marketing card: AI badge, glowing logo, a scrolling ribbon of
// flags flowing into English, and a caption that cycles through languages.
// Shown ~2.6 s when the app is opened by hand (not at login), then fades into
// the control window. Click to skip.

import AppKit
import SwiftUI

private let cream = Color(red: 0.97, green: 0.93, blue: 0.87)
private let latte = Color(red: 0.89, green: 0.76, blue: 0.60)
private let caramel = Color(red: 0.88, green: 0.62, blue: 0.38)

private let flags = ["🇸🇦", "🇮🇹", "🇪🇸", "🇵🇹", "🇨🇳", "🇯🇵", "🇩🇪", "🇫🇷", "🇰🇷", "🇷🇺", "🇮🇳", "🇹🇷",
                     "🇧🇷", "🇲🇽", "🇳🇱", "🇵🇱", "🇺🇦", "🇻🇳", "🇮🇩", "🇮🇷", "🇮🇱", "🇬🇷", "🇸🇪", "🇪🇬",
                     "🇹🇭", "🇵🇰", "🇦🇪", "🇨🇿", "🇷🇴", "🇭🇺", "🇫🇮", "🇳🇴", "🇩🇰", "🇵🇭", "🇲🇾", "🇧🇩"]

private let samples: [(flag: String, lang: String, text: String)] = [
    ("🇸🇦", "Arabic", "صباح الخير للجميع"),
    ("🇪🇸", "Spanish", "Buenos días a todos"),
    ("🇯🇵", "Japanese", "皆さん、おはようございます"),
    ("🇨🇳", "Chinese", "大家早上好"),
    ("🇮🇹", "Italian", "Buongiorno a tutti"),
    ("🇵🇹", "Portuguese", "Bom dia a todos"),
    ("🇩🇪", "German", "Guten Morgen zusammen"),
    ("🇫🇷", "French", "Bonjour à tous"),
    ("🇰🇷", "Korean", "여러분, 좋은 아침입니다"),
]

struct SplashView: View {
    var cycle: Double = 0.55  // seconds per language in the caption demo
    @State private var appear = false
    @State private var progress: CGFloat = 0
    private let start = Date()

    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    var logo: NSImage { NSImage(named: "logo") ?? NSApp.applicationIconImage }

    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSince(start)
            ZStack {
                background(t)
                VStack(spacing: 0) {
                    aiBadge.padding(.top, 22)
                    logoView(t).padding(.top, 14)
                    Text("Arabica")
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .foregroundStyle(LinearGradient(colors: [cream, latte], startPoint: .top, endPoint: .bottom))
                        .padding(.top, 10)
                    Text("Real-time AI translation for every call on your Mac")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(latte)
                        .padding(.top, 2)
                    flagRibbon(t).padding(.top, 18)
                    captionDemo(t).padding(.top, 14)
                    chips.padding(.top, 14)
                    Spacer(minLength: 10)
                    footer
                }
                .opacity(appear ? 1 : 0)
                .offset(y: appear ? 0 : 10)
            }
        }
        .frame(width: 660, height: 560)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
            .strokeBorder(LinearGradient(colors: [caramel.opacity(0.55), .white.opacity(0.05)],
                                         startPoint: .top, endPoint: .bottom), lineWidth: 1))
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) { appear = true }
            withAnimation(.easeInOut(duration: 2.4).delay(0.1)) { progress = 1 }
        }
    }

    // MARK: pieces

    func background(_ t: Double) -> some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.10, green: 0.05, blue: 0.03),
                                    Color(red: 0.27, green: 0.14, blue: 0.07)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            // drifting warm glows
            Circle().fill(caramel.opacity(0.28)).frame(width: 380).blur(radius: 90)
                .offset(x: -170 + 20 * sin(t * 0.6), y: -160)
            Circle().fill(Color(red: 0.55, green: 0.32, blue: 0.85).opacity(0.18)).frame(width: 320).blur(radius: 90)
                .offset(x: 200 + 15 * cos(t * 0.5), y: 150)
            // subtle dot grid ("AI" texture)
            Canvas { ctx, size in
                let step: CGFloat = 22
                for x in stride(from: 0, through: size.width, by: step) {
                    for y in stride(from: 0, through: size.height, by: step) {
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.4, height: 1.4)),
                                 with: .color(.white.opacity(0.05)))
                    }
                }
            }
        }
    }

    var aiBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "sparkles")
            Text("AI-POWERED  ·  100% ON-DEVICE")
        }
        .font(.system(size: 11, weight: .bold)).kerning(1.2)
        .foregroundStyle(cream)
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(Capsule().fill(LinearGradient(colors: [caramel.opacity(0.55), Color(red: 0.55, green: 0.32, blue: 0.85).opacity(0.45)],
                                                 startPoint: .leading, endPoint: .trailing)))
        .overlay(Capsule().strokeBorder(.white.opacity(0.18)))
    }

    func logoView(_ t: Double) -> some View {
        let pulse = 1 + 0.06 * sin(t * 2.4)
        return ZStack {
            Circle().stroke(caramel.opacity(0.35), lineWidth: 1.5).frame(width: 150 * pulse, height: 150 * pulse)
            Circle().stroke(caramel.opacity(0.15), lineWidth: 1).frame(width: 178 * pulse, height: 178 * pulse)
            Image(nsImage: logo).resizable().interpolation(.high)
                .frame(width: 118, height: 118)
                .shadow(color: caramel.opacity(0.55), radius: 26)
                .scaleEffect(appear ? 1 : 0.7)
                .rotationEffect(.degrees(appear ? 0 : -12))
        }
        .frame(height: 150)
    }

    func flagRibbon(_ t: Double) -> some View {
        let item: CGFloat = 34
        let row = flags + flags
        let width = CGFloat(flags.count) * item
        let offset = -CGFloat((t * 40).truncatingRemainder(dividingBy: Double(width)))
        return HStack(spacing: 12) {
            ZStack(alignment: .leading) {
                HStack(spacing: 0) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, f in
                        Text(f).font(.system(size: 22)).frame(width: item)
                    }
                }
                .offset(x: offset)
            }
            .frame(width: 400, height: 30, alignment: .leading)
            .clipped()
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.1),
                                         .init(color: .black, location: 0.9), .init(color: .clear, location: 1)],
                                 startPoint: .leading, endPoint: .trailing))
            Image(systemName: "arrow.right")
                .font(.system(size: 15, weight: .bold)).foregroundStyle(caramel)
            HStack(spacing: 6) {
                Text("🇬🇧").font(.system(size: 22))
                Text("English").font(.system(size: 14, weight: .semibold)).foregroundStyle(cream)
            }
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(Capsule().fill(.white.opacity(0.10)))
        }
    }

    func captionDemo(_ t: Double) -> some View {
        let s = samples[Int(t / cycle) % samples.count]
        return VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text(s.flag).font(.system(size: 16))
                Text(s.lang.uppercased()).font(.system(size: 10, weight: .bold)).kerning(1).foregroundStyle(caramel)
                Text(s.text).font(.system(size: 15)).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
                Spacer()
                HStack(spacing: 4) {
                    Circle().fill(Color.green).frame(width: 6, height: 6)
                    Text("LIVE").font(.system(size: 10, weight: .bold)).foregroundStyle(.green.opacity(0.9))
                }
            }
            HStack {
                Text("Good morning, everyone.")
                    .font(.system(size: 22, weight: .semibold)).foregroundStyle(.white)
                Spacer()
            }
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .frame(width: 540)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.08)))
    }

    var chips: some View {
        HStack(spacing: 8) {
            chip("brain.head.profile", "Whisper AI")
            chip("lock.shield", "Private")
            chip("globe", "99 languages")
            chip("bolt.fill", "Real-time")
            chip("video", "Zoom · Teams · Meet")
        }
    }

    func chip(_ icon: String, _ s: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).foregroundStyle(caramel)
            Text(s).foregroundStyle(cream)
        }
        .font(.system(size: 11.5, weight: .semibold))
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Capsule().fill(.white.opacity(0.08)))
        .overlay(Capsule().strokeBorder(.white.opacity(0.10)))
    }

    var footer: some View {
        VStack(spacing: 9) {
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.10)).frame(height: 3)
                Capsule().fill(LinearGradient(colors: [caramel, Color(red: 0.62, green: 0.42, blue: 0.95)],
                                              startPoint: .leading, endPoint: .trailing))
                    .frame(width: 240 * progress, height: 3)
            }
            .frame(width: 240)
            Text((version.isEmpty ? "" : "v\(version)  ·  ") + "Free & open source  ·  github.com/marcovisibelli/arabica")
                .font(.system(size: 11)).foregroundStyle(.white.opacity(0.45))
        }
        .padding(.bottom, 20)
    }
}

final class SplashController {
    private var panel: NSPanel?

    /// Shows the splash, then calls `done` after it fades out. Click to skip.
    func show(seconds: Double = 2.6, done: @escaping () -> Void) {
        let size = NSSize(width: 660, height: 560)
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
