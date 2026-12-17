import Foundation
import VisaCore

final class LatinGlyphTests {
    private let letters: [Character] = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "q", "r", "s", "t", "u",
                                        "v", "w", "x", "y", "z"]

    func testCatalogPathsAndStarts() {
        let starts: [Character: [(Double, Double)]] = [
            "a": [(142, 152)], "b": [(44, 30)], "c": [(146, 154)],
            "d": [(142, 152)], "e": [(42, 202)], "f": [(150, 52), (40, 130)],
            "g": [(142, 152)], "h": [(44, 30)], "i": [(96, 130), (96, 83)], "j": [(120, 130), (120, 83)],
            "k": [(44, 30), (146, 130)], "l": [(96, 30)], "m": [(26, 130)], "n": [(44, 130)],
            "o": [(96, 130)], "p": [(44, 130)], "q": [(142, 152)], "r": [(54, 130)], "s": [(144, 152)],
            "t": [(96, 50), (50, 130)], "u": [(44, 130)], "v": [(40, 130)], "w": [(26, 130)], "x": [(44, 130), (148, 130)],
            "y": [(40, 130), (152, 130)], "z": [(44, 130)]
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
        // G5: v, w, x, y and z have paths, so every lowercase letter has a glyph (a–t and u before).
        expectEqual(String(LatinGlyphs.supported), "abcdefghijklmnopqrstuvwxyz")
        expectEqual(letters, LatinGlyphs.supported)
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
        // G3: n turns back at the bottom like h; m turns back at the bottom of its first two sticks.
        // G4: p turns back on the descender line, q on the middle line (as g), r at the bottom (as n).
        let cusps: [Character: [(Double, Double)]] = ["a": [(148, 130)], "b": [(44, 270)],
                                                     "d": [(148, 30)], "g": [(148, 130)],
                                                     "h": [(44, 270)], "u": [(148, 130)],
                                                     "m": [(26, 270), (96, 270)], "n": [(44, 270)],
                                                     "p": [(44, 350)], "q": [(148, 130)], "r": [(54, 270)]]
        for letter in letters {
            let paths = LatinGlyphs.paths(letter, offset: LineMatchPoint(x: 0, y: 0), scale: 1)
            let allCusps = paths.flatMap(\.cusps)
            if let targets = cusps[letter] {
                expectEqual(allCusps.count, targets.count, "cusps for \(letter)")
                let path = paths.first { !$0.cusps.isEmpty }!
                expectEqual(path.cusps.count, targets.count, "one stroke turns back for \(letter)")
                for (cusp, target) in zip(path.cusps, targets) {
                    let point = path.point(at: cusp)
                    expectEqual(point.x, target.0, accuracy: 0.5)
                    expectEqual(point.y, target.1, accuracy: 0.5)
                    expectTrue(cusp > 0 && cusp < path.length)
                }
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
        // G3 (design §8.2): l = one stick from the top; n = down, back up, over the hill and down (h's hill on a stick
        // from the middle line); m = the same with two narrower hills, turning back at the bottom of each first stick.
        // k and o keep their authored paths.
        expectEqual(LatinGlyphs.strokes("l"), [LatinStroke("M96 30 L96 270")])
        expectEqual(LatinGlyphs.strokes("n"), [
            LatinStroke("M44 130 L44 270 L44 186 C54 150 76 130 104 130 C134 130 148 150 148 180 L148 270",
                        cusps: [LineMatchPoint(x: 44, y: 270)])
        ])
        expectEqual(LatinGlyphs.strokes("n")[0].svg.replacingOccurrences(of: "M44 130 ", with: "M44 30 "),
                    LatinGlyphs.strokes("h")[0].svg, "n is h from the middle line")
        expectEqual(LatinGlyphs.strokes("m"), [
            LatinStroke("M26 130 L26 270 L26 186 C33 150 48 130 66 130 C87 130 96 150 96 180 L96 270 L96 186 C103 150 118 130 136 130 C157 130 166 150 166 180 L166 270",
                        cusps: [LineMatchPoint(x: 26, y: 270), LineMatchPoint(x: 96, y: 270)])
        ])
        expectEqual(LatinGlyphs.strokes("k"), [
            LatinStroke("M44 30 L44 270"),
            LatinStroke("M146 130 L52 208 L150 270", corners: [LineMatchPoint(x: 52, y: 208)])
        ])
        expectEqual(LatinGlyphs.strokes("o"), [
            LatinStroke("M96 130 C62 130 40 162 40 200 C40 240 62 270 96 270 C130 270 152 240 152 200 C152 162 130 130 96 130",
                        closed: true)
        ])
        // m is centred like the other letters and its lane ink (46 wide) stays inside the 190-wide box.
        let m = LatinGlyphs.paths("m", offset: LineMatchPoint(x: 0, y: 0), scale: 1)[0]
        let xs = m.points.map(\.x)
        expectEqual((xs.min()! + xs.max()!) / 2, 96, accuracy: 0.01)
        expectTrue(xs.min()! - LatinGlyphs.laneInkWidth / 2 >= 0 && xs.max()! + LatinGlyphs.laneInkWidth / 2 <= LatinGlyphs.boxSize.width)
        expectEqual(m.points.map(\.y).min()!, 130, accuracy: 0.5) // both hills reach the middle line
        for letter in [Character("l"), "m", "n"] {
            expectTrue(StrokeGlyph.latin(letter)?.alternates.isEmpty == true, "LWT only for \(letter)")
        }
        // The stroke-order glyph turns at each turn-back (the adapter lists a cusp as a corner and a cusp, as on h).
        for (letter, count) in [(Character("l"), 0), ("m", 2), ("n", 1)] {
            let turns = StrokeGlyph.latin(letter)?.strokes.first?.turns ?? [-1]
            expectEqual(Set(turns).count, count, "turns for \(letter)")
            expectEqual(Set(turns), Set(LatinGlyphs.paths(letter, offset: LineMatchPoint(x: 0, y: 0), scale: 1)[0].cusps))
        }
        expectEqual(StrokeGlyph.latin("n")?.strokes.first?.turns.count, StrokeGlyph.latin("h")?.strokes.first?.turns.count)
        // G4 (design §8.2): p = b's tummy on a stick that dives from the middle line to the descender line and turns
        // back there; q = g's magic c and middle-line turn-back, then down to the descender line and a small hook the
        // other way; r = n's hill curve on a stick, stopping just over the top (a little hill); s = round like a c, slide
        // across, round the other way; t = a stick from a little below the top, then f's crossbar on the middle line.
        expectEqual(LatinGlyphs.strokes("p"), [
            LatinStroke("M44 130 L44 350 L44 186 C52 150 74 130 104 130 C138 130 160 162 160 200 C160 240 136 270 104 270 C80 270 58 260 46 244",
                        cusps: [LineMatchPoint(x: 44, y: 350)])
        ])
        expectEqual(LatinGlyphs.strokes("p")[0].svg.replacingOccurrences(of: "M44 130 L44 350 ", with: "M44 30 L44 270 "),
                    LatinGlyphs.strokes("b")[0].svg, "p is b's tummy on a stick from the middle line to the descender line")
        expectEqual(LatinGlyphs.strokes("q"), [
            LatinStroke("M142 152 C132 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C122 270 140 252 146 226 L148 130 L148 310 C148 336 154 350 166 350",
                        cusps: [LineMatchPoint(x: 148, y: 130)])
        ])
        let gToTurnBack = "M142 152 C132 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C122 270 140 252 146 226 L148 130 "
        expectTrue(LatinGlyphs.strokes("g")[0].svg.hasPrefix(gToTurnBack) && LatinGlyphs.strokes("q")[0].svg.hasPrefix(gToTurnBack),
                   "q is g's magic c and turn-back")
        expectEqual(LatinGlyphs.strokes("q")[0].cusps, LatinGlyphs.strokes("g")[0].cusps)
        let qPath = LatinGlyphs.paths("q", offset: LineMatchPoint(x: 0, y: 0), scale: 1)[0]
        let gPath = LatinGlyphs.paths("g", offset: LineMatchPoint(x: 0, y: 0), scale: 1)[0]
        expectTrue(qPath.end.x > 148 && gPath.end.x < 148, "q's tail hooks the other way from g's")
        expectEqual(qPath.end.y, 350, accuracy: 0.01)
        expectEqual(LatinGlyphs.strokes("r"), [
            LatinStroke("M54 130 L54 270 L54 186 C64 150 86 130 114 130 C124 130 132 134 138 140",
                        cusps: [LineMatchPoint(x: 54, y: 270)])
        ])
        expectTrue(LatinGlyphs.strokes("n")[0].svg.contains("L44 186 C54 150 76 130 104 130 ")
                   && LatinGlyphs.strokes("r")[0].svg.contains("L54 186 C64 150 86 130 114 130 "),
                   "r rises on n's hill curve, 10 units along")
        expectEqual(LatinGlyphs.strokes("s"), [
            LatinStroke("M144 152 C133 137 116 130 96 130 C70 130 52 144 52 166 C52 188 76 194 96 200 C116 206 140 212 140 234 C140 256 122 270 96 270 C76 270 59 263 48 248")
        ])
        expectEqual(LatinGlyphs.strokes("t"), [LatinStroke("M96 50 L96 270"), LatinStroke("M50 130 L142 130")])
        let t = LatinGlyphs.paths("t", offset: LineMatchPoint(x: 0, y: 0), scale: 1)
        let f = LatinGlyphs.paths("f", offset: LineMatchPoint(x: 0, y: 0), scale: 1)
        expectEqual(t[1].length, f[1].length, accuracy: 0.01) // f's crossbar,
        expectEqual(t[1].start.y, 130, accuracy: 0.01) // on the middle line,
        expectEqual((t[1].start.x + t[1].end.x) / 2, t[0].start.x, accuracy: 0.01) // centred on the stick
        expectTrue(t[0].start.y > 30 && t[0].start.y < 130, "t starts a little below the top")
        // s turns the other way: half a turn about its centre (96, 200) maps the line onto itself.
        let s = LatinGlyphs.paths("s", offset: LineMatchPoint(x: 0, y: 0), scale: 1)[0]
        for point in s.points {
            let turned = LineMatchPoint(x: 192 - point.x, y: 400 - point.y)
            expectTrue(s.points.contains { $0.distance(to: turned) <= TracePath.sampleSpacing }, "s half-turn at \(point)")
        }
        // r, s and t are centred on 96 like the other letters; all five keep their lane ink (46 wide) inside the box, and
        // only p and q go down to the descender line.
        for letter in [Character("p"), "q", "r", "s", "t"] {
            let points = LatinGlyphs.paths(letter, offset: LineMatchPoint(x: 0, y: 0), scale: 1).flatMap(\.points)
            let xs = points.map(\.x), ys = points.map(\.y)
            if "rst".contains(letter) { expectEqual((xs.min()! + xs.max()!) / 2, 96, accuracy: 0.01) }
            expectTrue(xs.min()! - LatinGlyphs.laneInkWidth / 2 >= 0 && xs.max()! + LatinGlyphs.laneInkWidth / 2 <= LatinGlyphs.boxSize.width
                       && ys.max()! + LatinGlyphs.laneInkWidth / 2 <= LatinGlyphs.boxSize.height, "\(letter) ink inside the box")
            expectEqual(ys.max()!, "pq".contains(letter) ? 350 : 270, accuracy: 0.5)
            expectTrue(StrokeGlyph.latin(letter)?.alternates.isEmpty == true, "LWT only for \(letter)")
        }
        // The stroke-order glyph turns at each turn-back (p, q, r) and nowhere on s or t.
        for (letter, count) in [(Character("p"), 1), ("q", 1), ("r", 1), ("s", 0)] {
            let turns = StrokeGlyph.latin(letter)?.strokes.first?.turns ?? [-1]
            expectEqual(Set(turns).count, count, "turns for \(letter)")
            expectEqual(Set(turns), Set(LatinGlyphs.paths(letter, offset: LineMatchPoint(x: 0, y: 0), scale: 1)[0].cusps))
        }
        expectEqual(StrokeGlyph.latin("t")?.strokes.map(\.turns), [[], []])
        // G5 (design §8.2): v slides down to a corner on the bottom line and up again; w is two v's (down, up to the middle
        // line, down, up) with a corner at each turn; x is two slides that cross in the middle, top left to bottom right,
        // then top right to bottom left; y is a little slide to the bottom line, then a big slide from the other side
        // through where it ended, down to the descender line; z is across, slide down, across, with a corner at each turn.
        // u keeps the line it already had.
        let origin = LineMatchPoint(x: 0, y: 0)
        expectEqual(LatinGlyphs.strokes("u"), [
            LatinStroke("M44 130 L44 216 C44 250 66 270 96 270 C126 270 148 250 148 216 L148 130 L148 270",
                        cusps: [LineMatchPoint(x: 148, y: 130)])
        ])
        expectEqual(LatinGlyphs.strokes("v"), [LatinStroke("M40 130 L96 270 L152 130", corners: [LineMatchPoint(x: 96, y: 270)])])
        expectEqual(LatinGlyphs.strokes("w"), [
            LatinStroke("M26 130 L61 270 L96 130 L131 270 L166 130",
                        corners: [LineMatchPoint(x: 61, y: 270), LineMatchPoint(x: 96, y: 130), LineMatchPoint(x: 131, y: 270)])
        ])
        expectEqual(LatinGlyphs.strokes("x"), [LatinStroke("M44 130 L148 270"), LatinStroke("M148 130 L44 270")])
        expectEqual(LatinGlyphs.strokes("y"), [LatinStroke("M40 130 L96 270"), LatinStroke("M152 130 L64 350")])
        expectEqual(LatinGlyphs.strokes("z"), [
            LatinStroke("M44 130 L148 130 L44 270 L148 270", corners: [LineMatchPoint(x: 148, y: 130), LineMatchPoint(x: 44, y: 270)])
        ])
        // Every named corner is a real join, where the car stops and the stroke-order glyph turns; none is a turn-back.
        let corners: [(Character, [(Double, Double)])] = [("v", [(96, 270)]), ("w", [(61, 270), (96, 130), (131, 270)]),
                                                          ("z", [(148, 130), (44, 270)])]
        for (letter, targets) in corners {
            let path = LatinGlyphs.paths(letter, offset: origin, scale: 1)[0]
            expectEqual(path.corners.count, targets.count, "corners for \(letter)")
            expectTrue(path.cusps.isEmpty, "no turn-back on \(letter)")
            for (corner, target) in zip(path.corners, targets) {
                expectEqual(path.point(at: corner).x, target.0, accuracy: 0.01)
                expectEqual(path.point(at: corner).y, target.1, accuracy: 0.01)
            }
            expectEqual(StrokeGlyph.latin(letter)?.strokes.first?.turns ?? [], path.corners, "turns for \(letter)")
        }
        // v and w are the same mirrored about the middle (x 96), x's second slide is its first mirrored, and z is
        // unchanged by a half turn about (96, 200).
        func onLine(_ point: LineMatchPoint, _ paths: [TracePath]) -> Bool {
            paths.contains { path in path.points.contains { $0.distance(to: point) <= TracePath.sampleSpacing } }
        }
        for letter in [Character("v"), "w"] {
            let paths = LatinGlyphs.paths(letter, offset: origin, scale: 1)
            for point in paths[0].points {
                expectTrue(onLine(LineMatchPoint(x: 192 - point.x, y: point.y), paths), "\(letter) mirrored at \(point)")
            }
        }
        let x = LatinGlyphs.paths("x", offset: origin, scale: 1)
        for point in x[0].points {
            expectTrue(onLine(LineMatchPoint(x: 192 - point.x, y: point.y), [x[1]]), "x's slides mirror at \(point)")
        }
        let z = LatinGlyphs.paths("z", offset: origin, scale: 1)
        for point in z[0].points {
            expectTrue(onLine(LineMatchPoint(x: 192 - point.x, y: 400 - point.y), z), "z half-turn at \(point)")
        }
        // x's slides cross at the middle of both, (96, 200); y's big slide runs through the end of the little one, on the
        // bottom line, and goes on to the descender line.
        expectEqual(x[0].length, x[1].length, accuracy: 0.01)
        for path in x {
            expectEqual(path.point(at: path.length / 2).x, 96, accuracy: 0.01)
            expectEqual(path.point(at: path.length / 2).y, 200, accuracy: 0.01)
        }
        let y = LatinGlyphs.paths("y", offset: origin, scale: 1)
        expectEqual(y[0].end, LineMatchPoint(x: 96, y: 270))
        expectEqual(y[1].point(at: y[1].length * 140 / 220).x, 96, accuracy: 0.01)
        expectEqual(y[1].point(at: y[1].length * 140 / 220).y, 270, accuracy: 0.01)
        expectEqual(y[1].end, LineMatchPoint(x: 64, y: 350))
        // All five start on the middle line, are centred on 96 like the other letters and keep their lane ink (46 wide)
        // inside the box; only y goes down to the descender line. No ball-stick form (the guide pack is LWT-only, §10).
        for letter in [Character("v"), "w", "x", "y", "z"] {
            let points = LatinGlyphs.paths(letter, offset: origin, scale: 1).flatMap(\.points)
            let xs = points.map(\.x), ys = points.map(\.y)
            expectEqual((xs.min()! + xs.max()!) / 2, 96, accuracy: 0.01)
            expectTrue(xs.min()! - LatinGlyphs.laneInkWidth / 2 >= 0 && xs.max()! + LatinGlyphs.laneInkWidth / 2 <= LatinGlyphs.boxSize.width
                       && ys.max()! + LatinGlyphs.laneInkWidth / 2 <= LatinGlyphs.boxSize.height, "\(letter) ink inside the box")
            expectEqual(ys.min()!, 130, accuracy: 0.01)
            expectEqual(ys.max()!, letter == "y" ? 350 : 270, accuracy: 0.01)
            expectTrue(StrokeGlyph.latin(letter)?.alternates.isEmpty == true, "LWT only for \(letter)")
            expectTrue(LatinGlyphs.ballStickStrokes(letter).isEmpty, "no ball-stick path for \(letter)")
        }
        expectEqual(StrokeGlyph.latin("x")?.strokes.map(\.turns), [[], []])
        expectEqual(StrokeGlyph.latin("y")?.strokes.map(\.turns), [[], []])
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

    /// G3: k, l, m, n and o each play a real 搵完寫 round from the bundled bank: two pictured words, both cards found,
    /// then the letter written along its centre line on the write board, with no miss and never off the road. At each
    /// turn-back of n and m the car turns back up the stick; a pen sliding on along the bottom towards the next stick is
    /// off the road and never moves the car on (no shortcut past the hill), and back on the stick it carries on.
    func testKLMNOFindAndWriteRounds() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        func deal(_ letter: String, _ seed: String) -> TapLetterDeal? {
            guard let deal = TapLetterGenerator.make(seed: seed, n: 1, settings: TapLetterSettings(thisWeek: [letter]),
                                                     progress: LetterProgress(), decks: LetterWordDecks(), bank: bank, now: Date()),
                  deal.target == letter else { return nil }
            return deal
        }
        for letter in ["k", "l", "m", "n", "o"] {
            guard let deal = deal(letter, "g3-\(letter)") else { expectTrue(false, "\(letter) deal"); continue }
            expectEqual(deal.words.count, 2)
            expectTrue(deal.words.allSatisfy { LetterWordArtCatalog.contains($0.imageID) }, "\(letter) words are pictured")
            var round = TapLetterWriteRound(deal: deal)
            expectEqual(round.tap(deal.board.targetCards[0], at: 1), .found)
            expectEqual(round.tap(deal.board.targetCards[1], at: 2), .allFound)
            round.beginWriting(demo: false)
            let strokes = round.trace.shapes[0].strokes
            expectEqual(strokes.count, LatinGlyphs.strokes(Character(letter)).count, "\(letter) strokes")
            var clock = 10.0
            for index in strokes.indices {
                let path = strokes[index]
                var trace = round.trace
                clock += 1
                expectEqual(trace.penDown(at: path.start, now: clock), .grabbed(shape: 0, stroke: index), "\(letter) stroke \(index)")
                round.acceptTrace(trace)
                var distance = 0.0
                while distance <= path.length + 16 && round.trace.strokeIndex == index && !round.canStamp {
                    trace = round.trace
                    clock += 0.02
                    _ = trace.penMove(to: path.point(at: min(distance, path.length)), now: clock)
                    round.acceptTrace(trace)
                    distance += 6
                }
                trace = round.trace
                trace.penUp()
                round.acceptTrace(trace)
            }
            expectTrue(round.canStamp, "\(letter) written")
            expectEqual(round.phase, .done)
            expectEqual(round.board.misses, 0)
            expectEqual(round.trace.offPathCount, 0, "\(letter) stays on the road")
        }
        for (letter, turnBacks) in [("n", 1), ("m", 2)] {
            guard let deal = deal(letter, "g3-turn-\(letter)") else { expectTrue(false, "\(letter) deal"); continue }
            var round = TapLetterWriteRound(deal: deal)
            _ = round.tap(deal.board.targetCards[0], at: 1)
            _ = round.tap(deal.board.targetCards[1], at: 2)
            round.beginWriting(demo: false)
            var trace = round.trace
            let path = trace.shapes[0].strokes[0]
            expectEqual(path.cusps.count, turnBacks, "\(letter) turn-backs")
            expectEqual(trace.corridorHalfWidth, 27, accuracy: 0.001)
            var clock = 20.0
            _ = trace.penDown(at: path.start, now: clock)
            var d = 0.0
            for cusp in path.cusps {
                while d < cusp {
                    d = min(d + 6, cusp)
                    clock += 0.02
                    _ = trace.penMove(to: path.point(at: d), now: clock)
                }
                // The car turns back once the pen is within half the corridor of the tip (the engine's turn-back reach,
                // as on h), so with the pen at the bottom it may already be a little way back up the stick.
                expectTrue(trace.progress >= cusp - 0.5 && trace.progress <= cusp + trace.corridorHalfWidth,
                           "\(letter): the car turns back at the bottom (\(trace.progress) at \(cusp))")
                let turned = trace.progress
                let bottom = path.point(at: cusp)
                expectEqual(bottom.y, 142 + 270, accuracy: 0.5)
                var moves: [ShapeTraceMove] = []
                for dx in stride(from: 6.0, through: 66.0, by: 6) {
                    clock += 0.02
                    moves.append(trace.penMove(to: LineMatchPoint(x: bottom.x + dx, y: bottom.y), now: clock))
                }
                expectTrue(trace.progress <= turned + 0.5, "\(letter): no shortcut along the bottom (\(trace.progress) at \(cusp))")
                expectTrue(moves.contains(.away), "\(letter): the bottom past the lane is off the road")
                clock += 0.02
                _ = trace.penMove(to: bottom, now: clock)
            }
            while d < path.length && !trace.isComplete {
                d = min(d + 6, path.length)
                clock += 0.02
                _ = trace.penMove(to: path.point(at: d), now: clock)
            }
            expectTrue(trace.isComplete, "\(letter) written after the slides")
        }
    }

    /// G4: p, q, r, s and t each play a real 搵完寫 round from the bundled bank, as k–o do: two pictured words, both cards
    /// found, then the letter written along its centre line on the write board, with no miss and never off the road. At
    /// p's turn-back on the descender line and r's at the bottom the car turns back up the stick, and a pen sliding on
    /// along that line never moves it on; at q's middle-line turn-back (as on g) a pen that overshoots up never moves it
    /// on. Back on the turn-back, each carries on.
    func testPQRSTFindAndWriteRounds() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        func deal(_ letter: String, _ seed: String) -> TapLetterDeal? {
            guard let deal = TapLetterGenerator.make(seed: seed, n: 1, settings: TapLetterSettings(thisWeek: [letter]),
                                                     progress: LetterProgress(), decks: LetterWordDecks(), bank: bank, now: Date()),
                  deal.target == letter else { return nil }
            return deal
        }
        for letter in ["p", "q", "r", "s", "t"] {
            guard let deal = deal(letter, "g4-\(letter)") else { expectTrue(false, "\(letter) deal"); continue }
            expectEqual(deal.words.count, 2)
            expectTrue(deal.words.allSatisfy { LetterWordArtCatalog.contains($0.imageID) }, "\(letter) words are pictured")
            var round = TapLetterWriteRound(deal: deal)
            expectEqual(round.tap(deal.board.targetCards[0], at: 1), .found)
            expectEqual(round.tap(deal.board.targetCards[1], at: 2), .allFound)
            round.beginWriting(demo: false)
            let strokes = round.trace.shapes[0].strokes
            expectEqual(strokes.count, LatinGlyphs.strokes(Character(letter)).count, "\(letter) strokes")
            var clock = 10.0
            for index in strokes.indices {
                let path = strokes[index]
                var trace = round.trace
                clock += 1
                expectEqual(trace.penDown(at: path.start, now: clock), .grabbed(shape: 0, stroke: index), "\(letter) stroke \(index)")
                round.acceptTrace(trace)
                var distance = 0.0
                while distance <= path.length + 16 && round.trace.strokeIndex == index && !round.canStamp {
                    trace = round.trace
                    clock += 0.02
                    _ = trace.penMove(to: path.point(at: min(distance, path.length)), now: clock)
                    round.acceptTrace(trace)
                    distance += 6
                }
                trace = round.trace
                trace.penUp()
                round.acceptTrace(trace)
            }
            expectTrue(round.canStamp, "\(letter) written")
            expectEqual(round.phase, .done)
            expectEqual(round.board.misses, 0)
            expectEqual(round.trace.offPathCount, 0, "\(letter) stays on the road")
        }
        // (letter, one step of the slide from the turn-back, the house line the turn-back is on)
        for (letter, dx, dy, line) in [("p", 6.0, 0.0, 350.0), ("r", 6.0, 0.0, 270.0), ("q", 0.0, -6.0, 130.0)] {
            guard let deal = deal(letter, "g4-turn-\(letter)") else { expectTrue(false, "\(letter) deal"); continue }
            var round = TapLetterWriteRound(deal: deal)
            _ = round.tap(deal.board.targetCards[0], at: 1)
            _ = round.tap(deal.board.targetCards[1], at: 2)
            round.beginWriting(demo: false)
            var trace = round.trace
            let path = trace.shapes[0].strokes[0]
            expectEqual(path.cusps.count, 1, "\(letter) turn-back")
            expectEqual(trace.corridorHalfWidth, 27, accuracy: 0.001)
            let cusp = path.cusps[0]
            var clock = 20.0
            _ = trace.penDown(at: path.start, now: clock)
            var d = 0.0
            while d < cusp {
                d = min(d + 6, cusp)
                clock += 0.02
                _ = trace.penMove(to: path.point(at: d), now: clock)
            }
            // Within half the corridor of the tip the car has turned back (the engine's turn-back reach, as on h and n).
            expectTrue(trace.progress >= cusp - 0.5 && trace.progress <= cusp + trace.corridorHalfWidth,
                       "\(letter): the car turns back (\(trace.progress) at \(cusp))")
            let turned = trace.progress
            let tip = path.point(at: cusp)
            expectEqual(tip.y, 142 + line, accuracy: 0.5)
            var moves: [ShapeTraceMove] = []
            for step in 1...11 {
                clock += 0.02
                moves.append(trace.penMove(to: LineMatchPoint(x: tip.x + dx * Double(step), y: tip.y + dy * Double(step)), now: clock))
            }
            expectTrue(trace.progress <= turned + 0.5, "\(letter): no shortcut past the turn-back (\(trace.progress) at \(cusp))")
            expectTrue(moves.contains(.away), "\(letter): past the lane is off the road")
            clock += 0.02
            _ = trace.penMove(to: tip, now: clock)
            while d < path.length && !trace.isComplete {
                d = min(d + 6, path.length)
                clock += 0.02
                _ = trace.penMove(to: path.point(at: d), now: clock)
            }
            expectTrue(trace.isComplete, "\(letter) written after the slide")
        }
    }

    /// G5: u, v, w, x, y and z each play a real 搵完寫 round from the bundled bank, as a–t do: two pictured words, both
    /// cards found, then the letter written along its centre line on the write board, with no miss and never off the
    /// road (x and y lift and start their second line, which crosses or meets the first). At v's, w's and z's corners the
    /// car stops: a pen that runs on in the old direction is one corner overshoot (a tag, never a miss) and never moves it
    /// on, and back at the corner it turns and carries on. At u's middle-line turn-back (as on a) a pen that overshoots up
    /// never moves the car on.
    func testUVWXYZFindAndWriteRounds() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        func deal(_ letter: String, _ seed: String) -> TapLetterDeal? {
            guard let deal = TapLetterGenerator.make(seed: seed, n: 1, settings: TapLetterSettings(thisWeek: [letter]),
                                                     progress: LetterProgress(), decks: LetterWordDecks(), bank: bank, now: Date()),
                  deal.target == letter else { return nil }
            return deal
        }
        for letter in ["u", "v", "w", "x", "y", "z"] {
            guard let deal = deal(letter, "g5-\(letter)") else { expectTrue(false, "\(letter) deal"); continue }
            expectEqual(deal.words.count, 2)
            expectTrue(deal.words.allSatisfy { LetterWordArtCatalog.contains($0.imageID) }, "\(letter) words are pictured")
            var round = TapLetterWriteRound(deal: deal)
            expectEqual(round.tap(deal.board.targetCards[0], at: 1), .found)
            expectEqual(round.tap(deal.board.targetCards[1], at: 2), .allFound)
            round.beginWriting(demo: false)
            let strokes = round.trace.shapes[0].strokes
            expectEqual(strokes.count, LatinGlyphs.strokes(Character(letter)).count, "\(letter) strokes")
            var clock = 10.0
            for index in strokes.indices {
                let path = strokes[index]
                var trace = round.trace
                clock += 1
                expectEqual(trace.penDown(at: path.start, now: clock), .grabbed(shape: 0, stroke: index), "\(letter) stroke \(index)")
                round.acceptTrace(trace)
                var distance = 0.0
                while distance <= path.length + 16 && round.trace.strokeIndex == index && !round.canStamp {
                    trace = round.trace
                    clock += 0.02
                    _ = trace.penMove(to: path.point(at: min(distance, path.length)), now: clock)
                    round.acceptTrace(trace)
                    distance += 6
                }
                trace = round.trace
                trace.penUp()
                round.acceptTrace(trace)
            }
            expectTrue(round.canStamp, "\(letter) written")
            expectEqual(round.phase, .done)
            expectEqual(round.board.misses, 0)
            expectEqual(round.trace.offPathCount, 0, "\(letter) stays on the road")
            expectEqual(round.trace.cornerOvershoots, 0, "\(letter) never overshoots on its centre line")
        }
        // (letter, how many corners the pen runs on past)
        for (letter, overshot) in [("v", 1), ("w", 3), ("z", 2)] {
            guard let deal = deal(letter, "g5-corner-\(letter)") else { expectTrue(false, "\(letter) deal"); continue }
            var round = TapLetterWriteRound(deal: deal)
            _ = round.tap(deal.board.targetCards[0], at: 1)
            _ = round.tap(deal.board.targetCards[1], at: 2)
            round.beginWriting(demo: false)
            var trace = round.trace
            let path = trace.shapes[0].strokes[0]
            expectEqual(path.corners.count, overshot, "\(letter) corners")
            expectEqual(trace.corridorHalfWidth, 27, accuracy: 0.001)
            var clock = 20.0
            _ = trace.penDown(at: path.start, now: clock)
            var d = 0.0
            for (index, corner) in path.corners.enumerated() {
                while d < corner {
                    d = min(d + 6, corner)
                    clock += 0.02
                    _ = trace.penMove(to: path.point(at: d), now: clock)
                }
                // Within 0.5 u of a corner the car is at it (the engine's corner reach), so it may stop just short.
                expectTrue(abs(trace.progress - corner) < 0.5, "\(letter): the car waits at corner \(index) (\(trace.progress))")
                // Run on 36 u in the old direction: tagged once (past 24 u), then off the road, never moved on.
                let tip = path.point(at: corner)
                let heading = path.incomingDirection(at: corner)
                var moves: [ShapeTraceMove] = []
                for step in 1...6 {
                    clock += 0.02
                    let run = 6 * Double(step)
                    moves.append(trace.penMove(to: LineMatchPoint(x: tip.x + heading.dx * run, y: tip.y + heading.dy * run), now: clock))
                }
                expectEqual(moves.filter { $0 == .cornerOvershoot }.count, 1, "\(letter): one overshoot tag at corner \(index)")
                expectTrue(abs(trace.progress - corner) < 0.5, "\(letter): no shortcut past corner \(index) (\(trace.progress))")
                clock += 0.02
                _ = trace.penMove(to: tip, now: clock)
            }
            while d < path.length && !trace.isComplete {
                d = min(d + 6, path.length)
                clock += 0.02
                _ = trace.penMove(to: path.point(at: d), now: clock)
            }
            expectTrue(trace.isComplete, "\(letter) written after the overshoots")
            expectEqual(trace.cornerOvershoots, overshot)
            expectEqual(trace.offPathCount, 0, "\(letter): an overshoot is not off the road")
        }
        guard let uDeal = deal("u", "g5-turn-u") else { expectTrue(false, "u deal"); return }
        var round = TapLetterWriteRound(deal: uDeal)
        _ = round.tap(uDeal.board.targetCards[0], at: 1)
        _ = round.tap(uDeal.board.targetCards[1], at: 2)
        round.beginWriting(demo: false)
        var trace = round.trace
        let path = trace.shapes[0].strokes[0]
        expectEqual(path.cusps.count, 1, "u turn-back")
        let cusp = path.cusps[0]
        var clock = 20.0
        _ = trace.penDown(at: path.start, now: clock)
        var d = 0.0
        while d < cusp {
            d = min(d + 6, cusp)
            clock += 0.02
            _ = trace.penMove(to: path.point(at: d), now: clock)
        }
        expectTrue(trace.progress >= cusp - 0.5 && trace.progress <= cusp + trace.corridorHalfWidth,
                   "u: the car turns back (\(trace.progress) at \(cusp))")
        let turned = trace.progress
        let tip = path.point(at: cusp)
        expectEqual(tip.y, 142 + 130, accuracy: 0.5)
        var moves: [ShapeTraceMove] = []
        for step in 1...11 {
            clock += 0.02
            moves.append(trace.penMove(to: LineMatchPoint(x: tip.x, y: tip.y - 6 * Double(step)), now: clock))
        }
        expectTrue(trace.progress <= turned + 0.5, "u: no shortcut past the turn-back (\(trace.progress) at \(cusp))")
        expectTrue(moves.contains(.away), "u: past the lane is off the road")
        clock += 0.02
        _ = trace.penMove(to: tip, now: clock)
        while d < path.length && !trace.isComplete {
            d = min(d + 6, path.length)
            clock += 0.02
            _ = trace.penMove(to: path.point(at: d), now: clock)
        }
        expectTrue(trace.isComplete, "u written after the overshoot")
    }
}
