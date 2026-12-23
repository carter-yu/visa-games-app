import Foundation
import VisaCore

/// 貓貓天平 (0.43.0): the six cards' registration, the weight model and tilt, style 1's beam geometry, the generator and
/// 天平設定's store (design §2, §3, §6, §7; DECISIONS D1–D6; the implementation prompt's later locks: no plus on a pan,
/// PAN_LIFT_S1 = 64, the tilt table, H(n)).
final class CatBalanceCoreTests {
    static let cantonese: [ActivityKind] = [.catBalanceCats, .catBalanceNumber, .catBalanceAdd]
    static let english: [ActivityKind] = [.catBalanceCatsEnglish, .catBalanceNumberEnglish, .catBalanceAddEnglish]
    static var all: [ActivityKind] { cantonese + english }

    // MARK: Registration (D1, D2, §7)

    func testSixKindsAreRegisteredOffGatedAndPractice() {
        // Raw IDs are persisted (records, settings, star assignment): appended after traceOrientedLines, never moved;
        // 椰子糖車車迷宮's three cards (ADR 0027, UAT round 1), then 椰子糖貼紙拼圖's three (Slice 1), are the kinds after them.
        expectEqual(Array(ActivityKind.allCases.dropLast(6).suffix(7).map(\.rawValue)),
                    ["traceOrientedLines", "catBalanceCats", "catBalanceNumber", "catBalanceAdd", "catBalanceCatsEnglish",
                     "catBalanceNumberEnglish", "catBalanceAddEnglish"])
        expectEqual(Array(ActivityKind.allCases.dropLast(3).suffix(3)), [.gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery])
        expectEqual(Array(ActivityKind.allCases.suffix(3)), [.stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge])
        expectEqual(ActivityKind.allCases.count, 44)
        // The family: base game, language, twin and the pinned level (the star only sets the visa minutes).
        for (cantonese, english) in zip(Self.cantonese, Self.english) {
            for kind in [cantonese, english] {
                expectTrue(kind.isCatBalanceFamily, kind.rawValue)
                expectEqual(kind.catBalanceBase, cantonese)
                expectEqual(kind.catBalanceKind(in: .cantonese), cantonese)
                expectEqual(kind.catBalanceKind(in: .english), english)
                expectTrue(kind.requiresPlaytestBeforeStars, kind.rawValue)
                expectFalse(kind.usesBoardAfterPause, kind.rawValue)
                expectFalse(kind.isTapCountFamily || kind.isShapeTraceFamily || kind.isLineMatchFamily, kind.rawValue)
            }
            expectEqual(cantonese.catBalanceLanguage, .cantonese)
            expectEqual(english.catBalanceLanguage, .english)
        }
        expectEqual(Self.all.map { $0.catBalanceLevel }, [.l1, .l2, .l3, .l1, .l2, .l3])
        expectEqual(Self.all.compactMap { CatBalanceMode(kind: $0) }, [.cats, .number, .add, .cats, .number, .add])
        for kind in ActivityKind.allCases where !Self.all.contains(kind) {
            expectFalse(kind.isCatBalanceFamily, kind.rawValue)
            expectNil(kind.catBalanceBase)
            expectNil(kind.catBalanceLanguage)
            expectNil(kind.catBalanceLevel)
            expectNil(CatBalanceMode(kind: kind))
        }
        // Catalogue: after the six 一架一架數 cards (design §6.1), default OFF, no star until a parent's own 試玩.
        let playable = ActivityCatalog.playableKinds
        guard let after = playable.firstIndex(of: .tapCountPickEnglish) else { preconditionFailure("tapCountPickEnglish") }
        expectEqual(Array(playable[(after + 1)...(after + 6)]), Self.all)
        // 椰子糖車車迷宮's three cards (ADR 0027, UAT round 1), then 椰子糖貼紙拼圖's three, are the default-off kinds after them.
        expectEqual(Array(ActivityCatalog.defaultOffKinds.dropLast(6).suffix(6)), Self.all)
        expectEqual(Array(ActivityCatalog.defaultOffKinds.dropLast(3).suffix(3)),
                    [.gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery])
        expectEqual(Array(ActivityCatalog.defaultOffKinds.suffix(3)),
                    [.stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge])
        let fresh = MissionGameAssignment.defaults
        for kind in Self.all {
            expectFalse(ActivityCatalog.defaultOnKinds.contains(kind), kind.rawValue)
            expectEqual(MissionGameAssignment.defaultStars(for: kind), [])
            expectEqual(fresh.enabledStars[kind], [])
            expectTrue(fresh.isHiddenFromMissions(kind), kind.rawValue)
            expectFalse(ParentPlaytestLog().allowsStars(for: kind), kind.rawValue)
            expectTrue(ParentPlaytestLog().recording(kind, on: Date(timeIntervalSince1970: 0)).allowsStars(for: kind))
            // Its own 試玩: the twin's (or another card's) does not unlock it.
            let other = kind == .catBalanceCats ? ActivityKind.catBalanceCatsEnglish : .catBalanceCats
            expectFalse(ParentPlaytestLog().recording(other, on: Date(timeIntervalSince1970: 0)).allowsStars(for: kind))
        }
        for star in ChildDifficulty.allCases {
            expectFalse(fresh.pool(for: star).contains { $0.isCatBalanceFamily })
        }
        // Stars only set the visa minutes (D1): 5 / 10 / 15, the level comes from the card.
        expectEqual(ChildDifficulty.allCases.map(\.minutes), [5, 10, 15])
        for kind in Self.all {
            let question = CatBalanceGenerator.make(seed: "stars", kind: kind)
            expectEqual(question.level, kind.catBalanceLevel)
        }
        // Practice (D2): generated, practice only, chance 1, no right choice; the pen-board header route; numbers area.
        let mode1 = CatBalanceGenerator.reference(kind: .catBalanceCats)
        for kind in Self.all {
            expectTrue(QuestionGeneration.isGenerated(kind), kind.rawValue)
            let dealt = PerfEvent(type: .gameDealt, timestamp: Date(timeIntervalSince1970: 0), tz: "+08:00", mono: 1,
                                  launch: "L", seq: 1, app: "0.43.0", actor: .child, mode: "lock", session: "s",
                                  fields: ["kind": .string(kind.rawValue), "stars": .int(1)])
            expectTrue(PerfQuestionGeneration.isPracticeOnly(dealt), kind.rawValue)
            expectEqual(WeeklyRoundType.of(dealt: dealt), .practice)
            expectEqual(PerfChoiceCatalog.chance(for: kind), 1.0)
            expectNil(PerfChoiceCatalog.correctChoice(for: kind))
            expectEqual(PerfChoiceCatalog.item(for: kind), CatBalanceGenerator.reference(kind: kind).itemID)
            expectFalse(PerfChoiceCatalog.allChoices(for: kind).isEmpty)
            expectEqual(StatusRoute(board: kind), .lineMatchFamily)
            expectEqual(WeeklyArea.of(kind: kind.rawValue), .numbers)
            expectNil(WeeklyPracticeFamily.of(kind: kind.rawValue))
            expectEqual(WeeklyTextCatalog.winObject(kind: kind.rawValue), WeeklyWords("個天平", "the balance"))
        }
        expectEqual(mode1.itemID, "catBalance.v1.m1.n3.L")
        print("  cat balance: six kinds after traceOrientedLines (raw IDs locked), each default OFF with its own 試玩; L1 / L2 / L3 pinned, stars = 5 / 10 / 15 minutes; practice (chance 1, no right choice); pen-board route; 數字・數量")
    }

    // MARK: Weight model and tilt (D4, §3.1, §3.2)

    func testWeightModelAndTiltTable() {
        expectEqual(CatBalanceGiven.cats(3).weight, 3)
        expectEqual(CatBalanceGiven.numeral(7).weight, 7)
        expectEqual(CatBalanceGiven.sum(1, 2).weight, 3)
        expectEqual(CatBalanceGiven.sum(4, 4).weight, 8)
        expectEqual(CatBalanceGiven.cats(3).numerals, [])
        expectEqual(CatBalanceGiven.numeral(7).numerals, [7])
        expectEqual(CatBalanceGiven.sum(1, 2).numerals, [1, 2])
        expectEqual([CatBalanceGiven.cats(3).code, CatBalanceGiven.numeral(7).code, CatBalanceGiven.sum(1, 2).code],
                    ["cats:3", "num:7", "num:1+2"])
        // |d| 0 → 0°, 1 → 4°, 2 → 6.5°, 3 → 8.5°, ≥ 4 → 10° (cap).
        let table: [(Int, Double)] = [(0, 0), (1, 4), (2, 6.5), (3, 8.5), (4, 10), (5, 10), (9, 10), (10, 10)]
        for (gap, degrees) in table {
            expectEqual(CatBalanceScale.degrees(gap: gap), degrees, accuracy: 1e-12)
            expectEqual(CatBalanceScale.degrees(gap: -gap), degrees, accuracy: 1e-12)
        }
        expectEqual(CatBalanceScale.maxDegrees, 10)
        // d = W(right) − W(left); the heavier side goes down; positive tilt = the left side down; equal = level.
        expectEqual(CatBalanceScale.tilt(left: 7, right: 4), 8.5, accuracy: 1e-12)
        expectEqual(CatBalanceScale.tilt(left: 3, right: 3), 0, accuracy: 1e-12)
        expectEqual(CatBalanceScale.tilt(left: 1, right: 2), -4, accuracy: 1e-12)
        expectEqual(CatBalanceScale.tilt(left: 0, right: 10), -10, accuracy: 1e-12)
        for left in 0...10 {
            for right in 0...10 {
                let tilt = CatBalanceScale.tilt(left: left, right: right)
                expectEqual(tilt == 0, left == right)
                expectEqual(tilt > 0, left > right, "the heavier side goes down")
                expectTrue(abs(tilt) <= 10)
            }
        }
        // On a board: only cats lying on the child's pan weigh; cats in the air or on the stylus weigh nothing.
        var board = CatBalanceBoard(question: CatBalanceGenerator.reference(kind: .catBalanceNumber), now: 0, reduceMotion: true)
        expectEqual(board.givenWeight, 7)
        expectEqual(board.childWeight, 0)
        expectEqual(board.leftWeight, 7)
        expectEqual(board.rightWeight, 0)
        expectEqual(board.targetTilt, 10, accuracy: 1e-12)
        _ = board.tapTray(slot: 0, now: 1)
        expectEqual(board.childWeight, 0, "a cat in the air weighs nothing")
        _ = board.advance(now: 1 + CatBalanceBoard.reducedFlightSeconds)
        expectEqual(board.childWeight, 1)
        expectEqual(board.rightWeight, 1)
        expectEqual(board.targetTilt, 10, accuracy: 1e-12)
        expectTrue(board.beginDrag(fromTraySlot: 1, now: 3) != nil)
        expectEqual(board.childWeight, 1, "a cat on the stylus weighs nothing")
        expectTrue(board.isAirborne)
        print("  cat balance: cat = 1, numeral n = n, d = right − left; 0 / 4 / 6.5 / 8.5 / 10° (cap), heavier side down; air and stylus weigh nothing")
    }

    // MARK: Style 1 geometry (PAN_LIFT_S1 = 64, P = (640, 372), arm 350)

    func testStyleOneBeamGeometryKeepsThePansLevel() {
        expectEqual(CatBalanceLayout.pivot, LineMatchPoint(x: 640, y: 372))
        expectEqual(CatBalanceLayout.arm, 350)
        expectEqual(CatBalanceLayout.panLift, 64, "style 1 column, not the draft's 40")
        expectEqual(CatBalanceLayout.panWidth, 372)
        expectEqual(CatBalanceLayout.panThickness, 16)
        let rest = CatBalanceLayout.geometry(tilt: 0)
        expectEqual(rest.leftHang, LineMatchPoint(x: 290, y: 372))
        expectEqual(rest.rightHang, LineMatchPoint(x: 990, y: 372))
        expectEqual(rest.surfaceY(.left), 308, accuracy: 1e-9)
        expectEqual(rest.surfaceY(.right), 308, accuracy: 1e-9)
        // The generator's 8.5° note: the low hanging point at y 423.73, its pan surface 64 above.
        let tilted = CatBalanceLayout.geometry(tilt: 8.5)
        expectEqual(tilted.leftHang.y, 423.733, accuracy: 0.001)
        expectEqual(tilted.surfaceY(.left), 359.733, accuracy: 0.001)
        expectEqual(tilted.surfaceY(.right), 256.267, accuracy: 0.001)
        for degrees in [0.0, 4, 6.5, 8.5, 10, -4, -10] {
            let g = CatBalanceLayout.geometry(tilt: degrees)
            let t = degrees * Double.pi / 180
            expectEqual(g.leftHang.x, 640 - 350 * cos(t), accuracy: 1e-9)
            expectEqual(g.leftHang.y, 372 + 350 * sin(t), accuracy: 1e-9)
            expectEqual(g.rightHang.y, 372 - 350 * sin(t), accuracy: 1e-9)
            for side in CatBalanceSide.allCases {
                // Pans translate, never rotate: a level 372 × 16 rect, 64u above its hanging point.
                let pan = g.panRect(side)
                expectEqual(pan.width, 372)
                expectEqual(pan.height, 16)
                expectEqual(pan.midX, g.hang(side).x, accuracy: 1e-9)
                expectEqual(pan.y, g.hang(side).y - 64, accuracy: 1e-9)
            }
            // The beam passes under both pans at every tilt (the reason for 64u): at the low pan's inner end the pan's
            // bottom (thickness + half its 4u stroke) stays above the beam's top edge (half height 10 + 2, / cos θ).
            let low: CatBalanceSide = degrees >= 0 ? .left : .right
            let innerX = low == .left ? g.panRect(.left).maxX : g.panRect(.right).x
            let beamCentreY = 372 + (innerX - 640) * tan(-t)
            let beamTop = beamCentreY - 12 / cos(t)
            let panBottom = g.surfaceY(low) + 16 + 2
            expectTrue(panBottom < beamTop, "beam clear of the low pan at \(degrees)°")
        }
        print("  cat balance: style-1 geometry — hangs at 290 / 990 ± 350·sinθ, pan surfaces 64u up (308 level; 359.73 / 256.27 at 8.5°), pans level, beam under both pans")
    }

    // MARK: Generator (§2.1–§2.4)

    func testGeneratorRangesWeightsRecentAndSeeds() {
        expectEqual(CatBalanceGenerator.recentWindow, 3)
        expectEqual([1, 2, 3, 10].map(CatBalanceGenerator.weight), [1, 1, 2, 2])
        // Pools: 1 and 2 at half weight; 加埋 picks the sum s in 2…cap.
        expectEqual(CatBalanceGenerator.targetPool(mode: .cats, range: .upTo5, recentTargets: []), [1, 2, 3, 3, 4, 4, 5, 5])
        expectEqual(CatBalanceGenerator.targetPool(mode: .number, range: .upTo7, recentTargets: [3, 5]),
                    [1, 2, 4, 4, 6, 6, 7, 7])
        expectEqual(CatBalanceGenerator.targetPool(mode: .add, range: .upTo5, recentTargets: []), [2, 3, 3, 4, 4, 5, 5])
        // Only the last 3 count; never empty (the oldest comes back when the range is that small).
        expectEqual(CatBalanceGenerator.targetPool(mode: .add, range: .upTo5, recentTargets: [9, 2, 3, 4]), [5, 5])
        expectEqual(CatBalanceGenerator.targetPool(mode: .add, range: .upTo5, recentTargets: [3, 4, 5]), [2])
        for range in CatBalanceRange.allCases {
            for mode in CatBalanceMode.allCases {
                expectFalse(CatBalanceGenerator.targetPool(mode: mode, range: range, recentTargets: [1, 2, 3, 4, 5, 6, 7]).isEmpty)
            }
        }
        var counts: [ActivityKind: [Int: Int]] = [:]
        var sides = Set<CatBalanceSide>()
        var doubles = false
        for kind in CatBalanceCoreTests.all {
            for range in CatBalanceRange.allCases {
                for random in [false, true] {
                    let settings = CatBalanceSettings(range: range, randomSides: random)
                    for index in 0..<300 {
                        let seed = "gen-\(index)"
                        let question = CatBalanceGenerator.make(seed: seed, kind: kind, settings: settings)
                        expectTrue(question.isWellFormed, question.itemID)
                        expectEqual(question.kind, kind)
                        expectEqual(question, CatBalanceGenerator.make(seed: seed, kind: kind, settings: settings), "deterministic")
                        // The English twin deals the very same round (seed salt = the base game).
                        let twin = kind.catBalanceKind(in: kind.catBalanceLanguage == .english ? .cantonese : .english)!
                        let other = CatBalanceGenerator.make(seed: seed, kind: twin, settings: settings)
                        expectEqual(other.itemID, question.itemID)
                        expectEqual(other.given, question.given)
                        expectEqual(other.givenSide, question.givenSide)
                        expectTrue(range.numbers.contains(question.target), "within 1–\(range.rawValue)")
                        expectTrue(question.target <= 10)
                        if !random { expectEqual(question.givenSide, .left, "the given side defaults to the left") }
                        sides.insert(question.givenSide)
                        switch question.given {
                        case .cats(let n):
                            expectEqual(question.mode, .cats)
                            expectEqual(question.itemID, "catBalance.v1.m1.n\(n).\(question.givenSide.code)")
                        case .numeral(let n):
                            expectEqual(question.mode, .number)
                            expectEqual(question.itemID, "catBalance.v1.m2.n\(n).\(question.givenSide.code)")
                        case .sum(let a, let b):
                            expectEqual(question.mode, .add)
                            expectTrue(a >= 1 && b >= 1 && a + b >= 2 && a + b <= min(range.rawValue, 10))
                            expectEqual(question.itemID, "catBalance.v1.m3.a\(a)b\(b).\(question.givenSide.code)")
                            if a == b { doubles = true }
                        }
                        if range == .upTo10, !random { counts[kind, default: [:]][question.target, default: 0] += 1 }
                    }
                }
            }
        }
        expectEqual(sides, [.left, .right])
        expectTrue(doubles, "doubles are allowed (2 + 2)")
        // 1 and 2 at half weight (about 1/18 each in 1–10 against 2/18; loose bounds on 300 deals).
        let numbers = counts[.catBalanceNumber] ?? [:]
        expectTrue((numbers[1] ?? 0) < (numbers[5] ?? 0) && (numbers[2] ?? 0) < (numbers[8] ?? 0))
        expectEqual(Set(numbers.keys), Set(1...10))
        expectEqual(Set((counts[.catBalanceAdd] ?? [:]).keys), Set(2...10))
        // The family's last 3 targets are never dealt again; avoidingItem re-rolls the item.
        for index in 0..<200 {
            let question = CatBalanceGenerator.make(seed: "recent-\(index)", kind: .catBalanceNumber, recentTargets: [3, 5, 7])
            expectFalse([3, 5, 7].contains(question.target))
            let sum = CatBalanceGenerator.make(seed: "recent-\(index)", kind: .catBalanceAddEnglish, recentTargets: [2, 9, 10])
            expectFalse([2, 9, 10].contains(sum.target))
            let first = CatBalanceGenerator.make(seed: "avoid-\(index)", kind: .catBalanceCats)
            let again = CatBalanceGenerator.make(seed: "avoid-\(index)", kind: .catBalanceCats, avoidingItem: first.itemID)
            expectTrue(again.itemID != first.itemID)
        }
        // References: the accepted style-1 screens (7 on the left; 1 and 2 on the left) and 3 cats.
        expectEqual(CatBalanceGenerator.reference(kind: .catBalanceNumber).itemID, "catBalance.v1.m2.n7.L")
        expectEqual(CatBalanceGenerator.reference(kind: .catBalanceAddEnglish).itemID, "catBalance.v1.m3.a1b2.L")
        expectEqual(CatBalanceGenerator.reference(kind: .catBalanceCatsEnglish).given, .cats(3))
        print("  cat balance: generator — 1–5 / 1–7 / 1–10, 1 and 2 at half weight, family's last 3 avoided, 加埋 sum first then a in 1…s−1 (doubles allowed, ≤ 10), English twin = same round, left by default")
    }

    // MARK: 天平設定 store (§6.2)

    func testSettingsStoreDefaultsCorruptAndPartialData() throws {
        expectEqual(CatBalanceSettingsStore.key, "VisaGames.catBalanceSettings.v1")
        let defaults = CatBalanceSettings.defaults
        expectEqual(defaults.range, .upTo10)
        expectTrue(defaults.countVoice)
        expectTrue(defaults.english)
        expectFalse(defaults.randomSides)
        expectEqual(CatBalanceRange.allCases.map(\.label), ["1–5", "1–7", "1–10"])
        let suite = "VisaGames.catBalance.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: suite)!
        defer { store.removePersistentDomain(forName: suite) }
        let subject = CatBalanceSettingsStore(defaults: store)
        expectEqual(subject.load(), .defaults, "missing → defaults")
        let custom = CatBalanceSettings(range: .upTo5, countVoice: false, english: false, randomSides: true)
        subject.save(custom)
        expectEqual(subject.load(), custom)
        expectEqual(CatBalanceSettingsStore(defaults: store).load(), custom, "a fresh store reads it back")
        for corrupt in ["not json", "[]", "{\"range\": \"ten\"}", ""] {
            store.set(Data(corrupt.utf8), forKey: CatBalanceSettingsStore.key)
            expectEqual(subject.load(), .defaults, "corrupt → defaults: \(corrupt)")
        }
        store.set(Data("{\"range\": 7}".utf8), forKey: CatBalanceSettingsStore.key)
        expectEqual(subject.load(), CatBalanceSettings(range: .upTo7), "missing fields → their defaults")
        store.set(Data("{\"range\": 6, \"randomSides\": true}".utf8), forKey: CatBalanceSettingsStore.key)
        expectEqual(subject.load(), CatBalanceSettings(range: .upTo10, randomSides: true), "an unknown range → 1–10")
        // Its own key: never the reward snapshot, the star assignment or 數字設定.
        expectFalse(CatBalanceSettingsStore.key == TapCountSettingsStore.key)
        expectFalse(CatBalanceSettingsStore.key == MissionGameAssignmentStore.key)
        expectFalse(CatBalanceSettingsStore.key.contains("state.json"))
        print("  cat balance: 天平設定 in VisaGames.catBalanceSettings.v1 — 1–10, 讀數 on, 加英文 on, 左右隨機 off; missing / corrupt / partial / unknown → defaults")
    }

    // MARK: Spoken 重 (tone 5) and the 加埋 recap (Carter, 2026-12-04)

    func testSpokenHeavyIsToneFiveOnlyOnCatBalanceKeys() {
        let heavy = CatBalanceCopy.heavy
        expectTrue(heavy.traditionalChinese.contains("重"), "screen keeps 重")
        expectEqual(CantoneseSpeech.spoken(heavy.traditionalChinese, key: heavy.key),
                    heavy.traditionalChinese.replacingOccurrences(of: "重", with: "緟"))
        expectFalse(CantoneseSpeech.spoken(heavy.traditionalChinese, key: heavy.key).contains("重"))
        // Same words, a key outside 貓貓天平: tone 4 stays.
        expectEqual(CantoneseSpeech.spoken("重設", key: "tapCount.reset"), "重設")
        expectEqual(CantoneseSpeech.spoken("重新", key: ""), "重新")
        // English twin keys start en., so they are not rewritten.
        expectEqual(CantoneseSpeech.spoken("重", key: "en.catBalance.heavy"), "重")
        // The particle substitution still applies on a cat-balance key.
        expectEqual(CantoneseSpeech.spoken("喎重", key: "catBalance.heavy"), "禍緟")
    }

    func testAdditionRecapCountsEachAddendThenTheTotal() {
        let zhParts = CatBalanceCopy.additionRecap(.sum(5, 5))
        expectEqual(zhParts.map(\.traditionalChinese), ["一、二、三、四、五。", "一、二、三、四、五。", "一、二、三、四、五、六、七、八、九、十。"])
        expectTrue(zhParts.allSatisfy { $0.key.hasPrefix("catBalance.recap.") })
        let twoThree = CatBalanceCopy.additionRecap(.sum(2, 3))
        expectEqual(twoThree.map(\.traditionalChinese), ["一、二。", "一、二、三。", "一、二、三、四、五。"])
        expectEqual(CatBalanceCopy.additionRecap(.cats(5)), [])
        expectEqual(CatBalanceCopy.additionRecap(.numeral(5)), [])

        let enParts = CatBalanceEnglishCopy.additionRecap(.sum(5, 5))
        expectEqual(enParts.map(\.english),
                    ["One, two, three, four, five.", "One, two, three, four, five.",
                     "One, two, three, four, five, six, seven, eight, nine, ten."])
        expectTrue(enParts.allSatisfy { $0.language == .english && $0.key.hasPrefix("en.catBalance.") })
        expectEqual(CatBalanceEnglishCopy.additionRecap(.cats(4)), [])

        expectEqual(CatBalanceFinishTiming.delay(given: .cats(5)), 2.4)
        expectEqual(CatBalanceFinishTiming.delay(given: .numeral(5)), 2.4)
        let fiveFive = CatBalanceFinishTiming.delay(given: .sum(5, 5))
        expectTrue(fiveFive > 2.4, "5+5 recap needs longer than 2.4 s, got \(fiveFive)")
        expectTrue(fiveFive >= 0.95 * 20 + 7.0 - 0.001)
    }
}
