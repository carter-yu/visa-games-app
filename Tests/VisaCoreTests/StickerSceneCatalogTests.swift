import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (design §2.1, §2.2, §6.1, Carter's decisions 3 and 6 of 2026-12-23): `visagames.stickerPuzzle.scenes.v1`
/// — the built-in first-look scenes (real race-car and fire-engine silhouettes, three variant slots each) and the fixture
/// that mirrors them, 1–10 scenes and 1–3 variants, the strict validator rule by rule, and a broken file that always falls
/// back to the built-in scenes without a crash.
final class StickerSceneCatalogTests {
    private typealias S = StickerTestSupport
    private let builtIn = StickerSceneCatalog.builtIn

    private func withScene(_ change: (inout StickerSceneEntry) -> Void) -> StickerSceneCatalog {
        var entry = builtIn.scenes[0].entry
        change(&entry)
        return StickerSceneCatalog(entries: [entry])
    }

    func testBuiltInCatalogValidatesAndMatchesTheFixture() throws {
        expectEqual(builtIn.problems, [])
        expectEqual(builtIn.sceneIDs, ["raceCar", "fireEngine"])
        for scene in builtIn.scenes {
            expectEqual(scene.variantIDs, ["day", "sunset", "night"], "\(scene.id): three variant slots")
            expectEqual(scene.variants.map(\.lighting), [.day, .sunset, .night])
            expectTrue(scene.variants.allSatisfy { $0.pixelWidth == 3200 && $0.pixelHeight == 1800 && $0.image.hasSuffix(".jpg") })
            expectTrue(StickerSceneCatalog.silhouettePoints.contains(scene.entry.silhouette.count), "\(scene.id): 24–200 points")
            expectEqual(scene.silhouette.count, scene.entry.silhouette.count, "no point is lost to normalizing")
            expectEqual(scene.protected.map(\.id), ["catFace"])
            expectEqual(Set(scene.fallbackSeeds.keys), Set(5...10))
            expectTrue(scene.parts.count >= 12 && scene.parts.count <= 30, "\(scene.id): \(scene.parts.count) convex parts")
            let share = scene.silhouette.area / (StickerScene.width * StickerScene.height)
            expectTrue(StickerSceneCatalog.areaShare.contains(share))
        }
        // The fixture is the same two scenes as JSON: it loads, validates, and equals the built-in catalog exactly.
        let fixture = try StickerSceneCatalog.load(url: S.fixture)
        expectEqual(fixture, builtIn)
        expectEqual(fixture.file, builtIn.file)
        // The catalog round-trips through its own JSON encoding.
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(builtIn.file)
        expectEqual(try StickerSceneCatalog.load(data: data), builtIn)
        let iou = StickerGeometry.alignedIoU(builtIn.scenes[0].silhouette, builtIn.scenes[1].silhouette)
        expectTrue(iou <= StickerSceneCatalog.maxPairwiseIoU, "the two outlines differ (IoU \(iou))")
        print("  sticker catalog: the built-in raceCar and fireEngine scenes (76 / 74 real traced points, 3 variant slots each, 椰子糖's face, fallback seeds 5–10) validate; the JSON fixture loads to the very same catalog; aligned IoU \(String(format: "%.3f", iou)) ≤ 0.82")
    }

    func testCatalogLoadsOneToTenScenesWithUpToThreeVariants() throws {
        let one = StickerSceneCatalog(entries: [builtIn.scenes[1].entry])
        expectEqual(one.problems, [])
        let file = StickerSceneCatalogFile(scenes: [builtIn.scenes[1].entry])
        let encoder = JSONEncoder()
        expectEqual(try StickerSceneCatalog.load(data: encoder.encode(file)).sceneIDs, ["fireEngine"], "one scene loads")
        // Counts: 10 is allowed (only its likeness problems remain), 11 and 0 are not.
        func entries(_ count: Int) -> [StickerSceneEntry] {
            (0..<count).map { index in
                var entry = builtIn.scenes[index % 2].entry
                entry.id = "scene\(index)"
                return entry
            }
        }
        func countProblem(_ catalog: StickerSceneCatalog) -> Bool { catalog.problems.contains { $0.hasPrefix("scenes:") } }
        expectFalse(countProblem(StickerSceneCatalog(entries: entries(10))))
        expectTrue(countProblem(StickerSceneCatalog(entries: entries(11))))
        expectTrue(countProblem(StickerSceneCatalog(entries: [])))
        // Variants: three (twilight is a light too), not four, not none; 16:9 only; the width floor can be lowered.
        let twilight = withScene { $0.variants[2] = StickerVariantEntry(id: "twilight", image: "sticker-raceCar-twilight.jpg",
                                                                         pixelWidth: 2560, pixelHeight: 1440, lighting: "twilight") }
        expectEqual(twilight.problems, [])
        expectTrue(twilight.scenes[0].variants[2].lighting.showsStars)
        expectFalse(twilight.scenes[0].variants[0].lighting.showsStars)
        let four = withScene { $0.variants.append(StickerVariantEntry(id: "rain", image: "rain.jpg", pixelWidth: 3200,
                                                                      pixelHeight: 1800, lighting: "day")) }
        expectTrue(four.problems.contains { $0.contains("4 variants") })
        expectTrue(withScene { $0.variants = [] }.problems.contains { $0.contains("0 variants") })
        let squarish = withScene { $0.variants[0].pixelHeight = 2400 }
        expectTrue(squarish.problems.contains { $0.contains("16:9") })
        let small = withScene { $0.variants[0].pixelWidth = 1280; $0.variants[0].pixelHeight = 720 }
        expectTrue(small.problems.contains { $0.contains("1280 px wide") }, "release pictures are ≥ 2400 px wide")
        expectEqual(small.problems(minimumPixelWidth: 1280), [], "a development floor accepts 1280 × 720")
        expectTrue(withScene { $0.variants[1].lighting = "dusk" }.problems.contains { $0.contains("lighting") })
        expectTrue(withScene { $0.variants[1].id = "day" }.problems.contains { $0.contains("unique") })
        expectTrue(withScene { $0.variants[0].image = "../escape.jpg" }.problems.contains { $0.contains("file name") })
        expectTrue(withScene { $0.variants[0].plate = "plates/day.jpg" }.problems.contains { $0.contains("plate") })
        // The images named are looked up in a folder; none ship in this slice.
        let missing = builtIn.missingFiles(in: S.root.appendingPathComponent("Resources/StickerPuzzle"))
        expectEqual(missing.count, 6)
        print("  sticker catalog: 1 scene loads, 10 pass the count rule, 0 and 11 do not; up to 3 variants per scene (day, sunset, twilight, night), 16:9 only, ≥ 2400 px unless a development floor (1280) is given; plain file names only; 6 built-in picture files are named but not shipped yet")
    }

    func testCorruptCatalogFallsBackToTheBuiltInScene() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("sticker-catalog-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let good = try Data(contentsOf: S.fixture)
        let text = String(decoding: good, as: UTF8.self)
        var bowTie = builtIn.scenes[0].entry
        bowTie.silhouette.swapAt(10, 40)
        let bowTieData = try JSONEncoder().encode(StickerSceneCatalogFile(scenes: [bowTie]))
        var noVariants = builtIn.scenes[0].entry
        noVariants.variants = []
        let noVariantsData = try JSONEncoder().encode(StickerSceneCatalogFile(scenes: [noVariants]))
        let broken: [(String, Data)] = [
            ("wrong-schema", Data(text.replacingOccurrences(of: "scenes.v1", with: "scenes.v9").utf8)),
            ("bad-json", Data("{\"schema\": \"visagames.stickerPuzzle.scenes.v1\", \"scenes\": [".utf8)),
            ("no-credits", Data(text.replacingOccurrences(of: "\"credits\"", with: "\"creditz\"").utf8)),
            ("self-intersecting", bowTieData),
            ("no-variants", noVariantsData)
        ]
        for (name, data) in broken {
            let url = folder.appendingPathComponent("\(name).json")
            try data.write(to: url)
            var log: [String] = []
            let catalog = StickerSceneCatalog.loadFirst(of: [url], log: { log.append($0) })
            expectEqual(catalog, builtIn, "\(name) falls back")
            expectTrue(log.contains { $0.contains("unusable") && $0.contains(name) }, "\(name) is logged: \(log)")
            // A deal from the fallback still works.
            let question = StickerPuzzleGenerator.make(seed: "fallback-\(name)", card: .bigPieces, level: .l1, catalog: catalog)
            expectEqual(question.pieceCount, 5)
        }
        // load(data:) names its error.
        do {
            _ = try StickerSceneCatalog.load(data: Data(text.replacingOccurrences(of: "scenes.v1", with: "scenes.v9").utf8))
            expectTrue(false, "a wrong schema must throw")
        } catch let error as StickerSceneCatalog.LoadError {
            expectEqual(error, .invalidSchema("visagames.stickerPuzzle.scenes.v9"))
        }
        do {
            _ = try StickerSceneCatalog.load(data: bowTieData)
            expectTrue(false, "a self-intersecting outline must throw")
        } catch let error as StickerSceneCatalog.LoadError {
            guard case .invalid(let problems) = error else { preconditionFailure("\(error)") }
            expectTrue(problems.contains { $0.contains("not a simple polygon") }, "\(problems)")
        }
        // Nothing there: the built-in scenes, logged. A good file after a broken one is used.
        var log: [String] = []
        expectEqual(StickerSceneCatalog.loadFirst(of: [folder.appendingPathComponent("absent.json")], log: { log.append($0) }), builtIn)
        expectTrue(log.contains { $0.contains("built-in") })
        let goodURL = folder.appendingPathComponent("good.json")
        try good.write(to: goodURL)
        log = []
        let loaded = StickerSceneCatalog.loadFirst(of: [folder.appendingPathComponent("bad-json.json"), goodURL], log: { log.append($0) })
        expectEqual(loaded.sceneIDs, ["raceCar", "fireEngine"])
        expectEqual(log.count, 1, "only the broken file is logged")
        // The app's loader (no bundled file and no Resources/StickerPuzzle in this slice) also lands on the built-in scenes.
        expectEqual(StickerSceneCatalog.loadBundledOrFallback(log: { _ in }), builtIn)
        print("  sticker catalog: a wrong schema, broken JSON, a missing field, a self-intersecting outline and no variants each fall back to the built-in scenes (logged) and still deal; load(data:) names the error; a good file after a broken one is used")
    }

    func testSilhouetteRulesRejectBadOutlines() {
        func problems(_ change: (inout StickerSceneEntry) -> Void) -> [String] { withScene(change).problems }
        func rejects(_ needle: String, _ change: (inout StickerSceneEntry) -> Void) {
            let found = problems(change)
            expectTrue(found.contains { $0.contains(needle) }, "expected “\(needle)” in \(found)")
        }
        rejects("20 points") { $0.silhouette = Array($0.silhouette.prefix(20)) }
        rejects("inner margin") { $0.silhouette[5] = [0.01, $0.silhouette[5][1]] }
        rejects("not a simple polygon") { $0.silhouette.swapAt(10, 40) }
        rejects("of the board") { entry in
            entry.silhouette = entry.silhouette.map { [0.5 + ($0[0] - 0.5) * 0.5, 0.5 + ($0[1] - 0.5) * 0.5] }
        }
        rejects("thin features") { entry in
            // A thin rod off the tail (14u thick at board scale, 67u long): too thin for a pen-sized disc.
            entry.silhouette.insert(contentsOf: [[0.8899, 0.745], [0.97, 0.745], [0.97, 0.715], [0.8861, 0.715]], at: 48)
        }
        rejects("pairs") { $0.silhouette[3] = [0.3] }
        rejects("safeBox must hold") { $0.safeBox = [0.3, 0.05, 0.91, 0.95] }
        rejects("headlights") { $0.celebration.headlights = [[0.05, 0.05]] }
        rejects("driveOff") { $0.celebration.driveOff = "up" }
        rejects("centred inside") { $0.protected[0].centre = [0.05, 0.5] }
        rejects("radius") { $0.protected[0].radius = 0 }
        rejects("exactly the piece counts") { $0.fallbackSeeds["5"] = nil }
        rejects("holds 4 points") { $0.fallbackSeeds["5"] = Array(($0.fallbackSeeds["5"] ?? []).prefix(4)) }
        rejects("inside the silhouette") { $0.fallbackSeeds["6"]?[0] = [0.02, 0.02] }
        rejects("lowerCamel") { $0.id = "Race Car" }
        rejects("titleZh") { $0.titleZh = "Race car" }
        rejects("titleEn") { $0.titleEn = "椰子糖" }
        rejects("cheerEn") { $0.cheerEn = "" }
        rejects("credits") { $0.credits = " " }
        // Two scenes: a repeated id, and two outlines too alike to tell apart.
        var twin = builtIn.scenes[0].entry
        let duplicate = StickerSceneCatalog(entries: [builtIn.scenes[0].entry, twin]).problems
        expectTrue(duplicate.contains { $0.contains("duplicate id") })
        twin.id = "raceCarAgain"
        let alike = StickerSceneCatalog(entries: [builtIn.scenes[0].entry, twin]).problems
        expectTrue(alike.contains { $0.contains("too alike") }, "\(alike)")
        // The race car's mirror image is another outline; the fire engine's is not (it is nearly symmetric).
        expectEqual(S.threeScenes.problems, [])
        let fireMirror = S.mirrored(builtIn.scenes[1].entry, id: "fireEngineMirror")
        let lookAlike = StickerSceneCatalog(entries: [builtIn.scenes[1].entry, fireMirror]).problems
        expectTrue(lookAlike.contains { $0.contains("too alike") }, "the fire engine and its mirror: \(lookAlike)")
        print("  sticker catalog: the validator names every rule — 24–200 points, the inner margin, simple, 30–62% of the board, no thin features at 18u, pairs, the safe box, celebration cues, 椰子糖's face, fallback seeds for 5–10, ids, Traditional / ASCII copy, credits, duplicate ids and look-alike outlines (the fire engine's own mirror image among them); the race car's mirror passes")
    }
}
