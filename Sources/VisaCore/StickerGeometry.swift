import Foundation

// 椰子糖貼紙拼圖 / Coconut Candy's Sticker Puzzles (design §3): the polygon kernel under every sticker cut. Foundation
// only (no AppKit, SwiftUI, CoreGraphics or simd), every type Sendable. Only IEEE basic operations and `squareRoot()`
// run here (both correctly rounded on every platform), never the libm trigonometry, powers or exponentials, so the
// Linux box and the Mac mini compute bit-identical cuts; angles are compared as cosines against literals. Nothing
// iterates a Set or a Dictionary where order matters (Swift seeds its hashing per process): dictionaries are lookups,
// arrays carry every order.

// MARK: - Points and rectangles

/// A point in scene units: the picture is 1600 × 900 units whatever its pixel size (isotropic, so areas and distances
/// mean the same on both axes; y points down, as on screen).
public struct StickerPoint: Sendable, Equatable, Hashable, Codable, Comparable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    /// Lexicographic: the canonical endpoint order for segment crossings (§3.7).
    public static func < (a: StickerPoint, b: StickerPoint) -> Bool { a.x != b.x ? a.x < b.x : a.y < b.y }

    public func distance(to other: StickerPoint) -> Double {
        ((x - other.x) * (x - other.x) + (y - other.y) * (y - other.y)).squareRoot()
    }
}

public struct StickerRect: Sendable, Equatable, Codable {
    public var minX: Double
    public var minY: Double
    public var maxX: Double
    public var maxY: Double

    public init(minX: Double, minY: Double, maxX: Double, maxY: Double) {
        self.minX = minX
        self.minY = minY
        self.maxX = maxX
        self.maxY = maxY
    }

    /// The bounds of `points` (a zero rectangle at the origin when there are none).
    public init(bounding points: [StickerPoint]) {
        guard let first = points.first else {
            self.init(minX: 0, minY: 0, maxX: 0, maxY: 0)
            return
        }
        var rect = StickerRect(minX: first.x, minY: first.y, maxX: first.x, maxY: first.y)
        for point in points {
            rect.minX = min(rect.minX, point.x)
            rect.minY = min(rect.minY, point.y)
            rect.maxX = max(rect.maxX, point.x)
            rect.maxY = max(rect.maxY, point.y)
        }
        self = rect
    }

    public var width: Double { maxX - minX }
    public var height: Double { maxY - minY }
    public var centre: StickerPoint { StickerPoint(x: (minX + maxX) / 2, y: (minY + maxY) / 2) }

    public func contains(_ point: StickerPoint) -> Bool {
        point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
    }

    public func contains(_ other: StickerRect) -> Bool {
        other.minX >= minX && other.maxX <= maxX && other.minY >= minY && other.maxY <= maxY
    }

    public func insetBy(_ amount: Double) -> StickerRect {
        StickerRect(minX: minX + amount, minY: minY + amount, maxX: maxX - amount, maxY: maxY - amount)
    }
}

// MARK: - Polygons

/// A simple polygon with a positive shoelace area (it reads clockwise on screen, where y points down) and no repeated
/// closing point. `init(normalizing:)` drops repeats and exactly collinear points and fixes the orientation.
public struct StickerPolygon: Sendable, Equatable {
    public let points: [StickerPoint]

    public init(normalizing raw: [StickerPoint]) {
        var points = raw
        var changed = true
        while changed {
            changed = false
            // Consecutive repeats (closer than 10⁻⁶), the closing repeat included.
            var kept: [StickerPoint] = []
            for point in points
            where kept.last.map({ $0.distance(to: point) >= StickerGeometry.duplicateTolerance }) ?? true {
                kept.append(point)
            }
            while kept.count > 1, kept[0].distance(to: kept[kept.count - 1]) < StickerGeometry.duplicateTolerance {
                kept.removeLast()
            }
            if kept.count != points.count { changed = true }
            points = kept
            // Exactly collinear vertices add nothing and would make zero-area ears (a spike back counts too).
            var index = 0
            while index < points.count, points.count >= 3 {
                let previous = points[(index + points.count - 1) % points.count]
                let next = points[(index + 1) % points.count]
                if StickerGeometry.isCollinear(previous, points[index], next) {
                    points.remove(at: index)
                    changed = true
                } else {
                    index += 1
                }
            }
        }
        if StickerPolygon.signedArea(points) < 0 { points.reverse() }
        self.points = points
    }

    /// A loop that is already clean and positively oriented (convex parts, fragments and pieces of a partition).
    init(oriented points: [StickerPoint]) {
        self.points = points
    }

    /// Shoelace sum, one antisymmetric term per edge: the two directions of an edge give exact negations, so a shared
    /// edge cancels exactly when neighbouring loops are summed (§3.9).
    static func signedArea(_ points: [StickerPoint]) -> Double {
        guard points.count >= 3 else { return 0 }
        var twice = 0.0
        for index in points.indices {
            let p = points[index], q = points[index + 1 == points.count ? 0 : index + 1]
            twice += p.x * q.y - q.x * p.y
        }
        return twice / 2
    }

    public var count: Int { points.count }

    /// Positive for a normalized polygon (scene units²).
    public var area: Double { StickerPolygon.signedArea(points) }

    /// The area centroid (the vertices' mean for a degenerate polygon).
    public var centroid: StickerPoint {
        guard !points.isEmpty else { return StickerPoint(x: 0, y: 0) }
        var twice = 0.0, cx = 0.0, cy = 0.0
        for index in points.indices {
            let p = points[index], q = points[index + 1 == points.count ? 0 : index + 1]
            let c = p.x * q.y - q.x * p.y
            twice += c
            cx += (p.x + q.x) * c
            cy += (p.y + q.y) * c
        }
        guard twice != 0 else {
            var sx = 0.0, sy = 0.0
            for point in points {
                sx += point.x
                sy += point.y
            }
            return StickerPoint(x: sx / Double(points.count), y: sy / Double(points.count))
        }
        return StickerPoint(x: cx / (3 * twice), y: cy / (3 * twice))
    }

    public var perimeter: Double {
        guard points.count >= 2 else { return 0 }
        var total = 0.0
        for index in points.indices {
            total += points[index].distance(to: points[index + 1 == points.count ? 0 : index + 1])
        }
        return total
    }

    public var bounds: StickerRect { StickerRect(bounding: points) }

    /// Even-odd; points on an edge count as inside.
    public func contains(_ p: StickerPoint) -> Bool {
        guard points.count >= 3 else { return false }
        var inside = false
        for index in points.indices {
            let a = points[index], b = points[index + 1 == points.count ? 0 : index + 1]
            if StickerGeometry.segmentDistanceSquared(p, a, b)
                <= StickerGeometry.onEdgeTolerance * StickerGeometry.onEdgeTolerance {
                return true
            }
            if (a.y > p.y) != (b.y > p.y) {
                let x = a.x + (p.y - a.y) * (b.x - a.x) / (b.y - a.y)
                if p.x < x { inside.toggle() }
            }
        }
        return inside
    }

    /// The distance to the outline: positive inside, negative outside (scene units).
    public func signedDistance(_ p: StickerPoint) -> Double {
        guard points.count >= 2 else { return -Double.greatestFiniteMagnitude }
        var best = Double.greatestFiniteMagnitude
        var inside = false
        for index in points.indices {
            let a = points[index], b = points[index + 1 == points.count ? 0 : index + 1]
            best = min(best, StickerGeometry.segmentDistanceSquared(p, a, b))
            if (a.y > p.y) != (b.y > p.y) {
                let x = a.x + (p.y - a.y) * (b.x - a.x) / (b.y - a.y)
                if p.x < x { inside.toggle() }
            }
        }
        let distance = best.squareRoot()
        return inside || distance <= StickerGeometry.onEdgeTolerance ? distance : -distance
    }

    /// No two edges meet except neighbours at their shared vertex, no edge folds back on its neighbour, and the area is
    /// not zero (O(n²), n ≤ 200).
    public var isSimple: Bool {
        let n = points.count
        guard n >= 3, area != 0 else { return false }
        for i in 0..<n {
            let a = points[i], b = points[(i + 1) % n]
            for j in (i + 1)..<n {
                let c = points[j], d = points[(j + 1) % n]
                if j == i + 1 || (i == 0 && j == n - 1) {
                    // Neighbours share one vertex: they must not overlap along a line.
                    let (shared, p, q) = j == i + 1 ? (b, a, d) : (a, b, c)
                    if StickerGeometry.cross(p, shared, q) == 0
                        && (p.x - shared.x) * (q.x - shared.x) + (p.y - shared.y) * (q.y - shared.y) > 0 {
                        return false
                    }
                    continue
                }
                if StickerGeometry.segmentsIntersect(a, b, c, d) { return false }
            }
        }
        return true
    }

    /// Every turn goes the same way (straight angles allowed) and the outline is simple.
    public var isConvex: Bool {
        let n = points.count
        guard n >= 3 else { return false }
        for index in 0..<n {
            let p = points[(index + n - 1) % n], q = points[index], r = points[(index + 1) % n]
            let ax = q.x - p.x, ay = q.y - p.y, bx = r.x - q.x, by = r.y - q.y
            let turn = ax * by - ay * bx
            let scale = (ax * ax + ay * ay).squareRoot() * (bx * bx + by * by).squareRoot()
            if turn < -1e-9 * scale { return false }
        }
        return isSimple
    }

    /// The same polygon moved by (dx, dy).
    public func translated(dx: Double, dy: Double) -> StickerPolygon {
        StickerPolygon(oriented: points.map { StickerPoint(x: $0.x + dx, y: $0.y + dy) })
    }
}

// MARK: - The kernel

public enum StickerGeometry {
    /// Consecutive points closer than this are one point (scene units).
    public static let duplicateTolerance = 1e-6
    /// A point this close to an edge is on it (inside, for `contains`).
    public static let onEdgeTolerance = 1e-9
    /// Fragments smaller than this (scene units²) are dropped after a clip.
    public static let fragmentAreaTolerance = 1e-9

    public static func cross(_ o: StickerPoint, _ a: StickerPoint, _ b: StickerPoint) -> Double {
        (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
    }

    /// |a b × b c| ≤ 10⁻¹² · |a b| · |b c|: the middle point adds nothing to the outline.
    static func isCollinear(_ a: StickerPoint, _ b: StickerPoint, _ c: StickerPoint) -> Bool {
        let ax = b.x - a.x, ay = b.y - a.y, bx = c.x - b.x, by = c.y - b.y
        let turn = ax * by - ay * bx
        return abs(turn) <= 1e-12 * (ax * ax + ay * ay).squareRoot() * (bx * bx + by * by).squareRoot()
    }

    static func segmentDistanceSquared(_ p: StickerPoint, _ a: StickerPoint, _ b: StickerPoint) -> Double {
        let dx = b.x - a.x, dy = b.y - a.y
        let length = dx * dx + dy * dy
        var t = length > 0 ? ((p.x - a.x) * dx + (p.y - a.y) * dy) / length : 0
        t = min(max(t, 0), 1)
        let qx = a.x + t * dx - p.x, qy = a.y + t * dy - p.y
        return qx * qx + qy * qy
    }

    /// The distance from `p` to the segment a b.
    public static func segmentDistance(_ p: StickerPoint, _ a: StickerPoint, _ b: StickerPoint) -> Double {
        segmentDistanceSquared(p, a, b).squareRoot()
    }

    /// Segments a b and c d share at least one point (touching counts).
    static func segmentsIntersect(_ a: StickerPoint, _ b: StickerPoint, _ c: StickerPoint, _ d: StickerPoint) -> Bool {
        let d1 = cross(c, d, a), d2 = cross(c, d, b), d3 = cross(a, b, c), d4 = cross(a, b, d)
        if ((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) && ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0)) { return true }
        func within(_ p: StickerPoint, _ u: StickerPoint, _ v: StickerPoint) -> Bool {
            p.x >= min(u.x, v.x) && p.x <= max(u.x, v.x) && p.y >= min(u.y, v.y) && p.y <= max(u.y, v.y)
        }
        if d1 == 0 && within(a, c, d) { return true }
        if d2 == 0 && within(b, c, d) { return true }
        if d3 == 0 && within(c, a, b) { return true }
        if d4 == 0 && within(d, a, b) { return true }
        return false
    }

    // MARK: Clipping

    /// Sutherland–Hodgman against one bisector, for a CONVEX subject (§3.7): keeps the part of `convex` nearer `a` than
    /// `b` (ties kept). The crossing point is computed from the lexicographically smaller endpoint, so the same segment met
    /// from either side gives the same bits; the midpoint is commutative, so (a, b) and (b, a) cut on the same line.
    public static func clip(_ convex: [StickerPoint], keepingNearer a: StickerPoint, than b: StickerPoint)
        -> [StickerPoint] {
        let nx = b.x - a.x, ny = b.y - a.y
        let mx = (a.x + b.x) / 2, my = (a.y + b.y) / 2
        var out: [StickerPoint] = []
        out.reserveCapacity(convex.count + 2)
        for index in convex.indices {
            let p = convex[index], q = convex[index + 1 == convex.count ? 0 : index + 1]
            let sp = (p.x - mx) * nx + (p.y - my) * ny
            let sq = (q.x - mx) * nx + (q.y - my) * ny
            if sp <= 0 { out.append(p) }
            if (sp <= 0) != (sq <= 0) {
                let (u, v, su, sv) = p < q ? (p, q, sp, sq) : (q, p, sq, sp)
                let t = su / (su - sv)
                out.append(StickerPoint(x: u.x + t * (v.x - u.x), y: u.y + t * (v.y - u.y)))
            }
        }
        return out
    }

    /// The part of any simple `polygon` nearer `a` than `b`, exactly (§3.5): the convex parts are clipped one by one,
    /// welded and merged, so a disconnected result comes back as separate loops, never joined by zero-width bridges the
    /// way a whole-polygon Sutherland–Hodgman clip joins them.
    public static func clip(_ polygon: StickerPolygon, keepingNearer a: StickerPoint, than b: StickerPoint)
        -> [StickerPolygon] {
        var pool = StickerVertexPool()
        var faces: [[Int]] = []
        for part in convexParts(polygon) {
            let kept = clip(part.points, keepingNearer: a, than: b)
            guard kept.count >= 3, StickerPolygon.signedArea(kept) > fragmentAreaTolerance else { continue }
            if let face = pool.face(kept) { faces.append(face) }
        }
        let split = splitTJunctions(faces, points: pool.points, tolerance: StickerVertexPool.tolerance)
        guard let loops = boundaryLoops(of: split) else { return [] }
        return loops.map { StickerPolygon(oriented: $0.map { pool.points[$0] }) }
    }

    // MARK: Triangulation and convex parts

    /// Ear clipping: n − 2 index triangles (positively oriented), deterministic ear order (lowest index first). Removing
    /// an ear only changes its two neighbours, so the scan resumes one place before it and still finds the lowest ear.
    public static func triangulate(_ polygon: StickerPolygon) -> [[Int]] {
        let points = polygon.points
        guard points.count >= 3 else { return [] }
        var remaining = Array(points.indices)
        var triangles: [[Int]] = []
        triangles.reserveCapacity(points.count - 2)
        var resume = 0

        func isEar(_ position: Int, strict: Bool) -> Bool {
            let count = remaining.count
            let a = points[remaining[(position + count - 1) % count]]
            let b = points[remaining[position]]
            let c = points[remaining[(position + 1) % count]]
            guard cross(a, b, c) > 0 else { return false }
            for other in 0..<count {
                if other == position || other == (position + count - 1) % count || other == (position + 1) % count {
                    continue
                }
                let p = points[remaining[other]]
                let s1 = cross(a, b, p), s2 = cross(b, c, p), s3 = cross(c, a, p)
                if strict ? (s1 >= 0 && s2 >= 0 && s3 >= 0) : (s1 > 0 && s2 > 0 && s3 > 0) { return false }
            }
            return true
        }

        while remaining.count > 3 {
            var found: Int?
            for position in resume..<remaining.count where isEar(position, strict: true) {
                found = position
                break
            }
            if found == nil {
                found = (0..<remaining.count).first { isEar($0, strict: true) }
                    ?? (0..<remaining.count).first { isEar($0, strict: false) }
                    ?? (0..<remaining.count).first {
                        let count = remaining.count
                        return cross(points[remaining[($0 + count - 1) % count]], points[remaining[$0]],
                                     points[remaining[($0 + 1) % count]]) > 0
                    } ?? 0
            }
            let position = found ?? 0
            let count = remaining.count
            triangles.append([remaining[(position + count - 1) % count], remaining[position],
                              remaining[(position + 1) % count]])
            remaining.remove(at: position)
            resume = max(0, position - 1)
        }
        triangles.append(remaining)
        return triangles
    }

    /// Hertel–Mehlhorn: the triangulation's diagonals, in the order they appear, are dropped while both ends stay convex
    /// (≤ 4 × the optimal part count). Typical vehicle silhouettes give 12–30 parts.
    public static func convexParts(_ polygon: StickerPolygon) -> [StickerPolygon] {
        let points = polygon.points
        let triangles = triangulate(polygon)
        guard triangles.count > 1 else {
            return triangles.map { StickerPolygon(oriented: $0.map { points[$0] }) }
        }
        var parts: [[Int]?] = triangles
        var owner: [StickerEdge: Int] = [:]
        var diagonals: [StickerEdge] = []
        for (part, triangle) in triangles.enumerated() {
            for index in 0..<3 {
                let edge = StickerEdge(from: triangle[index], to: triangle[(index + 1) % 3])
                owner[edge] = part
                if owner[StickerEdge(from: edge.to, to: edge.from)] != nil { diagonals.append(edge) }
            }
        }
        for diagonal in diagonals {
            let u = diagonal.from, v = diagonal.to
            guard let a = owner[StickerEdge(from: u, to: v)], let b = owner[StickerEdge(from: v, to: u)], a != b,
                  let first = parts[a], let second = parts[b],
                  let ua = first.firstIndex(of: v), let ub = second.firstIndex(of: u) else { continue }
            // `first` holds u → v and `second` v → u: walk `first` from v round to u, then `second` from u round to v.
            let fromV = Array(first[ua...] + first[..<ua])
            let fromU = Array(second[ub...] + second[..<ub])
            let merged = fromV + fromU.dropFirst().dropLast()
            guard merged.count >= 3 else { continue }
            let afterU = fromU.count > 1 ? fromU[1] : v
            let beforeU = fromV[fromV.count - 2]
            let afterV = fromV.count > 1 ? fromV[1] : u
            let beforeV = fromU[fromU.count - 2]
            guard cross(points[beforeU], points[u], points[afterU]) >= 0,
                  cross(points[beforeV], points[v], points[afterV]) >= 0 else { continue }
            parts[a] = merged
            parts[b] = nil
            for index in merged.indices {
                owner[StickerEdge(from: merged[index], to: merged[(index + 1) % merged.count])] = a
            }
        }
        return parts.compactMap { $0 }.map { StickerPolygon(oriented: $0.map { points[$0] }) }
    }

    // MARK: Shape measures

    /// Andrew's monotone chain, positively oriented, without collinear points.
    public static func convexHull(_ points: [StickerPoint]) -> [StickerPoint] {
        let sorted = points.sorted()
        guard sorted.count >= 3 else { return sorted }
        var lower: [StickerPoint] = []
        for point in sorted {
            while lower.count >= 2, cross(lower[lower.count - 2], lower[lower.count - 1], point) <= 0 { lower.removeLast() }
            lower.append(point)
        }
        var upper: [StickerPoint] = []
        for point in sorted.reversed() {
            while upper.count >= 2, cross(upper[upper.count - 2], upper[upper.count - 1], point) <= 0 { upper.removeLast() }
            upper.append(point)
        }
        return Array(lower.dropLast() + upper.dropLast())
    }

    /// The minimum-area enclosing rectangle over the hull's edge directions (unit vectors via `squareRoot` only, no
    /// angle functions): its long and short sides.
    public static func minimumRectangle(_ points: [StickerPoint]) -> (long: Double, short: Double) {
        let hull = convexHull(points)
        guard hull.count >= 3 else {
            let bounds = StickerRect(bounding: points)
            let side = max(bounds.width, bounds.height, hull.count == 2 ? hull[0].distance(to: hull[1]) : 0)
            return (side, 0)
        }
        var best = (area: Double.greatestFiniteMagnitude, long: 0.0, short: 0.0)
        for index in hull.indices {
            let a = hull[index], b = hull[(index + 1) % hull.count]
            let length = a.distance(to: b)
            guard length > 0 else { continue }
            let ux = (b.x - a.x) / length, uy = (b.y - a.y) / length
            var minS = Double.greatestFiniteMagnitude, maxS = -Double.greatestFiniteMagnitude
            var minT = Double.greatestFiniteMagnitude, maxT = -Double.greatestFiniteMagnitude
            for point in hull {
                let s = point.x * ux + point.y * uy, t = point.y * ux - point.x * uy
                minS = min(minS, s)
                maxS = max(maxS, s)
                minT = min(minT, t)
                maxT = max(maxT, t)
            }
            let w = maxS - minS, h = maxT - minT
            if w * h < best.area { best = (w * h, max(w, h), min(w, h)) }
        }
        return (best.long, best.short)
    }

    /// 4πA / P²: 1 for a disc, π/4 for a square, small for spiky or jagged shapes.
    public static func isoperimetricQuotient(_ polygon: StickerPolygon) -> Double {
        let perimeter = polygon.perimeter
        guard perimeter > 0 else { return 0 }
        return 4 * Double.pi * polygon.area / (perimeter * perimeter)
    }

    // MARK: Raster measures

    /// A grid of square cells; a cell is inside when its centre is (even-odd, scanline fill).
    struct Raster {
        let originX: Double
        let originY: Double
        let cell: Double
        let width: Int
        let height: Int
        var inside: [Bool]

        init(covering bounds: StickerRect, cell: Double, padding: Int) {
            self.init(originX: bounds.minX - Double(padding) * cell, originY: bounds.minY - Double(padding) * cell,
                      cell: cell, width: max(1, Int((bounds.width / cell).rounded(.up)) + 2 * padding),
                      height: max(1, Int((bounds.height / cell).rounded(.up)) + 2 * padding))
        }

        init(originX: Double, originY: Double, cell: Double, width: Int, height: Int) {
            self.originX = originX
            self.originY = originY
            self.cell = cell
            self.width = width
            self.height = height
            inside = Array(repeating: false, count: width * height)
        }

        /// Marks every cell whose centre lies inside `points` (a closed loop).
        mutating func fill(_ points: [StickerPoint]) {
            guard points.count >= 3 else { return }
            var crossings: [Double] = []
            for row in 0..<height {
                let y = originY + (Double(row) + 0.5) * cell
                crossings.removeAll(keepingCapacity: true)
                for index in points.indices {
                    let a = points[index], b = points[index + 1 == points.count ? 0 : index + 1]
                    if (a.y > y) != (b.y > y) { crossings.append(a.x + (y - a.y) * (b.x - a.x) / (b.y - a.y)) }
                }
                crossings.sort()
                var pair = 0
                while pair + 1 < crossings.count {
                    let first = max(0, Int(((crossings[pair] - originX) / cell - 0.5).rounded(.up)))
                    let last = min(width - 1, Int(((crossings[pair + 1] - originX) / cell - 0.5).rounded(.up)) - 1)
                    if first <= last {
                        let start = row * width
                        inside.withUnsafeMutableBufferPointer { buffer in
                            guard let cells = buffer.baseAddress else { return }
                            for column in first...last { cells[start + column] = true }
                        }
                    }
                    pair += 2
                }
            }
        }

        var count: Int {
            inside.withUnsafeBufferPointer { buffer in
                var total = 0
                for flag in buffer where flag { total += 1 }
                return total
            }
        }
    }

    /// 5-7-11 chamfer distance (integers; 5 per cell step) from every cell to the nearest cell whose `target` is `wanted`,
    /// in two passes (pointer loops: this runs for every piece of every attempt).
    static func chamfer(_ target: [Bool], wanted: Bool, width: Int, height: Int) -> [Int32] {
        let far = Int32.max / 4
        var distance = [Int32](repeating: far, count: width * height)
        target.withUnsafeBufferPointer { source in
            distance.withUnsafeMutableBufferPointer { buffer in
                guard let s = source.baseAddress, let d = buffer.baseAddress else { return }
                for index in 0..<(width * height) where s[index] == wanted { d[index] = 0 }
                for y in 0..<height {
                    let row = y * width
                    for x in 0..<width {
                        let i = row + x
                        var best = d[i]
                        if best == 0 { continue }
                        var value: Int32
                        if x >= 1 {
                            value = d[i - 1] &+ 5
                            if value < best { best = value }
                        }
                        if y >= 1 {
                            let up = i - width
                            value = d[up] &+ 5
                            if value < best { best = value }
                            if x >= 1 {
                                value = d[up - 1] &+ 7
                                if value < best { best = value }
                            }
                            if x + 1 < width {
                                value = d[up + 1] &+ 7
                                if value < best { best = value }
                            }
                            if x >= 2 {
                                value = d[up - 2] &+ 11
                                if value < best { best = value }
                            }
                            if x + 2 < width {
                                value = d[up + 2] &+ 11
                                if value < best { best = value }
                            }
                        }
                        if y >= 2 {
                            let up = i - 2 * width
                            if x >= 1 {
                                value = d[up - 1] &+ 11
                                if value < best { best = value }
                            }
                            if x + 1 < width {
                                value = d[up + 1] &+ 11
                                if value < best { best = value }
                            }
                        }
                        d[i] = best
                    }
                }
                var y = height - 1
                while y >= 0 {
                    let row = y * width
                    var x = width - 1
                    while x >= 0 {
                        let i = row + x
                        var best = d[i]
                        if best != 0 {
                            var value: Int32
                            if x + 1 < width {
                                value = d[i + 1] &+ 5
                                if value < best { best = value }
                            }
                            if y + 1 < height {
                                let down = i + width
                                value = d[down] &+ 5
                                if value < best { best = value }
                                if x + 1 < width {
                                    value = d[down + 1] &+ 7
                                    if value < best { best = value }
                                }
                                if x >= 1 {
                                    value = d[down - 1] &+ 7
                                    if value < best { best = value }
                                }
                                if x + 2 < width {
                                    value = d[down + 2] &+ 11
                                    if value < best { best = value }
                                }
                                if x >= 2 {
                                    value = d[down - 2] &+ 11
                                    if value < best { best = value }
                                }
                            }
                            if y + 2 < height {
                                let down = i + 2 * width
                                if x + 1 < width {
                                    value = d[down + 1] &+ 11
                                    if value < best { best = value }
                                }
                                if x >= 1 {
                                    value = d[down - 1] &+ 11
                                    if value < best { best = value }
                                }
                            }
                            d[i] = best
                        }
                        x -= 1
                    }
                    y -= 1
                }
            }
        }
        return distance
    }

    /// The opened cells of `raster`: erosion keeps the inside cells farther than `radius` (5 per cell, rounded down to
    /// `reach`) from every outside cell, and the opening is every inside cell within `reach` of an eroded one.
    static func opened(_ raster: Raster, reach: Int32) -> [Bool] {
        let count = raster.inside.count
        let toOutside = chamfer(raster.inside, wanted: false, width: raster.width, height: raster.height)
        var eroded = [Bool](repeating: false, count: count)
        raster.inside.withUnsafeBufferPointer { inside in
            toOutside.withUnsafeBufferPointer { distance in
                eroded.withUnsafeMutableBufferPointer { out in
                    guard let i = inside.baseAddress, let d = distance.baseAddress, let o = out.baseAddress else { return }
                    for index in 0..<count where i[index] && d[index] > reach { o[index] = true }
                }
            }
        }
        let toEroded = chamfer(eroded, wanted: true, width: raster.width, height: raster.height)
        var opened = [Bool](repeating: false, count: count)
        raster.inside.withUnsafeBufferPointer { inside in
            toEroded.withUnsafeBufferPointer { distance in
                opened.withUnsafeMutableBufferPointer { out in
                    guard let i = inside.baseAddress, let d = distance.baseAddress, let o = out.baseAddress else { return }
                    for index in 0..<count where i[index] && d[index] <= reach { o[index] = true }
                }
            }
        }
        return opened
    }

    static func reach(radius: Double, cell: Double) -> Int32 { Int32((5 * radius / cell).rounded(.down)) }

    /// The area lost by a morphological opening with a disc of `radius`, as a fraction of the polygon's area (§2.1, §3.10):
    /// raster at `cell` units, then two chamfer distance transforms (integers only). Erosion keeps the cells farther than
    /// `radius` from every outside cell; the opening is every inside cell within `radius` of one of those. 1 for a sliver
    /// thinner than the disc, about 0 for a disc, (4 − π) r² / A for a square.
    public static func openingLoss(_ polygon: StickerPolygon, radius: Double, cell: Double) -> Double {
        guard cell > 0, polygon.count >= 3 else { return 1 }
        var raster = Raster(covering: polygon.bounds, cell: cell, padding: 2)
        raster.fill(polygon.points)
        let insideCount = raster.count
        guard insideCount > 0 else { return 1 }
        guard radius > 0 else { return 0 }
        let opening = opened(raster, reach: reach(radius: radius, cell: cell))
        let kept = opening.reduce(0) { $0 + ($1 ? 1 : 0) }
        return Double(insideCount - kept) / Double(insideCount)
    }

    /// The opening loss a cut adds to a piece of `outline` (§3.10 `sliver`): the share of the piece lost by its own
    /// opening, not counting cells the outline itself loses (the outline's thin features, vetted once by the catalog's
    /// 1.5% rule, are not charged again to whichever piece holds them). The piece is rastered on the outline's grid.
    public static func openingLoss(_ polygon: StickerPolygon, discounting outline: StickerOutlineLoss) -> Double {
        let cell = outline.cell
        guard cell > 0, polygon.count >= 3 else { return 1 }
        let bounds = polygon.bounds
        let column = Int(((bounds.minX - outline.originX) / cell).rounded(.down)) - 2
        let row = Int(((bounds.minY - outline.originY) / cell).rounded(.down)) - 2
        var raster = Raster(originX: outline.originX + Double(column) * cell, originY: outline.originY + Double(row) * cell,
                            cell: cell, width: max(1, Int((bounds.width / cell).rounded(.up)) + 5),
                            height: max(1, Int((bounds.height / cell).rounded(.up)) + 5))
        raster.fill(polygon.points)
        let insideCount = raster.count
        guard insideCount > 0 else { return 1 }
        guard outline.reach > 0 else { return 0 }
        let opening = opened(raster, reach: outline.reach)
        var lost = 0
        raster.inside.withUnsafeBufferPointer { inside in
            opening.withUnsafeBufferPointer { open in
                guard let i = inside.baseAddress, let o = open.baseAddress else { return }
                for y in 0..<raster.height {
                    for x in 0..<raster.width {
                        let index = y * raster.width + x
                        if i[index] && !o[index] && !outline.isLost(column: column + x, row: row + y) { lost += 1 }
                    }
                }
            }
        }
        return Double(lost) / Double(insideCount)
    }

    /// Intersection over union of two outlines after moving both centroids to one point and scaling both to one area
    /// (raster at `cell` units of that common size): how alike two silhouettes look (§2.1: ≤ 0.82 for any two scenes).
    public static func alignedIoU(_ first: StickerPolygon, _ second: StickerPolygon, cell: Double = 2) -> Double {
        let common = 300_000.0
        func normalized(_ polygon: StickerPolygon) -> [StickerPoint] {
            let area = abs(polygon.area)
            guard area > 0 else { return [] }
            let c = polygon.centroid, s = (common / area).squareRoot()
            return polygon.points.map { StickerPoint(x: ($0.x - c.x) * s, y: ($0.y - c.y) * s) }
        }
        let a = normalized(first), b = normalized(second)
        guard !a.isEmpty, !b.isEmpty else { return 0 }
        var bounds = StickerRect(bounding: a + b)
        bounds = bounds.insetBy(-cell)
        var ra = Raster(covering: bounds, cell: cell, padding: 1)
        var rb = Raster(covering: bounds, cell: cell, padding: 1)
        ra.fill(a)
        rb.fill(b)
        var both = 0, either = 0
        for index in ra.inside.indices {
            if ra.inside[index] && rb.inside[index] { both += 1 }
            if ra.inside[index] || rb.inside[index] { either += 1 }
        }
        return either == 0 ? 0 : Double(both) / Double(either)
    }

    // MARK: Welding, splitting and merging

    /// Inserts into every edge of `faces` each pooled vertex within `tolerance` of the edge's interior, in order along the
    /// edge (§3.7), so every shared stretch of boundary is the same run of indices on both sides.
    public static func splitTJunctions(_ faces: [[Int]], points: [StickerPoint], tolerance: Double) -> [[Int]] {
        let order = points.indices.sorted { points[$0].x != points[$1].x ? points[$0].x < points[$1].x : $0 < $1 }
        let xs = order.map { points[$0].x }
        let limit = tolerance * tolerance
        return faces.map { face in
            var out: [Int] = []
            out.reserveCapacity(face.count)
            for index in face.indices {
                let u = face[index], v = face[index + 1 == face.count ? 0 : index + 1]
                out.append(u)
                let a = points[u], b = points[v]
                let dx = b.x - a.x, dy = b.y - a.y, length = dx * dx + dy * dy
                guard length > 0 else { continue }
                let low = min(a.x, b.x) - tolerance, high = max(a.x, b.x) + tolerance
                var lo = 0, hi = xs.count
                while lo < hi {
                    let mid = (lo + hi) / 2
                    if xs[mid] < low { lo = mid + 1 } else { hi = mid }
                }
                var inserts: [(t: Double, w: Int)] = []
                var k = lo
                while k < xs.count, xs[k] <= high {
                    let w = order[k]
                    k += 1
                    guard w != u, w != v else { continue }
                    let p = points[w]
                    guard p.y >= min(a.y, b.y) - tolerance, p.y <= max(a.y, b.y) + tolerance else { continue }
                    let t = ((p.x - a.x) * dx + (p.y - a.y) * dy) / length
                    guard t > 0, t < 1 else { continue }
                    let qx = a.x + t * dx - p.x, qy = a.y + t * dy - p.y
                    if qx * qx + qy * qy <= limit { inserts.append((t, w)) }
                }
                if !inserts.isEmpty {
                    inserts.sort { $0.t != $1.t ? $0.t < $1.t : $0.w < $1.w }
                    out += inserts.map(\.w)
                }
            }
            return out
        }
    }

    /// The boundary loops of a union of faces sharing welded vertices (§3.7): an edge whose reverse is also present is
    /// interior and cancels; the rest chain into loops. Nil on an overlap (an edge twice in one direction) or a pinch (a
    /// vertex that starts two boundary edges): the caller rejects the attempt.
    public static func boundaryLoops(of faces: [[Int]]) -> [[Int]]? {
        var directed: [StickerEdge] = []
        for face in faces {
            for index in face.indices {
                directed.append(StickerEdge(from: face[index], to: face[index + 1 == face.count ? 0 : index + 1]))
            }
        }
        let present = Set(directed)
        guard present.count == directed.count else { return nil }
        let boundary = directed.filter { !present.contains(StickerEdge(from: $0.to, to: $0.from)) }
        var next: [Int: Int] = [:]
        for edge in boundary {
            guard next[edge.from] == nil else { return nil }
            next[edge.from] = edge.to
        }
        var loops: [[Int]] = []
        var used = Set<Int>()
        for edge in boundary where !used.contains(edge.from) {
            var loop: [Int] = []
            var vertex = edge.from
            while !used.contains(vertex) {
                used.insert(vertex)
                loop.append(vertex)
                guard let following = next[vertex] else { return nil }
                vertex = following
            }
            guard vertex == edge.from else { return nil }
            loops.append(loop)
        }
        return loops
    }
}

// MARK: - An outline's own thin features

/// The cells an outline loses to its own opening at one disc radius (a raster on the outline's grid), so a piece's
/// sliver measure leaves the outline's thin features out (`StickerGeometry.openingLoss(_:discounting:)`). Computed once
/// per cut and shared by its attempts.
public struct StickerOutlineLoss: Sendable, Equatable {
    public let originX: Double
    public let originY: Double
    public let cell: Double
    public let width: Int
    public let height: Int
    /// Inside cells, and those the opening loses.
    public let insideCount: Int
    public let lostCount: Int
    let reach: Int32
    let lost: [Bool]

    public init(outline: StickerPolygon, radius: Double, cell: Double) {
        var raster = StickerGeometry.Raster(covering: outline.bounds, cell: max(cell, 1e-6), padding: 2)
        raster.fill(outline.points)
        originX = raster.originX
        originY = raster.originY
        self.cell = raster.cell
        width = raster.width
        height = raster.height
        reach = radius > 0 ? StickerGeometry.reach(radius: radius, cell: raster.cell) : 0
        if radius > 0 {
            let opening = StickerGeometry.opened(raster, reach: reach)
            lost = raster.inside.indices.map { raster.inside[$0] && !opening[$0] }
        } else {
            lost = Array(repeating: false, count: raster.inside.count)
        }
        insideCount = raster.count
        lostCount = lost.reduce(0) { $0 + ($1 ? 1 : 0) }
    }

    /// The share of the outline its opening loses (1 for an empty outline).
    public var lossFraction: Double { insideCount > 0 ? Double(lostCount) / Double(insideCount) : 1 }

    /// Cell (column, row) of this grid is inside the outline but outside its opening (false off the grid).
    func isLost(column: Int, row: Int) -> Bool {
        guard column >= 0, column < width, row >= 0, row < height else { return false }
        return lost[row * width + column]
    }
}

// MARK: - Welded vertices

/// A directed edge between two pooled vertices. Hashable for membership tests only; wherever order matters, edges are
/// kept in arrays or sorted by (from, to), never iterated out of a Set.
public struct StickerEdge: Sendable, Hashable, Comparable {
    public let from: Int
    public let to: Int

    public init(from: Int, to: Int) {
        self.from = from
        self.to = to
    }

    public static func < (a: StickerEdge, b: StickerEdge) -> Bool { a.from != b.from ? a.from < b.from : a.to < b.to }
}

/// One shared pool of welded vertices (§3.7): a 1/1024-unit lattice bucket plus its 3 × 3 neighbours, searched for a
/// point within 10⁻⁵ scene units (≈ 5 × 10⁻⁶ stage units: invisible). Indices are handed out in arrival order; the
/// buckets are lookups only, never iterated.
public struct StickerVertexPool: Sendable {
    public static let tolerance = 1e-5
    public static let lattice = 1024.0

    private struct Bucket: Hashable {
        let x: Int64
        let y: Int64
    }

    public private(set) var points: [StickerPoint] = []
    private var buckets: [Bucket: [Int]] = [:]

    public init() {}

    /// The pooled index of `point`: an existing vertex within the tolerance (the lowest index), else a new one.
    public mutating func index(of point: StickerPoint) -> Int {
        let bx = Int64((point.x * StickerVertexPool.lattice).rounded(.down))
        let by = Int64((point.y * StickerVertexPool.lattice).rounded(.down))
        let limit = StickerVertexPool.tolerance * StickerVertexPool.tolerance
        var found: Int?
        for dy in -1...1 {
            for dx in -1...1 {
                for candidate in buckets[Bucket(x: bx + Int64(dx), y: by + Int64(dy))] ?? [] {
                    let other = points[candidate]
                    let ex = other.x - point.x, ey = other.y - point.y
                    if ex * ex + ey * ey <= limit, found.map({ candidate < $0 }) ?? true { found = candidate }
                }
            }
        }
        if let found { return found }
        points.append(point)
        buckets[Bucket(x: bx, y: by), default: []].append(points.count - 1)
        return points.count - 1
    }

    /// A clipped convex fragment as a loop of pooled indices, without consecutive repeats; nil when fewer than three
    /// distinct vertices are left.
    public mutating func face(_ fragment: [StickerPoint]) -> [Int]? {
        var face: [Int] = []
        for point in fragment {
            let index = index(of: point)
            if face.last != index { face.append(index) }
        }
        while face.count > 1, face.first == face.last { face.removeLast() }
        return face.count >= 3 ? face : nil
    }
}
