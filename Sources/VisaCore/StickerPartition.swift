import Foundation

// 椰子糖貼紙拼圖 (design §3.2–§3.14): the fresh cut of every play. Seeds are thrown into the (concave) silhouette, relaxed
// by Lloyd, and each Voronoi cell is cut out of every convex part of the silhouette (convex ∩ convex only, so Sutherland–
// Hodgman is exact). The fragments are welded into one vertex pool, T-junctions are split, each cell's fragments merge by
// edge cancellation, islands are handed to their longest-border neighbour, and the result is checked for exactness (zero
// gaps, zero overlaps, the area to 10⁻⁷) and for child ergonomics (no slivers, needles or strips for a 4-year-old's pen).
// A deal never fails: 24 random attempts, then the scene's authored fallback seeds; the generator moves on to another
// scene only when even those fail (never, for a tested catalog).

/// A planar partition of the silhouette: one shared vertex pool and each piece as a loop of indices, so two neighbours
/// draw their common edge from the very same coordinates.
public struct StickerPartition: Sendable, Equatable {
    public let silhouette: StickerPolygon
    public let vertices: [StickerPoint]
    /// Index loops, positive shoelace area.
    public let pieces: [[Int]]

    public init(silhouette: StickerPolygon, vertices: [StickerPoint], pieces: [[Int]]) {
        self.silhouette = silhouette
        self.vertices = vertices
        self.pieces = pieces
    }

    public var pieceCount: Int { pieces.count }

    public func polygon(_ piece: Int) -> StickerPolygon {
        StickerPolygon(oriented: pieces[piece].map { vertices[$0] })
    }

    public var polygons: [StickerPolygon] { pieces.indices.map(polygon) }

    /// The piece that runs along each directed edge (a lookup; never iterated).
    func edgeOwners() -> [StickerEdge: Int] {
        var owners: [StickerEdge: Int] = [:]
        for (piece, loop) in pieces.enumerated() {
            for index in loop.indices { owners[StickerEdge(from: loop[index], to: loop[(index + 1) % loop.count])] = piece }
        }
        return owners
    }

    /// Pieces sharing an edge of positive length, sorted.
    public var adjacency: [[Int]] {
        let owners = edgeOwners()
        var neighbours: [[Int]] = Array(repeating: [], count: pieces.count)
        for (piece, loop) in pieces.enumerated() {
            for index in loop.indices {
                let reverse = StickerEdge(from: loop[(index + 1) % loop.count], to: loop[index])
                if let other = owners[reverse], other != piece, !neighbours[piece].contains(other) {
                    neighbours[piece].append(other)
                }
            }
        }
        return neighbours.map { $0.sorted() }
    }

    /// Interior edges, each once as (lower index, higher index), sorted: the cut lines.
    public var cutEdges: [StickerEdge] {
        let owners = edgeOwners()
        var edges: [StickerEdge] = []
        for loop in pieces {
            for index in loop.indices {
                let u = loop[index], v = loop[(index + 1) % loop.count]
                if u < v, owners[StickerEdge(from: v, to: u)] != nil { edges.append(StickerEdge(from: u, to: v)) }
            }
        }
        return edges.sorted()
    }

    /// Edges on the silhouette, each once, as directed in their piece, sorted.
    public var boundaryEdges: [StickerEdge] {
        let owners = edgeOwners()
        var edges: [StickerEdge] = []
        for loop in pieces {
            for index in loop.indices {
                let edge = StickerEdge(from: loop[index], to: loop[(index + 1) % loop.count])
                if owners[StickerEdge(from: edge.to, to: edge.from)] == nil { edges.append(edge) }
            }
        }
        return edges.sorted()
    }

    /// FNV-1a 64 over every piece loop's lattice coordinates (1/1024 scene unit): the golden-digest fingerprint (§3.12),
    /// identical on the Linux box and the Mac mini.
    public var latticeDigest: UInt64 {
        var hash: UInt64 = 14_695_981_039_346_656_037
        func mix(_ value: Int64) {
            var bits = UInt64(bitPattern: value)
            for _ in 0..<8 {
                hash ^= bits & 0xFF
                hash &*= 1_099_511_628_211
                bits >>= 8
            }
        }
        mix(Int64(pieces.count))
        for loop in pieces {
            mix(Int64(loop.count))
            for index in loop {
                mix(Int64((vertices[index].x * StickerVertexPool.lattice).rounded()))
                mix(Int64((vertices[index].y * StickerVertexPool.lattice).rounded()))
            }
        }
        return hash
    }
}

/// A disc of the picture no cut may cross when the recipe keeps protected regions (椰子糖's face), scene units.
public struct StickerProtectedRegion: Sendable, Equatable {
    public let id: String
    public let centre: StickerPoint
    public let radius: Double

    public init(id: String, centre: StickerPoint, radius: Double) {
        self.id = id
        self.centre = centre
        self.radius = radius
    }
}

/// Child-ergonomics limits for one card and star (stage units where it says so; §3.10).
public struct StickerCutRecipe: Sendable, Equatable {
    public let pieceCount: Int
    public let lloydIterations: Int
    /// A piece's area ≥ this × the mean piece area.
    public let minAreaOfMean: Double
    /// Stage units (polylabel distance): a pen-sized disc and the slot number fit.
    public let minInscribedRadius: Double
    /// Minimum-rectangle long / short.
    public let maxAspect: Double
    public let minIsoperimetric: Double
    /// cos of the smallest angle allowed at a cut vertex (no `acos` at run time).
    public let minCutAngleCosine: Double
    /// Stage units.
    public let minCutEdge: Double
    /// Stage units.
    public let openingRadius: Double
    public let maxOpeningLoss: Double
    /// 椰子糖's face stays in one piece.
    public let keepsProtectedRegions: Bool
    public let maxAttempts: Int

    /// The opening's raster cell (stage units).
    public static let openingCell = 2.0

    public init(pieceCount: Int, lloydIterations: Int, minAreaOfMean: Double, minInscribedRadius: Double,
                maxAspect: Double, minIsoperimetric: Double, minCutAngleCosine: Double, minCutEdge: Double,
                openingRadius: Double, maxOpeningLoss: Double, keepsProtectedRegions: Bool, maxAttempts: Int = 24) {
        self.pieceCount = pieceCount
        self.lloydIterations = lloydIterations
        self.minAreaOfMean = minAreaOfMean
        self.minInscribedRadius = minInscribedRadius
        self.maxAspect = maxAspect
        self.minIsoperimetric = minIsoperimetric
        self.minCutAngleCosine = minCutAngleCosine
        self.minCutEdge = minCutEdge
        self.openingRadius = openingRadius
        self.maxOpeningLoss = maxOpeningLoss
        self.keepsProtectedRegions = keepsProtectedRegions
        self.maxAttempts = maxAttempts
    }

    /// Exactness only (every ergonomic limit open): tests and the geometry's negative controls.
    public static func exactOnly(pieceCount: Int, lloydIterations: Int = 0) -> StickerCutRecipe {
        StickerCutRecipe(pieceCount: pieceCount, lloydIterations: lloydIterations, minAreaOfMean: 0,
                         minInscribedRadius: 0, maxAspect: .greatestFiniteMagnitude, minIsoperimetric: 0,
                         minCutAngleCosine: 1, minCutEdge: 0, openingRadius: 0, maxOpeningLoss: 1,
                         keepsProtectedRegions: false, maxAttempts: 1)
    }
}

public enum StickerPartitionProblem: String, Sendable, CaseIterable {
    case wrongCount, notSimple, disconnected, hole, pinch, overlap, unpairedEdge, areaMismatch, protectedRegionCut
    case tooSmall, tooThin, tooLong, jagged, sharpCut, shortEdge, sliver
}

public struct StickerPartitionFailure: Error, Sendable, Equatable {
    public let problems: [StickerPartitionProblem]

    public init(_ problems: [StickerPartitionProblem]) {
        self.problems = problems
    }
}

/// One piece's measures; lengths in stage units (scene × k), points in scene units.
public struct StickerPieceMetrics: Sendable, Equatable {
    public let area: Double
    public let centroid: StickerPoint
    public let pole: StickerPoint
    public let inscribedRadius: Double
    public let aspect: Double
    public let isoperimetric: Double
    /// cos of the sharpest convex angle at a vertex on a cut (−1 when there is none).
    public let minCutAngleCosine: Double
    /// The shortest cut edge (infinity when the piece has none).
    public let minCutEdge: Double
    public let openingLoss: Double
}

/// The freshness fingerprint of a cut (§2.4): the piece count and each piece's area centroid rounded to whole scene units,
/// sorted. `hex8` names the cut in item ids.
public struct StickerCutDigest: Sendable, Equatable, Hashable, Codable {
    public let pieceCount: Int
    public let centroids: [StickerPoint]

    public init(pieceCount: Int, centroids: [StickerPoint]) {
        self.pieceCount = pieceCount
        self.centroids = centroids.map { StickerPoint(x: $0.x.rounded(), y: $0.y.rounded()) }.sorted()
    }

    public init(partition: StickerPartition) {
        self.init(pieceCount: partition.pieceCount, centroids: partition.polygons.map(\.centroid))
    }

    /// The mean distance from each of these centroids to the nearest of `other`'s (scene units).
    public func meanNearestDistance(to other: StickerCutDigest) -> Double {
        guard !centroids.isEmpty, !other.centroids.isEmpty else { return .greatestFiniteMagnitude }
        var total = 0.0
        for point in centroids {
            var nearest = Double.greatestFiniteMagnitude
            for candidate in other.centroids { nearest = min(nearest, point.distance(to: candidate)) }
            total += nearest
        }
        return total / Double(centroids.count)
    }

    /// 8 hex digits of FNV-1a over the canonical text (count and whole-unit centroids).
    public var hex8: String {
        var text = "\(pieceCount)"
        for point in centroids { text += "|\(Int(point.x)),\(Int(point.y))" }
        let hash = ActivityChoiceOrder.seedValue(text)
        let low = String(hash & 0xFFFF_FFFF, radix: 16)
        return String(repeating: "0", count: max(0, 8 - low.count)) + low
    }
}

/// A validated cut: the partition, its fingerprint, which attempt made it (0…, or −1 for the scene's authored fallback
/// seeds), how many islands were handed to a neighbour (§3.8) and the seeds of the final Voronoi diagram.
public struct StickerCut: Sendable, Equatable {
    public let partition: StickerPartition
    public let digest: StickerCutDigest
    public let attempt: Int
    public let repairs: Int
    public let seeds: [StickerPoint]

    public init(partition: StickerPartition, attempt: Int, repairs: Int, seeds: [StickerPoint]) {
        self.partition = partition
        self.digest = StickerCutDigest(partition: partition)
        self.attempt = attempt
        self.repairs = repairs
        self.seeds = seeds
    }
}

// MARK: - The partitioner

extension QuestionRNG {
    /// 53 random bits as a double in [0, 1): never `random(in:using:)`, whose algorithm may change between toolchains.
    fileprivate mutating func stickerUnit() -> Double { Double(next() >> 11) * 0x1.0p-53 }
}

public enum StickerPartitioner {
    /// Other seeds stay this far beyond twice a protected disc's radius from its pinned seed (scene units).
    public static let protectedGap = 24.0
    /// A Lloyd centroid that falls outside the silhouette is pulled this far inside (scene units).
    public static let lloydInset = 4.0

    /// A cut of `scene` for `recipe`: up to `maxAttempts` seeded attempts (dart throwing, pinned seeds, Lloyd), then the
    /// scene's authored fallback seeds for the piece count. Nil only when every one of those fails validation: the
    /// generator then deals another scene. `avoiding` (the scene's last cut) steers the darts away from its piece centres,
    /// so a returning scene is cut afresh (§2.4).
    public static func cut(scene: StickerScene, recipe: StickerCutRecipe, seed: String, salt: String,
                           avoiding previous: StickerCutDigest? = nil) -> StickerCut? {
        let protected = recipe.keepsProtectedRegions ? scene.protected : []
        let outline = scene.outlineLoss(for: recipe)
        let avoid = previous?.pieceCount == recipe.pieceCount ? previous?.centroids ?? [] : []
        for attempt in 0..<recipe.maxAttempts {
            var rng = QuestionRNG(seed: seed, salt: "stickerPuzzle.cut.\(scene.id).\(recipe.pieceCount).\(salt).\(attempt)")
            let pinned = Array(protected.prefix(recipe.pieceCount))
            let seeds = dartSeeds(silhouette: scene.silhouette, count: recipe.pieceCount, pinned: pinned, avoiding: avoid,
                                  rng: &rng)
            guard seeds.count == recipe.pieceCount else { continue }
            if case .success(let cut) = cut(silhouette: scene.silhouette, parts: scene.parts, seeds: seeds,
                                            pinned: pinned.count, recipe: recipe, protected: protected, relax: true,
                                            attempt: attempt, outline: outline) {
                return cut
            }
        }
        guard let authored = scene.fallbackSeeds[recipe.pieceCount], authored.count == recipe.pieceCount else { return nil }
        if case .success(let cut) = cut(silhouette: scene.silhouette, parts: scene.parts, seeds: authored, pinned: 0,
                                        recipe: recipe, protected: protected, relax: false, attempt: -1,
                                        outline: outline) {
            return cut
        }
        return nil
    }

    /// The same, from explicit seed points (authored fallback seeds, tests). `relax` runs the recipe's Lloyd rounds with
    /// the first `pinned` seeds fixed; without it the seeds are the final Voronoi sites (an authored cut).
    public static func cut(silhouette: StickerPolygon, seeds: [StickerPoint], pinned: Int = 0, recipe: StickerCutRecipe,
                           protected: [StickerProtectedRegion] = [], relax: Bool = false)
        -> Result<StickerCut, StickerPartitionFailure> {
        cut(silhouette: silhouette, parts: StickerGeometry.convexParts(silhouette), seeds: seeds, pinned: pinned,
            recipe: recipe, protected: protected, relax: relax, attempt: -1, outline: outlineLoss(silhouette, recipe: recipe))
    }

    /// The outline's own opening loss at the recipe's sliver radius (shared by every attempt of a cut).
    static func outlineLoss(_ silhouette: StickerPolygon, recipe: StickerCutRecipe) -> StickerOutlineLoss {
        let k = StickerPuzzleLayout.boardScale
        return StickerOutlineLoss(outline: silhouette, radius: recipe.openingRadius / k, cell: StickerCutRecipe.openingCell / k)
    }

    static func cut(silhouette: StickerPolygon, parts: [StickerPolygon], seeds start: [StickerPoint], pinned: Int,
                    recipe: StickerCutRecipe, protected: [StickerProtectedRegion], relax: Bool, attempt: Int,
                    outline: StickerOutlineLoss) -> Result<StickerCut, StickerPartitionFailure> {
        guard start.count == recipe.pieceCount, start.count >= 1 else { return .failure(StickerPartitionFailure([.wrongCount])) }
        let convex = parts.map(\.points)
        var seeds = start
        if relax {
            let guards = protected.prefix(pinned).map { ($0.centre, 2 * $0.radius + protectedGap) }
            relaxSeeds(&seeds, parts: convex, silhouette: silhouette, pinned: pinned, guards: Array(guards),
                       iterations: recipe.lloydIterations)
        }
        for i in seeds.indices {
            for k in seeds.indices where k > i && seeds[i].distance(to: seeds[k]) < 1 {
                return .failure(StickerPartitionFailure([.overlap]))
            }
        }
        switch build(silhouette: silhouette, cells: fragments(parts: convex, seeds: seeds)) {
        case .failure(let failure):
            return .failure(failure)
        case .success(let built):
            let found = StickerPartitionValidator.problems(built.partition, recipe: recipe, protected: protected,
                                                          outline: outline, stopAtFirst: true)
            guard found.isEmpty else { return .failure(StickerPartitionFailure(found)) }
            return .success(StickerCut(partition: built.partition, attempt: attempt, repairs: built.repairs, seeds: seeds))
        }
    }

    /// The whole silhouette as one piece: the last guard of a deal (unreachable with a tested catalog).
    public static func wholeCut(silhouette: StickerPolygon) -> StickerCut {
        let partition = StickerPartition(silhouette: silhouette, vertices: silhouette.points,
                                         pieces: [Array(silhouette.points.indices)])
        return StickerCut(partition: partition, attempt: -2, repairs: 0, seeds: [silhouette.centroid])
    }

    // MARK: Seeds and Lloyd

    /// `count` dart-thrown seeds inside `silhouette` for (seed, salt), pinned centres first (tests and authoring tools).
    public static func seeds(in silhouette: StickerPolygon, count: Int, pinned: [StickerProtectedRegion] = [],
                             seed: String, salt: String) -> [StickerPoint] {
        var rng = QuestionRNG(seed: seed, salt: "stickerPuzzle.seeds.\(salt)")
        return dartSeeds(silhouette: silhouette, count: count, pinned: Array(pinned.prefix(count)), avoiding: [], rng: &rng)
    }

    /// Dart throwing (§3.6): uniform points in the bounds, kept when inside the silhouette and at least
    /// d = 0.62 · √(area / N) from every kept seed (d shrinks 10% after 400 misses); pinned seeds first, every other seed
    /// at least 2r + 24 from each pinned centre, so the whole protected disc is nearer its own seed than any other. Darts
    /// also keep d / 2 from every point of `avoiding` (the scene's last piece centres; it shrinks with d), so the new
    /// pieces sit between the old ones.
    static func dartSeeds(silhouette: StickerPolygon, count: Int, pinned: [StickerProtectedRegion],
                          avoiding: [StickerPoint], rng: inout QuestionRNG) -> [StickerPoint] {
        var seeds = pinned.map(\.centre)
        let bounds = silhouette.bounds
        var spacing = 0.62 * (max(silhouette.area, 0) / Double(max(count, 1))).squareRoot()
        var misses = 0, draws = 0
        while seeds.count < count, draws < 200_000 {
            draws += 1
            let point = StickerPoint(x: bounds.minX + rng.stickerUnit() * bounds.width,
                                     y: bounds.minY + rng.stickerUnit() * bounds.height)
            var kept = silhouette.contains(point)
            if kept {
                for region in pinned where point.distance(to: region.centre) < 2 * region.radius + protectedGap {
                    kept = false
                    break
                }
            }
            if kept {
                for other in seeds where point.distance(to: other) < spacing {
                    kept = false
                    break
                }
            }
            if kept {
                for old in avoiding where point.distance(to: old) < spacing * 0.6 {
                    kept = false
                    break
                }
            }
            if kept {
                seeds.append(point)
                misses = 0
            } else {
                misses += 1
                if misses >= 400 {
                    spacing *= 0.9
                    misses = 0
                }
            }
        }
        return seeds
    }

    /// Lloyd rounds: every free seed moves to the area-weighted centroid of its fragments; a centroid outside the
    /// silhouette (a concave cell) is pulled toward its largest fragment's pole until it is 4 units inside (12 bisection
    /// steps); a move that would come too near a pinned seed is skipped (the seed keeps its place that round).
    static func relaxSeeds(_ seeds: inout [StickerPoint], parts: [[StickerPoint]], silhouette: StickerPolygon,
                           pinned: Int, guards: [(StickerPoint, Double)], iterations: Int) {
        guard iterations > 0 else { return }
        for _ in 0..<iterations {
            let cells = fragments(parts: parts, seeds: seeds)
            var next = seeds
            for i in seeds.indices where i >= pinned {
                var total = 0.0, cx = 0.0, cy = 0.0
                var largest: [StickerPoint] = []
                var largestArea = 0.0
                for fragment in cells[i] {
                    let polygon = StickerPolygon(oriented: fragment)
                    let area = polygon.area
                    let centroid = polygon.centroid
                    total += area
                    cx += area * centroid.x
                    cy += area * centroid.y
                    if area > largestArea {
                        largestArea = area
                        largest = fragment
                    }
                }
                guard total > 0 else { continue }
                var target = StickerPoint(x: cx / total, y: cy / total)
                if silhouette.signedDistance(target) < lloydInset {
                    let pole = StickerPolylabel.pole(of: StickerPolygon(oriented: largest), precision: 1).point
                    func along(_ t: Double) -> StickerPoint {
                        StickerPoint(x: target.x + t * (pole.x - target.x), y: target.y + t * (pole.y - target.y))
                    }
                    var lo = 0.0, hi = 1.0
                    for _ in 0..<12 {
                        let t = (lo + hi) / 2
                        if silhouette.signedDistance(along(t)) >= lloydInset { hi = t } else { lo = t }
                    }
                    target = along(hi)
                }
                if guards.contains(where: { target.distance(to: $0.0) < $0.1 }) { continue }
                next[i] = target
            }
            seeds = next
        }
    }

    /// Fᵢⱼ = Cⱼ clipped by every bisector (sᵢ, sₖ), k ≠ i, in ascending k; fragments below the area tolerance are dropped.
    /// Because the parts tile the silhouette and the cells tile the plane, the fragments tile the silhouette.
    static func fragments(parts: [[StickerPoint]], seeds: [StickerPoint]) -> [[[StickerPoint]]] {
        var cells: [[[StickerPoint]]] = Array(repeating: [], count: seeds.count)
        for i in seeds.indices {
            for part in parts {
                var polygon = part
                for k in seeds.indices where k != i {
                    polygon = StickerGeometry.clip(polygon, keepingNearer: seeds[i], than: seeds[k])
                    if polygon.count < 3 { break }
                }
                if polygon.count >= 3, StickerPolygon.signedArea(polygon) > StickerGeometry.fragmentAreaTolerance {
                    cells[i].append(polygon)
                }
            }
        }
        return cells
    }

    // MARK: Weld, split, merge, repair

    /// Welds every fragment into one pool, splits T-junctions, merges each cell by edge cancellation, hands every island
    /// of a cell to the neighbour it shares the longest border with (ties to the lower piece), drops collinear vertices of
    /// degree 2 everywhere (both sides lose them together), then renumbers canonically.
    static func build(silhouette: StickerPolygon, cells: [[[StickerPoint]]])
        -> Result<(partition: StickerPartition, repairs: Int), StickerPartitionFailure> {
        var pool = StickerVertexPool()
        var welded: [[Int]] = []
        var cellOf: [Int] = []
        for (cell, fragments) in cells.enumerated() {
            for fragment in fragments {
                if let face = pool.face(fragment) {
                    welded.append(face)
                    cellOf.append(cell)
                }
            }
        }
        let points = pool.points
        let faces = StickerGeometry.splitTJunctions(welded, points: points, tolerance: StickerVertexPool.tolerance)
        var faceOfEdge: [StickerEdge: Int] = [:]
        for (face, loop) in faces.enumerated() {
            for index in loop.indices {
                let edge = StickerEdge(from: loop[index], to: loop[(index + 1) % loop.count])
                guard faceOfEdge[edge] == nil else { return .failure(StickerPartitionFailure([.overlap])) }
                faceOfEdge[edge] = face
            }
        }
        let faceArea = faces.map { StickerPolygon.signedArea($0.map { points[$0] }) }

        // §3.8: a cell with several islands keeps the largest; each other island joins its longest-border neighbour.
        var repairs = 0
        var moved = true
        while moved {
            moved = false
            guard repairs <= faces.count else { return .failure(StickerPartitionFailure([.disconnected])) }
            for cell in cells.indices {
                let members = faces.indices.filter { cellOf[$0] == cell }
                guard members.count > 1 else { continue }
                var root = Dictionary(uniqueKeysWithValues: members.map { ($0, $0) })
                func find(_ face: Int) -> Int {
                    var face = face
                    while let parent = root[face], parent != face { face = parent }
                    return face
                }
                for face in members {
                    let loop = faces[face]
                    for index in loop.indices {
                        let reverse = StickerEdge(from: loop[(index + 1) % loop.count], to: loop[index])
                        if let other = faceOfEdge[reverse], cellOf[other] == cell {
                            let a = find(face), b = find(other)
                            if a != b { root[max(a, b)] = min(a, b) }
                        }
                    }
                }
                var groups: [[Int]] = []
                var groupOfRoot: [Int: Int] = [:]
                for face in members {
                    let top = find(face)
                    if let group = groupOfRoot[top] {
                        groups[group].append(face)
                    } else {
                        groupOfRoot[top] = groups.count
                        groups.append([face])
                    }
                }
                guard groups.count > 1 else { continue }
                let areas = groups.map { $0.reduce(0.0) { $0 + faceArea[$1] } }
                var keep = 0
                for index in groups.indices where areas[index] > areas[keep] { keep = index }
                for (index, group) in groups.enumerated() where index != keep {
                    var shared: [Double] = Array(repeating: 0, count: cells.count)
                    for face in group {
                        let loop = faces[face]
                        for position in loop.indices {
                            let u = loop[position], v = loop[(position + 1) % loop.count]
                            if let other = faceOfEdge[StickerEdge(from: v, to: u)], cellOf[other] != cell {
                                shared[cellOf[other]] += points[u].distance(to: points[v])
                            }
                        }
                    }
                    var best = -1
                    for candidate in shared.indices where shared[candidate] > 0
                        && (best < 0 || shared[candidate] > shared[best]) {
                        best = candidate
                    }
                    guard best >= 0 else { return .failure(StickerPartitionFailure([.disconnected])) }
                    for face in group { cellOf[face] = best }
                    repairs += 1
                }
                moved = true
                break
            }
        }

        var loops: [[Int]] = []
        for cell in cells.indices {
            let members = faces.indices.filter { cellOf[$0] == cell }.map { faces[$0] }
            guard !members.isEmpty else { return .failure(StickerPartitionFailure([.tooSmall])) }
            guard let boundary = StickerGeometry.boundaryLoops(of: members) else {
                return .failure(StickerPartitionFailure([.pinch]))
            }
            guard boundary.count == 1 else {
                let hole = boundary.contains { StickerPolygon.signedArea($0.map { points[$0] }) < 0 }
                return .failure(StickerPartitionFailure([hole ? .hole : .disconnected]))
            }
            loops.append(boundary[0])
        }

        // Collinear vertices of degree 2 (the Voronoi edges' splits on the parts' diagonals) go from every loop at once.
        var neighbours: [[Int]] = Array(repeating: [], count: points.count)
        for loop in loops {
            for index in loop.indices {
                let u = loop[index], v = loop[(index + 1) % loop.count]
                if !neighbours[u].contains(v) { neighbours[u].append(v) }
                if !neighbours[v].contains(u) { neighbours[v].append(u) }
            }
        }
        var removable: [Bool] = Array(repeating: false, count: points.count)
        for vertex in points.indices where neighbours[vertex].count == 2 {
            let a = points[neighbours[vertex][0]], p = points[vertex], b = points[neighbours[vertex][1]]
            let ux = a.x - p.x, uy = a.y - p.y, wx = b.x - p.x, wy = b.y - p.y
            let turn = ux * wy - uy * wx
            let scale = (ux * ux + uy * uy).squareRoot() * (wx * wx + wy * wy).squareRoot()
            removable[vertex] = abs(turn) <= 1e-9 * scale && ux * wx + uy * wy < 0
        }
        loops = loops.map { $0.filter { !removable[$0] } }
        guard loops.allSatisfy({ $0.count >= 3 }) else { return .failure(StickerPartitionFailure([.notSimple])) }

        // Canonical numbering: first appearance over the pieces in order; each loop starts at its lowest index.
        var renumber: [Int] = Array(repeating: -1, count: points.count)
        var vertices: [StickerPoint] = []
        for loop in loops {
            for vertex in loop where renumber[vertex] < 0 {
                renumber[vertex] = vertices.count
                vertices.append(points[vertex])
            }
        }
        let pieces = loops.map { loop -> [Int] in
            let mapped = loop.map { renumber[$0] }
            guard let low = mapped.indices.min(by: { mapped[$0] < mapped[$1] }) else { return mapped }
            return Array(mapped[low...] + mapped[..<low])
        }
        return .success((StickerPartition(silhouette: silhouette, vertices: vertices, pieces: pieces), repairs))
    }
}

// MARK: - The validator

public enum StickerPartitionValidator {
    /// One piece's measures for `recipe`'s opening disc (its opening loss: what the cut adds, §3.10).
    public static func metrics(_ partition: StickerPartition, piece: Int, recipe: StickerCutRecipe) -> StickerPieceMetrics {
        metrics(partition, piece: piece, owners: partition.edgeOwners(), recipe: recipe,
                outline: StickerPartitioner.outlineLoss(partition.silhouette, recipe: recipe))
    }

    /// Every piece's measures for a cut of `scene` (its outline's thin features rastered once, at load).
    public static func metrics(_ partition: StickerPartition, recipe: StickerCutRecipe,
                               scene: StickerScene) -> [StickerPieceMetrics] {
        let owners = partition.edgeOwners()
        let outline = scene.outlineLoss(for: recipe)
        return partition.pieces.indices.map { metrics(partition, piece: $0, owners: owners, recipe: recipe, outline: outline) }
    }

    static func metrics(_ partition: StickerPartition, piece: Int, owners: [StickerEdge: Int],
                        recipe: StickerCutRecipe, outline: StickerOutlineLoss) -> StickerPieceMetrics {
        let k = StickerPuzzleLayout.boardScale
        let polygon = partition.polygon(piece)
        let pole = StickerPolylabel.pole(of: polygon, precision: 1)
        let rectangle = StickerGeometry.minimumRectangle(polygon.points)
        let cut = cutShape(partition, piece: piece, owners: owners)
        let loss = recipe.openingRadius > 0 ? StickerGeometry.openingLoss(polygon, discounting: outline) : 0
        return StickerPieceMetrics(area: polygon.area * k * k, centroid: polygon.centroid, pole: pole.point,
                                   inscribedRadius: pole.distance * k,
                                   aspect: rectangle.short > 0 ? rectangle.long / rectangle.short : .greatestFiniteMagnitude,
                                   isoperimetric: StickerGeometry.isoperimetricQuotient(polygon),
                                   minCutAngleCosine: cut.cosine, minCutEdge: cut.edge * k, openingLoss: loss)
    }

    /// The sharpest convex angle (as its cosine) at the piece's cut vertices, and its shortest cut edge (scene units).
    static func cutShape(_ partition: StickerPartition, piece: Int, owners: [StickerEdge: Int])
        -> (cosine: Double, edge: Double) {
        let loop = partition.pieces[piece]
        let n = loop.count
        var isCut: [Bool] = Array(repeating: false, count: n)
        var shortest = Double.greatestFiniteMagnitude
        for index in 0..<n {
            let u = loop[index], v = loop[(index + 1) % n]
            if let other = owners[StickerEdge(from: v, to: u)], other != piece {
                isCut[index] = true
                shortest = min(shortest, partition.vertices[u].distance(to: partition.vertices[v]))
            }
        }
        var sharpest = -1.0
        for index in 0..<n where isCut[index] || isCut[(index + n - 1) % n] {
            let a = partition.vertices[loop[(index + n - 1) % n]], p = partition.vertices[loop[index]]
            let b = partition.vertices[loop[(index + 1) % n]]
            let ux = a.x - p.x, uy = a.y - p.y, wx = b.x - p.x, wy = b.y - p.y
            let lengths = (ux * ux + uy * uy).squareRoot() * (wx * wx + wy * wy).squareRoot()
            guard lengths > 0 else { continue }
            // Convex corner of a positively oriented loop: the turn from (a → p) to (p → b) is positive.
            let turn = (p.x - a.x) * (b.y - p.y) - (p.y - a.y) * (b.x - p.x)
            guard turn > 1e-9 * lengths else { continue }
            sharpest = max(sharpest, (ux * wx + uy * wy) / lengths)
        }
        return (sharpest, shortest)
    }

    /// Every problem of the partition (in `StickerPartitionProblem` order): exactness first, then 椰子糖's face, then
    /// each piece's ergonomics (§3.9, §3.10).
    public static func problems(_ partition: StickerPartition, recipe: StickerCutRecipe,
                                protected: [StickerProtectedRegion]) -> [StickerPartitionProblem] {
        problems(partition, recipe: recipe, protected: protected,
                 outline: StickerPartitioner.outlineLoss(partition.silhouette, recipe: recipe), stopAtFirst: false)
    }

    /// Every problem of a cut of `scene`: its face when the recipe keeps it, its outline's cached thin features.
    public static func problems(_ partition: StickerPartition, recipe: StickerCutRecipe,
                                scene: StickerScene) -> [StickerPartitionProblem] {
        problems(partition, recipe: recipe, protected: recipe.keepsProtectedRegions ? scene.protected : [],
                 outline: scene.outlineLoss(for: recipe), stopAtFirst: false)
    }

    /// `stopAtFirst` returns after the first problem, cheapest checks first (the partitioner's fail-fast path).
    static func problems(_ partition: StickerPartition, recipe: StickerCutRecipe, protected: [StickerProtectedRegion],
                         outline: StickerOutlineLoss, stopAtFirst: Bool) -> [StickerPartitionProblem] {
        var found: [StickerPartitionProblem] = []
        func note(_ problem: StickerPartitionProblem) -> Bool {
            if !found.contains(problem) { found.append(problem) }
            return stopAtFirst
        }
        func sorted() -> [StickerPartitionProblem] {
            StickerPartitionProblem.allCases.filter(found.contains)
        }
        let silhouetteArea = partition.silhouette.area
        if partition.pieceCount != recipe.pieceCount, note(.wrongCount) { return sorted() }
        guard partition.pieceCount > 0 else { return sorted() }

        // Each piece: one simple loop, no vertex twice, a positive area.
        var total = 0.0
        for loop in partition.pieces {
            if loop.count < 3 {
                if note(.notSimple) { return sorted() }
                continue
            }
            if Set(loop).count != loop.count, note(.pinch) { return sorted() }
            let polygon = StickerPolygon(oriented: loop.map { partition.vertices[$0] })
            let area = polygon.area
            total += area
            if area < 0, note(.hole) { return sorted() }
            if !polygon.isSimple, note(.notSimple) { return sorted() }
        }

        // Half-edge pairing: no directed edge twice; an edge whose reverse is in the same piece is a zero-width bridge
        // (the islands a whole-polygon clip would join); every unpaired edge lies on the silhouette, and together they
        // chain into exactly one loop with the silhouette's area.
        var owners: [StickerEdge: Int] = [:]
        var overlap = false
        for (piece, loop) in partition.pieces.enumerated() {
            for index in loop.indices {
                let edge = StickerEdge(from: loop[index], to: loop[(index + 1) % loop.count])
                if owners[edge] != nil { overlap = true }
                owners[edge] = piece
            }
        }
        if overlap, note(.overlap) { return sorted() }
        var bridged = false
        var boundary: [StickerEdge] = []
        for (piece, loop) in partition.pieces.enumerated() {
            for index in loop.indices {
                let edge = StickerEdge(from: loop[index], to: loop[(index + 1) % loop.count])
                if let other = owners[StickerEdge(from: edge.to, to: edge.from)] {
                    if other == piece { bridged = true }
                } else {
                    boundary.append(edge)
                }
            }
        }
        if bridged, note(.disconnected) { return sorted() }
        let shape = partition.silhouette
        let tolerance = 1e-6
        func onOutline(_ point: StickerPoint) -> Bool { abs(shape.signedDistance(point)) <= tolerance }
        var stray = false
        for edge in boundary {
            let a = partition.vertices[edge.from], b = partition.vertices[edge.to]
            if !onOutline(a) || !onOutline(b) || !onOutline(StickerPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)) {
                stray = true
                break
            }
        }
        if !stray {
            var next: [Int: Int] = [:]
            for edge in boundary {
                if next[edge.from] != nil { stray = true }
                next[edge.from] = edge.to
            }
            if !stray, let first = boundary.first {
                var loop: [Int] = [first.from]
                var vertex = next[first.from] ?? first.from
                while vertex != first.from, loop.count <= boundary.count {
                    loop.append(vertex)
                    guard let following = next[vertex] else { break }
                    vertex = following
                }
                let area = StickerPolygon.signedArea(loop.map { partition.vertices[$0] })
                if loop.count != boundary.count || abs(area - silhouetteArea) > 1e-7 * abs(silhouetteArea) { stray = true }
            } else if boundary.isEmpty {
                stray = true
            }
        }
        if stray, note(.unpairedEdge) { return sorted() }
        if abs(total - silhouetteArea) > 1e-7 * abs(silhouetteArea), note(.areaMismatch) { return sorted() }

        // The pieces form one connected board.
        let adjacency = partition.adjacency
        var reached: [Bool] = Array(repeating: false, count: partition.pieceCount)
        var stack = [0]
        reached[0] = true
        while let piece = stack.popLast() {
            for other in adjacency[piece] where !reached[other] {
                reached[other] = true
                stack.append(other)
            }
        }
        if reached.contains(false), note(.disconnected) { return sorted() }

        // 椰子糖's face: no cut edge comes within a protected disc.
        if recipe.keepsProtectedRegions {
            for edge in partition.cutEdges {
                let a = partition.vertices[edge.from], b = partition.vertices[edge.to]
                if protected.contains(where: { StickerGeometry.segmentDistance($0.centre, a, b) < $0.radius }) {
                    if note(.protectedRegionCut) { return sorted() }
                    break
                }
            }
        }

        // Ergonomics, cheapest first.
        let k = StickerPuzzleLayout.boardScale
        let mean = total / Double(partition.pieceCount)
        let polygons = partition.polygons
        for polygon in polygons where polygon.area < recipe.minAreaOfMean * mean {
            if note(.tooSmall) { return sorted() }
            break
        }
        for piece in partition.pieces.indices {
            let cut = cutShape(partition, piece: piece, owners: owners)
            if cut.edge * k < recipe.minCutEdge, note(.shortEdge) { return sorted() }
            if cut.cosine > recipe.minCutAngleCosine, note(.sharpCut) { return sorted() }
        }
        for polygon in polygons {
            let rectangle = StickerGeometry.minimumRectangle(polygon.points)
            if rectangle.short <= 0 || rectangle.long / rectangle.short > recipe.maxAspect {
                if note(.tooLong) { return sorted() }
                break
            }
        }
        for polygon in polygons where StickerGeometry.isoperimetricQuotient(polygon) < recipe.minIsoperimetric {
            if note(.jagged) { return sorted() }
            break
        }
        for polygon in polygons where StickerPolylabel.pole(of: polygon, precision: 1).distance * k < recipe.minInscribedRadius {
            if note(.tooThin) { return sorted() }
            break
        }
        if recipe.openingRadius > 0 {
            for polygon in polygons where StickerGeometry.openingLoss(polygon, discounting: outline) > recipe.maxOpeningLoss {
                if note(.sliver) { return sorted() }
                break
            }
        }
        return sorted()
    }
}
