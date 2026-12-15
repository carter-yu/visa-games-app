import Foundation
import VisaCore

final class LetterGuideTests {
    func testLetterDataAndGeometry() {
        for letter in LatinGlyphs.supported {
            guard let spec = LetterGuideData.letter(letter), let guide = NumeralGuide(letter: letter) else {
                expectTrue(false, "guide for \(letter)")
                continue
            }
            expectFalse(spec.beats.isEmpty, "beats for \(letter)")
            expectTrue(spec.beats.allSatisfy { !$0.line.en.isEmpty && $0.line.zh.isEmpty }, "English-only beats \(letter)")
            let strokes = LatinGlyphs.strokes(letter)
            for beat in spec.beats where beat.until != nil {
                let p = beat.until!
                expectTrue((NumeralGuide.glyphOffset(of: p, on: strokes[beat.stroke]) ?? 99) <= 6, "beat point \(letter)")
            }
            for cue in spec.cues {
                expectTrue((NumeralGuide.glyphOffset(of: cue.point, on: strokes[cue.stroke]) ?? 99) <= 6, "cue point \(letter)")
                expectTrue(!cue.line.en.isEmpty && cue.line.zh.isEmpty, "English-only cue \(letter)")
            }
            for cue in guide.cues {
                expectTrue((440...840).contains(cue.signPoint.x) && (126...534).contains(cue.signPoint.y), "sign on board \(letter)")
            }
        }
        expectTrue(LetterGuideData.letter("l") == nil, "unsupported letter")
    }

    /// F2 (brief letter-fj §3): i and j are a body, a hop up and a dot the demo car taps; no STOP or ahead sign.
    func testIJBeatsHopAndDot() {
        guard let i = NumeralGuide(letter: "i"), let j = NumeralGuide(letter: "j") else {
            expectTrue(false, "i and j guides"); return
        }
        expectEqual(i.spec.beats.map(\.line.en), ["Straight down!", "Dot!"])
        expectEqual(i.spec.beats.map(\.stroke), [0, 1])
        expectEqual(i.spec.beats.map(\.seconds), [0.9, 0.6])
        expectEqual(j.spec.beats.map(\.line.en), ["Straight down...", "Down low, and curl back!", "Dot!"])
        expectEqual(j.spec.beats.map(\.stroke), [0, 0, 1])
        expectEqual(j.spec.beats.map(\.seconds), [0.9, 1.0, 0.6])
        expectEqual(j.spec.beats[0].until, NumeralGuidePoint(x: 120, y: 270, pass: 1))
        expectTrue(j.spec.beats[1].until == nil && j.spec.beats[2].until == nil && i.spec.beats.allSatisfy { $0.until == nil })
        for guide in [i, j] {
            let letter = guide.glyphKey
            expectTrue(guide.spec.cues.isEmpty && guide.cues.isEmpty, "no sign on \(letter)")
            expectEqual(guide.spec.hop?.en, "Now the dot!")
            expectEqual(guide.spec.hopSide, .left)
            expectEqual(guide.spec.lastStroke?.en, "Last one: the dot!")
            expectEqual(guide.spec.lastStroke?.enSub, "jump up first")
            expectEqual(guide.spec.merge.en, "Your turn!")
            expectTrue(guide.hopControl(from: 0, to: 1).control.x < guide.paths[0].start.x, "hop stays left of \(letter)'s stem")
            let dot = guide.paths[1]
            expectTrue(dot.isDot && !guide.paths[0].isDot)
            // The demo drives the body, hops up and sits on the dot for the "Dot!" beat.
            let timeline = TapCountDemoTimeline(guide: guide)
            expectTrue(timeline.steps.contains { $0.step == .hop(from: 0, to: 1, beat: guide.beats.count - 1) }, "hop \(letter)")
            let dotStart = timeline.beatStarts[guide.beats.count - 1]
            let pose = timeline.pose(at: dotStart + 0.3)
            expectEqual(pose?.stroke, 1)
            expectTrue((pose?.point.distance(to: dot.point(at: 1)) ?? 99) <= 1.01, "the car sits on \(letter)'s dot")
            // With the dot current, a stall's ghost and ring stay on the dot and no headlights show past it.
            let shape = ShapeTraceShape(slot: "letter", kind: .numeral, strokes: guide.paths, colorIndex: 0,
                                        frame: LineMatchRect(x: 545, y: 142, width: 190, height: 380))
            var trace = ShapeTraceBoard(question: ShapeTraceQuestion(itemID: letter, kind: .tapLetterWrite, level: .l2,
                scene: .numeralBoard, shift: 0, big: true, slant: false, shapes: [shape], laneWidth: LatinGlyphs.laneWidth,
                promptKey: "", promptTraditionalChinese: "", promptEnglish: ""))
            let body = guide.paths[0]
            _ = trace.penDown(at: body.start, now: 1)
            var d = 0.0
            while trace.strokeIndex == 0 && d <= body.length + 12 {
                _ = trace.penMove(to: body.point(at: min(d, body.length)), now: 1 + d / 200)
                d += 6
            }
            expectEqual(trace.strokeIndex, 1, "\(letter) body")
            expectEqual(trace.vehiclePoint, dot.start) // the paint car and the stall ring are drawn here
            // Pen down beside the dot (off its lane) at 3 s and held there: a stall at 5 s, before the 8 s ghost.
            _ = trace.penDown(at: LineMatchPoint(x: dot.start.x + 60, y: dot.start.y), now: 3)
            _ = trace.penMove(to: LineMatchPoint(x: dot.start.x + 60, y: dot.start.y), now: 3)
            let plan = TapCountGuidePlan(level: .standard, learned: false)
            expectEqual(TapCountGuideCoach.headlights(plan: plan, guide: guide, trace: trace), [])
            let help = TapCountGuideCoach.help(plan: plan, guide: guide, trace: trace, readyAt: 1, now: 5.1)
            if case let .stall(stroke, from, to, _) = help {
                expectEqual(stroke, 1)
                expectEqual(from, 0)
                expectEqual(to, dot.length)
            } else { expectTrue(false, "2 s stall on \(letter)'s dot") }
            let ghost = TapCountGuideCoach.ghostPose(help, guide: guide, now: 5.6)
            expectTrue((ghost?.point.distance(to: dot.point(at: 1)) ?? 99) <= 1.01, "the stall ghost stays on \(letter)'s dot")
        }
    }

    func testFHopAndHStop() {
        guard let f = NumeralGuide(letter: "f"), let h = NumeralGuide(letter: "h") else {
            expectTrue(false, "f and h guides"); return
        }
        expectEqual(f.spec.beats.map(\.line.en), ["Over the top and down...", "Across!"])
        expectEqual(f.spec.beats.map(\.seconds), [1.5, 0.8])
        expectTrue(f.spec.cues.isEmpty)
        expectEqual(f.spec.hop?.en, "Now cross it!")
        expectEqual(f.spec.hopSide, .left)
        expectEqual(f.spec.lastStroke?.en, "Last one: across!")
        expectEqual(f.spec.lastStroke?.enSub, "jump across first")
        let stemX = f.paths[0].end.x
        expectTrue(f.hopControl(from: 0, to: 1).control.x < stemX, "hop stays left of f's stem")
        expectEqual(h.spec.beats.map(\.line.en), ["Down from the top, stop!", "Back up a bit...", "Over the hill and down!"])
        expectEqual(h.spec.beats.map(\.seconds), [1.3, 0.7, 1.5])
        expectEqual(h.spec.beats[0].until, NumeralGuidePoint(x: 44, y: 270, pass: 1))
        expectEqual(h.spec.beats[1].until, NumeralGuidePoint(x: 44, y: 186, pass: 2))
        expectTrue(h.spec.beats[2].until == nil)
        expectEqual(h.spec.cues.count, 1)
        expectEqual(h.spec.cues[0].sign, .stop)
        expectEqual(h.spec.cues[0].point, NumeralGuidePoint(x: 44, y: 270, pass: 1))
        expectEqual(h.spec.cues[0].signAt, LineMatchPoint(x: -20, y: 262))
        expectEqual(h.spec.cues[0].line.en, "Stop! Back up!")
        expectTrue(h.spec.hop == nil && h.spec.lastStroke == nil)
    }


    func testEStallAndLevelGates() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        let settings = TapLetterSettings(thisWeek: ["e"])
        guard let deal = TapLetterGenerator.make(seed: "guide-e", n: 1, settings: settings,
                progress: LetterProgress(), decks: LetterWordDecks(), bank: bank, now: Date()),
              deal.target == "e", let guide = NumeralGuide(letter: "e") else {
            expectTrue(false, "e deal and guide"); return
        }
        var round = TapLetterWriteRound(deal: deal)
        _ = round.tap(deal.board.targetCards[0], at: 1)
        _ = round.tap(deal.board.targetCards[1], at: 2)
        round.beginWriting(demo: false)
        var trace = round.trace
        let path = trace.currentPath!
        _ = trace.penDown(at: path.start, now: 10)
        for d in stride(from: 0.0, through: 317.0, by: 4) {
            _ = trace.penMove(to: path.point(at: d), now: 10 + d / 100)
            if d == 100 { expectEqual(TapCountGuideCoach.activeCue(guide: guide, trace: trace)?.sign, .stop) }
        }
        expectEqual(TapCountGuideCoach.headlights(plan: TapCountGuidePlan(level: .standard, learned: false),
            guide: guide, trace: trace), [360, 390, 420], "e junction headlights")
        let at = trace.lastProgressAt ?? 13
        let plan = TapCountGuidePlan(level: .standard, learned: false)
        let cue = TapCountGuideCoach.activeCue(guide: guide, trace: trace)
        expectEqual(cue?.sign, .ahead)
        let help = TapCountGuideCoach.help(plan: plan, guide: guide, trace: trace, readyAt: 10, now: at + 2.1)
        if case let .stall(_, _, end, _) = help { expectEqual(end, path.length, accuracy: 3) }
        else { expectTrue(false, "2 s stall") }
        let ghost = TapCountGuideCoach.help(plan: plan, guide: guide, trace: trace, readyAt: 10, now: at + 8.1)
        if case .ghostToEnd = ghost {} else { expectTrue(false, "8 s ghost") }
        trace.penUp()
        let replay = TapCountGuideCoach.help(plan: plan, guide: guide, trace: trace, readyAt: 10, now: at + 20.1)
        if case .redemo = replay {} else { expectTrue(false, "20 s pen-up re-demo") }
        let less = TapCountGuidePlan(level: .less, learned: false)
        expectTrue(less.stallSeconds == nil)
        expectFalse(less.headlights)
    }

    func testECuesAndTangent() {
        guard let e = NumeralGuide(letter: "e"), let six = NumeralGuide(6) else { expectTrue(false, "guides"); return }
        expectEqual(e.cues.count, 2)
        expectEqual(e.cues[0].sign, .stop)
        expectEqual(e.cues[1].sign, .ahead)
        expectEqual(e.spec.cues[0].line.en, "Stop! Now up and round!")
        expectEqual(e.spec.cues[1].line.en, "Keep going, round the bottom!")
        expectTrue(abs(e.aheadAngle(for: e.cues[1]) - 1.26) < 0.5, "e ahead tangent")
        if let cue = six.cues.first(where: { $0.sign == .ahead }) {
            expectTrue(abs(six.aheadAngle(for: cue)) > 1, "six ahead tangent")
        }
        expectEqual(e.spec.beats[2].line.en, "Then round the bottom!")
        let plan = TapCountGuidePlan(level: .less, learned: false)
        expectFalse(plan.demo, "less demo")
        expectFalse(plan.headlights, "less headlights")
    }
}
