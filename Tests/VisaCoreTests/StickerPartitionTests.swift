import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (design §3.3–§3.14): the fresh cut of every play on real concave silhouettes — exact planar tilings
/// (half-edges paired, zero gaps, zero overlaps, the area to 10⁻⁷), islands handed to a neighbour, the whole-polygon clip's
/// bridges as a negative control, child-ergonomics limits at every card and star, 椰子糖's face kept whole, authored
/// fallback seeds, golden digests (Linux = macOS), shared edges by index and the deal's time budget.
final class StickerPartitionTests {
    private typealias S = StickerTestSupport
    private let catalog = StickerSceneCatalog.builtIn

    func testEveryCutIsAnExactPlanarTiling() {
        var outlines = catalog.scenes.map { ($0.id, $0.silhouette) }
        outlines += [("U", S.u), ("C", S.c), ("comb", S.comb)]
        var cuts = 0, repairs = 0
        for (name, outline) in outlines {
            for count in 5...10 {
                for index in 0..<4 {
                    let seeds = StickerPartitioner.seeds(in: outline, count: count, seed: "tiling-\(index)", salt: name)
                    expectEqual(seeds.count, count)
                    let relax = index % 2 == 0
                    let result = StickerPartitioner.cut(silhouette: outline, seeds: seeds,
                                                        recipe: .exactOnly(pieceCount: count, lloydIterations: 6), relax: relax)
                    guard case .success(let cut) = result else {
                        preconditionFailure("\(name) N=\(count) #\(index): \(result)")
                    }
                    expectEqual(cut.partition.pieceCount, count)
                    let problems = S.tilingProblems(cut.partition)
                    expectTrue(problems.isEmpty, "\(name) N=\(count) #\(index): \(problems)")
                    expectEqual(StickerPartitionValidator.problems(cut.partition, recipe: .exactOnly(pieceCount: count),
                                                                   protected: []), [])
                    cuts += 1
                    repairs += cut.repairs
                }
            }
        }
        expectEqual(cuts, 5 * 6 * 4)
        print("  sticker partition: \(cuts) cuts (race car, fire engine, U, C, comb × N 5–10, raw and Lloyd-relaxed seeds) are exact planar tilings — every directed edge once, its reverse in another piece or on the outline, the outline covered once, simple loops, Σ area within 10⁻⁷, pieces connected; \(repairs) islands handed over on the way")
    }

    func testConcaveSilhouettesNeverYieldTwoIslandPieces() {
        // The adversarial U: the middle seed's cell meets the U in three islands; two are handed to the arms' pieces.
        guard case .success(let u) = StickerPartitioner.cut(silhouette: S.u, seeds: S.uSeeds, recipe: .exactOnly(pieceCount: 3))
        else { preconditionFailure("the adversarial U must cut") }
        expectEqual(u.repairs, 2, "both arm islands were handed over")
        expectTrue(S.tilingProblems(u.partition).isEmpty)
        expectTrue(u.partition.polygons.allSatisfy(\.isSimple), "every piece is one simple loop")
        // C, comb and the fire engine with raw dart seeds: cells spanning two arms are common; every piece stays one loop.
        var repairs: [String: Int] = [:]
        for (name, outline) in [("C", S.c), ("comb", S.comb), ("fireEngine", catalog.scene("fireEngine").silhouette)] {
            for count in 5...10 {
                for index in 0..<6 {
                    let seeds = StickerPartitioner.seeds(in: outline, count: count, seed: "islands-\(index)", salt: name)
                    guard case .success(let cut) = StickerPartitioner.cut(silhouette: outline, seeds: seeds,
                                                                           recipe: .exactOnly(pieceCount: count)) else {
                        preconditionFailure("\(name) N=\(count) #\(index) failed")
                    }
                    expectTrue(cut.partition.polygons.allSatisfy(\.isSimple), "\(name): one loop per piece")
                    expectTrue(S.tilingProblems(cut.partition).isEmpty, "\(name) N=\(count) #\(index)")
                    repairs[name, default: 0] += cut.repairs
                }
            }
        }
        for (name, count) in repairs.sorted(by: { $0.key < $1.key }) { expectTrue(count > 0, "\(name): the repair path ran") }
        print("  sticker partition: the adversarial U hands 2 islands over; C, comb and fire engine (36 cuts each) repair \(repairs.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")) islands — every piece one simple loop")
    }

    func testWholePolygonClipWouldBridge() {
        // The prototype clipped the whole concave silhouette by each bisector (Sutherland–Hodgman): exact only for a convex
        // subject. On the U it joins the middle cell's three islands by zero-width edges along the clip line.
        var pool = StickerVertexPool()
        var pieces: [[Int]] = []
        for i in 0..<3 {
            var cell = S.u.points
            for other in 0..<3 where other != i {
                cell = StickerGeometry.clip(cell, keepingNearer: S.uSeeds[i], than: S.uSeeds[other])
            }
            pieces.append(pool.face(cell) ?? [])
        }
        let bridged = StickerPartition(silhouette: S.u, vertices: pool.points, pieces: pieces)
        let problems = StickerPartitionValidator.problems(bridged, recipe: .exactOnly(pieceCount: 3), protected: [])
        expectTrue(problems.contains(.disconnected), "the bridged cell reads as disconnected: \(problems)")
        expectTrue(problems.contains(.notSimple), "its outline runs over itself: \(problems)")
        expectFalse(bridged.polygon(2).isSimple)
        // The engine's way (convex part ∩ convex cell) keeps the islands apart, so the repair can hand them over.
        let exact = StickerGeometry.clip(S.u, keepingNearer: S.uSeeds[2], than: S.uSeeds[0])
            .flatMap { StickerGeometry.clip($0, keepingNearer: S.uSeeds[2], than: S.uSeeds[1]) }
        expectEqual(exact.count, 3)
        print("  sticker partition: negative control — the prototype's whole-polygon clip on the U bridges the middle cell (validator: \(problems.map(\.rawValue).joined(separator: ", "))); convex ∩ convex keeps its 3 islands apart")
    }

    func testEveryPieceIsChunkyAtEveryCardAndStar() {
        var total = 0, withinEight = 0, repairs = 0, fallbacks = 0
        var rates: [String] = []
        for (card, level) in StickerPuzzleCard.ladder {
            let recipe = card.recipe(level)
            for scene in catalog.scenes {
                var early = 0
                for index in 0..<8 {
                    guard let cut = StickerPartitioner.cut(scene: scene, recipe: recipe, seed: "chunky-\(index)", salt: "test")
                    else { preconditionFailure("\(card) \(level) \(scene.id) #\(index): no cut") }
                    total += 1
                    repairs += cut.repairs
                    if cut.attempt < 0 { fallbacks += 1 } else if cut.attempt < 8 { early += 1 }
                    // Independently: every §3.10 metric of every piece holds for the recipe.
                    let found = StickerPartitionValidator.problems(cut.partition, recipe: recipe, scene: scene)
                    expectEqual(found, [], "\(card) \(level) \(scene.id) #\(index)")
                    let mean = cut.partition.polygons.reduce(0.0) { $0 + $1.area } / Double(recipe.pieceCount) * S.k * S.k
                    for metrics in StickerPartitionValidator.metrics(cut.partition, recipe: recipe, scene: scene) {
                        expectTrue(metrics.area >= recipe.minAreaOfMean * mean * (1 - 1e-9))
                        expectTrue(metrics.inscribedRadius >= recipe.minInscribedRadius)
                        expectTrue(metrics.aspect <= recipe.maxAspect)
                        expectTrue(metrics.isoperimetric >= recipe.minIsoperimetric)
                        expectTrue(metrics.minCutAngleCosine <= recipe.minCutAngleCosine)
                        expectTrue(metrics.minCutEdge >= recipe.minCutEdge)
                        expectTrue(metrics.openingLoss <= recipe.maxOpeningLoss)
                    }
                }
                withinEight += early
                rates.append("\(card.code)\(level.rawValue) \(scene.id) \(early)/8")
            }
        }
        expectEqual(total, 9 * 2 * 8)
        let rate = Double(withinEight) / Double(total)
        expectTrue(rate >= 0.95, "≥ 95% valid within 8 attempts (\(rate))")
        print("  sticker partition: \(total) cuts (9 recipes × 2 real silhouettes × 8 seeds) all valid with every metric checked per piece; \(withinEight) (\(String(format: "%.1f", rate * 100))%) within 8 attempts, \(fallbacks) from fallback seeds, \(repairs) islands repaired — \(rates.joined(separator: ", "))")
    }

    func testProtectedRegionsStayWhole() {
        var checked = 0
        for (card, level) in [(StickerPuzzleCard.bigPieces, ActivityLevel.l1), (.bigPieces, .l2), (.matchNumbers, .l1)] {
            let recipe = card.recipe(level)
            expectTrue(recipe.keepsProtectedRegions)
            for scene in catalog.scenes {
                guard let face = scene.protected.first else { preconditionFailure("\(scene.id) has 椰子糖's face") }
                for index in 0..<8 {
                    guard let cut = StickerPartitioner.cut(scene: scene, recipe: recipe, seed: "face-\(index)", salt: "test")
                    else { preconditionFailure("no cut") }
                    let partition = cut.partition
                    for edge in partition.cutEdges {
                        let distance = StickerGeometry.segmentDistance(face.centre, partition.vertices[edge.from],
                                                                       partition.vertices[edge.to])
                        expectTrue(distance >= face.radius, "\(scene.id) \(card) \(level) #\(index): a cut crosses the face")
                    }
                    // The whole disc lies in one piece.
                    let owner = partition.pieces.indices.filter { partition.polygon($0).contains(face.centre) }
                    expectEqual(owner.count, 1)
                    for step in 0..<16 {
                        let angle = Double(step) * Double.pi / 8
                        let rim = S.point(face.centre.x + face.radius * 0.98 * cos(angle), face.centre.y + face.radius * 0.98 * sin(angle))
                        expectTrue(partition.polygon(owner[0]).contains(rim), "\(scene.id): the face's rim stays in its piece")
                    }
                    checked += 1
                }
            }
        }
        // The looser recipes do not promise it (the validator ignores the face there).
        expectFalse(StickerPuzzleCard.challenge.recipe(.l1).keepsProtectedRegions)
        print("  sticker partition: 大塊塊 ★ / ★★ and 對號碼 ★ — \(checked) cuts keep 椰子糖's face disc whole (no cut edge within it, its rim in one piece)")
    }

    func testFallbackSeedsValidateForEveryScene() throws {
        var checked = 0
        for scene in catalog.scenes {
            for count in StickerSceneCatalog.pieceCounts {
                let seeds = try stickerUnwrap(scene.fallbackSeeds[count])
                expectEqual(seeds.count, count)
                for (card, level) in StickerPuzzleCard.ladder where card.pieceCount(level) == count {
                    let recipe = card.recipe(level)
                    let result = StickerPartitioner.cut(silhouette: scene.silhouette, seeds: seeds, recipe: recipe,
                                                        protected: recipe.keepsProtectedRegions ? scene.protected : [])
                    guard case .success(let cut) = result else {
                        preconditionFailure("\(scene.id) fallbackSeeds[\(count)] fail \(card) \(level): \(result)")
                    }
                    expectTrue(S.tilingProblems(cut.partition).isEmpty)
                    checked += 1
                }
                // With no random attempt at all, the scene's own cut is the authored one (attempt −1).
                let strict = try stickerUnwrap(StickerPuzzleCard.strictestRecipe(pieces: count))
                let noAttempts = StickerCutRecipe(pieceCount: count, lloydIterations: strict.lloydIterations,
                                                  minAreaOfMean: strict.minAreaOfMean, minInscribedRadius: strict.minInscribedRadius,
                                                  maxAspect: strict.maxAspect, minIsoperimetric: strict.minIsoperimetric,
                                                  minCutAngleCosine: strict.minCutAngleCosine, minCutEdge: strict.minCutEdge,
                                                  openingRadius: strict.openingRadius, maxOpeningLoss: strict.maxOpeningLoss,
                                                  keepsProtectedRegions: strict.keepsProtectedRegions, maxAttempts: 0)
                let authored = try stickerUnwrap(StickerPartitioner.cut(scene: scene, recipe: noAttempts, seed: "x", salt: "y"))
                expectEqual(authored.attempt, -1)
            }
        }
        expectEqual(checked, 2 * 9)
        print("  sticker partition: both scenes' authored fallback seeds for 5–10 pieces cut validly under every recipe that deals that count (\(checked) cuts); with no random attempt the scene falls back to them (attempt −1)")
    }

    func testSameSeedSameCutGoldenDigests() throws {
        let goldens: [(scene: String, card: StickerPuzzleCard, level: ActivityLevel, seed: String, digest: UInt64, hex8: String)] = [
            ("raceCar", .bigPieces, .l1, "golden-1", 0xC79C_95A9_0D02_AF65, "170525be"),
            ("fireEngine", .matchNumbers, .l2, "golden-2", 0xF441_2B7A_DC5B_106A, "5f58e774"),
            ("raceCar", .challenge, .l3, "golden-3", 0xC07D_331B_B5C4_EFB8, "f7c5085a")
        ]
        for golden in goldens {
            let scene = catalog.scene(golden.scene)
            let recipe = golden.card.recipe(golden.level)
            let cut = try stickerUnwrap(StickerPartitioner.cut(scene: scene, recipe: recipe, seed: golden.seed, salt: "golden"))
            expectEqual(String(cut.partition.latticeDigest, radix: 16), String(golden.digest, radix: 16),
                        "\(golden.scene) \(golden.seed): lattice digest (must match on Linux and macOS)")
            expectEqual(cut.digest.hex8, golden.hex8)
            let again = try stickerUnwrap(StickerPartitioner.cut(scene: scene, recipe: recipe, seed: golden.seed, salt: "golden"))
            expectEqual(again, cut, "the same seed gives the same cut")
            let other = try stickerUnwrap(StickerPartitioner.cut(scene: scene, recipe: recipe, seed: golden.seed, salt: "other"))
            expectTrue(other.partition.latticeDigest != cut.partition.latticeDigest, "another salt cuts differently")
        }
        print("  sticker partition: three golden cuts reproduce their pinned FNV-1a lattice digests and cut ids (the Mac mini must match); the same seed repeats exactly, another salt does not")
    }

    func testSharedEdgesAreIndexIdentical() throws {
        var pairs = 0
        for scene in catalog.scenes {
            for (card, level) in [(StickerPuzzleCard.bigPieces, ActivityLevel.l2), (.challenge, .l2)] {
                let cut = try stickerUnwrap(StickerPartitioner.cut(scene: scene, recipe: card.recipe(level), seed: "shared", salt: "test"))
                let partition = cut.partition
                for (p, neighbours) in partition.adjacency.enumerated() {
                    for q in neighbours where q > p {
                        let runP = Self.sharedRuns(partition, piece: p, with: q)
                        let runQ = Self.sharedRuns(partition, piece: q, with: p)
                        expectFalse(runP.isEmpty)
                        expectEqual(runP.count, runQ.count, "\(scene.id): \(p)-\(q) runs")
                        for run in runP { expectTrue(runQ.contains(Array(run.reversed())), "\(p)-\(q): the same indices reversed") }
                        pairs += 1
                    }
                }
            }
        }
        print("  sticker partition: \(pairs) neighbouring pairs draw each shared stretch from the very same pooled vertices (one side's run is the other's reversed)")
    }

    /// The maximal runs of vertices along which `piece` borders `other`.
    private static func sharedRuns(_ partition: StickerPartition, piece: Int, with other: Int) -> [[Int]] {
        var owner: [StickerEdge: Int] = [:]
        for (index, loop) in partition.pieces.enumerated() {
            for position in loop.indices { owner[StickerEdge(from: loop[position], to: loop[(position + 1) % loop.count])] = index }
        }
        let loop = partition.pieces[piece]
        let shared = loop.indices.map { owner[StickerEdge(from: loop[($0 + 1) % loop.count], to: loop[$0])] == other }
        guard let start = shared.indices.first(where: { !shared[$0] }) else { return [loop] }
        var runs: [[Int]] = []
        var current: [Int] = []
        for step in 1...loop.count {
            let position = (start + step) % loop.count
            if shared[position] {
                if current.isEmpty { current.append(loop[position]) }
                current.append(loop[(position + 1) % loop.count])
            } else if !current.isEmpty {
                runs.append(current)
                current = []
            }
        }
        if !current.isEmpty { runs.append(current) }
        return runs
    }

    func testValidatorRejectsBrokenPartitions() throws {
        let scene = catalog.scene("raceCar")
        let recipe = StickerPuzzleCard.bigPieces.recipe(.l1)
        let cut = try stickerUnwrap(StickerPartitioner.cut(scene: scene, recipe: recipe, seed: "broken", salt: "test"))
        let good = cut.partition
        func problems(_ partition: StickerPartition, _ recipe: StickerCutRecipe = StickerCutRecipe.exactOnly(pieceCount: 5),
                      protected: [StickerProtectedRegion] = []) -> [StickerPartitionProblem] {
            StickerPartitionValidator.problems(partition, recipe: recipe, protected: protected)
        }
        expectEqual(problems(good, recipe, protected: scene.protected), [])
        // A missing piece leaves a gap; a doubled piece overlaps; a reversed piece is a hole; a moved vertex unpairs.
        let missing = StickerPartition(silhouette: good.silhouette, vertices: good.vertices, pieces: Array(good.pieces.dropLast()))
        let lost = problems(missing)
        expectTrue(lost.contains(.wrongCount) && lost.contains(.unpairedEdge) && lost.contains(.areaMismatch), "\(lost)")
        let doubled = StickerPartition(silhouette: good.silhouette, vertices: good.vertices, pieces: good.pieces + [good.pieces[0]])
        expectTrue(problems(doubled, .exactOnly(pieceCount: 6)).contains(.overlap))
        var reversedPieces = good.pieces
        reversedPieces[1] = reversedPieces[1].reversed()
        let reversed = StickerPartition(silhouette: good.silhouette, vertices: good.vertices, pieces: reversedPieces)
        expectTrue(problems(reversed).contains(.hole))
        var moved = good.vertices
        let interior = Set(good.cutEdges.flatMap { [$0.from, $0.to] })
        let vertex = try stickerUnwrap(good.pieces[0].first { interior.contains($0) })
        moved.append(S.point(moved[vertex].x + 3, moved[vertex].y + 2))
        var split = good.pieces
        split[0] = split[0].map { $0 == vertex ? moved.count - 1 : $0 }
        let unpaired = problems(StickerPartition(silhouette: good.silhouette, vertices: moved, pieces: split))
        expectTrue(unpaired.contains(.unpairedEdge), "\(unpaired)")
        // 椰子糖's face: a disc on a cut edge is crossed.
        let edge = try stickerUnwrap(good.cutEdges.first)
        let a = good.vertices[edge.from], b = good.vertices[edge.to]
        let onCut = StickerProtectedRegion(id: "face", centre: S.point((a.x + b.x) / 2, (a.y + b.y) / 2), radius: 10)
        expectTrue(problems(good, recipe, protected: [onCut]).contains(.protectedRegionCut))
        // Each ergonomic limit, pushed past what the cut has, is reported by its own name.
        func with(_ change: (inout [String: Double]) -> Void) -> StickerCutRecipe {
            var v: [String: Double] = ["area": 0, "r": 0, "aspect": 1e9, "q": 0, "cos": 1, "edge": 0, "loss": 1]
            change(&v)
            return StickerCutRecipe(pieceCount: 5, lloydIterations: 0, minAreaOfMean: v["area"]!, minInscribedRadius: v["r"]!,
                                    maxAspect: v["aspect"]!, minIsoperimetric: v["q"]!, minCutAngleCosine: v["cos"]!,
                                    minCutEdge: v["edge"]!, openingRadius: 18, maxOpeningLoss: v["loss"]!,
                                    keepsProtectedRegions: false)
        }
        let limits: [(StickerPartitionProblem, StickerCutRecipe)] = [
            (.tooSmall, with { $0["area"] = 2 }), (.tooThin, with { $0["r"] = 1_000 }), (.tooLong, with { $0["aspect"] = 1 }),
            (.jagged, with { $0["q"] = 0.99 }), (.sharpCut, with { $0["cos"] = -1 }), (.shortEdge, with { $0["edge"] = 10_000 }),
            (.sliver, with { $0["loss"] = -1 })
        ]
        for (expected, limit) in limits {
            expectEqual(problems(good, limit), [expected], "\(expected.rawValue) alone")
        }
        expectEqual(problems(good, with { _ in }), [])
        print("  sticker partition: the validator names a gap (wrongCount, unpairedEdge, areaMismatch), an overlap, a hole, an unpaired moved vertex, a crossed face and each of the 7 ergonomic limits on its own")
    }

    func testDealBudget() {
        let start = Date()
        var history = StickerPuzzleHistory()
        var count = 0
        for index in 0..<60 {
            let (card, level) = StickerPuzzleCard.ladder[index % 9]
            let question = StickerPuzzleGenerator.make(seed: "budget-\(index)", card: card, level: level, catalog: catalog,
                                                       history: history)
            history.note(question, catalog: catalog)
            expectEqual(question.pieceCount, card.pieceCount(level))
            count += 1
        }
        let seconds = Date().timeIntervalSince(start)
        expectTrue(seconds < 60, "60 deals in \(seconds) s (debug build)")
        print("  sticker partition: \(count) deals (every card and star) in \(String(format: "%.2f", seconds)) s on this machine, debug build (\(String(format: "%.0f", seconds / Double(count) * 1000)) ms per deal)")
    }
}
