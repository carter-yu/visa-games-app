import Foundation

// 椰子糖貼紙拼圖 (design §3.11, §4.5): where a slot's number sits and where a tray sticker's red badge can go. Mapbox's
// polylabel finds the pole of inaccessibility (the inside point farthest from the outline) with only + − × ÷ √ and
// comparisons; the number then sits as near the area centroid as its glyph box allows. The badge helper searches a grid
// for the spot nearest a corner that stays a given distance outside a sticker drawn at some scale.

/// A slot's number on the board: its centre (scene units) and digit height (stage units).
public struct StickerSlotLabel: Sendable, Equatable {
    public let centre: StickerPoint
    public let digitHeight: Double

    public init(centre: StickerPoint, digitHeight: Double) {
        self.centre = centre
        self.digitHeight = digitHeight
    }
}

public enum StickerPolylabel {
    /// The pole of inaccessibility and its distance to the outline (scene units).
    public struct Pole: Sendable, Equatable {
        public let point: StickerPoint
        public let distance: Double

        public init(point: StickerPoint, distance: Double) {
            self.point = point
            self.distance = distance
        }
    }

    private struct Cell {
        let centre: StickerPoint
        let half: Double
        let distance: Double
        let order: Int
        /// The best distance any point of the cell could have.
        var potential: Double { distance + half * 2.0.squareRoot() }
    }

    /// A binary max-heap on `potential`, ties by insertion order (deterministic).
    private struct Queue {
        private var cells: [Cell] = []

        var isEmpty: Bool { cells.isEmpty }

        private static func above(_ a: Cell, _ b: Cell) -> Bool {
            a.potential != b.potential ? a.potential > b.potential : a.order < b.order
        }

        mutating func push(_ cell: Cell) {
            cells.append(cell)
            var child = cells.count - 1
            while child > 0 {
                let parent = (child - 1) / 2
                guard Queue.above(cells[child], cells[parent]) else { break }
                cells.swapAt(child, parent)
                child = parent
            }
        }

        mutating func pop() -> Cell? {
            guard !cells.isEmpty else { return nil }
            cells.swapAt(0, cells.count - 1)
            let top = cells.removeLast()
            var parent = 0
            while true {
                let left = 2 * parent + 1, right = left + 1
                var best = parent
                if left < cells.count, Queue.above(cells[left], cells[best]) { best = left }
                if right < cells.count, Queue.above(cells[right], cells[best]) { best = right }
                if best == parent { break }
                cells.swapAt(parent, best)
                parent = best
            }
            return top
        }
    }

    /// Mapbox's polylabel: cover the bounds with square cells, keep them in a max-heap keyed by d + h·√2, start from the
    /// better of the centroid and the bounds centre, split promising cells into four until no cell can beat the best by
    /// more than `precision` (scene units).
    public static func pole(of polygon: StickerPolygon, precision: Double = 1) -> Pole {
        let bounds = polygon.bounds
        let size = min(bounds.width, bounds.height)
        guard polygon.count >= 3, size > 0 else {
            return Pole(point: polygon.points.first ?? StickerPoint(x: 0, y: 0), distance: 0)
        }
        var order = 0
        func cell(_ x: Double, _ y: Double, _ half: Double) -> Cell {
            let centre = StickerPoint(x: x, y: y)
            order += 1
            return Cell(centre: centre, half: half, distance: polygon.signedDistance(centre), order: order)
        }
        var queue = Queue()
        let half = size / 2
        var y = bounds.minY
        while y < bounds.maxY {
            var x = bounds.minX
            while x < bounds.maxX {
                queue.push(cell(x + half, y + half, half))
                x += size
            }
            y += size
        }
        let centroid = polygon.centroid
        var best = cell(centroid.x, centroid.y, 0)
        let middle = cell(bounds.centre.x, bounds.centre.y, 0)
        if middle.distance > best.distance { best = middle }
        var visits = 0
        while let next = queue.pop(), visits < 100_000 {
            visits += 1
            if next.distance > best.distance { best = next }
            if next.potential - best.distance <= precision { continue }
            let h = next.half / 2
            queue.push(cell(next.centre.x - h, next.centre.y - h, h))
            queue.push(cell(next.centre.x + h, next.centre.y - h, h))
            queue.push(cell(next.centre.x - h, next.centre.y + h, h))
            queue.push(cell(next.centre.x + h, next.centre.y + h, h))
        }
        return Pole(point: best.centre, distance: best.distance)
    }

    /// The clearance a slot number needs from the outline (scene units): half the glyph box's diagonal (`numeralAspect`
    /// gives Baloo 2 ExtraBold's proportions, "10" included) plus its cream halo and a margin, all stage units ÷ k.
    public static func clearance(number: Int, digitHeight: Double, boardScale k: Double) -> Double {
        let width = digitHeight * CatBalanceLayout.numeralAspect(number)
        let diagonal = (width * width + digitHeight * digitHeight).squareRoot()
        return (0.5 * diagonal + StickerPuzzleLayout.labelHalo + StickerPuzzleLayout.labelMargin) / k
    }

    /// The number's place: the area centroid when the glyph clears the outline there, else as far from the pole toward
    /// the centroid as it still clears it; the digit shrinks (2u steps, never below the card's minimum) only when even the
    /// pole is too tight (never, for a validated cut).
    public static func label(for piece: StickerPolygon, number: Int, preferredHeight: Double, minimumHeight: Double,
                             boardScale k: Double) -> StickerSlotLabel {
        let pole = self.pole(of: piece, precision: 1)
        var height = preferredHeight
        while height > minimumHeight, clearance(number: number, digitHeight: height, boardScale: k) > pole.distance {
            height = max(minimumHeight, height - 2)
        }
        let need = clearance(number: number, digitHeight: height, boardScale: k)
        let centroid = piece.centroid
        if piece.signedDistance(centroid) >= need { return StickerSlotLabel(centre: centroid, digitHeight: height) }
        func along(_ t: Double) -> StickerPoint {
            StickerPoint(x: pole.point.x + t * (centroid.x - pole.point.x), y: pole.point.y + t * (centroid.y - pole.point.y))
        }
        var lo = 0.0, hi = 1.0
        for _ in 0..<12 {
            let t = (lo + hi) / 2
            if piece.signedDistance(along(t)) >= need { lo = t } else { hi = t }
        }
        return StickerSlotLabel(centre: along(lo), digitHeight: height)
    }

    /// The badge helper (§4.5): over a `step`-unit grid of `area` (stage units), the point nearest `corner` (ties by y,
    /// then x) whose distance outside `piece` is at least `clearance` (stage units), for the piece drawn as
    /// stage = origin + scale · local (local = scene units about its centroid). Nil when no grid point clears it.
    public static func clearSpot(outside piece: StickerPolygon, origin: LineMatchPoint, scale: Double,
                                 within area: LineMatchRect, clearance: Double, toward corner: LineMatchPoint,
                                 step: Double = 2) -> LineMatchPoint? {
        clearSpot(outside: piece, origin: origin, scale: scale,
                  candidates: gridCandidates(within: area, toward: corner, step: step), clearance: clearance)
    }

    /// The grid points of `area` (every `step` units from its top-left) nearest `corner` first, ties by y, then x.
    public static func gridCandidates(within area: LineMatchRect, toward corner: LineMatchPoint,
                                      step: Double) -> [LineMatchPoint] {
        guard step > 0, area.width >= 0, area.height >= 0 else { return [] }
        let columns = Int((area.width / step).rounded(.down)) + 1
        let rows = Int((area.height / step).rounded(.down)) + 1
        var candidates: [(d: Double, point: LineMatchPoint)] = []
        candidates.reserveCapacity(columns * rows)
        for row in 0..<rows {
            for column in 0..<columns {
                let point = LineMatchPoint(x: area.x + Double(column) * step, y: area.y + Double(row) * step)
                let dx = point.x - corner.x, dy = point.y - corner.y
                candidates.append((dx * dx + dy * dy, point))
            }
        }
        candidates.sort {
            if $0.d != $1.d { return $0.d < $1.d }
            if $0.point.y != $1.point.y { return $0.point.y < $1.point.y }
            return $0.point.x < $1.point.x
        }
        return candidates.map(\.point)
    }

    /// The first of `candidates` (stage points) at least `clearance` outside the piece drawn at `origin`, `scale`.
    public static func clearSpot(outside piece: StickerPolygon, origin: LineMatchPoint, scale: Double,
                                 candidates: [LineMatchPoint], clearance: Double) -> LineMatchPoint? {
        guard scale > 0 else { return nil }
        let needed = clearance / scale
        for candidate in candidates {
            let local = StickerPoint(x: (candidate.x - origin.x) / scale, y: (candidate.y - origin.y) / scale)
            if -piece.signedDistance(local) >= needed { return candidate }
        }
        return nil
    }
}
