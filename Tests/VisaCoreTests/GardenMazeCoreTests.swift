import Foundation
import VisaCore

/// 椰子糖車車迷宮 (ADR 0027; three cards since UAT round 1): the three cards and their car games, 迷宮設定 (英文數數 only now)
/// and its store, which still reads the one card's old payload; the 補條馬路 tile and 數住兜風 mailbox rules on the board; and
/// Traditional-only copy. The cards' registration and app wiring are `GardenMazeWiringTests`; route and theme rotation and
/// the legacy carry-over are `GardenMazeVarietyTests`.
final class GardenMazeCoreTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    func testThreeCardsPlayTheirOwnCarGame() {
        let cards: [(ActivityKind, GardenMazeSubmode)] = [(.gardenMazeCarWalk, .carWalk), (.gardenMazeFixRoad, .fixRoad),
                                                          (.gardenMazeCountDelivery, .countDelivery)]
        for (kind, submode) in cards {
            expectEqual(kind.gardenMazeSubmode, submode)
            expectEqual(submode.kind, kind)
            expectTrue(kind.isGardenMazeFamily)
            expectEqual(kind.parentCardTitle, GardenMazeCopy.cardTitle(submode))
            expectEqual(kind.parentShortLabel, GardenMazeCopy.title(submode))
            expectEqual(kind.parentHeroAssetIDs, ["gardenMaze.icon.\(submode.rawValue)"])
            // Every deal of a card is its own car game, whatever the star.
            for level in ActivityLevel.allCases {
                expectEqual(GardenMazeGenerator.make(seed: "card", submode: submode, level: level).kind, kind)
            }
        }
        expectEqual(ActivityKind.allCases.filter(\.isGardenMazeFamily), cards.map(\.0))
        expectEqual(GardenMazeSubmode.allCases.map(\.kind), cards.map(\.0))
        // Three different titles, labels, help lines and hints.
        for field in [GardenMazeCopy.cardTitle, GardenMazeCopy.title, GardenMazeCopy.help, GardenMazeCopy.hint] {
            expectEqual(Set(GardenMazeSubmode.allCases.map(field)).count, 3)
        }
        expectEqual(GardenMazeCopy.cardTitle(.carWalk), "椰子糖車車搵路")
        expectEqual(GardenMazeCopy.cardTitle(.fixRoad), "椰子糖補條馬路")
        expectEqual(GardenMazeCopy.cardTitle(.countDelivery), "椰子糖數住兜風")
        print("  garden maze core: three cards (椰子糖車車搵路, 椰子糖補條馬路, 椰子糖數住兜風), each dealing only its own car game at every star, each with its own title, label, help and hint")
    }

    func testSettingsAndStoreReadTheOldPayload() {
        expectEqual(GardenMazeSettings.defaults, GardenMazeSettings(englishCounting: false))
        expectEqual(GardenMazeSettingsStore.key, "VisaGames.gardenMazeSettings.v1")
        let suite = "VisaGames.gardenMaze.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: suite)!
        defer { store.removePersistentDomain(forName: suite) }
        let subject = GardenMazeSettingsStore(defaults: store)
        expectEqual(subject.load(), .defaults, "missing → defaults")
        subject.save(GardenMazeSettings(englishCounting: true))
        expectEqual(subject.load(), GardenMazeSettings(englishCounting: true))
        expectEqual(GardenMazeSettingsStore(defaults: store).load().englishCounting, true, "a fresh store reads it back")
        for corrupt in ["not json", "[]", "", "42"] {
            store.set(Data(corrupt.utf8), forKey: GardenMazeSettingsStore.key)
            expectEqual(subject.load(), .defaults, "corrupt → defaults: \(corrupt)")
        }
        // 0.43.9–0.44.0 payloads (the one card's car game switches and 數數範圍): 英文數數 is kept, the rest is read only by
        // `GardenMazeLegacy` (the switches) or superseded by the stars (數數範圍); nothing fails to load.
        let old: [(String, Bool)] = [
            ("{\"countRange\":10,\"enabledSubmodes\":[\"carWalk\",\"countDelivery\"],\"englishCounting\":true}", true),
            ("{\"countRange\":5,\"enabledSubmodes\":[\"carWalk\",\"fixRoad\",\"countDelivery\"],\"englishCounting\":false}", false),
            ("{\"enabledSubmodes\":[\"boat\"],\"countRange\":\"ten\"}", false),
            ("{\"englishCounting\":\"yes\"}", false)
        ]
        for (json, english) in old {
            store.set(Data(json.utf8), forKey: GardenMazeSettingsStore.key)
            expectEqual(subject.load(), GardenMazeSettings(englishCounting: english), json)
        }
        // Its own key: never the reward snapshot, the star assignment, the route history or another family's settings.
        for other in [CatBalanceSettingsStore.key, OrientedLineSettingsStore.key, MissionGameAssignmentStore.key,
                      GardenMazeHistoryStore.key, ParentPlaytestLogStore.key] {
            expectFalse(GardenMazeSettingsStore.key == other)
        }
        print("  garden maze core: 迷宮設定 holds 英文數數 (default off) in VisaGames.gardenMazeSettings.v1; missing / corrupt → defaults; every 0.43.9–0.44.0 payload loads, keeping 英文數數")
    }

    func testBoardTileAndMailboxRules() {
        // 補條馬路: a wrong tile bounces back (never stays, never a miss); the right one stays and the car drives on.
        var board = GardenMazeBoard(question: GardenMazeQuestion(round: "tiles", submode: .fixRoad, puzzleID: "f01", mirrored: false))
        let puzzle = board.fixRoadPuzzle!
        let wrong = (puzzle.correctTile + 1) % 3
        expectEqual(board.placeTile(wrong, now: 10), .wrong(tile: wrong))
        expectNil(board.placedTile)
        expectEqual(board.wobblingTile(now: 10.5), wrong)
        expectNil(board.wobblingTile(now: 10 + GardenMazeBoard.wrongTileSeconds))
        // Drive to the broken slot first: a socket dead end ("the road is broken here").
        _ = board.penDown(at: puzzle.start, now: 11)
        var events: [GardenMazeEvent] = []
        var now = 11.0
        for point in puzzle.approachLine {
            now += 1.0 / 60
            events += board.penMove(to: point, now: now)
        }
        expectTrue(events.contains(.walker(.deadEnd(node: 1, firstTime: true))), "the slot stops the car")
        let atSlot = board.walker.position
        expectEqual(board.placeTile(puzzle.correctTile, now: now), .fixed(.fishStand))
        expectEqual(board.placedTile, puzzle.correctTile)
        expectEqual(board.walker.position, atSlot, "the car keeps its place on the grown road")
        expectEqual(board.placeTile(wrong, now: now), .alreadyFixed)
        expectEqual(board.tileTries, [wrong, puzzle.correctTile])
        // Drive through the tile and down the whole road to the fish-treat stand.
        let rest = puzzle.graph(tile: puzzle.tiles[puzzle.correctTile])
        let tile = rest.edges[4], whole = rest.edges[1 + puzzle.intactBranch!]
        for point in tile.points + whole.points {
            now += 1.0 / 60
            events += board.penMove(to: point, now: now)
        }
        expectTrue(board.isComplete, "arrived at the place")
        let fields = board.resultFields
        expectEqual(fields["tiles_tried"], .int(2))
        expectEqual(fields["tile_first_try"], .bool(false))
        expectEqual(fields["practice"], .string("garden_maze"))
        expectEqual(fields["theme"], .string(GardenMazeTheme.hydrangeaMeadow.rawValue))
        // 數住兜風: a tap delivers only near the car along the main road; deliveries never repeat.
        var road = GardenMazeBoard(question: GardenMazeQuestion(round: "gifts", submode: .countDelivery, puzzleID: "c01",
                                                              mirrored: false))
        let count = road.countRoute!
        expectFalse(road.tapMailbox(1, now: 1), "too far from the car")
        _ = road.penDown(at: count.start, now: 0)
        let near = count.mailboxArcLength(0) - 100
        for s in stride(from: 8.0, through: near, by: 8) { _ = road.penMove(to: count.mainPoint(at: s).point, now: s / 100) }
        expectTrue(road.tapMailbox(0, now: 40), "within reach of the car")
        expectFalse(road.tapMailbox(0, now: 41), "once")
        expectEqual(road.delivered, [0])
        // Successor rule: a board that grew is taken, an older one is not.
        let older = road
        _ = road.penMove(to: count.mainPoint(at: near + 8).point, now: 50)
        expectTrue(road.isSuccessor(of: older))
        expectFalse(older.isSuccessor(of: road))
        // The round's facts: practice, the route, its bank, the theme and the count's size.
        let facts = PerfChoiceCatalog.facts(gardenMaze: road.question)
        expectEqual(facts.chance, 1)
        expectNil(facts.correctChoice)
        expectEqual(facts.dealtFields["theme"], .string("hydrangeaMeadow"))
        expectEqual(facts.dealtFields["stones_total"], .int(5))
        expectEqual(facts.dealtFields["forks_total"], .int(2))
        expectEqual(facts.level, .l1)
        print("  garden maze core: 補條馬路 — a wrong tile wobbles back for 1.2 s, the slot is a socket dead end, the right tile stays and the car keeps its place, then drives on to the place; 數住兜風 — a mailbox tap delivers near the car only, once; facts carry the route, bank, theme and the count's size")
    }

    func testCopyIsTraditionalAndTheFamilyFilesHaveNoSimplified() throws {
        let fixture = root.appendingPathComponent("Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        expectTrue(simplified.count > 2_000, "the fixture is loaded")
        let lines = GardenMazeCopy.allTraditionalLines
        for line in lines {
            expectFalse(line.isEmpty)
            let found = line.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "Simplified \(found) in \(line)")
        }
        // Every file of the family, whole (code, comments and copy), and the ADR.
        var files = ["docs/decisions/0027-garden-maze.md"]
        for folder in ["Sources/VisaCore", "Sources/VisaGames", "Tests/VisaCoreTests"] {
            for name in try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent(folder).path).sorted()
            where name.hasSuffix(".swift") && name.contains("GardenMaze") {
                files.append("\(folder)/\(name)")
            }
        }
        expectTrue(files.count >= 20, "the family's files are found (\(files.count))")
        for path in files {
            let text = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(path): Simplified \(String(found))")
        }
        // The numbers are the shared Cantonese keys; the fork and wrong-lane lines name the numbers in words.
        expectEqual(GardenMazeCopy.stone(3).key, "number.3.yue")
        expectTrue(GardenMazeCopy.wait.key.hasPrefix("gardenMaze."))
        expectEqual(GardenMazeCopy.fork(next: 4).traditionalChinese, "三之後係幾號呀？揀啱條路！")
        expectEqual(GardenMazeCopy.wrongTurn(shown: 5, wanted: 4).traditionalChinese, "呢個係五號，我哋搵緊四號呀！揸返去路口睇吓！")
        expectEqual(GardenMazeCopy.countArrive(7).traditionalChinese, "數到七喇！穿過花拱門，好叻呀！")
        print("  garden maze core: \(lines.count) Traditional lines and \(files.count) family files (code, comments, ADR) hold no Simplified-only character; numbers reuse number.N.yue; the fork and wrong-lane lines say the numbers in words")
    }
}
