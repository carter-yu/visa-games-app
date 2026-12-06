import Foundation
import VisaCore

/// 貓貓天平 board state (design §2.1, §3.5, §4.5, §4.6, §5.2, §5.5): the child moves only lying cats; the given pan
/// never changes; cats land in ten-frame order; the tray refills from its first empty slot. Only 確認 judges the count
/// (Carter, 2026-12-06): a matching count alone never completes; a right 確認 completes once the beam is still; a wrong
/// one is one miss for the app's wrong-answer policy and the round stays open. Moving cats is never a miss.
final class CatBalanceBoardTests {
    private static let flight = CatBalanceBoard.flightSeconds
    private static let beam = CatBalanceBoard.beamSeconds
    private static let pause = Double(WrongAnswerPolicy.thinkPauseSeconds)

    private func board(_ given: CatBalanceGiven, side: CatBalanceSide = .left, kind: ActivityKind? = nil,
                       reduceMotion: Bool = false) -> CatBalanceBoard {
        let mode: ActivityKind
        switch given {
        case .cats: mode = .catBalanceCats
        case .numeral: mode = .catBalanceNumber
        case .sum: mode = .catBalanceAdd
        }
        return CatBalanceBoard(question: CatBalanceQuestion(kind: kind ?? mode, given: given, givenSide: side), now: 0,
                               reduceMotion: reduceMotion)
    }

    /// Taps tray slots `slots` 0.2 s apart from `start`, then lands them all; returns the time after the last landing.
    @discardableResult
    private func place(_ board: inout CatBalanceBoard, slots: [Int], start: Double) -> Double {
        var now = start
        for slot in slots {
            if case .launched = board.tapTray(slot: slot, now: now) {} else { preconditionFailure("slot \(slot) did not launch") }
            now += 0.2
        }
        let landed = now + Self.flight
        _ = board.advance(now: landed)
        return landed
    }

    // MARK: Ten-frame order, tray refill, given side locked

    func testCatsLandInTenFrameOrderAndTheTrayRefills() {
        var b = board(.numeral(10))
        expectEqual(b.trayCount, 10)
        expectEqual((0..<10).map { b.catInTray(slot: $0) }, (0..<10).map { Optional($0) })
        // A tap launches the tray cat to the next free cell; it weighs nothing until it lands.
        expectEqual(b.tapTray(slot: 3, now: 1), .launched(cat: 3, cell: 0))
        expectEqual(b.childWeight, 0)
        expectTrue(b.isAirborne)
        expectEqual(b.tapTray(slot: 3, now: 1.3), .empty, "a flying cat cannot be tapped again")
        expectEqual(b.tapTray(slot: 7, now: 1.5), .launched(cat: 7, cell: 1), "cells assigned at tap time, in tap order")
        expectEqual(b.advance(now: 1 + Self.flight), [.landed(count: 1)])
        expectEqual(b.cell(of: 3), 0)
        expectEqual(b.advance(now: 1.5 + Self.flight), [.landed(count: 2)])
        expectEqual(b.childWeight, 2)
        // Front row 1–5 left to right, then the back row 6–10 raised 26u in the same columns (not staggered).
        for cell in 0..<10 {
            let column = Double(cell % 5), row = Double(cell / 5)
            expectEqual(CatBalanceLayout.cellCentreX(cell, panCentreX: 990), 990 - 144 + 72 * column, accuracy: 1e-9)
            expectEqual(CatBalanceLayout.cellBottomY(cell, surfaceY: 308), 308 - 26 * row, accuracy: 1e-9)
        }
        place(&b, slots: [0, 1, 2, 4, 5, 6, 8], start: 3)
        expectEqual(b.childWeight, 9)
        expectEqual(b.panOrder.count, 9)
        expectEqual(b.trayCount, 1)
        expectEqual(b.catInTray(slot: 9), 9)
        // A pan cat goes back to the tray's first empty slot; the cats behind it close up (the frame stays contiguous).
        let geometry = b.geometry(at: 20)
        let cell1 = CatBalanceLayout.cellRect(1, panCentreX: geometry.panCentreX(.right), surfaceY: geometry.surfaceY(.right))
        let movedUp = b.panOrder[2]
        expectEqual(b.tapChildPan(at: LineMatchPoint(x: cell1.midX, y: cell1.midY), now: 20), .returning(cat: 7, slot: 0))
        expectEqual(b.childWeight, 8, "it leaves the pan at once")
        expectEqual(b.cell(of: movedUp), 1)
        expectEqual(b.firstFreeTraySlot, 1, "slot 0 is reserved for the returning cat")
        _ = b.advance(now: 20 + Self.flight)
        expectEqual(b.catInTray(slot: 0), 7)
        expectEqual(b.trayCount, 2)
        // Ten cats in all, always: tray + reserved + pan + air + stylus.
        expectEqual(b.places.count, 10)
        // A tap on the pan that misses every cat by more than 30u does nothing.
        expectEqual(b.tapChildPan(at: LineMatchPoint(x: 990, y: 140), now: 22), .empty)
        print("  cat balance board: tray → next cell in tap order (front row 1–5, back row 6–10 raised 26u); pan cat → first empty tray slot, the rest close up; 10 cats always")
    }

    func testTheGivenSideIsLockedAndTheChildOnlyMovesLyingCats() {
        // 貓對貓: given cats may be tapped to count (badges 1…N), they never move; a counted one says nothing new.
        var cats = board(.cats(3))
        let given = cats.question.given
        let geometry = cats.geometry(at: 1)
        let firstGiven = CatBalanceLayout.cellRect(0, panCentreX: geometry.panCentreX(.left), surfaceY: geometry.surfaceY(.left))
        expectEqual(cats.tapGiven(at: LineMatchPoint(x: firstGiven.midX, y: firstGiven.midY), now: 1), .countedGiven(k: 1, total: 3))
        expectEqual(cats.tapGiven(at: LineMatchPoint(x: firstGiven.midX, y: firstGiven.midY), now: 2), .givenAlreadyCounted)
        expectEqual(cats.givenCounted, [0])
        expectEqual(cats.question.given, given)
        expectEqual(cats.givenWeight, 3)
        expectEqual(cats.trayCount, 10, "counting the given side never takes a tray cat")
        // 數字對貓 / 加埋: a numeral tap reads it and flashes its paw prints; it never moves.
        var sum = board(.sum(1, 2))
        let blocks = CatBalanceLayout.numeralBlocks([1, 2], panCentreX: sum.geometry(at: 1).panCentreX(.left),
                                                    surfaceY: sum.geometry(at: 1).surfaceY(.left))
        expectEqual(blocks.map(\.value), [1, 2])
        expectEqual(sum.tapGiven(at: LineMatchPoint(x: blocks[1].bounds.midX, y: blocks[1].bounds.midY), now: 1),
                    .numeral(index: 1, value: 2))
        expectEqual(sum.pawFlash?.index, 1)
        expectEqual(sum.question.given, .sum(1, 2))
        // A tap on the given pan never goes to the child's pan API, and the child's pan API never reaches the given side.
        expectEqual(sum.tapChildPan(at: LineMatchPoint(x: blocks[0].bounds.midX, y: blocks[0].bounds.midY), now: 3), .empty)
        // Dropping a dragged cat on the given side floats it back (no weight there, no miss); the line is said once.
        expectTrue(sum.beginDrag(fromTraySlot: 4, now: 4) != nil)
        let onGiven = LineMatchPoint(x: 290, y: 280)
        expectEqual(sum.endDrag(at: onGiven, now: 4.5), .otherSide(firstTime: true))
        expectEqual(sum.givenWeight, 3)
        _ = sum.advance(now: 6)
        expectEqual(sum.catInTray(slot: 4), 4, "it floated back to its own slot")
        expectTrue(sum.beginDrag(fromTraySlot: 4, now: 7) != nil)
        expectEqual(sum.endDrag(at: onGiven, now: 7.5), .otherSide(firstTime: false))
        expectEqual(sum.otherSideDrops, 2)
        print("  cat balance board: the given side never moves — 貓對貓 counts (badges once), numerals read and flash paws; a drop there floats back, line once")
    }

    // MARK: Only 確認 judges (Carter, 2026-12-06; the 連一連 完成 pattern)

    func testAMatchingCountAloneNeverCompletes() {
        var b = board(.numeral(3))
        // The opening: the beam starts level and goes down on the given side.
        expectEqual(b.displayedTilt(at: 0), 0, accuracy: 1e-9)
        expectEqual(b.displayedTilt(at: 5), 8.5, accuracy: 1e-9)
        expectFalse(b.canConfirm, "確認 is grey with an empty pan")
        let landed = place(&b, slots: [0, 1], start: 5)
        expectFalse(b.isBalanced)
        expectTrue(b.canConfirm, "lit once a cat lies on the pan, right count or not")
        _ = b.tapTray(slot: 2, now: landed + 1)
        expectFalse(b.canConfirm, "grey while a cat is in the air")
        let third = landed + 1 + Self.flight
        expectEqual(b.advance(now: third), [.landed(count: 3)])
        expectTrue(b.isBalanced)
        expectTrue(b.canConfirm)
        // Balanced, settled, nothing in the air: the level beam, the mint fulcrum and the answer still show it (that
        // feedback is unchanged), but nothing is due and the round never completes on its own.
        expectFalse(b.showsBalanced(at: third), "not while the beam moves")
        expectTrue(b.showsBalanced(at: third + Self.beam), "mint fulcrum and the answer once still")
        expectNil(b.nextCheckAt)
        for later in [third + Self.beam, third + Self.beam + 0.6, third + 60, third + 3_600] {
            expectEqual(b.advance(now: later), [])
        }
        expectFalse(b.isComplete)
        expectNil(b.confirmedAt)
        expectNil(b.completedAt)
        // Input stays open: the child may still change the count.
        expectEqual(b.tapTray(slot: 3, now: third + 3_601), .launched(cat: 3, cell: 3))
        // Carter's case: all ten cats on, then three off, down to 7 = 7. It waits for 確認.
        var dump = board(.numeral(7))
        var now = place(&dump, slots: Array(0..<10), start: 1) + 1
        expectEqual(dump.childWeight, 10)
        for _ in 0..<3 {
            let g = dump.geometry(at: now)
            let last = CatBalanceLayout.cellRect(dump.panOrder.count - 1, panCentreX: g.panCentreX(.right),
                                                 surfaceY: g.surfaceY(.right))
            if case .returning = dump.tapChildPan(at: LineMatchPoint(x: last.midX, y: last.midY), now: now) {} else {
                preconditionFailure("a pan cat did not go back")
            }
            now += 1
            _ = dump.advance(now: now)
        }
        expectEqual(dump.childWeight, 7)
        expectTrue(dump.isBalanced)
        for later in [now, now + 1, now + 120] { expectFalse(dump.advance(now: later).contains(.completed)) }
        expectFalse(dump.isComplete, "7 = 7 by taking cats off still waits for 確認")
        expectEqual(dump.resultFields["balanced"], .bool(false))
        // No idle hint while balanced and not yet confirmed (as before: it would give the answer away).
        expectNil(dump.idleHint(now: now + 600))
        print("  cat balance board: a matching count alone never completes (Carter's 10 on, 3 off = 7 waits); 確認 lit once a cat lies on the pan, grey while one moves; beam / mint / answer feedback unchanged")
    }

    func testARightConfirmCompletesOnceTheBeamIsStill() {
        var b = board(.numeral(3))
        let landed = place(&b, slots: [0, 1, 2], start: 5)
        let settles = b.motion.settlesAt
        expectTrue(b.isBalanced)
        // 確認 while the beam still settles: the round is won at once (input closes), its finish once the beam is still.
        expectFalse(b.isStill(at: landed))
        expectEqual(b.confirm(now: landed), .right(count: 3))
        expectTrue(b.isComplete)
        expectEqual(b.confirmedAt ?? 0, landed, accuracy: 1e-9)
        expectTrue(b.showsBalanced(at: landed), "mint and the answer from the right 確認")
        expectEqual(b.nextCheckAt ?? 0, settles, accuracy: 1e-9)
        expectEqual(b.advance(now: settles - 0.01), [])
        expectNil(b.completedAt)
        expectEqual(b.advance(now: settles), [.completed])
        expectEqual(b.completedAt ?? 0, settles, accuracy: 1e-9)
        expectEqual(b.advance(now: landed + 10), [], "once")
        expectEqual(b.confirm(now: landed + 11), .locked)
        expectEqual(b.tapTray(slot: 5, now: landed + 11), .locked)
        expectEqual(b.tapChildPan(at: LineMatchPoint(x: 846, y: 290), now: landed + 11), .locked)
        expectEqual(b.tapGiven(at: LineMatchPoint(x: 290, y: 280), now: landed + 11), .locked)
        expectNil(b.beginDrag(fromTraySlot: 5, now: landed + 11))
        expectNil(b.idleHint(now: landed + 60))
        expectFalse(b.canConfirm)
        expectEqual(b.confirms, 1)
        // Already still: the finish is due at the 確認 itself (no extra hold).
        var c = board(.cats(2))
        let still = place(&c, slots: [0, 1], start: 0) + 5
        expectEqual(c.confirm(now: still), .right(count: 2))
        expectEqual(c.nextCheckAt ?? 0, still, accuracy: 1e-9)
        expectEqual(c.advance(now: still), [.completed])
        expectEqual(c.completedAt ?? 0, still, accuracy: 1e-9)
        expectEqual([c.confirms, c.wrongConfirms], [1, 0])
        expectEqual(c.resultFields["balanced"], .bool(true))
        expectEqual(c.resultFields["seconds_to_confirm"], .double((still * 10).rounded() / 10))
        // The answer record: the count on the pan and which 確認 it was; no off-by tag when right.
        let record = c.confirmRecord(count: 2)
        expectEqual(record.tags, [])
        expectEqual(record.fields["child_count"], .int(2))
        expectEqual(record.fields["confirm"], .int(1))
        expectEqual(CatBalanceFacts.confirmChoice, "submit")
        print("  cat balance board: a right 確認 wins at once (input closed) and completes once the beam is still, no hold; once; locked after")
    }

    func testAWrongConfirmIsOneMissAndNeverCompletes() {
        var b = board(.numeral(4))
        // Nothing to judge (never a miss): an empty pan, a cat in the air, a cat on the stylus.
        expectEqual(b.confirm(now: 1), .empty)
        _ = b.tapTray(slot: 0, now: 1)
        expectEqual(b.confirm(now: 1.1), .moving, "a cat in the air")
        _ = b.advance(now: 2)
        expectTrue(b.beginDrag(fromTraySlot: 1, now: 3) != nil)
        expectEqual(b.confirm(now: 3.1), .moving, "a cat on the stylus")
        b.cancelDrag(now: 3.2)
        _ = b.advance(now: 4)
        expectEqual([b.confirms, b.wrongConfirms], [0, 0])
        // One cat for four: wrong, one miss. The cats stay where they are and the round stays open.
        expectEqual(b.childWeight, 1)
        expectEqual(b.confirm(now: 5), .wrong(count: 1))
        expectEqual([b.confirms, b.wrongConfirms], [1, 1])
        expectFalse(b.isComplete)
        expectNil(b.confirmedAt)
        expectNil(b.nextCheckAt)
        expectEqual(b.advance(now: 60), [])
        expectFalse(b.isComplete)
        expectEqual(b.childWeight, 1)
        expectTrue(b.canConfirm, "確認 again after the pause")
        expectEqual(b.confirmRecord(count: 1).tags, ["off_by_2plus"])
        expectEqual(b.confirmRecord(count: 1).fields["child_count"], .int(1))
        expectEqual(b.resultFields["balanced"], .bool(false))
        expectNil(b.resultFields["seconds_to_confirm"])
        // Each wrong 確認 is its own miss.
        expectEqual(b.confirm(now: 61), .wrong(count: 1))
        expectEqual([b.confirms, b.wrongConfirms], [2, 2])
        // The idle hints wait out the Think Pause: their 8 s start when it ends.
        var h = board(.numeral(4))
        let one = place(&h, slots: [0], start: 0)
        expectEqual(h.confirm(now: one + 1), .wrong(count: 1))
        expectNil(h.idleHint(now: one + 1 + Self.pause + CatBalanceBoard.idleHintSeconds - 0.1))
        expectEqual(h.idleHint(now: one + 1 + Self.pause + CatBalanceBoard.idleHintSeconds), .lighter)
        // Too many: over by one. Then one off and a right 確認: it completes.
        var c = board(.cats(2))
        let three = place(&c, slots: [0, 1, 2], start: 0)
        expectEqual(c.confirm(now: three + 1), .wrong(count: 3))
        expectEqual(c.confirmRecord(count: 3).tags, ["over_by_1"])
        expectEqual(c.confirmRecord(count: 1).tags, ["under_by_1"])
        expectFalse(c.advance(now: three + 11).contains(.completed))
        let g = c.geometry(at: three + 12)
        let cell2 = CatBalanceLayout.cellRect(2, panCentreX: g.panCentreX(.right), surfaceY: g.surfaceY(.right))
        expectEqual(c.tapChildPan(at: LineMatchPoint(x: cell2.midX, y: cell2.midY), now: three + 12), .returning(cat: 2, slot: 0))
        _ = c.advance(now: three + 13)
        expectEqual(c.confirm(now: three + 14), .right(count: 2))
        expectEqual([c.confirms, c.wrongConfirms], [2, 1])
        expectEqual(c.advance(now: three + 15), [.completed])
        expectTrue(c.isComplete)
        print("  cat balance board: a wrong 確認 is one miss each (off-by tags), never completes, the board stays open; empty pan / moving cat never judged; idle hints wait out the pause")
    }

    // MARK: Beam motion (§3.2, §4.6)

    func testBeamSpringOvershootAndReduceMotion() {
        let spring = CatBalanceTiltMotion(from: -10, to: 10, startedAt: 2, duration: 0.5, springs: true)
        expectEqual(spring.tilt(at: 1), -10, accuracy: 1e-9)
        expectEqual(spring.tilt(at: 2.5), 10, accuracy: 1e-9)
        expectEqual(spring.tilt(at: 9), 10, accuracy: 1e-9)
        expectEqual(spring.settlesAt, 2.5, accuracy: 1e-9)
        var peak = -Double.infinity
        var t = 2.0
        while t <= 2.5 { peak = max(peak, spring.tilt(at: t)); t += 0.001 }
        expectTrue(peak > 10, "springs past the target once")
        expectTrue(peak <= 10 + CatBalanceTiltMotion.maxOvershoot + 1e-9, "by at most 1.5°")
        let small = CatBalanceTiltMotion(from: 0, to: 4, startedAt: 0, duration: 0.5, springs: true)
        var smallPeak = 0.0
        t = 0
        while t <= 0.5 { smallPeak = max(smallPeak, small.tilt(at: t)); t += 0.001 }
        expectTrue(smallPeak > 4 && smallPeak <= 4 + 1.5)
        let reduced = CatBalanceTiltMotion(from: 8.5, to: 0, startedAt: 0, duration: 0.2, springs: false)
        var previous = 8.5
        t = 0
        while t <= 0.3 {
            let value = reduced.tilt(at: t)
            expectTrue(value <= previous + 1e-12 && value >= 0, "no overshoot with Reduce Motion")
            previous = value
            t += 0.005
        }
        expectEqual(reduced.tilt(at: 0.2), 0, accuracy: 1e-9)
        // Reduce Motion: the round opens already tilted; flights 0.15 s and the beam 0.2 s.
        let still = board(.numeral(3), reduceMotion: true)
        expectEqual(still.displayedTilt(at: 0), 8.5, accuracy: 1e-9)
        expectEqual(CatBalanceBoard.reducedFlightSeconds, 0.15)
        expectEqual(CatBalanceBoard.reducedBeamSeconds, 0.2)
        expectEqual(CatBalanceBoard.flightSeconds, 0.35)
        expectEqual(CatBalanceBoard.beamSeconds, 0.5)
        // Pans keep level while the beam moves: every frame's geometry comes from the displayed tilt alone.
        var b = board(.cats(1))
        let landed = place(&b, slots: [0], start: 1)
        let mid = b.displayedTilt(at: landed + 0.2)
        expectEqual(b.geometry(at: landed + 0.2), CatBalanceLayout.geometry(tilt: mid))
        print("  cat balance board: beam springs ≤ 1.5° past once in 0.5 s; Reduce Motion 0.2 s with no overshoot and an already-tilted opening")
    }

    // MARK: Hints (§5.5) and taps (§4.5)

    func testHintLadderTimingAndCounts() {
        var b = board(.numeral(5))
        expectNil(b.idleHint(now: 7.9))
        expectEqual(b.idleHint(now: 8), .lighter, "8 s idle: the child's side is up (lighter)")
        expectEqual(b.wiggle?.target, .traySlot(0), "the next tray cat wiggles")
        expectNil(b.idleHint(now: 17.9))
        expectEqual(b.idleHint(now: 18), .countTogether, "10 s more: count together, once a round")
        expectTrue(b.hintDemoStartedAt != nil)
        expectEqual(b.idleHint(now: 26), .lighter, "a second level 1")
        expectTrue(b.idleHint(now: 60) == nil, "at most 2 level-1 and 1 level-2 hints a round")
        expectEqual(b.helpLevel, 2)
        // Any action restarts the wait; a heavy child side gets the 'take one off' line and its last cat wiggles.
        var c = board(.numeral(1))
        let landed = place(&c, slots: [0, 1], start: 1)
        expectNil(c.idleHint(now: landed + 7))
        expectEqual(c.idleHint(now: landed + 8), .heavier)
        expectEqual(c.wiggle?.target, .panCell(1))
        // No hint while balanced (waiting for 確認) or with a cat in the air.
        var d = board(.numeral(1))
        let one = place(&d, slots: [0], start: 1)
        expectNil(d.idleHint(now: one + 0.2))
        print("  cat balance board: hints — 8 s idle: level 1 (lighter / heavier, at most twice), then 10 s: level 2 (once); never while balanced")
    }

    func testFastTapsDoubleTapsAndPanTapsNearACat() {
        var b = board(.numeral(10))
        expectEqual(b.tapTray(slot: 0, now: 1), .launched(cat: 0, cell: 0))
        expectEqual(b.tapTray(slot: 1, now: 1.05), .tooSoon, "120 ms between taps")
        expectEqual(b.tapTray(slot: 1, now: 1.15), .launched(cat: 1, cell: 1))
        _ = b.advance(now: 2)
        // A double tap on one pan cell removes one cat, not two (the next cat closes up into that cell).
        let g = b.geometry(at: 3)
        let cell0 = CatBalanceLayout.cellRect(0, panCentreX: g.panCentreX(.right), surfaceY: g.surfaceY(.right))
        let point = LineMatchPoint(x: cell0.midX, y: cell0.midY)
        expectEqual(b.tapChildPan(at: point, now: 3), .returning(cat: 0, slot: 0))
        expectEqual(b.tapChildPan(at: point, now: 3.25), .tooSoon)
        expectEqual(b.childWeight, 1)
        // A pan tap between cats picks the nearest cat within 30u.
        let near = LineMatchPoint(x: cell0.x - 20, y: cell0.midY)
        expectEqual(b.tapChildPan(at: near, now: 4), .returning(cat: 1, slot: 1))
        expectEqual(b.taps, 4, "accepted taps only")
        print("  cat balance board: 120 ms between taps, a double tap removes one cat, a near-miss on the pan takes the nearest within 30u")
    }

    // MARK: The view's helpers: stage routing, a lost drag, paw prints; the completion time and the deal facts

    func testStageRoutingCancelPawsAndFacts() {
        // The touch area: the play band and the counter; never the header band or the parent corner.
        expectEqual(CatBalanceLayout.touchAreas.count, 2)
        for area in CatBalanceLayout.touchAreas {
            expectFalse(area.intersects(CatBalanceLayout.parentZone), "\(area)")
            expectTrue(area.y >= CatBalanceLayout.headerBottom && area.maxY <= 720 && area.x >= 0 && area.maxX <= 1280)
        }
        for slot in 0..<CatBalanceLayout.traySlotCount {
            let r = CatBalanceLayout.traySlotRect(slot)
            let centre = LineMatchPoint(x: r.midX, y: r.midY)
            expectEqual(CatBalanceLayout.traySlot(at: centre), slot)
            expectTrue(CatBalanceLayout.touchAreas.contains { $0.contains(centre) })
        }
        expectNil(CatBalanceLayout.traySlot(at: LineMatchPoint(x: 1100, y: 650)))
        // One stage tap routes by place: a counter slot, the child's column, the given pan's column, else nothing.
        var b = board(.numeral(3))
        let slot2 = CatBalanceLayout.traySlotRect(2)
        expectEqual(b.tap(at: LineMatchPoint(x: slot2.midX, y: slot2.midY), now: 1), .launched(cat: 2, cell: 0))
        _ = b.advance(now: 2)
        let g = b.geometry(at: 3)
        let block = CatBalanceLayout.numeralBlocks([3], panCentreX: g.panCentreX(.left), surfaceY: g.surfaceY(.left))[0]
        expectEqual(b.tap(at: LineMatchPoint(x: block.bounds.midX, y: block.bounds.midY), now: 3), .numeral(index: 0, value: 3))
        let cell0 = CatBalanceLayout.cellRect(0, panCentreX: g.panCentreX(.right), surfaceY: g.surfaceY(.right))
        expectEqual(b.tap(at: LineMatchPoint(x: cell0.midX, y: cell0.midY), now: 4), .returning(cat: 2, slot: 2))
        expectEqual(b.tap(at: LineMatchPoint(x: 640, y: 160), now: 5), .empty, "the mascot is not a target")
        expectEqual(b.givenTaps, 1)
        // A drag routes the same way; one cat on the stylus at a time; a drag the board loses floats back.
        _ = b.advance(now: 6)
        let slot5 = CatBalanceLayout.traySlotRect(5)
        expectEqual(b.beginDrag(at: LineMatchPoint(x: slot5.midX, y: slot5.midY), now: 7), 5)
        expectTrue(b.beginDrag(at: LineMatchPoint(x: slot5.midX, y: slot5.midY), now: 7.1) == nil, "one cat on the stylus")
        b.cancelDrag(now: 8)
        expectNil(b.heldCat)
        _ = b.advance(now: 9)
        expectEqual(b.catInTray(slot: 5), 5)
        expectNil(b.beginDrag(at: LineMatchPoint(x: 640, y: 200), now: 10))
        // Paw prints under a numeral: rows of five centred on the block, under the pan, above the counter, on the canvas.
        for n in 1...10 {
            for tilt in [0.0, 10, -10] {
                let geometry = CatBalanceLayout.geometry(tilt: tilt)
                let surface = geometry.surfaceY(.left)
                let numeral = CatBalanceLayout.numeralBlocks([n], panCentreX: geometry.panCentreX(.left), surfaceY: surface)[0]
                let paws = CatBalanceLayout.pawCentres(numeral, surfaceY: surface)
                expectEqual(paws.count, n)
                for paw in paws {
                    expectTrue(paw.y > surface + CatBalanceLayout.panThickness && paw.y < CatBalanceLayout.tray.y)
                    expectTrue(paw.x > 0 && paw.x < CatBalanceLayout.parentZone.x)
                }
                let row = paws.prefix(5).map(\.x)
                expectEqual(((row.first ?? 0) + (row.last ?? 0)) / 2, numeral.glyph.midX, accuracy: 1e-9)
            }
        }
        // The finish comes only after a right 確認; the deal facts stay practice (guided, chance 1) with the round's settings.
        var done = board(.cats(1))
        let landed = place(&done, slots: [0], start: 0)
        _ = done.advance(now: landed + 2)
        expectFalse(done.isComplete)
        expectEqual(done.confirm(now: landed + 2), .right(count: 1))
        expectEqual(done.advance(now: landed + 2), [.completed])
        expectEqual(done.completedAt ?? 0, landed + 2, accuracy: 1e-9)
        let facts = PerfChoiceCatalog.facts(catBalance: done.question, settings: CatBalanceSettings(range: .upTo7, randomSides: true),
                                            recentTargets: [4, 1])
        expectEqual(facts.item, "catBalance.v1.m1.n1.L")
        expectEqual(facts.chance, 1)
        expectNil(facts.correctChoice)
        expectEqual(facts.level, .l1)
        expectEqual(facts.slots, CatBalanceFacts.slots)
        let dealt = facts.dealtFields
        expectEqual(dealt["practice"], .string("cat_balance"))
        expectEqual(dealt[LineMatchMode.fieldKey], .string(LineMatchMode.guided.rawValue))
        expectEqual(dealt["gen"], .string(QuestionGeneration.variants))
        expectEqual(dealt["given"], .string("cats:1"))
        expectEqual(dealt["range"], .int(7))
        expectEqual(dealt["random_sides"], .bool(true))
        expectEqual(dealt["recent_targets"], .strings(["4", "1"]))
        print("  cat balance board: one stage tap / drag routed by place (touch area clear of the parent corner), a lost drag floats back, paw prints under the numeral; practice deal facts")
    }

    func testDragRulesAndResultFields() {
        var b = board(.cats(2), kind: .catBalanceCatsEnglish)
        let column = CatBalanceLayout.childColumn(.right)
        expectEqual(column, LineMatchRect(x: 784, y: 120, width: 412, height: 380))
        // A tray cat dropped in the child's column goes to the next cell; elsewhere it floats back to its slot.
        expectEqual(b.beginDrag(fromTraySlot: 2, now: 1), 2)
        expectEqual(b.endDrag(at: LineMatchPoint(x: 1000, y: 300), now: 1.5), .placed(cell: 0))
        expectEqual(b.beginDrag(fromTraySlot: 3, now: 2), 3)
        expectEqual(b.endDrag(at: LineMatchPoint(x: 640, y: 450), now: 2.5), .floatedBack)
        _ = b.advance(now: 4)
        expectEqual(b.childWeight, 1)
        expectEqual(b.catInTray(slot: 3), 3)
        // A pan cat dragged out of the column returns to the tray's first empty slot; while held it weighs nothing.
        let g = b.geometry(at: 5)
        let cell0 = CatBalanceLayout.cellRect(0, panCentreX: g.panCentreX(.right), surfaceY: g.surfaceY(.right))
        expectEqual(b.beginDrag(fromPanAt: LineMatchPoint(x: cell0.midX, y: cell0.midY), now: 5), 2)
        expectEqual(b.childWeight, 0)
        expectEqual(b.endDrag(at: LineMatchPoint(x: 640, y: 450), now: 5.5), .toTray(slot: 2))
        _ = b.advance(now: 7)
        expectEqual(b.catInTray(slot: 2), 2)
        // Two in, 確認, done: the round's own result fields (each judged 確認 is an answer attempt the tracker counts).
        let landed = place(&b, slots: [0, 1], start: 8)
        _ = b.advance(now: landed + 2)
        expectFalse(b.isComplete)
        expectEqual(b.confirm(now: landed + 2), .right(count: 2))
        _ = b.advance(now: landed + 2)
        expectTrue(b.isComplete)
        let fields = b.resultFields
        expectEqual(fields["practice"], .string("cat_balance"))
        expectEqual(fields["mode"], .int(1))
        expectEqual(fields["target"], .int(2))
        expectEqual(fields["given"], .string("cats:2"))
        expectEqual(fields["given_side"], .string("L"))
        expectEqual(fields["adds"], .int(3))
        expectEqual(fields["removes"], .int(1))
        expectEqual(fields["drags"], .int(3))
        expectEqual(fields["overshoots"], .int(0))
        expectEqual(fields["max_child_count"], .int(2))
        expectEqual(fields["help_level"], .int(0))
        expectTrue(fields["seconds_to_confirm"] != nil)
        expectNil(fields["seconds_to_level"])
        for banned in ["answers", "misses", "first_try", "correct"] { expectNil(fields[banned]) }
        print("  cat balance board: drag — column → next cell, elsewhere floats back, pan → tray; result fields without the tracker's answers, misses or first-try")
    }
}
