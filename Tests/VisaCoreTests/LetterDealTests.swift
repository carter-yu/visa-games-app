import Foundation
import VisaCore

final class LetterDealTests {
    func testPathSettingsAndProgress() {
        expectEqual(LetterPath.abc.groups[0], Array("abcde").map(String.init))
        expectEqual(LetterPath.jolly.groups[0], Array("satipn").map(String.init))
        expectEqual(LetterPath.lettersAndSounds.groups[0], Array("satp").map(String.init))
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let settingsStore = TapLetterSettingsStore(defaults: defaults)
        expectEqual(settingsStore.load().thisWeek, Array("abcde").map(String.init))
        defaults.set(Data("bad".utf8), forKey: TapLetterSettingsStore.key)
        expectEqual(settingsStore.load(), .defaults)
        let progressStore = LetterProgressStore(defaults: defaults)
        expectEqual(progressStore.load(), LetterProgress())
        var progress = LetterProgress()
        let day = Date(timeIntervalSince1970: 86_400)
        progress.record("a", clean: true, round: 1, at: day)
        progress.record("a", clean: true, round: 2, at: day)
        expectEqual(progress.state(for: "a").box, .practising)
        progress.record("a", clean: true, round: 3, at: day.addingTimeInterval(86_400))
        expectEqual(progress.state(for: "a").box, .known)
        progress.record("a", clean: false, round: 4, at: day)
        expectEqual(progress.state(for: "a").box, .learning)
        expectEqual(progress.retryQueue.first?.dueRound, 7)
        progressStore.save(progress)
        expectEqual(progressStore.load(), progress)
    }

    func testSchedulerAndBoardAcrossSeeds() {
        let settings = TapLetterSettings.defaults
        for number in 0..<1_000 {
            let seed = "seed-\(number)"
            var progress = LetterProgress()
            var targets: [String] = []
            for round in 1...5 {
                let deal = LetterScheduler.next(seed: seed, n: round, settings: settings, progress: progress, now: Date(timeIntervalSince1970: 0))
                expectEqual(deal.lane, .week)
                targets.append(deal.target)
                let board = LetterBoardBuilder.make(seed: seed, target: deal.target, settings: settings, progress: progress)
                expectEqual(board.rows.count, 2)
                expectEqual(board.rows[0].filter { $0 == deal.target }.count, 1)
                expectEqual(board.rows[1].filter { $0 == deal.target }.count, 1)
                expectEqual(board.targetCards.count, 2)
                expectEqual(Set(board.rows.flatMap { $0 }), Set(board.letters))
                for letter in board.letters { expectEqual(board.rows.flatMap { $0 }.filter { $0 == letter }.count, 2) }
                expectEqual(board.rows[0].count, 5)
                expectEqual(board.rows[1].count, 5)
                expectFalse(board.rows[0] == board.rows[1])
                expectFalse(board.rows.contains(Array("abcde").map(String.init)))
                expectFalse(board.rows.contains(Array("edcba").map(String.init)))
                expectFalse(board.rows[0].firstIndex(of: deal.target) == board.rows[1].firstIndex(of: deal.target))
                expectEqual(board, LetterBoardBuilder.make(seed: seed, target: deal.target, settings: settings, progress: progress))
                progress.record(deal.target, clean: true, round: round, at: Date(timeIntervalSince1970: 0))
            }
            expectEqual(Set(targets).count, 5)
            expectEqual(targets, Array("abcde").map(String.init))
        }
        var progress = LetterProgress()
        progress.record("c", clean: false, round: 7, at: Date())
        progress.lastTarget = "b"
        expectEqual(LetterScheduler.next(seed: "x", n: 10, settings: settings, progress: progress, now: Date()).lane, .retry)
        let guarded = LetterBoardBuilder.make(seed: "x", target: "b", settings: settings, progress: LetterProgress())
        expectFalse(guarded.letters.contains("d"))
        expectTrue(guarded.letters.contains("f"))
        var old = LetterProgress()
        old.record("a", clean: true, round: 1, at: Date(timeIntervalSince1970: 0))
        let nextWeek = TapLetterSettings(thisWeek: Array("fghij").map(String.init))
        let reviewTime = Date(timeIntervalSince1970: 9 * 86_400)
        let onlyOld = LetterScheduler.next(seed: "x", n: 4, settings: nextWeek, progress: old, now: reviewTime)
        expectEqual(onlyOld.lane, .review)
        expectEqual(onlyOld.target, "a")
        old.record("b", clean: true, round: 2, at: Date(timeIntervalSince1970: 0))
        let otherOld = LetterScheduler.next(seed: "x", n: 4, settings: nextWeek, progress: old, now: reviewTime)
        expectEqual(otherOld.lane, .review)
        expectEqual(otherOld.target, "a")
    }

    func testPlaytestSaveRotatesWeekAfterLiveRound() throws {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let progressStore = LetterProgressStore(defaults: defaults)
        let roundStore = LetterRoundIndexStore(defaults: defaults)
        let now = Date(timeIntervalSince1970: 86_400)
        var progress = LetterProgress()
        progress.record("a", clean: true, round: 1, at: now)
        progressStore.save(progress)
        roundStore.save(1)

        for expected in ["b", "c"] {
            var saved = progressStore.load()
            let round = roundStore.load() + 1
            let deal = LetterScheduler.next(seed: "parent-playtest", n: round,
                                            settings: .defaults, progress: saved, now: now)
            expectEqual(deal.target, expected)
            expectEqual(deal.lane, .week)
            saved.record(deal.target, clean: true, round: round, at: now, lane: deal.lane)
            progressStore.save(saved)
            roundStore.save(round)
        }
        expectEqual(progressStore.load().weekDeals, ["a", "b", "c"])
        expectEqual(progressStore.load().lastTarget, "c")
        expectEqual(roundStore.load(), 3)

        let source = try String(contentsOfFile: "Sources/VisaGames/AppDelegate.swift", encoding: .utf8)
        guard let start = source.range(of: "private func finishTapLetterRound(token: String, playtest: Bool)"),
              let end = source.range(of: "private func tapLetterResultFields", range: start.upperBound..<source.endIndex) else {
            expectTrue(false, "Letter completion source exists")
            return
        }
        let completion = source[start.lowerBound..<end.lowerBound]
        guard let save = completion.range(of: "tapLetterSaveRound(board)"),
              let writeProgress = completion.range(of: "letterWriteProgress.record(board.deal.target"),
              let playtest = completion.range(of: "perf.playtestResultExtra(fields)"),
              let isolated = completion.range(of: "previewLetterWriteProgress = writing") else {
            expectTrue(false, "Letter completion saves and handles playtest")
            return
        }
        expectTrue(isolated.lowerBound < writeProgress.lowerBound, "V2 preview uses a copy")
        expectTrue(writeProgress.lowerBound < playtest.lowerBound, "Playtest write progress is saved")
        expectTrue(save.lowerBound < playtest.lowerBound, "Playtest saves before completion returns")
    }

    func testWordBankAndDeck() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        expectEqual(bank.letters.count, 26)
        var decks = LetterWordDecks()
        let first = bank.deal(letter: "d", box: .learning, seed: "x", decks: &decks, now: Date())
        expectEqual(first[0].word, "dog")
        expectFalse(first[0].id == first[1].id)
        for index in 0..<30 {
            let pair = bank.deal(letter: "d", box: .learning, seed: "\(index)", decks: &decks, now: Date())
            expectFalse(pair[0].id == pair[1].id)
            expectFalse(pair.contains { $0.tier == "extra" })
        }
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let store = LetterWordDecksStore(defaults: defaults)
        store.save(decks)
        expectEqual(store.load(), decks)
        defaults.set(Data("broken".utf8), forKey: LetterWordDecksStore.key)
        expectEqual(store.load(), LetterWordDecks())
        var fresh = LetterWordDecks()
        let day = Date(timeIntervalSince1970: 0)
        fresh.feature("d.duck", for: "d", at: day)
        let starred = bank.deal(letter: "d", box: .learning, seed: "star", decks: &fresh, now: day)
        expectEqual(starred[1].id, "d.duck")
        expectTrue(fresh.hide("d.duck", for: "d", bank: bank))
        let hidden = bank.deal(letter: "d", box: .practising, seed: "hidden", decks: &fresh, now: day)
        expectFalse(hidden.contains { $0.id == "d.duck" })
        var expired = LetterWordDecks()
        expired.feature("d.duck", for: "d", at: day)
        expectFalse(expired.schoolWords["d"]!.contains { $0.expiresAt > day.addingTimeInterval(8 * 86_400) })
        expectEqual(bank.deal(letter: "f", box: .learning, seed: "f", decks: &fresh, now: day).first?.word, "fish")
        let generated = TapLetterGenerator.make(seed: "deal", n: 1, settings: .defaults,
                                               progress: LetterProgress(), decks: LetterWordDecks(),
                                               bank: bank, now: day)
        expectEqual(generated?.target, "a")
        expectEqual(generated?.words.count, 2)
    }

    func testBankSchemaAndContent() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        var ids = Set<String>()
        var images = Set<String>()
        var voices = Set<String>()
        let simplified = "\u{9E2D}\u{9E1F}\u{9F9F}\u{9C7C}\u{9A6C}\u{9E21}\u{95E8}\u{4E66}\u{82F9}\u{94C3}\u{949F}\u{7EA2}\u{7EFF}\u{7F51}\u{811A}\u{8138}\u{996D}\u{98CE}\u{98DE}\u{8F66}\u{540E}\u{53F6}\u{867E}\u{8721}\u{70DB}"
        let brands = ["lego", "oreo", "band-aid"] // jeep approved by Carter, 2026-12-14
        for (letter, entry) in bank.letters {
            guard let words = entry.words else { continue }
            expectTrue(words.filter { $0.tier == "core" }.count >= 2)
            expectEqual(words.filter { $0.anchor == true }.count, 1)
            for word in words {
                expectTrue(letter == "x" ? word.word.contains("x") : word.word.hasPrefix(letter))
                expectTrue(ids.insert(word.id).inserted)
                expectTrue(images.insert(word.imageID).inserted)
                expectTrue(voices.insert(word.voiceKey).inserted)
                expectFalse(brands.contains(word.word.lowercased()))
                expectFalse(word.glossZH.contains { simplified.contains($0) })
                expectEqual(word.highlight.count, 2)
                let chars = Array(word.word)
                expectTrue(word.highlight[0] >= 0 && word.highlight[0] < chars.count)
                expectEqual(String(chars[word.highlight[0]]), letter)
            }
        }
    }

    func testF1CatalogWordsAndArt() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let data = try Data(contentsOf: root.appendingPathComponent("Resources/LetterTap/starter-bank.json"))
        let bank = try LetterWordBank.load(url: root.appendingPathComponent("Resources/LetterTap/starter-bank.json"))
        let raw = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        let letters = raw["letters"] as! [String: [String: Any]]
        let locked: [String: [String]] = [
            "f": ["fish", "fox", "frog", "fan", "fork", "flower", "fire engine", "feather"],
            "g": ["goat", "girl", "gift", "grapes", "guitar", "goose"],
            "h": ["hat", "horse", "house", "hand", "helicopter", "hen", "hippo"]
        ]
        let banned = Set("鱼风叶马鸡门礼吉机")
        expectEqual(raw["updated"] as? String, "2026-12-14") // F2 (j words, iguana core); F1 set 2026-11-03
        for letter in "abcdefgh" {
            let key = String(letter)
            expectTrue(StrokeGlyph.latin(letter) != nil, "glyph for \(letter)")
            expectTrue(LetterGuideData.letter(letter) != nil, "guide for \(letter)")
            expectFalse(TapLetterCopy.mnemonic(key).isEmpty, "mnemonic for \(letter)")
            let entry = bank.letters[key]!
            expectEqual(entry.status, "full")
            expectTrue((entry.words?.count ?? 0) >= 5, "word count for \(letter)")
            for word in entry.words ?? [] {
                expectTrue(LetterWordArtCatalog.contains(word.imageID), "emoji for \(word.imageID)")
            }
        }
        for (letter, words) in locked {
            let entry = letters[letter]!
            let bankWords = bank.letters[letter]!.words!
            expectEqual(bankWords.map(\.word), words, "locked words for \(letter)")
            expectEqual(bankWords.filter { $0.anchor == true }.map(\.word), [words[0]])
            expectEqual(entry["status"] as? String, "full")
            expectTrue(entry["candidates"] == nil && entry["anchor_gloss_zh"] == nil)
            expectEqual((entry["strokes"] as! [String: Int])["lwt"], letter == "f" ? 2 : 1)
            expectEqual(entry["rhyme_en"] as? [String], TapLetterCopy.mnemonic(letter))
            expectTrue(!(entry["hint_en"] as! String).isEmpty)
            for word in bankWords {
                expectTrue(word.glossZH.unicodeScalars.allSatisfy { (0x3400...0x9FFF).contains($0.value) }, "CJK gloss \(word.id)")
                expectTrue(word.glossZH.allSatisfy { !banned.contains($0) }, "HK Traditional gloss \(word.id)")
            }
        }
        expectEqual(bank.letters["f"]!.words!.first { $0.word == "fire engine" }?.id, "f.fire_engine")
        expectEqual(bank.letters["f"]!.words!.first { $0.word == "fire engine" }?.imageID, "word.fire_engine")
        expectEqual(bank.letters["f"]!.words!.first { $0.word == "fire engine" }?.voiceKey, "word.fire_engine")
        let deals = try String(contentsOf: root.appendingPathComponent("Sources/VisaCore/LetterDeals.swift"), encoding: .utf8)
        expectTrue(deals.contains("\"f\":\"t\", \"h\":\"nb\""), "additive f/h confusables")
    }

    /// F2 (Carter's brief, 2026-12-14): i keeps its five words and j gets seven, jeep included (Carter approved jeep, 2026-12-14; it replaced jacket). A word is
    /// pictured only by an emoji that shows it; a word with none is a recorded gap and is never dealt. Igloo has no
    /// emoji, so iguana is core: i still has two pictured core words and is ready to find and write, like j.
    func testF2WordsArtAndAvailability() throws {
        let url = URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json")
        let bank = try LetterWordBank.load(url: url)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
        let entries = raw["letters"] as! [String: [String: Any]]
        let i = bank.letters["i"]!.words!
        expectEqual(i.map(\.word), ["igloo", "insect", "ink", "iguana", "inchworm"])
        expectEqual(i.map(\.tier), ["core", "core", "extra", "core", "extra"])
        expectEqual(i.map(\.glossZH), ["冰屋", "昆蟲", "墨水", "鬣蜥", "尺蠖"])
        expectEqual(i.filter { $0.anchor == true }.map(\.word), ["igloo"])
        let j = bank.letters["j"]!.words!
        expectEqual(j.map(\.word), ["jelly", "jam", "jet", "juice", "jeep", "jellyfish", "jigsaw"])
        expectEqual(j.map(\.glossZH), ["啫喱", "果醬", "噴射機", "果汁", "吉普車", "水母", "拼圖"])
        expectEqual(j.map(\.tier), ["core", "core", "core", "core", "core", "extra", "extra"])
        expectEqual(j.filter { $0.anchor == true }.map(\.word), ["jelly"])
        for word in j {
            expectEqual(word.id, "j.\(word.word)")
            expectEqual(word.imageID, "word.\(word.word)")
            expectEqual(word.voiceKey, "word.\(word.word)")
            expectEqual(word.highlight, [0, 1])
        }
        let jEntry = entries["j"]!
        expectTrue(j.contains { $0.word == "jeep" }, "jeep is in the j deck (Carter, 2026-12-14)")
        expectFalse(j.contains { $0.word == "jacket" }, "jacket was only a stand-in for jeep")
        expectFalse((jEntry["note"] as? String ?? "").contains("No jeep"), "the j note no longer forbids jeep")
        expectEqual(jEntry["status"] as? String, "full")
        expectTrue(jEntry["candidates"] == nil && jEntry["anchor_gloss_zh"] == nil)
        for letter in ["i", "j"] {
            let entry = entries[letter]!
            expectEqual((entry["strokes"] as! [String: Int])["lwt"], 2)
            expectEqual(entry["rhyme_en"] as? [String], TapLetterCopy.mnemonic(letter))
            expectTrue(!(entry["hint_en"] as! String).isEmpty)
            for word in entry["words"] as! [[String: Any]] {
                expectTrue(word["syllables"] is Int && word["theme"] is String && word["vehicle"] is Bool, "\(word["id"]!) fields")
            }
        }
        // One emoji per pictured word; the gaps have none (no igloo, ink or jam emoji; 🐛 is already the caterpillar;
        // the custard emoji is a pudding, not a jelly).
        let pictures = ["word.insect": "\u{1FAB2}", "word.iguana": "\u{1F98E}", "word.jet": "\u{2708}\u{FE0F}",
                        "word.juice": "\u{1F9C3}", "word.jellyfish": "\u{1FABC}",
                        "word.jigsaw": "\u{1F9E9}"]
        let gaps = ["word.igloo", "word.ink", "word.inchworm", "word.jelly", "word.jam", "word.jeep"]
        for (id, emoji) in pictures { expectEqual(LetterWordArtCatalog.pictures[id], emoji, id) }
        for id in gaps { expectFalse(LetterWordArtCatalog.contains(id), "\(id) is a recorded gap") }
        expectEqual(Set((i + j).map(\.imageID)), Set(pictures.keys).union(gaps))
        // No emoji stands for two words; the one older pair (digger and excavator) is left as it was.
        var owners: [String: [String]] = [:]
        for (id, emoji) in LetterWordArtCatalog.pictures { owners[emoji, default: []].append(id) }
        expectEqual(owners.filter { $0.value.count > 1 }.mapValues { $0.sorted() }, ["\u{1F69C}": ["word.digger", "word.excavator"]])
        // Only pictured words are dealt; i and j are ready to find and write.
        expectEqual(bank.usableWords(letter: "i", box: .learning, decks: .init()).map(\.word), ["insect", "iguana"])
        expectEqual(bank.usableWords(letter: "i", box: .practising, decks: .init()).map(\.word), ["insect", "iguana"])
        expectEqual(bank.usableWords(letter: "j", box: .learning, decks: .init()).map(\.word), ["jet", "juice"])
        expectEqual(bank.usableWords(letter: "j", box: .practising, decks: .init()).map(\.word),
                    ["jet", "juice", "jellyfish", "jigsaw"])
        for letter in ["i", "j"] {
            let assets = LetterAvailability.assets(for: letter)
            expectTrue(assets.display && assets.trace && assets.judge && assets.guide && assets.mnemonic, "\(letter) assets")
            let capability = LetterAvailability.check(letter: letter, bank: bank, decks: .init())
            expectTrue(capability.canFind && capability.canWrite && capability.reason == nil, "\(letter) find and write")
            var decks = LetterWordDecks()
            for seed in 0..<20 {
                let pair = bank.deal(letter: letter, box: .learning, seed: "f2-\(seed)", decks: &decks, now: Date())
                expectEqual(pair.count, 2)
                expectFalse(pair[0].id == pair[1].id)
                expectTrue(pair.allSatisfy { LetterWordArtCatalog.contains($0.imageID) })
            }
        }
        let deals = try String(contentsOfFile: "Sources/VisaCore/LetterDeals.swift", encoding: .utf8)
        expectEqual(deals.components(separatedBy: "\"f\":\"t\", \"h\":\"nb\", \"i\":\"jl\", \"j\":\"ig\"]").count, 3,
                    "additive i/j confusables on both boards")
    }
}
