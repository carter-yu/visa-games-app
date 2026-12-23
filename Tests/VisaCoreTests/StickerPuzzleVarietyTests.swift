import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (design §2.3–§2.5, Carter t503u 「輪廓要每次唔同」): one shuffle bag shared by the three cards — every
/// scene before any comes back, never the same outline twice in a row (also across a bag's end, a relaunch and a 試玩),
/// variants rotating per scene, a returning scene cut afresh, the history store's field-by-field recovery, and deals that
/// are pure functions of their inputs.
final class StickerPuzzleVarietyTests {
    private typealias S = StickerTestSupport

    func testBagDealsEverySceneBeforeAnyComesBack() {
        let catalog = S.threeScenes
        var history = StickerPuzzleHistory()
        var dealt: [String] = []
        for index in 0..<(4 * catalog.scenes.count) {
            let (card, level) = StickerPuzzleCard.ladder[(index * 4) % 9]
            let question = StickerPuzzleGenerator.make(seed: "bag-\(index)", card: card, level: level, catalog: catalog,
                                                       history: history)
            history.note(question, catalog: catalog)
            dealt.append(question.sceneID)
        }
        for block in stride(from: 0, to: dealt.count, by: catalog.scenes.count) {
            expectEqual(Set(dealt[block..<block + catalog.scenes.count]), Set(catalog.sceneIDs), "block \(block): \(dealt)")
        }
        for index in 1..<dealt.count { expectTrue(dealt[index] != dealt[index - 1], "never the same outline twice: \(dealt)") }
        // A one-scene catalog still deals (the bag never empties).
        let single = StickerSceneCatalog(scenes: [StickerSceneCatalog.builtIn.scenes[0]])
        var lonely = StickerPuzzleHistory()
        for index in 0..<3 {
            let question = StickerPuzzleGenerator.make(seed: "single-\(index)", card: .bigPieces, level: .l1, catalog: single,
                                                       history: lonely)
            lonely.note(question, catalog: single)
            expectEqual(question.sceneID, "raceCar")
        }
        print("  sticker variety: \(dealt.count) deals mixing the three cards and stars over a 3-scene bag — every block of 3 holds every scene once, never the same outline twice in a row (across blocks too): \(dealt.joined(separator: " "))")
    }

    func testVariantsRotatePerScene() {
        let catalog = StickerSceneCatalog.builtIn
        var history = StickerPuzzleHistory()
        var shown: [String: [String]] = [:]
        for index in 0..<12 {
            let question = StickerPuzzleGenerator.make(seed: "variant-\(index)", card: .matchNumbers, level: .l2,
                                                       catalog: catalog, history: history)
            history.note(question, catalog: catalog)
            shown[question.sceneID, default: []].append(question.variantID)
        }
        for (scene, variants) in shown.sorted(by: { $0.key < $1.key }) {
            expectEqual(variants.count, 6)
            for index in 1..<variants.count { expectTrue(variants[index] != variants[index - 1], "\(scene): \(variants)") }
            expectTrue(Set(variants).count >= 2)
            expectTrue(Set(variants).isSubset(of: ["day", "sunset", "night"]))
        }
        // A scene with one variant shows it every time.
        let scene = StickerSceneCatalog.builtIn.scenes[0]
        var one = scene.entry
        one.variants = [one.variants[0]]
        let onlyDay = StickerScene(entry: one)
        expectEqual(StickerPuzzleHistory(lastVariant: ["raceCar": "day"]).variantCandidates(for: onlyDay), ["day"])
        expectEqual(StickerPuzzleHistory(lastVariant: ["raceCar": "day"]).variantCandidates(for: scene), ["sunset", "night"])
        print("  sticker variety: each scene's background variant (day / sunset / night) never repeats on its return: \(shown.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value.joined(separator: ","))" }.joined(separator: "; "))")
    }

    func testReturningSceneGetsAFreshCut() {
        let single = StickerSceneCatalog(scenes: [StickerSceneCatalog.builtIn.scenes[1]])
        var history = StickerPuzzleHistory()
        var previous: StickerCutDigest?
        var distances: [Double] = []
        for index in 0..<6 {
            let question = StickerPuzzleGenerator.make(seed: "fresh-\(index)", card: .bigPieces, level: .l2, catalog: single,
                                                       history: history)
            if let previous {
                let moved = question.digest.meanNearestDistance(to: previous) * S.k
                distances.append(moved)
                expectTrue(question.digest.pieceCount != previous.pieceCount || moved >= StickerPuzzleHistory.freshDistance,
                           "a returning scene is cut differently (\(moved)u)")
                expectTrue(history.isFresh(question.digest, scene: question.sceneID, boardScale: S.k))
            }
            history.note(question, catalog: single)
            previous = question.digest
            expectFalse(history.isFresh(question.digest, scene: question.sceneID, boardScale: S.k), "the same cut is not fresh")
        }
        // Another piece count is always fresh.
        let other = StickerCutDigest(pieceCount: 9, centroids: previous?.centroids ?? [])
        expectTrue(history.isFresh(other, scene: "fireEngine", boardScale: S.k))
        print("  sticker variety: a scene dealt six times running is cut afresh each time (mean centroid moves \(distances.map { String(format: "%.0f", $0) }.joined(separator: ", "))u ≥ 45u)")
    }

    func testHistorySurvivesRelaunchAndBadData() throws {
        expectEqual(StickerPuzzleHistoryStore.key, "VisaGames.stickerPuzzleHistory.v1")
        for other in [GardenMazeHistoryStore.key, GardenMazeSettingsStore.key, StickerPuzzleSettingsStore.key] {
            expectTrue(other != StickerPuzzleHistoryStore.key)
        }
        let suite = "VisaGames.stickerHistory.\(UUID().uuidString)"
        let defaults = try stickerUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = StickerPuzzleHistoryStore(defaults: defaults)
        expectEqual(store.load(), StickerPuzzleHistory(), "missing → empty")
        let catalog = StickerSceneCatalog.builtIn
        var history = StickerPuzzleHistory()
        let question = StickerPuzzleGenerator.make(seed: "relaunch", card: .challenge, level: .l3, catalog: catalog)
        history.note(question, catalog: catalog)
        store.save(history)
        let reloaded = StickerPuzzleHistoryStore(defaults: defaults).load()
        expectEqual(reloaded, history, "a relaunch keeps the bag, the variant and the cut")
        expectEqual(reloaded.lastScene, question.sceneID)
        expectEqual(reloaded.lastCut[question.sceneID], question.digest)
        // After a relaunch the next deal is not the outline shown just before.
        let next = StickerPuzzleGenerator.make(seed: "after-relaunch", card: .bigPieces, level: .l1, catalog: catalog,
                                               history: reloaded)
        expectTrue(next.sceneID != question.sceneID)
        for corrupt in ["not json", "[]", "42", "", "{\"cycle\": 7, \"lastScene\": [1], \"lastVariant\": \"x\", \"lastCut\": []}"] {
            defaults.set(Data(corrupt.utf8), forKey: StickerPuzzleHistoryStore.key)
            expectEqual(store.load(), StickerPuzzleHistory(), "corrupt → empty: \(corrupt)")
        }
        // Field by field: a good field survives its broken neighbours; a broken cut entry is dropped alone.
        let mixed = "{\"cycle\": [\"raceCar\", 3, \"boat\"], \"lastScene\": \"raceCar\", \"lastVariant\": {\"raceCar\": \"sunset\", \"fireEngine\": 2},"
            + " \"lastCut\": {\"raceCar\": {\"pieces\": 2, \"centroids\": [[1, 2], [3, 4]]}, \"fireEngine\": {\"pieces\": 2, \"centroids\": [[1]]}}}"
        defaults.set(Data(mixed.utf8), forKey: StickerPuzzleHistoryStore.key)
        let partial = store.load()
        expectEqual(partial.cycle, ["raceCar", "boat"])
        expectEqual(partial.lastScene, "raceCar")
        expectEqual(partial.lastVariant, ["raceCar": "sunset"])
        expectEqual(partial.lastCut, ["raceCar": StickerCutDigest(pieceCount: 2, centroids: [S.point(1, 2), S.point(3, 4)])])
        // Unknown scenes are ignored at deal time: "boat" never blocks the bag.
        expectEqual(partial.sceneCandidates(in: catalog), ["fireEngine"])
        expectEqual(StickerPuzzleHistory(cycle: ["boat", "plane"]).sceneCandidates(in: catalog), ["raceCar", "fireEngine"])
        print("  sticker variety: the bag, last variant and last cut survive a relaunch (VisaGames.stickerPuzzleHistory.v1, own key) and the next deal avoids the last outline; corrupt payloads give an empty history, mixed ones keep their good fields; unknown scenes are ignored")
    }

    func testPlaytestAndChildShareTheBag() {
        let catalog = StickerSceneCatalog.builtIn
        var history = StickerPuzzleHistory()
        for round in 0..<4 {
            let playtest = StickerPuzzleGenerator.make(seed: "playtest-\(round)", card: .matchNumbers, level: .l1, catalog: catalog,
                                                       history: history)
            history.note(playtest, catalog: catalog)
            let child = StickerPuzzleGenerator.make(seed: "child-\(round)", card: .bigPieces, level: .l2, catalog: catalog,
                                                    history: history)
            history.note(child, catalog: catalog)
            expectTrue(child.sceneID != playtest.sceneID, "a 試玩 and the child's next round never share the outline")
        }
        print("  sticker variety: a 試玩 deal followed by a child deal (another card) never repeats the outline — one bag for both lanes and all three cards")
    }

    func testDealsArePureAndAvoidTheLastItem() {
        let catalog = StickerSceneCatalog.builtIn
        let settings = StickerPuzzleSettings(englishNumbers: true, tapEmptyReadsNumber: false, retainFacetLines: false)
        let first = StickerPuzzleGenerator.make(seed: "pure", card: .challenge, level: .l2, catalog: catalog, settings: settings)
        let again = StickerPuzzleGenerator.make(seed: "pure", card: .challenge, level: .l2, catalog: catalog, settings: settings)
        expectEqual(first, again, "the same inputs deal the same round")
        expectTrue(first.englishNumbers && !first.slotTapReadsNumber && !first.retainFacetLines, "the 貼紙設定 snapshot")
        expectEqual(first.round, "pure")
        expectTrue(first.itemID.hasPrefix("stickerPuzzle.v1.challenge.\(first.sceneID).\(first.variantID).10."))
        expectEqual(first.itemID.split(separator: ".").last?.count, 8)
        let avoided = StickerPuzzleGenerator.make(seed: "pure", card: .challenge, level: .l2, catalog: catalog,
                                                  avoidingItem: first.itemID)
        expectTrue(avoided.itemID != first.itemID, "a re-deal of the last item tries again")
        let otherSeed = StickerPuzzleGenerator.make(seed: "pure-2", card: .challenge, level: .l2, catalog: catalog)
        expectTrue(otherSeed.digest != first.digest)
        // Each card's reference round: the first scene and variant, the ★ count, deterministic.
        for card in StickerPuzzleCard.allCases {
            let reference = StickerPuzzleGenerator.reference(card, catalog: catalog)
            expectEqual(reference, StickerPuzzleGenerator.reference(card, catalog: catalog))
            expectEqual(reference.sceneID, "raceCar")
            expectEqual(reference.variantID, "day")
            expectEqual(reference.pieceCount, card.pieceCount(.l1))
            expectEqual(reference.round, "reference")
            expectNil(reference.standInFor)
        }
        print("  sticker variety: deals are pure functions of seed, card, star, catalog, history and settings (the 貼紙設定 snapshot rides along); item ids stickerPuzzle.v1.<card>.<scene>.<variant>.<N>.<cut8>; an avoided item re-deals; each card's reference round is fixed")
    }
}
