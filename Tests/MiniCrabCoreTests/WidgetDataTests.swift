import XCTest
@testable import MiniCrabCore

final class WidgetDataTests: XCTestCase {
    func testSurvivesTheFileAndCarriesClawd() throws {
        let u = Usage(session: UsageLine(percent: 42, reset: nil), week: nil, fable: nil, day: nil, week7: nil)
        let d = WidgetData(usage: u, busy: 1, waiting: 0, skin: .classic)
        let back = try JSONDecoder().decode(WidgetData.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back, d)
        XCTAssertEqual(back.session, 42)
        XCTAssertFalse(back.clawd.first?.rects.isEmpty ?? true)
    }
}
