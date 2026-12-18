import Foundation
import VisaCore

final class TapLetterBoardTests {
    func testTwoTargetsAndPerCardPenalty() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        let deal = TapLetterGenerator.make(seed: "letter-ui", n: 1, settings: .defaults,
            progress: LetterProgress(), decks: LetterWordDecks(), bank: bank, now: Date())!
        var board = TapLetterBoard(deal: deal)
        expectEqual(board.remaining, 2)
        let wrong = (0..<10).first { !deal.board.targetCards.contains($0) }!
        expectEqual(board.tap(wrong, at: 1), .miss)
        expectEqual(board.misses, 1)
        expectEqual(board.tap(wrong, at: 1.5), .knownWrongRetap)
        expectEqual(board.misses, 1)
        expectEqual(board.tap(deal.board.targetCards[0], at: 2), .found)
        expectEqual(board.tap(deal.board.targetCards[0], at: 2.2), .doubleTapIgnored)
        expectEqual(board.tap(deal.board.targetCards[0], at: 2.5), .foundRetap)
        expectEqual(board.remaining, 1)
        expectEqual(board.tap(deal.board.targetCards[1], at: 3), .allFound)
        expectEqual(board.remaining, 0)
    }

    func testCopyAndRegistration() {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let rounds = LetterRoundIndexStore(defaults: defaults)
        expectEqual(rounds.load(), 0)
        rounds.save(4)
        expectEqual(rounds.load(), 4)
        rounds.save(-3)
        expectEqual(rounds.load(), 0)
        expectEqual(TapLetterCopy.remaining(2), "2 more to find")
        expectEqual(TapLetterCopy.remaining(1), "1 more to find")
        expectEqual(TapLetterCopy.remaining(0), "All found!")
        expectEqual(TapLetterCopy.hint("a"), "Here's an a!")
        expectEqual(TapLetterCopy.hint("d"), "Here's a d!")
        expectEqual(ActivityKind.tapLetterAll.parentCardTitle, "英文字母 ABC · 翻字卡")
        expectEqual(ActivityKind.tapLetterAll.parentCardEnglish, "Letters ABC · Find & flip")
        expectEqual(ActivityKind.tapLetterAll.tapLetterLevel, .l1)
        expectTrue(ActivityCatalog.playableKinds.contains(.tapLetterAll))
        expectTrue(ActivityCatalog.defaultOffKinds.contains(.tapLetterAll))
        expectEqual(ActivityKind.tapLetterWrite.parentCardTitle, "英文字母 ABC · 搵完寫")
        expectEqual(ActivityKind.tapLetterWrite.parentCardEnglish, "Letters ABC · Find & write")
        expectEqual(ActivityKind.tapLetterWrite.tapLetterLevel, .l2)
        expectTrue(ActivityCatalog.playableKinds.contains(.tapLetterWrite))
        expectTrue(ActivityCatalog.defaultOffKinds.contains(.tapLetterWrite))
    }
}

extension TapLetterBoardTests {
    func testLatinRevealTimingAndWritingGuides() {
        for letter in "abcde" {
            guard let glyph = StrokeGlyph.latin(letter) else { expectTrue(false, "Latin glyph"); continue }
            for dosage in StrokeOrderDosage.allCases {
                let timeline = StrokeOrderTimeline(glyph: glyph, dosage: dosage)
                expectTrue(timeline.duration > 0)
                let reveal = StrokeOrderReveal(dosage: dosage, duration: timeline.duration, startAt: 10.2)
                let finish = reveal.finishDelay(now: 10, minimum: 2.4, flash: 0.8)
                expectTrue(finish >= timeline.duration + 0.9)
                expectTrue(finish > timeline.duration, "stamp waits for the full pen timeline")
                expectTrue(reveal.writing(now: 10.2))
                expectFalse(reveal.writing(now: 10.2 + timeline.duration))
            }
            let teach = StrokeOrderTimeline(glyph: glyph, dosage: .teach)
            let glance = StrokeOrderTimeline(glyph: glyph, dosage: .glance)
            expectTrue(teach.duration > glance.duration)
        }
        expectEqual(StrokeOrderPlan.star1(setting: .remind, learned: false), .remind)
        expectEqual(StrokeOrderPlan.star1(setting: .remind, learned: true), .glance)
        expectEqual(StrokeOrderPlan.star1(setting: .off, learned: false), nil)
    }

    func testWritePhaseAndCopy() throws {
        let bank = try LetterWordBank.load(url: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))
        let deal = TapLetterGenerator.make(seed: "letter-write", n: 1, settings: .defaults,
            progress: LetterProgress(), decks: LetterWordDecks(), bank: bank, now: Date())!
        var round = TapLetterWriteRound(deal: deal)
        expectEqual(round.phase, .finding)
        expectEqual(round.tap(deal.board.targetCards[0], at: 1), .found)
        expectEqual(round.tap(deal.board.targetCards[1], at: 2), .allFound)
        expectEqual(round.phase, .transition)
        expectTrue(!round.canStamp)
        expectEqual(round.phase, .transition)
        expectEqual(round.tap(deal.board.targetCards[0], at: 3), .ignored)
        round.beginWriting()
        expectEqual(round.phase, .writing)
        expectTrue(round.endDemoNoPaint())
        expectEqual(round.trace.progress, 0)
        expectTrue(!round.canStamp)
        var clock = 3.0
        var attempts = 0
        while !round.canStamp && attempts < round.trace.shapes[0].strokes.count + 2 {
            attempts += 1
            guard let path = round.trace.currentPath else { break }
            var trace = round.trace
            clock += 0.1
            _ = trace.penDown(at: path.start, now: clock)
            round.acceptTrace(trace)
            var distance = 0.0
            while distance <= path.length + 16 && !round.canStamp {
                trace = round.trace
                clock += 0.02
                _ = trace.penMove(to: path.point(at: min(distance, path.length)), now: clock)
                round.acceptTrace(trace)
                distance += 6
            }
            trace = round.trace
            trace.penUp()
            round.acceptTrace(trace)
        }
        expectTrue(round.canStamp)
        expectEqual(round.phase, .done)
        expectEqual(round.board.misses, 0)
        expectEqual(TapLetterCopy.writePrompt("d"), "Now write d!")
        expectEqual(TapLetterCopy.writeDone("d"), "You wrote d!")
        expectEqual(TapLetterCopy.cueDownAgain, "Stop! Now straight down!")
        expectEqual(TapLetterCopy.mnemonic("e"), ["Across the middle…", "Then round like a c!"])
        expectEqual(TapLetterCopy.mnemonic("f"), ["Over the top and down…", "Now cross it!"])
        expectEqual(TapLetterCopy.mnemonic("g"), ["Round like a c…", "Up, stop!", "Down, and curl back!"])
        expectEqual(TapLetterCopy.mnemonic("h"), ["Down from the top…", "Back up, stop!", "Over the hill and down!"])
        expectEqual(TapLetterCopy.mnemonic("i"), ["Straight down!", "Now the dot!"])
        expectEqual(TapLetterCopy.mnemonic("j"), ["Straight down…", "Down low, and curl back!", "Now the dot!"])
        // G3: k, n and o are the design's rhymes (letter-tap §8.4); l and m are their guide lines (guide §9).
        expectEqual(TapLetterCopy.mnemonic("k"), ["Down from the top!", "Kick in, kick out!"])
        expectEqual(TapLetterCopy.mnemonic("l"), ["Straight down from the top!"])
        expectEqual(TapLetterCopy.mnemonic("m"), ["Down, stop!", "Back up, over the hill…", "Back up, over again!"])
        expectEqual(TapLetterCopy.mnemonic("n"), ["Down…", "Back up, stop!", "Over the hill and down!"])
        expectEqual(TapLetterCopy.mnemonic("o"), ["Start at the top…", "Round and close it!"])
        // G4: p, s and t are the design's rhymes (letter-tap §8.4); q is g's rhyme with q's flick and r is n's with a
        // little hill (guide §9).
        expectEqual(TapLetterCopy.mnemonic("p"), ["Dive down to the bottom…", "Back up, stop!", "Round the tummy!"])
        expectEqual(TapLetterCopy.mnemonic("q"), ["Round like a c…", "Up, stop!", "Down, and flick!"])
        expectEqual(TapLetterCopy.mnemonic("r"), ["Down…", "Back up, stop!", "Over a little hill!"])
        expectEqual(TapLetterCopy.mnemonic("s"), ["Round like a c…", "Slide across…", "Round the other way!"])
        expectEqual(TapLetterCopy.mnemonic("t"), ["Straight down!", "Cross it!"])
        // G5: u is the design's rhyme (letter-tap §8.4); v, w and z are their guide lines (guide §9) and x and y one line
        // per stroke, as k and t.
        expectEqual(TapLetterCopy.mnemonic("u"), ["Down and round…", "Up, stop!", "And down!"])
        expectEqual(TapLetterCopy.mnemonic("v"), ["Slide down, stop!", "Then slide up!"])
        expectEqual(TapLetterCopy.mnemonic("w"), ["Slide down, stop!", "Slide up…", "Down again, stop!", "Then up again!"])
        expectEqual(TapLetterCopy.mnemonic("x"), ["Slide down!", "Now the other way!"])
        expectEqual(TapLetterCopy.mnemonic("y"), ["Little slide down!", "Big slide, down low!"])
        expectEqual(TapLetterCopy.mnemonic("z"), ["Across, stop!", "Slide down, stop!", "Then across!"])
        expectTrue(TapLetterCopy.mnemonic("A").isEmpty, "lowercase letters only")
        expectEqual(Array("abcdefghijklmnopqrstuvwxyz").filter { TapLetterCopy.mnemonic(String($0)).isEmpty }, [], "every letter has a rhyme")
        // v, w and z say each guide beat, with "…" for the guide's "...".
        for letter in ["v", "w", "z"] {
            expectEqual(TapLetterCopy.mnemonic(letter), LetterGuideData.letter(Character(letter))?.beats
                .map { $0.line.en.replacingOccurrences(of: "...", with: "…") }, "\(letter) says its beats")
        }
        for letter in "pqrstuvwxyz" {
            let lines = TapLetterCopy.mnemonic(String(letter))
            expectTrue(lines.allSatisfy { !$0.isEmpty && !$0.contains("...") && $0.count <= 28 }, "\(letter): short lines, one … character")
        }
        // The hint's article is the bank's (letter-tap appendix A: "an" for a e f h i l m n o r s x): "Here's an l!",
        // "Here's a u!" (you).
        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: "Resources/LetterTap/starter-bank.json"))) as! [String: Any]
        let entries = raw["letters"] as! [String: [String: Any]]
        expectEqual(entries.count, 26)
        for (letter, entry) in entries {
            let article = entry["article"] as! String
            expectEqual(TapLetterCopy.hint(letter), "Here's \(article) \(letter)!")
        }
        expectEqual(entries.filter { $0.value["article"] as? String == "an" }.keys.sorted().joined(), "aefhilmnorsx")
        for letter in ["l", "m", "n"] { expectEqual(TapLetterCopy.hint(letter), "Here's an \(letter)!") }
        expectEqual(TapLetterCopy.hint("u"), "Here's a u!")
        // G4 leaves the article alone: "Here's an r!" (ar), "Here's an s!" (ess); p, q and t take "a".
        for letter in ["r", "s"] { expectEqual(TapLetterCopy.hint(letter), "Here's an \(letter)!") }
        for letter in ["p", "q", "t"] { expectEqual(TapLetterCopy.hint(letter), "Here's a \(letter)!") }
        // G5 leaves it alone too: "Here's an x!" (ex); v, w, y and z take "a" (vee, double-you, why, zed).
        expectEqual(TapLetterCopy.hint("x"), "Here's an x!")
        for letter in ["v", "w", "y", "z"] { expectEqual(TapLetterCopy.hint(letter), "Here's a \(letter)!") }
        var writing = LetterWriteProgress()
        writing.record("d", clean: true)
        expectTrue(!writing.isLearned("d"))
        writing.record("d", clean: true)
        expectTrue(writing.isLearned("d"))
        writing.record("d", clean: false)
        expectTrue(!writing.isLearned("d"))
    }
}
