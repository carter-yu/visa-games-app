import Foundation

// 椰子糖貼紙拼圖 (design §2.1, §2.2, §6.1): the scenes a sticker round is cut from. `Resources/StickerPuzzle/scenes.json`
// (schema `visagames.stickerPuzzle.scenes.v1`) lists 1–10 scenes, each one original picture with 椰子糖 and a vehicle in
// 1–3 background variants (day, sunset, twilight or night) of identical subject geometry, the subject's silhouette
// (normalized), 椰子糖's face as a protected disc, authored fallback seeds for every piece count 5–10 and the
// celebration's cues. Any problem fails the whole load (the `HanziPack.load` pattern) and the built-in catalog takes
// over, logged, never a crash. Silhouettes are converted to scene units, normalized and decomposed into convex parts once.

// MARK: - JSON

public struct StickerSceneCatalogFile: Codable, Sendable, Equatable {
    public var schema: String
    public var scenes: [StickerSceneEntry]

    public init(schema: String = StickerSceneCatalog.schemaID, scenes: [StickerSceneEntry]) {
        self.schema = schema
        self.scenes = scenes
    }
}

/// One scene as written in `scenes.json`: points are normalized `[x, y]` of the 16:9 picture; a protected radius is in
/// units of the picture's height.
public struct StickerSceneEntry: Codable, Sendable, Equatable {
    public var id: String
    public var titleZh: String
    public var titleEn: String
    public var cheerZh: String
    public var cheerEn: String
    public var silhouette: [[Double]]
    /// `[minX, minY, maxX, maxY]`: holds the silhouette (the parent well's crop, the celebration's particles).
    public var safeBox: [Double]
    public var protected: [StickerProtectedEntry]
    /// "5" … "10": exactly N seeds inside the silhouette, a valid cut under that N's strictest recipe (tested).
    public var fallbackSeeds: [String: [[Double]]]
    public var celebration: StickerCelebrationEntry
    public var variants: [StickerVariantEntry]
    public var credits: String

    public init(id: String, titleZh: String, titleEn: String, cheerZh: String, cheerEn: String, silhouette: [[Double]],
                safeBox: [Double], protected: [StickerProtectedEntry], fallbackSeeds: [String: [[Double]]],
                celebration: StickerCelebrationEntry, variants: [StickerVariantEntry], credits: String) {
        self.id = id
        self.titleZh = titleZh
        self.titleEn = titleEn
        self.cheerZh = cheerZh
        self.cheerEn = cheerEn
        self.silhouette = silhouette
        self.safeBox = safeBox
        self.protected = protected
        self.fallbackSeeds = fallbackSeeds
        self.celebration = celebration
        self.variants = variants
        self.credits = credits
    }
}

public struct StickerProtectedEntry: Codable, Sendable, Equatable {
    public var id: String
    public var centre: [Double]
    public var radius: Double

    public init(id: String, centre: [Double], radius: Double) {
        self.id = id
        self.centre = centre
        self.radius = radius
    }
}

public struct StickerCelebrationEntry: Codable, Sendable, Equatable {
    public var headlights: [[Double]]
    public var horn: Bool
    public var driveOff: String

    public init(headlights: [[Double]], horn: Bool, driveOff: String) {
        self.headlights = headlights
        self.horn = horn
        self.driveOff = driveOff
    }
}

public struct StickerVariantEntry: Codable, Sendable, Equatable {
    public var id: String
    public var image: String
    public var pixelWidth: Int
    public var pixelHeight: Int
    public var lighting: String
    /// The picture without the subject, so the finished vehicle can drive a short way (optional).
    public var plate: String?

    public init(id: String, image: String, pixelWidth: Int, pixelHeight: Int, lighting: String, plate: String? = nil) {
        self.id = id
        self.image = image
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.lighting = lighting
        self.plate = plate
    }
}

// MARK: - Scenes in scene units

/// A variant's light (Carter, 2026-12-23: up to three per scene, e.g. day, sunset, twilight or night).
public enum StickerSceneLighting: String, Sendable, CaseIterable, Codable {
    case day, sunset, twilight, night

    /// Twilight and night skies: the celebration scatters little stars instead of petals.
    public var showsStars: Bool { self == .twilight || self == .night }
}

public enum StickerDriveOff: String, Sendable, CaseIterable, Codable {
    case left, right
}

public struct StickerSceneVariant: Sendable, Equatable {
    public let id: String
    public let image: String
    public let pixelWidth: Int
    public let pixelHeight: Int
    public let lighting: StickerSceneLighting
    public let plate: String?
}

public struct StickerSceneCelebration: Sendable, Equatable {
    /// Scene units.
    public let headlights: [StickerPoint]
    public let horn: Bool
    public let driveOff: StickerDriveOff
}

public struct StickerScene: Sendable, Equatable {
    /// The scene space: 1600 × 900 isotropic units over the 16:9 picture (§3.1).
    public static let width = 1600.0
    public static let height = 900.0

    /// As written (the validator reads it).
    public let entry: StickerSceneEntry
    public let id: String
    public let titleZh: String
    public let titleEn: String
    public let cheerZh: String
    public let cheerEn: String
    /// Scene units, orientation fixed, repeats and collinear points dropped.
    public let silhouette: StickerPolygon
    /// The silhouette's convex parts (ear clipping + Hertel–Mehlhorn), decomposed once.
    public let parts: [StickerPolygon]
    /// The silhouette's own opening loss at each card's sliver radius (stage units), rastered once: a piece's sliver
    /// measure leaves these thin features out (`StickerGeometry.openingLoss(_:discounting:)`).
    public let outlineLosses: [Double: StickerOutlineLoss]
    public let safeBox: StickerRect
    public let protected: [StickerProtectedRegion]
    public let fallbackSeeds: [Int: [StickerPoint]]
    public let celebration: StickerSceneCelebration
    public let variants: [StickerSceneVariant]
    public let credits: String

    public init(entry: StickerSceneEntry) {
        self.entry = entry
        id = entry.id
        titleZh = entry.titleZh
        titleEn = entry.titleEn
        cheerZh = entry.cheerZh
        cheerEn = entry.cheerEn
        silhouette = StickerPolygon(normalizing: entry.silhouette.map(StickerScene.scenePoint))
        parts = StickerGeometry.convexParts(silhouette)
        var losses: [Double: StickerOutlineLoss] = [:]
        if silhouette.isSimple {
            let k = StickerPuzzleLayout.boardScale
            let radii = [StickerSceneCatalog.featureRadius]
                + StickerPuzzleCard.ladder.map { $0.card.recipe($0.level).openingRadius }
            for radius in radii where radius > 0 && losses[radius] == nil {
                losses[radius] = StickerOutlineLoss(outline: silhouette, radius: radius / k, cell: StickerCutRecipe.openingCell / k)
            }
        }
        outlineLosses = losses
        let box = entry.safeBox.count == 4 ? entry.safeBox : [0, 0, 1, 1]
        safeBox = StickerRect(minX: box[0] * StickerScene.width, minY: box[1] * StickerScene.height,
                              maxX: box[2] * StickerScene.width, maxY: box[3] * StickerScene.height)
        protected = entry.protected.map {
            StickerProtectedRegion(id: $0.id, centre: StickerScene.scenePoint($0.centre), radius: $0.radius * StickerScene.height)
        }
        var seeds: [Int: [StickerPoint]] = [:]
        for (key, points) in entry.fallbackSeeds {
            if let count = Int(key) { seeds[count] = points.map(StickerScene.scenePoint) }
        }
        fallbackSeeds = seeds
        celebration = StickerSceneCelebration(headlights: entry.celebration.headlights.map(StickerScene.scenePoint),
                                              horn: entry.celebration.horn,
                                              driveOff: StickerDriveOff(rawValue: entry.celebration.driveOff) ?? .left)
        variants = entry.variants.map {
            StickerSceneVariant(id: $0.id, image: $0.image, pixelWidth: $0.pixelWidth, pixelHeight: $0.pixelHeight,
                                lighting: StickerSceneLighting(rawValue: $0.lighting) ?? .day, plate: $0.plate)
        }
        credits = entry.credits
    }

    /// Normalized `[x, y]` → scene units (a malformed pair reads as the origin; the validator reports it).
    public static func scenePoint(_ pair: [Double]) -> StickerPoint {
        guard pair.count == 2 else { return StickerPoint(x: 0, y: 0) }
        return StickerPoint(x: pair[0] * width, y: pair[1] * height)
    }

    /// The variant with `id` (the first one when there is none).
    public func variant(_ id: String) -> StickerSceneVariant? {
        variants.first { $0.id == id } ?? variants.first
    }

    public var variantIDs: [String] { variants.map(\.id) }

    /// The outline's own opening loss at `recipe`'s sliver radius (rastered at load, or now for another radius).
    public func outlineLoss(for recipe: StickerCutRecipe) -> StickerOutlineLoss {
        outlineLosses[recipe.openingRadius] ?? StickerPartitioner.outlineLoss(silhouette, recipe: recipe)
    }
}

// MARK: - The catalog

public struct StickerSceneCatalog: Sendable, Equatable {
    public static let schemaID = "visagames.stickerPuzzle.scenes.v1"
    public static let maxScenes = 10
    public static let maxVariants = 3
    /// Release pictures are at least this wide (16:9 sRGB JPEG, 2560 × 1440 or 3200 × 1800), so the board stays crisp on a
    /// 4K TV. `problems(minimumPixelWidth:)` takes another floor for development pictures.
    public static let minimumPixelWidth = 2400
    /// Every piece count a card can deal (and every count that needs authored fallback seeds).
    public static let pieceCounts = Array(5...10)
    /// Silhouette rules (§2.1): vertices, the inner margin, the share of the board, the thickness check.
    public static let silhouettePoints = 24...200
    public static let margin = 0.02
    public static let areaShare = 0.30...0.62
    public static let featureRadius = 18.0
    public static let maxFeatureLoss = 0.015
    /// Any two scenes, centroids aligned and scaled to one area, overlap at most this much (raster IoU).
    public static let maxPairwiseIoU = 0.82

    public let scenes: [StickerScene]

    public init(scenes: [StickerScene]) {
        self.scenes = scenes
    }

    public init(entries: [StickerSceneEntry]) {
        self.init(scenes: entries.map(StickerScene.init(entry:)))
    }

    public var sceneIDs: [String] { scenes.map(\.id) }

    public func contains(_ id: String) -> Bool { scenes.contains { $0.id == id } }

    /// The scene with `id`; the first scene (then the built-in one) when there is none, never a crash.
    public func scene(_ id: String) -> StickerScene {
        scenes.first { $0.id == id } ?? scenes.first ?? StickerSceneCatalog.builtIn.scenes[0]
    }

    /// The catalog as a JSON document.
    public var file: StickerSceneCatalogFile { StickerSceneCatalogFile(scenes: scenes.map(\.entry)) }

    // MARK: Loading

    public enum LoadError: Error, Equatable {
        case invalidSchema(String)
        case missingResource
        case invalid([String])
    }

    /// Decodes and checks a catalog; any problem fails the whole load (no partial catalog).
    public static func load(data: Data) throws -> StickerSceneCatalog {
        let file = try JSONDecoder().decode(StickerSceneCatalogFile.self, from: data)
        guard file.schema == schemaID else { throw LoadError.invalidSchema(file.schema) }
        let catalog = StickerSceneCatalog(entries: file.scenes)
        let problems = catalog.problems()
        guard problems.isEmpty else { throw LoadError.invalid(problems) }
        return catalog
    }

    public static func load(url: URL) throws -> StickerSceneCatalog {
        try load(data: Data(contentsOf: url))
    }

    public static func loadBundled() throws -> StickerSceneCatalog {
        guard let url = Bundle.main.url(forResource: "scenes", withExtension: "json", subdirectory: "StickerPuzzle") else {
            throw LoadError.missingResource
        }
        return try load(url: url)
    }

    /// The first of `urls` that exists and loads cleanly; otherwise the built-in catalog. Every skipped file is logged.
    public static func loadFirst(of urls: [URL], log: (String) -> Void) -> StickerSceneCatalog {
        for url in urls where FileManager.default.fileExists(atPath: url.path) {
            do {
                return try load(url: url)
            } catch {
                log("stickerPuzzle scenes unusable — \(url.lastPathComponent): \(error) (built-in scenes instead)")
            }
        }
        log("stickerPuzzle scenes — using the built-in scenes (\(builtIn.sceneIDs.joined(separator: ", ")))")
        return builtIn
    }

    /// The bundled `StickerPuzzle/scenes.json`, then `Resources/StickerPuzzle/scenes.json` under the current directory
    /// (`swift run`), then the built-in catalog. Loaded once by the app; a missing or broken file never crashes.
    public static func loadBundledOrFallback(log: (String) -> Void) -> StickerSceneCatalog {
        var urls: [URL] = []
        if let bundled = Bundle.main.url(forResource: "scenes", withExtension: "json", subdirectory: "StickerPuzzle") {
            urls.append(bundled)
        }
        urls.append(URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("Resources/StickerPuzzle/scenes.json"))
        return loadFirst(of: urls, log: log)
    }

    // MARK: Validation

    public var problems: [String] { problems() }

    /// Every rule of §6.1 (empty = loads). The images' presence is `missingFiles(in:)`.
    public func problems(minimumPixelWidth: Int = StickerSceneCatalog.minimumPixelWidth) -> [String] {
        var problems: [String] = []
        if scenes.isEmpty || scenes.count > Self.maxScenes {
            problems.append("scenes: \(scenes.count) (1–\(Self.maxScenes) load)")
        }
        var seen: [String] = []
        for scene in scenes {
            if seen.contains(scene.id) { problems.append("\(scene.id): duplicate id") }
            seen.append(scene.id)
            problems += Self.problems(of: scene, minimumPixelWidth: minimumPixelWidth)
        }
        for i in scenes.indices {
            for j in (i + 1)..<scenes.count {
                guard scenes[i].silhouette.isSimple, scenes[j].silhouette.isSimple else { continue }
                let iou = StickerGeometry.alignedIoU(scenes[i].silhouette, scenes[j].silhouette)
                if iou > Self.maxPairwiseIoU {
                    problems.append("\(scenes[i].id), \(scenes[j].id): silhouettes too alike (IoU \(iou))")
                }
            }
        }
        return problems
    }

    static func isLowerCamel(_ text: String) -> Bool {
        guard let first = text.unicodeScalars.first, ("a"..."z").contains(first), text.count <= 40 else { return false }
        return text.unicodeScalars.allSatisfy { ("a"..."z").contains($0) || ("A"..."Z").contains($0) || ("0"..."9").contains($0) }
    }

    static func isASCIIText(_ text: String) -> Bool {
        !text.trimmingCharacters(in: .whitespaces).isEmpty && text.unicodeScalars.allSatisfy { $0.value >= 32 && $0.value < 127 }
    }

    static func isChineseText(_ text: String) -> Bool {
        !text.trimmingCharacters(in: .whitespaces).isEmpty
            && !text.unicodeScalars.contains { ("a"..."z").contains($0) || ("A"..."Z").contains($0) }
    }

    static func isFileName(_ name: String) -> Bool {
        let lower = name.lowercased()
        return !name.isEmpty && !name.contains("/") && !name.contains("\\") && !name.contains("..")
            && name.unicodeScalars.allSatisfy { $0.value > 32 && $0.value < 127 }
            && (lower.hasSuffix(".jpg") || lower.hasSuffix(".jpeg") || lower.hasSuffix(".png"))
    }

    static func isPair(_ pair: [Double]) -> Bool { pair.count == 2 && pair.allSatisfy(\.isFinite) }

    static func problems(of scene: StickerScene, minimumPixelWidth: Int) -> [String] {
        let entry = scene.entry
        var problems: [String] = []
        func problem(_ text: String) { problems.append("\(entry.id.isEmpty ? "?" : entry.id): \(text)") }
        if !isLowerCamel(entry.id) { problem("id must be ASCII lowerCamel") }
        if !isChineseText(entry.titleZh) { problem("titleZh must be Traditional Chinese text") }
        if !isChineseText(entry.cheerZh) { problem("cheerZh must be Traditional Chinese text") }
        if !isASCIIText(entry.titleEn) { problem("titleEn must be ASCII English") }
        if !isASCIIText(entry.cheerEn) { problem("cheerEn must be ASCII English") }
        if !isASCIIText(entry.credits) { problem("credits must be an ASCII provenance line") }

        // The silhouette (§2.1).
        let raw = entry.silhouette
        if !Self.silhouettePoints.contains(raw.count) { problem("silhouette has \(raw.count) points (24–200)") }
        if !raw.allSatisfy(isPair) { problem("silhouette points must be [x, y] pairs") }
        if raw.contains(where: { isPair($0) && $0.contains { $0 < margin || $0 > 1 - margin } }) {
            problem("silhouette leaves the board's inner margin [0.02, 0.98]")
        }
        let outline = scene.silhouette
        let simple = outline.isSimple
        if !simple { problem("silhouette is not a simple polygon") }
        if outline.count < Self.silhouettePoints.lowerBound { problem("silhouette keeps \(outline.count) points after normalizing") }
        let share = outline.area / (StickerScene.width * StickerScene.height)
        if !Self.areaShare.contains(share) { problem("silhouette covers \(share) of the board (0.30–0.62)") }
        if simple {
            let k = StickerPuzzleLayout.boardScale
            let loss = scene.outlineLosses[Self.featureRadius]?.lossFraction
                ?? StickerGeometry.openingLoss(outline, radius: Self.featureRadius / k, cell: StickerCutRecipe.openingCell / k)
            if loss > Self.maxFeatureLoss { problem("silhouette has thin features (opening loss \(loss) > 0.015 at 18u)") }
        }

        // The safe box holds the silhouette; the celebration's points stay inside it.
        if entry.safeBox.count != 4 || !entry.safeBox.allSatisfy({ $0 >= 0 && $0 <= 1 })
            || entry.safeBox[0] >= entry.safeBox[2] || entry.safeBox[1] >= entry.safeBox[3] {
            problem("safeBox must be [minX, minY, maxX, maxY] inside [0, 1]")
        } else if !scene.safeBox.contains(outline.bounds) {
            problem("safeBox must hold the silhouette")
        }
        if !entry.celebration.headlights.allSatisfy({ isPair($0) && scene.safeBox.contains(StickerScene.scenePoint($0)) }) {
            problem("celebration headlights must lie inside the safe box")
        }
        if StickerDriveOff(rawValue: entry.celebration.driveOff) == nil { problem("celebration driveOff must be left or right") }

        // 椰子糖's face.
        var regionIDs: [String] = []
        for region in entry.protected {
            if region.id.isEmpty || regionIDs.contains(region.id) { problem("protected ids must be unique and non-empty") }
            regionIDs.append(region.id)
            if !isPair(region.centre) || !outline.contains(StickerScene.scenePoint(region.centre)) {
                problem("protected \(region.id) must be centred inside the silhouette")
            }
            if !(region.radius > 0 && region.radius <= 0.25) { problem("protected \(region.id) radius must be in (0, 0.25]") }
        }

        // Authored fallback seeds for every piece count.
        if Set(entry.fallbackSeeds.keys) != Set(Self.pieceCounts.map(String.init)) {
            problem("fallbackSeeds must list exactly the piece counts 5–10")
        }
        for count in Self.pieceCounts {
            guard let seeds = entry.fallbackSeeds[String(count)] else { continue }
            if seeds.count != count { problem("fallbackSeeds[\(count)] holds \(seeds.count) points") }
            if !seeds.allSatisfy({ isPair($0) && outline.contains(StickerScene.scenePoint($0)) }) {
                problem("fallbackSeeds[\(count)] must lie inside the silhouette")
            }
            let points = seeds.filter(isPair).map(StickerScene.scenePoint)
            if Set(points).count != points.count { problem("fallbackSeeds[\(count)] repeats a point") }
        }

        // One to three variants of identical geometry.
        if entry.variants.isEmpty || entry.variants.count > Self.maxVariants {
            problem("\(entry.variants.count) variants (1–\(Self.maxVariants))")
        }
        var variantIDs: [String] = []
        for variant in entry.variants {
            if !isLowerCamel(variant.id) || variantIDs.contains(variant.id) { problem("variant ids must be unique lowerCamel") }
            variantIDs.append(variant.id)
            if !isFileName(variant.image) { problem("variant \(variant.id) image must be a plain .jpg / .png file name") }
            if let plate = variant.plate, !isFileName(plate) { problem("variant \(variant.id) plate must be a plain file name") }
            if variant.pixelWidth * 9 != variant.pixelHeight * 16 || variant.pixelWidth <= 0 {
                problem("variant \(variant.id) must be exactly 16:9")
            }
            if variant.pixelWidth < minimumPixelWidth {
                problem("variant \(variant.id) is \(variant.pixelWidth) px wide (at least \(minimumPixelWidth))")
            }
            if StickerSceneLighting(rawValue: variant.lighting) == nil {
                problem("variant \(variant.id) lighting must be day, sunset, twilight or night")
            }
        }
        return problems
    }

    /// Image and plate files the catalog names that are not in `directory` (`Resources/StickerPuzzle`, or the bundle's).
    public func missingFiles(in directory: URL) -> [String] {
        var missing: [String] = []
        for scene in scenes {
            for variant in scene.variants {
                for name in [variant.image] + (variant.plate.map { [$0] } ?? [])
                where !FileManager.default.fileExists(atPath: directory.appendingPathComponent(name).path) {
                    missing.append(name)
                }
            }
        }
        return missing
    }
}

// MARK: - Built-in scenes

extension StickerSceneCatalog {
    /// Always there: the two first-look scenes, `raceCar` and `fireEngine`, with the real (concave) silhouettes traced for
    /// the prototype (`sticker-puzzle-design-20261222/work/silhouettes.py`, 1280 × 720 traces normalized to 5 decimals).
    /// The fire engine drops the two places where the hand trace looped back across itself (under the ladder's end knob
    /// and the side mirror's notch); nothing else changed. Each scene has 3 variant slots and authored fallback seeds for
    /// 5–10 pieces (validated by the tests). A missing picture still plays: the board draws pastel pieces (§4.8).
    public static let builtIn = StickerSceneCatalog(entries: [raceCarEntry, fireEngineEntry])

    static func variants(_ scene: String) -> [StickerVariantEntry] {
        [StickerVariantEntry(id: "day", image: "sticker-\(scene)-day.jpg", pixelWidth: 3200, pixelHeight: 1800, lighting: "day"),
         StickerVariantEntry(id: "sunset", image: "sticker-\(scene)-sunset.jpg", pixelWidth: 3200, pixelHeight: 1800,
                             lighting: "sunset"),
         StickerVariantEntry(id: "night", image: "sticker-\(scene)-night.jpg", pixelWidth: 3200, pixelHeight: 1800,
                             lighting: "night")]
    }

    static let raceCarEntry = StickerSceneEntry(
        id: "raceCar", titleZh: "椰子糖揸跑車", titleEn: "Coconut Candy's race car",
        cheerZh: "嘩！椰子糖同跑車幅圖砌好晒！", cheerEn: "Wow! Coconut Candy's race car picture is all done!",
        silhouette: [
            [0.40078, 0.08056], [0.39219, 0.11111], [0.38984, 0.15556], [0.39687, 0.19444], [0.40781, 0.21111], [0.36719, 0.24306],
            [0.33594, 0.25278], [0.31641, 0.27222], [0.30938, 0.3125], [0.30625, 0.34722], [0.29063, 0.32222], [0.25781, 0.31389],
            [0.21094, 0.31667], [0.19219, 0.32361], [0.18828, 0.35556], [0.19297, 0.38333], [0.2125, 0.39028], [0.24375, 0.37917],
            [0.25781, 0.40556], [0.25156, 0.43333], [0.22656, 0.44722], [0.19687, 0.475], [0.17656, 0.51667], [0.16719, 0.56667],
            [0.16328, 0.625], [0.16719, 0.69444], [0.175, 0.76111], [0.18438, 0.80556], [0.19687, 0.83056], [0.2125, 0.83194],
            [0.22812, 0.83889], [0.24844, 0.84722], [0.27344, 0.85833], [0.29688, 0.85417], [0.32812, 0.88889], [0.36719, 0.91944],
            [0.39453, 0.93056], [0.42188, 0.925], [0.44531, 0.90556], [0.46875, 0.91111], [0.51562, 0.90278], [0.59375, 0.89444],
            [0.6875, 0.88333], [0.77344, 0.87222], [0.83594, 0.85833], [0.86719, 0.83333], [0.88594, 0.79167], [0.89062, 0.75],
            [0.88438, 0.70139], [0.86875, 0.65278], [0.85625, 0.59722], [0.83594, 0.54444], [0.80469, 0.5], [0.76953, 0.47222],
            [0.73828, 0.46111], [0.73125, 0.43333], [0.72656, 0.40556], [0.7125, 0.39167], [0.69531, 0.4], [0.68594, 0.42361],
            [0.68125, 0.44722], [0.65625, 0.41667], [0.625, 0.37778], [0.60313, 0.34722], [0.59688, 0.30833], [0.59219, 0.26389],
            [0.5875, 0.20833], [0.59141, 0.15278], [0.5875, 0.1], [0.57969, 0.07639], [0.56563, 0.09167], [0.53906, 0.08333],
            [0.5, 0.07361], [0.46094, 0.08333], [0.42812, 0.1], [0.41406, 0.11111]
        ],
        safeBox: [0.14, 0.05, 0.91, 0.95],
        protected: [StickerProtectedEntry(id: "catFace", centre: [0.514, 0.299], radius: 0.07)],
        fallbackSeeds: [
            "5": [[0.514, 0.299], [0.5181, 0.7149], [0.2869, 0.7157], [0.7415, 0.6678], [0.3309, 0.4361]],
            "6": [[0.514, 0.299], [0.7772, 0.6898], [0.6165, 0.6414], [0.4428, 0.7486], [0.3405, 0.4218],
                  [0.2555, 0.6772]],
            "7": [[0.514, 0.299], [0.2727, 0.558], [0.7975, 0.7094], [0.4804, 0.5505], [0.4043, 0.791],
                  [0.6188, 0.7745], [0.6702, 0.5254]],
            "8": [[0.4278, 0.7633], [0.7947, 0.7194], [0.5106, 0.4828], [0.6829, 0.5317], [0.6084, 0.7657],
                  [0.2556, 0.6944], [0.4882, 0.2191], [0.3163, 0.4342]],
            "9": [[0.5485, 0.4227], [0.7945, 0.756], [0.48, 0.2053], [0.4873, 0.6953], [0.3711, 0.7802],
                  [0.2372, 0.658], [0.3354, 0.4285], [0.7336, 0.55], [0.6233, 0.7331]],
            "10": [[0.5434, 0.3587], [0.6818, 0.534], [0.2651, 0.7231], [0.8007, 0.7098], [0.4227, 0.7926],
                  [0.6355, 0.7866], [0.4734, 0.1886], [0.3816, 0.442], [0.5212, 0.6216], [0.2489, 0.4818]]
        ],
        celebration: StickerCelebrationEntry(headlights: [[0.54, 0.67], [0.81, 0.62]], horn: true, driveOff: "right"),
        variants: variants("raceCar"),
        credits: "Built-in first-look scene: silhouette traced for the Visa Games sticker puzzle prototype, 2026-12-22.")

    static let fireEngineEntry = StickerSceneEntry(
        id: "fireEngine", titleZh: "消防車出動", titleEn: "Fire engine to the rescue",
        cheerZh: "嘩！椰子糖同消防車幅圖砌好晒！", cheerEn: "Wow! Coconut Candy's fire engine picture is all done!",
        silhouette: [
            [0.45547, 0.03333], [0.44688, 0.05], [0.44844, 0.08056], [0.4375, 0.08889], [0.36719, 0.09722], [0.33203, 0.09167],
            [0.31406, 0.10556], [0.30625, 0.13611], [0.31094, 0.16944], [0.32812, 0.18333], [0.29063, 0.17778], [0.26562, 0.19444],
            [0.25156, 0.225], [0.24688, 0.26389], [0.24844, 0.31944], [0.23906, 0.33889], [0.22656, 0.33333], [0.21563, 0.35],
            [0.2125, 0.40278], [0.21719, 0.45278], [0.19531, 0.48611], [0.17344, 0.525], [0.16094, 0.57222], [0.15313, 0.625],
            [0.14844, 0.68056], [0.14531, 0.73611], [0.14844, 0.78611], [0.15781, 0.81944], [0.17969, 0.83333], [0.21875, 0.84167],
            [0.20469, 0.88889], [0.21094, 0.93333], [0.23125, 0.96111], [0.25781, 0.96389], [0.28125, 0.93889], [0.29063, 0.88889],
            [0.28906, 0.86389], [0.4375, 0.86944], [0.46094, 0.87778], [0.45781, 0.91667], [0.47187, 0.95556], [0.5, 0.96944],
            [0.52812, 0.95833], [0.54688, 0.92222], [0.55156, 0.875], [0.59375, 0.86944], [0.70312, 0.85556], [0.72656, 0.85],
            [0.73125, 0.90278], [0.75, 0.93333], [0.77812, 0.93611], [0.8, 0.90556], [0.80625, 0.85], [0.83594, 0.83333],
            [0.85938, 0.81111], [0.87031, 0.77222], [0.86875, 0.72222], [0.8625, 0.66667], [0.85938, 0.61111], [0.8625, 0.55556],
            [0.86719, 0.5], [0.86875, 0.44444], [0.86406, 0.38889], [0.85156, 0.34722], [0.82812, 0.30833], [0.78906, 0.27222],
            [0.78125, 0.23611], [0.75, 0.19444], [0.70312, 0.14444], [0.64062, 0.08889], [0.57812, 0.04722], [0.53906, 0.02778],
            [0.51562, 0.02222], [0.47656, 0.02222]
        ],
        safeBox: [0.13, 0.015, 0.89, 0.985],
        protected: [StickerProtectedEntry(id: "catFace", centre: [0.616, 0.354], radius: 0.062)],
        fallbackSeeds: [
            "5": [[0.616, 0.354], [0.5121, 0.7174], [0.7639, 0.631], [0.392, 0.2852], [0.2708, 0.6759]],
            "6": [[0.616, 0.354], [0.3941, 0.2795], [0.2681, 0.6716], [0.7743, 0.422], [0.4981, 0.7122],
                  [0.7378, 0.7274]],
            "7": [[0.616, 0.354], [0.6761, 0.7462], [0.4642, 0.6922], [0.7894, 0.5227], [0.493, 0.1923],
                  [0.2533, 0.7102], [0.3301, 0.3528]],
            "8": [[0.4909, 0.7655], [0.2521, 0.7393], [0.3228, 0.4831], [0.7449, 0.7267], [0.5612, 0.4951],
                  [0.5757, 0.1891], [0.3869, 0.2364], [0.7561, 0.4011]],
            "9": [[0.5064, 0.7797], [0.77, 0.4346], [0.7431, 0.7403], [0.2471, 0.505], [0.3965, 0.5325],
                  [0.3963, 0.2275], [0.267, 0.7799], [0.603, 0.2036], [0.5772, 0.4955]],
            "10": [[0.6031, 0.2877], [0.4909, 0.7672], [0.2216, 0.6441], [0.7563, 0.385], [0.6387, 0.6752],
                  [0.4397, 0.4867], [0.4562, 0.1697], [0.7891, 0.7089], [0.3031, 0.3511], [0.3101, 0.7829]]
        ],
        celebration: StickerCelebrationEntry(headlights: [[0.206, 0.6], [0.444, 0.622]], horn: true, driveOff: "left"),
        variants: variants("fireEngine"),
        credits: "Built-in first-look scene: silhouette traced for the Visa Games sticker puzzle prototype, 2026-12-22.")
}
