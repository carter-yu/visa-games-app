import Foundation
import VisaCore

/// 椰子糖車車迷宮 (ADR 0027; three cards since UAT round 1): the cards' registration, and source guards over their app
/// wiring (the SwiftUI / AppKit target is not built on this box): the route and both lanes (each card's car game from the
/// bank of the ticket's stars, the history saved after the facts), the old card's data carried over at launch, the
/// practice-only finish held under parent controls with every car game's lines (the forks and wrong lanes included), the
/// board shell in the round's theme with its three scenes and press routing, the three parent cards' own 16:9 well art
/// and 迷宮設定. Each contract is broken by in-memory negative controls (nothing is written).
final class GardenMazeWiringTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    private static let kinds: [ActivityKind] = [.gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery]

    private func source(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private func count(_ needle: String, in text: String) -> Int { text.components(separatedBy: needle).count - 1 }

    private func ordered(_ first: String, _ second: String, in text: String) -> Bool {
        guard let a = text.range(of: first), let b = text.range(of: second, range: a.upperBound..<text.endIndex) else { return false }
        return a.upperBound <= b.lowerBound
    }

    /// The declaration that starts with `signature`, up to its matching brace.
    private func body(of signature: String, in text: String) -> String {
        guard let start = text.range(of: signature) else { return "" }
        var depth = 0
        var opened = false
        var index = start.lowerBound
        while index < text.endIndex {
            if text[index] == "{" { depth += 1; opened = true }
            if text[index] == "}" {
                depth -= 1
                if opened, depth == 0 { return String(text[start.lowerBound...index]) }
            }
            index = text.index(after: index)
        }
        return ""
    }

    static let marker = "// MARK: - 椰子糖車車迷宮 / Coconut Candy's Car Maze (ADR 0027; three cards since UAT round 1)"
    static let catMarker = "// MARK: - 貓貓天平 / Cat Balance (0.43.0 / 93; CAT-BALANCE-DESIGN, DECISIONS-20261203)"
    static let threeCases = "case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery:"

    /// The family's AppModel extension: from its MARK to 貓貓天平's (outside every other family's slice).
    private func familyExtension(_ model: String) -> String {
        let start = model.components(separatedBy: Self.marker).dropFirst().first ?? ""
        return start.components(separatedBy: Self.catMarker).first ?? ""
    }

    /// An in-memory negative control: each anchor occurs once in `file`, is replaced, and the contract must then fail.
    private func expectRejected(_ name: String, file: String, edits: [(String, String)], contract: (String) -> [(String, Bool)]) {
        var copy = file
        for (anchor, replacement) in edits {
            expectEqual(count(anchor, in: copy), 1, "\(name): its anchor occurs once")
            copy = copy.replacingOccurrences(of: anchor, with: replacement)
        }
        expectFalse(copy == file, "\(name): the edit changes the text")
        expectFalse(contract(copy).allSatisfy { $0.1 }, "\(name): the contract rejects the edit")
    }

    // MARK: Registration

    func testThreeCardsRegisteredOffGatedPracticeAndOneFamily() {
        // 椰子糖貼紙拼圖's three cards (Slice 1) come after the maze's, so no maze kind moved.
        expectEqual(ActivityKind.allCases.count, 44)
        expectEqual(Array(ActivityKind.allCases[38..<41]), Self.kinds, "listed after 貓貓天平: no older kind moves")
        expectEqual(Self.kinds.map(\.rawValue), ["gardenMazeCarWalk", "gardenMazeFixRoad", "gardenMazeCountDelivery"])
        let order = ActivityCatalog.playableKinds
        guard let after = order.firstIndex(of: .catBalanceAddEnglish) else { preconditionFailure("catBalanceAddEnglish") }
        expectEqual(Array(order[(after + 1)...(after + 3)]), Self.kinds, "after 貓貓天平 in the parent grid")
        guard let firstOff = ActivityCatalog.defaultOffKinds.firstIndex(of: .gardenMazeCarWalk) else { preconditionFailure("maze") }
        expectEqual(Array(ActivityCatalog.defaultOffKinds[firstOff..<(firstOff + 3)]), Self.kinds)
        expectEqual(ActivityCatalog.unbuiltParentActivities.map(\.traditionalChinese), ["形狀分類", "連點"])
        let fixture = root.appendingPathComponent("Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(((try? String(contentsOf: fixture, encoding: .utf8)) ?? "").split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        expectTrue(simplified.count > 2_000)
        for kind in Self.kinds {
            let submode = kind.gardenMazeSubmode!
            // Each card on its own: default-off, its own 試玩 before a star, its own stars (on / off per ticket).
            expectFalse(ActivityCatalog.defaultOnKinds.contains(kind))
            expectTrue(MissionGameAssignment.defaults.isHiddenFromMissions(kind))
            expectTrue(kind.requiresPlaytestBeforeStars, "試玩 once before a star")
            let unlocked = ParentPlaytestLog().recording(kind, on: Date(timeIntervalSince1970: 0))
            for other in Self.kinds { expectEqual(unlocked.allowsStars(for: other), other == kind, "\(kind) unlocks only itself") }
            // One family for the three, as for the six 貓貓天平 cards: a ticket never deals two maze rounds in a row.
            expectEqual(kind.ticketGameFamily, "garden-maze")
            // Practice only: generated, chance 1, no right choice, never mastery evidence; 手眼・畫線; the pen-board header.
            expectTrue(QuestionGeneration.isGenerated(kind))
            expectEqual(PerfChoiceCatalog.chance(for: kind), 1)
            expectNil(PerfChoiceCatalog.correctChoice(for: kind))
            expectEqual(PerfChoiceCatalog.item(for: kind), GardenMazeGenerator.reference(submode).itemID)
            expectEqual(PerfChoiceCatalog.slots(kind: kind, seed: "any"), ["route"])
            expectEqual(WeeklyArea.of(kind: kind.rawValue), .pen)
            expectNil(WeeklyPracticeFamily.of(kind: kind.rawValue))
            expectEqual(StatusRoute(board: kind), .lineMatchFamily)
            let dealt = PerfEvent(type: .gameDealt, timestamp: Date(timeIntervalSince1970: 0), tz: "+08:00", mono: 1, launch: "L",
                                  seq: 1, app: "0.44.2", actor: .child, mode: "lock", session: "s",
                                  fields: ["kind": .string(kind.rawValue), "stars": .int(2)])
            expectTrue(PerfQuestionGeneration.isPracticeOnly(dealt), "never a first-try rate")
            expectEqual(WeeklyRoundType.of(dealt: dealt), .practice)
            // The card's own lines are Traditional.
            for line in [kind.parentCardTitle, kind.parentShortLabel, kind.parentHelpTraditionalChinese] {
                expectTrue(line.filter { simplified.contains($0) }.isEmpty, line)
            }
            expectEqual(ActivityCatalog.hintTraditionalChinese(for: kind), GardenMazeCopy.hint(submode))
        }
        let facts = PerfChoiceCatalog.facts(gardenMaze: GardenMazeGenerator.reference(.fixRoad))
        expectEqual(facts.dealtFields["practice"], .string("garden_maze"))
        expectEqual(facts.dealtFields[LineMatchMode.fieldKey], .string(LineMatchMode.guided.rawValue))
        expectEqual(facts.dealtFields["submode"], .string("fixRoad"))
        print("  garden maze wiring: three cards (gardenMazeCarWalk / gardenMazeFixRoad / gardenMazeCountDelivery, listed after 貓貓天平, before 椰子糖貼紙拼圖, and after 貓貓天平 in the grid), each default-off with its own stars and its own 試玩 before a star, one ticket family garden-maze, practice only (chance 1, guided, no right choice), 手眼・畫線, pen-board header")
    }

    // MARK: Route, lanes, deal by star, history, legacy carry-over

    private func laneContract(model: String, host: String) -> [(String, Bool)] {
        let card = familyExtension(model)
        let route = body(of: "private var gardenMaze: some View {", in: host)
        let dispatch = body(of: "private func dispatchSpokenPrompt(", in: model)
        let select = body(of: "func selectDifficulty(stars: Int)", in: model)
        let make = body(of: "private func makeGardenMazeBoard(", in: model)
        let note = body(of: "private func noteGardenMazeDealt(", in: model)
        let playtest = body(of: "func startPlaytest(kind: ActivityKind)", in: model)
        let discard = body(of: "private func discardPlaytestCover(reason: String)", in: model)
        let reset = body(of: "private func resetTaskRound()", in: model)
        let back = body(of: "func returnToChild(", in: model)
        let open = body(of: "var gardenMazeInputOpen: Bool {", in: model)
        let launch = body(of: "    init() {", in: model)
        return [
            ("the family's extension sits before 貓貓天平's MARK, once", count(Self.marker, in: model) == 1
                && ordered(Self.marker, Self.catMarker, in: model) && card.count > 6_000),
            ("the host routes all three cards to their board", host.contains("\(Self.threeCases)\n                gardenMaze")),
            ("the board gets the lane's board, lock, clock and callbacks",
             ["GardenMazeBoardView(", "if let board = model.currentGardenMazeBoard {", "onSpeak: { speakPrompt() }",
              "onCommit: { model.gardenMazeCommit($0) }", "onWait: { model.gardenMazeWaitHint(on: $0) }",
              "locked: justCompleted || board.isComplete || !model.gardenMazeInputOpen",
              "roundStart: model.gardenMazeRoundStart"].allSatisfy { route.contains($0) }),
            ("one prompt arm for the three, lane-aware", dispatch.contains(Self.threeCases)
                && dispatch.contains("speakGardenMazePrompt(playtest: playtest)\n            return")
                && count("speakGardenMazePrompt(", in: dispatch) == 1),
            ("the child's deal: the card's car game from the ticket star's bank, then its facts, then the history",
             select.contains("gardenMazeBoard = kind.isGardenMazeFamily\n            ? makeGardenMazeBoard(seed: seed, kind: kind, level: level, avoidingItem: lastDealtItem[kind]) : nil")
                && ordered("let level = ActivityLevel(difficulty)", "makeGardenMazeBoard(seed: seed, kind: kind, level: level", in: select)
                && ordered("let facts = dealFacts(kind: kind, seed: seed", "noteGardenMazeDealt(gardenMazeBoard)", in: select)),
            ("the one deal call names the card's car game, the level, the settings and the history",
             count("GardenMazeGenerator.make(", in: model) == 1
                && make.contains("GardenMazeGenerator.make(seed: seed, submode: kind.gardenMazeSubmode ?? .carWalk,")
                && make.contains("level: level, settings: gardenMazeSettings,")
                && make.contains("history: gardenMazeHistory, avoidingItem: avoidingItem)")),
            ("every deal notes and saves the history (no consecutive route or theme, even across a relaunch)",
             note.contains("gardenMazeHistory.note(board.question)\n        gardenMazeHistoryStore.save(gardenMazeHistory)")
                && model.contains("private var gardenMazeHistory = GardenMazeHistoryStore().load()")),
            ("the facts arm reads the lane's board", body(of: "private func dealFacts(", in: model)
                .contains("\(Self.threeCases)\n            // The lane's dealt round: car game, route, bank, mirror, theme and 英文數數.\n            return gardenMazeFacts(currentGardenMazeBoard, kind: kind)")),
            ("the 試玩 lane: its own board at the 試玩's walking level; the discard drops it; neither holds a finish",
             playtest.contains("playtestGardenMazeBoard = kind.isGardenMazeFamily\n            ? makeGardenMazeBoard(seed: playtestChoiceDealSeed, kind: kind, level: level, avoidingItem: nil) : nil")
                && playtest.contains("noteGardenMazeDealt(playtestGardenMazeBoard)") && discard.contains("playtestGardenMazeBoard = nil")
                && !playtest.contains("gardenMazeFinishHold") && !discard.contains("gardenMazeFinishHold")),
            ("a reset drops the round and its held finish", reset.contains("gardenMazeFinishHold.drop()\n        gardenMazeBoard = nil")),
            ("Return stamps a held finish once", back.contains("finishHeldGardenMazeRound()")),
            ("input reaches only the lane on screen",
             open.contains("if gardenMazeUsesPlaytest { return !playtestCompleted && playtestGardenMazeBoard != nil }")
                && open.contains("session.mode == .lock && taskRoundOpen && activeActivityKind?.isGardenMazeFamily == true")),
            ("the old card's stars and 試玩 are carried over before either store loads",
             launch.contains("for line in GardenMazeLegacy.migrate(defaults: .standard) { VisaGamesLog.append(line) }")
                && ordered("GardenMazeLegacy.migrate(defaults: .standard)", "gameAssignment = MissionGameAssignmentStore().load()", in: launch)
                && ordered("GardenMazeLegacy.migrate(defaults: .standard)", "parentPlaytestLog = ParentPlaytestLogStore().load()", in: launch))
        ]
    }

    func testRouteLanesDealByStarHistoryAndCarryOver() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let host = try source("Sources/VisaGames/CanvasActivityHost.swift")
        let checks = laneContract(model: model, host: host)
        for (name, holds) in checks { expectTrue(holds, name) }
        let both: (String) -> [(String, Bool)] = { self.laneContract(model: $0, host: host) }
        let controls: [(String, [(String, String)])] = [
            ("one bank for every star", [("makeGardenMazeBoard(seed: seed, kind: kind, level: level, avoidingItem: lastDealtItem[kind])",
                                          "makeGardenMazeBoard(seed: seed, kind: kind, level: .l1, avoidingItem: lastDealtItem[kind])")]),
            ("the history forgotten", [("        gardenMazeHistoryStore.save(gardenMazeHistory)\n", "")]),
            ("a deal without the history", [("history: gardenMazeHistory, avoidingItem: avoidingItem)", "avoidingItem: avoidingItem)")]),
            ("the prompt arm gone", [("            speakGardenMazePrompt(playtest: playtest)\n            return\n", "            return\n")]),
            ("the history noted before the facts", [("        noteGardenMazeDealt(gardenMazeBoard)\n", ""),
                                                    ("        let facts = dealFacts(kind: kind, seed: seed,", "        noteGardenMazeDealt(gardenMazeBoard)\n        let facts = dealFacts(kind: kind, seed: seed,")]),
            ("the reset keeps the held finish", [("        gardenMazeFinishHold.drop()\n        gardenMazeBoard = nil\n", "        gardenMazeBoard = nil\n")]),
            ("Return forgets the held finish", [("        finishHeldGardenMazeRound()\n", "")]),
            ("no carry-over at launch", [("        for line in GardenMazeLegacy.migrate(defaults: .standard) { VisaGamesLog.append(line) }\n", "")])
        ]
        for (name, edits) in controls { expectRejected(name, file: model, edits: edits, contract: both) }
        expectRejected("the host routes one card elsewhere", file: host,
                       edits: [("            \(Self.threeCases)\n                gardenMaze\n",
                                "            case .gardenMazeCarWalk, .gardenMazeFixRoad:\n                gardenMaze\n            case .gardenMazeCountDelivery:\n                EmptyView()\n")],
                       contract: { self.laneContract(model: model, host: $0) })
        print("  garden maze wiring: the host routes all three cards to GardenMazeBoardView; one lane-aware prompt arm; the child's deal is the card's car game from the ticket star's bank (the 試玩 walks the banks), facts first, then the history noted and saved; reset, discard and Return; the old card's stars and 試玩 carried over before the stores load; \(checks.count) checks, \(controls.count + 1) in-memory controls rejected")
    }

    // MARK: Commit and finish (practice only, held under parent controls)

    private func finishContract(_ model: String) -> [(String, Bool)] {
        let card = familyExtension(model)
        let commit = body(of: "func gardenMazeCommit(_ next: GardenMazeBoard)", in: model)
        let finish = body(of: "private func finishGardenMazeRound(token: String, playtest: Bool)", in: model)
        let held = body(of: "private func finishHeldGardenMazeRound()", in: model)
        let english = body(of: "func setGardenMazeEnglishCounting(", in: model)
        let save = body(of: "private func saveGardenMazeSettings(", in: model)
        return [
            ("only a board that grew from the lane's own is taken", commit.contains("guard next.isSuccessor(of: current) else {")),
            ("the arrival waits for the celebration, then finishes once",
             commit.contains("guard next.isComplete, !current.isComplete else { return }")
                && commit.contains("DispatchQueue.main.asyncAfter(deadline: .now() + GardenMazeCoach.celebrationSeconds)")),
            ("lines on a start on the goal, a dead end found and the arrival",
             ["GardenMazeCopy.wrongStart", "GardenMazeCopy.deadEnd", "GardenMazeCopy.arrive(next)"].allSatisfy { commit.contains($0) }),
            ("補條馬路's lines: the broken edge, a tile that joins or not",
             commit.contains("gardenMazeSay(broken ? GardenMazeCopy.fixBroken : GardenMazeCopy.deadEnd)")
                && commit.contains("gardenMazeSay(fixed ? GardenMazeCopy.fixFixed : GardenMazeCopy.fixNotYet)")),
            ("數住兜風: each number queued (English with 英文數數), a gift's line queued, the arrival after the numbers",
             commit.contains("guideVoice.speakQueued(GardenMazeCopy.stone(number),\n                                   english: next.question.englishCounting ? GardenMazeCopy.stoneEnglish(number) : nil)")
                && commit.contains("gardenMazeSay(GardenMazeCopy.delivered(road.mailboxes[index].friend), interrupt: false)")
                && commit.contains("gardenMazeSay(GardenMazeCopy.arrive(next), interrupt: next.question.submode != .countDelivery)")),
            ("數住兜風's forks: \"what comes after …?\" queued; a wrong lane names its number and the one to find",
             commit.contains("gardenMazeSay(GardenMazeCopy.fork(next: road.nextNumbers[fork]), interrupt: false)")
                && commit.contains("let shown = road.forks[turn.fork][turn.lane].number, wanted = road.nextNumbers[turn.fork]")
                && commit.contains("gardenMazeSay(GardenMazeCopy.wrongTurn(shown: shown, wanted: wanted))")
                && commit.contains("if !found.isEmpty, next.countRoute == nil {")),
            ("the child's finish: the stamp, never assisted, held under parent controls",
             finish.contains("applyEntrySuccess(assisted: false)") && finish.contains("gardenMazeFinishHold.finishesNow(token, mode: session.mode)")
                && held.contains("gardenMazeFinishHold.release(openRound: taskRoundOpen ? choiceDealSeed : nil,")),
            ("a finished 試玩 unlocks that card's stars only", finish.contains("parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())")
                && finish.contains("guard isParentPlaytest, let kind = playtestKind, kind.isGardenMazeFamily, playtestChoiceDealSeed == token,")
                && finish.contains("perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)")),
            ("practice only: no miss, no Think Pause, no minutes touched by a move",
             !["handleEvaluation(", "playtestHandle(", "startThinkPause", ".incorrect", "roundAnswer(", "playtestAnswer("]
                .contains { card.contains($0) } && !commit.contains("pendingAwardMinutes")),
            ("speech is queued (recorded clips first), never the volume", !card.contains("guideVoice.speak(")
                && card.contains("guideVoice.speakQueued(") && !card.contains("NarrationVolumeStore")),
            ("迷宮設定: 英文數數 only, parent only, its own config_change; no car game switches any more",
             english.contains("guard session.mode == .parent, on != gardenMazeSettings.englishCounting else { return }")
                && save.contains("perf.gardenMazeSettingChanged(what: what, value: value)") && save.contains("gardenMazeSettingsStore.save(next)")
                && !card.contains("toggleGardenMazeSubmode") && !card.contains("countRange"))
        ]
    }

    func testCommitAndFinishArePracticeAndHeldUnderParentControls() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let recorder = try source("Sources/VisaGames/PerformanceRecorder.swift")
        let checks = finishContract(model)
        for (name, holds) in checks { expectTrue(holds, name) }
        expectTrue(recorder.contains("func gardenMazeSettingChanged(what: String, value: String)"))
        expectTrue(recorder.contains("\"what\": .string(\"gardenMaze_\\(what)\"), \"kind\": .string(ActivityKind.gardenMazeCountDelivery.rawValue),"))
        let controls: [(String, [(String, String)])] = [
            ("an older board taken", [("        guard next.isSuccessor(of: current) else {\n            VisaGamesLog.append(\"gardenMaze commit refused",
                                       "        guard true else {\n            VisaGamesLog.append(\"gardenMaze commit refused")]),
            ("an assisted stamp", [("            \"gardenMaze done — 到咗 item=\\(gardenMazeBoard?.question.itemID ?? \"\") earnedMin=\\(pendingAwardMinutes) (practice, no mastery)\")\n        applyEntrySuccess(assisted: false)",
                                    "            \"gardenMaze done — 到咗 item=\\(gardenMazeBoard?.question.itemID ?? \"\") earnedMin=\\(pendingAwardMinutes) (practice, no mastery)\")\n        applyEntrySuccess(assisted: true)")]),
            ("a wrong lane as a miss", [("                gardenMazeSay(GardenMazeCopy.wrongTurn(shown: shown, wanted: wanted))\n",
                                         "                gardenMazeSay(GardenMazeCopy.wrongTurn(shown: shown, wanted: wanted))\n                handleEvaluation(.incorrect, selectionLabel: \"lane\")\n")]),
            ("no fork question", [("                gardenMazeSay(GardenMazeCopy.fork(next: road.nextNumbers[fork]), interrupt: false)\n", "")]),
            ("the old dead-end line on a wrong lane too", [("        if !found.isEmpty, next.countRoute == nil {", "        if !found.isEmpty {")]),
            ("numbers cut each other off", [("            guideVoice.speakQueued(GardenMazeCopy.stone(number),\n", "            guideVoice.speakQueued(GardenMazeCopy.stone(number), interrupt: true,\n")]),
            ("no hold under parent controls", [("        guard gardenMazeFinishHold.finishesNow(token, mode: session.mode) else {", "        guard true else {")]),
            ("a 試玩 unlocks one fixed card", [("                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())\n                parentPlaytestLogStore.save(parentPlaytestLog)\n                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }\n            }\n            VisaGamesLog.append(\"playtest \\(kind.rawValue) done — 試玩\\(kind.parentCardTitle)完成",
                                                "                parentPlaytestLog = parentPlaytestLog.recording(.gardenMazeCarWalk, on: Date())\n                parentPlaytestLogStore.save(parentPlaytestLog)\n                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }\n            }\n            VisaGamesLog.append(\"playtest \\(kind.rawValue) done — 試玩\\(kind.parentCardTitle)完成")])
        ]
        for (name, edits) in controls { expectRejected(name, file: model, edits: edits, contract: finishContract) }
        print("  garden maze wiring: commits take only successors; dead ends, wrong starts, forks, wrong lanes and the arrival speak (queued, cooled down; a wrong lane never the old dead-end line); the stamp waits for the celebration, is never assisted, is held under parent controls; a 試玩 unlocks its own card; practice only; 迷宮設定 is 英文數數 only, parent-only with its own config_change; \(checks.count) checks, \(controls.count) in-memory controls rejected")
    }

    // MARK: The board view: themes, scenes, presses

    private func boardContract(view: String, character: String, car: String, scenes: String, art: String) -> [(String, Bool)] {
        let scene = body(of: "private var scene: some View {", in: view)
        let ended = body(of: "private func dragEnded(_ value: DragGesture.Value)", in: view)
        let hover = body(of: "private func hover(_ phase: HoverPhase)", in: view)
        let walkBackdrop = body(of: "private struct GardenMazeWalkBackdrop: View, Equatable {", in: view)
        let fixBackdrop = body(of: "private struct GardenMazeFixRoadBackdrop: View, Equatable {", in: scenes)
        let countBackdrop = body(of: "private struct GardenMazeCountBackdrop: View, Equatable {", in: scenes)
        let countScene = body(of: "struct GardenMazeCountScene: View {", in: scenes)
        let countMap = body(of: "static func countMap(", in: scenes)
        let familyFiles = view + character + car + scenes + art
        return [
            ("the shell dispatches every car game to its own scene", scene.contains("switch board.question.submode {")
                && scene.contains("case .carWalk:\n            GardenMazeWalkScene(")
                && scene.contains("case .fixRoad:\n            GardenMazeFixRoadScene(")
                && scene.contains("case .countDelivery:\n            GardenMazeCountScene(")),
            ("every scene is drawn in the round's theme (garden, maze, roads, car, bleed, header)",
             [walkBackdrop, fixBackdrop, countBackdrop].allSatisfy { $0.contains("GardenMazeThemeDrawing.backdrop(theme, in: &g)") }
                && !(view + scenes).contains("CatBalanceDrawing.pictureBook(in: &g)")
                && walkBackdrop.contains("palette: theme.palette") && fixBackdrop.contains("palette: theme.palette")
                && countBackdrop.contains("palette: theme.palette")
                && view.contains("GardenMazeCarStyle.of(board.question.submode, theme: board.question.theme)")
                && view.contains("GardenMazeBleed(theme: board.question.theme)")
                && view.contains("let theme = GardenMazeCopy.capsuleTop(board.question.theme)")),
            ("presses go to a tray tile, a friend's house or the car", view.contains("GardenMazeLayout.trayTile(at: point)")
                && view.contains("road.mailbox(at: point)") && view.contains("return .car")),
            ("tap first, drag second, magnetic snap; a gift only on a tap",
             view.contains("start.distance(to: point) > GardenMazeLayout.dragThreshold")
                && ended.contains("GardenMazeLayout.snaps(held.at, into: slot)") && ended.contains("} else if tapped {")
                && ended.contains("if tapped { deliver(index, clock: clock) }")),
            ("a hovering pen or pointer only previews a tray tile (never places one)",
             view.contains(".onContinuousHover(coordinateSpace: .local) { phase in hover(phase) }")
                && hover.contains("GardenMazeLayout.trayTile(at: stagePoint(location))") && !hover.contains("place(")
                && !hover.contains("onCommit") && scenes.contains("hover: Int?")),
            ("the pen runs a local copy, committed on pen-up and whenever a line is due (forks and wrong lanes too)",
             view.contains("next.penUp()") && view.contains("next.cancelStroke()")
                && view.contains("if events.contains(where: Self.saysSomething) { view.onCommit(next) }")
                && view.contains("case .bloomed, .delivered, .forkReached, .wrongTurn: return true")
                && view.contains("if let local, local.isSuccessor(of: view.board) { return local }")),
            ("數住兜風 draws its forks: lanes and nooks, the ways' shimmer, the glow back to the fork, the soft bump",
             countMap.contains("road.graph.edges.map") && countMap.contains("GardenMazeThemeDrawing.nook(lane.nook,")
                && countScene.contains("GardenMazeCoach.shimmer(walker, now: now)")
                && countScene.contains("GardenMazeRoadDrawing.backToFork(GardenMazeCoach.backToFork(snapshot), now: now, reduceMotion: reduce, in: &g)")
                && countScene.contains("mood: GardenMazeCoach.mood(snapshot, now: now)")
                && countScene.contains("squash: GardenMazeCoach.wrongTurnSquash(snapshot, now: now)")
                && scenes.contains("colour: stoneColour(lane.number)")),
            ("the start arrows come from VisaCore (behind the waiting car)", count("cg(road.startBadge)", in: scenes) == 2),
            ("the round's line when the board appears", view.contains(".onAppear(perform: onSpeak)")),
            ("only the play area takes a touch", view.contains(".contentShape(GardenMazeTouchShape())")
                && view.contains("for area in GardenMazeLayout.touchAreas {")),
            ("the 20 s re-prompt and the waiting line come from the coach",
             view.contains("GardenMazeCoach.repromptDue(") && view.contains("board.walker.showsHint(now: view.now)")),
            ("椰子糖 is the CatBalance sticker (never copied), with a vector fallback",
             character.contains("CatBalanceArt.images.mascot") && character.contains("vectorCat(in: &layer)")),
            ("nothing of the themes is drawn in the parent corner", art.contains("edge.clip(to: openArea)")
                && art.contains("open.addLine(to: CGPoint(x: 1060, y: 560))")),
            ("no new escape path: no text field, web view, link or app launch",
             !["TextField", "WKWebView", "Link(", "NSWorkspace.shared.open", "openURL"].contains { familyFiles.contains($0) }),
            ("speech stays in the model", !familyFiles.contains("guideVoice") && !familyFiles.contains("SystemSpeechPrompt"))
        ]
    }

    func testBoardShellThemesScenesAndForks() throws {
        let view = try source("Sources/VisaGames/GardenMazeBoardView.swift")
        let character = try source("Sources/VisaGames/GardenMazeCharacterView.swift")
        let car = try source("Sources/VisaGames/GardenMazeCarView.swift")
        let scenes = try source("Sources/VisaGames/GardenMazeRoadScenes.swift")
        let art = try source("Sources/VisaGames/GardenMazeThemeArt.swift")
        let checks = boardContract(view: view, character: character, car: car, scenes: scenes, art: art)
        for (name, holds) in checks { expectTrue(holds, name) }
        // Each car game drives its own car (body and door), the theme tints the trim and the seat.
        expectTrue(car.contains("case .fixRoad: return .red") && car.contains("case .countDelivery: return .skyBlue"))
        expectTrue(car.contains("static func of(_ submode: GardenMazeSubmode, theme: GardenMazeTheme) -> GardenMazeCarStyle {"))
        // The sticker stays in Resources/CatBalance: no new resource folder, and the bundle already copies that one.
        expectFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent("Resources/GardenMaze").path))
        expectTrue(try source("scripts/bundle.sh").contains("Resources/CatBalance"))
        let viewContract: (String) -> [(String, Bool)] = {
            self.boardContract(view: $0, character: character, car: car, scenes: scenes, art: art)
        }
        let controls: [(String, [(String, String)])] = [
            ("the counting road drawn as a maze", [("            GardenMazeCountScene(board: board, roundStart: view.roundStart, tick: view.now, reduceMotion: reduceMotion)",
                                                     "            GardenMazeWalkScene(board: board, roundStart: view.roundStart, tick: view.now, reduceMotion: reduceMotion)")]),
            ("the maze always in one garden", [("            GardenMazeThemeDrawing.backdrop(theme, in: &g)\n            GardenMazeDrawing.walkMaze(",
                                                "            CatBalanceDrawing.pictureBook(in: &g)\n            GardenMazeDrawing.walkMaze(")]),
            ("no commit at a fork or a wrong lane", [("        case .bloomed, .delivered, .forkReached, .wrongTurn: return true\n",
                                                      "        case .bloomed, .delivered: return true\n        case .forkReached, .wrongTurn: return false\n")]),
            ("a dropped tile placed wherever it lands", [("if let slot = board.fixRoadPuzzle?.slot, GardenMazeLayout.snaps(held.at, into: slot) {",
                                                          "if let slot = board.fixRoadPuzzle?.slot {")]),
            ("hover places the tile", [("        if hoverTile != tile { hoverTile = tile }\n",
                                        "        if hoverTile != tile { hoverTile = tile }\n        if let tile { place(tile, from: board.walker.carPoint, clock: 0) }\n")]),
            ("touches in the header and the parent corner", [(".contentShape(GardenMazeTouchShape())", ".contentShape(Rectangle())")]),
            ("an older local copy drawn", [("        if let local, local.isSuccessor(of: view.board) { return local }", "        if let local { return local }")]),
            ("a text field", [("            touchLayer\n", "            touchLayer\n            TextField(\"\", text: .constant(\"\"))\n")])
        ]
        for (name, edits) in controls { expectRejected(name, file: view, edits: edits, contract: viewContract) }
        let sceneControls: [(String, [(String, String)])] = [
            ("no glow back to the fork", [("                    GardenMazeRoadDrawing.backToFork(GardenMazeCoach.backToFork(snapshot), now: now, reduceMotion: reduce, in: &g)\n", "")]),
            ("no soft bump at a wrong number", [("squash: GardenMazeCoach.wrongTurnSquash(snapshot, now: now)", "squash: 0")]),
            ("wrong lanes coloured apart (the colour would give the answer)", [("colour: stoneColour(lane.number)", "colour: 0xC9C4BE")])
        ]
        for (name, edits) in sceneControls {
            expectRejected(name, file: scenes, edits: edits,
                           contract: { self.boardContract(view: view, character: character, car: car, scenes: $0, art: art) })
        }
        print("  garden maze wiring: the board shell dispatches each car game to its own scene, every scene in the round's theme (garden, maze, roads, car trim, bleed, the header's theme name); presses go to a tray tile (tap first, drag second, magnetic snap), a friend's house (a tap) or the car; commits on forks and wrong lanes; 數住兜風 draws lanes, nooks, the shimmer, the glow back and the soft bump, its numbers coloured alike; the start arrows from VisaCore; nothing in the parent corner; no new escape path; \(checks.count) checks, \(controls.count + sceneControls.count) in-memory controls rejected")
    }

    // MARK: Three parent cards and 迷宮設定

    private func parentContract(card: String, panel: String, settings: String) -> [(String, Bool)] {
        let art = body(of: "    private var art: some View {", in: card)
        let icon = body(of: "struct GardenMazeIconView: View {", in: panel)
        let iconBody = body(of: "    var body: some View {", in: icon)
        let panelView = body(of: "struct ParentGardenMazeSettingsView: View {", in: panel)
        return [
            ("each card's well draws its own car game's art", art.contains("} else if let submode = kind.gardenMazeSubmode {")
                && art.contains("GardenMazeIconView(submode: submode)")),
            ("three different pictures: the maze, the broken road with its tray, the forked number road",
             iconBody.contains("case .carWalk:") && iconBody.contains("GardenMazeDrawing.walkMaze(")
                && iconBody.contains("case .fixRoad:") && iconBody.contains("GardenMazeRoadDrawing.fixRoadMap(")
                && iconBody.contains("GardenMazeRoadDrawing.fixRoadUnder(")
                && iconBody.contains("case .countDelivery:") && iconBody.contains("GardenMazeRoadDrawing.countMap(")
                && iconBody.contains("GardenMazeRoadDrawing.countLayer(")),
            ("the icon has no size of its own (it cannot stretch or squeeze the 16:9 well)",
             iconBody.contains("Canvas {") && !iconBody.contains(".frame(") && !iconBody.contains("aspectRatio")),
            ("each card suggests its own star", card.contains("Text(GardenMazeCopy.recommendedStar(submode))")),
            ("迷宮設定 sits beside 天平設定", ordered("ParentCatBalanceSettingsView(", "ParentGardenMazeSettingsView(", in: settings)
                && ordered("ParentGardenMazeSettingsView(", "ParentTapLetterSettingsView(", in: settings)),
            ("the panel holds 英文數數 only; the cards are switched on their own stars",
             settings.contains("ParentGardenMazeSettingsView(\n                    settings: model.gardenMazeSettings,\n                    onEnglish: { model.setGardenMazeEnglishCounting($0) }\n                )")
                && panelView.contains("GardenMazeCopy.cardsNote") && panelView.contains("GardenMazeCopy.ladder(submode, level)")
                && !panelView.contains("onToggle") && !panelView.contains("onPlaytest") && !panelView.contains("countRange")),
            ("no open-ended height in the panel", !panel.contains("minHeight: 1") && !panel.contains("maxHeight: .infinity")
                && !panel.contains("GeometryReader"))
        ]
    }

    func testThreeParentCardsWellsAndSettingsPanel() throws {
        let card = try source("Sources/VisaGames/ParentGameCard.swift")
        let panel = try source("Sources/VisaGames/ParentGardenMazeSettingsView.swift")
        let settings = try source("Sources/VisaGames/ParentSettingsView.swift")
        let checks = parentContract(card: card, panel: panel, settings: settings)
        for (name, holds) in checks { expectTrue(holds, name) }
        // The grid lists every playable kind as its own card (so the three maze cards each get a card, stars and 試玩).
        expectTrue(settings.contains("items: ActivityCatalog.playableKinds,")
                   && settings.contains("onToggleStar: { model.toggleMissionStar(kind: kind, star: $0) }")
                   && settings.contains("onPlaytest: { model.startPlaytest(kind: kind) }"))
        let controls: [(String, [(String, String)])] = [
            ("the icon sized by itself", [("        .accessibilityHidden(true)\n    }\n}\n", "        .frame(height: 120)\n        .accessibilityHidden(true)\n    }\n}\n")]),
            ("one picture for all three cards", [("                    GardenMazeRoadDrawing.countMap(road, palette: palette, in: &g)\n", "")]),
            ("car game switches back in the panel", [("    let onEnglish: (Bool) -> Void\n", "    let onEnglish: (Bool) -> Void\n    let onToggle: (GardenMazeSubmode) -> Void\n")])
        ]
        for (name, edits) in controls {
            expectRejected(name, file: panel, edits: edits, contract: { self.parentContract(card: card, panel: $0, settings: settings) })
        }
        expectRejected("one well art for every card", file: card,
                       edits: [("            GardenMazeIconView(submode: submode)\n", "            GardenMazeIconView()\n")],
                       contract: { self.parentContract(card: $0, panel: panel, settings: settings) })
        print("  garden maze wiring: three parent cards, each with its own 16:9 well art (the maze, the broken road with its tray, the forked number road; no size of its own), its own suggested star, stars and 試玩; 迷宮設定 beside 天平設定 holds 英文數數 only and says each card is switched by its stars; \(checks.count) checks, \(controls.count + 1) in-memory controls rejected")
    }
}
