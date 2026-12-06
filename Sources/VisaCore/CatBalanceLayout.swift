import Foundation

// 貓貓天平 layout: style 1 「繡球花園繪本」 as accepted (samples 01-繡球花園繪本-*.png, 2026-12-04; their generator
// samples/source/生成畫面.py is the record of these constants). Canvas units on the 1280 × 720 artboard. Pure geometry for
// the Linux checks; `CatBalanceBoardView` draws from it.

// MARK: - Tilt (design §3.2)

public enum CatBalanceScale {
    /// The cap: more tilt tells the child nothing more and would push the pans into the header or the counter.
    public static let maxDegrees = 10.0

    /// |d| 0 → 0°, 1 → 4°, 2 → 6.5°, 3 → 8.5°, ≥ 4 → 10°: graded by the absolute gap, so one cat is always visible.
    public static func degrees(gap: Int) -> Double {
        switch abs(gap) {
        case 0: return 0
        case 1: return 4
        case 2: return 6.5
        case 3: return 8.5
        default: return maxDegrees
        }
    }

    /// The beam's tilt for these pan weights: d = W(right) − W(left), the heavier side down. Positive = the left side
    /// down (the generator's convention).
    public static func tilt(left: Int, right: Int) -> Double {
        let gap = right - left
        return gap > 0 ? -degrees(gap: gap) : degrees(gap: gap)
    }
}

// MARK: - Beam geometry

/// Where the beam holds the pans at one tilt. The pans never rotate: each stays level, `panLift` above its hanging point.
public struct CatBalanceGeometry: Sendable, Equatable {
    public let tilt: Double
    public let leftHang: LineMatchPoint
    public let rightHang: LineMatchPoint

    public func hang(_ side: CatBalanceSide) -> LineMatchPoint { side == .left ? leftHang : rightHang }
    public func panCentreX(_ side: CatBalanceSide) -> Double { hang(side).x }
    /// The pan's top surface: what lies on it stands here.
    public func surfaceY(_ side: CatBalanceSide) -> Double { hang(side).y - CatBalanceLayout.panLift }

    public func panRect(_ side: CatBalanceSide) -> LineMatchRect {
        LineMatchRect(x: panCentreX(side) - CatBalanceLayout.panWidth / 2, y: surfaceY(side),
                      width: CatBalanceLayout.panWidth, height: CatBalanceLayout.panThickness)
    }

    /// The 12u column from under the pan down to its hanging bolt (generator `pan`).
    public func postRect(_ side: CatBalanceSide) -> LineMatchRect {
        let top = surfaceY(side) + CatBalanceLayout.panThickness - 2
        return LineMatchRect(x: panCentreX(side) - 6, y: top, width: 12, height: hang(side).y - top)
    }
}

// MARK: - Numerals (design §3.4)

public struct CatBalanceNumeralColours: Sendable, Equatable {
    public let face: UInt32
    /// The top of the face gradient.
    public let highlight: UInt32
    /// The solid thickness under the face.
    public let side: UInt32
}

/// One chunky numeral block on a pan: the glyph is the block (not a digit in a box), outlined 5u in ink, with a solid
/// thickness below that grows with the number.
public struct CatBalanceNumeralBlock: Sendable, Equatable {
    public let value: Int
    /// The glyph's own box (its outline is drawn 5u around it).
    public let glyph: LineMatchRect
    public let thickness: Double

    /// Everything drawn: the stroke all round and the thickness below. Its bottom is the pan surface.
    public var bounds: LineMatchRect {
        let stroke = CatBalanceLayout.numeralStroke
        return LineMatchRect(x: glyph.x - stroke, y: glyph.y - stroke, width: glyph.width + 2 * stroke,
                             height: glyph.height + thickness + 2 * stroke)
    }

    /// A tap within 12u of the block reads it (design §4.5).
    public var hitRect: LineMatchRect {
        let b = bounds
        return LineMatchRect(x: b.x - 12, y: b.y - 12, width: b.width + 24, height: b.height + 24)
    }
}

// MARK: - The equation (D5: off the balance, above the given pan)

public enum CatBalanceEquationToken: Sendable, Equatable, Hashable {
    case number(Int)
    case plus
    case equals
    /// 「?」 in a dashed box until the beam is level and still.
    case unknown
    /// The answer in a mint box once it is.
    case answer(Int)

    public var text: String {
        switch self {
        case .number(let n), .answer(let n): return "\(n)"
        case .plus: return "+"
        case .equals: return "="
        case .unknown: return "?"
        }
    }

    public var isBox: Bool {
        switch self {
        case .unknown, .answer: return true
        default: return false
        }
    }
}

public struct CatBalanceEquation: Sendable, Equatable {
    public let tokens: [CatBalanceEquationToken]

    public var text: String { tokens.map(\.text).joined(separator: " ") }
    public var showsPlus: Bool { tokens.contains(.plus) }
}

// MARK: - Layout

public enum CatBalanceLayout {
    public static let canvas = LineMatchRect(x: 0, y: 0, width: 1280, height: 720)

    // The beam (§4.2; style 1): the fulcrum P, 350u to each hanging point, a 740 × 20 beam, a 44u knob, 4u lines.
    public static let pivot = LineMatchPoint(x: 640, y: 372)
    public static let arm = 350.0
    public static let beamLength = 740.0
    public static let beamThickness = 20.0
    public static let knobRadius = 22.0
    public static let lineWidth = 4.0
    public static let panWidth = 372.0
    public static let panThickness = 16.0
    /// PAN_LIFT_S1: style 1's column. The draft's 40u let the beam cross the inner end of the low pan at 8.5°.
    public static let panLift = 64.0

    /// The beam holding the pans at `tilt` degrees (positive = the left side down; generator `geometry(tilt, lift)`).
    public static func geometry(tilt: Double) -> CatBalanceGeometry {
        let t = tilt * Double.pi / 180
        let dx = arm * cos(t), dy = arm * sin(t)
        return CatBalanceGeometry(tilt: tilt, leftHang: LineMatchPoint(x: pivot.x - dx, y: pivot.y + dy),
                                  rightHang: LineMatchPoint(x: pivot.x + dx, y: pivot.y - dy))
    }

    // The ten-frame on a pan (§3.5): 2 × 5 cells of 70 × 48, columns 72u apart (66u cats, 6u apart, 9u spare each
    // side); the front row (cells 1–5) on the surface left to right, the back row (6–10) 26u higher in the same columns.
    public static let cellWidth = 70.0
    public static let cellHeight = 48.0
    public static let columnStep = 72.0
    public static let backRowLift = 26.0
    public static let panCatWidth = 66.0
    public static let trayCatWidth = 100.0

    public static func cellCentreX(_ cell: Int, panCentreX: Double) -> Double {
        panCentreX - 2 * columnStep + columnStep * Double(cell % 5)
    }

    /// Where a lying cat in `cell` touches down (the front row on the surface).
    public static func cellBottomY(_ cell: Int, surfaceY: Double) -> Double {
        surfaceY - backRowLift * Double(cell / 5)
    }

    /// A cell's tap target around its cat.
    public static func cellRect(_ cell: Int, panCentreX: Double, surfaceY: Double) -> LineMatchRect {
        let bottom = cellBottomY(cell, surfaceY: surfaceY)
        return LineMatchRect(x: cellCentreX(cell, panCentreX: panCentreX) - cellWidth / 2, y: bottom - 44,
                             width: cellWidth, height: cellHeight)
    }

    // The clean stickers (Resources/CatBalance): a lying cat's 1096 × 637 px canvas holds the cat's 1000 px frame at
    // (48, 48), its outline's lowest point at y 554; the butterfly cat's 745 × 1172 px sticker is the 1100 px-tall cat
    // with a 36 px border, its front paws 363.25 px from the cat's left edge.
    public static let stickerNames = ["cat-centre-butterfly-clean-sticker", "cat-weight-lying-clean-sticker",
                                      "cat-weight-lying-clean-sticker-flip"]

    /// The image rect of a lying cat `width` wide whose outline touches down at (`centreX`, `bottomY`) (generator
    /// `cat_img`, clean: one unit lower so it sits on the stroke).
    public static func lyingCatImageRect(centreX: Double, bottomY: Double, width: Double) -> LineMatchRect {
        let k = width / 1000
        return LineMatchRect(x: centreX - width / 2 - 48 * k, y: bottomY + 1 - (48 + 554) * k, width: 1096 * k,
                             height: 637 * k)
    }

    /// The standing butterfly cat: 372u tall (y 164–536), front paws at P's x. It never turns.
    public static let mascotImage: LineMatchRect = {
        let s = 372.0 / 1100
        return LineMatchRect(x: 640 - 363.25 * s - 36 * s, y: 164 - 36 * s, width: 745 * s, height: 1172 * s)
    }()

    /// The butterfly cat's antennae and head (the sticker's opaque pixels, 4u around): nothing floats over them.
    public static let mascotHeadKeepOut = LineMatchRect(x: 591, y: 159, width: 95, height: 64)
    /// The little round stage under her feet: x 516–764, top 525 (ellipse) to 556.
    public static let mascotStage = LineMatchRect(x: 516, y: 525, width: 248, height: 31)

    // The counter (咖啡店櫃枱): 620 × 138 at (330, 568), ten 112 × 62 cells in two rows of five from (360, 576).
    public static let tray = LineMatchRect(x: 330, y: 568, width: 620, height: 138)
    public static let traySlotCount = 10

    public static func traySlotRect(_ slot: Int) -> LineMatchRect {
        LineMatchRect(x: 360 + 112 * Double(slot % 5), y: 576 + 62 * Double(slot / 5), width: 112, height: 62)
    }

    /// Where a counter cat (100u, head to the right) touches down in its cell.
    public static func trayCatBottomCentre(_ slot: Int) -> LineMatchPoint {
        let cell = traySlotRect(slot)
        return LineMatchPoint(x: cell.x + 56, y: cell.y + 58)
    }

    /// The counter slot under `point` (the whole 112 × 62 cell is the target), if any.
    public static func traySlot(at point: LineMatchPoint) -> Int? {
        (0..<traySlotCount).first { traySlotRect($0).contains(point) }
    }

    /// The board's touch area: the stage between the header and the parent corner's top (y 118–560, the given and the
    /// child's pans and the air above them) and the counter. Nothing else takes a touch: not the header (Stampy is its
    /// own button), not 確認 (its own button), never the parent corner (x ≥ 1060, y ≥ 560).
    public static let touchAreas = [LineMatchRect(x: 0, y: 118, width: 1280, height: 442), tray]

    // The header (as on 一架一架數's pen boards; style 1 colours): Stampy + the line (hear it again), the family capsule,
    // the visa ticket. The board below starts under the header's hard shadow.
    public static let headerPrompt = LineMatchRect(x: 40, y: 18, width: 800, height: 92)
    public static let stampy = LineMatchRect(x: 54, y: 23, width: 82, height: 82)
    public static let capsule = LineMatchRect(x: 850, y: 30, width: 160, height: 68)
    public static let ticket = LineMatchRect(x: 1026, y: 27, width: 220, height: 74)
    /// The ticket's perforation: the star stub to its left, the minutes to its right.
    public static let ticketStubX = 1102.0
    public static let headerBottom = 116.0
    /// 確認 (Carter, 2026-12-06), bottom left where the 「冇得錯，唔會扣油」 sign stood (a wrong 確認 now costs fuel):
    /// 連一連's compact 完成 face, centred on the counter's height, outside the touch area, 120u from the nearest counter
    /// cell, clear of the parent corner and left of the Think Pause tray card (x 248).
    public static let confirm = LineMatchRect(x: 40, y: 562, width: 200, height: 150)
    /// Nothing is drawn or tappable here (x ≥ 1060, y ≥ 560): the parent's long-press corner.
    public static let parentZone = ShapeTraceLayout.parentZone
    /// Style 1's hard shadows (header, cards, counter): solid ink, 5u down.
    public static let hardShadow = 5.0

    // Floating cards (style 1 float_top 126): the equation over the given pan and the count bubble over the child's.
    public static let floatTop = 126.0
    public static let floatHeight = 56.0
    public static let bubbleTail = 12.0

    public static func bubbleRect(childSide: CatBalanceSide) -> LineMatchRect {
        LineMatchRect(x: childSide == .right ? 920 : 220, y: floatTop, width: 140, height: floatHeight)
    }

    /// The column above a pan where a dragged cat is let go (design §4.5): x 784–1196 for the right pan, mirrored for
    /// the left; y 120–500.
    public static func childColumn(_ side: CatBalanceSide) -> LineMatchRect {
        LineMatchRect(x: side == .right ? 784 : 84, y: 120, width: 412, height: 380)
    }

    // MARK: Numeral blocks

    public static let numeralStroke = 5.0
    /// The two blocks of 加埋 stand 40u apart with nothing between them (D5).
    public static let numeralGap = 40.0

    /// H(n) = 52 + 9(n − 1): the glyph's own height (1 → 52u … 10 → 133u).
    public static func numeralHeight(_ n: Int) -> Double { 52 + 9 * Double(n - 1) }

    /// The solid thickness below the face: 6 + ⌈n / 2⌉.
    public static func numeralThickness(_ n: Int) -> Double { 6 + Double((n + 1) / 2) }

    /// Baloo 2 ExtraBold's glyph width / height (wght 800; "10" as set with its advance), measured from the bundled
    /// font: the block keeps the glyph's own proportions at H(n).
    public static func numeralAspect(_ n: Int) -> Double {
        switch n {
        case 1: return 0.5056
        case 2: return 0.7255
        case 3: return 0.7167
        case 4: return 0.8925
        case 5: return 0.7292
        case 6: return 0.7684
        case 7: return 0.7338
        case 8: return 0.7838
        case 9: return 0.7684
        default: return 1.4930
        }
    }

    public static func numeralWidth(_ n: Int) -> Double { numeralHeight(n) * numeralAspect(n) }

    /// Fixed per number, from the canvas palette (1 tomato, 2 metro and 7 sunny as on the accepted screens); the size
    /// always differs too, so colour is never the only difference.
    public static func numeralColours(_ n: Int) -> CatBalanceNumeralColours {
        switch n {
        case 1: return CatBalanceNumeralColours(face: DesignTokens.Palette.tomato, highlight: 0xFF8A70, side: 0xB23A22)
        case 2: return CatBalanceNumeralColours(face: DesignTokens.Palette.metro, highlight: 0x6FA6F0, side: 0x1B54A3)
        case 3: return CatBalanceNumeralColours(face: DesignTokens.Palette.grass, highlight: 0xA1D69A, side: 0x4E8645)
        case 4: return CatBalanceNumeralColours(face: DesignTokens.Palette.mint, highlight: 0x80D9BD, side: 0x2A896C)
        case 5: return CatBalanceNumeralColours(face: DesignTokens.Palette.blush, highlight: 0xFFBFB3, side: 0xB36D61)
        case 6: return CatBalanceNumeralColours(face: DesignTokens.Palette.woodDark, highlight: 0xDCB48D, side: 0x8D6137)
        case 7: return CatBalanceNumeralColours(face: DesignTokens.Palette.sunny, highlight: 0xFFE07A, side: 0xCC9200)
        case 8: return CatBalanceNumeralColours(face: DesignTokens.Palette.passportBlue, highlight: 0x788AB6, side: 0x213564)
        case 9: return CatBalanceNumeralColours(face: DesignTokens.Palette.road, highlight: 0x9497A4, side: 0x404351)
        default: return CatBalanceNumeralColours(face: DesignTokens.Palette.stampRed, highlight: 0xE67F75, side: 0x98291E)
        }
    }

    /// The numeral blocks standing on a pan, centred on it, left to right (generator `left_pan_numbers`).
    public static func numeralBlocks(_ numerals: [Int], panCentreX: Double, surfaceY: Double) -> [CatBalanceNumeralBlock] {
        let widths = numerals.map { numeralWidth($0) + 2 * numeralStroke }
        let total = widths.reduce(0, +) + numeralGap * Double(max(0, numerals.count - 1))
        var x = panCentreX - total / 2
        var blocks: [CatBalanceNumeralBlock] = []
        for (n, width) in zip(numerals, widths) {
            let height = numeralHeight(n), thickness = numeralThickness(n)
            let glyph = LineMatchRect(x: x + numeralStroke, y: surfaceY - thickness - numeralStroke - height,
                                      width: numeralWidth(n), height: height)
            blocks.append(CatBalanceNumeralBlock(value: n, glyph: glyph, thickness: thickness))
            x += width + numeralGap
        }
        return blocks
    }

    /// The paw prints a numeral flashes (a tap on it; counting together): rows of five, 18u apart, under the given pan
    /// and centred on the block, so the numeral itself is never covered.
    public static let pawPitch = 18.0

    public static func pawCentres(_ block: CatBalanceNumeralBlock, surfaceY: Double) -> [LineMatchPoint] {
        (0..<block.value).map { index in
            let row = index / 5
            let inRow = Double(min(5, block.value - row * 5))
            return LineMatchPoint(x: block.glyph.midX + (Double(index % 5) - (inRow - 1) / 2) * pawPitch,
                                  y: surfaceY + panThickness + 12 + Double(row) * pawPitch)
        }
    }

    /// What stands on the given pan: its numeral blocks, or its lying cats (their sticker rects).
    public static func givenContent(_ question: CatBalanceQuestion, geometry: CatBalanceGeometry) -> [LineMatchRect] {
        let side = question.givenSide
        let centre = geometry.panCentreX(side), surface = geometry.surfaceY(side)
        switch question.given {
        case .cats(let n):
            return (0..<n).map { cell in
                lyingCatImageRect(centreX: cellCentreX(cell, panCentreX: centre),
                                  bottomY: cellBottomY(cell, surfaceY: surface), width: panCatWidth)
            }
        case .numeral, .sum:
            return numeralBlocks(question.given.numerals, panCentreX: centre, surfaceY: surface).map(\.bounds)
        }
    }

    // MARK: The fulcrum (D5 as locked: mint once balanced, never 「＝」)

    public static func knobFill(balanced: Bool) -> UInt32 { balanced ? DesignTokens.Palette.mint : DesignTokens.Palette.paper }

    /// The fulcrum carries no sign at all: 「＝」 lives in the equation only.
    public static func knobLabel(balanced: Bool) -> String? { nil }

    // MARK: The equation card

    public static let equationFontSize = 40.0
    public static let equationGap = 11.0
    public static let equationPad = 21.0
    public static let equationBoxMinWidth = 36.0
    public static let equationBoxHeight = 42.0
    /// Space kept between the card (with its shadow) and anything standing on the given pan.
    public static let equationClearance = 4.0
    public static let canvasMargin = 6.0

    /// Baloo 2 ExtraBold advances (em) of the equation's characters, measured from the bundled font.
    public static func advance(_ character: Character) -> Double {
        switch character {
        case "0": return 0.606
        case "1": return 0.393
        case "2": return 0.522
        case "3": return 0.518
        case "4": return 0.602
        case "5": return 0.522
        case "6": return 0.558
        case "7": return 0.482
        case "8": return 0.560
        case "9": return 0.558
        case "+": return 0.545
        case "=": return 0.509
        case "?": return 0.498
        default: return 0.55
        }
    }

    public static func textWidth(_ text: String) -> Double { text.reduce(0) { $0 + advance($1) * equationFontSize } }

    /// 「n = ?」 on 貓對貓 and 數字對貓, 「a + b = ?」 on 加埋; once balanced the 「?」 becomes the answer.
    public static func equation(_ question: CatBalanceQuestion, balanced: Bool) -> CatBalanceEquation {
        var tokens: [CatBalanceEquationToken]
        switch question.given {
        case .cats(let n), .numeral(let n): tokens = [.number(n)]
        case .sum(let a, let b): tokens = [.number(a), .plus, .number(b)]
        }
        tokens += [.equals, balanced ? .answer(question.target) : .unknown]
        return CatBalanceEquation(tokens: tokens)
    }

    /// The box holds 「?」 and the answer alike, so the card never changes size when the answer appears.
    public static func equationBoxWidth(_ question: CatBalanceQuestion) -> Double {
        max(equationBoxMinWidth, textWidth("\(question.target)") + 10)
    }

    public static func tokenWidth(_ token: CatBalanceEquationToken, question: CatBalanceQuestion) -> Double {
        token.isBox ? equationBoxWidth(question) : textWidth(token.text)
    }

    public static func equationWidth(_ question: CatBalanceQuestion) -> Double {
        let tokens = equation(question, balanced: false).tokens
        return tokens.reduce(0) { $0 + tokenWidth($1, question: question) } + equationGap * Double(tokens.count - 1)
            + 2 * equationPad
    }

    /// Each token's slot in a card at `frame` (boxes are 42u tall, 7u from the card's top).
    public static func equationSlots(_ equation: CatBalanceEquation, question: CatBalanceQuestion,
                                     frame: LineMatchRect) -> [(token: CatBalanceEquationToken, rect: LineMatchRect)] {
        var x = frame.x + equationPad
        var slots: [(token: CatBalanceEquationToken, rect: LineMatchRect)] = []
        for token in equation.tokens {
            let width = tokenWidth(token, question: question)
            let rect = token.isBox
                ? LineMatchRect(x: x, y: frame.y + 7, width: width, height: equationBoxHeight)
                : LineMatchRect(x: x, y: frame.y, width: width, height: frame.height)
            slots.append((token, rect))
            x += width + equationGap
        }
        return slots
    }

    /// Where the card rests: centred over its pan's resting centre (290 over the left pan, as accepted; 990 when the
    /// given pan is on the right).
    public static func equationRestCentreX(_ givenSide: CatBalanceSide) -> Double { givenSide == .left ? 290 : 990 }

    /// The equation card at a target tilt: at its rest place (126u down, under the header) unless a tall numeral or a
    /// row of cats on the given pan rises into it; then the nearest place beside them on the same half of the stage,
    /// clear of the mascot's head and the count bubble. Nil when the given pan stands too high for any place (only when
    /// the child's pan is heavier): the card waits until the beam comes back down.
    public static func equationFrame(_ question: CatBalanceQuestion, tilt: Double) -> LineMatchRect? {
        let width = equationWidth(question)
        let content = givenContent(question, geometry: geometry(tilt: tilt))
        let bubble = bubbleRect(childSide: question.childSide)
        func frame(_ x: Double) -> LineMatchRect { LineMatchRect(x: x, y: floatTop, width: width, height: floatHeight) }
        func clear(_ x: Double) -> Bool {
            let card = frame(x)
            let shadowed = LineMatchRect(x: card.x, y: card.y, width: card.width, height: card.height + hardShadow)
            guard card.x >= canvasMargin, card.maxX <= canvas.width - canvasMargin,
                  question.givenSide == .left ? card.midX < pivot.x : card.midX > pivot.x,
                  !shadowed.intersects(mascotHeadKeepOut), !shadowed.intersects(bubble) else { return false }
            return content.allSatisfy { shadowed.gap(to: $0) >= equationClearance }
        }
        let rest = equationRestCentreX(question.givenSide) - width / 2
        if clear(rest) { return frame(rest) }
        let step = equationClearance + 0.5
        let candidates = content.flatMap { [$0.x - step - width, $0.maxX + step] }.filter(clear)
        let outward: (Double) -> Bool = { question.givenSide == .left ? $0 < rest : $0 > rest }
        let best = candidates.min { a, b in
            let da = (abs(a - rest) * 100).rounded(), db = (abs(b - rest) * 100).rounded()
            return da != db ? da < db : (outward(a) && !outward(b))
        }
        return best.map(frame)
    }
}
