import Foundation
import VisaCore

/// Narration level. 0.43.4 / 97 (Carter, 2026-12-15, option 2): narration was often much louder than the YouTube video,
/// so every narration utterance and recorded clip in `SystemSpeechPrompt` plays at one shared level. 0.43.5 / 98 (Carter
/// t470u / t471u): the parent sets that level in 家長設定 → 「旁白音量 / Narration volume」 with 連一連's minus / plus,
/// 0–100% in 10% presses, default 60%, saved on this Mac (`NarrationVolumeStore`, its own UserDefaults key), and the next
/// narration uses it. The store runs here; the speech and the parent page are source guards, because the app target
/// (AVFoundation / AppKit / SwiftUI) is not built on this box. YouTube playback keeps its own volume.
final class NarrationVolumeTests {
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

    /// A fresh, empty UserDefaults suite, removed again afterwards.
    private func withDefaults(_ run: (UserDefaults) -> Void) {
        let name = "VisaGames.NarrationVolumeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        run(defaults)
    }

    /// What is saved under the store's key, as a number (nil when missing or not a number).
    private func stored(_ defaults: UserDefaults) -> Double? {
        (defaults.object(forKey: NarrationVolumeStore.key) as? NSNumber)?.doubleValue
    }

    // MARK: The store (0.43.5)

    /// Nothing stored → 0.6, the 0.43.4 level; loading writes nothing. Its own key, beside the theme's and 連一連's.
    func testMissingLevelIsSixtyPercentUnderItsOwnKey() {
        withDefaults { defaults in
            let store = NarrationVolumeStore(defaults: defaults)
            expectEqual(NarrationVolumeStore.key, "VisaGames.narrationVolume")
            expectEqual(NarrationVolumeStore.defaultLevel, 0.6)
            expectEqual(NarrationVolumeStore.step, 0.1)
            expectEqual(store.load(), 0.6)
            expectNil(defaults.object(forKey: NarrationVolumeStore.key))
            expectEqual(NarrationVolumeStore.percentLabel(store.load()), "60%")
            // Its own key: a level saved beside a theme and 連一連 settings leaves them as they were, and they leave it.
            expectFalse([ThemePreferenceStore.key, LineMatchSettingsStore.key].contains(NarrationVolumeStore.key))
            ThemePreferenceStore(defaults: defaults).save(.busBlue)
            store.save(0.3)
            LineMatchSettingsStore(defaults: defaults).save(.defaults)
            expectEqual(ThemePreferenceStore(defaults: defaults).load(), .busBlue)
            expectEqual(LineMatchSettingsStore(defaults: defaults).load(), .defaults)
            expectEqual(store.load(), 0.3)
            expectEqual(stored(defaults), 0.3)
        }
        print("  narration volume store: missing → 0.6 (60%), key VisaGames.narrationVolume, beside the theme and 連一連 keys")
    }

    /// Not a number, or not finite → 0.6. Any other number is clamped to 0…1 on the 0.1 grid, on load and on save, and
    /// is saved as that tenth (0.7, not 0.699999988).
    func testCorruptLevelsFallBackAndNumbersAreClamped() {
        withDefaults { defaults in
            let store = NarrationVolumeStore(defaults: defaults)
            let corrupt: [(String, Any)] = [("text", "loud"), ("a number written as text", "0.8"), ("data", Data([1, 2])),
                                            ("a list", [0.8]), ("a dictionary", ["level": 0.8]), ("NaN", Double.nan),
                                            ("infinity", Double.infinity), ("minus infinity", -Double.infinity)]
            for (name, value) in corrupt {
                defaults.set(value, forKey: NarrationVolumeStore.key)
                expectEqual(store.load(), 0.6, name)
            }
            // Loaded: clamped to 0…1, then the nearest tenth.
            let numbers: [(String, Any, Float)] = [("1.7", 1.7, 1), ("-0.3", -0.3, 0), ("the whole number 7", 7, 1),
                                                   ("the whole number 0", 0, 0), ("0.62", 0.62, 0.6), ("0.68", 0.68, 0.7),
                                                   ("0.04", 0.04, 0), ("0.96", 0.96, 1), ("a Float 0.8", Float(0.8), 0.8),
                                                   ("1e300", 1e300, 1), ("-1e300", -1e300, 0)]
            for (name, value, level) in numbers {
                defaults.set(value, forKey: NarrationVolumeStore.key)
                expectEqual(store.load(), level, name)
            }
            // Saved: the same rule, written as the tenth itself; a level that is not finite saves the default.
            let saves: [(Float, Int)] = [(1.4, 10), (-0.5, 0), (0.33, 3), (0.77, 8), (.nan, 6), (.infinity, 6),
                                         (-.infinity, 6), (0.6, 6)]
            for (level, tenths) in saves {
                store.save(level)
                expectEqual(stored(defaults), Double(tenths) / 10, "save \(level)")
                expectEqual(store.load(), Float(tenths) / 10, "save \(level)")
            }
        }
        print("  narration volume store: text, data, list, dictionary, NaN, ±infinity → 0.6; numbers clamped to 0…1 on the 0.1 grid on load and on save")
    }

    /// From 60%: plus four times to 100%, where plus stops; minus ten times to 0%, where minus stops. Each press is saved
    /// and read back by a new store (what the next launch reads); every tenth round-trips exactly as its literal.
    func testTenthStepsRoundTripAndStopAtTheEnds() {
        withDefaults { defaults in
            var level = NarrationVolumeStore(defaults: defaults).load()
            var labels = [NarrationVolumeStore.percentLabel(level)]
            func press(_ presses: Int) {
                let next = NarrationVolumeStore.stepped(level, by: presses)
                NarrationVolumeStore(defaults: defaults).save(next)
                level = NarrationVolumeStore(defaults: defaults).load()
                expectEqual(level, next)
                labels.append(NarrationVolumeStore.percentLabel(level))
            }
            for _ in 0..<5 { press(1) }
            expectEqual(labels, ["60%", "70%", "80%", "90%", "100%", "100%"])
            expectFalse(NarrationVolumeStore.canStep(level, by: 1), "plus stops at 100%")
            expectTrue(NarrationVolumeStore.canStep(level, by: -1), "minus at 100%")
            labels = [NarrationVolumeStore.percentLabel(level)]
            for _ in 0..<11 { press(-1) }
            expectEqual(labels, ["100%", "90%", "80%", "70%", "60%", "50%", "40%", "30%", "20%", "10%", "0%", "0%"])
            expectEqual(level, 0)
            expectFalse(NarrationVolumeStore.canStep(level, by: -1), "minus stops at 0%")
            expectTrue(NarrationVolumeStore.canStep(level, by: 1), "plus at 0%")
            expectTrue(NarrationVolumeStore.canStep(0.6, by: -1) && NarrationVolumeStore.canStep(0.6, by: 1), "both at 60%")
            // Every tenth, saved and loaded, is its own literal; the label is its whole percent.
            let tenths: [Float] = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1]
            for (index, literal) in tenths.enumerated() {
                NarrationVolumeStore(defaults: defaults).save(literal)
                expectEqual(NarrationVolumeStore(defaults: defaults).load(), literal)
                expectEqual(stored(defaults), Double(index) / 10)
                expectEqual(NarrationVolumeStore.percentLabel(literal), "\(index * 10)%")
            }
            // Presses count whole tenths: plain Float addition drifts (0.6 + 0.1 is not 0.7 in Float).
            expectFalse(Float(0.6) + NarrationVolumeStore.step == 0.7, "Float addition drifts")
            expectEqual(NarrationVolumeStore.stepped(0.6, by: 1), 0.7)
            expectEqual(NarrationVolumeStore.stepped(0.6, by: -1), 0.5)
            expectEqual(NarrationVolumeStore.stepped(0.6, by: 0), 0.6)
            expectEqual(NarrationVolumeStore.stepped(.nan, by: 1), 0.7)
            expectEqual(NarrationVolumeStore.stepped(1, by: Int.max), 1)
            expectEqual(NarrationVolumeStore.stepped(0, by: Int.min), 0)
        }
        print("  narration volume store: 60% → 100% and 100% → 0% in 10% presses, saved and reloaded at each; minus stops at 0%, plus at 100%")
    }

    /// No cache: a store made before a save reads the new level at its next `load()`, so the speech (which makes a new
    /// store at every use anyway) hears a press at once; removing the key brings back 0.6.
    func testEveryLoadReadsTheLatestSave() {
        withDefaults { defaults in
            let speech = NarrationVolumeStore(defaults: defaults)
            let parent = NarrationVolumeStore(defaults: defaults)
            expectEqual(speech.load(), 0.6)
            parent.save(0.3)
            expectEqual(speech.load(), 0.3)
            parent.save(NarrationVolumeStore.stepped(speech.load(), by: 1))
            expectEqual(speech.load(), 0.4)
            parent.save(1)
            expectEqual(speech.load(), 1)
            defaults.removeObject(forKey: NarrationVolumeStore.key)
            expectEqual(speech.load(), 0.6)
        }
        print("  narration volume store: every load reads the latest save (no cache); a removed key reads 0.6 again")
    }

    // MARK: The speech: every utterance and clip at the stored level

    /// The one level: the parent's stored level, read again at every use (0.43.4 had the constant 0.6 here).
    private static let reader = "private static var narrationVolume: Float { NarrationVolumeStore().load() }"
    private static let level = ".volume = Self.narrationVolume"
    /// `playClipSequence` loads a whole sequence's clips into `loaded` and levels them together.
    private static let sequenceLevel = "loaded.forEach { $0.volume = Self.narrationVolume }"

    /// The narration paths and the utterances / clip players each one makes.
    private static let paths: [(signature: String, utterances: Int, players: Int)] = [
        ("    func speak(_ prompt: SpokenPrompt) {", 1, 0),
        ("    func speakWordCue(", 3, 0),
        ("    func speakQueued(", 2, 0),
        ("    private func speakEnglish(", 1, 0),
        ("    func speakSequence(", 1, 0),
        ("    private func playClips(", 0, 2),
        ("    private func playClipSequence(", 0, 1)
    ]

    private static func isName(_ text: String) -> Bool {
        !text.isEmpty && text.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
    }

    /// The name in `let <name> = <made>…` on a trimmed line (`let word = AVSpeechUtterance(` → "word"), else nil.
    private static func name(boundTo made: String, in line: String) -> String? {
        guard let creation = line.range(of: " = " + made),
              let bind = line[..<creation.lowerBound].range(of: "let ", options: .backwards) else { return nil }
        let name = String(line[bind.upperBound..<creation.lowerBound])
        return isName(name) ? name : nil
    }

    /// `needle` on `line`, not as the tail of a longer name (`player.play(` is not in `enPlayer.play(`).
    private static func mentions(_ line: String, _ needle: String) -> Bool {
        var search = line.startIndex..<line.endIndex
        while let found = line.range(of: needle, range: search) {
            if found.lowerBound == line.startIndex { return true }
            let before = line[line.index(before: found.lowerBound)]
            if !(before.isLetter || before.isNumber || before == "_") { return true }
            search = found.upperBound..<line.endIndex
        }
        return false
    }

    /// `<name>.volume = Self.narrationVolume` on a line after `start` (where `name` is made) and before the first line
    /// that mentions `use`, with no function, utterance or clip player begun in between.
    private func levelled(_ name: String, from start: Int, before use: String, in lines: [String]) -> Bool {
        guard let end = lines[(start + 1)...].firstIndex(where: { Self.mentions($0, use) }) else { return false }
        let between = lines[(start + 1)..<end]
        return between.contains(name + Self.level)
            && !between.contains { $0.contains("func ") || $0.contains("AVSpeechUtterance(") || $0.contains("AVAudioPlayer(") }
    }

    /// Named checks over `SystemSpeechPrompt.swift` (all hold on the real file; each control below breaks one).
    private func narrationContract(_ speech: String) -> [(String, Bool)] {
        let lines = speech.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        let code = lines.filter { !$0.hasPrefix("//") }
        var checks: [(String, Bool)] = []
        // The level: declared once, as a read of the parent's store (default 0.6) that runs again at every use; nothing
        // else in the file names the store, so it never writes or caches the level.
        let declarations = code.filter { $0.contains("let narrationVolume") || $0.contains("var narrationVolume") }
        checks.append(("one narration level, read from the store at every use", declarations == [Self.reader]))
        checks.append(("the speech only reads the store", code.filter { $0.contains("NarrationVolumeStore") } == [Self.reader]))
        // Every utterance is named and gets the level after it is made and before it is spoken.
        var utterances = 0
        for (index, line) in lines.enumerated() where line.contains("AVSpeechUtterance(") {
            utterances += 1
            guard let name = Self.name(boundTo: "AVSpeechUtterance(", in: line) else {
                checks.append(("line \(index + 1): an utterance without a name", false))
                continue
            }
            checks.append(("line \(index + 1): \(name) at the narration level before it is spoken",
                           levelled(name, from: index, before: "synthesizer.speak(\(name))", in: lines)))
        }
        checks.append(("only those utterances are spoken", count("synthesizer.speak(", in: speech) == utterances))
        // Every clip player gets the level before it plays: a named one by itself, a sequence's clips together.
        var unnamedPlayers = 0
        for (index, line) in lines.enumerated() where line.contains("AVAudioPlayer(") {
            if let name = Self.name(boundTo: "try? AVAudioPlayer(", in: line) {
                checks.append(("line \(index + 1): clip \(name) at the narration level before it plays",
                               levelled(name, from: index, before: "\(name).play(", in: lines)))
            } else {
                unnamedPlayers += 1
            }
        }
        let clipSequence = body(of: "    private func playClipSequence(", in: speech)
        checks.append(("a sequence's clips load in one place",
                       unnamedPlayers == 1 && count("AVAudioPlayer(", in: clipSequence) == 1))
        checks.append(("a sequence's clips at the narration level before any plays",
                       count(Self.sequenceLevel, in: clipSequence) == 1
                           && ordered(Self.sequenceLevel, "player.play(atTime: now + offset)", in: clipSequence)
                           && clipSequence.contains("for (player, offset) in zip(loaded, starts) {")))
        // Nothing sets any other volume (no literal, no second level, no fade).
        let volumes = code.filter { $0.contains(".volume") || $0.contains("setVolume") }
        checks.append(("no other volume", volumes.allSatisfy { line in
            line == Self.sequenceLevel || (line.hasSuffix(Self.level) && Self.isName(String(line.dropLast(Self.level.count))))
        }))
        // Not vacuous: each narration path still makes its utterances / clip players.
        for path in Self.paths {
            let text = body(of: path.signature, in: speech)
            checks.append(("\(path.signature.trimmingCharacters(in: .whitespaces)) makes \(path.utterances) utterances, \(path.players) clips",
                           !text.isEmpty && count("AVSpeechUtterance(", in: text) == path.utterances
                               && count("AVAudioPlayer(", in: text) == path.players))
        }
        return checks
    }

    func testEveryNarrationUtteranceAndClipUsesTheOneLevel() throws {
        let speech = try source("Sources/VisaGames/SystemSpeechPrompt.swift")
        for (name, holds) in narrationContract(speech) { expectTrue(holds, name) }
        // In-memory controls: each edit leaves one utterance or clip at the default or at full volume, levels it too
        // late, fixes the level in the file again, or reads the parent's level only once (or not at all); the contract
        // rejects every one.
        let speak = body(of: "    func speak(_ prompt: SpokenPrompt) {", in: speech)
        let cue = body(of: "    func speakWordCue(", in: speech)
        let queued = body(of: "    func speakQueued(", in: speech)
        let english = body(of: "    private func speakEnglish(", in: speech)
        let sequence = body(of: "    func speakSequence(", in: speech)
        let clips = body(of: "    private func playClips(", in: speech)
        let clipSequence = body(of: "    private func playClipSequence(", in: speech)
        let controls: [(String, String, [(String, String)])] = [
            ("speak back at 1.0", speak, [("utterance.volume = Self.narrationVolume", "utterance.volume = 1.0")]),
            ("speak at the default", speak, [("utterance.volume = Self.narrationVolume", "")]),
            ("an inline utterance", speak, [("synthesizer.speak(utterance)", "synthesizer.speak(AVSpeechUtterance(string: prompt.english))")]),
            ("the cue's Cantonese word at the default", cue, [("word.volume = Self.narrationVolume", "")]),
            ("the cue's English word at 1.0", cue, [("english.volume = Self.narrationVolume", "english.volume = 1.0")]),
            ("the cue's next line at the default", cue, [("line.volume = Self.narrationVolume", "")]),
            ("a queued word at the default", queued, [("word.volume = Self.narrationVolume", "")]),
            ("a queued English word at 1.0", queued, [("utterance.volume = Self.narrationVolume", "utterance.volume = 1.0")]),
            ("an English prompt at the default", english, [("utterance.volume = Self.narrationVolume", "")]),
            ("an English prompt levelled after it is spoken", english,
             [("utterance.volume = Self.narrationVolume", ""),
              ("synthesizer.speak(utterance)", "synthesizer.speak(utterance)\n        utterance.volume = Self.narrationVolume")]),
            ("a sequence utterance at the default", sequence, [("utterance.volume = Self.narrationVolume", "")]),
            ("a clip at the default", clips, [("player.volume = Self.narrationVolume", "")]),
            ("an English clip at 1.0", clips, [("enPlayer.volume = Self.narrationVolume", "enPlayer.volume = 1.0")]),
            ("a clip turned back up before it plays", clips,
             [("guard player.play(atTime: start)", "player.setVolume(1.0, fadeDuration: 0)\n        guard player.play(atTime: start)")]),
            ("a sequence's clips at the default", clipSequence, [(Self.sequenceLevel, "")]),
            ("the level at full volume", speech, [(Self.reader, "private static let narrationVolume: Float = 1.0")]),
            ("a second level for English", speech,
             [(Self.reader, Self.reader + "\n    private static let narrationVolumeEnglish: Float = 1.0"),
              ("english.volume = Self.narrationVolume", "english.volume = Self.narrationVolumeEnglish")]),
            // 0.43.5: the parent's level, read again at every use.
            ("the 0.43.4 constant back", speech, [(Self.reader, "private static let narrationVolume: Float = 0.6")]),
            ("the store read once, at first use", speech,
             [(Self.reader, "private static let narrationVolume: Float = NarrationVolumeStore().load()")]),
            ("the store read once into a stored level", speech,
             [(Self.reader, "private static var narrationVolume: Float = NarrationVolumeStore().load()")]),
            ("the store read once per speech object, at init", speech,
             [(Self.reader, "private let narrationVolume: Float = NarrationVolumeStore().load()")]),
            ("a launch read behind the computed level", speech,
             [(Self.reader, "private static var narrationVolume: Float { launchLevel }\n    private static let launchLevel: Float = NarrationVolumeStore().load()")]),
            ("the store's default, never the parent's level", speech,
             [(Self.reader, "private static var narrationVolume: Float { NarrationVolumeStore.defaultLevel }")]),
            ("a store on other defaults than the parent's", speech,
             [(Self.reader, "private static var narrationVolume: Float { NarrationVolumeStore(defaults: UserDefaults(suiteName: \"speech\")!).load() }")]),
            ("the speech resetting the parent's level at launch", speech,
             [("        synthesizer.delegate = sequenceDelegate\n",
               "        NarrationVolumeStore().save(NarrationVolumeStore.defaultLevel)\n        synthesizer.delegate = sequenceDelegate\n")]),
            ("one utterance at the store's default", speak,
             [("utterance.volume = Self.narrationVolume", "utterance.volume = NarrationVolumeStore.defaultLevel")])
        ]
        for (name, text, edits) in controls {
            expectFalse(text.isEmpty, name)
            var copy = text
            for (anchor, replacement) in edits {
                expectEqual(count(anchor, in: copy), 1, "\(name): its anchor occurs once")
                copy = copy.replacingOccurrences(of: anchor, with: replacement)
            }
            let edited = speech.replacingOccurrences(of: text, with: copy)
            expectFalse(copy == text || narrationContract(edited).allSatisfy { $0.1 }, "\(name): the contract rejects the edit")
        }
        print("  narration volume: 8 utterances (5 speech paths) and 3 clip players (2 clip paths) at the one level, the parent's stored level read again at every use, set before each is spoken or played; no other volume; \(controls.count) in-memory controls rejected")
    }

    // MARK: The parent control (0.43.5)

    private static let title = "ParentSection(title: \"旁白音量\", subtitle: \"Narration volume\") {"
    private static let minus = "stepButton(symbol: \"minus\", enabled: NarrationVolumeStore.canStep(narrationVolume, by: -1)) { stepNarrationVolume(by: -1) }"
    private static let percent = "ParentLabel(NarrationVolumeStore.percentLabel(narrationVolume), size: 18, weight: 900)"
    private static let plus = "stepButton(symbol: \"plus\", enabled: NarrationVolumeStore.canStep(narrationVolume, by: 1)) { stepNarrationVolume(by: 1) }"
    /// A press, in order: parent mode only, saved at once, then shown as stored.
    private static let press = ["guard model.session.mode == .parent else { return }", "let store = NarrationVolumeStore()",
                                "store.save(NarrationVolumeStore.stepped(narrationVolume, by: presses))",
                                "narrationVolume = store.load()"]
    /// `ShellView`: parent settings are on screen only in parent mode (unchanged by this slice).
    private static let parentOnlyPage = "if model.session.mode == .parent {\n            // v0.12.0: parent controls win over a pending Time's up board (shown again on Return).\n            ParentSettingsView(model: model)"

    /// Named checks over `ParentSettingsView.swift` (all hold on the real files; each control below breaks one).
    private func parentContract(_ settings: String, lineMatch: String, app: String) -> [(String, Bool)] {
        var checks: [(String, Bool)] = []
        // Always shown: in the page's list right after 測試同主題 and before the 影片 / 遊戲 / 表現 segment, once, never in 進階.
        let page = body(of: "    var body: some View {", in: settings).components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
        let quick = page.firstIndex(of: "quickActions") ?? page.count
        checks.append(("right after 測試同主題, before the segment",
                       page.count > quick + 2 && page[quick + 1] == "narrationVolumeSection" && page[quick + 2] == "librarySegment"))
        checks.append(("on the page once", count("narrationVolumeSection", in: settings) == 2))
        let advanced = body(of: "    private func advancedSection(", in: settings)
            + body(of: "    private var advancedContent: some View {", in: settings)
        checks.append(("not in 進階", advanced.contains("ParentLicenseFooter()") && !advanced.contains("narrationVolume")
                           && !advanced.contains("旁白音量")))
        checks.append(("parent settings only in parent mode",
                       count("ParentSettingsView(", in: app) == 1 && app.contains(Self.parentOnlyPage)))
        // The control: 「旁白音量 / Narration volume」; minus, the level in percent, plus; no slider, stepper or text input.
        let section = body(of: "    private var narrationVolumeSection: some View {", in: settings)
        checks.append(("titled 旁白音量 / Narration volume", section.contains(Self.title)))
        checks.append(("minus, the percentage, plus",
                       [Self.minus, Self.percent, Self.plus].allSatisfy { count($0, in: section) == 1 }
                           && ordered(Self.minus, Self.percent, in: section) && ordered(Self.percent, Self.plus, in: section)))
        checks.append(("no slider, stepper, toggle or text input",
                       !section.isEmpty && !["Slider", "Stepper", "Toggle", "TextField"].contains { section.contains($0) }))
        // 連一連's minus / plus, byte for byte: SF Symbols, the sunnyPale chunky button, greyed (0.4) when it cannot step.
        let step = body(of: "    private func stepButton(", in: settings)
        checks.append(("連一連's stepButton", !step.isEmpty && step == body(of: "    private func stepButton(", in: lineMatch)))
        // State: the default until the page appears, then the stored level; each press is saved and shown as stored.
        checks.append(("starts at the default",
                       count("@State private var narrationVolume = NarrationVolumeStore.defaultLevel", in: settings) == 1))
        checks.append(("loaded on appear", count(".onAppear {", in: settings) == 1
                           && body(of: "        .onAppear {", in: settings).contains("narrationVolume = NarrationVolumeStore().load()")))
        let press = body(of: "    private func stepNarrationVolume(by presses: Int) {", in: settings)
        checks.append(("a press: parent mode, saved, shown as stored",
                       Self.press.allSatisfy { count($0, in: press) == 1 }
                           && zip(Self.press, Self.press.dropFirst()).allSatisfy { ordered($0, $1, in: press) }))
        checks.append(("saved only by a press", count(".save(", in: settings) == 1 && count(".save(", in: press) == 1))
        return checks
    }

    func testParentControlIsAlwaysVisibleWithLineMatchSteppers() throws {
        let settings = try source("Sources/VisaGames/ParentSettingsView.swift")
        let lineMatch = try source("Sources/VisaGames/ParentLineMatchSettingsView.swift")
        let app = try source("Sources/VisaGames/AppDelegate.swift")
        let files = ["settings": settings, "lineMatch": lineMatch, "app": app]
        func contract(_ texts: [String: String]) -> [(String, Bool)] {
            parentContract(texts["settings"] ?? "", lineMatch: texts["lineMatch"] ?? "", app: texts["app"] ?? "")
        }
        for (name, holds) in contract(files) { expectTrue(holds, name) }
        // In-memory controls: each edit moves, hides, doubles or restyles the control, or stops a press from being saved,
        // shown as stored or kept to parent mode; the contract rejects every one.
        let controls: [(String, String, [(String, String)])] = [
            ("behind 進階", "settings",
             [("quickActions\n                            narrationVolumeSection\n", "quickActions\n"),
              ("            ParentLicenseFooter()\n", "            narrationVolumeSection\n            ParentLicenseFooter()\n")]),
            ("below the 影片 / 遊戲 / 表現 segment", "settings",
             [("narrationVolumeSection\n                            librarySegment\n",
               "librarySegment\n                            narrationVolumeSection\n")]),
            ("only on the 遊戲 tab", "settings",
             [("quickActions\n                            narrationVolumeSection\n", "quickActions\n"),
              ("                            case .games:\n", "                            case .games:\n                                narrationVolumeSection\n")]),
            ("on the page twice", "settings",
             [("                            librarySegment\n", "                            librarySegment\n                            narrationVolumeSection\n")]),
            ("minus never greyed", "settings", [("enabled: NarrationVolumeStore.canStep(narrationVolume, by: -1)", "enabled: true")]),
            ("plus never greyed", "settings", [("enabled: NarrationVolumeStore.canStep(narrationVolume, by: 1)", "enabled: true")]),
            ("no percentage", "settings", [(Self.percent, "ParentLabel(\"旁白\", size: 18, weight: 900)")]),
            ("a slider instead of minus", "settings", [(Self.minus, "Slider(value: $narrationVolume, in: 0...1)")]),
            ("a sunny stepper, not 連一連's", "settings",
             [("DesignTokens.Palette.sunnyPale),\n                                       cornerRadius: 10, shadowDepth: 3, lineWidth: 2))",
               "DesignTokens.Palette.sunny),\n                                       cornerRadius: 10, shadowDepth: 3, lineWidth: 2))")]),
            ("a stepper that never greys", "settings", [("        .opacity(enabled ? 1 : 0.4)\n", "")]),
            ("連一連's stepper changed alone", "lineMatch", [(".opacity(enabled ? 1 : 0.4)", ".opacity(enabled ? 1 : 0.3)")]),
            ("not loaded on appear", "settings", [("            narrationVolume = NarrationVolumeStore().load()\n", "")]),
            ("a press outside parent mode", "settings",
             [("        guard model.session.mode == .parent else { return }\n        let store", "        let store")]),
            ("a press not saved", "settings", [("        store.save(NarrationVolumeStore.stepped(narrationVolume, by: presses))\n", "")]),
            ("a press shown but not as stored", "settings",
             [("narrationVolume = store.load()", "narrationVolume = NarrationVolumeStore.stepped(narrationVolume, by: presses)")]),
            ("parent settings outside parent mode", "app",
             [("if model.session.mode == .parent {\n            // v0.12.0: parent controls win",
               "if model.session.mode != .lock {\n            // v0.12.0: parent controls win")])
        ]
        for (name, file, edits) in controls {
            var texts = files
            var copy = texts[file] ?? ""
            expectFalse(copy.isEmpty, name)
            for (anchor, replacement) in edits {
                expectEqual(count(anchor, in: copy), 1, "\(name): its anchor occurs once")
                copy = copy.replacingOccurrences(of: anchor, with: replacement)
            }
            expectFalse(copy == texts[file], "\(name): an edit")
            texts[file] = copy
            expectFalse(contract(texts).allSatisfy { $0.1 }, "\(name): the contract rejects the edit")
        }
        // Never Simplified: the page's new section and press, and the store.
        let store = try source("Sources/VisaCore/NarrationVolumeStore.swift")
        let fixture = root.appendingPathComponent("Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        for (name, text) in [("the 旁白音量 section", body(of: "    private var narrationVolumeSection: some View {", in: settings)),
                             ("a press", body(of: "    private func stepNarrationVolume(by presses: Int) {", in: settings)),
                             ("NarrationVolumeStore", store)] {
            expectFalse(text.isEmpty, name)
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(name): Simplified \(found)")
        }
        print("  narration volume parent control: 旁白音量 right after 測試同主題 and before the segment, not in 進階, parent mode only; 連一連's minus / plus around the percentage; loaded on appear, saved and shown as stored on each press; \(controls.count) in-memory controls rejected")
    }

    // MARK: YouTube keeps its own volume

    /// The YouTube surfaces: the child's scoped player and its embed URL, the watch screen, the parent finder.
    private static let youTubeFiles = ["Sources/VisaCore/ParentYouTubeBrowser.swift", "Sources/VisaCore/YouTubeEmbedURL.swift",
                                       "Sources/VisaGames/ParentYouTubeBrowserView.swift", "Sources/VisaGames/ScopedPlayerView.swift",
                                       "Sources/VisaGames/StampWatchTimesUpViews.swift"]

    /// Named checks over every Swift file in `Sources` (path → text).
    private func youTubeContract(_ files: [String: String]) -> [(String, Bool)] {
        var checks: [(String, Bool)] = []
        // The level reaches only its store, the speech, the parent page and 椰子糖貼紙拼圖's effects (sticker puzzle design
        // §5.6: 0.8 × the level, so a peel or a ta-da never shouts over the narration).
        let readers = files.keys.filter { (files[$0] ?? "").contains("NarrationVolumeStore") }.sorted()
        checks.append(("only the store, the speech, parent settings and the sticker effects name the level",
                       readers == ["Sources/VisaCore/NarrationVolumeStore.swift", "Sources/VisaGames/ParentSettingsView.swift",
                                   "Sources/VisaGames/StickerPuzzleSound.swift", "Sources/VisaGames/SystemSpeechPrompt.swift"]))
        // No YouTube surface sets or reads a volume; the scoped player and its embed URL never mute either.
        for path in Self.youTubeFiles {
            let text = (files[path] ?? "").lowercased()
            checks.append(("\(path): no volume", !text.isEmpty && !text.contains("volume") && !text.contains("narration")))
        }
        for path in ["Sources/VisaGames/ScopedPlayerView.swift", "Sources/VisaCore/YouTubeEmbedURL.swift"] {
            checks.append(("\(path): no mute", !(files[path] ?? "").lowercased().contains("mute")))
        }
        // The two YouTube players in parent settings (試播 and the allowlist preview) keep their own sound.
        let settings = files["Sources/VisaGames/ParentSettingsView.swift"] ?? ""
        for signature in ["    private func draftTrialPlayer(", "    private func previewPlayer("] {
            let player = body(of: signature, in: settings).lowercased()
            checks.append(("\(signature.trimmingCharacters(in: .whitespaces)) keeps its own sound",
                           player.contains("scopedplayerview(") && !player.contains("volume") && !player.contains("narration")))
        }
        // Nothing changes the Mac's output volume, which YouTube shares.
        let output = ["AudioObjectSetPropertyData", "VirtualMainVolume", "VirtualMasterVolume", "set volume", "systemVolume"]
        checks.append(("no output-volume change", !files.values.contains { text in output.contains { text.contains($0) } }))
        return checks
    }

    func testYouTubeKeepsItsOwnVolume() throws {
        var files: [String: String] = [:]
        for folder in ["Sources/VisaCore", "Sources/VisaGames"] {
            for name in try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent(folder).path)
            where name.hasSuffix(".swift") {
                files["\(folder)/\(name)"] = try source("\(folder)/\(name)")
            }
        }
        expectTrue(Self.youTubeFiles.allSatisfy { files[$0] != nil }, "every YouTube file is read")
        for (name, holds) in youTubeContract(files) { expectTrue(holds, name) }
        // In-memory controls: each edit mutes or turns down YouTube, gives a YouTube surface (or the app model) the
        // narration level, or changes the Mac's output volume; the contract rejects every one.
        let preview = "onProviderBlocked: { model.handleProviderBlocked(videoID: $0, via: $1) }\n            )\n"
        let controls: [(String, String, (String) -> String)] = [
            ("the embed muted", "Sources/VisaCore/YouTubeEmbedURL.swift",
             { $0 + "\nlet embedMute = URLQueryItem(name: \"mute\", value: \"1\")\n" }),
            ("the scoped player turned down", "Sources/VisaGames/ScopedPlayerView.swift",
             { $0 + "\nlet turnDown = \"player.setVolume(60)\"\n" }),
            ("the scoped player at the narration level", "Sources/VisaGames/ScopedPlayerView.swift",
             { $0 + "\nlet level = NarrationVolumeStore().load()\n" }),
            ("the watch screen at the narration level", "Sources/VisaGames/StampWatchTimesUpViews.swift",
             { $0 + "\nlet level = NarrationVolumeStore().load()\n" }),
            ("the finder at the narration level", "Sources/VisaGames/ParentYouTubeBrowserView.swift",
             { $0 + "\nlet level = NarrationVolumeStore().load()\n" }),
            ("the app model at the narration level", "Sources/VisaGames/AppDelegate.swift",
             { $0 + "\nlet level = NarrationVolumeStore().load()\n" }),
            ("the allowlist preview at the narration level", "Sources/VisaGames/ParentSettingsView.swift",
             { $0.replacingOccurrences(of: preview, with: preview + "            .onAppear { _ = NarrationVolumeStore().load() }\n") }),
            ("the Mac's output volume from the speech", "Sources/VisaGames/SystemSpeechPrompt.swift",
             { $0 + "\nlet output = kAudioHardwareServiceDeviceProperty_VirtualMainVolume\n" })
        ]
        expectEqual(count(preview, in: files["Sources/VisaGames/ParentSettingsView.swift"] ?? ""), 1, "the preview anchor occurs once")
        for (name, path, edit) in controls {
            var copy = files
            let text = copy[path] ?? ""
            expectFalse(text.isEmpty || edit(text) == text, "\(name): an edit")
            copy[path] = edit(text)
            expectFalse(youTubeContract(copy).allSatisfy { $0.1 }, "\(name): the contract rejects the edit")
        }
        print("  narration volume and YouTube: the level reaches only its store, the speech, parent settings and the sticker effects (0.8 ×); no YouTube surface sets a volume or mutes the player; no output-volume change; \(controls.count) in-memory controls rejected")
    }
}
