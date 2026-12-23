import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (design §3): the pure-Swift polygon kernel — area, centroid, orientation and containment, the exact
/// convex half-plane clip with canonical crossings, ear clipping and Hertel–Mehlhorn parts on the real concave vehicle
/// silhouettes, shape measures, polylabel, the raster opening, welding / T-junction splitting / edge-cancelling merge, and
/// the source guard that keeps libm and toolchain randomness out of the deal path.
final class StickerGeometryTests {
    private typealias S = StickerTestSupport

    func testAreaCentroidOrientationAndContainment() {
        let square = S.polygon([(0, 0), (100, 0), (100, 100), (0, 100)])
        expectEqual(square.area, 10_000)
        expectEqual(square.centroid, S.point(50, 50))
        expectEqual(square.perimeter, 400)
        expectEqual(square.bounds, StickerRect(minX: 0, minY: 0, maxX: 100, maxY: 100))
        // Either orientation normalizes to a positive area; repeats and exactly collinear points go.
        let reversed = S.polygon([(0, 100), (100, 100), (100, 0), (0, 0)])
        expectEqual(reversed.area, 10_000)
        let messy = S.polygon([(0, 0), (50, 0), (100, 0), (100, 0), (100, 100), (0, 100), (0, 50), (0, 0)])
        expectEqual(messy.count, 4, "repeats and collinear points dropped")
        expectEqual(messy.area, 10_000)
        // The L: area and the composite centroid (rects 20000 @ (100, 50) and 10000 @ (50, 150)).
        expectEqual(S.l.area, 30_000)
        expectEqual(S.l.centroid.x, 250_000.0 / 3_000, accuracy: 1e-9)
        expectEqual(S.l.centroid.y, 250_000.0 / 3_000, accuracy: 1e-9)
        // Containment: vertices and edges are inside, the L's and the plus's notches outside.
        for vertex in S.l.points { expectTrue(S.l.contains(vertex), "vertex \(vertex)") }
        expectTrue(S.l.contains(S.point(150, 100)), "on an edge")
        expectTrue(S.l.contains(S.point(50, 150)))
        expectFalse(S.l.contains(S.point(150, 150)), "the notch")
        expectTrue(S.plus.contains(S.point(150, 150)))
        for notch in [S.point(50, 50), S.point(250, 50), S.point(50, 250), S.point(250, 250)] {
            expectFalse(S.plus.contains(notch), "plus notch \(notch)")
        }
        expectEqual(S.plus.area, 50_000)
        // Signed distance: positive inside, negative outside.
        expectEqual(square.signedDistance(S.point(50, 50)), 50, accuracy: 1e-12)
        expectEqual(square.signedDistance(S.point(150, 50)), -50, accuracy: 1e-12)
        expectEqual(S.l.signedDistance(S.point(150, 150)), -50, accuracy: 1e-12)
        // Simple and convex.
        expectTrue(square.isSimple && square.isConvex)
        expectTrue(S.l.isSimple && !S.l.isConvex)
        let bowTie = StickerPolygon(normalizing: [S.point(0, 0), S.point(100, 100), S.point(100, 0), S.point(0, 100)])
        expectFalse(bowTie.isSimple, "a self-intersecting outline is not simple")
        for scene in StickerSceneCatalog.builtIn.scenes {
            expectTrue(scene.silhouette.isSimple && scene.silhouette.area > 0, scene.id)
            expectFalse(scene.silhouette.isConvex, "\(scene.id) is concave")
        }
        print("  sticker geometry: square, L (centroid 83.3), plus and bow-tie — areas, centroids, orientation fixed, repeats and collinear points dropped, notches outside, edges inside, signed distances; both vehicle silhouettes simple and concave")
    }

    func testHalfPlaneClipConservesArea() {
        let convexes = [S.polygon([(0, 0), (100, 0), (100, 100), (0, 100)]),
                        S.polygon([(10, 0), (90, 0), (130, 40), (130, 90), (90, 130), (40, 130), (0, 90), (0, 40)]),
                        S.polygon([(0, 0), (300, 40), (120, 260)])]
        var rng = QuestionRNG(seed: "clip", salt: "sticker.geometry")
        var checked = 0
        for polygon in convexes {
            let area = polygon.area
            for _ in 0..<334 {
                let a = S.point(65 + 120 * rng.signedUnit(), 65 + 120 * rng.signedUnit())
                var b = S.point(65 + 120 * rng.signedUnit(), 65 + 120 * rng.signedUnit())
                if a == b { b.x += 1 }
                let near = StickerGeometry.clip(polygon.points, keepingNearer: a, than: b)
                let far = StickerGeometry.clip(polygon.points, keepingNearer: b, than: a)
                let sum = StickerPolygon(normalizing: near).area + StickerPolygon(normalizing: far).area
                expectEqual(sum, area, accuracy: 1e-12 * area * 10)
                for part in [near, far] where part.count >= 3 {
                    let clean = StickerPolygon(normalizing: part)
                    if clean.count >= 3 { expectTrue(clean.isConvex, "a clipped convex polygon stays convex") }
                }
                checked += 1
            }
        }
        expectEqual(checked, 1_002)
        print("  sticker geometry: \(checked) seeded half-planes over three convex polygons — the two sides' areas sum to the whole within 10⁻¹¹, every clipped side convex")
    }

    func testCanonicalIntersectionsAreBitIdentical() {
        // Two squares share the edge x = 100; each meets it from its own side, in opposite directions.
        let left = [S.point(0, 0), S.point(100, 0), S.point(100, 100), S.point(0, 100)]
        let right = [S.point(100, 0), S.point(200, 0), S.point(200, 100), S.point(100, 100)]
        var rng = QuestionRNG(seed: "canonical", salt: "sticker.geometry")
        var crossings = 0
        for _ in 0..<200 {
            let a = S.point(100 + 90 * rng.signedUnit(), 50 + 90 * rng.signedUnit())
            let b = S.point(100 + 90 * rng.signedUnit(), 50 + 90 * rng.signedUnit())
            guard a != b else { continue }
            for (p, q) in [(a, b), (b, a)] {
                let fromLeft = StickerGeometry.clip(left, keepingNearer: p, than: q).filter { $0.x == 100 && $0.y > 0 && $0.y < 100 }
                let fromRight = StickerGeometry.clip(right, keepingNearer: p, than: q).filter { $0.x == 100 && $0.y > 0 && $0.y < 100 }
                // Wherever both sides cut the shared edge, they computed the very same bits.
                for point in fromLeft where !fromRight.isEmpty {
                    expectTrue(fromRight.contains(point), "crossing \(point) differs between the two sides")
                    crossings += 1
                }
            }
        }
        expectTrue(crossings > 50, "the shared edge was crossed (\(crossings))")
        print("  sticker geometry: \(crossings) crossings of a shared edge met from both sides (both bisector directions) are bit-identical (==, no tolerance)")
    }

    func testEarClippingAndConvexPartsTileEverySilhouette() throws {
        let fixture = try StickerSceneCatalog.load(url: S.fixture)
        var outlines = StickerSceneCatalog.builtIn.scenes.map { ($0.id, $0.silhouette) }
        outlines += fixture.scenes.map { ("fixture " + $0.id, $0.silhouette) }
        outlines += [("U", S.u), ("C", S.c), ("comb", S.comb), ("L", S.l), ("plus", S.plus)]
        var partCounts: [String] = []
        for (name, outline) in outlines {
            let triangles = StickerGeometry.triangulate(outline)
            expectEqual(triangles.count, outline.count - 2, "\(name): n − 2 triangles")
            var area = 0.0
            for triangle in triangles {
                let polygon = StickerPolygon(normalizing: triangle.map { outline.points[$0] })
                let raw = StickerGeometry.cross(outline.points[triangle[0]], outline.points[triangle[1]], outline.points[triangle[2]])
                expectTrue(raw > 0, "\(name): every ear is positively oriented")
                area += polygon.area
            }
            expectEqual(area, outline.area, accuracy: 1e-9 * outline.area)
            let parts = StickerGeometry.convexParts(outline)
            expectTrue(parts.allSatisfy(\.isConvex), "\(name): every part convex")
            expectEqual(parts.reduce(0.0) { $0 + $1.area }, outline.area, accuracy: 1e-9 * outline.area)
            expectTrue(parts.count <= triangles.count && parts.count >= 1, "\(name): parts ≤ triangles")
            partCounts.append("\(name) \(outline.count) pts → \(parts.count) parts")
        }
        // The deterministic order: the same outline gives the same triangles every time.
        expectEqual(StickerGeometry.triangulate(StickerSceneCatalog.builtIn.scenes[0].silhouette),
                    StickerGeometry.triangulate(StickerSceneCatalog.builtIn.scenes[0].silhouette))
        print("  sticker geometry: ear clipping gives n − 2 positive ears and Hertel–Mehlhorn convex parts tiling every outline exactly — \(partCounts.joined(separator: ", "))")
    }

    func testMinimumRectangleAndQuotient() {
        // A 100 × 50 rectangle turned by the 3-4-5 angle (integer corners).
        let turned = [S.point(0, 0), S.point(60, 80), S.point(20, 110), S.point(-40, 30)]
        let rectangle = StickerGeometry.minimumRectangle(turned)
        expectEqual(rectangle.long, 100, accuracy: 1e-9)
        expectEqual(rectangle.short, 50, accuracy: 1e-9)
        expectEqual(rectangle.long / rectangle.short, 2, accuracy: 1e-12)
        let hull = StickerGeometry.convexHull(turned + [S.point(10, 40), S.point(20, 50)])
        expectEqual(hull.count, 4, "interior points are not on the hull")
        expectTrue(StickerPolygon(normalizing: hull).isConvex)
        let square = S.polygon([(0, 0), (100, 0), (100, 100), (0, 100)])
        expectEqual(StickerGeometry.isoperimetricQuotient(square), Double.pi / 4, accuracy: 1e-12)
        let bar = S.polygon([(0, 0), (100, 0), (100, 5), (0, 5)])
        expectTrue(StickerGeometry.isoperimetricQuotient(bar) < 0.2, "a thin bar is jagged")
        let disc = StickerPolygon(normalizing: (0..<128).map {
            let angle = 2 * Double.pi * Double($0) / 128
            return S.point(500 + 200 * cos(angle), 500 + 200 * sin(angle))
        })
        expectTrue(StickerGeometry.isoperimetricQuotient(disc) > 0.99)
        let ratio = StickerGeometry.minimumRectangle(disc.points)
        expectEqual(ratio.long / ratio.short, 1, accuracy: 0.01)
        print("  sticker geometry: minimum rectangle of a 3-4-5-turned 100 × 50 is exactly 2 : 1; hull drops interior points; Q(square) = π/4, Q(bar) < 0.2, Q(disc) > 0.99")
    }

    func testPolylabelMatchesBruteForce() throws {
        var shapes: [(String, StickerPolygon)] = [
            ("square", S.polygon([(0, 0), (300, 0), (300, 300), (0, 300)])),
            ("rectangle", S.polygon([(0, 0), (400, 0), (400, 120), (0, 120)])),
            ("triangle", S.polygon([(0, 0), (300, 40), (120, 260)])),
            ("L", S.l), ("plus", S.plus),
            ("U", S.polygon([(0, 0), (90, 0), (90, 200), (210, 200), (210, 0), (300, 0), (300, 300), (0, 300)]))
        ]
        let scene = StickerSceneCatalog.builtIn.scene("fireEngine")
        let cut = try stickerUnwrap(StickerPartitioner.cut(scene: scene, recipe: StickerPuzzleCard.matchNumbers.recipe(.l1),
                                                           seed: "polylabel", salt: "test"))
        shapes += (0..<6).map { ("fire piece \($0)", cut.partition.polygon($0)) }
        for (name, shape) in shapes {
            let pole = StickerPolylabel.pole(of: shape, precision: 1)
            expectTrue(shape.contains(pole.point), "\(name): the pole is inside")
            expectEqual(pole.distance, shape.signedDistance(pole.point), accuracy: 1e-9)
            let bounds = shape.bounds
            var best = -Double.greatestFiniteMagnitude
            var y = bounds.minY
            while y <= bounds.maxY {
                var x = bounds.minX
                while x <= bounds.maxX {
                    best = max(best, shape.signedDistance(S.point(x, y)))
                    x += 2
                }
                y += 2
            }
            expectTrue(pole.distance >= best - 1, "\(name): polylabel \(pole.distance) vs grid \(best)")
            expectTrue(pole.distance <= best + 2, "\(name): never beyond the true best")
        }
        print("  sticker geometry: polylabel on \(shapes.count) polygons (6 real fire-engine pieces among them) is inside and within its 1-unit precision of a brute-force 2-unit grid")
    }

    func testRasterOpeningLoss() {
        let bar = S.polygon([(0, 0), (400, 0), (400, 20), (0, 20)])
        expectEqual(StickerGeometry.openingLoss(bar, radius: 15, cell: 1), 1, "a bar thinner than the disc is all lost")
        let square = S.polygon([(0, 0), (200, 0), (200, 200), (0, 200)])
        let expected = (4 - Double.pi) * 30 * 30 / 40_000
        let measured = StickerGeometry.openingLoss(square, radius: 30, cell: 1)
        expectEqual(measured, expected, accuracy: 0.2 * expected)
        let disc = StickerPolygon(normalizing: (0..<96).map {
            let angle = 2 * Double.pi * Double($0) / 96
            return S.point(300 + 150 * cos(angle), 300 + 150 * sin(angle))
        })
        expectTrue(StickerGeometry.openingLoss(disc, radius: 30, cell: 1) < 0.005, "a disc keeps (almost) everything")
        expectEqual(StickerGeometry.openingLoss(square, radius: 0, cell: 1), 0)
        // What a cut adds: an outline's own thin spike is not charged to its piece, a thin strip made by a cut is.
        let spiked = S.polygon([(0, 0), (300, 0), (300, 300), (160, 300), (160, 420), (140, 420), (140, 300), (0, 300)])
        let outline = StickerOutlineLoss(outline: spiked, radius: 30, cell: 2)
        expectTrue(outline.lossFraction > 0.02, "the spike is the outline's own thin feature")
        expectTrue(StickerGeometry.openingLoss(spiked, radius: 30, cell: 2) > 0.02)
        expectTrue(StickerGeometry.openingLoss(spiked, discounting: outline) < 0.003, "not charged to the piece holding it")
        let strip = S.polygon([(0, 0), (300, 0), (300, 25), (0, 25)])
        expectTrue(StickerGeometry.openingLoss(strip, discounting: outline) > 0.9, "a cut-made strip is a sliver")
        print("  sticker geometry: raster opening (two 5-7-11 chamfer passes, integers) — bar 100%, square \(String(format: "%.4f", measured)) vs (4 − π)r²/A \(String(format: "%.4f", expected)), disc ≈ 0; the outline's own spike is discounted, a cut-made strip is not")
    }

    func testWeldSplitMergeAndTheExactConcaveClip() {
        var pool = StickerVertexPool()
        let a = pool.index(of: S.point(100, 100))
        expectEqual(pool.index(of: S.point(100 + 5e-6, 100 - 5e-6)), a, "within 10⁻⁵: the same vertex")
        let b = pool.index(of: S.point(100 + 2e-5, 100))
        expectTrue(b != a, "beyond 10⁻⁵: a new vertex")
        expectEqual(pool.points.count, 2)
        // A T-junction: the left square's edge carries the right squares' shared corner (100, 50).
        let points = [S.point(0, 0), S.point(100, 0), S.point(100, 100), S.point(0, 100), S.point(200, 0), S.point(200, 50),
                      S.point(100, 50), S.point(200, 100)]
        let faces = [[0, 1, 2, 3], [1, 4, 5, 6], [6, 5, 7, 2]]
        let split = StickerGeometry.splitTJunctions(faces, points: points, tolerance: StickerVertexPool.tolerance)
        expectEqual(split[0], [0, 1, 6, 2, 3], "the T-junction is inserted in order along the edge")
        expectEqual(StickerGeometry.boundaryLoops(of: split)?.count, 1, "after the split: one outer loop")
        expectNil(StickerGeometry.boundaryLoops(of: faces))
        expectNil(StickerGeometry.boundaryLoops(of: [[0, 1, 2], [0, 1, 6]]))
        expectNil(StickerGeometry.boundaryLoops(of: [[0, 1, 6], [6, 5, 7]]))
        // The exact concave clip: the U's middle cell comes back as three separate loops, never bridged.
        let seeds = S.uSeeds
        let loops = StickerGeometry.clip(S.u, keepingNearer: seeds[2], than: seeds[0])
            .flatMap { StickerGeometry.clip($0, keepingNearer: seeds[2], than: seeds[1]) }
        expectEqual(loops.count, 3)
        expectTrue(loops.allSatisfy(\.isSimple))
        let kept = loops.reduce(0.0) { $0 + $1.area }
        let other = [0, 1].map { i in
            StickerGeometry.clip(S.u, keepingNearer: seeds[i], than: seeds[1 - i])
                .flatMap { StickerGeometry.clip($0, keepingNearer: seeds[i], than: seeds[2]) }
                .reduce(0.0) { $0 + $1.area }
        }
        expectEqual(kept + other[0] + other[1], S.u.area, accuracy: 1e-7 * S.u.area)
        print("  sticker geometry: welding within 10⁻⁵ (lowest index), T-junctions split in order, edge-cancelling merge (nil on an overlap or a pinch); the exact concave clip returns the U's middle cell as 3 loops and the three cells tile the U")
    }

    func testNoLibmInTheDealPath() throws {
        var files: [String] = []
        for name in try FileManager.default.contentsOfDirectory(atPath: S.root.appendingPathComponent("Sources/VisaCore").path).sorted()
        where name.hasPrefix("Sticker") && name.hasSuffix(".swift") {
            files.append("Sources/VisaCore/\(name)")
        }
        expectEqual(files.count, 12, "the twelve sticker files are found")
        let forbidden = ["sin(", "cos(", "tan(", "atan2(", "acos(", "asin(", "pow(", "exp(", "log2(", "log10(",
                         "Double.random", "Float.random", ".random(", "arc4random", "SystemRandomNumberGenerator", "Date()",
                         "UUID()"]
        for path in files {
            let text = try String(contentsOf: S.root.appendingPathComponent(path), encoding: .utf8)
            for needle in forbidden { expectFalse(text.contains(needle), "\(path) uses \(needle)") }
        }
        // In-memory negative control: the guard would catch a trigonometric call.
        expectTrue("let a = cos(angle)".contains("cos("))
        print("  sticker geometry: source guard — the \(files.count) sticker files use no libm trigonometry, powers or exponentials, no toolchain randomness, no wall clock and no UUIDs (deterministic on the box and the Mac mini)")
    }
}

/// Unwraps an optional or stops the run (the runner has no XCTest).
func stickerUnwrap<T>(_ value: T?, file: StaticString = #file, line: UInt = #line) throws -> T {
    guard let value else {
        preconditionFailure("Expected a value", file: file, line: line)
    }
    return value
}
