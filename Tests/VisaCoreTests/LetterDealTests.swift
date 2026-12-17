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
        expectEqual(raw["updated"] as? String, "2026-12-17") // G3 (k–o decks), G4 (p–t) and G5 (u–z); F2 set 2026-12-14, F1 2026-11-03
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
        // G3 adds k/l/m/o after j, so the i/j pair no longer ends the dictionary; it is still on both boards.
        expectEqual(deals.components(separatedBy: "\"f\":\"t\", \"h\":\"nb\", \"i\":\"jl\", \"j\":\"ig\"").count, 3,
                    "additive i/j confusables on both boards")
    }

    /// G3 (Carter's brief, 2026-12-17): k, l, m and o become full decks (the anchors and the bank's candidates first) and
    /// n keeps its eight words, all with Hong Kong Traditional glosses. A word is pictured only by an emoji that shows it;
    /// a word with none is a recorded gap and is never dealt. Each letter keeps at least three pictured core words, so all
    /// five are ready to find and write, and each find board leads with the letter's look-alikes from the bank.
    func testG3WordsArtAndAvailability() throws {
        let url = URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json")
        let bank = try LetterWordBank.load(url: url)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
        let entries = raw["letters"] as! [String: [String: Any]]
        let fixture = URL(fileURLWithPath: "Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        expectTrue(simplified.count > 2_000)
        let words: [String: [String]] = [
            "k": ["kite", "key", "kangaroo", "koala", "kettle", "kiwi", "kayak"],
            "l": ["lion", "lorry", "leaf", "lemon", "lollipop", "lamp", "ladybird"],
            "m": ["moon", "monkey", "mango", "milk", "mouse", "motorbike", "minibus"],
            "n": ["nest", "net", "nose", "nut", "noodles", "necklace", "nurse", "newspaper"],
            "o": ["octopus", "orange", "otter", "ox", "ostrich", "olive"]
        ]
        let glosses: [String: [String]] = [
            "k": ["風箏", "鎖匙", "袋鼠", "樹熊", "水煲", "奇異果", "獨木舟"],
            "l": ["獅子", "貨車", "樹葉", "檸檬", "波板糖", "枱燈", "瓢蟲"],
            "m": ["月亮", "馬騮", "芒果", "牛奶", "老鼠", "電單車", "小巴"],
            "n": ["鳥巢", "網", "鼻哥", "果仁", "麵", "頸鏈", "護士", "報紙"],
            "o": ["八爪魚", "橙", "水獺", "牛", "鴕鳥", "橄欖"]
        ]
        let tiers: [String: [String]] = [
            "k": ["core", "core", "core", "core", "core", "extra", "extra"],
            "l": ["core", "core", "core", "core", "core", "core", "extra"],
            "m": ["core", "core", "core", "core", "core", "core", "core"],
            "n": ["core", "core", "core", "core", "core", "core", "extra", "extra"],
            "o": ["core", "core", "core", "extra", "extra", "extra"]
        ]
        for letter in ["k", "l", "m", "n", "o"] {
            let entry = entries[letter]!
            let deck = bank.letters[letter]!.words!
            expectEqual(deck.map(\.word), words[letter]!, "\(letter) words")
            expectEqual(deck.map(\.glossZH), glosses[letter]!, "\(letter) glosses")
            expectEqual(deck.map(\.tier), tiers[letter]!, "\(letter) tiers")
            expectTrue((5...8).contains(deck.count), "\(letter): 5–8 words")
            expectEqual(deck.filter { $0.anchor == true }.map(\.word), [words[letter]![0]])
            expectEqual(entry["anchor"] as? String, words[letter]![0])
            expectEqual(entry["status"] as? String, "full")
            expectTrue(entry["candidates"] == nil && entry["anchor_gloss_zh"] == nil, "\(letter) is promoted like j")
            expectEqual(entry["rhyme_en"] as? [String], TapLetterCopy.mnemonic(letter))
            expectTrue(!(entry["hint_en"] as? String ?? "").isEmpty, "\(letter) hint")
            expectEqual((entry["strokes"] as! [String: Int])["lwt"], LatinGlyphs.strokes(Character(letter)).count)
            for word in deck {
                expectEqual(word.id, "\(letter).\(word.word)")
                expectEqual(word.imageID, "word.\(word.word)")
                expectEqual(word.voiceKey, "word.\(word.word)")
                expectEqual(word.highlight, [0, 1])
                expectTrue(word.glossZH.unicodeScalars.allSatisfy { (0x3400...0x9FFF).contains($0.value) }, "CJK gloss \(word.id)")
            }
            for word in entry["words"] as! [[String: Any]] {
                expectTrue(word["syllables"] is Int && word["theme"] is String && word["vehicle"] is Bool, "\(word["id"]!) fields")
            }
            // No Simplified-only character anywhere in the letter's entry (glosses, notes, hint, rhyme).
            let text = String(decoding: try JSONSerialization.data(withJSONObject: entry), as: UTF8.self)
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(letter): Simplified \(found)")
        }
        expectTrue((entries["k"]!["note"] as? String ?? "").contains("No knife or knee"), "the silent-k guard stays")
        // One emoji per pictured word; the gaps have none: no kayak (the canoe is not one), kettle or lamp emoji; the
        // minibus emoji reads as a van as much as a minibus (and van is v's anchor); the goal net reads as a goal; no
        // necklace (the beads are prayer beads); the health worker reads as a doctor; no ostrich emoji.
        let pictures = [
            "word.kite": "\u{1FA81}", "word.key": "\u{1F511}", "word.kangaroo": "\u{1F998}", "word.koala": "\u{1F428}",
            "word.kiwi": "\u{1F95D}",
            "word.lion": "\u{1F981}", "word.lorry": "\u{1F69B}", "word.leaf": "\u{1F341}", "word.lemon": "\u{1F34B}",
            "word.lollipop": "\u{1F36D}", "word.ladybird": "\u{1F41E}",
            "word.moon": "\u{1F319}", "word.monkey": "\u{1F412}", "word.mango": "\u{1F96D}", "word.milk": "\u{1F95B}",
            "word.mouse": "\u{1F42D}", "word.motorbike": "\u{1F3CD}\u{FE0F}",
            "word.nest": "\u{1FABA}", "word.nose": "\u{1F443}", "word.nut": "\u{1F330}", "word.noodles": "\u{1F35C}",
            "word.newspaper": "\u{1F4F0}",
            "word.octopus": "\u{1F419}", "word.orange": "\u{1F34A}", "word.otter": "\u{1F9A6}", "word.ox": "\u{1F402}",
            "word.olive": "\u{1FAD2}"
        ]
        let gaps = ["word.kettle", "word.kayak", "word.lamp", "word.minibus", "word.net", "word.necklace", "word.nurse",
                    "word.ostrich"]
        for (id, emoji) in pictures { expectEqual(LetterWordArtCatalog.pictures[id], emoji, id) }
        for id in gaps { expectFalse(LetterWordArtCatalog.contains(id), "\(id) is a recorded gap") }
        let klmno = ["k", "l", "m", "n", "o"].flatMap { bank.letters[$0]!.words! }
        expectEqual(Set(klmno.map(\.imageID)), Set(pictures.keys).union(gaps))
        // Every picture belongs to a word in the bank (no orphan art).
        let imageIDs = Set(bank.letters.values.flatMap { $0.words ?? [] }.map(\.imageID))
        expectTrue(Set(LetterWordArtCatalog.pictures.keys).isSubset(of: imageIDs), "every picture has a word")
        // Only pictured words are dealt: core words while learning, extras too once a letter is 熟緊.
        let learning: [String: [String]] = [
            "k": ["kite", "key", "kangaroo", "koala"], "l": ["lion", "lorry", "leaf", "lemon", "lollipop"],
            "m": ["moon", "monkey", "mango", "milk", "mouse", "motorbike"], "n": ["nest", "nose", "nut", "noodles"],
            "o": ["octopus", "orange", "otter"]
        ]
        let practising: [String: [String]] = [
            "k": ["kite", "key", "kangaroo", "koala", "kiwi"], "l": ["lion", "lorry", "leaf", "lemon", "lollipop", "ladybird"],
            "m": ["moon", "monkey", "mango", "milk", "mouse", "motorbike"], "n": ["nest", "nose", "nut", "noodles", "newspaper"],
            "o": ["octopus", "orange", "otter", "ox", "olive"]
        ]
        for letter in ["k", "l", "m", "n", "o"] {
            expectEqual(bank.usableWords(letter: letter, box: .learning, decks: .init()).map(\.word), learning[letter]!)
            expectEqual(bank.usableWords(letter: letter, box: .practising, decks: .init()).map(\.word), practising[letter]!)
            expectTrue(learning[letter]!.count >= 3, "\(letter): three pictured core words or more")
            let assets = LetterAvailability.assets(for: letter)
            expectTrue(assets.display && assets.trace && assets.judge && assets.guide && assets.mnemonic, "\(letter) assets")
            let capability = LetterAvailability.check(letter: letter, bank: bank, decks: .init())
            expectTrue(capability.canFind && capability.canWrite && capability.reason == nil, "\(letter) find and write")
            var decks = LetterWordDecks()
            for seed in 0..<20 {
                let pair = bank.deal(letter: letter, box: .learning, seed: "g3-\(seed)", decks: &decks, now: Date())
                expectEqual(pair.count, 2)
                expectFalse(pair[0].id == pair[1].id)
                expectTrue(pair.allSatisfy { LetterWordArtCatalog.contains($0.imageID) })
            }
            var fresh = LetterWordDecks()
            expectEqual(bank.deal(letter: letter, box: .learning, seed: "g3-first", decks: &fresh, now: Date()).first?.word,
                        words[letter]![0], "\(letter): the first deal leads with the pictured anchor")
        }
        // Additive confusables, each letter's bank list, on both boards; a k–o find board leads with them.
        let deals = try String(contentsOfFile: "Sources/VisaCore/LetterDeals.swift", encoding: .utf8)
        // G4 adds p–t after o, so the k–o run no longer ends the dictionary; it is still on both boards.
        expectEqual(deals.components(separatedBy: "\"j\":\"ig\", \"k\":\"hx\", \"l\":\"it\", \"m\":\"nw\", \"o\":\"cae\"").count, 3,
                    "additive k/l/m/o confusables on both boards")
        let code = ["k": "hx", "l": "it", "m": "nw", "o": "cae"]
        for (letter, look) in code { expectEqual((entries[letter]!["confusables"] as! [String]).joined(), look, "\(letter) confusables") }
        let legal = LetterAvailability.resolve(bank: bank, decks: .init()).filter { $0.value.canFind }.map(\.key)
        expectEqual(legal.sorted().joined(), "abcdefghijklmnopqrstuvwxyz") // G4 adds p–t, G5 u–z
        let leads = ["k": ["k", "h"], "l": ["l", "i"], "m": ["m", "n"], "n": ["n", "m", "h"], "o": ["o", "c", "a", "e"]]
        for (letter, lead) in leads {
            let board = LetterBoardBuilder.makeScoped(seed: "g3", target: letter, mirrorGuard: true, progress: .init(), legalLetters: legal)
            expectEqual(board?.letters.count, 5)
            expectEqual(board.map { Array($0.letters.prefix(lead.count)) }, lead, "\(letter) board leads with its look-alikes")
        }
    }

    /// G4 (Carter's brief t474u, 2026-12-17): q and r become full decks (anchors and the bank's candidates first; q also
    /// gets question and quail) and p, s and t keep their twelve words each, all with Hong Kong Traditional glosses. A word
    /// is pictured only by an emoji that shows it; a word with none is a recorded gap and is never dealt. q keeps two
    /// pictured core words (queen, question) and p, r, s and t at least four, so all five are ready to find and write. Each
    /// find board leads with the letter's look-alikes from the bank, and the mirror guard still keeps b, d and q (or p) off
    /// a fresh p (or q) board.
    func testG4WordsArtAndAvailability() throws {
        let url = URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json")
        let bank = try LetterWordBank.load(url: url)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
        let entries = raw["letters"] as! [String: [String: Any]]
        let fixture = URL(fileURLWithPath: "Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        expectTrue(simplified.count > 2_000)
        let words: [String: [String]] = [
            "p": ["pig", "panda", "penguin", "pencil", "pizza", "pear", "puppy", "pumpkin", "police car", "potato", "parrot", "plane"],
            "q": ["queen", "quilt", "question", "quail", "quad bike"],
            "r": ["rabbit", "rocket", "robot", "rainbow", "ring", "roller"],
            "s": ["sun", "sock", "sofa", "seal", "sandwich", "soap", "sausage", "sailboat", "seesaw", "submarine", "scooter", "snail"],
            "t": ["taxi", "teddy", "tent", "tomato", "table", "tap", "toes", "turtle", "tow truck", "tram", "train", "tiger"]
        ]
        let glosses: [String: [String]] = [
            "p": ["豬", "熊貓", "企鵝", "鉛筆", "薄餅", "啤梨", "狗仔", "南瓜", "警車", "薯仔", "鸚鵡", "飛機"],
            "q": ["女王", "棉被", "問題", "鵪鶉", "沙灘車"],
            "r": ["兔仔", "火箭", "機械人", "彩虹", "戒指", "壓路機"],
            "s": ["太陽", "襪", "梳化", "海豹", "三文治", "番梘", "香腸", "帆船", "蹺蹺板", "潛水艇", "滑板車", "蝸牛"],
            "t": ["的士", "啤啤熊", "帳篷", "番茄", "枱", "水喉", "腳趾", "烏龜", "拖車", "電車（叮叮）", "火車", "老虎"]
        ]
        func tiers(core: Int, of total: Int) -> [String] {
            Array(repeating: "core", count: core) + Array(repeating: "extra", count: total - core)
        }
        let tier: [String: [String]] = ["p": tiers(core: 10, of: 12), "q": tiers(core: 3, of: 5), "r": tiers(core: 5, of: 6),
                                        "s": tiers(core: 8, of: 12), "t": tiers(core: 9, of: 12)]
        for letter in ["p", "q", "r", "s", "t"] {
            let entry = entries[letter]!
            let deck = bank.letters[letter]!.words!
            expectEqual(deck.map(\.word), words[letter]!, "\(letter) words")
            expectEqual(deck.map(\.glossZH), glosses[letter]!, "\(letter) glosses")
            expectEqual(deck.map(\.tier), tier[letter]!, "\(letter) tiers")
            expectTrue((5...12).contains(deck.count), "\(letter): 5–12 words (design §7.1)")
            expectEqual(deck.filter { $0.anchor == true }.map(\.word), [words[letter]![0]])
            expectEqual(entry["anchor"] as? String, words[letter]![0])
            expectEqual(entry["status"] as? String, "full")
            expectTrue(entry["candidates"] == nil && entry["anchor_gloss_zh"] == nil, "\(letter) is promoted like k–o")
            expectEqual(entry["rhyme_en"] as? [String], TapLetterCopy.mnemonic(letter))
            expectTrue(!(entry["hint_en"] as? String ?? "").isEmpty, "\(letter) hint")
            expectEqual((entry["strokes"] as! [String: Int])["lwt"], LatinGlyphs.strokes(Character(letter)).count)
            for word in deck {
                let key = word.word.replacingOccurrences(of: " ", with: "")
                expectEqual(word.id, "\(letter).\(key)")
                expectEqual(word.imageID, "word.\(key)")
                expectEqual(word.voiceKey, "word.\(key)")
                expectEqual(word.highlight, [0, 1])
                // CJK ideographs only (t's tram keeps its full-width brackets: 電車（叮叮）).
                expectTrue(word.glossZH.unicodeScalars.allSatisfy { (0x3400...0x9FFF).contains($0.value) || $0 == "（" || $0 == "）" },
                           "CJK gloss \(word.id)")
            }
            for word in entry["words"] as! [[String: Any]] {
                expectTrue(word["syllables"] is Int && word["theme"] is String && word["vehicle"] is Bool, "\(word["id"]!) fields")
            }
            // No Simplified-only character anywhere in the letter's entry (glosses, notes, hint, rhyme).
            let text = String(decoding: try JSONSerialization.data(withJSONObject: entry), as: UTF8.self)
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(letter): Simplified \(found)")
        }
        // One emoji per pictured word. The gaps have none: puppy (the dog face reads as a dog, d's anchor), pumpkin (only a
        // carved lantern), plane (the aeroplane already pictures j's jet), quilt, quail and quad bike (no emoji), roller (no
        // road roller), sausage (the hot dog reads as a hot dog), sailboat (the sailboat already pictures b's boat), seesaw
        // and submarine (no emoji), table (none), tap (the potable-water sign reads as drinking water), toes (the foot
        // already pictures a's ankle), tow truck (none) and tram (the tram car reads as a train as much as a tram).
        let pictures = [
            "word.pig": "\u{1F437}", "word.panda": "\u{1F43C}", "word.penguin": "\u{1F427}", "word.pencil": "\u{270F}\u{FE0F}",
            "word.pizza": "\u{1F355}", "word.pear": "\u{1F350}", "word.policecar": "\u{1F693}", "word.potato": "\u{1F954}",
            "word.parrot": "\u{1F99C}",
            "word.queen": "\u{1F478}", "word.question": "\u{2753}",
            "word.rabbit": "\u{1F407}", "word.rocket": "\u{1F680}", "word.robot": "\u{1F916}", "word.rainbow": "\u{1F308}",
            "word.ring": "\u{1F48D}",
            "word.sun": "\u{2600}\u{FE0F}", "word.sock": "\u{1F9E6}", "word.sofa": "\u{1F6CB}\u{FE0F}", "word.seal": "\u{1F9AD}",
            "word.sandwich": "\u{1F96A}", "word.soap": "\u{1F9FC}", "word.scooter": "\u{1F6F4}", "word.snail": "\u{1F40C}",
            "word.taxi": "\u{1F695}", "word.teddy": "\u{1F9F8}", "word.tent": "\u{26FA}\u{FE0F}", "word.tomato": "\u{1F345}",
            "word.turtle": "\u{1F422}", "word.train": "\u{1F686}", "word.tiger": "\u{1F42F}"
        ]
        let gaps = ["word.puppy", "word.pumpkin", "word.plane", "word.quilt", "word.quail", "word.quadbike", "word.roller",
                    "word.sausage", "word.sailboat", "word.seesaw", "word.submarine", "word.table", "word.tap", "word.toes",
                    "word.towtruck", "word.tram"]
        for (id, emoji) in pictures { expectEqual(LetterWordArtCatalog.pictures[id], emoji, id) }
        for id in gaps { expectFalse(LetterWordArtCatalog.contains(id), "\(id) is a recorded gap") }
        let pqrst = ["p", "q", "r", "s", "t"].flatMap { bank.letters[$0]!.words! }
        expectEqual(Set(pqrst.map(\.imageID)), Set(pictures.keys).union(gaps))
        // No emoji stands for two words (the one older pair, digger and excavator, is left as it was), and every picture
        // belongs to a word in the bank.
        var owners: [String: [String]] = [:]
        for (id, emoji) in LetterWordArtCatalog.pictures { owners[emoji, default: []].append(id) }
        expectEqual(owners.filter { $0.value.count > 1 }.mapValues { $0.sorted() }, ["\u{1F69C}": ["word.digger", "word.excavator"]])
        let imageIDs = Set(bank.letters.values.flatMap { $0.words ?? [] }.map(\.imageID))
        expectTrue(Set(LetterWordArtCatalog.pictures.keys).isSubset(of: imageIDs), "every picture has a word")
        // Only pictured words are dealt: core words while learning, extras too once a letter is 熟緊.
        let learning: [String: [String]] = [
            "p": ["pig", "panda", "penguin", "pencil", "pizza", "pear", "police car", "potato"], "q": ["queen", "question"],
            "r": ["rabbit", "rocket", "robot", "rainbow", "ring"], "s": ["sun", "sock", "sofa", "seal", "sandwich", "soap"],
            "t": ["taxi", "teddy", "tent", "tomato", "turtle"]
        ]
        let practising: [String: [String]] = [
            "p": learning["p"]! + ["parrot"], "q": learning["q"]!, "r": learning["r"]!,
            "s": learning["s"]! + ["scooter", "snail"], "t": learning["t"]! + ["train", "tiger"]
        ]
        for letter in ["p", "q", "r", "s", "t"] {
            expectEqual(bank.usableWords(letter: letter, box: .learning, decks: .init()).map(\.word), learning[letter]!)
            expectEqual(bank.usableWords(letter: letter, box: .practising, decks: .init()).map(\.word), practising[letter]!)
            expectTrue(learning[letter]!.count >= (letter == "q" ? 2 : 4), "\(letter): enough pictured core words")
            let assets = LetterAvailability.assets(for: letter)
            expectTrue(assets.display && assets.trace && assets.judge && assets.guide && assets.mnemonic, "\(letter) assets")
            let capability = LetterAvailability.check(letter: letter, bank: bank, decks: .init())
            expectTrue(capability.canFind && capability.canWrite && capability.reason == nil, "\(letter) find and write")
            var decks = LetterWordDecks()
            for seed in 0..<20 {
                let pair = bank.deal(letter: letter, box: .learning, seed: "g4-\(seed)", decks: &decks, now: Date())
                expectEqual(pair.count, 2)
                expectFalse(pair[0].id == pair[1].id)
                expectTrue(pair.allSatisfy { LetterWordArtCatalog.contains($0.imageID) })
            }
            var fresh = LetterWordDecks()
            expectEqual(bank.deal(letter: letter, box: .learning, seed: "g4-first", decks: &fresh, now: Date()).first?.word,
                        words[letter]![0], "\(letter): the first deal leads with the pictured anchor")
        }
        // q has exactly the two pictured core words a deck needs, so neither can be hidden (as on i); p can lose one.
        var hiding = LetterWordDecks()
        expectFalse(hiding.hide("q.queen", for: "q", bank: bank))
        expectTrue(hiding.hide("p.pig", for: "p", bank: bank))
        // Additive confusables, each letter's bank list, on both boards.
        let deals = try String(contentsOfFile: "Sources/VisaCore/LetterDeals.swift", encoding: .utf8)
        // G5 adds v–z after t, so the p–t run no longer ends the dictionary; it is still on both boards.
        expectEqual(deals.components(separatedBy: "\"o\":\"cae\", \"p\":\"qbdg\", \"q\":\"pgd\", \"r\":\"n\", \"s\":\"zc\", \"t\":\"flij\"").count, 3,
                    "additive p–t confusables on both boards")
        let code = ["p": "qbdg", "q": "pgd", "r": "n", "s": "zc", "t": "flij"]
        for (letter, look) in code { expectEqual((entries[letter]!["confusables"] as! [String]).joined(), look, "\(letter) confusables") }
        let legal = LetterAvailability.resolve(bank: bank, decks: .init()).filter { $0.value.canFind }.map(\.key)
        expectEqual(legal.sorted().joined(), "abcdefghijklmnopqrstuvwxyz") // G5 adds u–z
        // A fresh p–t find board leads with its legal look-alikes. The mirror guard keeps q, b and d off a fresh p board
        // (p, b and d off q) until the letter has a clean round; z is legal since G5, so s leads with z, then c.
        let guarded = ["p": ["p", "g"], "q": ["q", "g"], "r": ["r", "n"], "s": ["s", "z", "c"], "t": ["t", "f", "l", "i", "j"]]
        for (letter, lead) in guarded {
            let board = LetterBoardBuilder.makeScoped(seed: "g4", target: letter, mirrorGuard: true, progress: .init(), legalLetters: legal)
            expectEqual(board?.letters.count, 5)
            expectEqual(board.map { Array($0.letters.prefix(lead.count)) }, lead, "\(letter) board leads with its look-alikes")
        }
        let open = ["p": ["p", "q", "b", "d", "g"], "q": ["q", "p", "g", "d", "a"]]
        for (letter, letters) in open {
            let fresh = LetterBoardBuilder.makeScoped(seed: "g4", target: letter, mirrorGuard: true, progress: .init(), legalLetters: legal)
            let partners = Set(letter == "p" ? ["q", "b", "d"] : ["p", "b", "d"])
            expectTrue(fresh.map { Set($0.letters).isDisjoint(with: partners) } == true, "\(letter): no mirror partner on a fresh board")
            var state = LetterState()
            state.cleanRounds = 1
            var clean = LetterProgress()
            clean.letters[letter] = state
            let afterClean = LetterBoardBuilder.makeScoped(seed: "g4", target: letter, mirrorGuard: true, progress: clean, legalLetters: legal)
            expectEqual(afterClean?.letters, letters, "\(letter): look-alikes after a clean round")
            let unguarded = LetterBoardBuilder.makeScoped(seed: "g4", target: letter, mirrorGuard: false, progress: .init(), legalLetters: legal)
            expectEqual(unguarded?.letters, letters, "\(letter): look-alikes with the guard off")
        }
    }

    /// G5 (Carter's brief t474u, 2026-12-17): u, v, w, x, y and z become full decks, so every letter a–z can be found and
    /// written. Anchors (design §7.3) and the bank's candidates come first; each letter has the design's 5–12 words, all
    /// with Hong Kong Traditional glosses. A word is pictured only by an emoji that shows it, with no text or digit in the
    /// picture (bank rule); a word with none is a recorded gap and is never dealt. Every x word has its x at the end, where
    /// the card draws the glyph; fox, ox and taxi stay the f, o and t words (one picture and voice key per word). u, y
    /// and z keep exactly two pictured core words, so neither can be hidden. Each find board leads with the letter's
    /// look-alikes, and the mirror guard keeps n off a fresh u board and m off a fresh w board.
    func testG5WordsArtAndAvailability() throws {
        let url = URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json")
        let bank = try LetterWordBank.load(url: url)
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
        let entries = raw["letters"] as! [String: [String: Any]]
        let fixture = URL(fileURLWithPath: "Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        expectTrue(simplified.count > 2_000)
        let words: [String: [String]] = [
            "u": ["umbrella", "up", "under", "upside down", "uncle"],
            "v": ["van", "violin", "vase", "vest", "vacuum"],
            "w": ["window", "watch", "worm", "watermelon", "wagon", "waffle", "whale"],
            "x": ["box", "six", "toolbox", "lunchbox", "postbox"],
            "y": ["yo-yo", "yogurt", "yolk", "yawn", "yacht", "yak"],
            "z": ["zebra", "zip", "zoo", "zigzag", "zebra crossing"]
        ]
        let glosses: [String: [String]] = [
            "u": ["雨遮", "上面", "下面", "倒轉", "叔叔"],
            "v": ["客貨車", "小提琴", "花樽", "背心", "吸塵機"],
            "w": ["窗", "手錶", "蚯蚓", "西瓜", "手拉車", "格仔餅", "鯨魚"],
            "x": ["盒", "六", "工具箱", "飯盒", "郵筒"],
            "y": ["搖搖", "乳酪", "蛋黃", "打喊露", "遊艇", "犛牛"],
            "z": ["斑馬", "拉鏈", "動物園", "之字形", "斑馬線"]
        ]
        func tiers(core: Int, of total: Int) -> [String] {
            Array(repeating: "core", count: core) + Array(repeating: "extra", count: total - core)
        }
        let tier: [String: [String]] = ["u": tiers(core: 4, of: 5), "v": tiers(core: 4, of: 5), "w": tiers(core: 6, of: 7),
                                        "x": tiers(core: 4, of: 5), "y": tiers(core: 4, of: 6), "z": tiers(core: 3, of: 5)]
        for letter in ["u", "v", "w", "x", "y", "z"] {
            let entry = entries[letter]!
            let deck = bank.letters[letter]!.words!
            expectEqual(deck.map(\.word), words[letter]!, "\(letter) words")
            expectEqual(deck.map(\.glossZH), glosses[letter]!, "\(letter) glosses")
            expectEqual(deck.map(\.tier), tier[letter]!, "\(letter) tiers")
            expectTrue((5...12).contains(deck.count), "\(letter): 5–12 words (design §7.1)")
            expectEqual(deck.filter { $0.anchor == true }.map(\.word), [words[letter]![0]])
            expectEqual(entry["anchor"] as? String, words[letter]![0])
            expectEqual(entry["status"] as? String, "full")
            expectTrue(entry["candidates"] == nil && entry["anchor_gloss_zh"] == nil && entry["anchor_highlight"] == nil,
                       "\(letter) is promoted like k–t")
            expectEqual(entry["rhyme_en"] as? [String], TapLetterCopy.mnemonic(letter))
            expectTrue(!(entry["hint_en"] as? String ?? "").isEmpty, "\(letter) hint")
            expectEqual((entry["strokes"] as! [String: Int])["lwt"], LatinGlyphs.strokes(Character(letter)).count)
            for word in deck {
                let key = word.word.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "")
                expectEqual(word.id, "\(letter).\(key)")
                expectEqual(word.imageID, "word.\(key)")
                expectEqual(word.voiceKey, "word.\(key)")
                // The target letter is highlighted where it is: first, except x, at the end of each x word.
                expectEqual(word.highlight, [letter == "x" ? word.word.count - 1 : 0, 1])
                expectTrue(word.glossZH.unicodeScalars.allSatisfy { (0x3400...0x9FFF).contains($0.value) }, "CJK gloss \(word.id)")
            }
            for word in entry["words"] as! [[String: Any]] {
                expectTrue(word["syllables"] is Int && word["theme"] is String && word["vehicle"] is Bool, "\(word["id"]!) fields")
            }
            // No Simplified-only character anywhere in the letter's entry (glosses, notes, hint, rhyme).
            let text = String(decoding: try JSONSerialization.data(withJSONObject: entry), as: UTF8.self)
            let found = text.filter { simplified.contains($0) }
            expectTrue(found.isEmpty, "\(letter): Simplified \(found)")
        }
        // One emoji per pictured word. The gaps have none: up and under (an arrow reads as arrow, an a word), uncle, vase
        // (the amphora reads as a jug), vacuum, wagon (the railway car reads as a train), six (no digits in pictures),
        // yogurt, yolk (the fried egg reads as egg, the e anchor), yacht (the motor boat reads as b's boat), yak (the
        // water buffalo is not a yak), zoo, zigzag and zebra crossing.
        let pictures = [
            "word.umbrella": "\u{2602}\u{FE0F}", "word.upsidedown": "\u{1F643}",
            "word.van": "\u{1F690}", "word.violin": "\u{1F3BB}", "word.vest": "\u{1F9BA}",
            "word.window": "\u{1FA9F}", "word.watch": "\u{231A}\u{FE0F}", "word.worm": "\u{1FAB1}", "word.watermelon": "\u{1F349}",
            "word.waffle": "\u{1F9C7}", "word.whale": "\u{1F433}",
            "word.box": "\u{1F4E6}", "word.toolbox": "\u{1F9F0}", "word.lunchbox": "\u{1F371}", "word.postbox": "\u{1F4EE}",
            "word.yoyo": "\u{1FA80}", "word.yawn": "\u{1F971}",
            "word.zebra": "\u{1F993}", "word.zip": "\u{1F910}"
        ]
        let gaps = ["word.up", "word.under", "word.uncle", "word.vase", "word.vacuum", "word.wagon", "word.six", "word.yogurt",
                    "word.yolk", "word.yacht", "word.yak", "word.zoo", "word.zigzag", "word.zebracrossing"]
        for (id, emoji) in pictures { expectEqual(LetterWordArtCatalog.pictures[id], emoji, id) }
        for id in gaps { expectFalse(LetterWordArtCatalog.contains(id), "\(id) is a recorded gap") }
        let uvwxyz = ["u", "v", "w", "x", "y", "z"].flatMap { bank.letters[$0]!.words! }
        expectEqual(Set(uvwxyz.map(\.imageID)), Set(pictures.keys).union(gaps))
        // No new picture is a digit, keycap or lettered symbol (bank rule: no text or digits in a picture).
        for (id, emoji) in pictures {
            expectFalse(emoji.unicodeScalars.contains { $0.value == 0x20E3 || (0x30...0x39).contains($0.value)
                || (0x1F170...0x1F1FF).contains($0.value) }, "\(id) has no digit or lettering")
        }
        // No emoji stands for two words (the one older pair, digger and excavator, is left as it was), and every picture
        // belongs to a word in the bank.
        var owners: [String: [String]] = [:]
        for (id, emoji) in LetterWordArtCatalog.pictures { owners[emoji, default: []].append(id) }
        expectEqual(owners.filter { $0.value.count > 1 }.mapValues { $0.sorted() }, ["\u{1F69C}": ["word.digger", "word.excavator"]])
        let imageIDs = Set(bank.letters.values.flatMap { $0.words ?? [] }.map(\.imageID))
        expectTrue(Set(LetterWordArtCatalog.pictures.keys).isSubset(of: imageIDs), "every picture has a word")
        // fox, ox and taxi stay the f, o and t words: x does not repeat them (each picture and voice key is used once).
        for (letter, word) in [("f", "fox"), ("o", "ox"), ("t", "taxi")] {
            expectEqual(bank.letters[letter]!.words!.filter { $0.word == word }.count, 1, "\(word) is \(letter)'s")
            expectFalse(bank.letters["x"]!.words!.contains { $0.word == word }, "\(word) is not repeated under x")
        }
        // The flipped card draws the glyph where the highlight is (x at the end of box, in the middle of taxi); every
        // other word keeps the glyph first and the rest of the word after it, as before G5.
        let box = bank.letters["x"]!.words![0]
        expectEqual(box.cardText.before, "bo")
        expectEqual(box.cardText.after, "")
        let taxi = try JSONDecoder().decode(LetterWord.self, from: Data(#"{"id": "x.taxi", "word": "taxi", "tier": "core", "image_id": "word.taxi", "voice_key": "word.taxi", "gloss_zh": "的士", "highlight": [2, 1]}"#.utf8))
        expectEqual(taxi.cardText.before, "ta")
        expectEqual(taxi.cardText.after, "i")
        for word in bank.letters.values.flatMap({ $0.words ?? [] }) {
            let chars = Array(word.word)
            expectEqual(word.cardText.before + String(chars[word.highlight[0]]) + word.cardText.after, word.word)
            if word.highlight[0] == 0 {
                expectEqual(word.cardText.before, "")
                expectEqual(word.cardText.after, String(word.word.dropFirst()))
            }
        }
        for path in ["Sources/VisaGames/TapLetterBoardView.swift", "Sources/VisaGames/TapLetterWriteBoardView.swift"] {
            let view = try String(contentsOfFile: path, encoding: .utf8)
            expectTrue(view.contains("let text = word.cardText") && !view.contains("word.word.dropFirst()"), "\(path) uses cardText")
            expectTrue(view.contains("if !text.before.isEmpty { CanvasText(text.before, size: ")
                       && view.contains("if !text.after.isEmpty { CanvasText(text.after, size: "), "\(path) draws both sides")
        }
        // Only pictured words are dealt: core words while learning, extras too once a letter is 熟緊.
        let learning: [String: [String]] = [
            "u": ["umbrella", "upside down"], "v": ["van", "violin", "vest"],
            "w": ["window", "watch", "worm", "watermelon", "waffle"], "x": ["box", "toolbox", "lunchbox"],
            "y": ["yo-yo", "yawn"], "z": ["zebra", "zip"]
        ]
        let practising: [String: [String]] = [
            "u": learning["u"]!, "v": learning["v"]!, "w": learning["w"]! + ["whale"], "x": learning["x"]! + ["postbox"],
            "y": learning["y"]!, "z": learning["z"]!
        ]
        for letter in ["u", "v", "w", "x", "y", "z"] {
            expectEqual(bank.usableWords(letter: letter, box: .learning, decks: .init()).map(\.word), learning[letter]!)
            expectEqual(bank.usableWords(letter: letter, box: .practising, decks: .init()).map(\.word), practising[letter]!)
            expectTrue(learning[letter]!.count >= 2, "\(letter): enough pictured core words")
            let assets = LetterAvailability.assets(for: letter)
            expectTrue(assets.display && assets.trace && assets.judge && assets.guide && assets.mnemonic, "\(letter) assets")
            let capability = LetterAvailability.check(letter: letter, bank: bank, decks: .init())
            expectTrue(capability.canFind && capability.canWrite && capability.reason == nil, "\(letter) find and write")
            var decks = LetterWordDecks()
            for seed in 0..<20 {
                let pair = bank.deal(letter: letter, box: .learning, seed: "g5-\(seed)", decks: &decks, now: Date())
                expectEqual(pair.count, 2)
                expectFalse(pair[0].id == pair[1].id)
                expectTrue(pair.allSatisfy { LetterWordArtCatalog.contains($0.imageID) })
            }
            var fresh = LetterWordDecks()
            expectEqual(bank.deal(letter: letter, box: .learning, seed: "g5-first", decks: &fresh, now: Date()).first?.word,
                        words[letter]![0], "\(letter): the first deal leads with the pictured anchor")
        }
        // All 26 letters a–z can now be found and written with the shipped bank and assets.
        let readiness = LetterAvailability.resolve(bank: bank, decks: .init())
        expectEqual(readiness.count, 26)
        expectEqual(readiness.filter { $0.value.canFind && $0.value.canWrite }.keys.sorted().joined(), "abcdefghijklmnopqrstuvwxyz")
        expectEqual(bank.letters.values.filter { $0.status != "full" }.count, 0, "no anchor-only letter left")
        // u, y and z have exactly the two pictured core words a deck needs, so neither can be hidden (as on q); w can lose one.
        var hiding = LetterWordDecks()
        for (letter, id) in [("u", "u.umbrella"), ("u", "u.upsidedown"), ("y", "y.yoyo"), ("y", "y.yawn"), ("z", "z.zebra"), ("z", "z.zip")] {
            expectFalse(hiding.hide(id, for: letter, bank: bank), "\(id) cannot be hidden")
        }
        expectTrue(hiding.hide("w.window", for: "w", bank: bank))
        // Additive confusables, each letter's bank list, on both boards (u's n and v were already there).
        let deals = try String(contentsOfFile: "Sources/VisaCore/LetterDeals.swift", encoding: .utf8)
        expectEqual(deals.components(separatedBy: "\"t\":\"flij\", \"v\":\"uwy\", \"w\":\"mv\", \"x\":\"k\", \"y\":\"vgj\", \"z\":\"s\"]").count, 3,
                    "additive v–z confusables on both boards")
        expectEqual(deals.components(separatedBy: "\"u\":\"nv\"").count, 3)
        let code = ["u": "nv", "v": "uwy", "w": "mv", "x": "k", "y": "vgj", "z": "s"]
        for (letter, look) in code { expectEqual((entries[letter]!["confusables"] as! [String]).joined(), look, "\(letter) confusables") }
        let legal = readiness.filter { $0.value.canFind }.map(\.key)
        expectEqual(legal.sorted().joined(), "abcdefghijklmnopqrstuvwxyz")
        // A fresh u–z find board leads with its look-alikes. The mirror guard keeps n off a fresh u board and m off a fresh
        // w board until the letter has a clean round.
        let guarded = ["u": ["u", "v"], "v": ["v", "u", "w", "y"], "w": ["w", "v"], "x": ["x", "k"], "y": ["y", "v", "g", "j"],
                       "z": ["z", "s"]]
        for (letter, lead) in guarded {
            let board = LetterBoardBuilder.makeScoped(seed: "g5", target: letter, mirrorGuard: true, progress: .init(), legalLetters: legal)
            expectEqual(board?.letters.count, 5)
            expectEqual(board.map { Array($0.letters.prefix(lead.count)) }, lead, "\(letter) board leads with its look-alikes")
        }
        let open = ["u": ["u", "n", "v", "a", "b"], "w": ["w", "m", "v", "a", "b"]]
        for (letter, letters) in open {
            let fresh = LetterBoardBuilder.makeScoped(seed: "g5", target: letter, mirrorGuard: true, progress: .init(), legalLetters: legal)
            let partner = letter == "u" ? "n" : "m"
            expectTrue(fresh.map { !$0.letters.contains(partner) } == true, "\(letter): no mirror partner on a fresh board")
            var state = LetterState()
            state.cleanRounds = 1
            var clean = LetterProgress()
            clean.letters[letter] = state
            let afterClean = LetterBoardBuilder.makeScoped(seed: "g5", target: letter, mirrorGuard: true, progress: clean, legalLetters: legal)
            expectEqual(afterClean?.letters, letters, "\(letter): look-alikes after a clean round")
            let unguarded = LetterBoardBuilder.makeScoped(seed: "g5", target: letter, mirrorGuard: false, progress: .init(), legalLetters: legal)
            expectEqual(unguarded?.letters, letters, "\(letter): look-alikes with the guard off")
        }
    }
}
