import Foundation

// 椰子糖貼紙拼圖 (design §2.4, §2.5, §3.14): the deal, a pure function of (seed, card, star, catalog, history, settings),
// so the 試玩 and the child's lane call the same code and the records can rebuild what the child saw. The next scene of
// the shared bag, a variant not shown last time for it, a fresh cut (re-rolled when it resembles that scene's last cut),
// numbers 1…N as a random permutation (6 and 9 never neighbours), and a tray order (6 and 9 never in view together). A deal
// never fails: a scene whose cut fails even with its authored seeds stands aside for the next one, then the built-in ones.

public enum StickerPuzzleGenerator {
    /// A returning scene's cut is re-rolled at most this many times to look different from its last cut.
    public static let maxFreshRerolls = 8

    /// A round of `card` at `level`. A re-deal of the avoided item tries again (at most `QuestionGeneration.maxRerolls`).
    public static func make(seed: String, card: StickerPuzzleCard, level: ActivityLevel, catalog: StickerSceneCatalog,
                            history: StickerPuzzleHistory = StickerPuzzleHistory(),
                            settings: StickerPuzzleSettings = .defaults,
                            avoidingItem: String? = nil) -> StickerPuzzleQuestion {
        var question = deal(seed: seed, salt: 0, card: card, level: level, catalog: catalog, history: history,
                            settings: settings)
        var salt = 1
        while question.itemID == avoidingItem, salt <= QuestionGeneration.maxRerolls {
            question = deal(seed: seed, salt: salt, card: card, level: level, catalog: catalog, history: history,
                            settings: settings)
            salt += 1
        }
        return question
    }

    private static func deal(seed: String, salt: Int, card: StickerPuzzleCard, level: ActivityLevel,
                             catalog: StickerSceneCatalog, history: StickerPuzzleHistory,
                             settings: StickerPuzzleSettings) -> StickerPuzzleQuestion {
        var rng = QuestionRNG(seed: seed, salt: "stickerPuzzle.\(card.code).\(salt)")
        let recipe = card.recipe(level)
        let candidates = history.sceneCandidates(in: catalog)
        let picked = candidates.isEmpty ? nil : rng.pick(candidates)
        // The bag's scene first; only when even its authored seeds fail, the other candidates, the rest of the catalog and
        // the built-in scenes stand in (in that order).
        var order: [StickerScene] = []
        for id in (picked.map { [$0] } ?? []) + candidates + catalog.sceneIDs where !order.contains(where: { $0.id == id }) {
            order.append(catalog.scene(id))
        }
        for scene in StickerSceneCatalog.builtIn.scenes where !order.contains(where: { $0.id == scene.id }) {
            order.append(scene)
        }
        for scene in order {
            let variants = history.variantCandidates(for: scene)
            guard !variants.isEmpty else { continue }
            let variant = rng.pick(variants)
            let cutSalt = "\(card.code).\(salt)"
            let last = history.lastCut[scene.id]
            guard var cut = StickerPartitioner.cut(scene: scene, recipe: recipe, seed: seed, salt: "\(cutSalt).0",
                                                   avoiding: last) else {
                continue
            }
            // A returning scene must look new inside: re-roll a cut too like its last one, keeping the most different.
            var best = cut
            var reroll = 0
            while !history.isFresh(cut.digest, scene: scene.id, boardScale: StickerPuzzleLayout.boardScale),
                  reroll < maxFreshRerolls {
                reroll += 1
                guard let next = StickerPartitioner.cut(scene: scene, recipe: recipe, seed: seed, salt: "\(cutSalt).\(reroll)",
                                                        avoiding: last) else { break }
                if let last, next.digest.meanNearestDistance(to: last) > best.digest.meanNearestDistance(to: last) {
                    best = next
                }
                cut = next
            }
            if !history.isFresh(cut.digest, scene: scene.id, boardScale: StickerPuzzleLayout.boardScale) { cut = best }
            return assemble(seed: seed, card: card, level: level, scene: scene, variant: variant, cut: cut,
                            settings: settings, rng: &rng, standInFor: scene.id == picked ? nil : picked)
        }
        // Unreachable with a tested built-in catalog: the whole silhouette as one sticker, so the round still completes.
        let scene = order.first ?? StickerSceneCatalog.builtIn.scenes[0]
        return assemble(seed: seed, card: card, level: level, scene: scene, variant: scene.variants.first?.id ?? "day",
                        cut: StickerPartitioner.wholeCut(silhouette: scene.silhouette), settings: settings, rng: &rng,
                        standInFor: picked)
    }

    /// Each card's fixed reference round (the parent well, the facts fallback): the catalog's first scene and variant, the
    /// card's ★ count, seed "reference".
    public static func reference(_ card: StickerPuzzleCard, catalog: StickerSceneCatalog) -> StickerPuzzleQuestion {
        let scene = catalog.scenes.first ?? StickerSceneCatalog.builtIn.scenes[0]
        let seed = "reference"
        var rng = QuestionRNG(seed: seed, salt: "stickerPuzzle.\(card.code).reference")
        let cut = StickerPartitioner.cut(scene: scene, recipe: card.recipe(.l1), seed: seed, salt: "\(card.code).reference")
            ?? StickerPartitioner.wholeCut(silhouette: scene.silhouette)
        return assemble(seed: seed, card: card, level: .l1, scene: scene, variant: scene.variants.first?.id ?? "day",
                        cut: cut, settings: .defaults, rng: &rng, standInFor: nil)
    }

    private static func assemble(seed: String, card: StickerPuzzleCard, level: ActivityLevel, scene: StickerScene,
                                 variant: String, cut: StickerCut, settings: StickerPuzzleSettings,
                                 rng: inout QuestionRNG, standInFor: String?) -> StickerPuzzleQuestion {
        let partition = cut.partition
        let numbers = StickerNumbering.numbers(for: partition, rng: &rng)
        let tray = StickerNumbering.trayOrder(numbers: numbers, visible: StickerTray.visibleCells, rng: &rng)
        let labels = partition.pieces.indices.map {
            StickerPolylabel.label(for: partition.polygon($0), number: numbers[$0], preferredHeight: card.digitHeight,
                                   minimumHeight: card.minimumDigitHeight, boardScale: StickerPuzzleLayout.boardScale)
        }
        return StickerPuzzleQuestion(round: seed, card: card, level: level, sceneID: scene.id, variantID: variant,
                                     partition: partition, digest: cut.digest, labels: labels, numbers: numbers,
                                     trayOrder: tray, englishNumbers: settings.englishNumbers,
                                     slotTapReadsNumber: settings.tapEmptyReadsNumber,
                                     retainFacetLines: settings.retainFacetLines, cutAttempt: cut.attempt,
                                     standInFor: standInFor)
    }
}

/// Slot numbers and tray order (§2.4).
public enum StickerNumbering {
    /// 1…N as a random permutation over the pieces (not reading order: the child cannot sweep left to right). Kept from
    /// `CountQuestion.isWellFormed` ("6 and 9 look alike"): when N ≥ 9, the pieces numbered 6 and 9 are never neighbours
    /// (at most 20 deterministic swaps).
    public static func numbers(for partition: StickerPartition, rng: inout QuestionRNG) -> [Int] {
        let count = partition.pieceCount
        guard count >= 1 else { return [] }
        var numbers = rng.shuffled(Array(1...count))
        guard count >= 9 else { return numbers }
        let adjacency = partition.adjacency
        var swaps = 0
        while swaps < 20, let six = numbers.firstIndex(of: 6), let nine = numbers.firstIndex(of: 9),
              adjacency[six].contains(nine) {
            swaps += 1
            if let target = numbers.indices.first(where: { $0 != six && $0 != nine && !adjacency[six].contains($0) }) {
                numbers.swapAt(nine, target)
            } else if let target = numbers.indices.first(where: { $0 != six && $0 != nine && !adjacency[nine].contains($0) }) {
                numbers.swapAt(six, target)
            } else {
                break
            }
        }
        return numbers
    }

    /// A second permutation (piece indices, tray order): the first `visible` start in the cells, the rest wait. When N ≥ 9
    /// the first `visible` never hold both 6 and 9 (the later one trades places with the first waiting sticker that is
    /// neither).
    public static func trayOrder(numbers: [Int], visible: Int, rng: inout QuestionRNG) -> [Int] {
        var order = rng.shuffled(Array(numbers.indices))
        guard numbers.count >= 9, numbers.count > visible,
              let six = order.firstIndex(where: { numbers[$0] == 6 }),
              let nine = order.firstIndex(where: { numbers[$0] == 9 }),
              six < visible, nine < visible else { return order }
        if let waiting = (visible..<order.count).first(where: { numbers[order[$0]] != 6 && numbers[order[$0]] != 9 }) {
            order.swapAt(max(six, nine), waiting)
        }
        return order
    }
}
