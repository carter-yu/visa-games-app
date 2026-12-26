import Foundation
import VisaCore

/// 貓貓天平 (0.43.0; 確認 0.43.1): the app wiring, pinned by source guards because SwiftUI / AppKit are not built on this
/// box (the 畫直線・四方 and 分類 precedent). Source text only, not runtime: no AppModel runs here. The route and both
/// lanes; 確認, the only judge (Carter, 2026-12-06): a wrong count is one miss through the lane's existing wrong-answer
/// handler, a right one is recorded and the existing finish follows (`applyEntrySuccess(assisted: false)` after the
/// beam is still, held under parent controls); 天平設定, the board view's header / fulcrum / touch area / 確認 / Think
/// Pause card, the parent panel and card, the bundled stickers and the version.
final class CatBalanceWiringTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    private func source(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// The declaration that starts with `signature`, up to its matching brace.
    private func body(of signature: String, in text: String) -> String {
        guard let start = text.range(of: signature) else { return "" }
        var depth = 0
        var seenBrace = false
        var index = start.lowerBound
        while index < text.endIndex {
            let character = text[index]
            if character == "{" { depth += 1; seenBrace = true }
            if character == "}" {
                depth -= 1
                if seenBrace, depth == 0 { return String(text[start.lowerBound...index]) }
            }
            index = text.index(after: index)
        }
        return ""
    }

    private func count(_ needle: String, in text: String) -> Int { text.components(separatedBy: needle).count - 1 }

    private func ordered(_ first: String, _ second: String, in text: String) -> Bool {
        guard let a = text.range(of: first), let b = text.range(of: second) else { return false }
        return a.lowerBound < b.lowerBound
    }

    static let marker = "// MARK: - 貓貓天平 / Cat Balance (0.43.0 / 93; CAT-BALANCE-DESIGN, DECISIONS-20261203)"

    /// The family's AppModel extension: from its MARK to the next feature MARK.
    private func familyExtension(_ model: String) -> String {
        let start = model.components(separatedBy: Self.marker).dropFirst().first ?? ""
        return start.components(separatedBy: "// MARK: - 畫直線・四方").first ?? ""
    }

    private static let family = "case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,"

    // MARK: Route, lanes, deal, prompt

    func testRouteLanesDealAndPrompt() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let host = try source("Sources/VisaGames/CanvasActivityHost.swift")
        let card = familyExtension(model)
        expectTrue(card.count > 8_000, "the family's extension is where its MARK says")
        expectEqual(count(Self.marker, in: model), 1)
        // One grouped arm routes the six cards to their own board (CanvasActivityHost) and their own prompt.
        expectTrue(host.contains(Self.family + "\n                 .catBalanceAddEnglish:\n                catBalance"))
        let route = body(of: "private var catBalance: some View {", in: host)
        for needle in ["CatBalanceBoardView(", "if let board = model.currentCatBalanceBoard {", "onSpeak: { speakPrompt() }",
                       "onTap: { model.catBalanceTap(at: $0) }", "onEndDrag: { model.catBalanceEndDrag(at: $0) }",
                       "locked: justCompleted || board.isComplete || !model.catBalanceInputOpen",
                       "thinkPauseRemaining: thinkRemaining", "fuelBefore: model.catBalanceFuelBefore",
                       "onConfirm: { model.catBalanceConfirm() }"] {
            expectTrue(route.contains(needle), needle)
        }
        let dispatch = body(of: "private func dispatchSpokenPrompt(", in: model)
        expectTrue(dispatch.contains(Self.family + "\n             .catBalanceAddEnglish:"))
        expectEqual(count("speakCatBalancePrompt(", in: dispatch), 1)
        expectTrue(dispatch.contains("speakCatBalancePrompt(playtest: playtest)\n            return"))
        // The prompt reads the lane it is given, never the live lane rule; it speaks the board's own intro.
        let prompt = body(of: "func speakCatBalancePrompt(playtest: Bool)", in: model)
        expectTrue(prompt.contains("guard let board = playtest ? playtestCatBalanceBoard : catBalanceBoard else { return }"))
        expectTrue(prompt.contains("CatBalanceLines(kind: board.question.kind).intro(board.question)"))
        expectFalse(prompt.contains("catBalanceUsesPlaytest") || prompt.contains("isParentPlaytest"))
        expectEqual(count("speakCatBalancePrompt(", in: model), 3, "declared once, dispatched once, said once for an empty 確認")
        // The child's deal: from 天平設定 and the family's last 3 targets, its facts, then the target remembered.
        let select = body(of: "func selectDifficulty(stars: Int)", in: model)
        expectTrue(select.contains("catBalanceBoard = kind.isCatBalanceFamily ? makeCatBalanceBoard(\n            seed: seed, kind: kind, avoidingItem: lastDealtItem[kind]) : nil"))
        expectTrue(ordered("orientedLine: orientedLineBoard, catBalance: catBalanceBoard)", "noteCatBalanceDealt(catBalanceBoard)",
                           in: select), "facts written before the target is remembered")
        let make = body(of: "private func makeCatBalanceBoard(", in: model)
        expectTrue(make.contains("CatBalanceGenerator.make(seed: seed, kind: kind, settings: catBalanceSettings,"))
        expectTrue(make.contains("recentTargets: catBalanceRecentTargets, avoidingItem: avoidingItem)"))
        expectTrue(make.contains("reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion"))
        expectTrue(body(of: "private func dealFacts(", in: model).contains(
            "PerfChoiceCatalog.facts(catBalance: catBalance?.question ?? CatBalanceGenerator.reference(kind: kind),"))
        // The 試玩 lane: its own board and deal; it never holds; the discard drops it.
        let playtest = body(of: "func startPlaytest(kind: ActivityKind)", in: model)
        expectTrue(playtest.contains("playtestCatBalanceBoard = kind.isCatBalanceFamily\n            ? makeCatBalanceBoard(seed: playtestChoiceDealSeed, kind: kind, avoidingItem: nil) : nil"))
        expectTrue(playtest.contains("catBalance: playtestCatBalanceBoard)"))
        let discard = body(of: "private func discardPlaytestCover(reason: String)", in: model)
        expectTrue(discard.contains("playtestCatBalanceBoard = nil"))
        for text in [playtest, discard] { expectFalse(text.contains("catBalanceFinishHold")) }
        // Input reaches only the lane on screen; the board on screen is the lane's; each lane's Think Pause closes it.
        let open = body(of: "var catBalanceInputOpen: Bool {", in: model)
        expectTrue(open.contains("if catBalanceUsesPlaytest { return !playtestChoicesLocked && playtestCatBalanceBoard != nil }"))
        expectTrue(open.contains("return session.mode == .lock && taskRoundOpen && activeActivityKind?.isCatBalanceFamily == true"))
        expectTrue(open.contains("&& !activityJustCompleted && !choicesLocked && catBalanceBoard != nil"), "closed by the Think Pause")
        expectTrue(model.contains("var playtestChoicesLocked: Bool { playtestThinkEndsAt != nil || playtestCompleted }"))
        expectTrue(model.contains("private var catBalanceUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isCatBalanceFamily == true }"))
        // The clock: the half-second tick and one scheduled check at the board's next due time, dropped by a new round.
        expectTrue(body(of: "func tick(", in: model).contains("catBalanceTick(now: current.timeIntervalSinceReferenceDate)"))
        let schedule = body(of: "private func scheduleCatBalanceCheck()", in: model)
        expectTrue(schedule.contains("guard let self, self.catBalanceCheckGeneration == generation else { return }"))
        expectTrue(body(of: "private func resetTaskRound()", in: model).contains("catBalanceCheckGeneration += 1"))
        print("  cat balance wiring: one grouped route and prompt arm, lane by parameter; deal from 天平設定 + last 3, facts first; 試玩 its own board, never held; input closed by either lane's Think Pause; one clock")
    }

    // MARK: The held finish after a right 確認 (A+ style, with in-memory negative controls)

    func testFinishHeldOnceAfterARightConfirm() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let card = familyExtension(model)
        // The 2026-10-02 pack is never run here by hand: only a wrong 確認 reaches it, through the lane's own handler
        // (`testConfirmJudgesAndAWrongCountIsOneMiss`), which halves the fuel, pauses and sends an empty tank home.
        for forbidden in ["beginThinkPause(", "beginPlaytestThinkPause(", "WrongAnswerPolicy", "roundHint(", "playtestHint(",
                          "pendingAwardMinutes =", "playtestPendingMinutes =", "entryMissCount", "playtestMissCount",
                          "thinkPause", "applyEntrySuccess(assisted: true)", "entryHintUsed =", "playtestHintUsed =",
                          "dispatchSpokenPrompt("] {
            expectFalse(card.contains(forbidden), forbidden)
        }
        expectEqual(count("applyEntrySuccess(assisted: false)", in: card), 1)
        let finish = body(of: "private func finishCatBalanceRound(", in: model)
        let advance = body(of: "private func catBalanceAdvance()", in: model)
        let back = body(of: "func returnToChild(", in: model)
        for (name, holds) in finishContract(finish) + scheduleContract(advance) + releaseContract(back, model: model) {
            expectTrue(holds, name)
        }
        let controls: [(String, String, [(String, String)], (String) -> [(String, Bool)])] = [
            ("stamp before the hold", finish,
             [("guard catBalanceFinishHold.finishesNow(token, mode: session.mode) else {",
               "applyEntrySuccess(assisted: false)\n        guard catBalanceFinishHold.finishesNow(token, mode: session.mode) else {")],
             finishContract),
            ("child guard without its deal", finish, [(" choiceDealSeed == token, !activityJustCompleted,", " !activityJustCompleted,")],
             finishContract),
            ("child guard without its complete board", finish,
             [("catBalanceBoard?.isComplete == true else { return }", "catBalanceBoard != nil else { return }")], finishContract),
            ("a 試玩 records another card", finish,
             [("parentPlaytestLog.recording(kind, on: Date())", "parentPlaytestLog.recording(.catBalanceCats, on: Date())")],
             finishContract),
            ("a 試玩 holds", finish,
             [("perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)",
               "_ = catBalanceFinishHold.finishesNow(token, mode: session.mode)\n            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)")],
             finishContract),
            ("fixed 2.5 s", advance, [(".now() + finishDelay)", ".now() + 2.5)")], scheduleContract),
            ("token read when it fires", advance,
             [("self?.finishCatBalanceRound(token: token, playtest: playtest)",
               "self?.finishCatBalanceRound(token: self?.choiceDealSeed ?? token, playtest: playtest)")], scheduleContract),
            ("lane read when it fires", advance,
             [("self?.finishCatBalanceRound(token: token, playtest: playtest)",
               "self?.finishCatBalanceRound(token: token, playtest: self?.isParentPlaytest == true)")], scheduleContract),
            ("strong self", advance, [("{ [weak self] in", "{"), ("self?.finishCatBalanceRound(", "self.finishCatBalanceRound(")],
             scheduleContract),
            ("released before leaveParent", back,
             [("        finishHeldCatBalanceRound()\n", ""),
              ("update { $0.leaveParent(now: Date()) }", "finishHeldCatBalanceRound()\n        update { $0.leaveParent(now: Date()) }")],
             { self.releaseContract($0, model: model) })]
        for (name, text, edits, contract) in controls {
            var copy = text
            for (anchor, replacement) in edits {
                expectEqual(count(anchor, in: copy), 1, "\(name): its anchor occurs once")
                copy = copy.replacingOccurrences(of: anchor, with: replacement)
            }
            expectFalse(copy == text || contract(copy).allSatisfy { $0.1 }, "\(name): the contract rejects the edit")
        }
        print("  cat balance wiring: the existing finish after a right 確認 (stamp after the done line, unassisted), held under parent controls, once on Return; never the pack by hand; \(controls.count) in-memory controls rejected")
    }

    // MARK: 確認 (Carter, 2026-12-06): the only judge; a wrong count is one miss under the existing policy

    func testConfirmJudgesAndAWrongCountIsOneMiss() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let card = familyExtension(model)
        let confirm = body(of: "func catBalanceConfirm() {", in: model)
        expectTrue(card.contains(confirm) && confirm.count > 1_000, "the handler is the family's")
        for (name, holds) in confirmContract(confirm, card: card) { expectTrue(holds, name) }
        // Taps, drags and the clock never judge: the board's confirm is called from this handler only.
        expectEqual(count("$0.confirm(now:", in: model), 1)
        let wrongCall = "handleEvaluation(.incorrect, selectionLabel: CatBalanceFacts.confirmChoice)"
        let controls: [(String, [(String, String)])] = [
            ("a wrong count passes", [(wrongCall, "handleEvaluation(.correct(assisted: false), selectionLabel: CatBalanceFacts.confirmChoice)")]),
            ("a 試玩's miss charged to the child", [("playtestHandle(.incorrect, selectionLabel: CatBalanceFacts.confirmChoice)", wrongCall)]),
            ("a right count stamps at once", [("            pendingAnswerRecord = nil\n            VisaGamesLog.append(\n                \"catBalance 確認 — 啱",
                                               "            pendingAnswerRecord = nil\n            applyEntrySuccess(assisted: false)\n            VisaGamesLog.append(\n                \"catBalance 確認 — 啱")]),
            ("a right count not recorded as right", [("perf.roundAnswer(choice: CatBalanceFacts.confirmChoice, correct: true,",
                                                      "perf.roundAnswer(choice: CatBalanceFacts.confirmChoice, correct: false,")]),
            ("the fuel read after the miss", [("            catBalanceFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes\n", ""),
                                              ("                \(wrongCall)\n            }\n",
                                               "                \(wrongCall)\n            }\n            catBalanceFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes\n")]),
            ("the lane read again", [("            if playtest {\n                playtestHandle(", "            if catBalanceUsesPlaytest {\n                playtestHandle(")]),
            ("the record left behind", [("                \(wrongCall)\n            }\n            pendingAnswerRecord = nil\n",
                                         "                \(wrongCall)\n            }\n")]),
            ("an empty pan is a miss", [("            speakCatBalancePrompt(playtest: playtest)\n",
                                         "            speakCatBalancePrompt(playtest: playtest)\n            \(wrongCall)\n")]),
            ("judged with input closed", [("changeCatBalanceBoard({ $0.confirm(now: clock) })",
                                           "changeCatBalanceBoard(force: true, { $0.confirm(now: clock) })")]),
            ("its own fuel cut", [("            catBalanceFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes\n",
                                   "            catBalanceFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes\n            pendingAwardMinutes = WrongAnswerPolicy.halvedPendingMinutes(pendingAwardMinutes)\n")]),
        ]
        for (name, edits) in controls {
            var copy = confirm
            for (anchor, replacement) in edits {
                expectEqual(count(anchor, in: copy), 1, "\(name): its anchor occurs once")
                copy = copy.replacingOccurrences(of: anchor, with: replacement)
            }
            let editedCard = card.replacingOccurrences(of: confirm, with: copy)
            expectFalse(copy == confirm || confirmContract(copy, card: editedCard).allSatisfy { $0.1 },
                        "\(name): the contract rejects the edit")
        }
        print("  cat balance wiring: 確認 is the only judge — right: answer recorded, the finish left to `.completed`; wrong: one miss through the lane's own handler (fuel before kept for the card); empty: the opening line, never a miss; \(controls.count) in-memory controls rejected")
    }

    /// The 確認 handler: the lane once, the board judges while input is open; right is recorded and left to the
    /// finish; wrong goes to the lane's own wrong-answer handler (fuel, Think Pause, depot); nothing else is a miss.
    private func confirmContract(_ confirm: String, card: String) -> [(String, Bool)] {
        let arms = confirm.components(separatedBy: "\n        case .")
        func arm(_ head: String) -> String { arms.first { $0.hasPrefix(head) } ?? "" }
        let right = arm("right("), wrong = arm("wrong("), empty = arm("empty:"), rest = arm("moving, .locked:")
        let handlers = "            if playtest {\n                playtestHandle(.incorrect, selectionLabel: CatBalanceFacts.confirmChoice)\n"
            + "            } else {\n                handleEvaluation(.incorrect, selectionLabel: CatBalanceFacts.confirmChoice)\n            }\n"
        let record = "pendingAnswerRecord = board.confirmRecord(count: count)"
        let fuel = "catBalanceFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes"
        return [("the lane taken once, before the board judges",
                 confirm.contains("let playtest = catBalanceUsesPlaytest") && count("catBalanceUsesPlaytest", in: confirm) == 1
                    && ordered("let playtest = catBalanceUsesPlaytest", "$0.confirm(now: clock)", in: confirm)),
                ("judged by the board, only while input is open",
                 confirm.contains("guard let outcome = changeCatBalanceBoard({ $0.confirm(now: clock) }),")
                    && !confirm.contains("force:")),
                ("four arms: right, wrong, empty, moving / locked", arms.count == 5 && ![right, wrong, empty, rest].contains("")),
                ("right: recorded as a right answer in its lane, then left to the finish",
                 right.contains("perf.roundAnswer(choice: CatBalanceFacts.confirmChoice, correct: true,")
                    && right.contains("perf.playtestAnswer(choice: CatBalanceFacts.confirmChoice, correct: true,")
                    && ["applyEntrySuccess(", "finishCatBalanceRound(", "handleEvaluation(", "playtestHandle(", "Dispatch"]
                        .allSatisfy { !right.contains($0) }),
                ("wrong: the lane's own wrong-answer handler, one miss", wrong.contains(handlers)),
                ("wrong: the fuel before the miss kept for the Think Pause card", ordered(fuel, handlers, in: wrong)),
                ("judged arms: the answer record set first and cleared last",
                 [right, wrong].allSatisfy { ordered(record, "perf.", in: $0) || ordered(record, handlers, in: $0) }
                    && ordered(record, fuel, in: wrong)
                    && wrong.components(separatedBy: handlers).last?.contains("pendingAnswerRecord = nil") == true
                    && (right.components(separatedBy: "record: pendingAnswerRecord)").last ?? "").contains("pendingAnswerRecord = nil")),
                ("empty: the opening line again, never a miss",
                 empty.contains("speakCatBalancePrompt(playtest: playtest)")
                    && [empty, rest].allSatisfy { arm in
                        ["handleEvaluation(", "playtestHandle(", "Answer(", "pendingAnswerRecord"].allSatisfy { !arm.contains($0) } }),
                ("the family: one handler call per lane, both in 確認; one right answer per lane; no .correct(",
                 count("handleEvaluation(", in: card) == 1 && count("playtestHandle(", in: card) == 1
                    && count("roundAnswer(", in: card) == 1 && count("playtestAnswer(", in: card) == 1
                    && !card.contains(".correct(") && !card.contains("WrongAnswerPolicy") && !card.contains("pendingAwardMinutes =")
                    && count("applyEntrySuccess(assisted: false)", in: card) == 1)]
    }

    /// The child's branch: its own guard, then the hold, then the stamp; the 試玩 branch records this card and never holds.
    private func finishContract(_ finish: String) -> [(String, Bool)] {
        let playtest = body(of: "if playtest {", in: finish)
        let child = finish.components(separatedBy: playtest).dropFirst().first ?? ""
        let guardLine = "guard taskRoundOpen, activeActivityKind?.isCatBalanceFamily == true, choiceDealSeed == token, !activityJustCompleted,\n              catBalanceBoard?.isComplete == true else { return }"
        let hold = "guard catBalanceFinishHold.finishesNow(token, mode: session.mode) else {"
        return [("the 試玩 branch records its own card", playtest.contains("parentPlaytestLog.recording(kind, on: Date())")),
                ("the 試玩 branch checks its lane, deal and board",
                 playtest.contains("guard isParentPlaytest, let kind = playtestKind, kind.isCatBalanceFamily, playtestChoiceDealSeed == token,")
                    && playtest.contains("!playtestCompleted, playtestCatBalanceBoard?.isComplete == true else { return }")),
                ("the 試玩 never holds", !playtest.isEmpty && !playtest.contains("catBalanceFinishHold")),
                ("the child's guard, then the hold, then the stamp",
                 child.contains(guardLine) && ordered(guardLine, hold, in: child) && ordered(hold, "applyEntrySuccess(assisted: false)", in: child)),
                ("nothing stamps before the hold",
                 !(child.components(separatedBy: hold).first ?? "").contains("applyEntrySuccess("))]
    }

    /// The finish is scheduled once, 2.4 s after the board says `.completed`, with the token and lane taken at that moment.
    private func scheduleContract(_ advance: String) -> [(String, Bool)] {
        let completed = advance.components(separatedBy: "case .completed:").dropFirst().first ?? ""
        return [("taken at completion: lane and token",
                 advance.contains("let playtest = catBalanceUsesPlaytest")
                    && completed.contains("let token = playtest ? playtestChoiceDealSeed : choiceDealSeed")),
                ("one main-queue schedule, the finish delay, weak self",
                 count("DispatchQueue.", in: advance) == 1
                    && completed.contains("let finishDelay = CatBalanceFinishTiming.delay(given: board.question.given)")
                    && completed.contains("DispatchQueue.main.asyncAfter(deadline: .now() + finishDelay) { [weak self] in")),
                ("加埋 recap is queued before the done line",
                 ordered("lines.additionRecap(board.question)", "guideVoice.speakQueued(lines.done(board.question))", in: completed)),
                ("the finish through the weak self, with that token and lane",
                 completed.contains("self?.finishCatBalanceRound(token: token, playtest: playtest)"))]
    }

    /// Return: parent controls are left, then the held finish is released once.
    private func releaseContract(_ back: String, model: String) -> [(String, Bool)] {
        let parts = back.components(separatedBy: "update { $0.leaveParent(now: Date()) }")
        return [("Return leaves parent controls once", parts.count == 2),
                ("nothing released before that", !(parts.first ?? "").contains("finishHeldCatBalanceRound(")),
                ("released once after it", parts.count == 2 && count("finishHeldCatBalanceRound()", in: parts[1]) == 1),
                ("declared once, called once", count("finishHeldCatBalanceRound()", in: model) == 2)]
    }

    // MARK: Settings, recorder, view, parent panel, assets, version

    func testSettingsViewPanelAssetsAndVersion() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        let recorder = try source("Sources/VisaGames/PerformanceRecorder.swift")
        let view = try source("Sources/VisaGames/CatBalanceBoardView.swift")
        let panel = try source("Sources/VisaGames/ParentCatBalanceSettingsView.swift")
        let settings = try source("Sources/VisaGames/ParentSettingsView.swift")
        let gameCard = try source("Sources/VisaGames/ParentGameCard.swift")
        let bundle = try source("scripts/bundle.sh")
        let plist = try source("Resources/Info.plist")
        // 天平設定: parent mode only, saved at once in its own key, its own config_change; read at the next deal.
        for setter in ["func setCatBalanceRange(", "func setCatBalanceCountVoice(", "func setCatBalanceEnglish(",
                       "func setCatBalanceRandomSides("] {
            expectTrue(body(of: setter, in: model).contains("guard session.mode == .parent,"), setter)
        }
        let save = body(of: "private func saveCatBalanceSettings(", in: model)
        expectTrue(save.contains("catBalanceSettingsStore.save(next)") && save.contains("perf.catBalanceSettingChanged(what: what, value: value)"))
        expectTrue(model.contains("@Published private(set) var catBalanceSettings = CatBalanceSettingsStore().load()"))
        expectEqual(count("catBalanceSettingsStore.save(", in: model), 1)
        expectTrue(body(of: "func catBalanceSettingChanged(", in: recorder).contains("\"what\": .string(\"catBalance_\\(what)\")"))
        // 讀數 gates every count said aloud, the given cats of 貓對貓 too (as on 一架一架數 · 點一點); the total is always
        // said, with its English word under 加英文 on a Cantonese card.
        let tap = body(of: "func catBalanceTap(at point: LineMatchPoint) {", in: model)
        expectTrue(tap.contains("let english = board.question.language == .cantonese && catBalanceSettings.english"))
        expectTrue(tap.contains("if catBalanceSettings.countVoice { guideVoice.speakQueued(lines.count(k)) }"))
        expectTrue(tap.contains(
            "if k == total { guideVoice.speakQueued(lines.total(total), english: english ? TapCountNumber.en(total) : nil) }"))
        let said = familyExtension(model)
        expectEqual(count("guideVoice.speakQueued(lines.count(", in: said), 2, "a landing and a given cat")
        expectEqual(count("if catBalanceSettings.countVoice { guideVoice.speakQueued(lines.count(", in: said), 2,
                    "both only with 讀數")
        // The board view: Stampy is the official vector; the line is said when the board appears; no text input, no
        // browser, no settings; the touch area is CatBalanceLayout.touchAreas (never the parent corner).
        expectTrue(view.contains("VectorArtView(artwork: CanvasArt.stampy)"))
        expectTrue(view.contains(".onAppear(perform: onSpeak)"))
        for forbidden in ["TextField", "WKWebView", "openURL", "Link(", "ParentSettings", "＝"] {
            expectFalse(view.contains(forbidden), forbidden)
        }
        expectTrue(view.contains(".contentShape(CatBalanceTouchShape())"))
        // A gesture the system cancels (no onEnded) forgets its press before anything else, so the next press starts
        // fresh: a stale origin would swallow the next tap or lift a cat from the old spot.
        let cancel = body(of: "private func cancelDrag() {", in: view)
        expectTrue(cancel.contains("pressStart = nil"), "a cancelled press is forgotten")
        expectTrue(ordered("pressStart = nil", "guard dragging else { return }", in: cancel), "even when no cat was lifted")
        expectTrue(body(of: "private struct CatBalanceTouchShape: Shape {", in: view).contains("for area in CatBalanceLayout.touchAreas {"))
        // D5: the fulcrum is only coloured; the equation is drawn off the balance from the layout; no plus on a pan.
        let knob = body(of: "static func knob(balanced: Bool, in g: inout GraphicsContext)", in: view)
        expectTrue(knob.contains("CatBalanceLayout.knobFill(balanced: balanced)"))
        expectFalse(knob.contains("Text(") || knob.contains("draw("), "no sign on the fulcrum")
        let equation = body(of: "static func equation(_ s: Snapshot, balanced: Bool, in g: inout GraphicsContext)", in: view)
        expectTrue(equation.contains("CatBalanceLayout.equationFrame(question, tilt: s.board.targetTilt)"))
        expectTrue(equation.contains("CatBalanceLayout.equation(question, balanced: balanced)"))
        let given = body(of: "static func given(_ s: Snapshot,", in: view)
        expectFalse(given.contains("\"+\"") || given.contains(".plus"), "no plus on the given pan")
        expectTrue(given.contains("CatBalanceLayout.numeralBlocks(question.given.numerals, panCentreX: centre, surfaceY: surface)"))
        expectTrue(body(of: "static func scene(", in: view).contains("let balanced = board.showsBalanced(at: s.now)"))
        // 確認 (Carter, 2026-12-06): 連一連's 完成 face, compact, at CatBalanceLayout.confirm in the card's words; lit by
        // `canConfirm`, never by the right count; a grey one still answers (only a lock blocks it). The sign is gone.
        let button = body(of: "private var confirmButton: some View {", in: view)
        for needle in ["let rect = CatBalanceLayout.confirm", "let on = board.canConfirm && !view.locked",
                       "let words = lines.confirmButton", "Button(action: view.onConfirm) {",
                       "DoneFace(on: on, glow: on, pulse: false, compact: true, title: words.title, subtitle: words.subtitle)",
                       ".disabled(view.locked)", ".accessibilityLabel(lines.confirmLabel)"] {
            expectTrue(button.contains(needle), needle)
        }
        expectFalse(button.contains("isBalanced") || button.contains("showsBalanced"), "never lit by the right count")
        expectFalse(view.contains("signLines") || view.contains("CatBalanceLayout.sign"), "the 冇得錯 sign is gone")
        // A wrong 確認's Think Pause: 一架一架數's tray card (it takes every tap), in the card's words, with the fuel drop;
        // it sits right of 確認 (x 248 in ActivityBoardView).
        expectTrue(view.contains("ThinkPauseOverlay(remainingSeconds: view.thinkPauseRemaining, placement: .tray,"))
        expectTrue(view.contains("minutesBefore: view.fuelBefore, minutesAfter: view.pendingMinutes,"))
        expectTrue(view.contains("trayLines: lines.pauseCard)"))
        expectTrue(try source("Sources/VisaGames/ActivityBoardView.swift").contains(".canvasPlaced(x: 248, y: 552)"))
        // The frames keep running only while a right 確認 waits for the beam (never just because the count balances).
        expectTrue(body(of: "static func isAnimating(", in: view).contains("return board.isComplete && board.completedAt == nil"))
        // DoneFace stays 連一連's one face, its words now passed in; 連一連 keeps 完成 / Done by default.
        let lineMatch = try source("Sources/VisaGames/LineMatchBoardView.swift")
        expectTrue(lineMatch.contains("\nstruct DoneFace: View {") && !lineMatch.contains("private struct DoneFace"))
        expectTrue(lineMatch.contains("    var title = LineMatchCopy.doneTraditionalChinese\n    var subtitle: String? = LineMatchCopy.doneEnglish\n"))
        expectTrue(lineMatch.contains("DoneFace(on: on, glow: glow, pulse: board.submitNudge && !reduceMotion, compact: rect.width < 200)"))
        // The pans come from the displayed tilt; the flowers never enter the parent corner; the stickers by name.
        expectTrue(body(of: "static func scene(", in: view).contains("let geometry = board.geometry(at: s.now)"))
        let garden = body(of: "static func pictureBook(in g: inout GraphicsContext)", in: view)
        expectTrue(garden.contains("open.addLine(to: CGPoint(x: 1060, y: 560))") && garden.contains("flowers.clip(to: open)"))
        expectTrue(view.contains("withExtension: \"png\", subdirectory: \"CatBalance\")"))
        expectTrue(view.contains("load(CatBalanceLayout.stickerNames[0])"))
        expectTrue(view.contains("@Environment(\\.accessibilityReduceMotion) private var reduceMotion"))
        // The parent panel beside 數字設定; the card's art and suggested star.
        expectTrue(ordered("ParentTapCountSettingsView(", "ParentCatBalanceSettingsView(", in: settings))
        for needle in ["onRange: { model.setCatBalanceRange($0) }", "onCountVoice: { model.setCatBalanceCountVoice($0) }",
                       "onEnglish: { model.setCatBalanceEnglish($0) }", "onRandomSides: { model.setCatBalanceRandomSides($0) }"] {
            expectTrue(settings.contains(needle), needle)
        }
        expectTrue(panel.contains("ForEach(CatBalanceRange.allCases, id: \\.self)"))
        for field in ["settings.countVoice", "settings.english", "settings.randomSides"] { expectTrue(panel.contains(field), field) }
        expectFalse(panel.contains("TextField"))
        expectTrue(ordered("} else if kind.isCatBalanceFamily {", "} else if kind == .traceOrientedLines {", in: gameCard))
        expectTrue(gameCard.contains("CatBalanceIconView(kind: kind)") && gameCard.contains("CatBalanceCopy.recommendedStar(kind)"))
        expectEqual([CatBalanceCopy.recommendedStar(.catBalanceCats), CatBalanceCopy.recommendedStar(.catBalanceNumberEnglish),
                     CatBalanceCopy.recommendedStar(.catBalanceAdd)],
                    ["建議 ★ / Suggested ★", "建議 ★★ / Suggested ★★", "建議 ★★★ / Suggested ★★★"])
        // The stickers: exactly the three clean ones (PNG) and their README; bundled like Vehicles / Props.
        let folder = root.appendingPathComponent("Resources/CatBalance")
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        expectEqual(files, (CatBalanceLayout.stickerNames.map { "\($0).png" } + ["README.md"]).sorted())
        for name in CatBalanceLayout.stickerNames {
            let data = try Data(contentsOf: folder.appendingPathComponent("\(name).png"))
            expectTrue(data.count > 100_000 && data.prefix(8) == Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]), name)
        }
        expectTrue(bundle.contains("cp Resources/CatBalance/*.png \"$bundle/Contents/Resources/CatBalance/\""))
        // Version 0.46.0 / 107 (椰子糖貼紙拼圖 Slice 2–3, ten scenes; 椰子糖貼紙拼圖 Slice 0–1 was 0.45.0 / 106; 確認 was 0.43.1 / 94; 唔好連住同一款 0.43.2 / 95; Letters F2, i and j 0.43.3 / 96; the lower narration volume 0.43.4 / 97; the parent's 旁白音量 control 0.43.5 / 98; Letters G3, k to o 0.43.6 / 99; Letters G4, p to t 0.43.7 / 100; Letters G5, u to z 0.43.8 / 101; the Parent Settings layout fix 0.43.9 / 102; 椰子糖車車迷宮 Batch 2 0.44.0 / 103; then its UAT round 1): the plist and the parent footer.
        expectTrue(plist.contains("<key>CFBundleShortVersionString</key><string>0.46.0</string>"))
        expectTrue(plist.contains("<key>CFBundleVersion</key><string>107</string>"))
        expectTrue(settings.contains("static let versionLabel = \"Visa Games v0.46.0\""))
        // No Simplified character in the new app files.
        let fixture = URL(fileURLWithPath: "Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        let readme = try source("Resources/CatBalance/README.md")
        for (name, text) in [("CatBalanceBoardView", view), ("ParentCatBalanceSettingsView", panel), ("AppModel 貓貓天平", familyExtension(model)),
                             ("README", readme)] {
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(name): Simplified \(found)")
        }
        print("  cat balance wiring: 天平設定 parent-only, own key and config_change; 讀數 gates every count; official Stampy, mint fulcrum without a sign, off-pan equation, touch area clear of the parent corner, a cancelled press forgotten; 確認 on 連一連's face, the tray Think Pause card; panel, card art, 3 stickers bundled; 0.46.0 / 107")
    }
}
