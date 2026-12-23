import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (design §4.7, §5.1, §5.7, §5.8, §1.6): the round on the model clock — picking a sticker up grows it about
/// the pen tip, drag only (a press that never moves only peeks), the snap and its grace, a wrong space's wobble home that
/// is never a miss, silent returns, the waiting stack's refills, completing once, the successor rule, the records and the
/// gentle coach and finished-picture timeline.
final class StickerPuzzleBoardTests {
    private typealias S = StickerTestSupport

    func testPickUpKeepsTheGripUnderThePen() {
        let question = StickerPuzzleGenerator.make(seed: "grip", card: .bigPieces, level: .l1, catalog: StickerSceneCatalog.builtIn)
        let piece = question.trayOrder[0]
        let local = question.localPolygon(piece)
        let cell = StickerTrayLayout.cells(for: .bigPieces)[0]
        let fit = StickerTrayLayout.fit(local, number: question.numbers[piece], cell: cell, boardScale: S.k)
        func drawn(_ pose: StickerDragPose, _ point: StickerPoint) -> LineMatchPoint {
            LineMatchPoint(x: pose.origin.x + pose.scale * point.x, y: pose.origin.y + pose.scale * point.y)
        }
        // A press on the sticker: no lead; at 0 s the sticker is where the tray drew it, from 0.18 s at board scale.
        let press = fit.stage(StickerPolylabel.pole(of: local).point)
        let inside = StickerDragMath.pickUp(press: press, fit: fit, piece: local)
        expectEqual(inside.lead.x, 0, accuracy: 1e-9)
        expectEqual(inside.lead.y, 0, accuracy: 1e-9)
        for (pen, elapsed) in [(press, 0.0), (LineMatchPoint(x: 600, y: 300), 0.18), (LineMatchPoint(x: 420, y: 380), 1.0)] {
            let pose = StickerDragMath.pose(pen: pen, grip: inside.grip, lead: inside.lead, trayScale: fit.scale, boardScale: S.k,
                                            elapsed: elapsed, reduceMotion: false)
            if elapsed == 0 {
                expectEqual(pose.scale, fit.scale)
                expectEqual(pose.origin.x, fit.origin.x, accuracy: 1e-9)
                expectEqual(pose.origin.y, fit.origin.y, accuracy: 1e-9)
            } else {
                expectEqual(pose.scale, S.k)
            }
            let grip = drawn(pose, inside.grip)
            expectEqual(grip.x, pen.x, accuracy: 1e-9)
            expectEqual(grip.y, pen.y, accuracy: 1e-9)
        }
        // A press in the cell's margin: the grip is pulled inside; no jump at 0 s; the grip is under the pen by 0.18 s.
        let margin = LineMatchPoint(x: cell.x + 3, y: cell.y + 3)
        let outside = StickerDragMath.pickUp(press: margin, fit: fit, piece: local)
        expectTrue(local.signedDistance(outside.grip) >= min(StickerDragMath.gripInset, 0.3 * StickerPolylabel.pole(of: local).distance) - 1e-6)
        let start = StickerDragMath.pose(pen: margin, grip: outside.grip, lead: outside.lead, trayScale: fit.scale, boardScale: S.k,
                                         elapsed: 0, reduceMotion: false)
        expectEqual(start.origin.x, fit.origin.x, accuracy: 1e-9)
        expectEqual(start.origin.y, fit.origin.y, accuracy: 1e-9)
        let half = StickerDragMath.pose(pen: margin, grip: outside.grip, lead: outside.lead, trayScale: fit.scale, boardScale: S.k,
                                        elapsed: 0.09, reduceMotion: false)
        expectTrue(half.scale > fit.scale && half.scale < S.k, "growing about the grip")
        let done = StickerDragMath.pose(pen: margin, grip: outside.grip, lead: outside.lead, trayScale: fit.scale, boardScale: S.k,
                                        elapsed: 0.18, reduceMotion: false)
        expectEqual(drawn(done, outside.grip).x, margin.x, accuracy: 1e-9)
        expectEqual(drawn(done, outside.grip).y, margin.y, accuracy: 1e-9)
        // Reduce Motion: 1 : 1 at once.
        let instant = StickerDragMath.pose(pen: margin, grip: outside.grip, lead: outside.lead, trayScale: fit.scale, boardScale: S.k,
                                           elapsed: 0, reduceMotion: true)
        expectEqual(instant.scale, S.k)
        expectEqual(drawn(instant, outside.grip).x, margin.x, accuracy: 1e-9)
        print("  sticker board: pick-up — at 0 s the sticker is exactly where the tray drew it, from 0.18 s at board scale with its grip under the pen; a press in the cell's margin pulls the grip inside without a jump; Reduce Motion is 1 : 1 at once")
    }

    func testSnapPreviewAndGrace() {
        let row = S.rowQuestion()
        let layout = StickerPuzzleLayout.self
        let centre = row.slotCentroid(1)
        // Straight down, away from every other space: the distance rules alone (the space is 52u, its grace ends 50u out).
        for (offset, snaps, previews) in [(0.0, true, true), (89, true, true), (91, false, true), (139, false, true),
                                          (141, false, false)] {
            let point = LineMatchPoint(x: centre.x, y: centre.y + offset)
            expectEqual(layout.snaps(centroid: point, piece: 1, question: row), snaps, "snap at \(offset)u")
            expectEqual(layout.previews(centroid: point, piece: 1, question: row), previews, "preview at \(offset)u")
        }
        // A long space (390u wide): its middle anywhere over the space grown by 24u snaps, however far from the centroid.
        let long = S.question(silhouette: S.polygon([(50, 400), (1550, 400), (1550, 500), (50, 500)]),
                              seeds: [S.point(425, 450), S.point(1175, 450)])
        let far = long.slotCentroid(0)
        let over = LineMatchPoint(x: far.x + 150, y: far.y)
        expectTrue(far.distance(to: over) > layout.snapRadius)
        expectTrue(layout.snaps(centroid: over, piece: 0, question: long), "over its own space")
        expectTrue(layout.snaps(centroid: LineMatchPoint(x: far.x + 150, y: far.y + 26 + 23), piece: 0, question: long), "23u off it")
        expectFalse(layout.snaps(centroid: LineMatchPoint(x: far.x + 150, y: far.y + 26 + 25), piece: 0, question: long), "25u off it")
        expectTrue(layout.previews(centroid: LineMatchPoint(x: far.x + 150, y: far.y + 26 + 59), piece: 0, question: long))
        expectFalse(layout.previews(centroid: LineMatchPoint(x: far.x + 150, y: far.y + 26 + 61), piece: 0, question: long))
        // A foreign space never snaps or glows for this sticker: piece 1's middle over piece 0's far end.
        let foreign = LineMatchPoint(x: long.slotCentroid(0).x - 150, y: far.y)
        expectFalse(layout.snaps(centroid: foreign, piece: 1, question: long))
        expectFalse(layout.previews(centroid: foreign, piece: 1, question: long))
        print("  sticker board: snap within 90u (89 yes, 91 no), glow within 140u (139 yes, 141 no); a long space snaps with the middle over it grown by 24u and glows within 60u; a foreign space never snaps or glows")
    }

    func testWrongSpaceWobblesAndFloatsHomeNeverAMiss() {
        var board = StickerPuzzleBoard(question: S.rowQuestion())
        let target = board.question.slotCentroid(2)
        let outcome = board.drop(piece: 0, centroidAt: target, now: 100)
        expectEqual(outcome, .wrongSlot(piece: 0, slot: 2))
        expectEqual(board.wrongDrops(of: 0), 1)
        expectEqual(board.tray.cell(of: 0), 0, "the sticker is back in its own cell")
        expectFalse(board.isPlaced(0) || board.isPlaced(2))
        expectEqual(board.wobbling(now: 100)?.piece, 0)
        expectEqual(board.wobbling(now: 101.19)?.piece, 0)
        expectNil(board.wobbling(now: 100 + StickerPuzzleBoard.wrongSeconds))
        expectTrue(board.inFlight(0, now: 100.5))
        expectFalse(board.inFlight(0, now: 101.2))
        // Never a miss: no field like one, and the round still completes normally.
        let fields = board.resultFields
        expectFalse(fields.keys.contains { $0.contains("miss") || $0.contains("error") || $0.contains("fail") || $0.contains("minute") })
        expectEqual(fields["wrong_drops"], .int(1))
        for piece in 0..<3 { board.drop(piece: piece, centroidAt: board.question.slotCentroid(piece), now: 110 + Double(piece)) }
        expectTrue(board.isComplete)
        print("  sticker board: a wrong space — .wrongSlot, wobbling for 1.2 s, the sticker back in its cell, in flight until home; no miss, error or minutes field; the round completes as usual")
    }

    func testOtherDropsReturnSilently() {
        var board = StickerPuzzleBoard(question: S.rowQuestion())
        let question = board.question
        expectEqual(board.drop(piece: 1, centroidAt: question.slotCentroid(1), now: 1), .placed(piece: 1))
        let places: [(String, LineMatchPoint)] = [
            ("outside the outline", LineMatchPoint(x: 120, y: 200)),
            ("in the tray", LineMatchPoint(x: 1000, y: 300)),
            ("off the stage", LineMatchPoint(x: -100, y: -100)),
            ("the parent corner", LineMatchPoint(x: 1200, y: 680))
        ]
        for (index, (name, point)) in places.enumerated() {
            let at = Double(2 + index)
            expectEqual(board.drop(piece: 0, centroidAt: point, now: at), .returned(piece: 0), name)
            expectTrue(board.inFlight(0, now: at + 0.2))
            expectFalse(board.inFlight(0, now: at + StickerPuzzleBoard.returnSeconds))
        }
        // Next to a placed sticker but within 90u of its own space: the snap wins.
        expectEqual(board.drop(piece: 0, centroidAt: question.slotCentroid(1), now: 9), .placed(piece: 0))
        // On a placed sticker far from its own space: returned.
        var fresh = StickerPuzzleBoard(question: question)
        fresh.drop(piece: 2, centroidAt: question.slotCentroid(2), now: 1)
        expectEqual(fresh.drop(piece: 0, centroidAt: question.slotCentroid(2), now: 2), .returned(piece: 0))
        // A placed sticker, a waiting one, or a finished round: ignored, nothing recorded.
        let before = fresh.drops.count
        expectEqual(fresh.drop(piece: 2, centroidAt: question.slotCentroid(2), now: 3), .ignored)
        let ten = StickerPuzzleGenerator.make(seed: "queue", card: .challenge, level: .l2, catalog: StickerSceneCatalog.builtIn)
        var queued = StickerPuzzleBoard(question: ten)
        let waiting = ten.trayOrder[StickerTray.visibleCells]
        expectEqual(queued.drop(piece: waiting, centroidAt: ten.slotCentroid(waiting), now: 1), .ignored, "a waiting sticker")
        expectEqual(fresh.drops.count, before)
        expectEqual(queued.drops.count, 0)
        print("  sticker board: let go outside the outline, in the tray, off the stage or in the parent corner — it floats home silently (0.35 s); on a placed sticker away from its own space — home; placed or waiting stickers are ignored")
    }

    func testDragOnlyAPeekNeverPlaces() {
        var board = StickerPuzzleBoard(question: S.rowQuestion())
        let before = board
        expectTrue(board.peek(piece: 1, now: 5))
        expectEqual(board.peeks, [StickerPeek(piece: 1, isSlot: false, at: 5)])
        expectEqual(board.placed, before.placed)
        expectEqual(board.tray, before.tray)
        expectEqual(board.drops, [])
        expectTrue(board.isSuccessor(of: before))
        // A tap on an empty space says its number (on by default); never on a placed one.
        expectTrue(board.peekSlot(2, now: 6))
        expectEqual(board.peeks.last, StickerPeek(piece: 2, isSlot: true, at: 6))
        board.drop(piece: 2, centroidAt: board.question.slotCentroid(2), now: 7)
        expectFalse(board.peekSlot(2, now: 8), "a placed space is not read again")
        expectFalse(board.peek(piece: 2, now: 8), "a placed sticker cannot be peeled or peeked")
        // 貼紙設定 off: a tap on an empty space does nothing.
        var quiet = StickerPuzzleBoard(question: S.rowQuestion(slotTapReadsNumber: false))
        expectFalse(quiet.peekSlot(0, now: 1))
        expectEqual(quiet.peeks, [])
        expectTrue(quiet.peek(piece: 0, now: 1), "a sticker peek still works")
        expectEqual(board.resultFields["peeks"], .int(1))
        expectEqual(board.resultFields["slot_taps"], .int(1))
        print("  sticker board: drag only — a peek records a peek and changes nothing else; a tap on an empty space reads its number (default on, off with 貼紙設定), never on a placed space")
    }

    func testTrayRefillsFromTheQueue() {
        let question = StickerPuzzleGenerator.make(seed: "refill", card: .challenge, level: .l2, catalog: StickerSceneCatalog.builtIn)
        var board = StickerPuzzleBoard(question: question)
        expectEqual(board.tray.visible.count, 6)
        expectEqual(board.tray.queue.count, 4)
        var now = 10.0
        while !board.isComplete {
            let left = question.pieceCount - board.placed.count
            if left <= StickerTray.visibleCells {
                expectEqual(board.tray.queue, [], "the last six are all visible")
                expectEqual(board.tray.visible.count, left)
            }
            guard let piece = board.tray.visible.first else { preconditionFailure("a sticker in view") }
            let cell = board.tray.cell(of: piece)
            let queueBefore = board.tray.queue
            expectEqual(board.drop(piece: piece, centroidAt: question.slotCentroid(piece), now: now), .placed(piece: piece))
            if let cell, !queueBefore.isEmpty {
                let refill = board.tray.cells[cell]
                expectTrue(refill.map { queueBefore.prefix(2).contains($0) } ?? false, "a waiting sticker slides into the freed cell")
                expectEqual(board.tray.queue.count, queueBefore.count - 1)
            }
            now += 1
        }
        expectEqual(board.tray.visible, [])
        expectTrue(board.tray.isEmpty)
        print("  sticker board: 挑戰版 (10) — six in view, four waiting; each placement slides the next waiting sticker into the freed cell; the last six are all in view")
    }

    func testCompletesOnceAndSuccessorRule() {
        let question = S.rowQuestion()
        var board = StickerPuzzleBoard(question: question)
        var history: [StickerPuzzleBoard] = [board]
        for piece in [2, 0, 1] {
            expectFalse(board.isComplete)
            board.drop(piece: piece, centroidAt: question.slotCentroid(piece), now: 20 + Double(piece))
            history.append(board)
        }
        expectTrue(board.isComplete)
        expectEqual(board.placed, [2, 0, 1])
        expectEqual(board.completedAt, 21)
        expectEqual(board.drop(piece: 0, centroidAt: question.slotCentroid(0), now: 30), .ignored)
        expectFalse(board.peek(piece: 0, now: 30))
        for (index, older) in history.enumerated() {
            expectTrue(board.isSuccessor(of: older), "grew from step \(index)")
            if index < history.count - 1 { expectFalse(older.isSuccessor(of: board), "an older board is no successor") }
        }
        let other = StickerPuzzleBoard(question: StickerPuzzleGenerator.make(seed: "other", card: .bigPieces, level: .l1,
                                                                            catalog: StickerSceneCatalog.builtIn))
        expectFalse(other.isSuccessor(of: history[0]), "another round is no successor")
        print("  sticker board: complete after the last placement (once; then drops and peeks are ignored); a board only succeeds its own older states")
    }

    func testFactsAndResultFields() {
        let question = StickerPuzzleGenerator.make(seed: "facts", card: .matchNumbers, level: .l2, catalog: StickerSceneCatalog.builtIn,
                                                   settings: StickerPuzzleSettings(englishNumbers: true))
        let facts = PerfChoiceCatalog.facts(stickerPuzzle: question)
        expectEqual(facts.item, question.itemID)
        expectEqual(facts.gen, QuestionGeneration.variants)
        expectEqual(facts.level, .l2)
        expectEqual(facts.chance, 1)
        expectEqual(facts.slots, ["picture"])
        expectNil(facts.correctChoice)
        let dealt = facts.dealtFields
        expectEqual(dealt["practice"], .string("sticker_puzzle"))
        expectEqual(dealt["card"], .string("match"))
        expectEqual(dealt["scene"], .string(question.sceneID))
        expectEqual(dealt["variant"], .string(question.variantID))
        expectEqual(dealt["pieces"], .int(8))
        expectEqual(dealt["english"], .bool(true))
        expectEqual(dealt["match_mode"], .string("guided"))
        expectEqual(dealt["level"], .int(2))
        var board = StickerPuzzleBoard(question: question)
        let first = board.tray.visible[0], second = board.tray.visible[1]
        board.peek(piece: first, now: 1)
        board.drop(piece: first, centroidAt: question.slotCentroid(first), now: 2)
        board.drop(piece: second, centroidAt: LineMatchPoint(x: 1000, y: 300), now: 3)
        board.drop(piece: second, centroidAt: question.slotCentroid(second), now: 4)
        let fields = board.resultFields
        expectEqual(fields["practice"], .string("sticker_puzzle"))
        expectEqual(fields["drops"], .int(3))
        expectEqual(fields["returned_drops"], .int(1))
        expectEqual(fields["wrong_drops"], .int(0))
        expectEqual(fields["first_try_pieces"], .int(1))
        expectEqual(fields["placed"], .int(2))
        expectEqual(fields["peeks"], .int(1))
        expectEqual(fields["help_lines"], .int(0))
        expectEqual(fields["pieces"], .int(8))
        print("  sticker board: deal facts — practice sticker_puzzle, chance 1, slots [picture], no correct choice, guided, card, scene, variant, pieces, english, level; results — drops, wrong / returned drops, first-try pieces, peeks, slot taps, help lines")
    }

    func testCoachTimings() {
        let question = S.rowQuestion()
        var board = StickerPuzzleBoard(question: question)
        let start = 1_000.0
        // The nudge: after 8 s of quiet, the lowest-numbered sticker in view (number 1 = piece 0); every 10 s; not while dragging.
        expectNil(StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 7.9, dragging: false))
        expectEqual(StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 8, dragging: false)?.piece, 0)
        expectNil(StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 8.5, dragging: true))
        let pulse = StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 8.3, dragging: false)?.pulse ?? 0
        expectTrue(pulse > 1 && pulse <= StickerPuzzleCoach.pulseScale + 1e-12)
        expectNil(StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 8 + StickerPuzzleCoach.nudgeSeconds, dragging: false))
        expectNotNilSticker(StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 18.1, dragging: false))
        // The re-prompt: 20 s of quiet, once per quiet stretch.
        expectFalse(StickerPuzzleCoach.repromptDue(board, roundStart: start, lastReprompt: nil, now: start + 19.9))
        expectTrue(StickerPuzzleCoach.repromptDue(board, roundStart: start, lastReprompt: nil, now: start + 20))
        expectFalse(StickerPuzzleCoach.repromptDue(board, roundStart: start, lastReprompt: start + 20, now: start + 45))
        // Activity starts a new quiet stretch: the nudge waits again and the re-prompt may come back once.
        board.drop(piece: 0, centroidAt: question.slotCentroid(2), now: start + 50)
        expectNil(StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 57, dragging: false))
        expectEqual(StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 58, dragging: false)?.piece, 0)
        expectTrue(StickerPuzzleCoach.repromptDue(board, roundStart: start, lastReprompt: start + 20, now: start + 70))
        // Help after the same sticker's second wrong drop (once), with the dotted way for 2.5 s.
        expectFalse(StickerPuzzleCoach.helpDue(board, piece: 0))
        expectNil(StickerPuzzleCoach.guide(board, now: start + 51))
        board.drop(piece: 0, centroidAt: question.slotCentroid(2), now: start + 60)
        expectTrue(StickerPuzzleCoach.helpDue(board, piece: 0))
        expectEqual(StickerPuzzleCoach.guide(board, now: start + 61)?.piece, 0)
        expectNil(StickerPuzzleCoach.guide(board, now: start + 62.5))
        board.drop(piece: 0, centroidAt: question.slotCentroid(2), now: start + 63)
        expectFalse(StickerPuzzleCoach.helpDue(board, piece: 0), "once per sticker")
        expectEqual(board.resultFields["help_lines"], .int(1))
        // The 8 s cooldown per line key.
        expectTrue(StickerPuzzleCoach.maySay("stickerPuzzle.pick.1", lastSaid: [:], now: 5))
        expectFalse(StickerPuzzleCoach.maySay("stickerPuzzle.pick.1", lastSaid: ["stickerPuzzle.pick.1": 0], now: 7.9))
        expectTrue(StickerPuzzleCoach.maySay("stickerPuzzle.pick.1", lastSaid: ["stickerPuzzle.pick.1": 0], now: 8))
        expectTrue(StickerPuzzleCoach.maySay("stickerPuzzle.pick.2", lastSaid: ["stickerPuzzle.pick.1": 0], now: 1))
        // Once complete, no hints at all.
        for piece in 0..<3 { board.drop(piece: piece, centroidAt: question.slotCentroid(piece), now: start + 70 + Double(piece)) }
        expectNil(StickerPuzzleCoach.nudge(board, roundStart: start, now: start + 200, dragging: false))
        expectFalse(StickerPuzzleCoach.repromptDue(board, roundStart: start, lastReprompt: nil, now: start + 200))
        expectEqual(StickerPuzzleCoach.celebrationSeconds, 3.2)
        print("  sticker coach: the nudge after 8 s of quiet (lowest number in view, every 10 s, never while dragging), the line again after 20 s once per quiet stretch, help after a sticker's 2nd wrong drop (once) with a 2.5 s dotted way, an 8 s cooldown per line, nothing once complete")
    }

    func testCelebrationKeepsFaintFacetLines() {
        let question = S.rowQuestion()
        var board = StickerPuzzleBoard(question: question)
        expectNil(StickerPuzzleCoach.celebration(board, now: 0, reduceMotion: false))
        for piece in 0..<3 { board.drop(piece: piece, centroidAt: question.slotCentroid(piece), now: 0) }
        let start = StickerPuzzleCoach.celebration(board, now: 0, reduceMotion: false)
        expectEqual(start?.numberOpacity, 1)
        expectEqual(start?.facetLineOpacity, 0)
        expectEqual(start?.cheerDue, false)
        let mid = StickerPuzzleCoach.celebration(board, now: 0.3, reduceMotion: false)
        expectEqual(mid?.numberOpacity ?? 0, 0.5, accuracy: 1e-9)
        expectEqual(mid?.cutLineOpacity ?? 0, 0.5, accuracy: 1e-9)
        expectEqual(mid?.facetLineOpacity ?? 0, 0.175, accuracy: 1e-9)
        let cheer = StickerPuzzleCoach.celebration(board, now: 0.6, reduceMotion: false)
        expectEqual(cheer?.cheerDue, true)
        expectEqual(cheer?.facetLineOpacity ?? 0, StickerPuzzleCoach.facetLineOpacity, accuracy: 1e-9)
        expectEqual(cheer?.numberOpacity ?? 1, 0, accuracy: 1e-9)
        expectEqual(StickerPuzzleCoach.celebration(board, now: 2.2, reduceMotion: false)?.alive ?? 0, 1, accuracy: 1e-9)
        expectEqual(StickerPuzzleCoach.celebration(board, now: 3.19, reduceMotion: false)?.finished, false)
        expectEqual(StickerPuzzleCoach.celebration(board, now: 3.2, reduceMotion: false)?.finished, true)
        // 貼紙設定 off: the facet lines fade out completely. Reduce Motion: straight to the end state.
        var bare = StickerPuzzleBoard(question: S.rowQuestion(retainFacetLines: false))
        for piece in 0..<3 { bare.drop(piece: piece, centroidAt: bare.question.slotCentroid(piece), now: 0) }
        expectEqual(StickerPuzzleCoach.celebration(bare, now: 1, reduceMotion: false)?.facetLineOpacity, 0)
        let instant = StickerPuzzleCoach.celebration(board, now: 0, reduceMotion: true)
        expectEqual(instant?.numberOpacity, 0)
        expectEqual(instant?.facetLineOpacity, StickerPuzzleCoach.facetLineOpacity)
        print("  sticker coach: the finished picture — numbers and grey cut lines fade over 0.6 s while faint white facet lines (35%) fade in (Carter: kept, like a sticker book; off with 貼紙設定), the cheer at 0.6 s, alive until 2.2 s, finished at 3.2 s; Reduce Motion jumps to the end state")
    }
}

func expectNotNilSticker<T>(_ value: T?, file: StaticString = #file, line: UInt = #line) {
    precondition(value != nil, "Expected a value", file: file, line: line)
}
