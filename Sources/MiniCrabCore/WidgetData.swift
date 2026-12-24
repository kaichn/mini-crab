import Foundation

/// What the app hands to its widget, as a small JSON file. The widget is sandboxed and may only read it.
public struct WidgetData: Codable, Equatable, Sendable {
    /// Clawd as drawn now: coloured rectangles on his pixel grid, so the widget needs no skin files.
    public struct Layer: Codable, Equatable, Sendable {
        public var color: String
        public var rects: [[Double]]                    // x, y, width, height
        public init(color: String, rects: [PRect]) { self.color = color; self.rects = rects.map { [$0.x, $0.y, $0.w, $0.h] } }
    }
    public var session: Int?, sessionReset: Date?
    public var week: Int?, weekReset: Date?
    public var busy = 0, waiting = 0
    public var status = ""                               // worded by the app, in the chosen language
    public var clawd: [Layer] = []

    public init(usage: Usage?, busy: Int, waiting: Int, skin: Skin) {
        session = usage?.session?.percent; sessionReset = usage?.session?.reset
        week = usage?.week?.percent; weekReset = usage?.week?.reset
        self.busy = busy; self.waiting = waiting
        let p = Clawd.pixels(ClawdFrame(), skin: skin)
        clawd = [Layer(color: skin.body, rects: p.body), Layer(color: skin.eyes, rects: p.eyes)]
        clawd += zip(skin.layers, p.acc).map { Layer(color: $0.color, rects: $1) }
    }

    /// In the real home folder: inside the widget's sandbox `NSHomeDirectory` is its container.
    public static var file: URL {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home + "/Library/Application Support/MiniCrab/widget.json")
    }
    public static func load() -> WidgetData? { (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Self.self, from: $0) } }
    /// True when the file changed.
    public func save() -> Bool {
        let e = JSONEncoder(); e.outputFormatting = .sortedKeys
        guard let new = try? e.encode(self), new != (try? Data(contentsOf: Self.file)) else { return false }
        return (try? new.write(to: Self.file, options: .atomic)) != nil
    }
}
