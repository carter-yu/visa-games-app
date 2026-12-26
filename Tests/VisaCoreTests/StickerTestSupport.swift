import Foundation
import VisaCore

/// 椰子糖貼紙拼圖: shapes, catalogs and checks shared by the sticker puzzle test groups.
enum StickerTestSupport {
    static let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    static let fixture = root.appendingPathComponent("Tests/VisaCoreTests/Fixtures/sticker-puzzle/prototype-silhouettes.json")
    /// Slice 3: where the draft outlines of scenes 3–10 waited while they had no pictures (never shipped). Removed when
    /// their pictures shipped in `Resources/StickerPuzzle` (2026-12-24); the release gate checks that no scene awaits art.
    static let awaitingArt = root.appendingPathComponent("Tests/VisaCoreTests/Fixtures/sticker-puzzle/scenes-awaiting-art.json")
    /// The design's ten scenes in its order (§2.1).
    static let designSceneIDs = ["raceCar", "fireEngine", "redTaxi", "doubleDecker", "towTruck", "iceCreamVan", "excavator",
                                 "policeCar", "camperVan", "recyclingTruck"]
    /// The optional effect clips (design §5.6).
    static let effectClips = ["sfx-peel.m4a", "sfx-stick.m4a", "sfx-wobble.m4a", "sfx-tada.m4a", "sfx-horn.m4a"]
    static let k = StickerPuzzleLayout.boardScale

    static func point(_ x: Double, _ y: Double) -> StickerPoint { StickerPoint(x: x, y: y) }

    static func polygon(_ pairs: [(Double, Double)]) -> StickerPolygon {
        StickerPolygon(normalizing: pairs.map { StickerPoint(x: $0.0, y: $0.1) })
    }

    /// A U: a base under two arms, the gap between the arms outside.
    static let u = polygon([(100, 100), (400, 100), (400, 500), (1200, 500), (1200, 100), (1500, 100), (1500, 700),
                            (100, 700)])
    /// A C opening to the right.
    static let c = polygon([(200, 100), (1300, 100), (1300, 300), (600, 300), (600, 600), (1300, 600), (1300, 800),
                            (200, 800)])
    /// A comb: three teeth up from a base.
    static let comb = polygon([(100, 800), (100, 150), (350, 150), (350, 450), (650, 450), (650, 150), (950, 150),
                               (950, 450), (1250, 450), (1250, 150), (1500, 150), (1500, 800)])
    /// An L and a plus (concave notches).
    static let l = polygon([(0, 0), (200, 0), (200, 100), (100, 100), (100, 200), (0, 200)])
    static let plus = polygon([(100, 0), (200, 0), (200, 100), (300, 100), (300, 200), (200, 200), (200, 300), (100, 300),
                               (100, 200), (0, 200), (0, 100), (100, 100)])

    /// The adversarial U seeds (§6.4): the middle seed's cell reaches the inner top of both arms through the gap, so its
    /// cell meets the U in three islands; two must be handed over.
    static let uSeeds = [point(110, 690), point(1490, 690), point(800, 510)]

    /// The Simplified-only character list (the repo fixture).
    static func simplifiedOnly() throws -> Set<Character> {
        let url = root.appendingPathComponent("Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        return Set(try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
    }

    /// Every exactness invariant of §3.9, checked independently of the validator; empty when the partition is an exact
    /// planar tiling of its silhouette.
    static func tilingProblems(_ partition: StickerPartition) -> [String] {
        var problems: [String] = []
        var owner: [StickerEdge: Int] = [:]
        for (piece, loop) in partition.pieces.enumerated() {
            if loop.count < 3 { problems.append("piece \(piece) has \(loop.count) vertices") }
            if Set(loop).count != loop.count { problems.append("piece \(piece) visits a vertex twice") }
            let polygon = partition.polygon(piece)
            if !(polygon.area > 0) { problems.append("piece \(piece) area \(polygon.area)") }
            if !polygon.isSimple { problems.append("piece \(piece) is not simple") }
            for index in loop.indices {
                let edge = StickerEdge(from: loop[index], to: loop[(index + 1) % loop.count])
                if owner[edge] != nil { problems.append("edge \(edge) twice") }
                owner[edge] = piece
            }
        }
        var boundaryLength = 0.0
        for (piece, loop) in partition.pieces.enumerated() {
            for index in loop.indices {
                let u = loop[index], v = loop[(index + 1) % loop.count]
                if let other = owner[StickerEdge(from: v, to: u)] {
                    if other == piece { problems.append("piece \(piece) has a zero-width bridge") }
                } else {
                    let a = partition.vertices[u], b = partition.vertices[v]
                    for p in [a, b, point((a.x + b.x) / 2, (a.y + b.y) / 2)]
                    where abs(partition.silhouette.signedDistance(p)) > 1e-6 {
                        problems.append("boundary edge off the silhouette at \(p)")
                    }
                    boundaryLength += a.distance(to: b)
                }
            }
        }
        let perimeter = partition.silhouette.perimeter
        if abs(boundaryLength - perimeter) > 1e-9 * perimeter {
            problems.append("boundary \(boundaryLength) vs perimeter \(perimeter)")
        }
        let total = partition.polygons.reduce(0.0) { $0 + $1.area }
        let area = partition.silhouette.area
        if abs(total - area) > 1e-7 * area { problems.append("area \(total) vs \(area)") }
        let adjacency = partition.adjacency
        var reached: Set<Int> = [0]
        var stack = [0]
        while let piece = stack.popLast() {
            for other in adjacency[piece] where !reached.contains(other) {
                reached.insert(other)
                stack.append(other)
            }
        }
        if reached.count != partition.pieceCount { problems.append("pieces not connected") }
        return problems
    }

    /// A question over any silhouette cut from explicit seeds (exactness only): small, known geometry for board rules.
    static func question(silhouette: StickerPolygon, seeds: [StickerPoint], card: StickerPuzzleCard = .bigPieces,
                         numbers: [Int]? = nil, trayOrder: [Int]? = nil, slotTapReadsNumber: Bool = true,
                         retainFacetLines: Bool = true) -> StickerPuzzleQuestion {
        guard case .success(let cut) = StickerPartitioner.cut(silhouette: silhouette, seeds: seeds,
                                                               recipe: .exactOnly(pieceCount: seeds.count)) else {
            preconditionFailure("the test silhouette must cut")
        }
        let count = seeds.count
        let numbers = numbers ?? Array(1...count)
        let labels = (0..<count).map {
            StickerPolylabel.label(for: cut.partition.polygon($0), number: numbers[$0], preferredHeight: card.digitHeight,
                                   minimumHeight: card.minimumDigitHeight, boardScale: k)
        }
        return StickerPuzzleQuestion(round: "test", card: card, level: .l1, sceneID: "test", variantID: "day",
                                     partition: cut.partition, digest: cut.digest, labels: labels, numbers: numbers,
                                     trayOrder: trayOrder ?? Array(0..<count), slotTapReadsNumber: slotTapReadsNumber,
                                     retainFacetLines: retainFacetLines)
    }

    /// Three 100 × 100 scene-unit squares in a row (52u on the stage), numbered 1, 2, 3 left to right.
    static func rowQuestion(slotTapReadsNumber: Bool = true, retainFacetLines: Bool = true) -> StickerPuzzleQuestion {
        question(silhouette: polygon([(650, 400), (950, 400), (950, 500), (650, 500)]),
                 seeds: [point(700, 450), point(800, 450), point(900, 450)],
                 slotTapReadsNumber: slotTapReadsNumber, retainFacetLines: retainFacetLines)
    }

    /// A built-in scene mirrored left to right (the outline, its face, its seeds and its cues), under a new id.
    static func mirrored(_ entry: StickerSceneEntry, id: String) -> StickerSceneEntry {
        func flip(_ pair: [Double]) -> [Double] { [1 - pair[0], pair[1]] }
        var copy = entry
        copy.id = id
        copy.silhouette = entry.silhouette.map(flip)
        copy.safeBox = [1 - entry.safeBox[2], entry.safeBox[1], 1 - entry.safeBox[0], entry.safeBox[3]]
        copy.protected = entry.protected.map { StickerProtectedEntry(id: $0.id, centre: flip($0.centre), radius: $0.radius) }
        copy.fallbackSeeds = entry.fallbackSeeds.mapValues { $0.map(flip) }
        copy.celebration = StickerCelebrationEntry(headlights: entry.celebration.headlights.map(flip),
                                                   horn: entry.celebration.horn,
                                                   driveOff: entry.celebration.driveOff == "left" ? "right" : "left")
        copy.variants = entry.variants.map {
            StickerVariantEntry(id: $0.id, image: $0.image.replacingOccurrences(of: entry.id, with: id),
                                pixelWidth: $0.pixelWidth, pixelHeight: $0.pixelHeight, lighting: $0.lighting, plate: $0.plate)
        }
        return copy
    }

    /// Three valid scenes: the two built-in ones and the race car's mirror image (the fire engine is too symmetric for its
    /// mirror to count as another outline).
    static let threeScenes: StickerSceneCatalog = {
        let entries = StickerSceneCatalog.builtIn.scenes.map(\.entry)
        return StickerSceneCatalog(entries: entries + [mirrored(entries[0], id: "raceCarMirror")])
    }()
}
