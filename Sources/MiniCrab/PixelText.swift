import SwiftUI

/// Numbers in the same chunky pixels as Clawd and the hearts. Only what a count or a price needs.
struct PixelText: View {
    let text: String
    var unit: CGFloat = 2.4
    var color: Color = T.textHi

    private static let glyphs: [Character: [String]] = [
        "0": [".##.", "#..#", "#..#", "#..#", "#..#", "#..#", ".##."], "1": [".#.", "##.", ".#.", ".#.", ".#.", ".#.", "###"],
        "2": [".##.", "#..#", "...#", "..#.", ".#..", "#...", "####"], "3": ["###.", "...#", "...#", ".##.", "...#", "...#", "###."],
        "4": ["#..#", "#..#", "#..#", "####", "...#", "...#", "...#"], "5": ["####", "#...", "###.", "...#", "...#", "#..#", ".##."],
        "6": [".##.", "#...", "#...", "###.", "#..#", "#..#", ".##."], "7": ["####", "...#", "...#", "..#.", ".#..", ".#..", ".#.."],
        "8": [".##.", "#..#", "#..#", ".##.", "#..#", "#..#", ".##."], "9": [".##.", "#..#", "#..#", ".###", "...#", "...#", ".##."],
        "$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.."], "≈": [".....", ".#...", "#.#.#", "...#.", ".#...", "#.#.#", "...#."],
        ".": [".", ".", ".", ".", ".", ".", "#"], ",": ["..", "..", "..", "..", "..", ".#", "#."],
    ]

    private var columns: Int { max(1, text.reduce(0) { $0 + (Self.glyphs[$1]?[0].count ?? 2) + 1 } - 1) }

    var body: some View {
        Canvas { ctx, _ in
            var path = Path(), x = 0
            for c in text {
                let glyph = Self.glyphs[c]                       // anything else is a space
                for (y, row) in (glyph ?? []).enumerated() {
                    for (dx, bit) in row.enumerated() where bit == "#" {
                        path.addRect(CGRect(x: CGFloat(x + dx) * unit, y: CGFloat(y) * unit, width: unit, height: unit))
                    }
                }
                x += (glyph?[0].count ?? 2) + 1
            }
            ctx.fill(path, with: .color(color))
        }
        .frame(width: CGFloat(columns) * unit, height: 7 * unit)
        .accessibilityElement()
        .accessibilityLabel(text)
    }

    static func dollars(_ usd: Double) -> String {
        "≈ $" + usd.formatted(.number.precision(.fractionLength(usd < 100 ? 2 : 0)))
    }
}
