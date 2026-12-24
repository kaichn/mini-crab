import SwiftUI
import MiniCrabCore

/// The widget's face, in the panel's look: a night sky with Clawd, the 5-hour number and the two bars.
/// Widgets cannot animate, so he holds a pose.
public struct WidgetCard: View {
    let data: WidgetData?
    let wide: Bool
    public init(data: WidgetData?, wide: Bool) { self.data = data; self.wide = wide }

    public static let background = LinearGradient(colors: [Color(hex: "#1A1A1F"), Color(hex: "#2B2F3D")], startPoint: .top, endPoint: .bottom)

    public var body: some View {
        if let d = data {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .bottom) {
                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text(d.session.map(String.init) ?? "--").font(.system(size: 34, weight: .light)).foregroundStyle(level(d.session))
                        Text("%").font(.system(size: 14)).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 4)
                    clawd(d).frame(width: wide ? 72 : 48, height: wide ? 52 : 36)
                }
                bar("5h", d.session, d.sessionReset, level(d.session))
                bar("W", d.week, d.weekReset, Color(hex: "#60A5FA"))
                if wide {
                    Text(d.status)
                        .font(.system(size: 11, weight: .medium)).foregroundStyle(d.waiting > 0 ? Color(hex: "#FBBF24") : .secondary)
                }
            }
            .environment(\.colorScheme, .dark)
        } else {
            Text("Mini Crab").font(.system(size: 12)).foregroundStyle(.secondary).environment(\.colorScheme, .dark)
        }
    }

    private func level(_ p: Int?) -> Color { Color(hex: (p ?? 0) >= 85 ? "#F87171" : (p ?? 0) >= 60 ? "#FBBF24" : "#4ADE80") }

    private func bar(_ label: String, _ percent: Int?, _ reset: Date?, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).font(.system(size: 9.5, weight: .semibold))
                Spacer()
                if let reset, reset > Date() { Text(reset, style: .relative).multilineTextAlignment(.trailing).font(.system(size: 9.5)).monospacedDigit() }
            }
            .foregroundStyle(.secondary)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.15))
                    Capsule().fill(color).frame(width: g.size.width * CGFloat(min(max(percent ?? 0, 0), 100)) / 100)
                }
            }
            .frame(height: 5)
        }
    }

    private func clawd(_ d: WidgetData) -> some View {
        Canvas { ctx, size in
            let u = min(size.width / CGFloat(Clawd.W), size.height / CGFloat(Clawd.H))
            let ox = size.width - u * CGFloat(Clawd.W), oy = size.height - u * CGFloat(Clawd.H)
            for layer in d.clawd {
                var path = Path()
                for r in layer.rects where r.count == 4 { path.addRect(CGRect(x: ox + r[0] * u, y: oy + r[1] * u, width: r[2] * u, height: r[3] * u)) }
                ctx.fill(path, with: .color(Color(hex: layer.color)))
            }
        }
    }
}

private extension Color {
    init(hex: String) {
        let v = UInt32(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")).suffix(6), radix: 16) ?? 0
        self.init(.sRGB, red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255)
    }
}
