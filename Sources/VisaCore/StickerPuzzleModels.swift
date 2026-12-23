import Foundation

// 椰子糖貼紙拼圖 / Coconut Candy's Sticker Puzzles (design §1.1, §3.10, §4.1, Appendix A): three cards with the same
// sticker-book mechanic. The board shows the whole scene; inside the subject's outline every empty slot shows a faint
// watermark of its own part of the picture and a clear number, and every sticker in the tray is cut from the same picture
// with the same polygon and carries the same number in red. 大塊塊 (5–6 pieces, 22%), 對號碼 (7–8, 15%), 挑戰版 (9–10,
// 10%); the ticket's stars pick the count and how lively the cut is. Drag only; practice only (a wrong slot wobbles back,
// nothing is ever a miss). Each card is its own `ActivityKind` (Slice 1: `StickerPuzzleCard.kind`); this file is the pure
// model.

// MARK: - The three cards

public enum StickerPuzzleCard: String, CaseIterable, Sendable, Codable, Hashable {
    /// 椰子糖貼貼紙 · 大塊塊: 5 / 6 / 6 big pieces, a clear 22% watermark, every sticker visible in the tray.
    case bigPieces
    /// 椰子糖貼貼紙 · 對號碼: 7 / 8 / 8 pieces, a 15% watermark, six visible stickers and a small waiting stack.
    case matchNumbers
    /// 椰子糖貼貼紙 · 挑戰版: 9 / 10 / 10 pieces, a subtle 10% watermark, six visible stickers and a waiting stack.
    case challenge

    /// "big" / "match" / "challenge" in item ids, speech keys and salts.
    public var code: String {
        switch self {
        case .bigPieces: return "big"
        case .matchNumbers: return "match"
        case .challenge: return "challenge"
        }
    }

    /// The card's own `ActivityKind` (its stars, 試玩 and records).
    public var kind: ActivityKind {
        switch self {
        case .bigPieces: return .stickerPuzzleBigPieces
        case .matchNumbers: return .stickerPuzzleMatchNumbers
        case .challenge: return .stickerPuzzleChallenge
        }
    }

    /// Pieces per star: ★★★ keeps ★★'s count with a livelier cut (fewer Lloyd rounds, wider limits).
    public func pieceCount(_ level: ActivityLevel) -> Int {
        switch (self, level) {
        case (.bigPieces, .l1): return 5
        case (.bigPieces, _): return 6
        case (.matchNumbers, .l1): return 7
        case (.matchNumbers, _): return 8
        case (.challenge, .l1): return 9
        case (.challenge, _): return 10
        }
    }

    /// The faint picture in empty slots (Carter: about 22 / 15 / 10%).
    public var watermarkOpacity: Double {
        switch self {
        case .bigPieces: return 0.22
        case .matchNumbers: return 0.15
        case .challenge: return 0.10
        }
    }

    /// The slot numbers' digit height (stage units) and the least it may shrink to (never, for a validated cut).
    public var digitHeight: Double {
        switch self {
        case .bigPieces: return 40
        case .matchNumbers: return 36
        case .challenge: return 32
        }
    }

    public var minimumDigitHeight: Double {
        switch self {
        case .bigPieces: return 32
        case .matchNumbers: return 30
        case .challenge: return 28
        }
    }

    /// 大塊塊 shows every sticker at once; the others show six and a waiting stack.
    public var usesWaitingStack: Bool { self != .bigPieces }

    /// Child-ergonomics limits per star (§3.10). 椰子糖's face stays whole on 大塊塊 ★ and ★★ and 對號碼 ★. Lloyd rounds
    /// were tuned by the sweep on the real silhouettes (the design's starting values were 10 / 8 for ★, ★★ and 4 for ★★★):
    /// with that many rounds the cuts converge on nearly one layout per scene, so a returning scene looked the same inside;
    /// three rounds (two on ★★★, livelier) keep pieces even and every cut valid while leaving each deal its own layout.
    public func recipe(_ level: ActivityLevel) -> StickerCutRecipe {
        let count = pieceCount(level)
        switch (self, level) {
        case (.bigPieces, .l1):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 3, minAreaOfMean: 0.60, minInscribedRadius: 52,
                                    maxAspect: 2.2, minIsoperimetric: 0.45, minCutAngleCosine: Self.cos35, minCutEdge: 14,
                                    openingRadius: 18, maxOpeningLoss: 0.04, keepsProtectedRegions: true)
        case (.bigPieces, .l2):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 3, minAreaOfMean: 0.60, minInscribedRadius: 50,
                                    maxAspect: 2.2, minIsoperimetric: 0.45, minCutAngleCosine: Self.cos35, minCutEdge: 14,
                                    openingRadius: 18, maxOpeningLoss: 0.04, keepsProtectedRegions: true)
        case (.bigPieces, .l3):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 2, minAreaOfMean: 0.50, minInscribedRadius: 48,
                                    maxAspect: 2.6, minIsoperimetric: 0.38, minCutAngleCosine: Self.cos30, minCutEdge: 12,
                                    openingRadius: 18, maxOpeningLoss: 0.05, keepsProtectedRegions: false)
        case (.matchNumbers, .l1):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 3, minAreaOfMean: 0.55, minInscribedRadius: 46,
                                    maxAspect: 2.4, minIsoperimetric: 0.42, minCutAngleCosine: Self.cos32, minCutEdge: 12,
                                    openingRadius: 16, maxOpeningLoss: 0.05, keepsProtectedRegions: true)
        case (.matchNumbers, .l2):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 3, minAreaOfMean: 0.55, minInscribedRadius: 44,
                                    maxAspect: 2.4, minIsoperimetric: 0.42, minCutAngleCosine: Self.cos32, minCutEdge: 12,
                                    openingRadius: 16, maxOpeningLoss: 0.05, keepsProtectedRegions: false)
        case (.matchNumbers, .l3):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 2, minAreaOfMean: 0.45, minInscribedRadius: 44,
                                    maxAspect: 2.7, minIsoperimetric: 0.36, minCutAngleCosine: Self.cos28, minCutEdge: 10,
                                    openingRadius: 16, maxOpeningLoss: 0.06, keepsProtectedRegions: false)
        case (.challenge, .l1):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 3, minAreaOfMean: 0.50, minInscribedRadius: 42,
                                    maxAspect: 2.5, minIsoperimetric: 0.40, minCutAngleCosine: Self.cos30, minCutEdge: 10,
                                    openingRadius: 15, maxOpeningLoss: 0.06, keepsProtectedRegions: false)
        case (.challenge, .l2):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 3, minAreaOfMean: 0.50, minInscribedRadius: 40,
                                    maxAspect: 2.6, minIsoperimetric: 0.40, minCutAngleCosine: Self.cos30, minCutEdge: 10,
                                    openingRadius: 15, maxOpeningLoss: 0.06, keepsProtectedRegions: false)
        case (.challenge, .l3):
            return StickerCutRecipe(pieceCount: count, lloydIterations: 2, minAreaOfMean: 0.45, minInscribedRadius: 40,
                                    maxAspect: 2.8, minIsoperimetric: 0.35, minCutAngleCosine: Self.cos28, minCutEdge: 10,
                                    openingRadius: 15, maxOpeningLoss: 0.07, keepsProtectedRegions: false)
        }
    }

    /// The strictest recipe that deals `count` pieces (the authored fallback seeds must pass it).
    public static func strictestRecipe(pieces count: Int) -> StickerCutRecipe? {
        for card in allCases {
            for level in ActivityLevel.allCases where card.pieceCount(level) == count { return card.recipe(level) }
        }
        return nil
    }

    /// Every (card, star) pair, ★ first within each card.
    public static var ladder: [(card: StickerPuzzleCard, level: ActivityLevel)] {
        allCases.flatMap { card in ActivityLevel.allCases.map { (card, $0) } }
    }

    // Literal cosines: angles are never computed at run time (§3.12).
    static let cos28 = 0.882_947_592_858_927
    static let cos30 = 0.866_025_403_784_438_6
    static let cos32 = 0.848_048_096_156_426
    static let cos35 = 0.819_152_044_288_991_8
}

// MARK: - Stage layout

/// Where the board and tray sit on the 1280 × 720 stage, and the drag rules (§4.1, §5.1). The board maps the picture's
/// 1600 × 900 scene units at k = 0.52; every child-facing threshold is in stage units and divided by k for the engine.
public enum StickerPuzzleLayout {
    /// The header's lowest edge (as the maze and 貓貓天平).
    public static let headerBottom = CatBalanceLayout.headerBottom
    /// 16:9, the largest board that leaves a 372u tray.
    public static let board = LineMatchRect(x: 28, y: 132, width: 832, height: 468)
    public static let boardScale = 0.52
    public static let boardCornerRadius = 22.0
    public static let transform = StickerBoardTransform(origin: LineMatchPoint(x: board.x, y: board.y), scale: boardScale)
    /// The cream tray, 12u above the parent corner.
    public static let tray = LineMatchRect(x: 880, y: 132, width: 372, height: 416)
    /// A press within this of a tray cell picks it (the nearest cell wins).
    public static let trayHitMargin = 12.0
    /// 補條馬路's tested values (`GardenMazeLayout`): a press that moves more than 12u drags; within 140u of its own space
    /// the space glows; let go within 90u and it snaps.
    public static let dragThreshold = GardenMazeLayout.dragThreshold
    public static let previewRadius = GardenMazeLayout.previewRadius
    public static let snapRadius = GardenMazeLayout.snapRadius
    /// Big pieces: the sticker's middle over its own space grown by 24u also snaps; within 60u of it, the space glows.
    public static let slotGrace = 24.0
    public static let previewGrace = 60.0
    /// The snap's ease into place, the silent float home, and the wrong space's wobble until the sticker is home.
    public static let snapSeconds = 0.18
    public static let returnSeconds = GardenMazeLayout.tileFlightSeconds
    public static let wrongSeconds = GardenMazeBoard.wrongTileSeconds
    /// The slot number's cream halo and its margin from the outline.
    public static let labelHalo = 4.0
    public static let labelMargin = 6.0
    /// Keep-outs: the parent's long-press corner and the clock chip's place.
    public static let parentZone = ShapeTraceLayout.parentZone
    public static let clockKeepOut = StatusSlot.mainKeepOut
    public static let keepOuts = [parentZone, clockKeepOut]
    /// A held sticker's pen point stays out of this corner (12u beyond the parent zone).
    public static let parentCornerClear = LineMatchPoint(x: 1048, y: 548)
    /// Where a held sticker may be drawn: the stage inset by 16u, under the header.
    public static let dragBounds = LineMatchRect(x: 16, y: headerBottom, width: 1280 - 32, height: 720 - 16 - headerBottom)
    /// The touch areas: the board grown by 8u and the tray (never the header, which has Stampy's button, or the parent
    /// corner).
    public static let touchAreas = [LineMatchRect(x: board.x - 8, y: board.y - 8, width: board.width + 16, height: board.height + 16),
                                    tray]

    /// The pen point a held sticker is drawn at: clamped into `dragBounds`, then pushed out of the parent corner (to
    /// x 1048 or y 548, whichever is nearer).
    public static func clampedPen(_ point: LineMatchPoint) -> LineMatchPoint {
        var x = min(max(point.x, dragBounds.x), dragBounds.maxX)
        var y = min(max(point.y, dragBounds.y), dragBounds.maxY)
        if x > parentCornerClear.x && y > parentCornerClear.y {
            if x - parentCornerClear.x <= y - parentCornerClear.y { x = parentCornerClear.x } else { y = parentCornerClear.y }
        }
        return LineMatchPoint(x: x, y: y)
    }

    /// A sticker let go with its centroid at `centroid` (stage) snaps into its own space: within 90u of the space's
    /// centroid, or with its middle over the space grown by 24u.
    public static func snaps(centroid: LineMatchPoint, piece: Int, question: StickerPuzzleQuestion) -> Bool {
        guard question.partition.pieces.indices.contains(piece) else { return false }
        if centroid.distance(to: question.slotCentroid(piece)) <= snapRadius { return true }
        return question.slotPolygon(piece).signedDistance(transform.scene(centroid)) >= -slotGrace / boardScale
    }

    /// Held there, its own space glows: within 140u of the space's centroid, or its middle within 60u of the space.
    public static func previews(centroid: LineMatchPoint, piece: Int, question: StickerPuzzleQuestion) -> Bool {
        guard question.partition.pieces.indices.contains(piece) else { return false }
        if centroid.distance(to: question.slotCentroid(piece)) <= previewRadius { return true }
        return question.slotPolygon(piece).signedDistance(transform.scene(centroid)) >= -previewGrace / boardScale
    }
}

/// stage = origin + scale · scene: scene units (the picture's 1600 × 900) onto the stage.
public struct StickerBoardTransform: Sendable, Equatable {
    public let origin: LineMatchPoint
    public let scale: Double

    public init(origin: LineMatchPoint, scale: Double) {
        self.origin = origin
        self.scale = scale
    }

    public func stage(_ point: StickerPoint) -> LineMatchPoint {
        LineMatchPoint(x: origin.x + scale * point.x, y: origin.y + scale * point.y)
    }

    public func scene(_ point: LineMatchPoint) -> StickerPoint {
        StickerPoint(x: (point.x - origin.x) / scale, y: (point.y - origin.y) / scale)
    }
}

// MARK: - A dealt round

/// One sticker round: the scene and variant, the cut, the slot numbers and labels, the tray order and the 貼紙設定
/// snapshot. A pure function of (seed, card, star, catalog, history, settings).
public struct StickerPuzzleQuestion: Sendable, Equatable {
    /// The deal seed (a new one per ticket and per 試玩).
    public let round: String
    public let card: StickerPuzzleCard
    public let level: ActivityLevel
    public let sceneID: String
    public let variantID: String
    public let partition: StickerPartition
    public let digest: StickerCutDigest
    /// Per piece: where its number sits on the board.
    public let labels: [StickerSlotLabel]
    /// numbers[piece] = 1 … N (a random permutation, not reading order).
    public let numbers: [Int]
    /// Pieces in tray order: the first six are the visible cells, the rest wait in the stack.
    public let trayOrder: [Int]
    /// 英文數字: each number said in English after the Cantonese.
    public let englishNumbers: Bool
    /// A tap on an empty space says its number (placement stays drag only).
    public let slotTapReadsNumber: Bool
    /// The finished picture keeps faint white facet lines, like a real sticker book.
    public let retainFacetLines: Bool
    /// Which attempt cut it (−1: the scene's authored fallback seeds).
    public let cutAttempt: Int
    /// The scene the bag picked when another scene had to stand in for it (the app logs it).
    public let standInFor: String?

    public init(round: String, card: StickerPuzzleCard, level: ActivityLevel, sceneID: String, variantID: String,
                partition: StickerPartition, digest: StickerCutDigest, labels: [StickerSlotLabel], numbers: [Int],
                trayOrder: [Int], englishNumbers: Bool = false, slotTapReadsNumber: Bool = true,
                retainFacetLines: Bool = true, cutAttempt: Int = 0, standInFor: String? = nil) {
        self.round = round
        self.card = card
        self.level = level
        self.sceneID = sceneID
        self.variantID = variantID
        self.partition = partition
        self.digest = digest
        self.labels = labels
        self.numbers = numbers
        self.trayOrder = trayOrder
        self.englishNumbers = englishNumbers
        self.slotTapReadsNumber = slotTapReadsNumber
        self.retainFacetLines = retainFacetLines
        self.cutAttempt = cutAttempt
        self.standInFor = standInFor
    }

    public var pieceCount: Int { partition.pieceCount }

    /// `stickerPuzzle.v1.<card>.<scene>.<variant>.<pieces>.<cut8>`.
    public var itemID: String { "stickerPuzzle.v1.\(card.code).\(sceneID).\(variantID).\(pieceCount).\(digest.hex8)" }

    public var watermarkOpacity: Double { card.watermarkOpacity }

    /// The piece that carries number `number`.
    public func piece(numbered number: Int) -> Int? { numbers.firstIndex(of: number) }

    /// A slot's outline in scene units.
    public func slotPolygon(_ piece: Int) -> StickerPolygon { partition.polygon(piece) }

    /// A slot's area centroid on the stage.
    public func slotCentroid(_ piece: Int) -> LineMatchPoint {
        StickerPuzzleLayout.transform.stage(partition.polygon(piece).centroid)
    }

    /// The piece about its own centroid (scene units): the sticker's local frame (§4.2).
    public func localPolygon(_ piece: Int) -> StickerPolygon {
        let polygon = partition.polygon(piece)
        let centroid = polygon.centroid
        return polygon.translated(dx: -centroid.x, dy: -centroid.y)
    }

    /// The slot under a stage point (placed or not), if any.
    public func slot(at point: LineMatchPoint) -> Int? {
        let scene = StickerPuzzleLayout.transform.scene(point)
        guard partition.silhouette.contains(scene) else { return nil }
        return partition.pieces.indices.first { partition.polygon($0).contains(scene) }
    }
}

// MARK: - Deal facts

public enum StickerPuzzleFacts {
    /// `practice` of every deal and result of the three sticker cards.
    public static let practice = "sticker_puzzle"
    /// One thing to make: the picture (nothing to pick, nothing to guess).
    public static let slots = ["picture"]
}

extension PerfChoiceCatalog {
    /// A dealt sticker round: practice for the review (chance 1, no correct choice, `match_mode: guided`, never mastery
    /// evidence), with the card, scene, variant, piece count and the 貼紙設定 snapshot.
    public static func facts(stickerPuzzle question: StickerPuzzleQuestion) -> PerfDealFacts {
        let extra: [String: PerfValue] = [
            "practice": .string(StickerPuzzleFacts.practice),
            "card": .string(question.card.code),
            "scene": .string(question.sceneID),
            "variant": .string(question.variantID),
            "pieces": .int(question.pieceCount),
            "english": .bool(question.englishNumbers),
            "slot_taps_read": .bool(question.slotTapReadsNumber),
            LineMatchMode.fieldKey: .string(LineMatchMode.guided.rawValue)
        ]
        return PerfDealFacts(item: question.itemID, gen: QuestionGeneration.variants, level: question.level, chance: 1,
                             slots: StickerPuzzleFacts.slots, correctChoice: nil, tagsByChoice: [:], assetByChoice: [:],
                             extraDealtFields: extra)
    }
}
