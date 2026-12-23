import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (design §1.1, §1.4, §1.5, §6.1, Carter's decisions of 2026-12-23): the three cards' ladders, watermarks
/// and recipes, 貼紙設定 and its store (tap-to-hear on, facet lines kept, English numbers off; forward compatible field by
/// field), and copy that is Hong Kong Traditional Chinese + English only in every file of the family. The cards'
/// `ActivityKind` registration comes with the app wiring in the next slice.
final class StickerPuzzleCoreTests {
    private typealias S = StickerTestSupport

    func testLaddersCountsAndWatermarks() {
        let counts = StickerPuzzleCard.allCases.map { card in ActivityLevel.allCases.map { card.pieceCount($0) } }
        expectEqual(counts, [[5, 6, 6], [7, 8, 8], [9, 10, 10]])
        expectEqual(StickerPuzzleCard.allCases.map(\.watermarkOpacity), [0.22, 0.15, 0.10])
        expectEqual(StickerPuzzleCard.allCases.map(\.digitHeight), [40, 36, 32])
        expectEqual(StickerPuzzleCard.allCases.map(\.code), ["big", "match", "challenge"])
        expectEqual(StickerPuzzleCard.allCases.map(\.rawValue), ["bigPieces", "matchNumbers", "challenge"])
        expectEqual(StickerPuzzleCard.allCases.map(\.usesWaitingStack), [false, true, true])
        expectEqual(StickerPuzzleCard.allCases.map(StickerPuzzleCopy.cardTitle),
                    ["椰子糖貼貼紙 · 大塊塊", "椰子糖貼貼紙 · 對號碼", "椰子糖貼貼紙 · 挑戰版"])
        expectEqual(StickerPuzzleCard.allCases.map(StickerPuzzleCopy.cardEnglish),
                    ["Coconut Candy Stickers · Big pieces", "Coconut Candy Stickers · Match the numbers",
                     "Coconut Candy Stickers · Challenge"])
        expectEqual(StickerPuzzleCopy.familyTitle, "椰子糖貼紙拼圖")
        // The ladder's shape: within a card, more pieces or a livelier ★★★ (fewer Lloyd rounds, wider limits, same count).
        for card in StickerPuzzleCard.allCases {
            let r1 = card.recipe(.l1), r2 = card.recipe(.l2), r3 = card.recipe(.l3)
            expectEqual(r3.pieceCount, r2.pieceCount)
            expectTrue(r3.lloydIterations < r2.lloydIterations)
            expectTrue(r3.maxAspect >= r2.maxAspect && r3.minIsoperimetric <= r2.minIsoperimetric
                       && r3.minCutAngleCosine >= r2.minCutAngleCosine && r3.minCutEdge <= r2.minCutEdge
                       && r3.maxOpeningLoss >= r2.maxOpeningLoss && r3.minAreaOfMean <= r2.minAreaOfMean)
            expectTrue(r2.pieceCount >= r1.pieceCount)
            for recipe in [r1, r2, r3] {
                expectEqual(recipe.maxAttempts, 24)
                // Every slot number fits the smallest piece the recipe allows ("10" at 32u included).
                let widest = StickerPolylabel.clearance(number: recipe.pieceCount >= 10 ? 10 : 4, digitHeight: card.digitHeight,
                                                        boardScale: S.k) * S.k
                expectTrue(widest <= recipe.minInscribedRadius, "\(card) \(recipe.pieceCount): \(widest)u ≤ \(recipe.minInscribedRadius)u")
            }
        }
        // 椰子糖's face stays whole on 大塊塊 ★ and ★★ and 對號碼 ★ only.
        let keeps = StickerPuzzleCard.ladder.filter { $0.card.recipe($0.level).keepsProtectedRegions }.map { "\($0.card.code)\($0.level.rawValue)" }
        expectEqual(keeps, ["big1", "big2", "match1"])
        // The strictest recipe per count is the one the authored fallback seeds must pass.
        for count in 5...10 {
            guard let strict = StickerPuzzleCard.strictestRecipe(pieces: count) else { preconditionFailure("\(count)") }
            for (card, level) in StickerPuzzleCard.ladder where card.pieceCount(level) == count {
                let other = card.recipe(level)
                expectTrue(other.minAreaOfMean <= strict.minAreaOfMean && other.minInscribedRadius <= strict.minInscribedRadius
                           && other.maxAspect >= strict.maxAspect && other.minIsoperimetric <= strict.minIsoperimetric
                           && other.minCutAngleCosine >= strict.minCutAngleCosine && other.minCutEdge <= strict.minCutEdge
                           && other.maxOpeningLoss >= strict.maxOpeningLoss
                           && (strict.keepsProtectedRegions || !other.keepsProtectedRegions))
            }
        }
        expectNil(StickerPuzzleCard.strictestRecipe(pieces: 11))
        expectEqual(StickerPuzzleCopy.ladder(.bigPieces, .l1), "★ 五塊，切得平均")
        expectEqual(StickerPuzzleCopy.ladder(.challenge, .l3), "★★★ 十塊，形狀變化多啲")
        expectEqual(StickerPuzzleCopy.ladder(.matchNumbers, .l2), "★★ 八塊")
        expectEqual(StickerPuzzleCopy.ladderEnglish(.matchNumbers, .l3), "★★★ 8 pieces, livelier shapes")
        print("  sticker core: 大塊塊 5 / 6 / 6 at 22%, 對號碼 7 / 8 / 8 at 15%, 挑戰版 9 / 10 / 10 at 10% (digits 40 / 36 / 32u); ★★★ keeps the count with a livelier cut; every recipe leaves room for its slot numbers; 椰子糖's face kept on big ★, big ★★, match ★")
    }

    func testSettingsDefaultsAndStoreReadFieldByField() throws {
        // Carter (2026-12-23): a tap on an empty space says its number (on), finished pictures keep faint facet lines (on).
        expectEqual(StickerPuzzleSettings.defaults,
                    StickerPuzzleSettings(englishNumbers: false, tapEmptyReadsNumber: true, retainFacetLines: true))
        expectEqual(StickerPuzzleSettingsStore.key, "VisaGames.stickerPuzzleSettings.v1")
        expectTrue(StickerPuzzleSettingsStore.key != GardenMazeSettingsStore.key && StickerPuzzleSettingsStore.key != StickerPuzzleHistoryStore.key)
        let suite = "VisaGames.stickerSettings.\(UUID().uuidString)"
        let defaults = try stickerUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = StickerPuzzleSettingsStore(defaults: defaults)
        expectEqual(store.load(), .defaults, "missing → defaults")
        let changed = StickerPuzzleSettings(englishNumbers: true, tapEmptyReadsNumber: false, retainFacetLines: false)
        store.save(changed)
        expectEqual(StickerPuzzleSettingsStore(defaults: defaults).load(), changed, "a fresh store reads it back")
        expectEqual(String(decoding: StickerPuzzleSettingsStore.encode(changed), as: UTF8.self),
                    "{\"englishNumbers\":true,\"retainFacetLines\":false,\"tapEmptyReadsNumber\":false}")
        for corrupt in ["not json", "[]", "", "42", "null"] {
            defaults.set(Data(corrupt.utf8), forKey: StickerPuzzleSettingsStore.key)
            expectEqual(store.load(), .defaults, "corrupt → defaults: \(corrupt)")
        }
        // Forward compatible, field by field: missing fields and wrong types take their defaults; unknown fields are ignored.
        let cases: [(String, StickerPuzzleSettings)] = [
            ("{}", .defaults),
            ("{\"englishNumbers\":true}", StickerPuzzleSettings(englishNumbers: true)),
            ("{\"tapEmptyReadsNumber\":false,\"futureOption\":3}", StickerPuzzleSettings(tapEmptyReadsNumber: false)),
            ("{\"englishNumbers\":\"yes\",\"retainFacetLines\":false}", StickerPuzzleSettings(retainFacetLines: false)),
            ("{\"englishNumbers\":true,\"tapEmptyReadsNumber\":[1],\"retainFacetLines\":{}}", StickerPuzzleSettings(englishNumbers: true))
        ]
        for (payload, expected) in cases {
            defaults.set(Data(payload.utf8), forKey: StickerPuzzleSettingsStore.key)
            expectEqual(store.load(), expected, payload)
        }
        // A deal keeps its snapshot; the store is read again only at the next deal.
        let question = StickerPuzzleGenerator.make(seed: "settings", card: .bigPieces, level: .l1, catalog: StickerSceneCatalog.builtIn,
                                                   settings: changed)
        expectTrue(question.englishNumbers && !question.slotTapReadsNumber && !question.retainFacetLines)
        print("  sticker core: 貼紙設定 defaults (tap an empty space to hear it on, faint facet lines on, English numbers off), VisaGames.stickerPuzzleSettings.v1 round trip, corrupt → defaults, missing / wrongly typed fields fall back alone, unknown fields ignored; a deal keeps its snapshot")
    }

    func testCopyIsTraditionalAndTheFamilyFilesHaveNoSimplified() throws {
        let simplified = try S.simplifiedOnly()
        expectTrue(simplified.count > 2_000, "the fixture is loaded")
        var lines = StickerPuzzleCopy.allTraditionalLines
        for scene in StickerSceneCatalog.builtIn.scenes { lines += [scene.titleZh, scene.cheerZh] }
        for line in lines {
            expectFalse(line.isEmpty)
            let found = line.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "Simplified \(found) in \(line)")
        }
        // Every file of the family, whole (code, comments, copy), and the scenes fixture.
        var files = ["Tests/VisaCoreTests/Fixtures/sticker-puzzle/prototype-silhouettes.json"]
        for folder in ["Sources/VisaCore", "Sources/VisaGames", "Tests/VisaCoreTests"] {
            for name in try FileManager.default.contentsOfDirectory(atPath: S.root.appendingPathComponent(folder).path).sorted()
            where name.hasSuffix(".swift") && name.hasPrefix("Sticker") {
                files.append("\(folder)/\(name)")
            }
        }
        expectTrue(files.count >= 21, "the family's files are found (\(files.count))")
        for path in files {
            let text = try String(contentsOf: S.root.appendingPathComponent(path), encoding: .utf8)
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(path): Simplified \(String(found))")
        }
        // In-memory negative control, built from code points so no Simplified character is written in this file: the
        // Simplified forms of the words for sticker and number would be caught.
        let control = String(String.UnicodeScalarView([0x8D34, 0x7EB8, 0x53F7, 0x7801].compactMap(Unicode.Scalar.init)))
        expectEqual(control.filter { simplified.contains($0) }.count, 4)
        print("  sticker core: \(lines.count) Traditional lines and \(files.count) family files (12 VisaCore, the tests, the scenes fixture; code and comments) hold no Simplified-only character")
    }

    func testCopyKeysAndNumberWords() throws {
        expectEqual(StickerPuzzleCopy.pick(3).traditionalChinese, "呢塊係三號！")
        expectEqual(StickerPuzzleCopy.slot(5).traditionalChinese, "呢格係五號！")
        expectEqual(StickerPuzzleCopy.placed(3).traditionalChinese, "三號，貼啱喇！")
        expectEqual(StickerPuzzleCopy.wrong(shown: 5, wanted: 3).traditionalChinese, "呢格係五號，呢塊係三號喎！搵吓三號喺邊度？")
        expectEqual(StickerPuzzleCopy.wrong(shown: 5, wanted: 3).english, "This space is five, this piece is three! Where is number three?")
        expectEqual(StickerPuzzleCopy.hint(10).traditionalChinese, "搵吓十號喺邊度！")
        expectEqual(StickerPuzzleCopy.left(2).traditionalChinese, "仲有兩塊！")
        expectEqual(StickerPuzzleCopy.left(1).traditionalChinese, "最後一塊喇！")
        expectEqual(StickerPuzzleCopy.left(2).english, "Two more to go!")
        expectEqual(StickerPuzzleCopy.pick(2).traditionalChinese, "呢塊係二號！", "a label number is 二, a quantity 兩")
        expectEqual(StickerPuzzleCopy.intro(.bigPieces).traditionalChinese, "幫椰子糖貼返啲貼紙，砌返幅圖啦！睇吓號碼同形狀！")
        expectEqual(StickerPuzzleCopy.doneCar.traditionalChinese, "嘟嘟！車車出發喇！")
        let fire = StickerSceneCatalog.builtIn.scene("fireEngine")
        expectEqual(StickerPuzzleCopy.done(fire).key, "stickerPuzzle.done.fireEngine")
        expectEqual(StickerPuzzleCopy.done(fire).traditionalChinese, "嘩！椰子糖同消防車幅圖砌好晒！")
        expectEqual(StickerPuzzleCopy.scenesNote(count: 2).contains("兩個場景"), true)
        expectEqual(StickerPuzzleCopy.scenesNote(count: 10).contains("十個場景"), true)
        // Every spoken key is stickerPuzzle.*, and its English is plain ASCII.
        var prompts = StickerPuzzleCard.allCases.map(StickerPuzzleCopy.intro) + [StickerPuzzleCopy.doneCar]
        for n in 1...10 {
            prompts += [StickerPuzzleCopy.pick(n), StickerPuzzleCopy.slot(n), StickerPuzzleCopy.placed(n), StickerPuzzleCopy.hint(n),
                        StickerPuzzleCopy.left(n), StickerPuzzleCopy.wrong(shown: n == 10 ? 9 : n + 1, wanted: n)]
        }
        prompts += StickerSceneCatalog.builtIn.scenes.map(StickerPuzzleCopy.done)
        expectEqual(Set(prompts.map(\.key)).count, prompts.count, "keys are unique")
        for prompt in prompts {
            expectTrue(prompt.key.hasPrefix("stickerPuzzle."), prompt.key)
            expectTrue(prompt.english.unicodeScalars.allSatisfy { $0.value < 128 }, prompt.english)
            expectTrue(prompt.traditionalChinese.contains("椰子糖") || !prompt.traditionalChinese.contains("椰子"))
        }
        // The screen keeps 椰子糖; the spoken tong2 substitution (椰子倘) belongs to CantoneseSpeech, not this file.
        let copy = try String(contentsOf: S.root.appendingPathComponent("Sources/VisaCore/StickerPuzzleCopy.swift"), encoding: .utf8)
        expectFalse(copy.contains("倘"))
        expectTrue(copy.contains("椰子糖"))
        // Settings copy for Carter's two new switches.
        expectEqual(StickerPuzzleCopy.slotTapTitle, "點空格讀號碼")
        expectEqual(StickerPuzzleCopy.facetLinesTitle, "砌好後保留白色切線")
        expectEqual(StickerPuzzleCopy.settingsTitle, "貼紙設定")
        print("  sticker core: \(prompts.count) spoken lines keyed stickerPuzzle.* (unique, ASCII English); numbers said in words (二 for a label, 兩 for a count); the wrong-space line names both numbers; the screen keeps 椰子糖 and the file has no 倘")
    }
}
