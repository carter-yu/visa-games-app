import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (sticker puzzle design §1.2–§1.4, §5, §6.3, §6.4; Slice 1): the three cards' registration, and source
/// guards over their app wiring (the SwiftUI / AppKit target is not built on this box): the family's AppModel extension in
/// its own slice before the maze's, the route and both lanes (the card at the ticket star's tier from the scene bag the
/// three cards share, the history saved after the facts), the practice-only finish held under parent controls with every
/// line said by the model, the drag-only board (a press that never moves only peeks; hover never places), the sticker-book
/// drawing (watermark, one path for the placed pieces, six stickers in view with a waiting stack, faint facet lines), the
/// effects under the narration level, the three parent cards' own 16:9 well art and 貼紙設定, and the bundle's copy of
/// `Resources/StickerPuzzle`. Each contract is broken by in-memory negative controls (nothing is written).
final class StickerPuzzleWiringTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    private static let kinds: [ActivityKind] = [.stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge]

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

    static let marker = "// MARK: - 椰子糖貼紙拼圖 / Coconut Candy's Sticker Puzzles (sticker puzzle design, Slice 1)"
    static let mazeMarker = "// MARK: - 椰子糖車車迷宮 / Coconut Candy's Car Maze (ADR 0027; three cards since UAT round 1)"
    static let tapCountMarker = "// MARK: - 一架一架數 / Tap & Count"
    static let threeCases = "case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge:"

    /// The family's AppModel extension: from its MARK to the maze's (outside every other family's slice).
    private func familyExtension(_ model: String) -> String {
        let start = model.components(separatedBy: Self.marker).dropFirst().first ?? ""
        return start.components(separatedBy: Self.mazeMarker).first ?? ""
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

    private func simplifiedOnly() throws -> Set<Character> {
        let fixture = root.appendingPathComponent("Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        return Set(try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
    }

    // MARK: Registration

    func testThreeCardsRegisteredOffGatedPracticeAndOneFamily() throws {
        // Listed last, after the maze's three cards, so no older kind moves (raw ids are persisted).
        expectEqual(ActivityKind.allCases.count, 44)
        expectEqual(Array(ActivityKind.allCases.suffix(3)), Self.kinds, "listed last: no older kind moves")
        expectEqual(Self.kinds.map(\.rawValue), ["stickerPuzzleBigPieces", "stickerPuzzleMatchNumbers", "stickerPuzzleChallenge"])
        let order = ActivityCatalog.playableKinds
        guard let after = order.firstIndex(of: .gardenMazeCountDelivery) else { preconditionFailure("gardenMazeCountDelivery") }
        expectEqual(Array(order[(after + 1)...(after + 3)]), Self.kinds, "after the maze in the parent grid")
        expectEqual(Array(ActivityCatalog.defaultOffKinds.suffix(3)), Self.kinds)
        let simplified = try simplifiedOnly()
        expectTrue(simplified.count > 2_000)
        for (kind, card) in zip(Self.kinds, StickerPuzzleCard.allCases) {
            expectEqual(kind.stickerPuzzleCard, card)
            expectEqual(card.kind, kind)
            expectTrue(kind.isStickerPuzzleFamily && !kind.isGardenMazeFamily && !kind.isCatBalanceFamily)
            // Each card on its own: default-off, its own 試玩 before a star, its own stars (on / off per ticket).
            expectFalse(ActivityCatalog.defaultOnKinds.contains(kind))
            expectTrue(MissionGameAssignment.defaults.isHiddenFromMissions(kind))
            expectTrue(kind.requiresPlaytestBeforeStars, "試玩 once before a star")
            let unlocked = ParentPlaytestLog().recording(kind, on: Date(timeIntervalSince1970: 0))
            for other in Self.kinds { expectEqual(unlocked.allowsStars(for: other), other == kind, "\(kind) unlocks only itself") }
            // Its own ticket family (not the maze's): a sticker round may follow a maze round, never another sticker round
            // while another family is eligible.
            expectEqual(kind.ticketGameFamily, "sticker-puzzle")
            // Practice only: generated, chance 1, no right choice, never mastery evidence; 觀察・配對; the pen-board header.
            expectTrue(QuestionGeneration.isGenerated(kind))
            expectEqual(PerfChoiceCatalog.chance(for: kind), 1)
            expectNil(PerfChoiceCatalog.correctChoice(for: kind))
            expectEqual(PerfChoiceCatalog.item(for: kind), "stickerPuzzle.v1.\(card.code).reference")
            expectEqual(PerfChoiceCatalog.slots(kind: kind, seed: "any"), ["picture"])
            expectEqual(WeeklyArea.of(kind: kind.rawValue), .matching)
            expectNil(WeeklyPracticeFamily.of(kind: kind.rawValue))
            expectEqual(StatusRoute(board: kind), .lineMatchFamily)
            let dealt = PerfEvent(type: .gameDealt, timestamp: Date(timeIntervalSince1970: 0), tz: "+08:00", mono: 1, launch: "L",
                                  seq: 1, app: "0.44.2", actor: .child, mode: "lock", session: "s",
                                  fields: ["kind": .string(kind.rawValue), "stars": .int(2)])
            expectTrue(PerfQuestionGeneration.isPracticeOnly(dealt), "never a first-try rate")
            expectEqual(WeeklyRoundType.of(dealt: dealt), .practice)
            // The card's own lines: its title, short label, help and hint from the family's copy, all Traditional.
            expectEqual(kind.parentCardTitle, StickerPuzzleCopy.cardTitle(card))
            expectEqual(kind.parentShortLabel, StickerPuzzleCopy.shortLabel(card))
            expectEqual(ActivityCatalog.hintTraditionalChinese(for: kind), StickerPuzzleCopy.hint(card))
            for line in [kind.parentCardTitle, kind.parentShortLabel, kind.parentHelpTraditionalChinese,
                         StickerPuzzleCopy.recommendedStar(card)] {
                expectTrue(line.filter { simplified.contains($0) }.isEmpty, line)
            }
        }
        // The three titles Carter named, and their piece counts by star.
        expectEqual(Self.kinds.map(\.parentCardTitle), ["椰子糖貼貼紙 · 大塊塊", "椰子糖貼貼紙 · 對號碼", "椰子糖貼貼紙 · 挑戰版"])
        expectEqual(StickerPuzzleCard.ladder.map { $0.card.pieceCount($0.level) }, [5, 6, 6, 7, 8, 8, 9, 10, 10])
        let facts = PerfChoiceCatalog.facts(stickerPuzzle: StickerPuzzleGenerator.reference(.matchNumbers,
                                                                                           catalog: StickerSceneCatalog.builtIn))
        expectEqual(facts.dealtFields["practice"], .string("sticker_puzzle"))
        expectEqual(facts.dealtFields[LineMatchMode.fieldKey], .string(LineMatchMode.guided.rawValue))
        expectEqual(facts.dealtFields["card"], .string("match"))
        print("  sticker wiring: three cards (stickerPuzzleBigPieces / stickerPuzzleMatchNumbers / stickerPuzzleChallenge, listed last, after the maze in the grid), each default-off with its own stars and its own 試玩 before a star, one ticket family sticker-puzzle, practice only (chance 1, guided, no right choice), 觀察・配對, pen-board header; 5 / 6 / 6, 7 / 8 / 8, 9 / 10 / 10 pieces")
    }

    // MARK: Route, lanes, deal by star, the shared bag

    private func laneContract(model: String, host: String) -> [(String, Bool)] {
        let card = familyExtension(model)
        let route = body(of: "private var stickerPuzzle: some View {", in: host)
        let dispatch = body(of: "private func dispatchSpokenPrompt(", in: model)
        let select = body(of: "func selectDifficulty(stars: Int)", in: model)
        let make = body(of: "private func makeStickerPuzzleBoard(", in: model)
        let note = body(of: "private func noteStickerPuzzleDealt(", in: model)
        let playtest = body(of: "func startPlaytest(kind: ActivityKind)", in: model)
        let discard = body(of: "private func discardPlaytestCover(reason: String)", in: model)
        let reset = body(of: "private func resetTaskRound()", in: model)
        let back = body(of: "func returnToChild(", in: model)
        let open = body(of: "var stickerPuzzleInputOpen: Bool {", in: model)
        return [
            ("the family's extension sits after 一架一架數's and right before the maze's MARK, once",
             count(Self.marker, in: model) == 1 && ordered(Self.tapCountMarker, Self.marker, in: model)
                && model.contains("    }\n}\n\n\(Self.marker)\n\nextension AppModel {\n")
                && model.contains("    }\n}\n\n\(Self.mazeMarker)") && card.count > 8_000
                && ordered(Self.marker, Self.mazeMarker, in: model)),
            ("the host routes all three cards to their board", host.contains("\(Self.threeCases)\n                stickerPuzzle")),
            ("the board gets the lane's board, lock, clock and callbacks",
             ["StickerPuzzleBoardView(", "if let board = model.currentStickerPuzzleBoard {", "onSpeak: { speakPrompt() }",
              "onCommit: { model.stickerPuzzleCommit($0) }",
              "locked: justCompleted || board.isComplete || !model.stickerPuzzleInputOpen",
              "roundStart: model.stickerPuzzleRoundStart", "now: model.now.timeIntervalSinceReferenceDate"]
                .allSatisfy { route.contains($0) }),
            ("one prompt arm for the three, lane-aware", dispatch.contains(Self.threeCases)
                && dispatch.contains("speakStickerPuzzlePrompt(playtest: playtest)\n            return")
                && count("speakStickerPuzzlePrompt(", in: dispatch) == 1),
            ("the child's deal: the card at the ticket star's tier, then its facts, then the bag",
             select.contains("stickerPuzzleBoard = kind.isStickerPuzzleFamily\n            ? makeStickerPuzzleBoard(seed: seed, kind: kind, level: level, avoidingItem: lastDealtItem[kind]) : nil")
                && ordered("let level = ActivityLevel(difficulty)", "makeStickerPuzzleBoard(seed: seed, kind: kind, level: level", in: select)
                && ordered("let facts = dealFacts(kind: kind, seed: seed", "noteStickerPuzzleDealt(stickerPuzzleBoard)", in: select)),
            ("the one deal call names the card, the tier, the scenes, the bag, 貼紙設定 and the avoided item",
             count("StickerPuzzleGenerator.make(", in: model) == 1
                && make.contains("StickerPuzzleGenerator.make(seed: seed, card: kind.stickerPuzzleCard ?? .bigPieces, level: level,")
                && make.contains("catalog: stickerSceneCatalog, history: stickerPuzzleHistory,")
                && make.contains("settings: stickerPuzzleSettings, avoidingItem: avoidingItem)")),
            ("every deal notes and saves the bag (never the last outline again, even across a relaunch)",
             note.contains("stickerPuzzleHistory.note(board.question, catalog: stickerSceneCatalog)\n        stickerPuzzleHistoryStore.save(stickerPuzzleHistory)")
                && model.contains("private var stickerPuzzleHistory = StickerPuzzleHistoryStore().load()")
                && card.contains("private var stickerSceneCatalog: StickerSceneCatalog { StickerPuzzleScenes.catalog }")),
            ("the facts arm reads the lane's board", body(of: "private func dealFacts(", in: model)
                .contains("\(Self.threeCases)\n            // The lane's dealt round: card, scene, variant, pieces, the cut and the 貼紙設定 snapshot.\n            return stickerPuzzleFacts(currentStickerPuzzleBoard, kind: kind)")),
            ("the 試玩 lane: its own board at the 試玩's walking tier from the same bag; the discard drops it; neither holds a finish",
             playtest.contains("playtestStickerPuzzleBoard = kind.isStickerPuzzleFamily\n            ? makeStickerPuzzleBoard(seed: playtestChoiceDealSeed, kind: kind, level: level, avoidingItem: nil) : nil")
                && playtest.contains("noteStickerPuzzleDealt(playtestStickerPuzzleBoard)")
                && discard.contains("playtestStickerPuzzleBoard = nil")
                && !playtest.contains("stickerPuzzleFinishHold") && !discard.contains("stickerPuzzleFinishHold")),
            ("a reset drops the round and its held finish", reset.contains("stickerPuzzleFinishHold.drop()\n        stickerPuzzleBoard = nil")),
            ("Return stamps a held finish once, before the 邊個唔同類 release (still last)", back.contains("finishHeldStickerPuzzleRound()")
                && ordered("finishHeldGardenMazeRound()", "finishHeldStickerPuzzleRound()", in: back)
                && ordered("finishHeldStickerPuzzleRound()", "finishHeldOddOneOutReveal()", in: back)
                && count("finishHeldStickerPuzzleRound()", in: model) == 2),
            ("input reaches only the lane on screen",
             open.contains("if stickerPuzzleUsesPlaytest { return !playtestCompleted && playtestStickerPuzzleBoard != nil }")
                && open.contains("session.mode == .lock && taskRoundOpen && activeActivityKind?.isStickerPuzzleFamily == true"))
        ]
    }

    func testRouteLanesDealByStarAndTheSharedBag() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let host = try source("Sources/VisaGames/CanvasActivityHost.swift")
        let checks = laneContract(model: model, host: host)
        for (name, holds) in checks { expectTrue(holds, name) }
        let both: (String) -> [(String, Bool)] = { self.laneContract(model: $0, host: host) }
        let controls: [(String, [(String, String)])] = [
            ("one tier for every star", [("makeStickerPuzzleBoard(seed: seed, kind: kind, level: level, avoidingItem: lastDealtItem[kind])",
                                          "makeStickerPuzzleBoard(seed: seed, kind: kind, level: .l1, avoidingItem: lastDealtItem[kind])")]),
            ("the bag forgotten", [("        stickerPuzzleHistoryStore.save(stickerPuzzleHistory)\n", "")]),
            ("a deal without the bag", [("catalog: stickerSceneCatalog, history: stickerPuzzleHistory,", "catalog: stickerSceneCatalog,")]),
            ("the prompt arm gone", [("            speakStickerPuzzlePrompt(playtest: playtest)\n            return\n", "            return\n")]),
            ("the bag noted before the facts", [("        noteStickerPuzzleDealt(stickerPuzzleBoard)\n", ""),
                                                ("        let facts = dealFacts(kind: kind, seed: seed,",
                                                 "        noteStickerPuzzleDealt(stickerPuzzleBoard)\n        let facts = dealFacts(kind: kind, seed: seed,")]),
            ("the reset keeps the held finish", [("        stickerPuzzleFinishHold.drop()\n        stickerPuzzleBoard = nil\n",
                                                  "        stickerPuzzleBoard = nil\n")]),
            ("Return forgets the held finish", [("        finishHeldStickerPuzzleRound()\n", "")]),
            ("the 試玩 never shares the bag", [("        noteStickerPuzzleDealt(playtestStickerPuzzleBoard)\n", "")]),
            ("the extension moved into the maze's slice", [("\(Self.marker)\n\n", ""),
                                                           ("\(Self.mazeMarker)\n", "\(Self.mazeMarker)\n\(Self.marker)\n")])
        ]
        for (name, edits) in controls { expectRejected(name, file: model, edits: edits, contract: both) }
        expectRejected("the host routes one card elsewhere", file: host,
                       edits: [("            \(Self.threeCases)\n                stickerPuzzle\n",
                                "            case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers:\n                stickerPuzzle\n            case .stickerPuzzleChallenge:\n                EmptyView()\n")],
                       contract: { self.laneContract(model: model, host: $0) })
        print("  sticker wiring: the family's AppModel slice sits right before the maze's MARK; the host routes all three cards to StickerPuzzleBoardView; one lane-aware prompt arm; the child's deal is the card at the ticket star's tier from the shared scene bag (the 試玩 walks the tiers and shares the bag), facts first, then the bag noted and saved; reset, discard and Return; \(checks.count) checks, \(controls.count + 1) in-memory controls rejected")
    }

    // MARK: Commit and finish (drag only, practice only, held under parent controls)

    private func finishContract(_ model: String) -> [(String, Bool)] {
        let card = familyExtension(model)
        let commit = body(of: "func stickerPuzzleCommit(_ next: StickerPuzzleBoard)", in: model)
        let finish = body(of: "private func finishStickerPuzzleRound(token: String, playtest: Bool)", in: model)
        let held = body(of: "private func finishHeldStickerPuzzleRound()", in: model)
        let say = body(of: "private func stickerPuzzleSay(", in: model)
        let save = body(of: "private func saveStickerPuzzleSettings(", in: model)
        let setters = ["func setStickerPuzzleEnglishNumbers(", "func setStickerPuzzleSlotTapReadsNumber(", "func setStickerPuzzleFacetLines("]
            .map { body(of: $0, in: model) }
        return [
            ("only a board that grew from the lane's own is taken", commit.contains("guard next.isSuccessor(of: current) else {")),
            ("a peek says the sticker's number, a tapped space its own (cooled down)",
             commit.contains("for peek in next.peeks.dropFirst(current.peeks.count)")
                && commit.contains("stickerPuzzleSay(peek.isSlot ? StickerPuzzleCopy.slot(n) : StickerPuzzleCopy.pick(n), english: english(n))")),
            ("each placed number is queued (English with 英文數字), then two left / the last one",
             commit.contains("guideVoice.speakQueued(StickerPuzzleCopy.placed(n), english: english(n))")
                && commit.contains("if left == 2 || left == 1 { stickerPuzzleSay(StickerPuzzleCopy.left(left), interrupt: false) }")
                && commit.contains("let english: (Int) -> String? = { q.englishNumbers ? TapCountNumber.en($0) : nil }")),
            ("a wrong space names both numbers; the same sticker's second wrong drop says where to look",
             commit.contains("stickerPuzzleSay(StickerPuzzleCopy.wrong(shown: shown, wanted: wanted))")
                && commit.contains("if StickerPuzzleCoach.helpDue(next, piece: piece) {")
                && commit.contains("stickerPuzzleSay(StickerPuzzleCopy.hint(wanted), interrupt: false)")),
            ("the finished picture: the scene's cheer and the car's line, queued, once",
             commit.contains("guard next.isComplete, !current.isComplete else { return }")
                && ordered("guard next.isComplete, !current.isComplete else { return }",
                           "stickerPuzzleSay(StickerPuzzleCopy.done(stickerPuzzleScene(q)), interrupt: false)", in: commit)
                && commit.contains("stickerPuzzleSay(StickerPuzzleCopy.doneCar, interrupt: false)")),
            ("the stamp waits for the celebration", commit.contains(
                "DispatchQueue.main.asyncAfter(deadline: .now() + StickerPuzzleCoach.celebrationSeconds) { [weak self] in")),
            ("lines are cooled down per key", say.contains("guard StickerPuzzleCoach.maySay(line.key, lastSaid: stickerPuzzleLinesSaid, now: clock) else { return }")),
            ("the child's finish: the stamp, never assisted, held under parent controls",
             finish.contains("applyEntrySuccess(assisted: false)")
                && ordered("guard stickerPuzzleFinishHold.finishesNow(token, mode: session.mode) else {", "applyEntrySuccess(assisted: false)", in: finish)
                && held.contains("stickerPuzzleFinishHold.release(openRound: taskRoundOpen ? choiceDealSeed : nil,")),
            ("a finished 試玩 unlocks that card's stars only", finish.contains("parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())")
                && finish.contains("guard isParentPlaytest, let kind = playtestKind, kind.isStickerPuzzleFamily, playtestChoiceDealSeed == token,")
                && finish.contains("perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)")),
            ("practice only: no miss, no Think Pause, no minutes touched by a drop or a peek",
             !["handleEvaluation(", "playtestHandle(", "startThinkPause", ".incorrect", "roundAnswer(", "playtestAnswer("]
                .contains { card.contains($0) } && !commit.contains("pendingAwardMinutes")),
            ("speech is queued (recorded clips first), never the volume", !card.contains("guideVoice.speak(")
                && card.contains("guideVoice.speakQueued(") && !card.contains("NarrationVolumeStore")),
            ("貼紙設定: three switches, parent only, saved at once with their own config_change",
             setters.allSatisfy { $0.contains("guard session.mode == .parent, on != stickerPuzzleSettings.") }
                && setters[0].contains("next.englishNumbers = on") && setters[1].contains("next.tapEmptyReadsNumber = on")
                && setters[2].contains("next.retainFacetLines = on")
                && save.contains("perf.stickerPuzzleSettingChanged(what: what, value: value)")
                && save.contains("stickerPuzzleSettingsStore.save(next)"))
        ]
    }

    func testCommitAndFinishArePracticeAndHeldUnderParentControls() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let recorder = try source("Sources/VisaGames/PerformanceRecorder.swift")
        let checks = finishContract(model)
        for (name, holds) in checks { expectTrue(holds, name) }
        expectTrue(recorder.contains("func stickerPuzzleSettingChanged(what: String, value: String)"))
        expectTrue(recorder.contains("\"what\": .string(\"stickerPuzzle_\\(what)\"), \"kind\": .string(ActivityKind.stickerPuzzleBigPieces.rawValue),"))
        let controls: [(String, [(String, String)])] = [
            ("an older board taken", [("        guard next.isSuccessor(of: current) else {\n            VisaGamesLog.append(\"stickerPuzzle commit refused",
                                       "        guard true else {\n            VisaGamesLog.append(\"stickerPuzzle commit refused")]),
            ("an assisted stamp", [("            \"stickerPuzzle done — 砌好晒 item=\\(stickerPuzzleBoard?.question.itemID ?? \"\") earnedMin=\\(pendingAwardMinutes) (practice, no mastery)\")\n        applyEntrySuccess(assisted: false)",
                                    "            \"stickerPuzzle done — 砌好晒 item=\\(stickerPuzzleBoard?.question.itemID ?? \"\") earnedMin=\\(pendingAwardMinutes) (practice, no mastery)\")\n        applyEntrySuccess(assisted: true)")]),
            ("a wrong space as a miss", [("                stickerPuzzleSay(StickerPuzzleCopy.wrong(shown: shown, wanted: wanted))\n",
                                          "                stickerPuzzleSay(StickerPuzzleCopy.wrong(shown: shown, wanted: wanted))\n                handleEvaluation(.incorrect, selectionLabel: \"space\")\n")]),
            ("the hint on every wrong drop", [("                if StickerPuzzleCoach.helpDue(next, piece: piece) {", "                if true {")]),
            ("placed numbers cut each other off", [("                guideVoice.speakQueued(StickerPuzzleCopy.placed(n), english: english(n))\n",
                                                    "                guideVoice.speakQueued(StickerPuzzleCopy.placed(n), english: english(n), interrupt: true)\n")]),
            ("no hold under parent controls", [("        guard stickerPuzzleFinishHold.finishesNow(token, mode: session.mode) else {", "        guard true else {")]),
            ("a 試玩 unlocks one fixed card", [("                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())\n                parentPlaytestLogStore.save(parentPlaytestLog)\n                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }\n            }\n            VisaGamesLog.append(\"stickerPuzzle playtest",
                                                "                parentPlaytestLog = parentPlaytestLog.recording(.stickerPuzzleBigPieces, on: Date())\n                parentPlaytestLogStore.save(parentPlaytestLog)\n                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }\n            }\n            VisaGamesLog.append(\"stickerPuzzle playtest")]),
            ("貼紙設定 outside parent controls", [("guard session.mode == .parent, on != stickerPuzzleSettings.retainFacetLines else { return }",
                                               "guard on != stickerPuzzleSettings.retainFacetLines else { return }")])
        ]
        for (name, edits) in controls { expectRejected(name, file: model, edits: edits, contract: finishContract) }
        print("  sticker wiring: commits take only successors; peeks and tapped spaces say their numbers, placed numbers queue (English with 英文數字), two left / the last one, a wrong space names both numbers and its second wrong drop the hint, the cheer once; the stamp waits for the celebration, is never assisted, is held under parent controls; a 試玩 unlocks its own card; practice only; 貼紙設定's three switches are parent-only with their own config_change; \(checks.count) checks, \(controls.count) in-memory controls rejected")
    }

    // MARK: The board: drag only, the sticker book, the effects

    private func boardContract(view: String, drawing: String, renderer: String, sound: String) -> [(String, Bool)] {
        let ended = body(of: "private func dragEnded(_ value: DragGesture.Value)", in: view)
        let carried = body(of: "if let carried {", in: ended)
        let peekBranch = ended.components(separatedBy: "            } else {").dropFirst().first?.components(separatedBy: "            local = next").first ?? ""
        let slotBranch = ended.components(separatedBy: "case .slot(let piece)?:").dropFirst().first?.components(separatedBy: "case .nothing?, nil:").first ?? ""
        let changed = body(of: "private func dragChanged(_ value: DragGesture.Value)", in: view)
        let hover = body(of: "private func hover(_ phase: HoverPhase)", in: view)
        let picture = body(of: "static func boardPicture(", in: drawing)
        let overlay = body(of: "static func boardOverlay(", in: drawing)
        let tray = body(of: "static func tray(_ m: StickerPuzzleMoment", in: drawing)
        let volume = sound.components(separatedBy: "\n").filter { $0.contains("NarrationVolumeStore") }
        let play = body(of: "private func play(_ clip: String, fallback: String?)", in: sound)
        let familyFiles = view + drawing + renderer + sound
        return [
            ("drag only: a press that never moved peeks and never drops; only a carried sticker is dropped",
             carried.contains("next.drop(piece: piece, centroidAt: pose.origin, now: clock)")
                && peekBranch.contains("guard tapped, next.peek(piece: piece, now: clock) else { return }") && !peekBranch.contains("drop(")
                && count("drop(", in: ended) == 1),
            ("a tap on an empty space only says its number", slotBranch.contains("guard tapped, next.peekSlot(piece, now: clock) else { return }")
                && !slotBranch.contains("drop(")),
            ("a drag starts only past 12u, rides the pen about its grip, clamped out of the parent corner",
             changed.contains("start.distance(to: point) > StickerPuzzleLayout.dragThreshold")
                && changed.contains("StickerDragMath.pickUp(press: start, fit: fit, piece: board.question.localPolygon(piece))")
                && changed.contains("held?.pen = StickerPuzzleLayout.clampedPen(point)") && drawing.contains("StickerDragMath.pose(pen: pen")),
            ("a hovering pen only lifts a tray sticker (never places, peeks or commits)",
             view.contains(".onContinuousHover(coordinateSpace: .local) { phase in hover(phase) }")
                && hover.contains("StickerTrayLayout.cell(at: stagePoint(location), card: board.question.card)")
                && !["onCommit", "drop(", "peek("].contains { hover.contains($0) }),
            ("the view runs a local copy the model takes over", view.contains("if let local, local.isSuccessor(of: view.board) { return local }")
                && count("view.onCommit(next)", in: view) == 2),
            ("a sticker flying home cannot be taken mid-air", view.contains("return isAway(piece, at: clock) ? .nothing : .tray(piece: piece, cell: cell)")
                && view.contains("board.inFlight(piece, now: clock)")),
            ("only the board and the tray take a touch", view.contains(".contentShape(StickerPuzzleTouchShape())")
                && view.contains("for area in StickerPuzzleLayout.touchAreas {")),
            ("the round's line when the board appears, again after a quiet 20 s", view.contains(".onAppear(perform: onSpeak)")
                && view.contains("StickerPuzzleCoach.repromptDue(board, roundStart: view.roundStart, lastReprompt: lastPromptAt, now: view.now)")),
            ("the sticker book: the card's watermark, every placed piece through one path",
             picture.contains("watermark.opacity = question.watermarkOpacity") && picture.contains("placed.addPath(boardPath(question.slotPolygon(piece)))")
                && picture.contains("full.clip(to: placed)")),
            ("the held sticker's own space glows; numbers sit on the empty spaces; faint facet lines on the finished picture",
             overlay.contains("StickerPuzzleLayout.previews(centroid: pose.origin, piece: held.piece, question: question)")
                && overlay.contains("where !settled.contains(piece)") && overlay.contains("let facets = finish?.facetLineOpacity ?? 0")),
            ("a sticker in the air is clipped out of the parent corner", drawing.contains("        air.clip(to: openStage)\n        flights(m, in: &air)\n        if let held = m.held { lifted(held, m, in: &air) }")
                && drawing.contains("open.addLine(to: CGPoint(x: corner.x, y: corner.y))")),
            ("six stickers in view with their red badges, the rest in the waiting stack",
             tray.contains("for (cell, occupant) in board.tray.cells.enumerated() {")
                && tray.contains("if question.card.usesWaitingStack { waitingStack(board.tray.queue.count, in: &g) }")
                && drawing.contains("numberBadge(question.numbers[piece], at: centre")),
            ("a missing picture is logged and drawn in pastel; the scenes load once with the built-in fallback",
             renderer.contains("stickerPuzzle image missing — ") && renderer.contains("StickerPuzzleDrawing.pastel(question.numbers[piece])")
                && renderer.contains("static let catalog = StickerSceneCatalog.loadBundledOrFallback(log: { VisaGamesLog.append($0) })")
                && renderer.contains("subdirectory: \"StickerPuzzle\"")),
            ("effects at 0.8 × the narration level read at every play; copies of named sounds; no wrong-answer sound",
             volume.count == 1 && volume[0].contains("private static var volume: Float { NarrationVolumeStore().load() * shareOfNarration }")
                && sound.contains("static let shareOfNarration: Float = 0.8") && play.contains("let level = Self.volume")
                && play.contains("NSSound(named: NSSound.Name(fallback))?.copy() as? NSSound")
                && sound.contains("func wobble() { play(\"sfx-wobble\", fallback: nil) }") && !sound.contains("Tink")),
            // Slice 3 (design §5.6, §5.8): the finished picture comes alive with the coach's shapes of time.
            ("the finished subject squash-hops without a plate and drives over one; it moves under the lines, which move with it",
             drawing.contains("let motion: StickerSubjectMotion = m.kit.plate != nil ? .drive(scene.celebration.driveOff) : .squashHop")
                && drawing.contains("StickerPuzzleCoach.subjectPose(finish, motion: motion, height: bounds.height, reduceMotion: m.reduceMotion)")
                && drawing.contains("        subject(m, in: &g)\n        boardOverlay(m, in: &g)\n")
                && overlay.contains("if let move = subjectMove(m) { drawn.concatenate(move.transform) }")
                && drawing.contains("page.fill(outline, with: .color(cream))")),
            ("two headlight pulses, petals or little stars and 椰子糖's hop into the tray, every shape of time from the coach",
             drawing.contains("StickerPuzzleCoach.headlightGlow(finish, reduceMotion: m.reduceMotion)")
                && drawing.contains("StickerPuzzleCoach.particles(finish, safeBox: scene.safeBox, lighting: m.lighting,")
                && drawing.contains("StickerPuzzleCoach.mascotPose(finish, reduceMotion: m.reduceMotion)")),
            ("the horn only for a scene that honks and only with a clip (0.7 and 1.0 s)",
             view.contains("let horn = StickerPuzzleScenes.scene(for: after.question)?.celebration.horn ?? false")
                && view.contains("StickerPuzzleSound.shared.celebrate(horn: horn)")
                && sound.contains("for delay in StickerPuzzleCoach.hornDelays(sceneHorn: horn, clipShips: Self.clipURL(\"sfx-horn\") != nil) {")
                && !sound.contains("[0.1, 0.4]")),
            ("the plate is the variant's own; a missing one is logged and the subject hops instead; the subject is cut once finished",
             renderer.contains("guard let name = StickerPuzzleScenes.variant(for: question)?.plate else { return nil }")
                && renderer.contains("missing: \"the finished picture hops instead of driving\"")
                && renderer.contains("cutOut(question.partition.silhouette, about: StickerPoint(x: 0, y: 0)")
                && view.contains("StickerPuzzleArt.kit(for: board.question, pixelsPerUnit: pixelsPerUnit, finished: board.isComplete)")),
            ("no new escape path: no text field, web view, link, menu or app launch",
             !["TextField", "WKWebView", "Link(", "NSWorkspace.shared.open", "openURL", "contextMenu", "NSMenu"].contains { familyFiles.contains($0) }),
            ("speech stays in the model", !familyFiles.contains("guideVoice") && !familyFiles.contains("SystemSpeechPrompt")
                && !familyFiles.contains("speakQueued"))
        ]
    }

    func testBoardIsDragOnlyAndDrawsTheStickerBook() throws {
        let view = try source("Sources/VisaGames/StickerPuzzleBoardView.swift")
        let drawing = try source("Sources/VisaGames/StickerPuzzleDrawing.swift")
        let renderer = try source("Sources/VisaGames/StickerPuzzleRenderer.swift")
        let sound = try source("Sources/VisaGames/StickerPuzzleSound.swift")
        let checks = boardContract(view: view, drawing: drawing, renderer: renderer, sound: sound)
        for (name, holds) in checks { expectTrue(holds, name) }
        let viewControls: [(String, [(String, String)])] = [
            ("tap to place", [("                guard tapped, next.peek(piece: piece, now: clock) else { return }",
                               "                _ = next.drop(piece: piece, centroidAt: board.question.slotCentroid(piece), now: clock)")]),
            ("hover places the sticker", [("        if hoverCell != cell { hoverCell = cell }\n",
                                           "        if hoverCell != cell { hoverCell = cell }\n        if let cell, let piece = board.tray.cells[cell] { var next = board; _ = next.peek(piece: piece, now: 0); view.onCommit(next) }\n")]),
            ("touches in the header and the parent corner", [(".contentShape(StickerPuzzleTouchShape())", ".contentShape(Rectangle())")]),
            ("an older local copy drawn", [("        if let local, local.isSuccessor(of: view.board) { return local }", "        if let local { return local }")]),
            ("a sticker taken mid-air", [("return isAway(piece, at: clock) ? .nothing : .tray(piece: piece, cell: cell)",
                                          "return .tray(piece: piece, cell: cell)")]),
            ("a text field", [("            touchLayer\n", "            touchLayer\n            TextField(\"\", text: .constant(\"\"))\n")]),
            ("the horn on every scene", [("let horn = StickerPuzzleScenes.scene(for: after.question)?.celebration.horn ?? false",
                                          "let horn = true")])
        ]
        for (name, edits) in viewControls {
            expectRejected(name, file: view, edits: edits,
                           contract: { self.boardContract(view: $0, drawing: drawing, renderer: renderer, sound: sound) })
        }
        let drawingControls: [(String, [(String, String)])] = [
            ("the watermark at full strength", [("watermark.opacity = question.watermarkOpacity", "watermark.opacity = 1")]),
            ("placed pieces one by one (seams)", [("        full.clip(to: placed)\n", "")]),
            ("no facet lines on the finished picture", [("let facets = finish?.facetLineOpacity ?? 0", "let facets = 0.0")]),
            ("no waiting stack", [("if question.card.usesWaitingStack { waitingStack(board.tray.queue.count, in: &g) }", "")]),
            ("a held sticker drawn over the parent corner", [("        if let held = m.held { lifted(held, m, in: &air) }\n",
                                                              "        if let held = m.held { lifted(held, m, in: &g) }\n")]),
            ("a drive without a plate", [("m.kit.plate != nil ? .drive(scene.celebration.driveOff) : .squashHop",
                                          ".drive(scene.celebration.driveOff)")]),
            ("facet lines left behind while the subject moves", [("if let move = subjectMove(m) { drawn.concatenate(move.transform) }", "")])
        ]
        for (name, edits) in drawingControls {
            expectRejected(name, file: drawing, edits: edits,
                           contract: { self.boardContract(view: view, drawing: $0, renderer: renderer, sound: sound) })
        }
        let soundControls: [(String, [(String, String)])] = [
            ("effects at full volume", [("private static var volume: Float { NarrationVolumeStore().load() * shareOfNarration }",
                                         "private static var volume: Float { 1 }")]),
            ("the level read once", [("private static var volume: Float { NarrationVolumeStore().load() * shareOfNarration }",
                                      "private static let volume: Float = NarrationVolumeStore().load() * shareOfNarration")]),
            ("the shared named sound turned down", [("NSSound(named: NSSound.Name(fallback))?.copy() as? NSSound", "NSSound(named: NSSound.Name(fallback))")]),
            ("the wrong-answer sound on a wrong space", [("func wobble() { play(\"sfx-wobble\", fallback: nil) }", "func wobble() { play(\"sfx-wobble\", fallback: \"Tink\") }")]),
            ("a horn without a clip", [("clipShips: Self.clipURL(\"sfx-horn\") != nil", "clipShips: true")])
        ]
        for (name, edits) in soundControls {
            expectRejected(name, file: sound, edits: edits,
                           contract: { self.boardContract(view: view, drawing: drawing, renderer: renderer, sound: $0) })
        }
        expectRejected("a missing picture never logged", file: renderer,
                       edits: [("stickerPuzzle image missing — ", "stickerPuzzle image — ")],
                       contract: { self.boardContract(view: view, drawing: drawing, renderer: $0, sound: sound) })
        expectRejected("a missing plate never logged", file: renderer,
                       edits: [("missing: \"the finished picture hops instead of driving\"", "missing: \"\"")],
                       contract: { self.boardContract(view: view, drawing: drawing, renderer: $0, sound: sound) })
        let rejected = viewControls.count + drawingControls.count + soundControls.count + 2
        print("  sticker wiring: drag only (a press that never moved peeks, a tapped space says its number, only a carried sticker drops, hover only lifts), grip under the pen, the pen and any sticker in the air kept out of the parent corner, a local copy committed at once, nothing taken mid-air; watermark, one path for the placed pieces, numbers on empty spaces, faint facet lines, six stickers with badges and the waiting stack, pastel without a picture; the finished subject squash-hops (drives only over a plate) with its lines, headlights pulse, petals or stars, 椰子糖 hops in, all from the coach; the horn only for a honking scene with a clip; effects at 0.8 × the narration level, read at every play; no escape path; speech stays in the model; \(checks.count) checks, \(rejected) in-memory controls rejected")
    }

    // MARK: Three parent cards, 貼紙設定, the bundle

    private func parentContract(card: String, panel: String, settings: String, bundle: String) -> [(String, Bool)] {
        let art = body(of: "    private var art: some View {", in: card)
        let icon = body(of: "struct StickerPuzzleIconView: View {", in: panel)
        let iconBody = body(of: "    var body: some View {", in: icon)
        let panelView = body(of: "struct ParentStickerPuzzleSettingsView: View {", in: panel)
        return [
            ("each card's well draws its own reference board", art.contains("} else if let card = kind.stickerPuzzleCard {")
                && art.contains("StickerPuzzleIconView(card: card)")
                && ordered("GardenMazeIconView(submode: submode)", "StickerPuzzleIconView(card: card)", in: art)),
            ("the well art is the card's reference round drawn with the board's pieces",
             iconBody.contains("StickerPuzzleArt.reference(card)") && iconBody.contains("StickerPuzzleDrawing.icon(question,")),
            ("the icon has no size of its own (it cannot stretch or squeeze the 16:9 well)",
             iconBody.contains("Canvas {") && !iconBody.contains(".frame(") && !iconBody.contains("aspectRatio")),
            ("each card suggests its own star", card.contains("Text(StickerPuzzleCopy.recommendedStar(card))")),
            ("貼紙設定 sits after 迷宮設定, before the letters", ordered("ParentGardenMazeSettingsView(", "ParentStickerPuzzleSettingsView(", in: settings)
                && ordered("ParentStickerPuzzleSettingsView(", "ParentTapLetterSettingsView(", in: settings)),
            ("the panel holds the family's three switches; the cards are switched on their own stars",
             settings.contains("ParentStickerPuzzleSettingsView(\n                    settings: model.stickerPuzzleSettings,\n                    onEnglish: { model.setStickerPuzzleEnglishNumbers($0) },\n                    onSlotTap: { model.setStickerPuzzleSlotTapReadsNumber($0) },\n                    onFacetLines: { model.setStickerPuzzleFacetLines($0) }\n                )")
                && panelView.contains("StickerPuzzleCopy.cardsNote") && panelView.contains("StickerPuzzleCopy.ladder(card, level)")
                && panelView.contains("on: settings.englishNumbers") && panelView.contains("on: settings.tapEmptyReadsNumber")
                && panelView.contains("on: settings.retainFacetLines") && !panelView.contains("onPlaytest")),
            ("no open-ended height in the panel", !panel.contains("minHeight: 1") && !panel.contains("maxHeight: .infinity")
                && !panel.contains("GeometryReader")),
            ("the bundle copies the outline file (required) and the pictures",
             bundle.contains("mkdir -p \"$bundle/Contents/Resources/StickerPuzzle\"")
                && bundle.contains("cp Resources/StickerPuzzle/scenes.json \"$bundle/Contents/Resources/StickerPuzzle/scenes.json\"\n")
                && bundle.contains("cp Resources/StickerPuzzle/*.jpg \"$bundle/Contents/Resources/StickerPuzzle/\""))
        ]
    }

    func testThreeParentCardsWellsSettingsPanelAndBundle() throws {
        let card = try source("Sources/VisaGames/ParentGameCard.swift")
        let panel = try source("Sources/VisaGames/ParentStickerPuzzleSettingsView.swift")
        let settings = try source("Sources/VisaGames/ParentSettingsView.swift")
        let bundle = try source("scripts/bundle.sh")
        let checks = parentContract(card: card, panel: panel, settings: settings, bundle: bundle)
        for (name, holds) in checks { expectTrue(holds, name) }
        // The grid lists every playable kind as its own card (so the three sticker cards each get a card, stars and 試玩).
        expectTrue(settings.contains("items: ActivityCatalog.playableKinds,")
                   && settings.contains("onToggleStar: { model.toggleMissionStar(kind: kind, star: $0) }")
                   && settings.contains("onPlaytest: { model.startPlaytest(kind: kind) }"))
        let panelControls: [(String, [(String, String)])] = [
            ("the icon sized by itself", [("        .accessibilityHidden(true)\n    }\n}\n", "        .frame(height: 120)\n        .accessibilityHidden(true)\n    }\n}\n")]),
            ("the facet lines switch gone", [("            toggleRow(title: StickerPuzzleCopy.facetLinesTitle, detail: StickerPuzzleCopy.facetLinesEnglish,\n                      on: settings.retainFacetLines, action: onFacetLines)\n", "")])
        ]
        for (name, edits) in panelControls {
            expectRejected(name, file: panel, edits: edits, contract: { self.parentContract(card: card, panel: $0, settings: settings, bundle: bundle) })
        }
        expectRejected("one well art for every card", file: card,
                       edits: [("            StickerPuzzleIconView(card: card)\n", "            StickerPuzzleIconView()\n")],
                       contract: { self.parentContract(card: $0, panel: panel, settings: settings, bundle: bundle) })
        expectRejected("a missing outline file tolerated", file: bundle,
                       edits: [("cp Resources/StickerPuzzle/scenes.json \"$bundle/Contents/Resources/StickerPuzzle/scenes.json\"\n",
                                "cp Resources/StickerPuzzle/scenes.json \"$bundle/Contents/Resources/StickerPuzzle/scenes.json\" 2>/dev/null || true\n")],
                       contract: { self.parentContract(card: card, panel: panel, settings: settings, bundle: $0) })
        // Every family file the app target adds, and its AppModel slice, hold no Simplified-only character.
        let simplified = try simplifiedOnly()
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        var texts: [(String, String)] = [("AppModel 椰子糖貼紙拼圖", familyExtension(model))]
        for name in ["StickerPuzzleBoardView", "StickerPuzzleRenderer", "StickerPuzzleDrawing", "StickerPuzzleSound",
                     "ParentStickerPuzzleSettingsView"] {
            texts.append((name, try source("Sources/VisaGames/\(name).swift")))
        }
        for (name, text) in texts {
            expectFalse(text.isEmpty, name)
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(name): Simplified \(String(found))")
        }
        let rejected = panelControls.count + 2
        print("  sticker wiring: three parent cards, each with its own 16:9 well art (the card's reference board, two stickers placed and two in the tray; no size of its own) and its own suggested star; 貼紙設定 after 迷宮設定 holds 英文數字, the empty-space tap and the facet lines; the bundle copies Resources/StickerPuzzle and fails without scenes.json; \(texts.count) family texts Traditional only; \(checks.count) checks, \(rejected) in-memory controls rejected")
    }
}
