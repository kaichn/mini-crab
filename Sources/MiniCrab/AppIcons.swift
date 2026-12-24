import AppKit
import SwiftUI
import MiniCrabCore

/// One choice of app icon: a face, something to wear (a built-in skin, or the menu bar hat) and colours.
struct IconStyle: Identifiable {
    let id: String
    let eyes: String
    var skin: String? = nil          // nil: the menu bar as a hat
    var terminal = false             // a terminal window as a hat, and green keys
    var keyboard = true
    var body: UInt32? = nil          // nil: the skin's own colour
    let card: (UInt32, UInt32)       // top and bottom of the background

    static let all: [IconStyle] = [
        // At the keyboard.
        IconStyle(id: "classic", eyes: "wink", card: (0xFAF9F5, 0xEDE9DC)),
        IconStyle(id: "music", eyes: "happy", skin: "headphones", card: (0x3A3650, 0x1E1C2B)),
        IconStyle(id: "party", eyes: "happy", skin: "party", card: (0xFFF0F6, 0xFBCFE8)),
        IconStyle(id: "holiday", eyes: "wink", skin: "santa", card: (0x2F6B50, 0x173D2E)),
        IconStyle(id: "royal", eyes: "wide", skin: "crown", body: 0x9B7BE8, card: (0x2A3563, 0x141A36)),
        IconStyle(id: "code", eyes: "open", terminal: true, card: (0x1C1E24, 0x0B0C0F)),
        // Away from it: just him, bigger.
        IconStyle(id: "cool", eyes: "open", skin: "shades", keyboard: false, card: (0xD5F5EC, 0x99E0D0)),
        IconStyle(id: "sleepy", eyes: "closed", skin: "witch", keyboard: false, card: (0x4B5578, 0x232A45)),
        IconStyle(id: "angel", eyes: "happy", skin: "halo", keyboard: false, card: (0xDBEAFE, 0x93C5FD)),
        IconStyle(id: "kitty", eyes: "wink", skin: "ears", keyboard: false, card: (0xFDE68A, 0xFBBF24)),
        IconStyle(id: "gentleman", eyes: "focus", skin: "tophat", keyboard: false, card: (0x8E3346, 0x4A1522)),
        IconStyle(id: "frosty", eyes: "wide", skin: "frost", keyboard: false, card: (0x1E3A5F, 0x0B1B33)),
    ]

    static func named(_ id: String) -> IconStyle { all.first { $0.id == id } ?? all[0] }
}

/// The app icon: Clawd at his keyboard on a rounded card. `classic` is also what `--icon` turns into AppIcon.icns.
struct IconView: View {
    var style = IconStyle.all[0]

    var body: some View {
        let skin = style.skin.flatMap { id in Skins.all().first { $0.id == id } }
        Canvas { ctx, size in
            let w = size.width
            let card = Path(roundedRect: CGRect(x: w * 0.098, y: w * 0.098, width: w * 0.804, height: w * 0.804), cornerRadius: w * 0.18)
            ctx.fill(card, with: .linearGradient(Gradient(colors: [Color(hex: style.card.0), Color(hex: style.card.1)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: 0, y: w)))
            var face = ClawdFrame()
            face.eyes = style.eyes
            let px = Clawd.pixels(face, skin: skin ?? .classic), typing = Clawd.pixels(Clawd.typing(0))
            let top = style.terminal ? -6 : skin == nil ? -3 : min(0, px.acc.joined().map(\.y).min() ?? 0)
            let bottom: Double = style.keyboard ? 14 : 10                // under the keyboard, or under his feet
            let u = min(w * (style.keyboard ? 0.66 : 0.72) / 18, w * 0.72 / (bottom - top))       // one pixel; smaller under a tall hat
            let ox = (w - 18 * u) / 2, oy = (w - (bottom - top) * u) / 2 - top * u     // hat to the bottom, centred
            func f(_ r: [PRect], _ c: Color, down: Double = 0) {
                var p = Path()
                for q in r { p.addRect(CGRect(x: ox + q.x * u, y: oy + (q.y + down) * u, width: q.w * u, height: q.h * u)) }
                ctx.fill(p, with: .color(c))
            }
            f(px.body, style.body.map { Color(hex: $0) } ?? Color(hexString: (skin ?? .classic).body)); f(px.eyes, Color(hex: 0x141416))
            if style.terminal {
                // Title bar with the three window buttons, then a prompt with its cursor and two lines of code.
                f([PRect(0, -6, 18, 6)], Color(hex: 0x3A3D46))
                f([PRect(0.5, -4.5, 17, 4)], Color(hex: 0x0D1117))
                f([PRect(1, -5.6, 1, 0.8)], Color(hex: 0xF87171)); f([PRect(3, -5.6, 1, 0.8)], Color(hex: 0xFBBF24))
                f([PRect(5, -5.6, 1, 0.8)], Color(hex: 0x4ADE80))
                f([PRect(1.5, -4, 1, 1), PRect(2.5, -3, 1, 1), PRect(1.5, -2, 1, 1), PRect(4.5, -2, 2, 1)], Color(hex: 0x4ADE80))
                f([PRect(8, -3.75, 3, 0.75)], Color(hex: 0xC084FC)); f([PRect(12, -3.75, 4, 0.75)], Color(hex: 0x60A5FA))
                f([PRect(9, -2, 4, 0.75)], Color(hex: 0xFBBF24)); f([PRect(14, -2, 2, 0.75)], Color(hex: 0x9CA3AF))
                // Shades slid half down: his eyes peek out underneath, a line of code glinting in the lenses.
                f([PRect(3, 1.5, 13, 0.5), PRect(3.75, 1.5, 4.5, 1.5), PRect(10.75, 1.5, 4.5, 1.5)], Color(hex: 0x111318))
                f([PRect(4.5, 2, 1.5, 0.4), PRect(11.5, 2, 1.5, 0.4)], Color(hex: 0x4ADE80))
            } else if let skin {
                for (layer, rects) in zip(skin.layers, px.acc) { f(rects, Color(hexString: layer.color)) }
            } else {
                // The hat: a menu bar with a few menu titles on the left and the two usage bars on the right.
                f([PRect(0, -3, 18, 3)], Color(hex: 0x1F2023))
                f([PRect(1, -2, 1, 1), PRect(3, -2, 2, 1), PRect(6, -2, 2, 1)], Color(hex: 0xF4F4F5))
                f([PRect(12, -2.5, 5, 0.75), PRect(12, -1.25, 5, 0.75)], Color(hex: 0x5B5D63))
                f([PRect(12, -2.5, 3, 0.75), PRect(12, -1.25, 2, 0.75)], Color(hex: 0x4ADE80))
            }
            guard style.keyboard else { return }
            // Two rows lower than in the menu bar, so his legs show: they are half of what makes him Clawd.
            f(typing.kbd, Color(hex: style.terminal ? 0x2A2D35 : 0x37474F), down: 2)
            f(typing.keys, Color(hex: style.terminal ? 0x2F9E5B : 0x90A4AE), down: 2)
            f(typing.lit, Color(hex: style.terminal ? 0xBBF7D0 : 0xECEFF1), down: 2)
        }
    }
}

@MainActor
enum AppIcon {
    /// Puts the chosen icon on the app in Finder and on its own windows; `classic` restores the built-in one.
    /// An update replaces the app and with it the custom icon, so this also runs at launch.
    static func apply(_ id: String) {
        guard Bundle.main.bundlePath.hasSuffix(".app") else { return }
        var image: NSImage?
        if id != "classic" {
            let r = ImageRenderer(content: IconView(style: .named(id)).frame(width: 1024, height: 1024))
            r.scale = 1
            image = r.nsImage
        }
        if !NSWorkspace.shared.setIcon(image, forFile: Bundle.main.bundlePath) {
            NSLog("Mini Crab: could not set the app icon (is the app folder writable?)")
        }
        NSApp.applicationIconImage = image
    }
}
