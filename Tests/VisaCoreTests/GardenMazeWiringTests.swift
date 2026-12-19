import Foundation
import VisaCore

/// 椰子糖車車迷宮 (ADR 0027): the card's registration, and source guards over its app wiring (the SwiftUI / AppKit target
/// is not built on this box): the route and both lanes, the board guard (the one deal call never names a build, so only
/// sub-modes with a board are dealt), the practice-only finish held under parent controls and every sub-mode's lines, the
/// board shell with its three scenes and press routing (Batch 2), the parent card's 16:9 well art and 迷宮設定. Each contract
/// is broken by in-memory negative controls (nothing is written).
final class GardenMazeWiringTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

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

    static let marker = "// MARK: - 椰子糖車車迷宮 / Coconut Candy's Car Maze (garden maze Batch 1, ADR 0027)"
    static let catMarker = "// MARK: - 貓貓天平 / Cat Balance (0.43.0 / 93; CAT-BALANCE-DESIGN, DECISIONS-20261203)"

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

    func testOneCardRegisteredOffGatedPracticeAndItsOwnFamily() {
        let kind = ActivityKind.gardenMaze
        expectEqual(ActivityKind.allCases.count, 39)
        expectEqual(ActivityKind.allCases.last, kind, "listed last: no older kind moves")
        expectEqual(kind.rawValue, "gardenMaze")
        expectTrue(ActivityCatalog.playableKinds.contains(kind))
        expectTrue(ActivityCatalog.defaultOffKinds.contains(kind), "no star until a parent turns one on")
        expectFalse(ActivityCatalog.defaultOnKinds.contains(kind))
        expectTrue(MissionGameAssignment.defaults.isHiddenFromMissions(kind))
        expectTrue(kind.requiresPlaytestBeforeStars, "試玩 once before a star")
        expectFalse(ParentPlaytestLog().allowsStars(for: kind))
        expectTrue(kind.isGardenMazeFamily)
        expectEqual(ActivityKind.allCases.filter(\.isGardenMazeFamily), [kind], "one card, three sub-modes inside it")
        expectEqual(kind.ticketGameFamily, "garden-maze", "one family: one slot in a ticket's draw")
        // After 貓貓天平 in the catalogue (the parent grid order), the six cat cards untouched.
        let order = ActivityCatalog.playableKinds
        expectEqual(order.firstIndex(of: kind), order.firstIndex(of: .catBalanceAddEnglish)! + 1)
        // The 未做好 row no longer offers a maze.
        expectEqual(ActivityCatalog.unbuiltParentActivities.map(\.traditionalChinese), ["形狀分類", "連點"])
        // The card.
        expectEqual(kind.parentCardTitle, "椰子糖車車迷宮")
        expectEqual(kind.parentCardEnglish, "Coconut Candy's Car Maze")
        expectEqual(kind.parentShortLabel, "車車迷宮")
        expectEqual(kind.parentHelpTraditionalChinese, GardenMazeCopy.helpTraditionalChinese)
        expectEqual(ActivityCatalog.hintTraditionalChinese(for: kind), GardenMazeCopy.hint)
        // Practice only: generated, chance 1, no right choice, never mastery evidence; 手眼・畫線; the pen-board header.
        expectTrue(QuestionGeneration.isGenerated(kind))
        expectEqual(PerfChoiceCatalog.chance(for: kind), 1)
        expectNil(PerfChoiceCatalog.correctChoice(for: kind))
        expectEqual(PerfChoiceCatalog.item(for: kind), "gardenMaze.v1.walk.w01.n")
        expectEqual(PerfChoiceCatalog.slots(kind: kind, seed: "any"), ["route"])
        expectEqual(WeeklyArea.of(kind: kind.rawValue), .pen)
        // No practice family in v1: no golden changes.
        expectNil(WeeklyPracticeFamily.of(kind: kind.rawValue))
        expectEqual(StatusRoute(board: kind), .lineMatchFamily)
        let facts = PerfChoiceCatalog.facts(gardenMaze: GardenMazeGenerator.reference, settings: .defaults)
        expectEqual(facts.chance, 1)
        expectNil(facts.correctChoice)
        expectEqual(facts.dealtFields["practice"], .string("garden_maze"))
        expectEqual(facts.dealtFields[LineMatchMode.fieldKey], .string(LineMatchMode.guided.rawValue))
        expectEqual(facts.dealtFields["submode"], .string("carWalk"))
        let dealt = PerfEvent(type: .gameDealt, timestamp: Date(timeIntervalSince1970: 0), tz: "+08:00", mono: 1, launch: "L",
                              seq: 1, app: "0.44.0", actor: .child, mode: "lock", session: "s",
                              fields: ["kind": .string(kind.rawValue), "stars": .int(1)])
        expectTrue(PerfQuestionGeneration.isPracticeOnly(dealt), "never a first-try rate")
        expectEqual(WeeklyRoundType.of(dealt: dealt), .practice)
        // The card's own lines are Traditional (the family's copy check covers the rest).
        let fixture = root.appendingPathComponent("Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(((try? String(contentsOf: fixture, encoding: .utf8)) ?? "").split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        expectTrue(simplified.count > 2_000)
        for line in [kind.parentCardTitle, kind.parentShortLabel, kind.parentHelpTraditionalChinese] {
            expectTrue(line.filter { simplified.contains($0) }.isEmpty, line)
        }
        print("  garden maze wiring: one card (raw gardenMaze, listed last, after 貓貓天平 in the grid), default-off, 試玩 before a star, ticket family garden-maze, practice only (chance 1, guided, no right choice), 手眼・畫線, pen-board header; 迷宮 leaves 未做好")
    }

    // MARK: Route, lanes, deal, prompt, Batch 1 guard

    private func laneContract(model: String, host: String) -> [(String, Bool)] {
        let card = familyExtension(model)
        let route = body(of: "private var gardenMaze: some View {", in: host)
        let dispatch = body(of: "private func dispatchSpokenPrompt(", in: model)
        let select = body(of: "func selectDifficulty(stars: Int)", in: model)
        let make = body(of: "private func makeGardenMazeBoard(", in: model)
        let playtest = body(of: "func startPlaytest(kind: ActivityKind)", in: model)
        let discard = body(of: "private func discardPlaytestCover(reason: String)", in: model)
        let reset = body(of: "private func resetTaskRound()", in: model)
        let back = body(of: "func returnToChild(", in: model)
        let open = body(of: "var gardenMazeInputOpen: Bool {", in: model)
        return [
            ("the family's extension sits before 貓貓天平's MARK, once", count(Self.marker, in: model) == 1
                && ordered(Self.marker, Self.catMarker, in: model) && card.count > 6_000),
            ("the host routes the card to its own board", host.contains("case .gardenMaze:\n                gardenMaze")),
            ("the board gets the lane's board, lock, clock and callbacks",
             ["GardenMazeBoardView(", "if let board = model.currentGardenMazeBoard {", "onSpeak: { speakPrompt() }",
              "onCommit: { model.gardenMazeCommit($0) }", "onWait: { model.gardenMazeWaitHint(on: $0) }",
              "locked: justCompleted || board.isComplete || !model.gardenMazeInputOpen",
              "roundStart: model.gardenMazeRoundStart"].allSatisfy { route.contains($0) }),
            ("one prompt arm, lane-aware", dispatch.contains("case .gardenMaze:")
                && dispatch.contains("speakGardenMazePrompt(playtest: playtest)\n            return")
                && count("speakGardenMazePrompt(", in: dispatch) == 1),
            ("the child's deal, then its facts, then the puzzle remembered",
             select.contains("gardenMazeBoard = kind.isGardenMazeFamily ? makeGardenMazeBoard(seed: seed, avoidingItem: lastDealtItem[kind]) : nil")
                && ordered("let facts = dealFacts(kind: kind, seed: seed", "noteGardenMazeDealt(gardenMazeBoard)", in: select)),
            ("board guard: the only deal call names no build (only sub-modes with a board are dealt)",
             count("GardenMazeGenerator.make(", in: model) == 1 && make.contains("GardenMazeGenerator.make(seed: seed, settings: gardenMazeSettings")
                && !make.contains("build:") && !model.contains("availableInCurrentBuild") && !model.contains("isImplementedInUI = ")),
            ("the facts arm reads the lane's board", body(of: "private func dealFacts(", in: model)
                .contains("case .gardenMaze:\n            // The lane's dealt round with its 迷宮設定 snapshot (sub-mode, puzzle, mirror, 數數範圍, 英文數數).\n            return gardenMazeFacts(currentGardenMazeBoard)")),
            ("the 試玩 lane: its own board and deal; the discard drops it; neither holds a finish",
             playtest.contains("playtestGardenMazeBoard = kind.isGardenMazeFamily\n            ? makeGardenMazeBoard(seed: playtestChoiceDealSeed, avoidingItem: nil, submode: gardenMazePlaytestSubmode) : nil")
                && playtest.contains("noteGardenMazeDealt(playtestGardenMazeBoard)") && discard.contains("playtestGardenMazeBoard = nil")
                && !playtest.contains("gardenMazeFinishHold") && !discard.contains("gardenMazeFinishHold")),
            ("a reset drops the round and its held finish", reset.contains("gardenMazeFinishHold.drop()\n        gardenMazeBoard = nil")),
            ("Return stamps a held finish once", back.contains("finishHeldGardenMazeRound()")),
            ("input reaches only the lane on screen",
             open.contains("if gardenMazeUsesPlaytest { return !playtestCompleted && playtestGardenMazeBoard != nil }")
                && open.contains("session.mode == .lock && taskRoundOpen && activeActivityKind?.isGardenMazeFamily == true"))
        ]
    }

    func testRouteLanesDealAndBatchOneGuard() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let host = try source("Sources/VisaGames/CanvasActivityHost.swift")
        let checks = laneContract(model: model, host: host)
        for (name, holds) in checks { expectTrue(holds, name) }
        let both: (String) -> [(String, Bool)] = { self.laneContract(model: $0, host: host) }
        let controls: [(String, [(String, String)])] = [
            ("a deal for every build", [("GardenMazeGenerator.make(seed: seed, settings: gardenMazeSettings, recent: gardenMazeRecent,",
                                         "GardenMazeGenerator.make(seed: seed, settings: gardenMazeSettings, recent: gardenMazeRecent, build: GardenMazeSubmode.allCases,")]),
            ("the prompt arm gone", [("            speakGardenMazePrompt(playtest: playtest)\n            return\n", "            return\n")]),
            ("the puzzle remembered before the facts", [("        noteGardenMazeDealt(gardenMazeBoard)\n", ""),
                                                        ("        let facts = dealFacts(kind: kind, seed: seed,", "        noteGardenMazeDealt(gardenMazeBoard)\n        let facts = dealFacts(kind: kind, seed: seed,")]),
            ("the reset keeps the held finish", [("        gardenMazeFinishHold.drop()\n        gardenMazeBoard = nil\n", "        gardenMazeBoard = nil\n")]),
            ("Return forgets the held finish", [("        finishHeldGardenMazeRound()\n", "")]),
            ("the 試玩 holds a finish", [("        gardenMazePlaytestSubmode = nil\n", "        gardenMazePlaytestSubmode = nil\n        gardenMazeFinishHold.drop()\n")])
        ]
        for (name, edits) in controls { expectRejected(name, file: model, edits: edits, contract: both) }
        expectRejected("the host routes elsewhere", file: host, edits: [("            case .gardenMaze:\n                gardenMaze\n", "            case .gardenMaze:\n                EmptyView()\n")],
                       contract: { self.laneContract(model: model, host: $0) })
        print("  garden maze wiring: the host routes the card to GardenMazeBoardView with the lane's board, lock and callbacks; one lane-aware prompt arm; the child's and the 試玩's deals (facts first), reset, discard and Return; the board guard — the one deal call names no build; \(checks.count) checks, \(controls.count + 1) in-memory controls rejected")
    }

    // MARK: Commit and finish (practice only, held under parent controls)

    private func finishContract(_ model: String) -> [(String, Bool)] {
        let card = familyExtension(model)
        let commit = body(of: "func gardenMazeCommit(_ next: GardenMazeBoard)", in: model)
        let finish = body(of: "private func finishGardenMazeRound(token: String, playtest: Bool)", in: model)
        let held = body(of: "private func finishHeldGardenMazeRound()", in: model)
        let toggle = body(of: "func toggleGardenMazeSubmode(", in: model)
        let save = body(of: "private func saveGardenMazeSettings(", in: model)
        let playtest = body(of: "func startGardenMazePlaytest(", in: model)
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
            ("數住兜風＋派禮物: each number queued (English with 英文數數), a gift's line queued, the arrival after the numbers",
             commit.contains("guideVoice.speakQueued(GardenMazeCopy.stone(number),\n                                   english: next.question.englishCounting ? GardenMazeCopy.stoneEnglish(number) : nil)")
                && commit.contains("gardenMazeSay(GardenMazeCopy.delivered(road.mailboxes[index].friend), interrupt: false)")
                && commit.contains("gardenMazeSay(GardenMazeCopy.arrive(next), interrupt: next.question.submode != .countDelivery)")),
            ("the child's finish: the stamp, never assisted, held under parent controls",
             finish.contains("applyEntrySuccess(assisted: false)") && finish.contains("gardenMazeFinishHold.finishesNow(token, mode: session.mode)")
                && held.contains("gardenMazeFinishHold.release(openRound: taskRoundOpen ? choiceDealSeed : nil,")),
            ("a finished 試玩 unlocks this card's stars", finish.contains("parentPlaytestLog.recording(.gardenMaze, on: Date())")
                && finish.contains("perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)")),
            ("practice only: no miss, no Think Pause, no minutes touched by a move",
             !["handleEvaluation(", "playtestHandle(", "startThinkPause", ".incorrect", "roundAnswer(", "playtestAnswer("]
                .contains { card.contains($0) } && !commit.contains("pendingAwardMinutes")),
            ("speech is queued (recorded clips first), never the volume", !card.contains("guideVoice.speak(")
                && card.contains("guideVoice.speakQueued(") && !card.contains("NarrationVolumeStore")),
            ("迷宮設定: parent only, at least one car game, its own config_change",
             toggle.contains("guard session.mode == .parent else { return }") && toggle.contains("case .rejectedLastEnabled, .rejectedLastPlayable:")
                && save.contains("perf.gardenMazeSettingChanged(what: what, value: value)") && save.contains("gardenMazeSettingsStore.save(next)")),
            ("迷宮設定's 試玩 plays only a sub-mode with a board", playtest.contains("guard session.mode == .parent, submode.isImplementedInUI else { return }"))
        ]
    }

    func testCommitAndFinishArePracticeAndHeldUnderParentControls() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let recorder = try source("Sources/VisaGames/PerformanceRecorder.swift")
        let checks = finishContract(model)
        for (name, holds) in checks { expectTrue(holds, name) }
        expectTrue(recorder.contains("func gardenMazeSettingChanged(what: String, value: String)"))
        expectTrue(recorder.contains("\"what\": .string(\"gardenMaze_\\(what)\"), \"kind\": .string(ActivityKind.gardenMaze.rawValue),"))
        let controls: [(String, [(String, String)])] = [
            ("an older board taken", [("        guard next.isSuccessor(of: current) else {\n            VisaGamesLog.append(\"gardenMaze commit refused",
                                       "        guard true else {\n            VisaGamesLog.append(\"gardenMaze commit refused")]),
            ("an assisted stamp", [("            \"gardenMaze done — 到咗 item=\\(gardenMazeBoard?.question.itemID ?? \"\") earnedMin=\\(pendingAwardMinutes) (practice, no mastery)\")\n        applyEntrySuccess(assisted: false)",
                                    "            \"gardenMaze done — 到咗 item=\\(gardenMazeBoard?.question.itemID ?? \"\") earnedMin=\\(pendingAwardMinutes) (practice, no mastery)\")\n        applyEntrySuccess(assisted: true)")]),
            ("a dead end as a miss", [("            gardenMazeSay(broken ? GardenMazeCopy.fixBroken : GardenMazeCopy.deadEnd)\n", "            gardenMazeSay(broken ? GardenMazeCopy.fixBroken : GardenMazeCopy.deadEnd)\n            handleEvaluation(.incorrect, selectionLabel: \"route\")\n")]),
            ("a wrong tile as a miss", [("            gardenMazeSay(fixed ? GardenMazeCopy.fixFixed : GardenMazeCopy.fixNotYet)\n", "            gardenMazeSay(fixed ? GardenMazeCopy.fixFixed : GardenMazeCopy.fixNotYet)\n            if !fixed { playtestHandle(.incorrect, selectionLabel: \"tile\") }\n")]),
            ("numbers cut each other off", [("            guideVoice.speakQueued(GardenMazeCopy.stone(number),\n", "            guideVoice.speakQueued(GardenMazeCopy.stone(number), interrupt: true,\n")]),
            ("no hold under parent controls", [("        guard gardenMazeFinishHold.finishesNow(token, mode: session.mode) else {", "        guard true else {")]),
            ("a 試玩 of Batch 2", [("        guard session.mode == .parent, submode.isImplementedInUI else { return }", "        guard session.mode == .parent else { return }")])
        ]
        for (name, edits) in controls { expectRejected(name, file: model, edits: edits, contract: finishContract) }
        print("  garden maze wiring: commits take only successors; dead ends, wrong starts and the arrival speak (queued, cooled down); the stamp waits for the celebration, is never assisted, is held under parent controls; practice only (no miss, no Think Pause); 迷宮設定 parent-only with its own config_change; \(checks.count) checks, \(controls.count) in-memory controls rejected")
    }

    // MARK: The board view, its scene and Batch 2 hooks

    private func boardContract(view: String, character: String, car: String, scenes: String) -> [(String, Bool)] {
        let scene = body(of: "private var scene: some View {", in: view)
        let ended = body(of: "private func dragEnded(_ value: DragGesture.Value)", in: view)
        let hover = body(of: "private func hover(_ phase: HoverPhase)", in: view)
        let newFiles = view + character + car + scenes
        return [
            ("the shell dispatches every sub-mode to its own scene", scene.contains("switch board.question.submode {")
                && scene.contains("case .carWalk:\n            GardenMazeWalkScene(")
                && scene.contains("case .fixRoad:\n            GardenMazeFixRoadScene(")
                && scene.contains("case .countDelivery:\n            GardenMazeCountScene(")),
            ("presses go to a tray tile, a friend's house or the car", view.contains("GardenMazeLayout.trayTile(at: point)")
                && view.contains("road.mailbox(at: point)") && view.contains("return .car")),
            ("tap first, drag second, magnetic snap; a gift only on a tap",
             view.contains("start.distance(to: point) > GardenMazeLayout.dragThreshold")
                && ended.contains("GardenMazeLayout.snaps(held.at, into: slot)") && ended.contains("} else if tapped {")
                && ended.contains("if tapped { deliver(index, clock: clock) }")),
            ("a tile and a gift go to the model on the local copy", view.contains("switch next.placeTile(index, now: clock) {")
                && view.contains("guard next.tapMailbox(index, now: clock) else { return }")),
            ("a hovering pen or pointer only previews a tray tile (never places one)",
             view.contains(".onContinuousHover(coordinateSpace: .local) { phase in hover(phase) }")
                && hover.contains("GardenMazeLayout.trayTile(at: stagePoint(location))") && !hover.contains("place(")
                && !hover.contains("onCommit") && scenes.contains("hover: Int?")),
            ("the round's line when the board appears", view.contains(".onAppear(perform: onSpeak)")),
            ("only the play area takes a touch", view.contains(".contentShape(GardenMazeTouchShape())")
                && view.contains("for area in GardenMazeLayout.touchAreas {")),
            ("the pen runs a local copy, committed on pen-up and whenever a line is due",
             view.contains("next.penUp()") && view.contains("next.cancelStroke()")
                && view.contains("if events.contains(where: Self.saysSomething) { view.onCommit(next) }")
                && view.contains("case .bloomed, .delivered: return true")
                && view.contains("if let local, local.isSuccessor(of: view.board) { return local }")),
            ("the 20 s re-prompt and the waiting line come from the coach",
             view.contains("GardenMazeCoach.repromptDue(") && view.contains("board.walker.showsHint(now: view.now)")),
            ("椰子糖 is the CatBalance sticker (never copied), with a vector fallback",
             character.contains("CatBalanceArt.images.mascot") && character.contains("vectorCat(in: &layer)")),
            ("the \"?\" is drawn outside the car's mirror", view.contains("GardenMazeCharacterDrawing.extras(pose, car:")
                && !body(of: "static func driver(_ image:", in: character).contains("questionBubble(")),
            ("no new escape path: no text field, web view, link or app launch",
             !["TextField", "WKWebView", "Link(", "NSWorkspace.shared.open", "openURL"].contains { newFiles.contains($0) }),
            ("speech stays in the model", !newFiles.contains("guideVoice") && !newFiles.contains("SystemSpeechPrompt"))
        ]
    }

    func testBoardShellSceneAndBatchTwoHooks() throws {
        let view = try source("Sources/VisaGames/GardenMazeBoardView.swift")
        let character = try source("Sources/VisaGames/GardenMazeCharacterView.swift")
        let car = try source("Sources/VisaGames/GardenMazeCarView.swift")
        let scenes = try source("Sources/VisaGames/GardenMazeRoadScenes.swift")
        let checks = boardContract(view: view, character: character, car: car, scenes: scenes)
        for (name, holds) in checks { expectTrue(holds, name) }
        // Each car game drives its own car (the red and sky-blue convertibles of mockups 02 and 03).
        expectTrue(car.contains("case .fixRoad: return .red") && car.contains("case .countDelivery: return .skyBlue"))
        expectTrue(scenes.contains("style: .red") && scenes.contains("style: .skyBlue"))
        // The sticker stays in Resources/CatBalance: no new resource folder, and the bundle already copies that one.
        expectFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent("Resources/GardenMaze").path))
        expectTrue(try source("scripts/bundle.sh").contains("Resources/CatBalance"))
        let contract: (String) -> [(String, Bool)] = { self.boardContract(view: $0, character: character, car: car, scenes: scenes) }
        let controls: [(String, [(String, String)])] = [
            ("the counting road drawn as a maze", [("            GardenMazeCountScene(board: board, roundStart: view.roundStart, tick: view.now, reduceMotion: reduceMotion)",
                                                     "            GardenMazeWalkScene(board: board, roundStart: view.roundStart, tick: view.now, reduceMotion: reduceMotion)")]),
            ("a dropped tile placed wherever it lands", [("if let slot = board.fixRoadPuzzle?.slot, GardenMazeLayout.snaps(held.at, into: slot) {",
                                                          "if let slot = board.fixRoadPuzzle?.slot {")]),
            ("no commit on a bloom or a gift", [("        case .bloomed, .delivered: return true\n", "        case .bloomed, .delivered: return false\n")]),
            ("hover places the tile", [("        if hoverTile != tile { hoverTile = tile }\n",
                                        "        if hoverTile != tile { hoverTile = tile }\n        if let tile { place(tile, from: board.walker.carPoint, clock: 0) }\n")]),
            ("touches in the header and the parent corner", [(".contentShape(GardenMazeTouchShape())", ".contentShape(Rectangle())")]),
            ("no commit on a dead end or the arrival", [("        if events.contains(where: Self.saysSomething) { view.onCommit(next) }\n", "")]),
            ("an older local copy drawn", [("        if let local, local.isSuccessor(of: view.board) { return local }", "        if let local { return local }")]),
            ("a text field", [("            touchLayer\n", "            touchLayer\n            TextField(\"\", text: .constant(\"\"))\n")])
        ]
        for (name, edits) in controls { expectRejected(name, file: view, edits: edits, contract: contract) }
        print("  garden maze wiring: the board shell dispatches each car game to its own scene; presses go to a tray tile (tap first, drag second, magnetic snap), a friend's house (a tap) or the car; hover only previews a tile; touches only in the play area; the pen on a local copy committed on pen-up and when a line, a bloom or a gift is due; the coach's re-prompt and waiting line; 椰子糖 from Resources/CatBalance with a vector fallback; no new escape path; \(checks.count) checks, \(controls.count) in-memory controls rejected")
    }

    // MARK: Parent card and 迷宮設定

    private func parentContract(card: String, panel: String, settings: String) -> [(String, Bool)] {
        let art = body(of: "    private var art: some View {", in: card)
        let icon = body(of: "struct GardenMazeIconView: View {", in: panel)
        let iconBody = body(of: "    var body: some View {", in: icon)
        let row = body(of: "private func submodeRow(_ submode: GardenMazeSubmode) -> some View {", in: panel)
        let toggle = body(of: "private func toggleRow(", in: panel)
        return [
            ("the well draws the maze art in its overlay", art.contains("} else if kind.isGardenMazeFamily {")
                && art.contains("GardenMazeIconView()")),
            ("the icon has no size of its own (it cannot stretch or squeeze the 16:9 well)",
             iconBody.contains("Canvas {") && !iconBody.contains(".frame(") && !iconBody.contains("aspectRatio")),
            ("the card suggests any star", card.contains("Text(GardenMazeCopy.recommendedStar)")),
            ("迷宮設定 sits beside 天平設定", ordered("ParentCatBalanceSettingsView(", "ParentGardenMazeSettingsView(", in: settings)
                && ordered("ParentGardenMazeSettingsView(", "ParentTapLetterSettingsView(", in: settings)),
            ("the panel calls the model's own setters", ["onToggle: { model.toggleGardenMazeSubmode($0) }",
                                                         "onCountRange: { model.setGardenMazeCountRange($0) }",
                                                         "onEnglish: { model.setGardenMazeEnglishCounting($0) }",
                                                         "onPlaytest: { model.startGardenMazePlaytest($0) }"].allSatisfy { settings.contains($0) }),
            ("car games without a board are greyed with 即將推出", row.contains("let built = submode.isImplementedInUI")
                && row.contains("GardenMazeCopy.comingSoon") && toggle.contains(".disabled(!enabled)")),
            ("each car game with a board has its own 試玩", panel.contains("Button(action: { onPlaytest(submode) }) {")
                && panel.contains("if built { playtestButton(submode) }")),
            ("no open-ended height in the panel", !panel.contains("minHeight: 1") && !panel.contains("maxHeight: .infinity")
                && !panel.contains("GeometryReader"))
        ]
    }

    func testParentCardWellAndSettingsPanel() throws {
        let card = try source("Sources/VisaGames/ParentGameCard.swift")
        let panel = try source("Sources/VisaGames/ParentGardenMazeSettingsView.swift")
        let settings = try source("Sources/VisaGames/ParentSettingsView.swift")
        let checks = parentContract(card: card, panel: panel, settings: settings)
        for (name, holds) in checks { expectTrue(holds, name) }
        let controls: [(String, [(String, String)])] = [
            ("the icon sized by itself", [("        .accessibilityHidden(true)\n    }\n}\n", "        .frame(height: 120)\n        .accessibilityHidden(true)\n    }\n}\n")]),
            ("Batch 2 switches live", [("            .disabled(!enabled)\n", "")]),
            ("a 試玩 for a car game without a board", [("            if built { playtestButton(submode) }", "            playtestButton(submode)")])
        ]
        for (name, edits) in controls {
            expectRejected(name, file: panel, edits: edits, contract: { self.parentContract(card: card, panel: $0, settings: settings) })
        }
        expectRejected("the well without the maze art", file: card,
                       edits: [("            GardenMazeIconView()\n", "            EmptyView()\n")],
                       contract: { self.parentContract(card: $0, panel: panel, settings: settings) })
        print("  garden maze wiring: the parent card's 16:9 well draws the maze art in its overlay (no size of its own), suggests any star; 迷宮設定 beside 天平設定 with the model's setters, a 試玩 per car game with a board (one without would be greyed with 即將推出); \(checks.count) checks, \(controls.count + 1) in-memory controls rejected")
    }
}
