import Foundation

// 椰子糖貼紙拼圖 (design §4.1, §4.5–§4.7, Carter's decision 1 of 2026-12-23): the cream tray on the right. A 2 × 3 grid of
// six big cells: 大塊塊's 5–6 stickers are all visible; 對號碼 and 挑戰版 show six and keep the rest in a small waiting stack
// of sticker backs, and the next one slides into the cell a placed sticker left (the last six are always all visible).
// Each sticker is fitted to its own cell with its red number badge, solved together against the sticker's true distance
// field so the badge never touches the die-cut border or its shadow; picking a sticker up grows it to board size about
// the pen tip, so it never jumps away from the pen.

/// The visible cells and the waiting stack: which sticker is where.
public struct StickerTray: Sendable, Equatable {
    /// Six big targets are easier for a 4-year-old than ten small ones.
    public static let visibleCells = 6

    /// The sticker in each visible cell (nil: empty), cell order row by row.
    public private(set) var cells: [Int?]
    /// The waiting stack, next first.
    public private(set) var queue: [Int]
    /// numbers[piece] (the 6-and-9 refill rule reads them).
    public let numbers: [Int]

    public init(order: [Int], numbers: [Int], visible: Int = StickerTray.visibleCells) {
        cells = (0..<visible).map { $0 < order.count ? order[$0] : nil }
        queue = Array(order.dropFirst(visible))
        self.numbers = numbers
    }

    /// The cell showing `piece` (nil: placed already, or still waiting).
    public func cell(of piece: Int) -> Int? { cells.firstIndex(of: piece) }

    /// The visible stickers, cell order.
    public var visible: [Int] { cells.compactMap { $0 } }

    public var isEmpty: Bool { visible.isEmpty && queue.isEmpty }

    private func number(of piece: Int) -> Int { numbers.indices.contains(piece) ? numbers[piece] : 0 }

    /// True when showing `piece` now would put 6 and 9 in view together.
    func clashes(_ piece: Int) -> Bool {
        let shown = number(of: piece)
        guard shown == 6 || shown == 9 else { return false }
        let other = shown == 6 ? 9 : 6
        return visible.contains { number(of: $0) == other }
    }

    /// `piece` left its cell (it was placed): the next waiting sticker slides into that cell, skipping one when it would
    /// show 6 and 9 together while another is waiting. Nil when `piece` was not in view.
    @discardableResult
    public mutating func take(_ piece: Int) -> (cell: Int, refill: Int?)? {
        guard let cell = cell(of: piece) else { return nil }
        cells[cell] = nil
        guard !queue.isEmpty else { return (cell, nil) }
        let pick = queue.count > 1 && clashes(queue[0]) ? 1 : 0
        let next = queue.remove(at: pick)
        cells[cell] = next
        return (cell, next)
    }
}

/// A tray sticker as drawn: stage = origin + scale · local (local: scene units about the piece's centroid), and its badge.
public struct StickerTrayFit: Sendable, Equatable {
    /// Stage units per scene unit, never above the board's (a tray sticker is never bigger than its space).
    public let scale: Double
    /// The stage point of the piece's centroid.
    public let origin: LineMatchPoint
    public let badgeCentre: LineMatchPoint
    public let badgeRadius: Double
    /// No scale down to the floor fitted a clear badge (never for a tested scene).
    public let isFallback: Bool

    public init(scale: Double, origin: LineMatchPoint, badgeCentre: LineMatchPoint, badgeRadius: Double,
                isFallback: Bool = false) {
        self.scale = scale
        self.origin = origin
        self.badgeCentre = badgeCentre
        self.badgeRadius = badgeRadius
        self.isFallback = isFallback
    }

    /// A local point (scene units about the centroid) on the stage.
    public func stage(_ local: StickerPoint) -> LineMatchPoint {
        LineMatchPoint(x: origin.x + scale * local.x, y: origin.y + scale * local.y)
    }
}

public enum StickerTrayLayout {
    /// The die-cut border, the shadow's reach and the gap kept between them and the badge (stage units).
    public static let border = 7.0
    public static let shadowReach = 6.0
    public static let badgeGap = 4.0
    /// Nothing is drawn closer than this to a cell's edge.
    public static let cellMargin = 6.0
    /// The white badge disc (a 50 × 42 capsule for "10"), its 3u red ring and 24u red digits.
    public static let badgeRadius = 21.0
    public static let badgeRadiusTen = 25.0
    public static let badgeDigitHeight = 24.0
    public static let badgeRing = 3.0
    /// The fit shrinks by `scaleStep` until the badge clears, never below this share of the scale that fills the box (the
    /// limiting axis fills at least 70% of the cell's available box, §4.6).
    public static let minFillOfBox = 0.7
    public static let scaleStep = 0.94
    /// The grid the badge search walks (stage units).
    public static let badgeSearchStep = 2.0

    /// Two columns (14u padding, 12u gutter), three rows.
    public static let columns = [894.0, 1072.0]
    public static let cellWidth = 166.0

    /// The six cells, row by row: 大塊塊's are 124u tall (no stack); the others 112u, above the waiting stack's strip.
    public static func cells(for card: StickerPuzzleCard) -> [LineMatchRect] {
        let rows: [Double] = card.usesWaitingStack ? [144, 264, 384] : [144, 278, 412]
        let height: Double = card.usesWaitingStack ? 112 : 124
        return rows.flatMap { y in columns.map { LineMatchRect(x: $0, y: y, width: cellWidth, height: height) } }
    }

    /// The waiting stack's strip (對號碼, 挑戰版): sticker backs, no numbers.
    public static let stackStrip = LineMatchRect(x: 894, y: 504, width: 344, height: 36)

    /// The cell a press at `point` picks: inside a cell grown by `StickerPuzzleLayout.trayHitMargin`, the nearest when two
    /// grown cells overlap (gap first, then distance to the centre). The whole cell is the target, whatever the drawn size.
    public static func cell(at point: LineMatchPoint, card: StickerPuzzleCard) -> Int? {
        let cells = cells(for: card)
        func gap(_ cell: LineMatchRect) -> Double {
            let dx = max(cell.x - point.x, 0, point.x - cell.maxX), dy = max(cell.y - point.y, 0, point.y - cell.maxY)
            return (dx * dx + dy * dy).squareRoot()
        }
        func centre(_ cell: LineMatchRect) -> Double { LineMatchPoint(x: cell.midX, y: cell.midY).distance(to: point) }
        let near = cells.indices.filter { gap(cells[$0]) <= StickerPuzzleLayout.trayHitMargin }
        return near.min { (gap(cells[$0]), centre(cells[$0])) < (gap(cells[$1]), centre(cells[$1])) }
    }

    /// Where the badge goes: the cell corner it prefers (top-left first, as on the book's sticker sheet), with the sticker
    /// pushed into the opposite corner.
    enum Anchor: CaseIterable {
        case topLeft, topRight, bottomLeft, bottomRight

        func corner(of area: LineMatchRect) -> LineMatchPoint {
            switch self {
            case .topLeft: return LineMatchPoint(x: area.x, y: area.y)
            case .topRight: return LineMatchPoint(x: area.maxX, y: area.y)
            case .bottomLeft: return LineMatchPoint(x: area.x, y: area.maxY)
            case .bottomRight: return LineMatchPoint(x: area.maxX, y: area.maxY)
            }
        }

        /// The sticker's centroid for scaled bounds `b` pushed into the corner opposite the badge, `outset` from the edges.
        func origin(_ b: StickerRect, scale: Double, cell: LineMatchRect, outset: Double) -> LineMatchPoint {
            let left = cell.x + outset - b.minX * scale, right = cell.maxX - outset - b.maxX * scale
            let top = cell.y + outset - b.minY * scale, bottom = cell.maxY - outset - b.maxY * scale
            switch self {
            case .topLeft: return LineMatchPoint(x: right, y: bottom)
            case .topRight: return LineMatchPoint(x: left, y: bottom)
            case .bottomLeft: return LineMatchPoint(x: right, y: top)
            case .bottomRight: return LineMatchPoint(x: left, y: top)
            }
        }
    }

    /// The largest scale (never above the board's) at which the sticker and its red badge both fit `cell`, with the
    /// badge a clear band (border + shadow + gap = 17u) away from the die-cut; then sticker and badge are centred together.
    /// `piece` is the sticker's local polygon (scene units about its centroid).
    public static func fit(_ piece: StickerPolygon, number: Int, cell: LineMatchRect, boardScale k: Double) -> StickerTrayFit {
        let radius = number >= 10 ? badgeRadiusTen : badgeRadius
        let keep = border + shadowReach + badgeGap
        let outset = cellMargin + border + shadowReach
        let b = piece.bounds
        let area = LineMatchRect(x: cell.x + radius + cellMargin, y: cell.y + radius + cellMargin,
                                 width: cell.width - 2 * (radius + cellMargin), height: cell.height - 2 * (radius + cellMargin))
        guard b.width > 0, b.height > 0, area.width >= 0, area.height >= 0 else {
            return fallbackFit(piece, radius: radius, cell: cell, scale: k)
        }
        let boxScale = min((cell.width - 2 * outset) / b.width, (cell.height - 2 * outset) / b.height)
        let start = min(k, boxScale)
        let floor = start * minFillOfBox
        // Each corner's search order is sorted once, when first needed (most stickers fit at the first try).
        var corners: [[LineMatchPoint]?] = Array(repeating: nil, count: Anchor.allCases.count)
        var scale = start
        while scale >= floor * (1 - 1e-12) {
            for (index, anchor) in Anchor.allCases.enumerated() {
                let origin = anchor.origin(b, scale: scale, cell: cell, outset: outset)
                let candidates = corners[index]
                    ?? StickerPolylabel.gridCandidates(within: area, toward: anchor.corner(of: area), step: badgeSearchStep)
                corners[index] = candidates
                if let badge = StickerPolylabel.clearSpot(outside: piece, origin: origin, scale: scale,
                                                          candidates: candidates, clearance: radius + keep) {
                    return centred(StickerTrayFit(scale: scale, origin: origin, badgeCentre: badge, badgeRadius: radius),
                                   bounds: b, in: cell)
                }
            }
            scale *= scaleStep
        }
        return fallbackFit(piece, radius: radius, cell: cell, scale: floor)
    }

    /// Shifts sticker and badge together so the union of the die-cut box and the badge disc is centred in the cell (kept
    /// `cellMargin` inside it): their clearance is unchanged and the group looks balanced.
    static func centred(_ fit: StickerTrayFit, bounds b: StickerRect, in cell: LineMatchRect) -> StickerTrayFit {
        let s = fit.scale, r = fit.badgeRadius
        let minX = min(fit.origin.x + b.minX * s - border, fit.badgeCentre.x - r)
        let maxX = max(fit.origin.x + b.maxX * s + border, fit.badgeCentre.x + r)
        let minY = min(fit.origin.y + b.minY * s - border, fit.badgeCentre.y - r)
        let maxY = max(fit.origin.y + b.maxY * s + border, fit.badgeCentre.y + r)
        var dx = cell.midX - (minX + maxX) / 2, dy = cell.midY - (minY + maxY) / 2
        dx = min(max(dx, cell.x + cellMargin - minX), cell.maxX - cellMargin - maxX)
        dy = min(max(dy, cell.y + cellMargin - minY), cell.maxY - cellMargin - maxY)
        return StickerTrayFit(scale: s, origin: LineMatchPoint(x: fit.origin.x + dx, y: fit.origin.y + dy),
                              badgeCentre: LineMatchPoint(x: fit.badgeCentre.x + dx, y: fit.badgeCentre.y + dy),
                              badgeRadius: r, isFallback: fit.isFallback)
    }

    /// The sticker centred at the floor scale, the badge in the top-left corner (never reached for a tested scene).
    static func fallbackFit(_ piece: StickerPolygon, radius: Double, cell: LineMatchRect, scale: Double) -> StickerTrayFit {
        let b = piece.bounds
        let origin = LineMatchPoint(x: cell.midX - (b.minX + b.maxX) / 2 * scale, y: cell.midY - (b.minY + b.maxY) / 2 * scale)
        return StickerTrayFit(scale: scale, origin: origin,
                              badgeCentre: LineMatchPoint(x: cell.x + cellMargin + radius, y: cell.y + cellMargin + radius),
                              badgeRadius: radius, isFallback: true)
    }
}

// MARK: - Picking a sticker up

/// A sticker in the air: stage = origin + scale · local.
public struct StickerDragPose: Sendable, Equatable {
    /// Stage units per scene unit.
    public let scale: Double
    /// The stage point of the piece's centroid.
    public let origin: LineMatchPoint

    public init(scale: Double, origin: LineMatchPoint) {
        self.scale = scale
        self.origin = origin
    }
}

public enum StickerDragMath {
    /// The sticker grows from its tray size to board size in this long (at once with Reduce Motion).
    public static let pickupSeconds = 0.18
    /// A grip within this of the outline (scene units, at most 0.3 × the inscribed radius) is pulled inside.
    public static let gripInset = 12.0

    /// T(x) = pen + lead·(1 − e) + scale·(x − grip), e = ease-out of elapsed / 0.18 s: at elapsed 0 the sticker is exactly
    /// where the tray drew it (no jump); from 0.18 s it is at board scale with its grip point exactly under the pen tip.
    public static func pose(pen: LineMatchPoint, grip: StickerPoint, lead: LineMatchPoint, trayScale: Double,
                            boardScale: Double, elapsed: Double, reduceMotion: Bool) -> StickerDragPose {
        let x = reduceMotion ? 1 : min(max(elapsed / pickupSeconds, 0), 1)
        let e = 1 - (1 - x) * (1 - x)
        let scale = trayScale + (boardScale - trayScale) * e
        return StickerDragPose(scale: scale, origin: LineMatchPoint(x: pen.x + lead.x * (1 - e) - scale * grip.x,
                                                                    y: pen.y + lead.y * (1 - e) - scale * grip.y))
    }

    /// At press time: the grip in local scene units (a press outside the piece or on its edge is pulled toward the pole
    /// until it is safely inside, 12 bisection steps) and the lead from the pen to where the tray draws the grip.
    public static func pickUp(press: LineMatchPoint, fit: StickerTrayFit, piece: StickerPolygon)
        -> (grip: StickerPoint, lead: LineMatchPoint) {
        let q = StickerPoint(x: (press.x - fit.origin.x) / fit.scale, y: (press.y - fit.origin.y) / fit.scale)
        let pole = StickerPolylabel.pole(of: piece, precision: 1)
        let inset = min(gripInset, 0.3 * pole.distance)
        var grip = q
        if piece.signedDistance(q) < inset {
            func along(_ t: Double) -> StickerPoint {
                StickerPoint(x: q.x + t * (pole.point.x - q.x), y: q.y + t * (pole.point.y - q.y))
            }
            var lo = 0.0, hi = 1.0
            for _ in 0..<12 {
                let t = (lo + hi) / 2
                if piece.signedDistance(along(t)) >= inset { hi = t } else { lo = t }
            }
            grip = along(hi)
        }
        let drawn = fit.stage(grip)
        return (grip, LineMatchPoint(x: drawn.x - press.x, y: drawn.y - press.y))
    }
}
