import XCTest
@testable import MiniCrabCore

final class SessionChangesTests: XCTestCase {
    private func s(_ pid: Int32, busy: Bool = false, waiting: Bool = false) -> ClaudeSession {
        ClaudeSession(pid: pid, name: "s\(pid)", cwd: "", busy: busy, waiting: waiting, git: nil)
    }

    func testFinishedIsBusyToIdleOnly() {
        let old = [s(1, busy: true), s(2, busy: true), s(3, busy: true), s(4), s(5, busy: true)]
        let new = [s(1), s(2, waiting: true), s(3, busy: true), s(4), s(6)]   // 5 is gone, 6 is new
        XCTAssertEqual(SessionChanges.finished(old: old, new: new).map(\.pid), [1])
        XCTAssertEqual(SessionChanges.finished(old: [], new: new), [])
    }

    func testWaitingIsSeenWhenAnotherStopsAtTheSameTime() {
        XCTAssertEqual(SessionChanges.newlyWaiting(old: [s(1, waiting: true), s(2, busy: true)],
                                                   new: [s(1, busy: true), s(2, waiting: true)]).map(\.pid), [2])
        XCTAssertEqual(SessionChanges.newlyWaiting(old: [s(1, waiting: true)], new: [s(1, waiting: true)]), [])
    }
}
