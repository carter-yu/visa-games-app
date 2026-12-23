import Foundation

// 椰子糖貼紙拼圖 copy (design §1.5, §6.1): Hong Kong Traditional Chinese + English only. Stampy reads the lines (the
// header's vehicle card, as on the maze); 椰子糖 acts them. Keys `stickerPuzzle.*` name future recorded clips. Numbers are
// words in the Cantonese lines (`TapCountNumber.zh`, with 兩 for the quantity two), so the system voice reads them right.
// The wrong-space line names both numbers (the proven shape of 數住兜風's wrong-lane line): a number lesson, never a
// scolding. Screen text always keeps 椰子糖.

public enum StickerPuzzleCopy {
    /// The family's name (貼紙設定's heading).
    public static let familyTitle = "椰子糖貼紙拼圖"
    public static let familyEnglish = "Coconut Candy's Sticker Puzzles"

    /// Each card's title.
    public static func cardTitle(_ card: StickerPuzzleCard) -> String { "椰子糖貼貼紙 · \(shortLabel(card))" }

    public static func cardEnglish(_ card: StickerPuzzleCard) -> String { "Coconut Candy Stickers · \(english(card))" }

    /// The header capsule and the card well's corner pill.
    public static func shortLabel(_ card: StickerPuzzleCard) -> String {
        switch card {
        case .bigPieces: return "大塊塊"
        case .matchNumbers: return "對號碼"
        case .challenge: return "挑戰版"
        }
    }

    public static func english(_ card: StickerPuzzleCard) -> String {
        switch card {
        case .bigPieces: return "Big pieces"
        case .matchNumbers: return "Match the numbers"
        case .challenge: return "Challenge"
        }
    }

    /// The card's help tip (the child's task).
    public static func help(_ card: StickerPuzzleCard) -> String { "睇吓號碼，將每塊貼紙貼返同一個號碼嗰格，砌返幅圖！" }

    public static func helpEnglish(_ card: StickerPuzzleCard) -> String {
        "Look at the numbers and stick each sticker on the space with the same number to finish the picture!"
    }

    public static func hint(_ card: StickerPuzzleCard) -> String {
        "提示：貼紙上面嘅紅色號碼，同格仔入面嘅號碼一樣。 / Hint: the red number on a sticker is the same as the number in its space."
    }

    /// What each star deals (貼紙設定 lists them): the ticket's stars pick the count.
    public static func ladder(_ card: StickerPuzzleCard, _ level: ActivityLevel) -> String {
        let count = TapCountNumber.zh(card.pieceCount(level))
        switch (card, level) {
        case (.bigPieces, .l1): return "★ \(count)塊，切得平均"
        case (_, .l3): return "★★★ \(count)塊，形狀變化多啲"
        default: return "\(level.stars) \(count)塊"
        }
    }

    public static func ladderEnglish(_ card: StickerPuzzleCard, _ level: ActivityLevel) -> String {
        let count = card.pieceCount(level)
        switch (card, level) {
        case (.bigPieces, .l1): return "★ \(count) pieces, even cuts"
        case (_, .l3): return "★★★ \(count) pieces, livelier shapes"
        default: return "\(level.stars) \(count) pieces"
        }
    }

    /// Each card: which star to start with (a suggestion, not a rule).
    public static func recommendedStar(_ card: StickerPuzzleCard) -> String {
        switch card {
        case .bigPieces: return "星數揀塊數：四歲建議 ★ / Stars pick the pieces: ★ for a 4-year-old"
        case .matchNumbers: return "星數揀塊數：建議由 ★ 開始 / Stars pick the pieces: start at ★"
        case .challenge: return "星數揀塊數：做完對號碼先玩 / Stars pick the pieces: play after 對號碼"
        }
    }

    /// A count of things, in words (兩 for two).
    static func quantity(_ n: Int) -> String { n == 2 ? "兩" : TapCountNumber.zh(n) }

    private static func line(_ key: String, _ zh: String, _ en: String) -> SpokenPrompt {
        SpokenPrompt(key: "stickerPuzzle.\(key)", traditionalChinese: zh, english: en)
    }

    // MARK: Spoken

    /// The round's line (the header; Stampy says it again on a tap and after a long quiet).
    public static func intro(_ card: StickerPuzzleCard) -> SpokenPrompt {
        switch card {
        case .bigPieces:
            return line("intro.big", "幫椰子糖貼返啲貼紙，砌返幅圖啦！睇吓號碼同形狀！",
                        "Help Coconut Candy put the stickers back and finish the picture! Look at the numbers and shapes!")
        case .matchNumbers:
            return line("intro.match", "睇吓貼紙上面嘅紅色號碼，貼返去同一個號碼嗰格！",
                        "Look at each sticker's red number and stick it on the space with the same number!")
        case .challenge:
            return line("intro.challenge", "挑戰版！好多貼紙呀，同椰子糖一齊對號碼，砌返幅圖！",
                        "Challenge! Lots of stickers. Match the numbers with Coconut Candy and finish the picture!")
        }
    }

    public static func intro(_ question: StickerPuzzleQuestion) -> SpokenPrompt { intro(question.card) }

    /// A tray sticker pressed without moving (a peek).
    public static func pick(_ number: Int) -> SpokenPrompt {
        line("pick.\(number)", "呢塊係\(TapCountNumber.zh(number))號！", "This one is number \(TapCountNumber.en(number))!")
    }

    /// An empty space tapped.
    public static func slot(_ number: Int) -> SpokenPrompt {
        line("slot.\(number)", "呢格係\(TapCountNumber.zh(number))號！", "This space is number \(TapCountNumber.en(number))!")
    }

    /// A sticker snapped into its own space.
    public static func placed(_ number: Int) -> SpokenPrompt {
        line("placed.\(number)", "\(TapCountNumber.zh(number))號，貼啱喇！",
             "Number \(TapCountNumber.en(number)), stuck on right!")
    }

    /// A sticker let go over another empty space: both numbers, never a scolding.
    public static func wrong(shown: Int, wanted: Int) -> SpokenPrompt {
        let s = TapCountNumber.zh(shown), w = TapCountNumber.zh(wanted)
        return line("wrong.\(shown).\(wanted)", "呢格係\(s)號，呢塊係\(w)號喎！搵吓\(w)號喺邊度？",
                    "This space is \(TapCountNumber.en(shown)), this piece is \(TapCountNumber.en(wanted))! "
                        + "Where is number \(TapCountNumber.en(wanted))?")
    }

    /// The same sticker's second wrong drop (with the dotted way).
    public static func hint(_ number: Int) -> SpokenPrompt {
        line("hint.\(number)", "搵吓\(TapCountNumber.zh(number))號喺邊度！", "Find where number \(TapCountNumber.en(number)) is!")
    }

    /// Stickers left after a placement (said for two and one).
    public static func left(_ count: Int) -> SpokenPrompt {
        count == 1
            ? line("left.1", "最後一塊喇！", "The last one!")
            : line("left.\(count)", "仲有\(quantity(count))塊！",
                   "\(TapCountNumber.enCapitalised(count)) more to go!")
    }

    /// The finished picture: the scene's own cheer (`scenes.json` `cheerZh` / `cheerEn`).
    public static func done(_ scene: StickerScene) -> SpokenPrompt { line("done.\(scene.id)", scene.cheerZh, scene.cheerEn) }

    public static let doneCar = line("done.car", "嘟嘟！車車出發喇！", "Beep beep! Off goes the car!")

    // MARK: Screen

    public static let minutesWord = "分鐘"

    public static func hearAgain(_ prompt: SpokenPrompt) -> String {
        "再聽一次：\(prompt.traditionalChinese) / Hear it again: \(prompt.english)"
    }

    public static func minutesLeft(_ minutes: Int) -> String { "剩餘 \(minutes) 分鐘 / \(minutes) minutes left" }

    // MARK: Parent cards and 貼紙設定

    public static let settingsTitle = "貼紙設定"
    public static let settingsSubtitle = "Sticker settings · shared by the three sticker cards"
    public static let cardsNote = "三款貼紙拼圖各有自己嘅卡：喺卡上面揀星就開，全部星關咗就唔會出現。"
    public static let cardsNoteEnglish = "Each sticker card has its own stars: tick a star to turn it on; with every star off it is hidden."
    public static let parentDefaultOff = "預設關閉：每張卡試玩一次，再揀邊個星級出佢。"
    public static let parentDefaultOffEnglish = "Off to start: play each card once in 試玩, then choose which tickets may deal it."
    public static let practiceNote = "練習：貼錯唔扣分鐘，貼紙會自己飄返去。 / Practice: a wrong sticker never costs minutes; it floats back by itself."
    public static let laddersTitle = "每個星級玩乜"
    public static let laddersEnglish = "What each star deals"

    /// How the scenes rotate (the catalog's size, in words).
    public static func scenesNote(count: Int) -> String {
        "每局換一架車同一個新輪廓（\(quantity(count))個場景輪流出），切法同號碼次次唔同，唔會連續重複。"
    }

    public static func scenesNoteEnglish(count: Int) -> String {
        "Every round brings a new vehicle and outline (\(count) scenes take turns); cuts and numbers change every time "
            + "and never repeat back to back."
    }

    public static let englishTitle = "英文數字"
    public static let englishEnglish = "Say each number in English too (after the Cantonese)"
    public static let slotTapTitle = "點空格讀號碼"
    public static let slotTapEnglish = "Tap an empty space to hear its number (stickers still go on by dragging)"
    public static let facetLinesTitle = "砌好後保留白色切線"
    public static let facetLinesEnglish = "Keep faint white cut lines on the finished picture, like a sticker book"
    public static let on = ParentToggleCopy.on
    public static let off = ParentToggleCopy.off
    public static let appliesNext = "改咗由下一局開始。 / Changes apply from the next round."

    /// Every Traditional line of this family (the Simplified check).
    public static var allTraditionalLines: [String] {
        var lines = [familyTitle, doneCar.traditionalChinese, minutesWord, minutesLeft(5), settingsTitle, cardsNote,
                     parentDefaultOff, parentDefaultOffEnglish, practiceNote, laddersTitle, englishTitle, slotTapTitle,
                     facetLinesTitle, on, off, appliesNext, scenesNote(count: 2), scenesNote(count: 10)]
        for card in StickerPuzzleCard.allCases {
            lines += [cardTitle(card), shortLabel(card), help(card), hint(card), recommendedStar(card),
                      intro(card).traditionalChinese, hearAgain(intro(card))]
            lines += ActivityLevel.allCases.map { ladder(card, $0) }
        }
        for n in 1...10 {
            lines += [pick(n).traditionalChinese, slot(n).traditionalChinese, placed(n).traditionalChinese,
                      hint(n).traditionalChinese, left(n).traditionalChinese]
            for m in 1...10 where m != n { lines.append(wrong(shown: m, wanted: n).traditionalChinese) }
        }
        for scene in StickerSceneCatalog.builtIn.scenes {
            lines += [scene.titleZh, done(scene).traditionalChinese]
        }
        return lines
    }
}
