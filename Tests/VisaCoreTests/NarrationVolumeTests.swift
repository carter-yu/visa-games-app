import Foundation

/// Narration level (0.43.4 / 97; Carter, 2026-12-15, option 2): narration was often much louder than the YouTube video,
/// so every narration utterance and recorded clip in `SystemSpeechPrompt` plays at one shared level, 0.6: a starting
/// level, not a measured match to any video. Source guards, because the app target (AVFoundation / AppKit) is not built
/// on this box: each utterance gets the level before it is spoken, each clip player before it plays, and nothing in the
/// file sets any other volume. YouTube playback is not touched.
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

    /// The one level, in one place.
    private static let constant = "private static let narrationVolume: Float = 0.6"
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
        // The level: declared once, 0.6.
        let declarations = code.filter { $0.contains("let narrationVolume") || $0.contains("var narrationVolume") }
        checks.append(("one narration level, 0.6", declarations == [Self.constant]))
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
        // late, or changes the level itself; the contract rejects every one.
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
            ("the level at full volume", speech, [(Self.constant, "private static let narrationVolume: Float = 1.0")]),
            ("a second level for English", speech,
             [(Self.constant, Self.constant + "\n    private static let narrationVolumeEnglish: Float = 1.0"),
              ("english.volume = Self.narrationVolume", "english.volume = Self.narrationVolumeEnglish")])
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
        print("  narration volume: 8 utterances (5 speech paths) and 3 clip players (2 clip paths) at the one level 0.6, set before each is spoken or played; no other volume; \(controls.count) in-memory controls rejected")
    }
}
