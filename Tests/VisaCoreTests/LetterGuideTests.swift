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
        // Every lowercase letter has a guide since G5 (l, m and n since G3, p–t since G4, v–z since G5).
        expectTrue(LetterGuideData.letter("A") == nil, "unsupported letter")
    }

    /// G3 (design §8.4, guide §4 and §9): l is one beat; n is h's three beats from the middle line, with h's STOP at the
    /// bottom; m is "Down, stop!" · "Back up, over the hill..." · "Back up, over again!" with a STOP at each bottom
    /// turn-back (≥ 100 u apart). k and o keep their authored guides. Every line and sign follows the guide's rules.
    func testKLMNOBeatsCuesAndSigns() {
        guard let k = NumeralGuide(letter: "k"), let l = NumeralGuide(letter: "l"), let m = NumeralGuide(letter: "m"),
              let n = NumeralGuide(letter: "n"), let o = NumeralGuide(letter: "o") else {
            expectTrue(false, "k–o guides"); return
        }
        // k and o: unchanged.
        expectEqual(k.spec.beats.map(\.line.en), ["Down from the top!", "Kick in, stop!", "Then kick out!"])
        expectEqual(k.spec.beats.map(\.seconds), [1.2, 0.8, 0.8])
        expectEqual(k.spec.beats.map(\.until), [nil, NumeralGuidePoint(x: 52, y: 208, pass: 1), nil])
        expectEqual(k.spec.cues.map(\.point), [NumeralGuidePoint(x: 52, y: 208, pass: 1)])
        expectEqual(k.spec.cues.map(\.signAt), [LineMatchPoint(x: -20, y: 214)])
        expectEqual(k.spec.hop?.en, "Now kick in, kick out!")
        expectEqual(k.spec.hopSide, .right)
        expectEqual(k.spec.lastStroke?.en, "Last one: in and out!")
        expectEqual(o.spec.beats.map(\.line.en), ["Round like a c...", "Up and close it!"])
        expectEqual(o.spec.beats.map(\.seconds), [1.5, 0.7])
        expectEqual(o.spec.beats.map(\.until), [NumeralGuidePoint(x: 152, y: 200, pass: 1), nil])
        expectTrue(o.spec.cues.isEmpty && o.spec.hop == nil && o.spec.hopSide == nil && o.spec.lastStroke == nil)
        // l: one straight beat from the top; no sign, hop or last-stroke line.
        expectEqual(l.spec.beats.map(\.line.en), ["Straight down from the top!"])
        expectEqual(l.spec.beats.map(\.seconds), [1.2])
        expectEqual(l.spec.beats.map(\.until), [nil])
        expectTrue(l.spec.cues.isEmpty && l.spec.hop == nil && l.spec.hopSide == nil && l.spec.lastStroke == nil)
        // n: h's beats from the middle line, and h's STOP at the bottom.
        expectEqual(n.spec.beats.map(\.line.en), ["Down, stop!", "Back up a bit...", "Over the hill and down!"])
        expectEqual(n.spec.beats.map(\.seconds), [0.9, 0.7, 1.5])
        expectEqual(n.spec.beats.map(\.until), [NumeralGuidePoint(x: 44, y: 270, pass: 1), NumeralGuidePoint(x: 44, y: 186, pass: 2), nil])
        expectEqual(n.spec.cues.map(\.point), [NumeralGuidePoint(x: 44, y: 270, pass: 1)])
        expectEqual(n.spec.cues.map(\.signAt), [LineMatchPoint(x: -20, y: 262)])
        // m: one beat to each bottom turn-back, then over again to the end; a STOP at each turn-back. The second sign
        // sits under the middle stick, where the car is heading (left or right of it is the letter itself).
        expectEqual(m.spec.beats.map(\.line.en), ["Down, stop!", "Back up, over the hill...", "Back up, over again!"])
        expectEqual(m.spec.beats.map(\.seconds), [0.9, 1.9, 1.9])
        expectEqual(m.spec.beats.map(\.until), [NumeralGuidePoint(x: 26, y: 270, pass: 1), NumeralGuidePoint(x: 96, y: 270, pass: 1), nil])
        expectEqual(m.spec.cues.map(\.point), [NumeralGuidePoint(x: 26, y: 270, pass: 1), NumeralGuidePoint(x: 96, y: 270, pass: 1)])
        expectEqual(m.spec.cues.map(\.signAt), [LineMatchPoint(x: -38, y: 262), LineMatchPoint(x: 96, y: 334)])
        for guide in [l, m, n] {
            expectTrue(guide.spec.hop == nil && guide.spec.hopSide == nil && guide.spec.lastStroke == nil, "one line: \(guide.glyphKey)")
            expectEqual(guide.spec.merge.en, "Your turn!")
            for cue in guide.spec.cues {
                expectEqual(cue.sign, .stop)
                expectEqual(cue.stroke, 0)
                expectEqual(cue.line.en, TapLetterCopy.cueBackUp, "the bottom turn-back line (b, h, m, n)")
            }
        }
        // The beats and STOPs end exactly on the turn-backs; m's two STOPs are ≥ 100 u apart (cue lines interrupt).
        for guide in [m, n] {
            let path = guide.paths[0]
            expectEqual(guide.cues.count, path.cusps.count)
            for (cue, cusp) in zip(guide.cues, path.cusps) { expectEqual(cue.distance, cusp, accuracy: 0.5) }
            expectEqual(guide.beats[0].end, path.cusps[0], accuracy: 0.5)
        }
        expectEqual(m.beats[1].end, m.paths[0].cusps[1], accuracy: 0.5)
        expectEqual(m.beats[2].end, m.paths[0].length, accuracy: 0.01)
        expectTrue(m.cues[1].distance - m.cues[0].distance >= 100)
        expectEqual(n.beats[1].end, n.paths[0].cusps[0] + 84, accuracy: 1) // back up to the hill, as on h
        // Guide rules (§4): lines ≤ 28 characters, ASCII, English only; each sign centre 64 glyph units from every centre
        // line (13 u clear of the lane ink, as on a, b, d, e, h and k) and on the writing board.
        for guide in [k, l, m, n, o] {
            let lines = guide.spec.beats.map(\.line) + guide.spec.cues.map(\.line) + [guide.spec.merge]
                + [guide.spec.hop, guide.spec.lastStroke].compactMap { $0 }
            for line in lines {
                expectTrue(line.en.count <= 28 && line.en.allSatisfy(\.isASCII) && line.zh.isEmpty && line.zhSub.isEmpty,
                           "\(guide.glyphKey) line \(line.en)")
            }
            for cue in guide.cues {
                let nearest = guide.paths.flatMap(\.points).map { $0.distance(to: cue.signPoint) }.min() ?? 0
                expectTrue(nearest >= 63.5, "\(guide.glyphKey) sign clear of the lane (\(nearest))")
                expectTrue((440...840).contains(cue.signPoint.x) && (126...534).contains(cue.signPoint.y), "\(guide.glyphKey) sign on board")
            }
        }
        // The demo: l drives once; m says three lines and passes each turn-back as a beat ends (no pause there, as on
        // b and h); the car is on each turn-back when the next line starts.
        let lDemo = TapCountDemoTimeline(guide: l)
        expectEqual(lDemo.beatStarts, [0])
        expectEqual(lDemo.mergeStart, 1.2, accuracy: 0.001)
        let mDemo = TapCountDemoTimeline(guide: m)
        expectEqual(mDemo.beatStarts.count, 3)
        expectFalse(mDemo.steps.contains { if case .pause = $0.step { return true } else { return false } })
        expectFalse(mDemo.steps.contains { if case .hop = $0.step { return true } else { return false } })
        expectEqual(mDemo.mergeStart, 4.7, accuracy: 0.001)
        for (index, cusp) in m.paths[0].cusps.enumerated() {
            let pose = mDemo.pose(at: mDemo.beatStarts[index + 1])
            expectTrue((pose?.point.distance(to: m.paths[0].point(at: cusp)) ?? 99) <= 1, "m demo at turn-back \(index + 1)")
        }
        // A stall at m's first turn-back says the beat ahead and its ghost runs to the second; at the second, to the end.
        let shape = ShapeTraceShape(slot: "letter", kind: .numeral, strokes: m.paths, colorIndex: 0,
                                    frame: LineMatchRect(x: 545, y: 142, width: 190, height: 380))
        var trace = ShapeTraceBoard(question: ShapeTraceQuestion(itemID: "m", kind: .tapLetterWrite, level: .l2,
            scene: .numeralBoard, shift: 0, big: true, slant: false, shapes: [shape], laneWidth: LatinGlyphs.laneWidth,
            promptKey: "", promptTraditionalChinese: "", promptEnglish: ""))
        let path = m.paths[0]
        let plan = TapCountGuidePlan(level: .standard, learned: false)
        var clock = 1.0
        _ = trace.penDown(at: path.start, now: clock)
        var d = 0.0
        for (index, cusp) in path.cusps.enumerated() {
            while d < cusp {
                d = min(d + 6, cusp)
                clock += 0.02
                _ = trace.penMove(to: path.point(at: d), now: clock)
            }
            // Turned back (within half the corridor of the tip, as on h): the STOP for this turn-back shows.
            expectTrue(trace.progress >= cusp - 0.5 && trace.progress <= cusp + trace.corridorHalfWidth, "m turns back at \(cusp)")
            expectEqual(TapCountGuideCoach.activeCue(guide: m, trace: trace)?.index, index, "m STOP \(index + 1) shows at its turn-back")
            let held = trace.lastProgressAt ?? clock
            let help = TapCountGuideCoach.help(plan: plan, guide: m, trace: trace, readyAt: 1, now: held + 2.1)
            if case let .stall(stroke, from, to, _) = help {
                expectEqual(stroke, 0)
                expectEqual(from, trace.progress, accuracy: 0.001)
                expectEqual(to, index == 0 ? path.cusps[1] : path.length, accuracy: 0.5)
            } else { expectTrue(false, "2 s stall at m's turn-back \(index + 1)") }
            let ahead = m.beats.firstIndex { $0.stroke == trace.strokeIndex && $0.end > trace.progress + 10 }
            expectEqual(ahead.map { m.spec.beats[$0].line.en }, index == 0 ? "Back up, over the hill..." : "Back up, over again!")
            clock = held + 2.2
        }
    }

    /// G4 (design §8.2 and §8.4, guide §4 and §9): p is b's last two beats after "Down low, stop!", turning back on the
    /// descender line with b's STOP; q is g's c, turn-back and STOP, then "Down low, and flick!" (the hook goes the other
    /// way); r is n's first two beats on r's stick, then "Over a little hill!"; s is "Round like a c..." · "Slide
    /// across..." · "Round the other way!" with no sign (guide §9: an ahead sign only if UAT shows stalls); t is one
    /// stick, f's hop and f's crossbar. Every line and sign follows the guide's rules.
    func testPQRSTBeatsCuesAndSigns() {
        guard let p = NumeralGuide(letter: "p"), let q = NumeralGuide(letter: "q"), let r = NumeralGuide(letter: "r"),
              let s = NumeralGuide(letter: "s"), let t = NumeralGuide(letter: "t"), let b = NumeralGuide(letter: "b"),
              let g = NumeralGuide(letter: "g"), let n = NumeralGuide(letter: "n"), let f = NumeralGuide(letter: "f") else {
            expectTrue(false, "p–t guides"); return
        }
        // p: down low to the descender line, back up a bit, round b's tummy; b's STOP 64 units left of the turn-back.
        expectEqual(p.spec.beats.map(\.line.en), ["Down low, stop!", "Back up a bit...", "Round the tummy!"])
        expectEqual(p.spec.beats.map(\.seconds), [1.2, 1.2, 1.7])
        expectEqual(p.spec.beats.map(\.until), [NumeralGuidePoint(x: 44, y: 350, pass: 1), NumeralGuidePoint(x: 44, y: 186, pass: 2), nil])
        expectEqual(p.spec.cues.map(\.point), [NumeralGuidePoint(x: 44, y: 350, pass: 1)])
        expectEqual(p.spec.cues.map(\.signAt), [LineMatchPoint(x: -20, y: 342)])
        expectEqual(Array(p.spec.beats.map(\.line.en).suffix(2)), Array(b.spec.beats.map(\.line.en).suffix(2)))
        // q: g's first two beats and g's STOP, then down low and a flick.
        expectEqual(q.spec.beats.map(\.line.en), ["Round like a c...", "Up the side, stop!", "Down low, and flick!"])
        expectEqual(q.spec.beats.map(\.seconds), [1.6, 0.8, 1.2])
        expectEqual(q.spec.beats.map(\.until), [NumeralGuidePoint(x: 146, y: 226, pass: 1), NumeralGuidePoint(x: 148, y: 130, pass: 1), nil])
        expectEqual(Array(q.spec.beats.prefix(2)), Array(g.spec.beats.prefix(2)))
        expectEqual(q.spec.cues, g.spec.cues)
        // r: n's first two beats and n's STOP on r's stick (10 units along), then a little hill.
        expectEqual(r.spec.beats.map(\.line.en), ["Down, stop!", "Back up a bit...", "Over a little hill!"])
        expectEqual(r.spec.beats.map(\.seconds), [0.9, 0.7, 0.9])
        expectEqual(r.spec.beats.map(\.until), [NumeralGuidePoint(x: 54, y: 270, pass: 1), NumeralGuidePoint(x: 54, y: 186, pass: 2), nil])
        expectEqual(r.spec.cues.map(\.point), [NumeralGuidePoint(x: 54, y: 270, pass: 1)])
        expectEqual(r.spec.cues.map(\.signAt), [LineMatchPoint(x: -10, y: 262)])
        expectEqual(Array(r.spec.beats.map(\.line.en).prefix(2)), Array(n.spec.beats.map(\.line.en).prefix(2)))
        expectEqual(Array(r.spec.beats.map(\.seconds).prefix(2)), Array(n.spec.beats.map(\.seconds).prefix(2)))
        // s: the design's three lines, one beat each for the top, the slide and the bottom; no sign.
        expectEqual(s.spec.beats.map(\.line.en), ["Round like a c...", "Slide across...", "Round the other way!"])
        expectEqual(s.spec.beats.map(\.seconds), [0.8, 0.8, 0.9])
        expectEqual(s.spec.beats.map(\.until), [NumeralGuidePoint(x: 52, y: 166, pass: 1), NumeralGuidePoint(x: 140, y: 234, pass: 1), nil])
        expectTrue(s.spec.cues.isEmpty && s.cues.isEmpty)
        // t: the stick, then f's hop (bowing left, off the stick), f's crossbar line and f's last-stroke tray.
        expectEqual(t.spec.beats.map(\.line.en), ["Straight down!", "Across!"])
        expectEqual(t.spec.beats.map(\.stroke), [0, 1])
        expectEqual(t.spec.beats.map(\.seconds), [1.1, 0.8])
        expectEqual(t.spec.beats.map(\.until), [nil, nil])
        expectTrue(t.spec.cues.isEmpty && t.cues.isEmpty)
        expectEqual(t.spec.hop?.en, "Now cross it!")
        expectEqual(t.spec.hop, f.spec.hop)
        expectEqual(t.spec.hopSide, .left)
        expectEqual(t.spec.lastStroke, f.spec.lastStroke)
        expectEqual(t.spec.lastStroke?.enSub, "jump across first")
        expectEqual(t.spec.beats[1].line, f.spec.beats[1].line)
        expectTrue(t.hopControl(from: 0, to: 1).control.x < t.paths[0].start.x, "hop stays left of t's stick")
        for guide in [p, q, r, s] {
            expectTrue(guide.spec.hop == nil && guide.spec.hopSide == nil && guide.spec.lastStroke == nil, "one line: \(guide.glyphKey)")
        }
        for guide in [p, q, r, s, t] {
            expectEqual(guide.spec.merge.en, "Your turn!")
            for cue in guide.spec.cues {
                expectEqual(cue.sign, .stop)
                expectEqual(cue.stroke, 0)
            }
        }
        for cue in p.spec.cues + r.spec.cues { expectEqual(cue.line.en, TapLetterCopy.cueBackUp, "the bottom turn-back line (b, h, m, n, p, r)") }
        expectEqual(q.spec.cues.map(\.line.en), [TapLetterCopy.cueDownAgain]) // the middle-line turn-back line (a, d, g, q, u)
        // The beats and STOPs end exactly on the turn-backs; p backs up 164 units to the tummy, r 84 to the hill (as n).
        for guide in [p, q, r] {
            let path = guide.paths[0]
            expectEqual(path.cusps.count, 1)
            expectEqual(guide.cues.count, 1)
            expectEqual(guide.cues[0].distance, path.cusps[0], accuracy: 0.5)
            expectEqual(guide.beats[2].end, path.length, accuracy: 0.01)
        }
        expectEqual(p.beats[0].end, p.paths[0].cusps[0], accuracy: 0.5)
        expectEqual(p.beats[1].end, p.paths[0].cusps[0] + 164, accuracy: 1)
        expectEqual(q.beats[1].end, q.paths[0].cusps[0], accuracy: 0.5)
        expectEqual(r.beats[0].end, r.paths[0].cusps[0], accuracy: 0.5)
        expectEqual(r.beats[1].end, r.paths[0].cusps[0] + 84, accuracy: 1)
        // s: the slide runs from the top's leftmost point to the bottom's rightmost point.
        let sPath = s.paths[0]
        expectEqual(sPath.point(at: s.beats[0].end).x, sPath.points.filter { $0.y < 142 + 200 }.map(\.x).min()!, accuracy: 0.5)
        expectEqual(sPath.point(at: s.beats[1].end).x, sPath.points.filter { $0.y > 142 + 200 }.map(\.x).max()!, accuracy: 0.5)
        expectEqual(s.beats[2].end, sPath.length, accuracy: 0.01)
        // Guide rules (§4): lines ≤ 28 characters, ASCII, English only; each sign centre 64 glyph units from every centre
        // line (13 u clear of the lane ink, as on a, b, d, e, h, k, m and n) and on the writing board.
        for guide in [p, q, r, s, t] {
            let lines = guide.spec.beats.map(\.line) + guide.spec.cues.map(\.line) + [guide.spec.merge]
                + [guide.spec.hop, guide.spec.lastStroke].compactMap { $0 }
            for line in lines {
                expectTrue(line.en.count <= 28 && line.en.allSatisfy(\.isASCII) && line.zh.isEmpty && line.zhSub.isEmpty,
                           "\(guide.glyphKey) line \(line.en)")
            }
            for cue in guide.cues {
                let nearest = guide.paths.flatMap(\.points).map { $0.distance(to: cue.signPoint) }.min() ?? 0
                expectTrue(nearest >= 63.5, "\(guide.glyphKey) sign clear of the lane (\(nearest))")
                expectTrue((440...840).contains(cue.signPoint.x) && (126...534).contains(cue.signPoint.y), "\(guide.glyphKey) sign on board")
            }
        }
        // The demo: p, q and r pass their turn-back as a beat ends (no pause there, as on b, g and n), with the car on the
        // turn-back when the next line starts; s drives its three beats; t drives the stick, hops and crosses.
        for (guide, next) in [(p, 1), (q, 2), (r, 1)] {
            let demo = TapCountDemoTimeline(guide: guide)
            expectEqual(demo.beatStarts.count, 3)
            expectFalse(demo.steps.contains { if case .pause = $0.step { return true } else { return false } })
            let pose = demo.pose(at: demo.beatStarts[next])
            expectTrue((pose?.point.distance(to: guide.paths[0].point(at: guide.paths[0].cusps[0])) ?? 99) <= 1,
                       "\(guide.glyphKey) demo at the turn-back")
        }
        expectEqual(TapCountDemoTimeline(guide: s).mergeStart, 2.5, accuracy: 0.001)
        let tDemo = TapCountDemoTimeline(guide: t)
        expectTrue(tDemo.steps.contains { $0.step == .hop(from: 0, to: 1, beat: 1) }, "t hops to its crossbar")
        expectEqual(tDemo.beatStarts.count, 2)
        expectEqual(tDemo.beatStarts[1], 1.6, accuracy: 0.001)
        expectEqual(tDemo.mergeStart, 2.4, accuracy: 0.001)
        // A 2 s stall at each turn-back shows its STOP, says the beat ahead and runs the ghost to that beat's end.
        let plan = TapCountGuidePlan(level: .standard, learned: false)
        for (guide, ahead, end) in [(p, "Back up a bit...", p.beats[1].end), (q, "Down low, and flick!", q.paths[0].length),
                                    (r, "Back up a bit...", r.beats[1].end)] {
            let shape = ShapeTraceShape(slot: "letter", kind: .numeral, strokes: guide.paths, colorIndex: 0,
                                        frame: LineMatchRect(x: 545, y: 142, width: 190, height: 380))
            var trace = ShapeTraceBoard(question: ShapeTraceQuestion(itemID: guide.glyphKey, kind: .tapLetterWrite, level: .l2,
                scene: .numeralBoard, shift: 0, big: true, slant: false, shapes: [shape], laneWidth: LatinGlyphs.laneWidth,
                promptKey: "", promptTraditionalChinese: "", promptEnglish: ""))
            let path = guide.paths[0]
            let cusp = path.cusps[0]
            var clock = 1.0
            _ = trace.penDown(at: path.start, now: clock)
            var d = 0.0
            while d < cusp {
                d = min(d + 6, cusp)
                clock += 0.02
                _ = trace.penMove(to: path.point(at: d), now: clock)
            }
            expectTrue(trace.progress >= cusp - 0.5 && trace.progress <= cusp + trace.corridorHalfWidth, "\(guide.glyphKey) turns back")
            expectEqual(TapCountGuideCoach.activeCue(guide: guide, trace: trace)?.index, 0, "\(guide.glyphKey) STOP shows at its turn-back")
            let held = trace.lastProgressAt ?? clock
            let help = TapCountGuideCoach.help(plan: plan, guide: guide, trace: trace, readyAt: 1, now: held + 2.1)
            if case let .stall(stroke, from, to, _) = help {
                expectEqual(stroke, 0)
                expectEqual(from, trace.progress, accuracy: 0.001)
                expectEqual(to, end, accuracy: 0.5)
            } else { expectTrue(false, "2 s stall at \(guide.glyphKey)'s turn-back") }
            let index = guide.beats.firstIndex { $0.stroke == trace.strokeIndex && $0.end > trace.progress + 10 }
            expectEqual(index.map { guide.spec.beats[$0].line.en }, ahead)
        }
    }

    /// G5 (design §8.2, guide §4 and §9): u keeps its authored guide. v is "Slide down, stop!" · "Then slide up!" with a
    /// STOP under its bottom corner (where m's second STOP sits); w is two v's, "Slide down, stop!" · "Slide up..." ·
    /// "Down again, stop!" · "Then up again!", with a STOP under each bottom corner only; z is "Across, stop!" · "Slide
    /// down, stop!" · "Then across!" with a STOP at both corners. x and y are two lines with a hop, and the second line
    /// has a Keep going (ahead) sign where it crosses (x) or meets (y) the first. Every line and sign follows the guide.
    func testUVWXYZBeatsCuesAndSigns() {
        guard let u = NumeralGuide(letter: "u"), let v = NumeralGuide(letter: "v"), let w = NumeralGuide(letter: "w"),
              let x = NumeralGuide(letter: "x"), let y = NumeralGuide(letter: "y"), let z = NumeralGuide(letter: "z"),
              let a = NumeralGuide(letter: "a"), let m = NumeralGuide(letter: "m"), let n = NumeralGuide(letter: "n") else {
            expectTrue(false, "u–z guides"); return
        }
        // u: as authored before G5, with a's middle-line STOP.
        expectEqual(u.spec.beats.map(\.line.en), ["Down and round...", "Up the side, stop!", "Straight back down!"])
        expectEqual(u.spec.beats.map(\.seconds), [1.3, 0.7, 0.9])
        expectEqual(u.spec.cues, a.spec.cues)
        // v: one beat to the bottom corner, one up; the STOP 64 units under the corner.
        expectEqual(v.spec.beats.map(\.line.en), ["Slide down, stop!", "Then slide up!"])
        expectEqual(v.spec.beats.map(\.seconds), [1.0, 1.0])
        expectEqual(v.spec.beats.map(\.until), [NumeralGuidePoint(x: 96, y: 270, pass: 1), nil])
        expectEqual(v.spec.cues.map(\.point), [NumeralGuidePoint(x: 96, y: 270, pass: 1)])
        expectEqual(v.spec.cues.map(\.signAt), [LineMatchPoint(x: 96, y: 334)])
        expectEqual(v.spec.cues.map(\.line.en), ["Stop! Now slide up!"])
        expectEqual(m.spec.cues[1].signAt, v.spec.cues[0].signAt) // m's STOP under its middle stick
        // w: four beats ending at its three corners; STOPs under the two bottom ones only, far enough apart to both speak.
        expectEqual(w.spec.beats.map(\.line.en), ["Slide down, stop!", "Slide up...", "Down again, stop!", "Then up again!"])
        expectEqual(w.spec.beats.map(\.seconds), [0.9, 0.8, 0.9, 0.9])
        expectEqual(w.spec.beats.map(\.until), [NumeralGuidePoint(x: 61, y: 270, pass: 1), NumeralGuidePoint(x: 96, y: 130, pass: 1),
                                                NumeralGuidePoint(x: 131, y: 270, pass: 1), nil])
        expectEqual(w.spec.cues.map(\.point), [NumeralGuidePoint(x: 61, y: 270, pass: 1), NumeralGuidePoint(x: 131, y: 270, pass: 1)])
        expectEqual(w.spec.cues.map(\.signAt), [LineMatchPoint(x: 61, y: 334), LineMatchPoint(x: 131, y: 334)])
        expectEqual(w.spec.cues.map(\.line.en), ["Stop! Now slide up!", "Stop! Now up again!"])
        expectTrue(w.cues.count == 2 && w.cues[1].distance - w.cues[0].distance >= 100, "w's STOPs are ≥ 100 u apart")
        // z: a STOP at each corner, at a's spot right of the top corner and n's spot left of the bottom one.
        expectEqual(z.spec.beats.map(\.line.en), ["Across, stop!", "Slide down, stop!", "Then across!"])
        expectEqual(z.spec.beats.map(\.seconds), [0.8, 1.1, 0.8])
        expectEqual(z.spec.beats.map(\.until), [NumeralGuidePoint(x: 148, y: 130, pass: 1), NumeralGuidePoint(x: 44, y: 270, pass: 1), nil])
        expectEqual(z.spec.cues.map(\.point), [NumeralGuidePoint(x: 148, y: 130, pass: 1), NumeralGuidePoint(x: 44, y: 270, pass: 1)])
        expectEqual(z.spec.cues.map(\.signAt), [a.spec.cues[0].signAt, n.spec.cues[0].signAt])
        expectEqual(z.spec.cues.map(\.line.en), ["Stop! Now slide down!", "Stop! Now across!"])
        expectTrue(z.cues.count == 2 && z.cues[1].distance - z.cues[0].distance >= 100, "z's STOPs are ≥ 100 u apart")
        // x: slide down; hop "Now the other way!"; down to the middle, where the Keep going sign says to cross over; then
        // all the way down. y: a little slide; hop "Now a big slide!"; the big slide to where it meets the little one
        // (Keep going, down low); then down low.
        expectEqual(x.spec.beats.map(\.line.en), ["Slide down!", "Down to the middle...", "Then all the way down!"])
        expectEqual(x.spec.beats.map(\.stroke), [0, 1, 1])
        expectEqual(x.spec.beats.map(\.seconds), [1.1, 0.8, 0.8])
        expectEqual(x.spec.beats.map(\.until), [nil, NumeralGuidePoint(x: 96, y: 200, pass: 1), nil])
        expectEqual(x.spec.cues.map(\.point), [NumeralGuidePoint(x: 96, y: 200, pass: 1)])
        expectEqual(x.spec.cues.map(\.signAt), [LineMatchPoint(x: 16, y: 200)])
        expectEqual(x.spec.cues.map(\.line.en), ["Keep going, cross over!"])
        expectEqual(x.spec.hop?.en, "Now the other way!")
        expectEqual(x.spec.lastStroke?.en, "Last one: slide down!")
        expectEqual(y.spec.beats.map(\.line.en), ["Little slide down!", "Big slide down...", "Then down low!"])
        expectEqual(y.spec.beats.map(\.stroke), [0, 1, 1])
        expectEqual(y.spec.beats.map(\.seconds), [1.0, 1.0, 0.7])
        expectEqual(y.spec.beats.map(\.until), [nil, NumeralGuidePoint(x: 96, y: 270, pass: 1), nil])
        expectEqual(y.spec.cues.map(\.point), [NumeralGuidePoint(x: 96, y: 270, pass: 1)])
        expectEqual(y.spec.cues.map(\.signAt), [LineMatchPoint(x: 10, y: 310)])
        expectEqual(y.spec.cues.map(\.line.en), ["Keep going, down low!"])
        expectEqual(y.spec.hop?.en, "Now a big slide!")
        expectEqual(y.spec.lastStroke?.en, "Last one: big slide!")
        for guide in [x, y] {
            expectEqual(guide.spec.cues.map(\.sign), [.ahead])
            expectEqual(guide.spec.cues.map(\.stroke), [1])
            expectEqual(guide.spec.hopSide, .right)
            expectEqual(guide.spec.lastStroke?.enSub, "jump up first")
            // The hop bows right, clear of the letter: its control point is right of every centre-line point.
            let maxX = guide.paths.flatMap(\.points).map(\.x).max() ?? 0
            expectTrue(guide.hopControl(from: 0, to: 1).control.x > maxX, "\(guide.glyphKey) hop bows off the letter")
        }
        for guide in [u, v, w, z] {
            expectTrue(guide.spec.hop == nil && guide.spec.hopSide == nil && guide.spec.lastStroke == nil, "one line: \(guide.glyphKey)")
        }
        for guide in [v, w, z] {
            for cue in guide.spec.cues {
                expectEqual(cue.sign, .stop)
                expectEqual(cue.stroke, 0)
            }
            // Beats and STOPs end exactly on corners; the last beat at the end of the line.
            let path = guide.paths[0]
            for cue in guide.cues { expectTrue(path.corners.contains { abs($0 - cue.distance) < 0.5 }, "\(guide.glyphKey) STOP on a corner") }
            for beat in guide.beats.dropLast() {
                expectTrue(path.corners.contains { abs($0 - beat.end) < 0.5 }, "\(guide.glyphKey) beat ends on a corner")
            }
            expectEqual(guide.beats.last?.end ?? 0, path.length, accuracy: 0.01)
        }
        for guide in [u, v, w, x, y, z] { expectEqual(guide.spec.merge.en, "Your turn!") }
        // The ahead signs sit on the crossing (the middle of x's second slide) and where y's big slide meets the end of
        // the little one; the beat before each ends there.
        expectEqual(x.cues[0].distance, x.paths[1].length / 2, accuracy: 0.5)
        expectEqual(x.beats[1].end, x.cues[0].distance, accuracy: 0.01)
        expectTrue(y.paths[1].point(at: y.cues[0].distance).distance(to: y.paths[0].end) <= 0.5, "y meets its little slide")
        expectEqual(y.beats[1].end, y.cues[0].distance, accuracy: 0.01)
        // Guide rules (§4): lines ≤ 28 characters, ASCII, English only, trays ≤ 22; each sign centre 64 glyph units from
        // every centre line and on the writing board.
        for guide in [u, v, w, x, y, z] {
            let lines = guide.spec.beats.map(\.line) + guide.spec.cues.map(\.line) + [guide.spec.merge]
                + [guide.spec.hop, guide.spec.lastStroke].compactMap { $0 }
            for line in lines {
                expectTrue(line.en.count <= 28 && line.en.allSatisfy(\.isASCII) && line.zh.isEmpty && line.zhSub.isEmpty,
                           "\(guide.glyphKey) line \(line.en)")
            }
            expectTrue((guide.spec.lastStroke?.en.count ?? 0) <= 22, "\(guide.glyphKey) tray")
            for cue in guide.cues {
                let nearest = guide.paths.flatMap(\.points).map { $0.distance(to: cue.signPoint) }.min() ?? 0
                expectTrue(nearest >= 63.5, "\(guide.glyphKey) sign clear of the lane (\(nearest))")
                expectTrue((440...840).contains(cue.signPoint.x) && (126...534).contains(cue.signPoint.y), "\(guide.glyphKey) sign on board")
            }
        }
        // The demo never pauses (every cue sits at a beat end, as on the other letters); at each corner the car is on the
        // corner when the next line starts; x and y hop to their second line.
        for guide in [v, w, x, y, z] {
            let demo = TapCountDemoTimeline(guide: guide)
            expectEqual(demo.beatStarts.count, guide.spec.beats.count)
            expectFalse(demo.steps.contains { if case .pause = $0.step { return true } else { return false } }, guide.glyphKey)
        }
        for (guide, next) in [(v, 1), (w, 1), (w, 2), (w, 3), (z, 1), (z, 2)] {
            let demo = TapCountDemoTimeline(guide: guide)
            let corner = guide.paths[0].point(at: guide.paths[0].corners[next - 1])
            expectTrue((demo.pose(at: demo.beatStarts[next])?.point.distance(to: corner) ?? 99) <= 1,
                       "\(guide.glyphKey) demo at corner \(next)")
        }
        expectEqual(TapCountDemoTimeline(guide: v).mergeStart, 2.0, accuracy: 0.001)
        expectEqual(TapCountDemoTimeline(guide: w).mergeStart, 3.5, accuracy: 0.001)
        expectEqual(TapCountDemoTimeline(guide: z).mergeStart, 2.7, accuracy: 0.001)
        for (guide, second) in [(x, 1.6), (y, 1.5)] {
            let demo = TapCountDemoTimeline(guide: guide)
            expectTrue(demo.steps.contains { $0.step == .hop(from: 0, to: 1, beat: 1) }, "\(guide.glyphKey) hops to its second line")
            expectEqual(demo.beatStarts[1], second, accuracy: 0.001)
            expectEqual(demo.mergeStart, 3.2, accuracy: 0.001)
        }
        // A 2 s stall: at a STOP corner the sign shows and the coach says the beat ahead, the ghost running to that beat's
        // end; at x's crossing and y's meeting point the Keep going sign shows and the coach says the last beat.
        let plan = TapCountGuidePlan(level: .standard, learned: false)
        let stalls: [(NumeralGuide, Int, Double, Int, String)] = [
            (v, 0, v.paths[0].corners[0], 0, "Then slide up!"), (w, 0, w.paths[0].corners[0], 0, "Slide up..."),
            (w, 0, w.paths[0].corners[2], 1, "Then up again!"), (z, 0, z.paths[0].corners[0], 0, "Slide down, stop!"),
            (z, 0, z.paths[0].corners[1], 1, "Then across!"), (x, 1, x.cues[0].distance, 0, "Then all the way down!"),
            (y, 1, y.cues[0].distance, 0, "Then down low!")
        ]
        for (guide, stroke, stop, cueIndex, ahead) in stalls {
            let shape = ShapeTraceShape(slot: "letter", kind: .numeral, strokes: guide.paths, colorIndex: 0,
                                        frame: LineMatchRect(x: 545, y: 142, width: 190, height: 380))
            var trace = ShapeTraceBoard(question: ShapeTraceQuestion(itemID: guide.glyphKey, kind: .tapLetterWrite, level: .l2,
                scene: .numeralBoard, shift: 0, big: true, slant: false, shapes: [shape], laneWidth: LatinGlyphs.laneWidth,
                promptKey: "", promptTraditionalChinese: "", promptEnglish: ""))
            var clock = 1.0
            for index in 0...stroke {
                let path = guide.paths[index]
                let target = index == stroke ? stop : path.length + 16
                clock += 0.5
                _ = trace.penDown(at: path.start, now: clock)
                var d = 0.0
                while d < target && trace.strokeIndex == index {
                    d = min(d + 6, target)
                    clock += 0.02
                    _ = trace.penMove(to: path.point(at: min(d, path.length)), now: clock)
                }
                if index < stroke { trace.penUp() }
            }
            expectEqual(trace.strokeIndex, stroke)
            expectTrue(abs(trace.progress - stop) < 0.5, "\(guide.glyphKey) at the sign (\(trace.progress) at \(stop))")
            expectEqual(TapCountGuideCoach.activeCue(guide: guide, trace: trace)?.index, cueIndex, "\(guide.glyphKey) sign shows")
            let held = trace.lastProgressAt ?? clock
            let help = TapCountGuideCoach.help(plan: plan, guide: guide, trace: trace, readyAt: 1, now: held + 2.1)
            if case let .stall(helpStroke, from, to, _) = help {
                expectEqual(helpStroke, stroke)
                expectEqual(from, trace.progress, accuracy: 0.001)
                let end = guide.beats.first { $0.stroke == stroke && $0.end > trace.progress + 10 }?.end ?? -1
                expectEqual(to, end, accuracy: 0.5)
            } else { expectTrue(false, "2 s stall at \(guide.glyphKey)'s sign") }
            let index = guide.beats.firstIndex { $0.stroke == trace.strokeIndex && $0.end > trace.progress + 10 }
            expectEqual(index.map { guide.spec.beats[$0].line.en }, ahead)
        }
    }

    /// The generated `LetterGuideData` is the spec, letter by letter (`scripts/letter_guidance_spec_to_swift.py`): every
    /// supported letter is generated, and the script's LETTERS lists exactly the supported letters.
    func testGeneratedGuideMatchesTheSpec() throws {
        let spec = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: "docs/letter-tap-guidance-spec.json"))) as! [String: Any]
        let letters = spec["letters"] as! [String: [String: Any]]
        func line(_ any: Any?) -> TapCountGuideLine? {
            guard let d = any as? [String: Any] else { return nil }
            return TapCountGuideLine(zh: d["zh"] as? String ?? "", zhSub: d["zhSub"] as? String ?? "",
                                     en: d["en"] as! String, enSub: d["enSub"] as? String ?? "")
        }
        func point(_ any: Any?, pass: Any?) -> NumeralGuidePoint {
            let xy = any as! [Double]
            return NumeralGuidePoint(x: xy[0], y: xy[1], pass: pass as? Int ?? 1)
        }
        for letter in LatinGlyphs.supported {
            guard let entry = letters[String(letter)] else { expectTrue(false, "spec for \(letter)"); continue }
            let beats = (entry["beats"] as! [[String: Any]]).map { b -> NumeralGuideBeatSpec in
                let until = b["until"] as? [String: Any]
                return NumeralGuideBeatSpec(stroke: b["stroke"] as! Int, until: until.map { point($0["point"], pass: $0["pass"]) },
                                            seconds: b["seconds"] as! Double, line: line(b)!)
            }
            let cues = (entry["cues"] as! [[String: Any]]).map { c -> NumeralGuideCueSpec in
                let at = c["signAt"] as! [Double]
                return NumeralGuideCueSpec(stroke: c["stroke"] as! Int, point: point(c["point"], pass: c["pass"]),
                                           sign: NumeralCueSign(rawValue: c["sign"] as! String)!,
                                           signAt: LineMatchPoint(x: at[0], y: at[1]), line: line(c)!)
            }
            let expected = NumeralGuideSpec(numeral: 0, beats: beats, merge: line(entry["merge"])!, cues: cues,
                                            hop: line(entry["hop"]), hopSide: (entry["hopArcSide"] as? String).flatMap(TapCountHopSide.init),
                                            lastStroke: line(entry["lastStroke"]))
            expectTrue(LetterGuideData.letter(letter) == expected, "generated guide for \(letter) is the spec's")
        }
        let script = try String(contentsOfFile: "scripts/letter_guidance_spec_to_swift.py", encoding: .utf8)
        expectTrue(script.contains("LETTERS = \"\(String(LatinGlyphs.supported))\"\n"), "the generator writes every supported letter")
        let data = try String(contentsOfFile: "Sources/VisaCore/LetterGuideData.swift", encoding: .utf8)
        expectTrue(data.hasPrefix("// GENERATED by scripts/letter_guidance_spec_to_swift.py from docs/letter-tap-guidance-spec.json."))
        expectEqual(data.components(separatedBy: "        case \"").count - 1, LatinGlyphs.supported.count)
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
