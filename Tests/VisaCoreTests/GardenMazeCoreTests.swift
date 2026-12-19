import Foundation
import VisaCore

/// 椰子糖車車迷宮 (ADR 0027): the 迷宮設定 rules and store; the Batch 1 playability guard (only sub-modes with a board are
/// ever dealt, whatever 迷宮設定 says), the 補條馬路 tile and 數住兜風＋派禮物 mailbox rules on the board, and Traditional-only
/// copy. The card's registration and app wiring are `GardenMazeWiringTests`.
final class GardenMazeCoreTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    func testSettingsDefaultsAndSubmodeToggleRules() {
        let defaults = GardenMazeSettings.defaults
        expectEqual(defaults.enabledSubmodes, [.carWalk, .fixRoad, .countDelivery])
        expectEqual(defaults.countRange, .upTo5, "1–5 for a 4-year-old")
        expectFalse(defaults.englishCounting)
        expectEqual(GardenMazeCountRange.allCases.map(\.label), ["1–5", "1–10"])
        // Never empty, always in catalogue order, never a sub-mode twice.
        expectEqual(GardenMazeSettings(enabledSubmodes: []).enabledSubmodes, GardenMazeSubmode.allCases)
        expectEqual(GardenMazeSettings(enabledSubmodes: [.countDelivery, .carWalk, .countDelivery]).enabledSubmodes,
                    [.carWalk, .countDelivery])
        // Batch 2 (0.44.0): all three sub-modes have their board, so each turns off until one is left on.
        expectEqual(GardenMazeSubmode.availableInCurrentBuild, GardenMazeSubmode.allCases)
        expectEqual(GardenMazeSubmode.allCases.filter(\.isImplementedInUI), GardenMazeSubmode.allCases)
        guard case .updated(let noFix) = defaults.toggling(.fixRoad) else { preconditionFailure("fixRoad toggles") }
        expectEqual(noFix.enabledSubmodes, [.carWalk, .countDelivery])
        guard case .updated(let fixBack) = noFix.toggling(.fixRoad) else { preconditionFailure("and back on") }
        expectEqual(fixBack, defaults)
        var settings = defaults
        for submode in [GardenMazeSubmode.carWalk, .fixRoad] {
            guard case .updated(let next) = settings.toggling(submode) else { preconditionFailure("\(submode)") }
            settings = next
        }
        expectEqual(settings.enabledSubmodes, [.countDelivery])
        expectEqual(settings.toggling(.countDelivery), .rejectedLastEnabled, "at least one stays on")
        expectEqual(settings.playableSubmodes(), [.countDelivery])
        expectEqual(GardenMazeSettings(enabledSubmodes: [.fixRoad]).playableSubmodes(), [.fixRoad])
        // The guard itself, for a build with fewer boards (as Batch 1 had: 車車搵路 only): the last playable one stays on,
        // and only unbuilt sub-modes left on still deal the built one (never an unfinished board).
        let batch1: [GardenMazeSubmode] = [.carWalk]
        expectEqual(defaults.toggling(.carWalk, build: batch1), .rejectedLastPlayable)
        expectEqual(settings.playableSubmodes(in: batch1), [.carWalk])
        expectEqual(GardenMazeSettings(enabledSubmodes: [.fixRoad]).playableSubmodes(in: batch1), [.carWalk])
        print("  garden maze core: 迷宮設定 defaults (all three sub-modes on, 1–5, English off); never empty; all three boards built, so each turns off until the last enabled one; with fewer boards the last playable one stays on and unbuilt ones never deal")
    }

    func testSettingsStoreDefaultsCorruptAndPartialData() {
        expectEqual(GardenMazeSettingsStore.key, "VisaGames.gardenMazeSettings.v1")
        let suite = "VisaGames.gardenMaze.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: suite)!
        defer { store.removePersistentDomain(forName: suite) }
        let subject = GardenMazeSettingsStore(defaults: store)
        expectEqual(subject.load(), .defaults, "missing → defaults")
        let custom = GardenMazeSettings(enabledSubmodes: [.carWalk, .countDelivery], countRange: .upTo10, englishCounting: true)
        subject.save(custom)
        expectEqual(subject.load(), custom)
        expectEqual(GardenMazeSettingsStore(defaults: store).load(), custom, "a fresh store reads it back")
        for corrupt in ["not json", "[]", "", "42"] {
            store.set(Data(corrupt.utf8), forKey: GardenMazeSettingsStore.key)
            expectEqual(subject.load(), .defaults, "corrupt → defaults: \(corrupt)")
        }
        // Field by field: a missing, wrongly typed or unknown value falls back on its own.
        let partial: [(String, GardenMazeSettings)] = [
            ("{\"countRange\": 10}", GardenMazeSettings(countRange: .upTo10)),
            ("{\"countRange\": 7, \"englishCounting\": true}", GardenMazeSettings(englishCounting: true)),
            ("{\"countRange\": \"ten\", \"englishCounting\": \"yes\"}", .defaults),
            ("{\"enabledSubmodes\": [\"fixRoad\", \"boat\"]}", GardenMazeSettings(enabledSubmodes: [.fixRoad])),
            ("{\"enabledSubmodes\": []}", .defaults),
            ("{\"enabledSubmodes\": [\"boat\"], \"countRange\": 10}", GardenMazeSettings(countRange: .upTo10)),
            ("{\"enabledSubmodes\": \"carWalk\"}", .defaults)
        ]
        for (json, expected) in partial {
            store.set(Data(json.utf8), forKey: GardenMazeSettingsStore.key)
            expectEqual(subject.load(), expected, json)
            expectFalse(subject.load().enabledSubmodes.isEmpty, "\(json): at least one sub-mode on")
        }
        // Its own key: never the reward snapshot, the star assignment or another family's settings.
        for other in [CatBalanceSettingsStore.key, OrientedLineSettingsStore.key, MissionGameAssignmentStore.key] {
            expectFalse(GardenMazeSettingsStore.key == other)
        }
        print("  garden maze core: 迷宮設定 in VisaGames.gardenMazeSettings.v1; missing / corrupt → defaults, partial / wrong type / unknown → that field's default, unknown sub-modes dropped, never empty")
    }

    func testDealsOnlySubmodesWithABoard() {
        // The guard, for a build with 車車搵路's board only (Batch 1): every non-empty set of enabled sub-modes, 300 seeds
        // each, with and without a wanted sub-mode, deals 車車搵路.
        let all = GardenMazeSubmode.allCases
        var subsets: [[GardenMazeSubmode]] = []
        for mask in 1..<(1 << all.count) { subsets.append(all.indices.filter { mask & (1 << $0) != 0 }.map { all[$0] }) }
        var deals = 0
        for subset in subsets {
            let settings = GardenMazeSettings(enabledSubmodes: subset, countRange: .upTo10, englishCounting: true)
            for index in 0..<300 {
                for wanted in [nil] + all.map(Optional.some) {
                    let question = GardenMazeGenerator.make(seed: "guard-\(index)", settings: settings, submode: wanted,
                                                            build: [.carWalk])
                    expectEqual(question.submode, .carWalk, "\(subset) seed \(index) wanted \(String(describing: wanted))")
                    deals += 1
                }
            }
        }
        // This build (Batch 2) has every board: the default deal reaches all three sub-modes, only enabled ones are dealt,
        // and a wanted one (迷宮設定's 試玩) is honoured.
        var reached = Set<GardenMazeSubmode>()
        for index in 0..<300 {
            let question = GardenMazeGenerator.make(seed: "b2-\(index)")
            expectTrue(question.submode.isImplementedInUI)
            reached.insert(question.submode)
        }
        expectEqual(reached, Set(all))
        let onlyRoads = GardenMazeSettings(enabledSubmodes: [.fixRoad, .countDelivery])
        for index in 0..<100 {
            expectTrue(GardenMazeGenerator.make(seed: "roads-\(index)", settings: onlyRoads).submode != .carWalk, "off stays off")
        }
        for submode in all { expectEqual(GardenMazeGenerator.make(seed: "b2", submode: submode).submode, submode) }
        // The round keeps its settings snapshot.
        let snapshot = GardenMazeGenerator.make(seed: "snap", settings: GardenMazeSettings(countRange: .upTo10, englishCounting: true),
                                                build: [.countDelivery])
        expectEqual(snapshot.countRange, .upTo10)
        expectTrue(snapshot.englishCounting)
        print("  garden maze core: the board guard — \(deals) deals over all 7 sub-mode sets (and every wanted sub-mode) in a 車車搵路-only build are 車車搵路; this build deals all three, only the enabled ones, and a wanted one; the round keeps its 迷宮設定 snapshot")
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
        let approach = puzzle.approachLine
        var now = 11.0
        for point in approach {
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
        // 數住兜風＋派禮物: a tap delivers only near the car; deliveries never repeat.
        var road = GardenMazeBoard(question: GardenMazeQuestion(round: "gifts", submode: .countDelivery, puzzleID: "h01",
                                                              mirrored: false))
        let count = road.countPuzzle!
        expectFalse(road.tapMailbox(2, now: 1), "too far from the car")
        _ = road.penDown(at: count.road.points[0], now: 0)
        let near = count.mailboxArcLength(0) - 100
        for s in stride(from: 8.0, through: near, by: 8) { _ = road.penMove(to: count.road.point(at: s), now: s / 100) }
        expectTrue(road.tapMailbox(0, now: 40), "within reach of the car")
        expectFalse(road.tapMailbox(0, now: 41), "once")
        expectEqual(road.delivered, [0])
        // Successor rule: a board that grew is taken, an older one is not.
        let older = road
        _ = road.penMove(to: count.road.point(at: near + 8), now: 50)
        expectTrue(road.isSuccessor(of: older))
        expectFalse(older.isSuccessor(of: road))
        print("  garden maze core: 補條馬路 — a wrong tile wobbles back for 1.2 s, the slot is a socket dead end, the right tile stays and the car keeps its place, then drives on to the place; 數住兜風＋派禮物 — a mailbox tap delivers near the car only, once")
    }

    func testCopyIsTraditionalAndNewFilesHaveNoSimplified() throws {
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
        // Every new file of the family, whole (code, comments and copy).
        var files = ["docs/decisions/0027-garden-maze.md"]
        for folder in ["Sources/VisaCore", "Sources/VisaGames", "Tests/VisaCoreTests"] {
            for name in try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent(folder).path).sorted()
            where name.hasSuffix(".swift") && name.contains("GardenMaze") {
                files.append("\(folder)/\(name)")
            }
        }
        expectTrue(files.count >= 12, "the family's files are found (\(files.count))")
        for path in files {
            let text = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(path): Simplified \(String(found))")
        }
        // The numbers are the shared Cantonese keys.
        expectEqual(GardenMazeCopy.stone(3).key, "number.3.yue")
        expectTrue(GardenMazeCopy.wait.key.hasPrefix("gardenMaze."))
        print("  garden maze core: \(lines.count) Traditional lines and \(files.count) new files (code, comments, ADR) hold no Simplified-only character; numbers reuse number.N.yue")
    }
}
