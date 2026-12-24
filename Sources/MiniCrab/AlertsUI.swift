import SwiftUI
import AppKit
import MiniCrabCore

// What the app does to get your attention: a session that waits for you, a limit that starts over.
// The state lives in AppModel (alertWaiting, alertCelebrating, alertTick); these are the pieces that draw it.

/// Our own black card instead of a system notification, which cannot be styled.
/// It does not know about Focus and leaves nothing in Notification Center.
@MainActor enum Notifier {
    private static var panel: NSPanel?
    private static var closing: DispatchWorkItem?

    // shortcut: one card at a time, a newer one replaces it; stack them if two at once ever gets lost.
    static func post(_ title: String, _ body: String) {
        guard !DevFlags.offscreen else { return }
        close()
        let host = NSHostingView(rootView: Toast(title: title.prefix(1).uppercased() + title.dropFirst(), message: body))
        let size = host.fittingSize
        let p = NSPanel(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.level = .statusBar
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        p.contentView = host
        if let screen = NSScreen.main?.visibleFrame { p.setFrameOrigin(NSPoint(x: screen.maxX - size.width - 12, y: screen.maxY - size.height - 10)) }
        p.orderFrontRegardless()
        panel = p
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: "\(title). \(body)", .priority: NSAccessibilityPriorityLevel.high.rawValue])
        let work = DispatchWorkItem { MainActor.assumeIsolated { close() } }
        closing = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 6, execute: work)
    }

    static func close() {
        closing?.cancel()
        panel?.orderOut(nil); panel = nil
    }
}

/// Black card, the app's type and Clawd in the chosen skin. A click puts it away.
struct Toast: View {
    let title: String
    let message: String

    var body: some View {
        HStack(spacing: 12) {
            TinyClawd(pose: BarClawd(), skin: Skins.current())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(hex: 0xF4F4F5))
                if !message.isEmpty { Text(message).font(.system(size: 11.5)).foregroundStyle(Color(hex: 0xA5A5AC)) }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .frame(width: 300)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.black))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.12), lineWidth: 1))
        .contentShape(Rectangle())
        .onTapGesture { Notifier.close() }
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
