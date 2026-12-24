import SwiftUI
import AppKit
import MiniCrabCore

/// Dev aid: renders the views offscreen, so the look can be checked without screen-recording permission.
@MainActor
enum Snapshot {
    static func schedule(dir: String) {
        let env = ProcessInfo.processInfo.environment
        if env["MINICRAB_DETAILS"] != nil { UserDefaults.standard.set(true, forKey: "detailsOpen") }
        if let per = env["MINICRAB_PERIOD"] { UserDefaults.standard.set(per, forKey: "period") }
        let model = AppModel()
        model.persist = false
        model.refreshProjects(force: true)
        if env["MINICRAB_FAKE_HISTORY"] != nil {          // a believable week, in memory only
            var h = UsageHistory()
            let now = Date()
            let span = Int((Double(env["MINICRAB_FAKE_HISTORY"] ?? "") ?? 168) * 60)
            for m in stride(from: span, through: 0, by: -5) {
                let t = now.addingTimeInterval(-Double(m) * 60)
                let hr = Double(m) / 60
                if span > 36 * 60, Int(hr / 24) % 3 == 2 && hr.truncatingRemainder(dividingBy: 24) > 12 { continue }    // some quiet stretches
                let session = Int(min(100, (hr.truncatingRemainder(dividingBy: 5)) / 5 * 90 * (Int(hr / 5) % 2 == 0 ? 1 : 0.6)))
                let week = Int(30 + (7 * 24 - hr) / (7 * 24) * 12)
                h.add(session: 90 - session, week: week, now: t)
            }
            model.history = h
        }
        if let sk = skinFromEnv() { model.scene.skinOverride = sk }
        if let la = ProcessInfo.processInfo.environment["MINICRAB_LAT"].flatMap(Double.init),
           let lo = ProcessInfo.processInfo.environment["MINICRAB_LON"].flatMap(Double.init) {
            model.scene.skySim.lat = la; model.scene.lon = lo; model.scene.refreshWeather(force: true)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
            model.scene.warmup(Int(ProcessInfo.processInfo.environment["MINICRAB_TICKS"] ?? "") ?? 60)
            write(PanelView(model: model).environment(\.colorScheme, .dark), "\(dir)/panel.png")
            write(MenuBarLabel.content(model)
                .padding(8).background(Color(white: 0.15)), "\(dir)/bar.png")
            exit(0)
        }
    }

    /// `--scenes DIR`: Clawd and the sky in a handful of situations, one PNG each.
    static func scenes(dir: String, thenExit: Bool = true) {
        func at(_ h: Int) -> Date { Calendar.current.date(bySettingHour: h, minute: 0, second: 0, of: Date())! }
        struct S { var name: String; var hour: Int; var wx: Int?; var busy = 0, waiting = 0, sessions = 1, pct = 20; var click = false; var ticks = 120 }
        let list = [
            S(name: "day-clear-work", hour: 13, wx: 0, busy: 1), S(name: "day-rain-idle", hour: 14, wx: 63),
            S(name: "dusk-wait", hour: 18, wx: 2, waiting: 1), S(name: "night-snow", hour: 22, wx: 73),
            S(name: "storm-crit", hour: 15, wx: 95, busy: 1, pct: 92), S(name: "sleep", hour: 23, sessions: 0, ticks: 80),
            S(name: "dead", hour: 12, wx: 0, pct: 100), S(name: "fog-dawn", hour: 6, wx: 45),
        ]
        var models: [(String, SceneModel)] = []
        for sc in list {
            let m = SceneModel()
            m.skySim.lat = -23.55; m.lon = -46.63
            m.skinOverride = skinFromEnv()
            m.clock = at(sc.hour)
            m.skySim.forceWeather = sc.wx
            var i = MascotInput(); i.sessions = sc.sessions; i.busy = sc.busy; i.waiting = sc.waiting; i.sessionPct = sc.pct
            m.clawd.observe(i)
            m.size = CGSize(width: 272, height: 56)
            m.warmup(sc.ticks)
            models.append((sc.name, m))
        }
        let sheet = VStack(alignment: .leading, spacing: 6) {
            ForEach(models.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 1) {
                    Text(models[i].0).font(.system(size: 9)).foregroundStyle(T.muted)
                    SceneCanvas(scene: models[i].1).frame(width: 272, height: 56)
                }
            }
        }.padding(10).background(T.bg)
        write(sheet, "\(dir)/sheet.png")
        if thenExit { exit(0) }
    }

    /// `--settings DIR`: every tab of the settings window as a PNG.
    static func settings(dir: String) {
        let model = AppModel(); model.persist = false
        if let l = ProcessInfo.processInfo.environment["MINICRAB_LANG"] { Prefs.shared.language = l }
        for tab in ["look", "bar", "system", "claude"] {
            write(SettingsView(model: model, tab: tab, scrolls: false), "\(dir)/settings-\(tab).png")
        }
        write(TokensView(period: 30), "\(dir)/tokens-30.png")
        write(TokensView(period: nil), "\(dir)/tokens-all.png")
        exit(0)
    }

    /// `--readme DIR` (with MINICRAB_DEMO=1): the pictures of the README: the panel, every settings tab, Clawd in a few situations.
    static func readme(dir: String) {
        DevFlags.offscreen = true
        let model = AppModel()
        let d = UserDefaults.standard
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            model.scene.warmup(90)
            for (name, open, period) in [("panel-collapsed", false, "day"), ("panel-details", true, "day"), ("panel-week", true, "week")] {
                d.set(open, forKey: "detailsOpen"); d.set(period, forKey: "period")
                write(PanelView(model: model).environment(\.colorScheme, .dark), "\(dir)/\(name).png")
            }
            for tab in ["look", "bar", "system", "claude"] {
                write(SettingsView(model: model, tab: tab, scrolls: false), "\(dir)/settings-\(tab).png")
            }
            scenes(dir: dir, thenExit: false)
            exit(0)
        }
    }

    /// `--float-test DIR`: opens the real floating window, and writes what the screen shows around it at a few moments
    /// (the bubble inflating, the card, folded into a bubble). Captures only our own window, which needs no permission.
    static func floatTest(dir: String) {
        let model = AppModel(); model.persist = false
        UserDefaults.standard.set([240.0, 640.0], forKey: "floatTopLeft")      // away from the menu bar, over the wallpaper
        let ctl = FloatingWidget.shared
        typealias Fn = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        guard let sym = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { print("no capture"); exit(1) }
        let capture = unsafeBitCast(sym, to: Fn.self)
        func shot(_ name: String) {
            guard let p = NSApp.windows.first(where: { $0 is NSPanel && $0.isVisible }) else { print("no panel for \(name)"); return }
            let f = p.frame.insetBy(dx: -30, dy: -30)
            let screenH = NSScreen.screens[0].frame.height
            let rect = CGRect(x: f.minX, y: screenH - f.maxY, width: f.width, height: f.height)     // CG coordinates: y down
            // option on-screen-only (1) | including window? Just the region of the screen: our own windows show, others do not.
            guard let img = capture(rect, 1, 0, 1)?.takeRetainedValue() else { print("capture failed \(name)"); return }
            try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(dir)/float-\(name).png"))
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
            ctl.show(model: model, from: NSRect(x: 900, y: (NSScreen.main?.frame.maxY ?? 800) - 40, width: 200, height: 40), animated: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { shot("1-inflating") }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { shot("2-card") }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { ctl.toggleExpanded() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.1) { shot("3-folding") }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.4) { shot("4-bubble") }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) { ctl.toggleExpanded() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 5.2) { shot("5-card-again"); ctl.hide(animated: false); exit(0) }
        }
    }

    /// `--icon DIR`: AppIcon.iconset/*.png for `iconutil -c icns` (see scripts/make-icon.sh).
    static func icon(dir: String) {
        let set = "\(dir)/AppIcon.iconset"
        try? FileManager.default.createDirectory(atPath: set, withIntermediateDirectories: true)
        for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256),
                           ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
            let view = IconView().frame(width: 1024, height: 1024).scaleEffect(CGFloat(px) / 1024).frame(width: CGFloat(px), height: CGFloat(px))
            let r = ImageRenderer(content: view); r.scale = 1
            guard let img = r.cgImage else { continue }
            try? NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(set)/icon_\(name).png"))
        }
        exit(0)
    }

    /// MINICRAB_SKIN=<id> previews a skin (built in or from the user folder) without touching the saved choice.
    private static func skinFromEnv() -> Skin? {
        guard let id = ProcessInfo.processInfo.environment["MINICRAB_SKIN"]?.lowercased() else { return nil }
        return Skins.all().first { $0.id == id }
    }

    private static func write<V: View>(_ v: V, _ path: String) {
        let r = ImageRenderer(content: v)
        r.scale = 2
        guard let img = r.cgImage else { return }
        let rep = NSBitmapImageRep(cgImage: img)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}


/// The app icon: an original mini crab on a deep-sea card. Not Clawd: the app's face is its own.
struct IconView: View {
    // o shell, d shadow, w eye white, k pupil and mouth
    static let art = [
        "..oo............oo..",
        ".oo..............oo.",
        ".ooo.o........o.ooo.",
        ".ooooo........ooooo.",
        "..ooo..ww..ww..ooo..",
        "...oo..wk..kw..oo...",
        "....oo..d..d..oo....",
        ".....oooooooooo.....",
        "....oooooooooooo....",
        "...ooooooooooooooo..",
        "...oooookooookoooo..",
        "....oooookkkkoooo...",
        ".....dddddddddd.....",
        "...dd.d.d..d.d.dd...",
        "..d...d......d...d..",
    ]

    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let card = Path(roundedRect: CGRect(x: w * 0.098, y: w * 0.098, width: w * 0.804, height: w * 0.804), cornerRadius: w * 0.18)
            ctx.fill(card, with: .linearGradient(Gradient(colors: [Color(hex: 0x2A7DA8), Color(hex: 0x0E2F4F)]),
                                                 startPoint: .zero, endPoint: CGPoint(x: 0, y: w)))
            ctx.drawLayer { l in
                l.clip(to: card)
                l.fill(Path(CGRect(x: 0, y: w * 0.73, width: w, height: w * 0.27)), with: .color(Color(hex: 0xE8C48A)))
                let u = (w * 0.68 / 20).rounded()
                let ox = ((w - 20 * u) / 2).rounded(), oy = (w * 0.76 - CGFloat(Self.art.count) * u).rounded()
                let colors: [Character: UInt32] = ["o": 0xFF6F59, "d": 0xC9402F, "w": 0xFFFFFF, "k": 0x1B1B22]
                for (y, row) in Self.art.enumerated() {
                    for (x, c) in row.enumerated() {
                        guard let hex = colors[c] else { continue }
                        l.fill(Path(CGRect(x: ox + CGFloat(x) * u, y: oy + CGFloat(y) * u, width: u, height: u)), with: .color(Color(hex: hex)))
                    }
                }
            }
        }
    }
}
