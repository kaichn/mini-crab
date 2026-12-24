import SwiftUI
import AppKit
import MiniCrabCore

// What the app does to get your attention: a session that waits for you, a limit that starts over.
// The state lives in AppModel (alertWaiting, alertCelebrating, alertTick); these are the pieces that draw it.

enum ToastKind {
    case waiting, reset, pace
    var color: Color { self == .reset ? T.ok : T.warn }
    var mark: String { self == .waiting ? "? " : self == .reset ? "✦ " : "! " }
}

/// Our own card instead of a system notification, which cannot be styled: a small copy of the panel.
/// It does not know about Focus and leaves nothing in Notification Center.
@MainActor enum Notifier {
    private static var panel: NSPanel?
    private static var kind = ToastKind.waiting
    private static var scene: SceneModel?              // running while the card is up
    private static var timer: Timer?
    private static let state = ToastState()

    // shortcut: one card at a time, a newer one replaces it; stack them if two at once ever gets lost.
    static func post(_ kind: ToastKind, _ title: String, _ body: String, model: AppModel) {
        guard !DevFlags.offscreen else { return }
        remove()
        let title = title.prefix(1).uppercased() + title.dropFirst()
        let host = ClickHost(rootView: Toast(kind: kind, title: title, message: body, model: model, state: state))
        let size = host.fittingSize
        let p = NSPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.level = .statusBar
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        p.contentView = host
        if let screen = NSScreen.main?.visibleFrame { p.setFrameOrigin(NSPoint(x: screen.maxX - size.width - 12, y: screen.maxY - size.height - 8)) }
        state.gone = false
        p.orderFrontRegardless()
        panel = p; self.kind = kind
        scene = model.scene; model.scene.start()
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: "\(title). \(body)", .priority: NSAccessibilityPriorityLevel.high.rawValue])
        countDown()
    }

    /// The pointer on the card holds it there.
    static func hover(_ inside: Bool) { if inside { timer?.invalidate() } else if panel != nil { countDown() } }

    private static func countDown() {
        timer?.invalidate()
        let seconds = Prefs.shared.toastSeconds
        // "Until clicked": the card stays, but its scene rests after a while.
        timer = after(Double(seconds > 0 ? seconds : 15)) { if seconds > 0 { dismiss() } else { rest() } }
    }

    private static func after(_ seconds: Double, _ run: @escaping @MainActor () -> Void) -> Timer {
        let t = Timer(timeInterval: seconds, repeats: false) { _ in MainActor.assumeIsolated { run() } }
        RunLoop.main.add(t, forMode: .common)
        return t
    }

    private static func rest() { scene?.stop(); scene = nil }

    /// Nobody waits any more: a "waiting" card has nothing left to say.
    static func nothingWaiting() { if kind == .waiting { dismiss() } }

    /// Shrinks away into the menu bar, where the label lives.
    static func dismiss() {
        guard let p = panel else { return }
        if Prefs.shared.motionOff { remove(); return }
        timer?.invalidate()
        state.gone = true
        let bar = NSApp.windows.first { $0.className.contains("NSStatusBarWindow") }?.frame
        NSAnimationContext.runAnimationGroup { c in
            c.duration = 0.35
            if let bar { p.animator().setFrame(NSRect(x: bar.midX - p.frame.width / 2, y: bar.minY - p.frame.height, width: p.frame.width, height: p.frame.height), display: true) }
            p.animator().alphaValue = 0
        }
        _ = after(0.4) { if panel === p { remove() } }
    }

    private static func remove() {
        timer?.invalidate()
        rest()
        panel?.orderOut(nil); panel = nil
    }
}

@MainActor @Observable final class ToastState { var gone = false }

/// A card of a background app takes the first click.
private final class ClickHost<V: View>: NSHostingView<V> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// The panel in small: its background, its sky with Clawd and the 5-hour number, its bar. A click puts it away.
struct Toast: View {
    let kind: ToastKind
    let title: String
    let message: String
    let model: AppModel
    let state: ToastState

    var body: some View {
        let percent = model.usage?.session?.percent
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(kind.mark + title).font(.system(size: 10.5, weight: .semibold)).foregroundStyle(kind.color)
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Capsule().fill(kind.color.opacity(0.2)))
                    .overlay(Capsule().stroke(kind.color.opacity(0.8), lineWidth: 1))
                    .lineLimit(1).minimumScaleFactor(0.8)
                Spacer()
                if let percent { HeartsView(halves: Format.heartHalves(sessionPercent: percent)) }
            }
            HeroView(scene: model.scene, model: model)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(T.track)
                    Capsule().fill(T.level(percent ?? 0)).frame(width: g.size.width * CGFloat(min(max(percent ?? 0, 0), 100)) / 100)
                }
            }
            .frame(height: 6)
            Text(message).font(.system(size: 12)).foregroundStyle(T.text2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14).padding(.top, 11).padding(.bottom, 12)
        .frame(width: 300)
        .background(T.bg)
        .background(ThemePattern(name: Prefs.shared.palette.pattern))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(T.rule, lineWidth: 1))
        .contentShape(Rectangle())
        .onTapGesture { Notifier.dismiss() }
        .onHover { Notifier.hover($0) }
        .accessibilityAction(named: L.t("toast.close")) { Notifier.dismiss() }
        .scaleEffect(state.gone ? 0.15 : 1, anchor: .top)
        .animation(.easeIn(duration: 0.35), value: state.gone)
        .environment(\.colorScheme, .dark)
    }
}

/// In place of the card's title while something needs you: a pill that pulses.
struct AlertBadge: View {
    let model: AppModel

    var body: some View {
        let on = model.alertTick % 2 == 0
        if model.alertCelebrating {
            pill("✦ " + L.t(model.alertEarly ? "alert.resetEarly" : "alert.reset"), T.ok, on)
        } else if model.alertWaiting {
            pill("? " + L.t("waitingForYou"), T.warn, on)
        }
    }

    private func pill(_ text: String, _ c: Color, _ bright: Bool) -> some View {
        Text(text).font(.system(size: 10.5, weight: .semibold)).foregroundStyle(c)
            .padding(.horizontal, 8).padding(.vertical, 2)
            .background(Capsule().fill(c.opacity(bright ? 0.28 : 0.10)))
            .overlay(Capsule().stroke(c.opacity(bright ? 0.9 : 0.35), lineWidth: 1))
    }
}

/// A few coloured specks falling across `size`; `tick` moves them. Cheap enough to redraw twice a second.
struct Confetti: View {
    let tick: Int
    private static let colors: [UInt32] = [0xF87171, 0xFBBF24, 0x4ADE80, 0x60A5FA, 0xA78BFA, 0xD77757]

    var body: some View {
        Canvas { ctx, size in
            for i in 0..<14 {
                let x = (CGFloat((i * 53 + 17) % 100) / 100) * size.width + CGFloat((tick + i) % 3) * 1.5 - 1.5
                let fall = CGFloat((tick * 3 + i * 11) % 24) / 24
                let y = fall * (size.height + 6) - 3
                let s: CGFloat = (tick + i) % 2 == 0 ? 2.6 : 1.6
                ctx.fill(Path(CGRect(x: x, y: y, width: s, height: 2.6)),
                         with: .color(Color(hex: Self.colors[i % Self.colors.count], opacity: 0.95)))
            }
        }
        .allowsHitTesting(false)
    }
}
