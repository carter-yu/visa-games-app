import Foundation

/// A centre-line stroke in the four-line house (top 30, midline 130, baseline 270, descender 350).
public struct LatinStroke: Sendable, Equatable {
    public let svg: String
    public let corners: [LineMatchPoint]
    public let cusps: [LineMatchPoint]
    public let closed: Bool
    /// The dot of i or j (Letters F2): tapped, never traced (`TracePath.isDot`).
    public let isDot: Bool

    public init(_ svg: String, corners: [LineMatchPoint] = [], cusps: [LineMatchPoint] = [], closed: Bool = false,
                isDot: Bool = false) {
        self.svg = svg
        self.corners = corners
        self.cusps = cusps
        self.closed = closed
        self.isDot = isDot
    }

    /// The dot of i or j centred on (x, y): a 2-unit tick down through the point, so round caps draw a dot, every
    /// stroke timeline has a stroke to write, and the trace board takes it with one tap (Carter, 2026-11-03).
    public static func dot(_ x: Int, _ y: Int) -> LatinStroke {
        LatinStroke("M\(x) \(y - 1) L\(x) \(y + 1)", isDot: true)
    }
}

/// Authored Latin centre lines from letter-tap design section 8.2.
public enum LatinGlyphs {
    public static let boxSize = (width: 190.0, height: 380.0)
    public static let laneWidth: Double = 36
    public static let laneInkWidth: Double = 46
    public static let supported: [Character] = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m", "n", "o", "p", "q", "r", "s", "t", "u", "v", "w", "x", "y", "z"]

    /// True when `letter` (one character) has authored centre lines. Parent screens use this
    /// to show a rounded-font placeholder for the other letters (build 80); child rendering
    /// and readiness never consult it.
    public static func hasPaths(_ letter: String) -> Bool {
        letter.count == 1 && letter.first.map { supported.contains($0) } == true
    }

    private static func p(_ x: Double, _ y: Double) -> LineMatchPoint { LineMatchPoint(x: x, y: y) }

    /// Learning Without Tears default order. Unsupported characters have no strokes.
    public static func strokes(_ letter: Character) -> [LatinStroke] {
        switch letter {
        case "a": return [LatinStroke("M142 152 C132 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C122 270 140 252 146 226 L148 130 L148 270", cusps: [p(148, 130)])]
        case "b": return [LatinStroke("M44 30 L44 270 L44 186 C52 150 74 130 104 130 C138 130 160 162 160 200 C160 240 136 270 104 270 C80 270 58 260 46 244", cusps: [p(44, 270)])]
        case "c": return [LatinStroke("M146 154 C134 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C118 270 136 260 148 242")]
        case "d": return [LatinStroke("M142 152 C132 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C122 270 140 252 146 226 L148 30 L148 270", cusps: [p(148, 30)])]
        case "e": return [LatinStroke("M42 202 L154 202 C154 160 130 130 96 130 C62 130 40 162 40 202 C40 242 66 270 98 270 C122 270 140 260 152 244")]
        case "f": return [LatinStroke("M150 52 C140 36 124 30 108 30 C84 30 72 48 72 74 L72 270"), LatinStroke("M40 130 L132 130")]
        case "g": return [LatinStroke("M142 152 C132 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C122 270 140 252 146 226 L148 130 L148 296 C148 334 126 350 96 350 C72 350 56 342 46 330", cusps: [p(148, 130)])]
        case "h": return [LatinStroke("M44 30 L44 270 L44 186 C54 150 76 130 104 130 C134 130 148 150 148 180 L148 270", cusps: [p(44, 270)])]
        case "i": return [LatinStroke("M96 130 L96 270"), LatinStroke.dot(96, 84)]
        case "j": return [LatinStroke("M120 130 L120 300 C120 334 104 350 80 350 C62 350 50 344 42 334"), LatinStroke.dot(120, 84)]
        case "k": return [LatinStroke("M44 30 L44 270"), LatinStroke("M146 130 L52 208 L150 270", corners: [p(52, 208)])]
        case "l": return [LatinStroke("M96 30 L96 270")]
        case "m": return [LatinStroke("M26 130 L26 270 L26 186 C33 150 48 130 66 130 C87 130 96 150 96 180 L96 270 L96 186 C103 150 118 130 136 130 C157 130 166 150 166 180 L166 270", cusps: [p(26, 270), p(96, 270)])]
        case "n": return [LatinStroke("M44 130 L44 270 L44 186 C54 150 76 130 104 130 C134 130 148 150 148 180 L148 270", cusps: [p(44, 270)])]
        case "o": return [LatinStroke("M96 130 C62 130 40 162 40 200 C40 240 62 270 96 270 C130 270 152 240 152 200 C152 162 130 130 96 130", closed: true)]
        case "p": return [LatinStroke("M44 130 L44 350 L44 186 C52 150 74 130 104 130 C138 130 160 162 160 200 C160 240 136 270 104 270 C80 270 58 260 46 244", cusps: [p(44, 350)])]
        case "q": return [LatinStroke("M142 152 C132 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C122 270 140 252 146 226 L148 130 L148 310 C148 336 154 350 166 350", cusps: [p(148, 130)])]
        case "r": return [LatinStroke("M54 130 L54 270 L54 186 C64 150 86 130 114 130 C124 130 132 134 138 140", cusps: [p(54, 270)])]
        case "s": return [LatinStroke("M144 152 C133 137 116 130 96 130 C70 130 52 144 52 166 C52 188 76 194 96 200 C116 206 140 212 140 234 C140 256 122 270 96 270 C76 270 59 263 48 248")]
        case "t": return [LatinStroke("M96 50 L96 270"), LatinStroke("M50 130 L142 130")]
        case "u": return [LatinStroke("M44 130 L44 216 C44 250 66 270 96 270 C126 270 148 250 148 216 L148 130 L148 270", cusps: [p(148, 130)])]
        case "v": return [LatinStroke("M40 130 L96 270 L152 130", corners: [p(96, 270)])]
        case "w": return [LatinStroke("M26 130 L61 270 L96 130 L131 270 L166 130", corners: [p(61, 270), p(96, 130), p(131, 270)])]
        case "x": return [LatinStroke("M44 130 L148 270"), LatinStroke("M148 130 L44 270")]
        case "y": return [LatinStroke("M40 130 L96 270"), LatinStroke("M152 130 L64 350")]
        case "z": return [LatinStroke("M44 130 L148 130 L44 270 L148 270", corners: [p(148, 130), p(44, 270)])]
        default: return []
        }
    }

    /// School ball-stick forms explicitly authored in design section 8.2.
    public static func ballStickStrokes(_ letter: Character) -> [LatinStroke] {
        let bowl = "M146 154 C134 138 116 130 96 130 C62 130 40 162 40 200 C40 240 64 270 96 270 C118 270 136 260 148 242"
        switch letter {
        case "a": return [LatinStroke(bowl), LatinStroke("M150 130 L150 270")]
        case "b": return [LatinStroke("M44 30 L44 270"), LatinStroke("M46 168 C58 144 78 130 104 130 C138 130 160 162 160 200 C160 240 136 270 104 270 C80 270 58 260 46 244")]
        case "d": return [LatinStroke(bowl), LatinStroke("M150 30 L150 270")]
        default: return []
        }
    }

    public static func paths(_ letter: Character, offset: LineMatchPoint, scale: Double) -> [TracePath] {
        strokes(letter).map { TracePath(svg: $0.svg, scale: scale, offset: offset,
                                        corners: $0.corners, cusps: $0.cusps, closed: $0.closed, isDot: $0.isDot) }
    }
}

extension StrokeGlyph {
    private static func adapt(_ paths: [TracePath]) -> [Stroke] {
        paths.map { path in
            let candidates = path.corners + path.cusps
            let turns = candidates.filter { $0 > 0.5 && $0 < path.length - 0.5 }.sorted()
            return Stroke(path: path, turns: turns, kind: nil)
        }
    }

    public static func latin(_ letter: Character) -> StrokeGlyph? {
        guard LatinGlyphs.supported.contains(letter) else { return nil }
        let origin = LineMatchPoint(x: 0, y: 0)
        let alternatePaths = LatinGlyphs.ballStickStrokes(letter).map {
            TracePath(svg: $0.svg, corners: $0.corners, cusps: $0.cusps, closed: $0.closed)
        }
        let strokes = adapt(LatinGlyphs.paths(letter, offset: origin, scale: 1))
        var alternates: [String: [Stroke]] = [:]
        if !alternatePaths.isEmpty {
            alternates["latin:\(letter).ballstick"] = adapt(alternatePaths)
        }
        return StrokeGlyph(id: "latin:\(letter)", script: .latin,
                           strokes: strokes,
                           box: LatinGlyphs.boxSize, progressKey: String(letter), orderStandard: "LWT",
                           alternates: alternates)
    }
}
