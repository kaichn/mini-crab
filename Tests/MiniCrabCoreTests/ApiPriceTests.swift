import XCTest
@testable import MiniCrabCore

final class ApiPriceTests: XCTestCase {
    private let m = 1_000_000

    func testEveryKindOfTokenHasItsOwnPrice() {
        let u: [String: Any] = ["input_tokens": m, "output_tokens": m, "cache_read_input_tokens": m,
                                "cache_creation_input_tokens": 2 * m, "cache_creation": ["ephemeral_1h_input_tokens": m]]
        // Opus 5.6: 4 in + 20 out + 0.20 read + 5 (5 min write) + 8 (1 hour write)
        XCTAssertEqual(ApiPrice.cost(model: "claude-opus-5-6", usage: u).usd, 37.2, accuracy: 0.0001)
        XCTAssertEqual(ApiPrice.cost(model: "claude-opus-5", usage: ["input_tokens": m]).usd, 5, accuracy: 0.0001)
    }

    func testCostUpToAnHour() {
        var p = ProjectUsage()
        p.usd = [10: 1, 11: 2, 12: 4]
        XCTAssertEqual(p.cost(sinceHour: 11).usd, 6)
        XCTAssertEqual(p.cost(sinceHour: 10, through: 11).usd, 3)
    }

    func testUnknownModelIsIncompleteNotFree() {
        XCTAssertFalse(ApiPrice.cost(model: "claude-opus-9", usage: ["input_tokens": m]).complete)
    }

    func testFastModeHaikuLengthAndAdvisor() {
        XCTAssertEqual(ApiPrice.cost(model: "claude-opus-5-6", usage: ["input_tokens": m, "speed": "fast"]).usd, 8, accuracy: 0.0001)
        XCTAssertEqual(ApiPrice.cost(model: "claude-haiku-5-5", usage: ["input_tokens": 100_000]).usd, 0.01, accuracy: 0.0001)
        XCTAssertEqual(ApiPrice.cost(model: "claude-haiku-5-5", usage: ["input_tokens": 200_000]).usd, 0.1, accuracy: 0.0001)
        let advised: [String: Any] = ["input_tokens": m, "iterations": [["type": "message", "input_tokens": m],
                                      ["type": "advisor_message", "model": "claude-opus-5-6", "input_tokens": m]]]
        XCTAssertEqual(ApiPrice.cost(model: "claude-sonnet-5-6-20261001", usage: advised).usd, 6, accuracy: 0.0001)
    }
}
