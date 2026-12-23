import Foundation
import VisaCore

/// 椰子糖車車迷宮, UAT round 1 (0.44.1): what keeps every round fresh and what carries the one old card over. Routes are
/// dealt from decks (every route of a star's bank once before any comes back, never the same twice in a row); the six
/// garden themes go round the same way across all three cards; the history survives a relaunch and bad data. Saved data
/// naming the old card ("gardenMaze") loads into the three cards (stars, 試玩, 迷宮設定, records). Each theme keeps the
/// board legible. 數住兜風's wrong lanes are a soft bump with a glow back to the fork, never a miss, and the forks scale with
/// the stars.
final class GardenMazeVarietyTests {
    private func suite(_ name: String) -> (UserDefaults, String) {
        let id = "VisaGames.gardenMazeVariety.\(name).\(UUID().uuidString)"
        return (UserDefaults(suiteName: id)!, id)
    }

    // MARK: Routes

    func testRoutesNeverRepeatInARowAndEveryDeckGoesRound() {
        var deals = 0
        for submode in GardenMazeSubmode.allCases {
            for level in ActivityLevel.allCases {
                let bank = GardenMazePack.ids(submode, level)
                var history = GardenMazeHistory()
                var dealt: [String] = []
                for index in 0..<(4 * bank.count) {
                    let question = GardenMazeGenerator.make(seed: "deck-\(submode.code)-\(level.code)-\(index)", submode: submode,
                                                            level: level, history: history)
                    expectTrue(bank.contains(question.puzzleID))
                    if let last = dealt.last { expectTrue(question.puzzleID != last, "\(submode) \(level.code): no repeat in a row") }
                    history.note(question)
                    dealt.append(question.puzzleID)
                    deals += 1
                }
                // Each round of the deck deals the whole bank once (so the bank goes round before anything repeats).
                for round in stride(from: 0, to: dealt.count, by: bank.count) {
                    expectEqual(Set(dealt[round..<(round + bank.count)]), Set(bank), "\(submode) \(level.code): a full deck")
                }
            }
        }
        // Mixed play over all three cards and stars: never the same route twice in a row on a card.
        var history = GardenMazeHistory()
        var last: [GardenMazeSubmode: String] = [:]
        for index in 0..<300 {
            let submode = GardenMazeSubmode.allCases[index % 3]
            let level = ActivityLevel.allCases[(index / 3) % 3]
            let question = GardenMazeGenerator.make(seed: "mixed-\(index)", submode: submode, level: level, history: history)
            expectTrue(question.puzzleID != last[submode], "mixed deal \(index) repeats the card's last route")
            history.note(question)
            last[submode] = question.puzzleID
        }
        print("  garden maze variety: \(deals) deals over every card and star — never the same route twice in a row, every deck deals its whole bank before any route comes back; 300 mixed deals never repeat a card's last route")
    }

    // MARK: Themes

    func testThemesGoRoundAndNeverRepeatInARow() {
        var history = GardenMazeHistory()
        var themes: [GardenMazeTheme] = []
        for index in 0..<60 {
            let submode = GardenMazeSubmode.allCases[index % 3]
            let question = GardenMazeGenerator.make(seed: "theme-\(index)", submode: submode, level: .l1, history: history)
            if let last = themes.last { expectTrue(question.theme != last, "theme \(index) repeats the last one") }
            history.note(question)
            themes.append(question.theme)
        }
        for round in stride(from: 0, to: themes.count, by: 6) {
            expectEqual(Set(themes[round..<(round + 6)]), Set(GardenMazeTheme.allCases), "six rounds show all six gardens")
        }
        expectEqual(GardenMazeTheme.allCases.count, 6)
        expectEqual(GardenMazeTheme.allCases.map(\.name), ["陽光花園", "繡球草地", "海邊公園", "秋日楓葉徑", "櫻花小路", "黃昏燈籠園"])
        expectEqual(Set(GardenMazeTheme.allCases.map(\.palette.accent)).count, 6, "each theme its own accent")
        expectEqual(Set(GardenMazeTheme.allCases.map { $0.palette.hedgeTop }).count, 5, "hedges vary (two share a green)")
        expectEqual(Set(GardenMazeTheme.allCases.map { $0.palette.sky[0] }).count, 6, "every sky differs")
        // The round's theme is a deal fact and a result field.
        let question = GardenMazeGenerator.make(seed: "facts", submode: .carWalk, level: .l2)
        expectEqual(PerfChoiceCatalog.facts(gardenMaze: question).dealtFields["theme"], .string(question.theme.rawValue))
        expectEqual(GardenMazeBoard(question: question).resultFields["theme"], .string(question.theme.rawValue))
        print("  garden maze variety: 60 deals over the three cards — never the same garden twice in a row, all six gardens (陽光花園, 繡球草地, 海邊公園, 秋日楓葉徑, 櫻花小路, 黃昏燈籠園) every six rounds; the theme is a deal fact and a result field")
    }

    func testEveryThemeKeepsTheBoardLegible() {
        let ink = DesignTokens.Palette.ink
        for theme in GardenMazeTheme.allCases {
            let p = theme.palette
            expectEqual(p.sky.count, 3)
            expectEqual(p.hills.count, 3)
            expectEqual(p.florets.count, 5)
            expectEqual(p.blooms.count, 2)
            expectEqual(p.rainbow.count, 6)
            // The ink outline and the numbers read strongly on every road surface (WCAG AAA 7:1 on the floors).
            for road in [p.floor, p.sand] {
                expectTrue(GardenMazeThemePalette.contrast(ink, road) >= 7, "\(theme): ink on its road")
            }
            for band in p.rainbow {
                expectTrue(GardenMazeThemePalette.contrast(ink, band) >= 4.5, "\(theme): ink on the rainbow")
            }
            // Corridors stand out from the hedges, and the roads stay light (dusk included).
            expectTrue(GardenMazeThemePalette.contrast(p.floor, p.hedgeTop) >= 1.5, "\(theme): corridor vs hedge")
            expectTrue(GardenMazeThemePalette.luminance(p.floor) >= 0.8, "\(theme): a light floor")
            expectTrue(GardenMazeThemePalette.luminance(p.sand) >= 0.6, "\(theme): a light road")
        }
        expectEqual(GardenMazeThemePalette.contrast(0xFFFFFF, 0x000000), 21, accuracy: 1e-9)
        expectTrue(GardenMazeTheme.twilightLantern.palette.dusk)
        expectEqual(GardenMazeTheme.allCases.filter { $0.palette.dusk }, [.twilightLantern])
        print("  garden maze variety: every theme keeps the ink ≥ 7:1 on its roads and ≥ 4.5:1 on the rainbow, corridors ≥ 1.5:1 against the hedges, light roads even at dusk")
    }

    // MARK: History store

    func testHistorySurvivesARelaunchAndBadData() {
        let (defaults, id) = suite("history")
        defer { defaults.removePersistentDomain(forName: id) }
        expectEqual(GardenMazeHistoryStore.key, "VisaGames.gardenMazeHistory.v1")
        let store = GardenMazeHistoryStore(defaults: defaults)
        expectEqual(store.load(), GardenMazeHistory(), "missing → empty")
        var history = GardenMazeHistory()
        for index in 0..<5 {
            history.note(GardenMazeGenerator.make(seed: "save-\(index)", submode: .countDelivery, level: .l2, history: history))
        }
        store.save(history)
        let reloaded = GardenMazeHistoryStore(defaults: defaults).load()
        expectEqual(reloaded, history, "a relaunch keeps the decks, the last routes and the themes")
        // After a relaunch the next deal still avoids the last route and theme.
        let next = GardenMazeGenerator.make(seed: "after", submode: .countDelivery, level: .l2, history: reloaded)
        expectTrue(next.puzzleID != reloaded.lastRoute[.countDelivery])
        expectTrue(next.theme != reloaded.lastTheme)
        for corrupt in ["not json", "[]", "", "7"] {
            defaults.set(Data(corrupt.utf8), forKey: GardenMazeHistoryStore.key)
            expectEqual(store.load(), GardenMazeHistory(), "corrupt → empty: \(corrupt)")
        }
        // Field by field: unknown routes, cards and themes are dropped; good fields stay.
        let partial = """
        {"dealt":{"walk.L1":["w01","zz9"],"fix.L9":["f01"]},"lastRoute":{"carWalk":"w03","boat":"w01","fixRoad":"nope"},\
        "themesShown":["seasidePark","moon"],"lastTheme":"seasidePark"}
        """
        defaults.set(Data(partial.utf8), forKey: GardenMazeHistoryStore.key)
        let kept = store.load()
        expectEqual(kept.dealt, ["walk.L1": ["w01"]])
        expectEqual(kept.lastRoute, [.carWalk: "w03"])
        expectEqual(kept.themesShown, [.seasidePark])
        expectEqual(kept.lastTheme, .seasidePark)
        print("  garden maze variety: the history lives in VisaGames.gardenMazeHistory.v1 — a relaunch keeps the decks and still avoids the last route and theme; corrupt data → empty; unknown routes, cards and themes are dropped field by field")
    }

    // MARK: The one old card (0.43.9–0.44.0)

    func testOldCardDataLoadsIntoTheThreeCards() throws {
        expectNil(ActivityKind(rawValue: GardenMazeLegacy.kindRawValue))
        expectEqual(GardenMazeLegacy.kinds, [.gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery])
        // Stars: each car game the old card dealt keeps its stars; one its 迷宮設定 had turned off starts with none.
        let (defaults, id) = suite("legacy")
        defer { defaults.removePersistentDomain(forName: id) }
        let oldSettings = "{\"countRange\":10,\"enabledSubmodes\":[\"carWalk\",\"countDelivery\"],\"englishCounting\":true}"
        defaults.set(Data(oldSettings.utf8), forKey: GardenMazeSettingsStore.key)
        let stars = try JSONSerialization.data(withJSONObject: ["starsByKind": ["gardenMaze": [1, 3], "findTheSame": [2]]])
        defaults.set(stars, forKey: MissionGameAssignmentStore.key)
        let assignment = MissionGameAssignmentStore(defaults: defaults).load()
        expectEqual(assignment.enabledStars[.gardenMazeCarWalk], [.easy, .challenge])
        expectEqual(assignment.enabledStars[.gardenMazeFixRoad], [], "turned off in the old 迷宮設定: no star")
        expectEqual(assignment.enabledStars[.gardenMazeCountDelivery], [.easy, .challenge])
        expectEqual(assignment.enabledStars[.findTheSame], [.medium], "other cards untouched")
        // A card's own entry wins over the old card's.
        let both = try JSONSerialization.data(withJSONObject: ["starsByKind": ["gardenMaze": [1, 2, 3], "gardenMazeFixRoad": [2]]])
        defaults.set(both, forKey: MissionGameAssignmentStore.key)
        expectEqual(MissionGameAssignmentStore(defaults: defaults).load().enabledStars[.gardenMazeFixRoad], [.medium])
        // Without readable old settings every car game takes the stars (the old default had all three on).
        let (plain, plainID) = suite("legacy-plain")
        defer { plain.removePersistentDomain(forName: plainID) }
        plain.set(try JSONSerialization.data(withJSONObject: ["starsByKind": ["gardenMaze": [2]]]), forKey: MissionGameAssignmentStore.key)
        let carried = MissionGameAssignmentStore(defaults: plain).load()
        for kind in GardenMazeLegacy.kinds { expectEqual(carried.enabledStars[kind], [.medium], kind.rawValue) }
        expectEqual(GardenMazeLegacy.enabledSubmodes(settingsData: Data("[]".utf8)), GardenMazeSubmode.allCases)
        expectEqual(GardenMazeLegacy.enabledSubmodes(settingsData: Data("{\"enabledSubmodes\":[]}".utf8)), GardenMazeSubmode.allCases)
        // 試玩: the old card's unlock carries to the three cards (each keeps a record of its own if it has one).
        let when = 1_700_000_000.0, own = 1_800_000_000.0
        let log = try JSONEncoder().encode(["gardenMaze": when, "gardenMazeCountDelivery": own, "traceLines": when])
        defaults.set(log, forKey: ParentPlaytestLogStore.key)
        let playtests = ParentPlaytestLogStore(defaults: defaults).load()
        expectEqual(playtests.playtestedOn(.gardenMazeCarWalk), Date(timeIntervalSince1970: when))
        expectEqual(playtests.playtestedOn(.gardenMazeFixRoad), Date(timeIntervalSince1970: when))
        expectEqual(playtests.playtestedOn(.gardenMazeCountDelivery), Date(timeIntervalSince1970: own))
        expectTrue(GardenMazeLegacy.kinds.allSatisfy { playtests.allowsStars(for: $0) })
        // The one-off rewrite: both stores are written back in the new names, once; nothing else is touched.
        defaults.set(stars, forKey: MissionGameAssignmentStore.key)
        let lines = GardenMazeLegacy.migrate(defaults: defaults)
        expectEqual(lines.count, 2)
        let rewritten = try JSONSerialization.jsonObject(with: defaults.data(forKey: MissionGameAssignmentStore.key)!) as? [String: Any]
        let rewrittenStars = rewritten?["starsByKind"] as? [String: Any] ?? [:]
        expectNil(rewrittenStars["gardenMaze"])
        expectTrue(rewrittenStars["gardenMazeCarWalk"] != nil)
        let rewrittenLog = try JSONDecoder().decode([String: Double].self, from: defaults.data(forKey: ParentPlaytestLogStore.key)!)
        expectNil(rewrittenLog["gardenMaze"])
        expectEqual(rewrittenLog["gardenMazeFixRoad"], when)
        expectEqual(MissionGameAssignmentStore(defaults: defaults).load(), assignment, "the same stars after the rewrite")
        expectEqual(GardenMazeLegacy.migrate(defaults: defaults), [], "a second launch has nothing to rewrite")
        // 迷宮設定 keeps 英文數數 from the old payload.
        expectTrue(GardenMazeSettingsStore(defaults: defaults).load().englishCounting)
        // Old performance records: still 手眼・畫線 and still "the maze" in the weekly words; no crash, no new kind.
        expectEqual(WeeklyArea.of(kind: "gardenMaze"), .pen)
        expectEqual(WeeklyTextCatalog.winObject(kind: "gardenMaze"), WeeklyTextCatalog.winObject(kind: "gardenMazeCarWalk"))
        for kind in GardenMazeLegacy.kinds { expectEqual(WeeklyArea.of(kind: kind.rawValue), .pen) }
        print("  garden maze variety: the old card's stars go to the car games its 迷宮設定 had on (one turned off starts with none; a card's own entry wins), its 試玩 unlocks all three, both stores are rewritten once (a second launch: nothing), 英文數數 is kept, old records stay 手眼・畫線; \"gardenMaze\" decodes as no kind")
    }

    // MARK: 數住兜風: forks and wrong lanes

    func testWrongLaneIsASoftBumpWithAGlowBackNeverAMiss() {
        var board = GardenMazeBoard(question: GardenMazeQuestion(round: "lane", submode: .countDelivery, puzzleID: "c01",
                                                               mirrored: false))
        let road = board.countRoute!
        var now = 0.0
        var events: [GardenMazeEvent] = []
        _ = board.penDown(at: road.start, now: now)
        // To the first fork: stone 1 blooms and the car stops there ("what comes after 1?").
        for s in Array(stride(from: 8.0, through: road.pieceOffsets[1], by: 8)) + [road.pieceOffsets[1]] {
            now += 1.0 / 60
            events += board.penMove(to: road.mainPoint(at: s).point, now: now)
        }
        expectEqual(board.bloomed, [1])
        expectTrue(events.contains(.forkReached(fork: 0)))
        expectEqual(board.nextNumber, 2)
        // Into the wrong lane: its number 3 is reached once — a soft bump, the curious look, the glow back to the fork.
        let lane = road.laneEdge(fork: 0, lane: 0)
        var laneEvents: [GardenMazeEvent] = []
        for s in stride(from: 6.0, through: lane.length, by: 6) {
            now += 1.0 / 60
            laneEvents += board.penMove(to: lane.point(at: s), now: now)
        }
        expectEqual(laneEvents.filter { $0 == .wrongTurn(fork: 0, lane: 0) }.count, 1)
        expectEqual(road.forks[0][0].number, 3)
        expectEqual(board.wrongTurns.count, 1)
        let at = board.lastWrongTurnAt!
        expectEqual(GardenMazeCoach.mood(board, now: at + 0.1), .curious)
        expectTrue(GardenMazeCoach.wrongTurnSquash(board, now: at + 0.15) > 0, "the soft bump")
        expectEqual(GardenMazeCoach.wrongTurnSquash(board, now: at + GardenMazeWalker.bumpSeconds), 0)
        let guide = GardenMazeCoach.backToFork(board)
        expectTrue(guide != nil)
        expectEqual(guide?.junction, road.junction(0))
        expectTrue((guide?.dots.count ?? 0) >= 3, "dots lead back to the fork")
        // Never a miss: no bloom, the car not reset, the walker's own counters only.
        expectEqual(board.bloomed, [1])
        expectTrue(board.walker.distance > road.pieceOffsets[1])
        expectEqual(board.resultFields["wrong_turns"], .int(1))
        // Back out to the fork and take the right way: 2 blooms; the glow is gone.
        for s in stride(from: lane.length, through: 0, by: -6) {
            now += 1.0 / 60
            _ = board.penMove(to: lane.point(at: s), now: now)
        }
        expectTrue(GardenMazeCoach.backToFork(board) == nil, "no glow back once off the lane")
        let right = road.mainEdges[1]
        for s in stride(from: 6.0, through: 140, by: 6) {
            now += 1.0 / 60
            _ = board.penMove(to: right.point(at: s), now: now)
        }
        expectEqual(board.bloomed, [1, 2])
        // A second visit to the lane counts again (a new bump), the first one stays in the record.
        let before = board
        for s in stride(from: 140.0, through: 0, by: -6) {
            now += 1.0 / 60
            _ = board.penMove(to: right.point(at: s), now: now)
        }
        for s in stride(from: 6.0, through: lane.length, by: 6) {
            now += 1.0 / 60
            _ = board.penMove(to: lane.point(at: s), now: now)
        }
        expectEqual(board.wrongTurns.count, 2)
        expectTrue(board.isSuccessor(of: before))
        expectFalse(before.isSuccessor(of: board), "the wrong lanes tried only grow")
        // The lines: "what comes after …?" at a fork, and the wrong number named with the one to find.
        expectEqual(GardenMazeCopy.fork(next: road.nextNumbers[0]).key, "gardenMaze.count.fork.2")
        expectEqual(GardenMazeCopy.wrongTurn(shown: 3, wanted: 2).english,
                    "This is number three. We're looking for two! Drive back to the fork and look!")
        print("  garden maze variety: at a fork the car stops (\"what comes after 1?\"); a wrong lane's number gives one soft bump, a curious look and a glow back to the fork, never a bloom, a reset or a miss; backing out and taking the right way blooms the next number; a second visit counts again")
    }

    func testForksScaleWithTheStars() {
        var summary: [String] = []
        for level in ActivityLevel.allCases {
            let bank = GardenMazePack.countDelivery.filter { $0.level == level }
            expectTrue(bank.count >= 4)
            let counts = Set(bank.map(\.stoneCount)), forks = Set(bank.map { $0.forks.count })
            let lanes = bank.map(\.laneCount)
            switch level {
            case .l1:
                expectEqual(counts, [5])
                expectEqual(forks, [2])
            case .l2:
                expectTrue(counts.isSubset(of: [6, 7]) && !counts.isEmpty)
                expectEqual(forks, [3])
            case .l3:
                expectTrue(counts.isSubset(of: [8, 10]) && counts.count == 2, "★★★ counts to 8 and to 10")
                expectEqual(forks, [4])
                expectTrue(lanes.contains { $0 >= 5 }, "three-way forks add lanes")
            }
            summary.append("\(level.stars) 1–\(counts.sorted().map(String.init).joined(separator: "/")) · \(forks.first ?? 0) forks")
        }
        // Harder banks never have fewer numbers, forks or lanes than easier ones.
        func most(_ level: ActivityLevel, _ value: (GardenMazeCountRoute) -> Int) -> Int {
            GardenMazePack.countDelivery.filter { $0.level == level }.map(value).max() ?? 0
        }
        func least(_ level: ActivityLevel, _ value: (GardenMazeCountRoute) -> Int) -> Int {
            GardenMazePack.countDelivery.filter { $0.level == level }.map(value).min() ?? 0
        }
        for (easy, hard) in [(ActivityLevel.l1, ActivityLevel.l2), (.l2, .l3)] {
            expectTrue(most(easy, \.stoneCount) <= least(hard, \.stoneCount))
            expectTrue(most(easy, { $0.forks.count }) < least(hard, { $0.forks.count }))
            expectTrue(most(easy, \.laneCount) <= least(hard, \.laneCount))
        }
        print("  garden maze variety: 數住兜風's banks scale with the stars — \(summary.joined(separator: "; ")); harder banks never count less or fork less")
    }
}
