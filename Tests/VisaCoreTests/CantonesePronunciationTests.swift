import Foundation
import VisaCore

/// Cantonese system-voice pronunciation fixes confirmed by Carter on 2026-12-21 (Sinji on the Mac mini, measured with
/// Praat): 片 in 「揀片睇！」 and 「未有片睇，返車廠啦！」 is spoken as 覑 (pin2, not pin3), and 椰子糖 in the 椰子糖車車迷宮
/// lines is spoken as 椰子倘 (the colloquial changed tone tong2). Only the spoken string changes; the screen keeps 片
/// and 椰子糖. Recorded clips are not touched.
final class CantonesePronunciationTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    private func source(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private func spoken(_ prompt: SpokenPrompt) -> String {
        CantoneseSpeech.spoken(prompt.traditionalChinese, key: prompt.key)
    }

    /// Every Cantonese line 椰子糖車車迷宮 can speak, with its key.
    private var gardenMazeLines: [SpokenPrompt] {
        var lines = [GardenMazeCopy.wait, GardenMazeCopy.deadEnd, GardenMazeCopy.wrongStart,
                     GardenMazeCopy.fixIntro, GardenMazeCopy.fixBroken, GardenMazeCopy.fixNotYet,
                     GardenMazeCopy.fixFixed, GardenMazeCopy.countIntro]
        for goal in GardenMazeGoalProp.allCases {
            lines += [GardenMazeCopy.walkIntro(goal), GardenMazeCopy.walkArrive(goal)]
        }
        for destination in GardenMazeDestination.allCases { lines.append(GardenMazeCopy.fixArrive(destination)) }
        for friend in GardenMazeFriend.allCases { lines.append(GardenMazeCopy.delivered(friend)) }
        for number in 1...10 {
            lines += [GardenMazeCopy.fork(next: number), GardenMazeCopy.countArrive(number),
                      GardenMazeCopy.wrongTurn(shown: number, wanted: number == 10 ? 1 : number + 1)]
        }
        return lines
    }

    // MARK: 片 → 覑 on the two video-clip prompts

    func testVideoClipPianIsSpokenPinTwo() {
        let pick = SpokenPrompt.pickVideo
        let empty = SpokenPrompt.emptyAllowlist
        expectEqual(pick.key, "play.pickVideo")
        expectEqual(empty.key, "play.emptyAllowlist")
        expectEqual(pick.traditionalChinese, "揀片睇！")
        expectEqual(empty.traditionalChinese, "未有片睇，返車廠啦！")
        // The screen (and the bubble's main line) keeps 片.
        expectEqual(pick.mainText, "揀片睇！")
        expectEqual(empty.mainText, "未有片睇，返車廠啦！")
        // The voice gets 覑.
        expectEqual(spoken(pick), "揀覑睇！")
        expectEqual(spoken(empty), "未有覑睇，返車廠啦！")
        expectFalse(spoken(pick).contains("片"))
        expectFalse(spoken(empty).contains("片"))
        // The one-argument form (no key) cannot know the prompt, so it leaves 片 alone.
        expectEqual(CantoneseSpeech.spoken("揀片睇！"), "揀片睇！")
        print("  cantonese pronunciation: 揀片睇！ → 揀覑睇！ and 未有片睇，返車廠啦！ → 未有覑睇，返車廠啦！ spoken only; screen keeps 片")
    }

    func testOtherPianKeepsItsReading() {
        // Same words under another key, and 片 in other senses or parent screens, are not rewritten.
        let others: [(String, String)] = [
            ("揀片睇！", "resume.pickVideo"),
            ("未有片睇，返車廠啦！", ""),
            ("揀一條片先", "parent.browser.pickVideo"),
            ("呢條片而家睇唔到，揀過第二條啦！", "play.providerBlocked"),
            ("返去揀片", "play.providerBlocked.back"),
            ("一張卡片", "cards.sample"),
            ("睇圖片", "hanzi.picture"),
            ("一片葉子", "garden.leaf"),
            ("影片", "parent.videos"),
            ("揀片睇！", "en.play.pickVideo"),
            ("揀片睇！", "play.pickVideo.extra"),
        ]
        for (text, key) in others {
            expectEqual(CantoneseSpeech.spoken(text, key: key), text, "\(key) keeps 片")
        }
        // The earlier substitutions still apply on the two video keys.
        expectEqual(CantoneseSpeech.spoken("揀片睇喎！", key: "play.pickVideo"), "揀覑睇禍！")
        expectEqual(CantoneseSpeech.spoken("重", key: "play.emptyAllowlist"), "重")
        print("  cantonese pronunciation: \(others.count) other keys or senses of 片 keep 片; 喎 → 禍 still applies on the video keys")
    }

    // MARK: 椰子糖 → 椰子倘 on gardenMaze.* keys

    func testGardenMazeNameIsSpokenTongTwo() {
        let lines = gardenMazeLines
        expectTrue(lines.allSatisfy { $0.key.hasPrefix("gardenMaze.") }, "every line is a gardenMaze.* key")
        let named = lines.filter { $0.traditionalChinese.contains("椰子糖") }
        expectTrue(named.count >= 12, "the name is in the spoken lines (\(named.count))")
        for line in lines {
            let said = spoken(line)
            expectFalse(said.contains("椰子糖"), "voice never gets 椰子糖: \(line.key)")
            expectEqual(said, line.traditionalChinese.replacingOccurrences(of: "椰子糖", with: "椰子倘"), line.key)
            // The screen text is untouched.
            expectEqual(line.mainText, line.traditionalChinese)
        }
        let expected: [(SpokenPrompt, String, String)] = [
            (GardenMazeCopy.wait, "椰子糖等緊你，返嚟架車度啦！", "椰子倘等緊你，返嚟架車度啦！"),
            (GardenMazeCopy.wrongStart, "要由椰子糖架車度開始揸呀！", "要由椰子倘架車度開始揸呀！"),
            (GardenMazeCopy.fixIntro, "條路斷咗！揀一塊路，幫椰子糖駁返好！", "條路斷咗！揀一塊路，幫椰子倘駁返好！"),
            (GardenMazeCopy.countIntro, "同椰子糖兜風！跟住一、二、三揀啱條路，仲要派禮物俾朋友！",
             "同椰子倘兜風！跟住一、二、三揀啱條路，仲要派禮物俾朋友！"),
            (GardenMazeCopy.walkIntro(.garage), "幫椰子糖揸車車，由綠色箭嘴去花園車房！", "幫椰子倘揸車車，由綠色箭嘴去花園車房！"),
        ]
        for (line, shown, said) in expected {
            expectEqual(line.traditionalChinese, shown)
            expectEqual(spoken(line), said)
        }
        // A line without the name is unchanged.
        expectEqual(spoken(GardenMazeCopy.deadEnd), GardenMazeCopy.deadEnd.traditionalChinese)
        // Displayed copy keeps 椰子糖.
        var displayed = [GardenMazeCopy.familyTitle]
        for submode in GardenMazeSubmode.allCases {
            displayed += [GardenMazeCopy.cardTitle(submode), GardenMazeCopy.help(submode)]
        }
        expectTrue(displayed.filter { $0.contains("椰子糖") }.count >= 5, "the name is on the displayed titles and help")
        for text in displayed {
            expectFalse(text.contains("倘"), "display never shows 倘: \(text)")
        }
        expectTrue(GardenMazeCopy.allTraditionalLines.allSatisfy { !$0.contains("倘") }, "no displayed family line shows 倘")
        print("  cantonese pronunciation: \(named.count) of \(lines.count) gardenMaze.* lines say 椰子糖 and are spoken 椰子倘; displayed titles and help keep 椰子糖")
    }

    func testNameOutsideGardenMazeAndEnglishAreUnaffected() {
        // Outside gardenMaze.* the name is not rewritten; the English twin keys start en.
        for key in ["", "depot.pickTicket", "catBalance.heavy", "en.gardenMaze.wait", "gardenMazes.wait"] {
            expectEqual(CantoneseSpeech.spoken("椰子糖等緊你", key: key), "椰子糖等緊你", "\(key) keeps 椰子糖")
        }
        // A lone 糖 or 片 elsewhere is untouched.
        expectEqual(CantoneseSpeech.spoken("糖", key: "gardenMaze.wait"), "糖")
        expectEqual(CantoneseSpeech.spoken("片", key: "gardenMaze.wait"), "片")
        // The earlier substitutions still apply on a garden maze key.
        expectEqual(CantoneseSpeech.spoken("椰子糖喎", key: "gardenMaze.wait"), "椰子倘禍")
        expectEqual(CantoneseSpeech.spoken("重", key: "gardenMaze.wait"), "重")
        // English prompts: the English text is what the en-GB voice says, unchanged.
        var prompts = [SpokenPrompt.pickVideo, SpokenPrompt.emptyAllowlist] + gardenMazeLines
        for prompt in prompts {
            expectFalse(prompt.english.contains("覑"), "English keeps its words: \(prompt.key)")
            expectFalse(prompt.english.contains("倘"), "English keeps its words: \(prompt.key)")
            expectEqual(CantoneseSpeech.spoken(prompt.english, key: "en." + prompt.key), prompt.english)
        }
        expectEqual(SpokenPrompt.pickVideo.english, "Pick a video!")
        expectEqual(SpokenPrompt.emptyAllowlist.english, "No video yet — back to the depot!")
        expectEqual(GardenMazeCopy.wait.english, "Coconut Candy is waiting. Come back to the car!")
        print("  cantonese pronunciation: keys outside gardenMaze.* and en.gardenMaze.* keep 椰子糖; English prompts unchanged")
    }

    // MARK: 椰子糖 → 椰子倘 on stickerPuzzle.* keys (椰子糖貼紙拼圖, Slice 1)

    /// Every Cantonese line 椰子糖貼紙拼圖 can speak, with its key (each built-in scene's cheer included).
    private var stickerPuzzleLines: [SpokenPrompt] {
        var lines = StickerPuzzleCard.allCases.map(StickerPuzzleCopy.intro) + [StickerPuzzleCopy.doneCar]
        for number in 1...10 {
            lines += [StickerPuzzleCopy.pick(number), StickerPuzzleCopy.slot(number), StickerPuzzleCopy.placed(number),
                      StickerPuzzleCopy.hint(number), StickerPuzzleCopy.left(number)]
            for shown in 1...10 where shown != number { lines.append(StickerPuzzleCopy.wrong(shown: shown, wanted: number)) }
        }
        lines += StickerSceneCatalog.builtIn.scenes.map(StickerPuzzleCopy.done)
        return lines
    }

    func testStickerPuzzleNameIsSpokenTongTwo() throws {
        let lines = stickerPuzzleLines
        expectTrue(lines.allSatisfy { $0.key.hasPrefix("stickerPuzzle.") }, "every line is a stickerPuzzle.* key")
        let named = lines.filter { $0.traditionalChinese.contains("椰子糖") }
        expectTrue(named.count >= 4, "the name is in the spoken lines (\(named.count))")
        for line in lines {
            let said = spoken(line)
            expectFalse(said.contains("椰子糖"), "voice never gets 椰子糖: \(line.key)")
            // 喎 → 禍 (every key) still applies, then 椰子糖 → 椰子倘.
            expectEqual(said, line.traditionalChinese.replacingOccurrences(of: "椰子糖", with: "椰子倘")
                .replacingOccurrences(of: "喎", with: "禍"), line.key)
            // The screen text is untouched.
            expectEqual(line.mainText, line.traditionalChinese)
        }
        let fire = StickerSceneCatalog.builtIn.scene("fireEngine")
        let expected: [(SpokenPrompt, String, String)] = [
            (StickerPuzzleCopy.intro(.bigPieces), "幫椰子糖貼返啲貼紙，砌返幅圖啦！睇吓號碼同形狀！",
             "幫椰子倘貼返啲貼紙，砌返幅圖啦！睇吓號碼同形狀！"),
            (StickerPuzzleCopy.intro(.challenge), "挑戰版！好多貼紙呀，同椰子糖一齊對號碼，砌返幅圖！",
             "挑戰版！好多貼紙呀，同椰子倘一齊對號碼，砌返幅圖！"),
            (StickerPuzzleCopy.done(fire), "嘩！椰子糖同消防車幅圖砌好晒！", "嘩！椰子倘同消防車幅圖砌好晒！"),
            (StickerPuzzleCopy.wrong(shown: 5, wanted: 3), "呢格係五號，呢塊係三號喎！搵吓三號喺邊度？",
             "呢格係五號，呢塊係三號禍！搵吓三號喺邊度？"),
        ]
        for (line, shown, said) in expected {
            expectEqual(line.traditionalChinese, shown)
            expectEqual(spoken(line), said)
        }
        // A line without the name is unchanged.
        expectEqual(spoken(StickerPuzzleCopy.slot(5)), "呢格係五號！")
        // Outside stickerPuzzle.* (and gardenMaze.*) the name is not rewritten: the English twin keys start en.
        for key in ["", "en.stickerPuzzle.done.raceCar", "stickerPuzzles.intro.big", "stickerPuzzle", "sticker.intro.big"] {
            expectEqual(CantoneseSpeech.spoken("幫椰子糖貼返啲貼紙", key: key), "幫椰子糖貼返啲貼紙", "\(key) keeps 椰子糖")
        }
        // English prompts keep their words; displayed copy keeps 椰子糖 and never shows 倘.
        for line in lines {
            expectFalse(line.english.contains("倘"), "English keeps its words: \(line.key)")
            expectEqual(CantoneseSpeech.spoken(line.english, key: "en." + line.key), line.english)
        }
        var displayed = [StickerPuzzleCopy.familyTitle]
        for card in StickerPuzzleCard.allCases { displayed += [StickerPuzzleCopy.cardTitle(card), card.kind.parentCardTitle] }
        expectTrue(displayed.allSatisfy { $0.contains("椰子糖") }, "the name is on the displayed titles")
        expectTrue((displayed + StickerPuzzleCopy.allTraditionalLines).allSatisfy { !$0.contains("倘") }, "no displayed line shows 倘")
        // Source guard: one rule for both families, and the copy itself keeps 椰子糖.
        let mapping = try source("Sources/VisaCore/CantoneseSpeech.swift")
        expectTrue(mapping.contains("if key.hasPrefix(\"gardenMaze.\") || key.hasPrefix(\"stickerPuzzle.\") {"))
        let copy = try source("Sources/VisaCore/StickerPuzzleCopy.swift")
        expectFalse(copy.contains("倘"))
        expectTrue(copy.contains("椰子糖"))
        print("  cantonese pronunciation: \(named.count) of \(lines.count) stickerPuzzle.* lines say 椰子糖 and are spoken 椰子倘 (喎 still 禍); other keys, en.* keys and English unchanged; displayed copy keeps 椰子糖")
    }

    /// Source guard: the app speaks the substituted string with the prompt's key on every Cantonese system-voice path.
    func testAppSpeaksTheSubstitutedStringWithItsKey() throws {
        let speech = try source("Sources/VisaGames/SystemSpeechPrompt.swift")
        for field in ["prompt", "cue", "follow"] {
            expectTrue(speech.contains("CantoneseSpeech.spoken(\(field).traditionalChinese, key: \(field).key)"), "keyed \(field)")
        }
        expectTrue(speech.contains("CantoneseSpeech.spoken(unit.text, key: unit.key)"), "keyed sequence unit")
        let mapping = try source("Sources/VisaCore/CantoneseSpeech.swift")
        expectTrue(mapping.contains("if key == \"play.pickVideo\" || key == \"play.emptyAllowlist\""))
        expectTrue(mapping.contains("spoken.replacingOccurrences(of: \"片\", with: \"覑\")"))
        expectTrue(mapping.contains("if key.hasPrefix(\"gardenMaze.\")"))
        expectTrue(mapping.contains("spoken.replacingOccurrences(of: \"椰子糖\", with: \"椰子倘\")"))
        // The copy itself is not rewritten: the prompts still hold the shown characters.
        let voice = try source("Sources/VisaCore/CantoneseVoice.swift")
        expectTrue(voice.contains("traditionalChinese: \"揀片睇！\""))
        expectTrue(voice.contains("traditionalChinese: \"未有片睇，返車廠啦！\""))
        expectFalse(voice.contains("覑"))
        let copy = try source("Sources/VisaCore/GardenMazeCopy.swift")
        expectFalse(copy.contains("倘"))
        print("  cantonese pronunciation: every Cantonese system-voice path passes the prompt key; copy keeps 片 and 椰子糖")
    }
}
