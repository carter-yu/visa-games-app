import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (design §2.1, §2.2, §6.1, Carter's decisions 3 and 6 of 2026-12-23): `visagames.stickerPuzzle.scenes.v1`
/// — the built-in first-look scenes (real race-car and fire-engine silhouettes, three variant slots each) and the fixture
/// that mirrors them, 1–10 scenes and 1–3 variants, the strict validator rule by rule, a broken file that always falls
/// back to the built-in scenes without a crash, and (Slice 1) the shipped `Resources/StickerPuzzle` with its six pictures.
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
        // The images named are looked up in a folder: all six ship in Resources/StickerPuzzle since Slice 1, and a folder
        // without them misses all six.
        expectEqual(builtIn.missingFiles(in: S.root.appendingPathComponent("Resources/StickerPuzzle")), [])
        let elsewhere = FileManager.default.temporaryDirectory.appendingPathComponent("sticker-none-\(UUID().uuidString)")
        expectEqual(builtIn.missingFiles(in: elsewhere).count, 6)
        print("  sticker catalog: 1 scene loads, 10 pass the count rule, 0 and 11 do not; up to 3 variants per scene (day, sunset, twilight, night), 16:9 only, ≥ 2400 px unless a development floor (1280) is given; plain file names only; the 6 built-in pictures ship (a folder without them misses all 6)")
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
        // The app's loader: no app bundle here, so it reads Resources/StickerPuzzle/scenes.json under the current directory
        // (`swift run`, Slice 1): the built-in scenes as shipped, nothing logged.
        var appLog: [String] = []
        let app = StickerSceneCatalog.loadBundledOrFallback(log: { appLog.append($0) })
        expectEqual(app, try StickerSceneCatalog.load(url: S.root.appendingPathComponent("Resources/StickerPuzzle/scenes.json")))
        expectEqual(app.sceneIDs, builtIn.sceneIDs)
        expectEqual(appLog, [])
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

    // MARK: Slice 1: the shipped scenes file and its pictures

    /// A JPEG's frame from its first start-of-frame marker (no image library on the box).
    private static func jpegFrame(_ data: Data) -> (width: Int, height: Int, components: Int, baseline: Bool)? {
        let bytes = [UInt8](data)
        guard bytes.count > 4, bytes[0] == 0xFF, bytes[1] == 0xD8 else { return nil }
        var index = 2
        while index + 9 < bytes.count {
            guard bytes[index] == 0xFF else { return nil }
            let marker = bytes[index + 1]
            if marker == 0xFF { index += 1; continue }
            if marker == 0x01 || (0xD0...0xD8).contains(marker) { index += 2; continue }
            let length = Int(bytes[index + 2]) << 8 | Int(bytes[index + 3])
            if (0xC0...0xCF).contains(marker), ![0xC4, 0xC8, 0xCC].contains(marker) {
                return (width: Int(bytes[index + 7]) << 8 | Int(bytes[index + 8]),
                        height: Int(bytes[index + 5]) << 8 | Int(bytes[index + 6]),
                        components: Int(bytes[index + 9]), baseline: marker == 0xC0)
            }
            index += 2 + length
        }
        return nil
    }

    /// `Resources/StickerPuzzle/scenes.json` is the built-in scenes as shipped (the same outlines, faces, seeds, cues and
    /// variants; only the credits name the pictures), so the bundled outline fits the pictures drawn to it; every picture it
    /// names ships as a 3200 × 1800 baseline JPEG; the folder holds nothing else; the README is Traditional / English only
    /// and names every file; every card and star deals from it.
    func testBundledScenesFileMatchesTheBuiltInScenesAndShipsItsPictures() throws {
        let folder = S.root.appendingPathComponent("Resources/StickerPuzzle")
        let bundled = try StickerSceneCatalog.load(url: folder.appendingPathComponent("scenes.json"))
        expectEqual(bundled.problems, [])
        expectEqual(bundled.sceneIDs, ["raceCar", "fireEngine"])
        let readme = try String(contentsOf: folder.appendingPathComponent("README.md"), encoding: .utf8)
        for (scene, original) in zip(bundled.scenes, builtIn.scenes) {
            var entry = scene.entry
            expectTrue(entry.credits != original.entry.credits && entry.credits.contains("2026-12-23"),
                       "\(scene.id): the credits name the pictures")
            entry.credits = original.entry.credits
            expectEqual(entry, original.entry, "\(scene.id): the built-in geometry, faces, seeds, cues and variants")
            expectEqual(scene.silhouette, original.silhouette)
            expectEqual(scene.parts, original.parts)
            expectEqual(scene.variantIDs, ["day", "sunset", "night"])
            expectEqual(scene.variants.map(\.lighting), [.day, .sunset, .night])
            expectTrue(readme.contains(scene.titleZh), "\(scene.id): the README names the scene")
        }
        expectEqual(bundled.missingFiles(in: folder), [])
        let pictures = bundled.scenes.flatMap { $0.variants.map(\.image) }
        expectEqual(pictures.count, 6)
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        expectEqual(names, (pictures + ["README.md", "scenes.json"]).sorted(), "only the outline file, its README and the pictures")
        var bytes = 0
        for name in pictures {
            let data = try Data(contentsOf: folder.appendingPathComponent(name))
            bytes += data.count
            guard let frame = Self.jpegFrame(data) else { preconditionFailure("\(name) is not a JPEG") }
            expectTrue(frame.width == 3200 && frame.height == 1800 && frame.components == 3 && frame.baseline,
                       "\(name): \(frame.width) × \(frame.height), \(frame.components) components, baseline \(frame.baseline)")
            expectTrue(data.count > 300_000 && data.count < 2_000_000, "\(name): \(data.count) bytes")
            expectTrue(readme.contains("`\(name)`"), "the README names \(name)")
        }
        let simplified = try S.simplifiedOnly()
        let found = readme.filter { simplified.contains($0) }
        expectTrue(found.isEmpty, "README: Simplified \(String(found))")
        expectTrue(readme.contains("scenes.json") && readme.contains("bundle.sh"))
        // Every card and star deals from the shipped scenes, and names a picture that ships.
        for (card, level) in StickerPuzzleCard.ladder {
            let question = StickerPuzzleGenerator.make(seed: "bundled-\(card.code)-\(level.rawValue)", card: card, level: level,
                                                       catalog: bundled)
            expectEqual(question.pieceCount, card.pieceCount(level))
            guard let variant = bundled.scene(question.sceneID).variant(question.variantID) else {
                preconditionFailure("\(question.itemID): no variant")
            }
            expectTrue(names.contains(variant.image), variant.image)
        }
        print("  sticker catalog: Resources/StickerPuzzle/scenes.json is the built-in raceCar and fireEngine scenes as shipped (only the credits name the pictures); its 6 pictures ship as 3200 × 1800 baseline JPEGs (\(bytes / 1_000) kB in all), nothing else in the folder; README Traditional / English only; all 9 card × star ladders deal from it")
    }
}
