import Foundation
import VisaCore

final class LatinGlyphTests {
    private let letters: [Character] = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "o", "u"]

    func testCatalogPathsAndStarts() {
        let starts: [Character: [(Double, Double)]] = [
            "a": [(142, 152)], "b": [(44, 30)], "c": [(146, 154)],
            "d": [(142, 152)], "e": [(42, 202)], "f": [(150, 52), (40, 130)],
            "g": [(142, 152)], "h": [(44, 30)], "i": [(96, 130), (96, 83)], "j": [(120, 130), (120, 83)],
            "k": [(44, 30), (146, 130)], "o": [(96, 130)], "u": [(44, 130)]
        ]
        for letter in letters {
            let paths = LatinGlyphs.paths(letter, offset: LineMatchPoint(x: 0, y: 0), scale: 1)
            expectEqual(paths.count, starts[letter]!.count, "stroke count for \(letter)")
            // F2: only the last stroke of i and j is a dot; every other stroke is a real line.
            expectEqual(paths.map(\.isDot), paths.indices.map { "ij".contains(letter) && $0 == paths.count - 1 },
                        "dots of \(letter)")
            for (path, start) in zip(paths, starts[letter]!) {
                expectEqual(path.start.x, start.0, accuracy: 0.01)
                expectEqual(path.start.y, start.1, accuracy: 0.01)
                if path.isDot { expectEqual(path.length, 2, accuracy: 0.001) }
                else { expectTrue(path.length > 80, "parsed path for \(letter)") }
                for index in 0..<(path.points.count - 1) {
                    expectTrue(path.points[index].distance(to: path.points[index + 1]) <= TracePath.sampleSpacing + 0.01)
                }
            }
            let glyph = StrokeGlyph.latin(letter)!
            expectEqual(glyph.id, "latin:\(letter)")
            expectEqual(glyph.script, .latin)
            expectEqual(glyph.strokes.map(\.path), paths)
            expectEqual(glyph.orderStandard, "LWT")
        }
        expectNil(StrokeGlyph.latin("l"))
        expectNil(StrokeGlyph.latin("A"))
    }

    func testGlyphEqualityIncludesLatinMetadata() {
        let latin = StrokeGlyph.latin("a")!
        let same = StrokeGlyph.latin("a")!
        expectEqual(latin, same)
        let differentOrder = StrokeGlyph(id: latin.id, script: latin.script, strokes: latin.strokes,
                                         box: latin.box, progressKey: latin.progressKey,
                                         orderStandard: "ballstick", alternates: latin.alternates)
        expectFalse(latin == differentOrder)
        let noAlternates = StrokeGlyph(id: latin.id, script: latin.script, strokes: latin.strokes,
                                       box: latin.box, progressKey: latin.progressKey)
        expectFalse(latin == noAlternates)
        let differentKey = StrokeGlyph(id: latin.id, script: latin.script, strokes: latin.strokes,
                                       box: latin.box, progressKey: "other", alternates: latin.alternates)
        expectFalse(latin == differentKey)
        let differentScript = StrokeGlyph(id: latin.id, script: .digit, strokes: latin.strokes,
                                          box: latin.box, progressKey: latin.progressKey, alternates: latin.alternates)
        expectFalse(latin == differentScript)
    }

    func testTurnsAlternatesAndHouseLines() {
        let cusps: [Character: (Double, Double)] = ["a": (148, 130), "b": (44, 270),
                                                   "d": (148, 30), "g": (148, 130),
                                                   "h": (44, 270), "u": (148, 130)]
        for letter in letters {
            let paths = LatinGlyphs.paths(letter, offset: LineMatchPoint(x: 0, y: 0), scale: 1)
            let allCusps = paths.flatMap(\.cusps)
            if let target = cusps[letter] {
                expectEqual(allCusps.count, 1, "cusp for \(letter)")
                let path = paths.first { !$0.cusps.isEmpty }!
                let point = path.point(at: path.cusps[0])
                expectEqual(point.x, target.0, accuracy: 0.5)
                expectEqual(point.y, target.1, accuracy: 0.5)
                expectTrue(path.cusps[0] > 0 && path.cusps[0] < path.length)
            } else { expectTrue(allCusps.isEmpty) }
            for path in paths {
                expectTrue(path.points.allSatisfy { $0.x >= 0 && $0.x <= LatinGlyphs.boxSize.width
                    && $0.y >= 30 && $0.y <= 350 }, "house box for \(letter)")
            }
        }
        let kTurn = LatinGlyphs.paths("k", offset: LineMatchPoint(x: 0, y: 0), scale: 1)[1]
        expectEqual(kTurn.corners.count, 1)
        expectEqual(kTurn.point(at: kTurn.corners[0]), LineMatchPoint(x: 52, y: 208))
        expectTrue(LatinGlyphs.paths("o", offset: LineMatchPoint(x: 0, y: 0), scale: 1)[0].closed)
        for letter in [Character("a"), "b", "d"] {
            let alternate = StrokeGlyph.latin(letter)!.alternates["latin:\(letter).ballstick"]
            expectEqual(alternate?.count, 2)
            expectTrue(alternate!.allSatisfy { $0.path.length > 100 })
        }
    }

    func testMagicCAndStickStartsAndFixture() {
        let a = "M142 152 C132 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C122 270 140 252 146 226 L148 130 L148 270"
        expectEqual(LatinGlyphs.strokes("a")[0].svg, a)
        let cPrefix = "C132 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270"
        for letter in [Character("a"), "d", "g"] {
            expectTrue(LatinGlyphs.strokes(letter)[0].svg.contains(cPrefix), "Magic-c start for \(letter)")
        }
        expectTrue(LatinGlyphs.strokes("b")[0].svg.hasPrefix("M44 30 L44 270"))
        expectEqual(LatinGlyphs.strokes("k")[0].svg, "M44 30 L44 270")
        expectEqual(LatinGlyphs.strokes("f"), [
            LatinStroke("M150 52 C140 36 124 30 108 30 C84 30 72 48 72 74 L72 270"),
            LatinStroke("M40 130 L132 130")
        ])
        expectEqual(LatinGlyphs.strokes("h"), [
            LatinStroke("M44 30 L44 270 L44 186 C54 150 76 130 104 130 C134 130 148 150 148 180 L148 270",
                        cusps: [LineMatchPoint(x: 44, y: 270)])
        ])
        for letter in [Character("f"), "h"] {
            expectTrue(StrokeGlyph.latin(letter)?.alternates.isEmpty == true, "LWT only for \(letter)")
        }
        // F2 (brief letter-fj §3): i = stick then dot; j = stick down to the descender, curl left, then dot.
        expectEqual(LatinGlyphs.strokes("i"), [LatinStroke("M96 130 L96 270"), LatinStroke.dot(96, 84)])
        expectEqual(LatinGlyphs.strokes("j"), [
            LatinStroke("M120 130 L120 300 C120 334 104 350 80 350 C62 350 50 344 42 334"),
            LatinStroke.dot(120, 84)
        ])
        expectEqual(LatinStroke.dot(96, 84), LatinStroke("M96 83 L96 85", isDot: true))
        let dot = LatinGlyphs.paths("i", offset: LineMatchPoint(x: 0, y: 0), scale: 1)[1]
        expectEqual(dot.point(at: dot.length / 2), LineMatchPoint(x: 96, y: 84))
        for letter in [Character("i"), "j"] {
            expectTrue(StrokeGlyph.latin(letter)?.alternates.isEmpty == true, "LWT only for \(letter)")
            expectEqual(StrokeGlyph.latin(letter)?.strokes.map(\.turns), [[], []])
        }
    }

    func testPathsCompleteAtExistingTolerances() {
        for letter in letters {
            let paths = LatinGlyphs.paths(letter, offset: LineMatchPoint(x: 0, y: 0), scale: 1)
            let shape = ShapeTraceShape(slot: "latin", kind: .numeral, strokes: paths, colorIndex: 0,
                                        frame: LineMatchRect(x: 0, y: 0, width: 190, height: 380))
            let question = ShapeTraceQuestion(itemID: "latin:\(letter)", kind: .tapCountTrace, level: .l1,
                scene: .numeralBoard, shift: 0, big: false, slant: false, shapes: [shape], laneWidth: LatinGlyphs.laneWidth,
                promptKey: "", promptTraditionalChinese: "", promptEnglish: "")
            for tolerance in [LineMatchTolerance.narrow, .standard, .wide] {
                var board = ShapeTraceBoard(question: question, tolerance: tolerance, directionHint: true)
                var clock = 0.0
                var attempts = 0
                while !board.isComplete && attempts < paths.count + 2 {
                    attempts += 1
                    guard let path = board.currentPath else { break }
                    clock += 0.1
                    _ = board.penDown(at: path.start, now: clock)
                    var distance = 0.0
                    while distance <= path.length + 16 {
                        clock += 0.02
                        let move = board.penMove(to: path.point(at: min(distance, path.length)), now: clock)
                        if case .strokeDone = move { break }
                        if case .shapeDone = move { break }
                        if case .allDone = move { break }
                        distance += 6
                    }
                    board.penUp()
                }
                expectTrue(board.isComplete, "\(letter) at \(tolerance)")
            }
        }
    }

    /// F2 dot rule (Carter, 2026-11-03): on the real write board a tap on the i / j dot, or a very short stroke onto it,
    /// draws it. A tap anywhere else never does, and the dot is only drawn after the body (j: down, curl left, dot).
    func testIJDotIsTapToComplete() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        for letter in ["i", "j"] {
            guard let deal = TapLetterGenerator.make(seed: "dot-\(letter)", n: 1, settings: TapLetterSettings(thisWeek: [letter]),
                                                     progress: LetterProgress(), decks: LetterWordDecks(), bank: bank, now: Date()),
                  deal.target == letter else {
                expectTrue(false, "\(letter) deal"); continue
            }
            var round = TapLetterWriteRound(deal: deal)
            _ = round.tap(deal.board.targetCards[0], at: 1)
            _ = round.tap(deal.board.targetCards[1], at: 2)
            round.beginWriting(demo: false)
            expectEqual(round.trace.shapes[0].strokes.map(\.isDot), [false, true], "\(letter): body, then the dot")
            let body = round.trace.shapes[0].strokes[0]
            let dot = round.trace.shapes[0].strokes[1]
            let centre = dot.point(at: dot.length / 2)
            expectEqual(centre, LineMatchPoint(x: 545 + (letter == "i" ? 96 : 120), y: 142 + 84))
            var clock = 10.0
            // A tap is a pen-down and a move on one point (the board's drag gesture sends both), then a lift.
            func tap(_ trace: ShapeTraceBoard, _ p: LineMatchPoint) -> (ShapeTraceBoard, ShapeTraceMove) {
                var next = trace
                clock += 1
                _ = next.penDown(at: p, now: clock)
                let move = next.penMove(to: p, now: clock)
                next.penUp()
                return (next, move)
            }
            // The body comes first: a tap on the dot while the body is current draws nothing.
            let (early, earlyMove) = tap(round.trace, centre)
            expectEqual(earlyMove, .away, "\(letter): dot before the body")
            expectEqual(early.strokeIndex, 0)
            expectEqual(early.progress, 0)
            var trace = round.trace
            clock += 1
            _ = trace.penDown(at: body.start, now: clock)
            var drawn = ShapeTraceMove.ignored
            var d = 0.0
            while d <= body.length + 12 && drawn != .strokeDone(shape: 0, stroke: 0) {
                clock += 0.02
                drawn = trace.penMove(to: body.point(at: min(d, body.length)), now: clock)
                d += 6
            }
            trace.penUp()
            expectEqual(drawn, .strokeDone(shape: 0, stroke: 0), "\(letter): body drawn")
            round.acceptTrace(trace)
            expectEqual(round.trace.strokeIndex, 1)
            expectEqual(round.trace.vehiclePoint, dot.start)
            expectFalse(round.canStamp)
            let atDot = round.trace
            let r = atDot.corridorHalfWidth
            expectEqual(r, 27, accuracy: 0.001) // the letter board's judged lane: 36 × 1.5 (standard) / 2
            let misses = [
                LineMatchPoint(x: centre.x, y: centre.y + 46),           // top of the stick, inside the 90u grab radius
                LineMatchPoint(x: centre.x, y: centre.y + 116),          // middle of the stick
                LineMatchPoint(x: centre.x + r + 1.5, y: centre.y),      // just off the dot's lane: right,
                LineMatchPoint(x: centre.x - r - 1.5, y: centre.y),      // left
                LineMatchPoint(x: centre.x, y: dot.start.y - r - 1.5),   // and above
                LineMatchPoint(x: 460, y: 520),                          // a far corner of the writing board
                LineMatchPoint(x: 1100, y: 300)                          // the right word card
            ]
            for miss in misses {
                let (after, move) = tap(atDot, miss)
                expectEqual(move, .away, "\(letter): tap at \(miss)")
                expectEqual(after.strokeIndex, 1)
                expectFalse(after.isComplete)
                var missed = round
                missed.acceptTrace(after)
                expectFalse(missed.canStamp)
            }
            // A tap anywhere on the dot's lane draws it and finishes the letter, cleanly: on its start or above it too,
            // where a traced stroke would only wait (the pen has not moved on along it).
            let hits = [centre, dot.start, LineMatchPoint(x: centre.x, y: dot.start.y - r + 1),
                        LineMatchPoint(x: centre.x - r + 1, y: dot.start.y), LineMatchPoint(x: centre.x + r - 1, y: centre.y),
                        LineMatchPoint(x: centre.x, y: dot.end.y + r - 1)]
            for hit in hits {
                let (after, move) = tap(atDot, hit)
                expectEqual(move, .allDone, "\(letter): tap at \(hit)")
                expectTrue(after.isComplete)
                expectEqual(after.offPathCount, 0)
                expectEqual(after.lifts, 0)
                var finished = round
                finished.acceptTrace(after)
                expectTrue(finished.canStamp)
                expectEqual(finished.phase, .done)
            }
            // A very short stroke onto the dot also draws it: down 40 units off its lane, then onto it.
            var onto = atDot
            clock += 1
            _ = onto.penDown(at: LineMatchPoint(x: centre.x + 40, y: centre.y), now: clock)
            expectEqual(onto.penMove(to: LineMatchPoint(x: centre.x + 40, y: centre.y), now: clock), .away)
            expectEqual(onto.penMove(to: LineMatchPoint(x: centre.x + 12, y: centre.y), now: clock + 0.1), .allDone)
            // A dot has no direction: a pen-down just past the grab radius below it is no reversal.
            var below = atDot
            clock += 1
            let past = LineMatchPoint(x: dot.start.x, y: dot.start.y + ShapeTraceBoard.grabRadius + 1)
            expectEqual(below.penDown(at: past, now: clock), .notNearVehicle)
            expectEqual(below.reverseDirections, atDot.reverseDirections)
            expectEqual(below.wrongStarts, atDot.wrongStarts)
        }
    }

    /// F2 leaves every existing stroke as it was: none is a dot, and a tap on a stroke's start only waits there.
    func testExistingStrokesNeverTakeTheDotRule() {
        for letter in LatinGlyphs.supported where !"ij".contains(letter) {
            let paths = LatinGlyphs.paths(letter, offset: LineMatchPoint(x: 545, y: 142), scale: 1)
            expectTrue(paths.allSatisfy { !$0.isDot }, "no dot in \(letter)")
            let shape = ShapeTraceShape(slot: "letter", kind: .numeral, strokes: paths, colorIndex: 0,
                                        frame: LineMatchRect(x: 545, y: 142, width: 190, height: 380))
            let question = ShapeTraceQuestion(itemID: "tapLetter.write.\(letter)", kind: .tapLetterWrite, level: .l2,
                scene: .numeralBoard, shift: 0, big: true, slant: false, shapes: [shape], laneWidth: LatinGlyphs.laneWidth,
                promptKey: "", promptTraditionalChinese: "", promptEnglish: "")
            var board = ShapeTraceBoard(question: question)
            var clock = 0.0
            for (index, path) in paths.enumerated() {
                var tapped = board
                clock += 1
                expectEqual(tapped.penDown(at: path.start, now: clock), .grabbed(shape: 0, stroke: index))
                expectEqual(tapped.penMove(to: path.start, now: clock), .waiting, "tap on \(letter) stroke \(index)")
                expectEqual(tapped.strokesDone, board.strokesDone)
                _ = board.penDown(at: path.start, now: clock)
                var move = ShapeTraceMove.ignored
                for d in stride(from: 0.0, through: path.length + 16, by: 6) where !board.isComplete && board.strokeIndex == index {
                    clock += 0.02
                    move = board.penMove(to: path.point(at: min(d, path.length)), now: clock)
                }
                board.penUp()
                expectTrue(move == .strokeDone(shape: 0, stroke: index) || move == .allDone, "\(letter) stroke \(index) drawn")
            }
            expectTrue(board.isComplete, "\(letter) complete")
        }
        for n in 1...10 {
            expectTrue(NumeralGlyphs.paths(n, offset: LineMatchPoint(x: 0, y: 0), scale: 1).allSatisfy { !$0.isDot }, "numeral \(n)")
        }
        expectFalse(TracePath(svg: "M0 0 L0 2").isDot)
        expectFalse(TracePath.line(LineMatchPoint(x: 0, y: 0), LineMatchPoint(x: 0, y: 2)).isDot)
        expectTrue(TracePath(svg: "M0 0 L0 2", isDot: true).reversed.isDot)
    }
}
