import Foundation

/// Static facts about each catalog item for performance records (v0.20.0):
/// item id, chance level, screen slots, option assets and confusion tags (design §4.2).
/// Pure functions of the catalog and the round's deal seed — the same `presented*`
/// functions the child views use — so a recorded slot is the slot the child saw.
public enum PerfChoiceCatalog {
    /// Catalog `completionID` of each kind's fixed v0 item. Generated kinds (v0.22.0) take
    /// their item from the dealt question: `facts(count:seed:)` / `facts(findSame:seed:)`.
    public static func item(for kind: ActivityKind) -> String {
        switch kind {
        case .twoPictureChoose: return ActivityCatalog.twoPictureQuestion().completionID
        case .findTheSame: return ActivityCatalog.findSameQuestion().completionID
        case .countVehicles: return ActivityCatalog.countQuestion().completionID
        case .sequenceShortToLong: return ActivityCatalog.sequenceQuestion().completionID
        case .halfMatch: return ActivityCatalog.halfMatchQuestion().completionID
        case .shapeCousin: return ActivityCatalog.shapeCousinQuestion().completionID
        case .capacityCompare: return ActivityCatalog.capacityCompareQuestion().completionID
        case .moreFewer: return ActivityCatalog.moreFewerQuestion().completionID
        case .shadowMatch: return ActivityCatalog.shadowMatchQuestion().completionID
        case .emptyBay: return ActivityCatalog.emptyBayQuestion().completionID
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:
            return ActivityCatalog.lineMatchQuestion().itemID
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree:
            return ShapeTraceGenerator.reference(kind: kind).itemID
        case .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish:
            return TapCountGenerator.reference(kind: kind).itemID
        case .tapLetterAll, .tapLetterWrite: return "tapLetter.all.reference"
        case .tapHanziAll, .tapHanziWrite: return "tapHanzi.all.reference"
        // patterns-sorting (design §6.2): generated kinds; the dealt question carries its own item.
        case .patternNext, .patternMake, .oddOneOut, .sortGarages: return "\(kind.rawValue).reference"
        case .traceOrientedLines: return OrientedLineGenerator.reference.itemID
        // 貓貓天平: generated; the dealt question carries its own item (the reference is 3 cats / 7 / 1 + 2).
        case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
             .catBalanceAddEnglish:
            return CatBalanceGenerator.reference(kind: kind).itemID
        // 椰子糖車車迷宮: generated; the dealt round carries its own item (the reference is each card's first ★ route).
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery:
            return GardenMazeGenerator.reference(kind.gardenMazeSubmode ?? .carWalk).itemID
        // 椰子糖貼紙拼圖: generated; the dealt round carries its own item (this static catalogue has no scene catalog, so the
        // card's reference is a fixed string, as 跟住排's).
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge:
            return "stickerPuzzle.v1.\((kind.stickerPuzzleCard ?? .bigPieces).code).reference"
        }
    }

    /// Chance of a first-try right answer by guessing (design §3.3).
    public static func chance(for kind: ActivityKind) -> Double {
        switch kind {
        case .twoPictureChoose, .capacityCompare, .moreFewer:
            return 0.5
        case .findTheSame, .countVehicles, .halfMatch, .shapeCousin, .shadowMatch, .emptyBay:
            return 1.0 / 3.0
        case .sequenceShortToLong:
            return 1.0 / 24.0
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:
            // Guessing every line right: 1 / pairs! (★ 1/2, ★★ 1/6, ★★★ 1/24). Per-kind
            // mastery uses the ★★ value; dealt questions carry their own chance.
            // Guided kinds are practice-only (chance unused for mastery).
            return 1.0 / 6.0
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree:
            // Practice only: nothing to guess, never mastery evidence (design D10).
            return 1.0
        case .tapCountAll, .tapCountTrace, .tapCountAllEnglish, .tapCountTraceEnglish:
            // Practice only: every vehicle is tapped, nothing to guess (number-quantity D13).
            return 1.0
        case .tapCountPick, .tapCountPickEnglish:
            // Picking 1…N at random hits exactly T with chance 1/N; dealt rounds carry their own N.
            return 1.0 / Double(TapCountGenerator.reference(kind: .tapCountPick).count)
        // Two targets among ten cards (hanzi run 1 keeps the letters' 1/45).
        case .tapLetterAll, .tapLetterWrite, .tapHanziAll, .tapHanziWrite: return 1.0 / 45.0
        // Design §6.1 reference values; dealt rounds write their own (1/2, 1/3, 1/9, 1/4, 1/2ⁿ). 自己排 is practice.
        case .patternNext: return 1.0 / 3.0
        case .oddOneOut: return 1.0 / 4.0
        case .sortGarages: return 1.0 / 16.0
        case .patternMake: return 1.0
        // 畫直線・四方: practice only, nothing to guess (like 畫直線 · 熱身).
        case .traceOrientedLines: return 1.0
        // 貓貓天平: practice only, nothing to guess (D2).
        case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
             .catBalanceAddEnglish:
            return 1.0
        // 椰子糖車車迷宮: practice only, one way to go, nothing to guess.
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery: return 1.0
        // 椰子糖貼紙拼圖: practice only, every sticker has its one space, nothing to guess.
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge: return 1.0
        }
    }

    /// Choice ids left-to-right as drawn for this deal seed.
    public static func slots(kind: ActivityKind, seed: String) -> [String] {
        switch kind {
        case .twoPictureChoose:
            return ActivityCatalog.twoPictureQuestion().presentedOptions(seed: seed).map(\.id)
        case .findTheSame:
            return ActivityCatalog.findSameQuestion().presentedOptions(seed: seed).map(\.id)
        case .countVehicles:
            return ActivityCatalog.countQuestion().presentedChoiceCounts(seed: seed).map { "count-\($0)" }
        case .sequenceShortToLong:
            return ActivityCatalog.sequenceQuestion().presentedAssetIDs(seed: seed)
        case .halfMatch:
            return ActivityCatalog.halfMatchQuestion().presentedOptions(seed: seed).map(\.id)
        case .shapeCousin:
            return ActivityCatalog.shapeCousinQuestion().presentedOptions(seed: seed).map(\.id)
        case .capacityCompare:
            return ActivityCatalog.capacityCompareQuestion().presentedOptions(seed: seed).map(\.id)
        case .moreFewer:
            return ActivityCatalog.moreFewerQuestion().presentedSides(seed: seed).map { "lot-\($0.rawValue)" }
        case .shadowMatch:
            return ActivityCatalog.shadowMatchQuestion().presentedOptions(seed: seed).map(\.id)
        case .emptyBay:
            return ActivityCatalog.emptyBayQuestion().presentedBays(seed: seed).map(\.id)
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:
            return ActivityCatalog.lineMatchQuestion().rightKeys
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree:
            return ShapeTraceGenerator.reference(kind: kind).shapes.map(\.slot)
        case .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish:
            return TapCountGenerator.reference(kind: kind).occupiedBays.map { "bay-\($0)" }
        case .tapLetterAll, .tapLetterWrite, .tapHanziAll, .tapHanziWrite: return (0..<10).map { "card-\($0)" }
        case .patternNext, .patternMake, .oddOneOut, .sortGarages: return PatternSortFacts.referenceChoices(kind)
        case .traceOrientedLines: return OrientedLineFacts.slots(OrientedLineGenerator.reference)
        case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
             .catBalanceAddEnglish:
            return CatBalanceFacts.slots
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery: return GardenMazeFacts.slots
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge: return StickerPuzzleFacts.slots
        }
    }

    /// Every selectable choice id of the kind's item, in catalog order.
    public static func allChoices(for kind: ActivityKind) -> [String] {
        switch kind {
        case .twoPictureChoose: return ActivityCatalog.twoPictureQuestion().options.map(\.id)
        case .findTheSame: return ActivityCatalog.findSameQuestion().options.map(\.id)
        case .countVehicles: return ActivityCatalog.countQuestion().choiceCounts.map { "count-\($0)" }
        case .sequenceShortToLong: return ActivityCatalog.sequenceQuestion().orderedAssetIDs
        case .halfMatch: return ActivityCatalog.halfMatchQuestion().options.map(\.id)
        case .shapeCousin: return ActivityCatalog.shapeCousinQuestion().options.map(\.id)
        case .capacityCompare: return ActivityCatalog.capacityCompareQuestion().options.map(\.id)
        case .moreFewer: return ["lot-left", "lot-right"]
        case .shadowMatch: return ActivityCatalog.shadowMatchQuestion().options.map(\.id)
        case .emptyBay: return ActivityCatalog.emptyBayQuestion().bays.map(\.id)
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:
            return ActivityCatalog.lineMatchQuestion().pairs.map(\.key)
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree:
            return ShapeTraceGenerator.reference(kind: kind).shapes.map(\.slot)
        case .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish:
            return TapCountGenerator.reference(kind: kind).occupiedBays.map { "bay-\($0)" }
        case .tapLetterAll, .tapLetterWrite, .tapHanziAll, .tapHanziWrite: return (0..<10).map { "card-\($0)" }
        case .patternNext, .patternMake, .oddOneOut, .sortGarages: return PatternSortFacts.referenceChoices(kind)
        case .traceOrientedLines: return OrientedLineFacts.slots(OrientedLineGenerator.reference)
        case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
             .catBalanceAddEnglish:
            return CatBalanceFacts.slots
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery: return GardenMazeFacts.slots
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge: return StickerPuzzleFacts.slots
        }
    }

    /// The right answer's choice id. Sequence and line match (multi-step, judged at 完成) have
    /// no single right choice (nil).
    public static func correctChoice(for kind: ActivityKind) -> String? {
        switch kind {
        case .twoPictureChoose: return ActivityCatalog.twoPictureQuestion().correctOptionID
        case .findTheSame: return ActivityCatalog.findSameQuestion().correctOptionID
        case .countVehicles: return "count-\(ActivityCatalog.countQuestion().correctCount)"
        case .sequenceShortToLong: return nil
        case .halfMatch: return ActivityCatalog.halfMatchQuestion().correctOptionID
        case .shapeCousin: return ActivityCatalog.shapeCousinQuestion().correctOptionID
        case .capacityCompare: return ActivityCatalog.capacityCompareQuestion().correctOptionID
        case .moreFewer: return "lot-\(ActivityCatalog.moreFewerQuestion().correctSide.rawValue)"
        case .shadowMatch: return ActivityCatalog.shadowMatchQuestion().correctOptionID
        case .emptyBay: return ActivityCatalog.emptyBayQuestion().correctBayID
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge: return nil
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree: return nil
        // 揀啱數 is judged at OK (`submit`, from the dealt facts) — no single right bay.
        case .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish: return nil
        case .tapLetterAll, .tapLetterWrite, .tapHanziAll, .tapHanziWrite: return nil
        // Generated: the right choice comes with each dealt question (`PatternSortFacts`).
        case .patternNext, .patternMake, .oddOneOut, .sortGarages: return nil
        case .traceOrientedLines: return nil
        case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
             .catBalanceAddEnglish:
            return nil
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery: return nil
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge: return nil
        }
    }

    /// Picture asset behind a choice. Nil for numerals and parking lots.
    public static func asset(kind: ActivityKind, choice: String) -> String? {
        func option(_ options: [ActivityOption]) -> String? {
            options.first { $0.id == choice }?.assetID
        }
        switch kind {
        case .twoPictureChoose: return option(ActivityCatalog.twoPictureQuestion().options)
        case .findTheSame: return option(ActivityCatalog.findSameQuestion().options)
        case .countVehicles: return nil
        case .sequenceShortToLong:
            return ActivityCatalog.sequenceQuestion().orderedAssetIDs.contains(choice) ? choice : nil
        case .halfMatch: return option(ActivityCatalog.halfMatchQuestion().options)
        case .shapeCousin: return option(ActivityCatalog.shapeCousinQuestion().options)
        case .capacityCompare: return option(ActivityCatalog.capacityCompareQuestion().options)
        case .moreFewer: return nil
        case .shadowMatch: return option(ActivityCatalog.shadowMatchQuestion().options)
        case .emptyBay:
            guard let bay = ActivityCatalog.emptyBayQuestion().bays.first(where: { $0.id == choice }) else {
                return nil
            }
            return bay.vehicleAssetID ?? "empty"
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge: return nil
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree: return nil
        case .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish: return nil
        case .tapLetterAll, .tapLetterWrite, .tapHanziAll, .tapHanziWrite: return nil
        case .patternNext, .patternMake, .oddOneOut, .sortGarages: return nil
        case .traceOrientedLines: return nil
        case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
             .catBalanceAddEnglish:
            return nil
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery: return nil
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge: return nil
        }
    }

    /// Static confusion tags of a wrong option (design §4.2). Correct options have none.
    /// Sequence tags depend on the tap context: use `sequenceTags`.
    public static func tags(kind: ActivityKind, choice: String) -> [String] {
        switch (kind, choice) {
        case (.twoPictureChoose, "opt-hktaxi"): return ["same_color", "shorter"]
        case (.findTheSame, "find-nytaxi"): return ["same_shape", "diff_color"]
        case (.findTheSame, "find-fire"): return ["same_color", "diff_shape", "longer"]
        case (.countVehicles, "count-2"): return ["under_by_1"]
        case (.countVehicles, "count-4"): return ["over_by_1"]
        case (.halfMatch, "half-bus"): return ["same_color", "long_vehicle"]
        case (.halfMatch, "half-tanker"): return ["diff_color", "diff_shape"]
        case (.shapeCousin, "shape-cone"): return ["triangle", "warm_color"]
        case (.shapeCousin, "shape-toolbox"): return ["rectangle", "warm_color"]
        case (.capacityCompare, "cap-taxi"): return ["smaller"]
        case (.moreFewer, "lot-left"): return ["fewer", "smaller_vehicles"]
        case (.shadowMatch, "shadow-fire"): return ["long_vehicle"]
        case (.shadowMatch, "shadow-truck"): return ["boxy_outline"]
        case (.emptyBay, "bay-a"), (.emptyBay, "bay-c"): return ["occupied", "vehicle_attraction"]
        default: return []
        }
    }

    /// Wrong convoy tap: `rank_error:<signed>`, `longest_first` when the first tap is the
    /// longest vehicle, `screen_order` when the tapped card was the leftmost untapped slot.
    public static func sequenceTags(
        tapped: String,
        expected: String?,
        tappedSoFar: [String],
        presented: [String]
    ) -> [String] {
        let order = ActivityCatalog.sequenceQuestion().orderedAssetIDs
        guard let expected, tapped != expected,
              let tappedRank = order.firstIndex(of: tapped),
              let expectedRank = order.firstIndex(of: expected) else { return [] }
        var tags = ["rank_error:\(tappedRank - expectedRank)"]
        if tappedSoFar.isEmpty, tapped == order.last { tags.append("longest_first") }
        if let leftmost = presented.first(where: { !tappedSoFar.contains($0) }), leftmost == tapped {
            tags.append("screen_order")
        }
        return tags
    }
}

/// Picker page / slot arithmetic (4×2 pages of `VideoPickerDeck.pageSize`).
public enum PerfPickerPlacement {
    /// (page, slot) for a deck index. Slot is row-major 0–7 on the 4×2 page.
    public static func placement(deckIndex: Int, pageSize: Int = VideoPickerDeck.pageSize) -> (page: Int, slot: Int)? {
        guard deckIndex >= 0, pageSize > 0 else { return nil }
        return (deckIndex / pageSize, deckIndex % pageSize)
    }

    /// Ids fully drawn on `page` (the 15% peek of the next page is not an impression).
    public static func ids(deck: [String], page: Int, pageSize: Int = VideoPickerDeck.pageSize) -> [String] {
        VideoPickerDeck.page(deck, index: page, pageSize: pageSize)
    }
}
