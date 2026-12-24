import Foundation

/// What a transcript's tokens would cost at Anthropic's API list prices (USD). An estimate for comparison:
/// a subscription is not billed per token.
/// Source: https://platform.claude.com/docs/en/about-claude/pricing, read 2026-12-24. Update the table with new models.
public enum ApiPrice {
    /// Dollars per million tokens.
    struct Rate { let input, write5m, write1h, read, output: Double }

    private static func rate(_ input: Double, _ output: Double, read: Double? = nil) -> Rate {
        Rate(input: input, write5m: input * 1.25, write1h: input * 2, read: read ?? input * 0.1, output: output)
    }

    /// Exact keys on purpose: a prefix would price "opus-5-6" as "opus-5".
    static let rates: [String: Rate] = [
        "fable-5-2": rate(8, 40, read: 0.2), "mythos-5-2": rate(8, 40, read: 0.2),
        "fable-5-1": rate(10, 50, read: 0.25), "mythos-5-1": rate(10, 50, read: 0.25),
        "fable-5": rate(10, 50), "mythos-5": rate(10, 50),
        "opus-5-6": rate(4, 20, read: 0.2), "opus-5-5": rate(4, 20, read: 0.2),
        "opus-5": rate(5, 25), "opus-4-8": rate(5, 25), "opus-4-7": rate(5, 25), "opus-4-6": rate(5, 25), "opus-4-5": rate(5, 25),
        "opus-4-1": rate(15, 75), "opus-4": rate(15, 75),
        "sonnet-5-6": rate(2, 10, read: 0.1), "sonnet-5-5": rate(2, 10, read: 0.1), "sonnet-5": rate(2, 10),
        "sonnet-4-6": rate(3, 15), "sonnet-4-5": rate(3, 15), "sonnet-4": rate(3, 15),
        "haiku-5-5": rate(0.1, 0.5), "haiku-4-5": rate(1, 5),
    ]
    /// Fast mode has its own input and output prices; the cache multipliers stay the model's.
    static let fast: [String: (input: Double, output: Double)] = [
        "fable-5-2": (16, 80), "mythos-5-2": (16, 80), "opus-5-6": (8, 40), "opus-5-5": (8, 40), "opus-5": (10, 50),
    ]

    /// One reply's `usage`. `complete` is false when a model (or its fast price) is not in the table.
    public static func cost(model: String, usage: [String: Any]) -> (usd: Double, complete: Bool) {
        var total = request(model: model, usage: usage)
        // The advisor's tokens are not in the reply's own counts: they are listed apart, under their own model.
        for it in usage["iterations"] as? [[String: Any]] ?? [] where it["type"] as? String == "advisor_message" {
            let a = request(model: it["model"] as? String ?? "", usage: it)
            total = (total.usd + a.usd, total.complete && a.complete)
        }
        return total
    }

    private static func request(model: String, usage: [String: Any]) -> (usd: Double, complete: Bool) {
        func n(_ d: [String: Any], _ k: String) -> Double { (d[k] as? NSNumber)?.doubleValue ?? 0 }
        let key = ModelName.key(model)
        guard var r = rates[key] else { return (0, false) }
        if usage["speed"] as? String == "fast" {
            guard let f = fast[key] else { return (0, false) }
            let k = f.input / r.input
            r = Rate(input: f.input, write5m: r.write5m * k, write1h: r.write1h * k, read: r.read * k, output: f.output)
        }
        let input = n(usage, "input_tokens"), read = n(usage, "cache_read_input_tokens"), output = n(usage, "output_tokens")
        let written = n(usage, "cache_creation_input_tokens")
        let hour = n(usage["cache_creation"] as? [String: Any] ?? [:], "ephemeral_1h_input_tokens")
        // Haiku 5.5 is priced by the length of each prompt.
        let long = key == "haiku-5-5" && input + read + written > 100_000 ? 5.0 : 1
        let region = usage["inference_geo"] as? String == "us" ? 1.1 : 1
        let tokens = input * r.input + max(0, written - hour) * r.write5m + hour * r.write1h + read * r.read + output * r.output
        let searches = n(usage["server_tool_use"] as? [String: Any] ?? [:], "web_search_requests")
        return (tokens * long * region / 1_000_000 + searches * 0.01, true)
    }
}
