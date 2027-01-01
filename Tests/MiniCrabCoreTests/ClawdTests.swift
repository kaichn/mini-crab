import XCTest
@testable import MiniCrabCore

final class ClawdTests: XCTestCase {
    func testDefaultFrameShape() {
        let p = Clawd.pixels(ClawdFrame())
        // Body spans the 18x12 grid; two eyes of 2 pixels each (open = 1,2 1,3) are black.
        XCTAssertFalse(p.body.isEmpty)
        XCTAssertEqual(p.eyes.reduce(0) { $0 + $1.w * $1.h }, 4)
        XCTAssertTrue(p.body.allSatisfy { $0.x >= 0 && $0.x + $0.w <= 18 && $0.y >= 0 && $0.y < 12 })
    }

    func testFlipHidesLowerHalfRowAndBurrowClipsAtGround() {
        var f = ClawdFrame(); f.flip = true
        XCTAssertTrue(Clawd.pixels(f).body.allSatisfy { $0.y < 10 })
        var d = ClawdFrame(); d.dig = 4
        XCTAssertTrue(Clawd.pixels(d).body.allSatisfy { $0.y < 10 })
    }

    func testSequencesAndClickActs() {
        XCTAssertEqual(Set(Clawd.seqs.keys), Set(Clawd.seqNames + Clawd.finishActs))
        XCTAssertFalse(Clawd.clickActs.contains("celebrate"))
        XCTAssertFalse(Clawd.clickActs.contains("waddle"))   // slides in from the side
        XCTAssertEqual(Clawd.actLen("jump"), Clawd.seqs["jump"]!.count)
    }

    func testMoodFollowsSessionsAndLimit() {
        let m = Mascot(seed: 1, entrance: false)
        var i = MascotInput()
        _ = m.step(areaWidth: 200, mouseLook: nil); m.observe(i); XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).mood, "sleep")
        i.sessions = 2; i.busy = 1; m.observe(i)
        XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).mood, "work")
        i.waiting = 1; m.observe(i)
        XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).mood, "wait")
        i.sessionPct = 100; m.observe(i)
        XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).mood, "dead")
    }

    private func working() -> Mascot {
        let m = Mascot(seed: 1, entrance: false)
        var i = MascotInput(); i.sessions = 1; i.busy = 1; m.observe(i)
        return m
    }

    func testMenuBarClawdTypesWhileWorking() {
        let m = working()
        let a = m.barPicture(.lively).frame, b = m.barPicture(.lively).frame
        XCTAssertNotEqual(a.arms, b.arms)          // consecutive pictures: the other hand
        XCTAssertNotEqual(a.kb, b.kb)
        XCTAssertEqual(Clawd.pixels(a).lit.count, 1)
        XCTAssertTrue(Clawd.pixels(a).kbd.allSatisfy { $0.y >= 8 && $0.y + $0.h <= 12 })     // under the body, over the legs
        XCTAssertTrue(Clawd.pixels(ClawdFrame()).kbd.isEmpty)
        // Calm rests between bursts; still never moves.
        let calm = working()
        XCTAssertLessThan(Set((0..<10).map { _ in calm.barPicture(.calm).frame.kb }).count, 6)
        let still = working()
        XCTAssertEqual(still.barPicture(.still).frame, still.barPicture(.still).frame)
    }

    func testMenuBarClawdSleepsWhenNobodyUsesClaude() {
        func bar(_ before: MascotInput, _ i: MascotInput, ago: Double, _ motion: BarMotion = .calm) -> [MascotOut] {
            let m = Mascot(seed: 1, entrance: false), t = Date().addingTimeInterval(-ago)
            m.observe(before, now: t); m.observe(i, now: t)
            return (0..<40).map { _ in m.barPicture(motion) }
        }
        var busy = MascotInput(); busy.sessions = 1; busy.busy = 1
        var idle = MascotInput(); idle.sessions = 1
        var waiting = idle; waiting.waiting = 1
        for asleep in [bar(busy, MascotInput(), ago: 0), bar(busy, idle, ago: 700)] {
            let late = asleep.suffix(20)                     // past the digging
            XCTAssertTrue(late.allSatisfy { $0.frame.eyes == "closed" && $0.frame.dig > 0 })
            XCTAssertEqual(Set(late.map(\.barZ)), [1, 2, 3])
        }
        for awake in [bar(idle, busy, ago: 700), bar(busy, waiting, ago: 700), bar(busy, idle, ago: 0)] {
            XCTAssertTrue(awake.allSatisfy { $0.barZ == 0 })
        }
        XCTAssertEqual(Set(bar(busy, idle, ago: 700, .still).map(\.barZ)), [2])
    }

    func testRisingUsageKeepsClawdAwake() {
        for sessions in [0, 1] {                             // claude.ai in use: no session works, but the percent goes up
            let m = Mascot(seed: 1, entrance: false), t = Date().addingTimeInterval(-3600)
            func asleep(_ pct: Int, at s: Double) -> Bool {
                var i = MascotInput(); i.sessions = sessions; i.sessionPct = pct
                m.observe(i, now: t.addingTimeInterval(s))
                return (0..<20).map { _ in m.barPicture(.calm) }.last!.barZ > 0
            }
            var busy = MascotInput(); busy.sessions = 1; busy.busy = 1; busy.sessionPct = 20
            m.observe(busy, now: t)
            XCTAssertTrue(asleep(20, at: 0))
            XCTAssertFalse(asleep(21, at: 3590))             // went up just now
            XCTAssertFalse(asleep(21, at: 3595))             // and he stays up for a while
            XCTAssertEqual(asleep(21, at: 4300), sessions == 0)   // (step() reads the real clock for open sessions)
            XCTAssertEqual(asleep(5, at: 4310), sessions == 0)    // a reset is not use
        }
    }

    func testMenuBarSamplingShowsEveryFinishMove() {
        for motion in [BarMotion.calm, .lively] {
            for move in Clawd.finishActs {
                let m = working()
                var i = MascotInput(); i.sessions = 1; m.observe(i); m.finish(move)
                let seen = (0..<8).map { _ in m.barPicture(motion).frame }
                XCTAssertGreaterThan(Set(seen.map { "\($0)" }).count, 1, "\(motion) \(move)")
            }
        }
    }

    func testFinishMovesStayInPlaceAndEndAtRest() {
        for move in Clawd.finishActs {
            let s = Clawd.seqs[move]!
            XCTAssertLessThan(s.count, BarMotion.still.ticks, move)      // else a still menu bar would freeze in mid-move
            XCTAssertTrue(s.allSatisfy { $0.x == 0 }, move)
            XCTAssertEqual(s.last, ClawdFrame(), move)
        }
    }

    func testFinishDeckVaries() {
        for seed in 0..<50 {
            var d = FinishDeck(seed: UInt64(seed)); let n = Clawd.finishActs.count
            let got = (0..<n * 4).map { _ in d.next() }
            XCTAssertEqual(Set(got.prefix(n)).count, n)
            XCTAssertFalse(zip(got, got.dropFirst()).contains { $0 == $1 })
        }
    }

    func testFinishDoesNotCutTheResetPartyOrADeadClawd() {
        let m = Mascot(seed: 1, entrance: false)
        m.celebrate(); m.finish("bow"); XCTAssertEqual(m.act, "celebrate")
        let d = Mascot(seed: 1, entrance: false)
        var i = MascotInput(); i.sessions = 1; i.sessionPct = 100; d.observe(i); d.finish("bow"); XCTAssertNil(d.act)
    }

    func testSkinParse() throws {
        let s = try XCTUnwrap(SkinParser.parse("---\nname: Hat\nr: #DC2626\n---\n..r\n.rr\n", id: "Hat"))
        XCTAssertEqual(s.layers.count, 1)
        XCTAssertEqual(s.layers[0].px.count, 3)
        XCTAssertEqual(s.layers[0].px[0], [2, -2])   // art sits right above the head
    }

    func testSunCalcIsPlausibleForSaoPaulo() {
        let d = Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 17, hour: 12))!
        let s = Wx.sunCalc(lat: -23.55, lon: -46.63, now: d)
        // sunCalc answers in this computer's time: compare in UTC, so the test passes in any zone.
        let zone = Double(TimeZone.current.secondsFromGMT(for: d)) / 3600
        func utc(_ minutes: Double) -> Double { (minutes / 60 - zone + 24).truncatingRemainder(dividingBy: 24) }
        XCTAssertEqual(utc(s.sr), 8.5, accuracy: 1.2)     // ~5:40 in São Paulo
        XCTAssertEqual(utc(s.ss), 21.2, accuracy: 1.2)
    }

    func testMoonAgeInRange() {
        let a = Wx.moonAge()
        XCTAssertTrue(a >= 0 && a < 29.6)
    }
}

final class ArtDocTests: XCTestCase {
    /// The "dance" example in docs/CREATING-ART.md must stay valid.
    func testDanceExampleFromDocs() {
        let F = Clawd.F
        let bo = F("default", 1, 0, 0, "", "")
        let dance = F("left/down/left", 2, 0, 0, "", "") + F("right/down/right", 2, 0, 0, "", "") +
                    F("arms-up", 2, 1, 0, "", "") + F("arms-up", 3, 0, 0, "", "") + bo
        XCTAssertEqual(dance.count, 10)
        XCTAssertEqual(dance[0].eyes, "left"); XCTAssertEqual(dance[0].feet, "left")
        XCTAssertEqual(dance[0].x, 0)   // starts in place, so a click may pick it
        for f in dance { XCTAssertFalse(Clawd.pixels(f).body.isEmpty) }
    }

    func testExampleSkinFileParses() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("docs/examples/headphones.txt")
        let s = try XCTUnwrap(SkinParser.parse(try String(contentsOf: url, encoding: .utf8), id: "headphones"))
        XCTAssertEqual(s.layers.count, 2)
        XCTAssertEqual(s.layers.flatMap(\.px).map { $0[1] }.min(), -2)   // top: -2
    }
}

final class DevMenuTests: XCTestCase {
    func testForcesAndAuto() {
        let m = Mascot(seed: 3, entrance: false)
        var i = MascotInput(); i.sessions = 1; m.observe(i)
        XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).mood, "idle")
        m.forceMood = "work"
        XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).mood, "work")
        m.forceHalves = 0                                   // zero hearts always lies down
        XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).mood, "dead")
        m.auto()
        XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).mood, "idle")
        m.play("spin")
        XCTAssertEqual(m.step(areaWidth: 200, mouseLook: nil).frame.eyes, Clawd.seqs["spin"]![0].eyes)
        m.play("nope")                                      // unknown moves are ignored
    }

    func testForcedPhaseMakesNight() {
        let s = Sky(seed: 1)
        // A longitude that fits this computer's zone: elsewhere the sun sets "before" it rises and noon is night.
        let lon = Double(TimeZone.current.secondsFromGMT()) / 240
        s.forcePhase = "night"
        XCTAssertFalse(s.step(w: 200, h: 50, lon: lon).stars.isEmpty)
        s.forcePhase = "day"
        XCTAssertTrue(s.step(w: 200, h: 50, lon: lon).stars.isEmpty)
    }
}
