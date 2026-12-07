import Foundation

// 貓貓天平 copy (design §5.3, §5.4, §6.1, §6.2, appendix A; DECISIONS D5, D6 and the implementation locks). HK Traditional
// Chinese + English only. Numbers in the Cantonese lines are words, never digits, so the system voice reads them right:
// 「兩」 before a classifier (兩隻, 兩個), 「二」 when counting, reading a numeral or in an equation. The equation on screen
// shows + and =, so the completion lines say 加 / 等於 and plus / equals.

public enum CatBalanceCopy {
    public static let familyTitle = "貓貓天平"
    public static let familyEnglish = "Cat Balance"
    /// Design §6.1's hint line (the parent card, and the hint the child path reads).
    public static let hint = "提示：一隻一隻擺，睇吓天平邊邊低。 / Hint: add one cat at a time and watch which side goes down."

    public static func modeTitle(_ mode: CatBalanceMode) -> String {
        switch mode {
        case .cats: return "貓對貓"
        case .number: return "數字對貓"
        case .add: return "加埋"
        }
    }

    public static func modeEnglish(_ mode: CatBalanceMode) -> String {
        switch mode {
        case .cats: return "Cats and cats"
        case .number: return "Number and cats"
        case .add: return "Add them up"
        }
    }

    /// 「二」: counting, a numeral read aloud, an equation.
    static func zh(_ n: Int) -> String { TapCountNumber.zh(n) }
    /// 「兩」 before a classifier; every other number as it is counted.
    static func measure(_ n: Int) -> String { n == 2 ? "兩" : TapCountNumber.zh(n) }
    /// 「一、二、三」.
    static func counting(_ n: Int) -> String { (1...max(n, 1)).map(TapCountNumber.zh).joined(separator: "、") }

    /// The part of a speech key after the mode: `<n>` or `<a>.<b>`.
    static func keyTail(_ given: CatBalanceGiven) -> String {
        switch given {
        case .cats(let n), .numeral(let n): return "\(n)"
        case .sum(let a, let b): return "\(a).\(b)"
        }
    }

    static func modeCode(_ given: CatBalanceGiven) -> String {
        switch given {
        case .cats: return CatBalanceMode.cats.code
        case .numeral: return CatBalanceMode.number.code
        case .sum: return CatBalanceMode.add.code
        }
    }

    private static func line(_ key: String, _ zh: String, _ en: String) -> SpokenPrompt {
        SpokenPrompt(key: "catBalance.\(key)", traditionalChinese: zh, english: en)
    }

    private typealias E = CatBalanceEnglishCopy

    // MARK: Spoken (appendix A keys; the English line is the small subtitle)

    public static let putCats = "擺貓貓上去，等兩邊一樣重！"

    /// The round's opening line (the header, Stampy): 玩法一 never says N, so the child counts it.
    public static func intro(_ given: CatBalanceGiven) -> SpokenPrompt {
        let english = E.introText(given)
        switch given {
        case .cats: return line("m1.intro", putCats, english)
        case .numeral(let n): return line("m2.intro.\(n)", "呢個係\(zh(n))。\(putCats)", english)
        case .sum(let a, let b): return line("m3.intro.\(a).\(b)", "\(zh(a))同\(zh(b))加埋。\(putCats)", english)
        }
    }

    public static func done(_ given: CatBalanceGiven) -> SpokenPrompt {
        let key = "done.\(modeCode(given)).\(keyTail(given))", english = E.doneText(given)
        switch given {
        case .cats(let n): return line(key, "\(measure(n))隻同\(measure(n))隻，一樣重！天平平咗喇！", english)
        case .numeral(let n): return line(key, "\(zh(n))，同\(measure(n))隻貓一樣重！天平平咗喇！", english)
        case .sum(let a, let b):
            return line(key, "\(zh(a))加\(zh(b))等於\(zh(a + b))！同\(measure(a + b))隻貓一樣重！", english)
        }
    }

    /// Hint level 2: count together (the given cats light up one by one, or paw prints appear under the numerals).
    public static func demo(_ given: CatBalanceGiven) -> SpokenPrompt {
        let key = "demo.\(modeCode(given)).\(keyTail(given))", english = E.demoText(given)
        switch given {
        case .cats(let n): return line(key, "我哋一齊數吓呢邊啲貓：\(counting(n))。", english)
        case .numeral(let n): return line(key, "\(zh(n))，即係\(measure(n))個貓掌印：\(counting(n))。", english)
        case .sum(let a, let b):
            return line(key, "\(measure(a))個貓掌印，加\(measure(b))個貓掌印：\(counting(a + b))。", english)
        }
    }

    /// 加埋 only, once the beam is level and still (Carter, 2026-12-04): the first addend counted
    /// from 1, the second addend counted from 1 again, then the whole total from 1. Said once,
    /// before the done line. Empty for 貓對貓 and 數字對貓. Landing counts and the count bubble
    /// stay the running total on the child's pan.
    public static func additionRecap(_ given: CatBalanceGiven) -> [SpokenPrompt] {
        guard case .sum(let a, let b) = given else { return [] }
        let tail = "\(a).\(b)"
        return [
            line("recap.first.\(tail)", "\(counting(a))。", E.group(a)),
            line("recap.second.\(tail)", "\(counting(b))。", E.group(b)),
            line("recap.total.\(tail)", "\(counting(a + b))。", E.group(a + b)),
        ]
    }

    /// Every given cat counted (玩法一): 「三隻！」.
    public static func total(_ n: Int) -> SpokenPrompt { line("total.\(n)", "\(measure(n))隻！", E.totalText(n)) }

    public static let heavy = line("heavy", "呢邊重咗！", E.heavyText)
    public static let lighter = line("lighter", "呢邊高咗，即係輕啲。再擺多隻貓啦！", E.lighterText)
    public static let heavier = line("heavier", "呢邊低咗，即係重咗。攞走一隻貓啦！", E.heavierText)
    public static let otherSide = line("otherSide", "呢邊唔使擺，擺去另一邊啦！", E.otherSideText)

    // MARK: Screen

    /// The button that judges the count (Carter, 2026-12-06; U+78BA U+8A8D).
    public static let confirm = "確認"

    // MARK: Parent cards and 天平設定 (design §6.1–§6.3)

    public static func recommendedStar(_ kind: ActivityKind) -> String {
        switch kind.catBalanceBase ?? kind {
        case .catBalanceNumber: return "建議 ★★ / Suggested ★★"
        case .catBalanceAdd: return "建議 ★★★ / Suggested ★★★"
        default: return "建議 ★ / Suggested ★"
        }
    }

    public static let parentDefaultOff = "六張卡預設全部關閉。每張試玩一次，再揀邊個星級出佢。"
    public static let parentDefaultOffEnglish = "All six cards start off. Play each one once in 試玩, then choose which tickets may deal it."
    public static let settingsTitle = "天平設定"
    public static let settingsSubtitle = "Shared by the 3 cards and their 3 English versions"
    public static let rangeTitle = "數字範圍"
    public static let rangeEnglish = "Numbers"
    public static let rangeDetail = "加埋：兩個數字加埋都唔會大過上限 / Add them up: the sum stays within the range"
    public static let countVoiceTitle = "讀數"
    public static let countVoiceEnglish = "Count aloud（一、二、三）and the count bubble"
    public static let englishTitle = "加英文"
    public static let englishEnglish = "English word（3 three）· Cantonese cards only; the English cards are always English"
    public static let randomSidesTitle = "左右隨機"
    public static let randomSidesEnglish = "Random sides"
    public static let randomSidesDetail = "關：題目一定喺左邊。開：有時喺右邊，睇到等號兩邊一樣。 / Off: the given side is always on the left. On: sometimes on the right."
    public static let on = ParentToggleCopy.on
    public static let off = ParentToggleCopy.off
    public static let appliesNext = "改咗由下一題開始。 / Changes apply from the next round."

    /// Every Traditional line of this family (the Simplified check).
    public static var allTraditionalLines: [String] {
        var lines = [familyTitle, hint.components(separatedBy: " / ").first ?? "", putCats, confirm,
                     heavy.traditionalChinese, lighter.traditionalChinese, heavier.traditionalChinese,
                     otherSide.traditionalChinese, parentDefaultOff, settingsTitle, rangeTitle, rangeDetail,
                     countVoiceTitle, countVoiceEnglish, englishTitle, englishEnglish, randomSidesTitle, randomSidesDetail,
                     on, off, appliesNext, CatBalanceLines(.cantonese).minutesWord, CatBalanceLines(.cantonese).capsuleTop]
        for mode in CatBalanceMode.allCases { lines.append(modeTitle(mode)) }
        for kind in [ActivityKind.catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish,
                     .catBalanceNumberEnglish, .catBalanceAddEnglish] {
            lines += [kind.parentCardTitle, kind.parentShortLabel, kind.parentHelpTraditionalChinese, recommendedStar(kind)]
        }
        for kind in [ActivityKind.catBalanceCats, .catBalanceNumber, .catBalanceAdd] {
            for question in CatBalanceGenerator.allQuestions(kind: kind) where question.givenSide == .left {
                lines += [intro(question.given).traditionalChinese, done(question.given).traditionalChinese,
                          demo(question.given).traditionalChinese]
            }
        }
        for n in 1...10 {
            lines += [total(n).traditionalChinese, zh(n), measure(n)]
            lines.append(CatBalanceLines(.cantonese).hearAgain(intro(.numeral(n))))
        }
        return lines
    }
}

/// The English twins' words (D1): English only on screen and in the voice (en-GB; `en.catBalance.*` keys, the per-cat count
/// on 一架一架數's recorded English number keys). Parent-card text (bilingual) is at the end.
public enum CatBalanceEnglishCopy {
    private static func line(_ key: String, _ text: String) -> SpokenPrompt { .englishOnly(key: "en.catBalance.\(key)", text) }

    static func word(_ n: Int) -> String { TapCountNumber.en(n) }
    static func Word(_ n: Int) -> String { TapCountNumber.enCapitalised(n) }
    static func cats(_ n: Int) -> String { n == 1 ? "cat" : "cats" }
    static func prints(_ n: Int) -> String { n == 1 ? "paw print" : "paw prints" }
    static func counting(_ n: Int) -> String { (1...max(n, 1)).map(word).joined(separator: ", ") }

    /// One counted group, starting with a capital: "One, two, three, four, five."
    static func group(_ n: Int) -> String {
        let parts = (1...max(n, 1)).map(word)
        guard let first = parts.first else { return "" }
        let head = first.prefix(1).uppercased() + first.dropFirst()
        return ([String(head)] + Array(parts.dropFirst())).joined(separator: ", ") + "."
    }

    /// English twin of the 加埋 recap. Same three groups, English number words.
    public static func additionRecap(_ given: CatBalanceGiven) -> [SpokenPrompt] {
        guard case .sum(let a, let b) = given else { return [] }
        let tail = "\(a).\(b)"
        let mode = CatBalanceCopy.modeCode(given)
        return [
            line("\(mode).recap.first.\(tail)", group(a)),
            line("\(mode).recap.second.\(tail)", group(b)),
            line("\(mode).recap.total.\(tail)", group(a + b)),
        ]
    }

    public static let familyTitle = "Cat Balance"
    public static func modeTitle(_ mode: CatBalanceMode) -> String { CatBalanceCopy.modeEnglish(mode) }
    public static let putCats = "Put cats on to make both sides the same!"

    static func introText(_ given: CatBalanceGiven) -> String {
        switch given {
        case .cats: return "Put cats on so both sides weigh the same!"
        case .numeral(let n): return "This is \(word(n)). \(putCats)"
        case .sum(let a, let b): return "\(Word(a)) and \(word(b)) together. \(putCats)"
        }
    }

    /// Plus / equals, as the equation on screen shows + and = (D5 as locked).
    static func doneText(_ given: CatBalanceGiven) -> String {
        switch given {
        case .cats(let n): return "\(Word(n)) equals \(word(n))! It's balanced!"
        case .numeral(let n): return "\(Word(n)) equals \(word(n)) \(cats(n))! It's balanced!"
        case .sum(let a, let b):
            return "\(Word(a)) plus \(word(b)) equals \(word(a + b))! The same as \(word(a + b)) \(cats(a + b))!"
        }
    }

    static func demoText(_ given: CatBalanceGiven) -> String {
        switch given {
        case .cats(let n): return "Let's count the cats on this side: \(counting(n))."
        case .numeral(let n): return "\(Word(n)) is \(word(n)) \(prints(n)): \(counting(n))."
        case .sum(let a, let b): return "\(Word(a)) \(prints(a)) and \(word(b)) \(prints(b)): \(counting(a + b))."
        }
    }

    static func totalText(_ n: Int) -> String { "\(Word(n)) \(cats(n))!" }
    static let heavyText = "Too heavy!"
    static let lighterText = "This side is up, so it's lighter. Add a cat!"
    static let heavierText = "This side went down, so it's heavier. Take a cat off!"
    static let otherSideText = "Not this side \u{2014} put it on the other side!"

    public static func intro(_ given: CatBalanceGiven) -> SpokenPrompt {
        switch given {
        case .cats: return line("m1.intro", introText(given))
        default: return line("\(CatBalanceCopy.modeCode(given)).intro.\(CatBalanceCopy.keyTail(given))", introText(given))
        }
    }

    public static func done(_ given: CatBalanceGiven) -> SpokenPrompt {
        line("done.\(CatBalanceCopy.modeCode(given)).\(CatBalanceCopy.keyTail(given))", doneText(given))
    }

    public static func demo(_ given: CatBalanceGiven) -> SpokenPrompt {
        line("demo.\(CatBalanceCopy.modeCode(given)).\(CatBalanceCopy.keyTail(given))", demoText(given))
    }

    public static func total(_ n: Int) -> SpokenPrompt { line("total.\(n)", totalText(n)) }
    public static let heavy = line("heavy", heavyText)
    public static let lighter = line("lighter", lighterText)
    public static let heavier = line("heavier", heavierText)
    public static let otherSide = line("otherSide", otherSideText)
    public static let confirm = "Confirm"

    // MARK: Parent cards (bilingual is fine here)

    public static func parentCardTitle(_ kind: ActivityKind) -> String {
        "\(CatBalanceCopy.familyTitle)（英文）· \(CatBalanceCopy.modeTitle(CatBalanceMode(kind: kind) ?? .cats))"
    }
    public static func parentCardEnglish(_ kind: ActivityKind) -> String {
        "\(familyTitle) in English · \(modeTitle(CatBalanceMode(kind: kind) ?? .cats))"
    }
    public static func parentShortLabel(_ kind: ActivityKind) -> String {
        "\(CatBalanceCopy.modeTitle(CatBalanceMode(kind: kind) ?? .cats))（英文）"
    }
    public static let parentHelpTraditionalChinese = "同廣東話卡一樣嘅玩法，小朋友見到同聽到嘅全部係英文。"
    public static let parentHelpEnglish = "The same game as its Cantonese card; everything your child sees and hears is in English."
    public static let hint = "Hint: add one cat at a time and watch which side goes down."
}

/// The count bubble over the child's pan: 「3 three」 (the word with 加英文, always on the English cards).
public struct CatBalanceBubble: Equatable, Sendable {
    public let digit: String
    public let word: String?
}

/// Every word the child sees or hears in a 貓貓天平 round, in the card's language. Views and the model ask this for words
/// and never branch on the language themselves (as `TapCountLines` does for 一架一架數).
public struct CatBalanceLines: Equatable, Sendable {
    public let language: SpokenLanguage

    public init(_ language: SpokenLanguage) { self.language = language }

    public init(kind: ActivityKind) { self.language = kind.catBalanceLanguage ?? .cantonese }

    private var en: Bool { language == .english }
    private typealias C = CatBalanceCopy
    private typealias E = CatBalanceEnglishCopy

    // MARK: Spoken

    public func intro(_ question: CatBalanceQuestion) -> SpokenPrompt { en ? E.intro(question.given) : C.intro(question.given) }
    public func done(_ question: CatBalanceQuestion) -> SpokenPrompt { en ? E.done(question.given) : C.done(question.given) }
    /// 加埋, after the beam is level: three counted groups, then the done line. Empty otherwise.
    public func additionRecap(_ question: CatBalanceQuestion) -> [SpokenPrompt] {
        en ? E.additionRecap(question.given) : C.additionRecap(question.given)
    }
    public func demo(_ question: CatBalanceQuestion) -> SpokenPrompt { en ? E.demo(question.given) : C.demo(question.given) }
    public func total(_ n: Int) -> SpokenPrompt { en ? E.total(n) : C.total(n) }
    /// Each cat that lands on the child's pan, queued (一架一架數's recorded number keys, shared on purpose).
    public func count(_ n: Int) -> SpokenPrompt { en ? TapCountEnglishCopy.number(n) : TapCountCopy.number(n) }
    /// A tap on a numeral block (or on a given cat while counting): the number, with its English word as the subtitle.
    public func numeral(_ n: Int) -> SpokenPrompt { en ? TapCountEnglishCopy.number(n) : TapCountCopy.cuePrompt(n) }
    public var heavy: SpokenPrompt { en ? E.heavy : C.heavy }
    public var lighter: SpokenPrompt { en ? E.lighter : C.lighter }
    public var heavier: SpokenPrompt { en ? E.heavier : C.heavier }
    public var otherSide: SpokenPrompt { en ? E.otherSide : C.otherSide }

    /// The line of an idle hint (design §5.5).
    public func hint(_ hint: CatBalanceHint, question: CatBalanceQuestion) -> SpokenPrompt {
        switch hint {
        case .lighter: return lighter
        case .heavier: return heavier
        case .countTogether: return demo(question)
        }
    }

    // MARK: Screen

    public var familyTitle: String { en ? E.familyTitle : C.familyTitle }
    /// The capsule's small top line: 「· 貓貓天平 ·」.
    public var capsuleTop: String { "· \(familyTitle) ·" }
    public func modeTitle(_ mode: CatBalanceMode) -> String { en ? E.modeTitle(mode) : C.modeTitle(mode) }
    /// 確認 at the bottom left: 「確認」 over "Confirm" (as 連一連's 完成 over Done); the English cards say "Confirm" alone.
    public var confirmButton: (title: String, subtitle: String?) { en ? (E.confirm, nil) : (C.confirm, E.confirm) }
    /// The Think Pause card after a wrong 確認: 一架一架數's tray card words, in the card's language.
    public var pauseCard: TapCountLines { TapCountLines(en ? .english : .cantonese) }
    public func bubble(_ n: Int, addEnglish: Bool) -> CatBalanceBubble {
        CatBalanceBubble(digit: "\(n)", word: en || addEnglish ? TapCountNumber.en(n) : nil)
    }
    /// Visa ticket words: 「分鐘」 / 「簽證 Visa」.
    public var minutesWord: String { en ? TapCountEnglishCopy.minutesWord : "分鐘" }
    public var visaWord: String { en ? TapCountEnglishCopy.visaWord : "簽證 Visa" }

    // MARK: VoiceOver

    public func hearAgain(_ prompt: SpokenPrompt) -> String {
        en ? "Hear it again: \(prompt.english)" : "再聽一次：\(prompt.traditionalChinese) / Hear it again: \(prompt.english)"
    }
    public func minutesLeft(_ n: Int) -> String { en ? "\(n) minutes left" : "剩餘 \(n) 分鐘 / \(n) minutes left" }
    public var confirmLabel: String { en ? E.confirm : "\(C.confirm) / \(E.confirm)" }

    // MARK: Every line (tests: the English cards carry no Chinese at all)

    private var everyQuestion: [CatBalanceQuestion] {
        [ActivityKind.catBalanceCats, .catBalanceNumber, .catBalanceAdd].flatMap {
            CatBalanceGenerator.allQuestions(kind: $0).filter { $0.givenSide == .left }
        }
    }

    /// Every string a child can see or hear on these cards, for every round.
    public var allChildFacingLines: [String] {
        var out: [String] = []
        func add(_ prompt: SpokenPrompt) { out.append(prompt.mainText); if let sub = prompt.subText { out.append(sub) } }
        for question in everyQuestion {
            add(intro(question)); add(done(question)); add(demo(question))
            out.append(hearAgain(intro(question)))
            out.append(CatBalanceLayout.equation(question, balanced: false).text)
            out.append(CatBalanceLayout.equation(question, balanced: true).text)
        }
        for n in 1...10 {
            add(total(n)); add(count(n)); add(numeral(n))
            let bubble = bubble(n, addEnglish: true)
            out.append(bubble.digit); if let word = bubble.word { out.append(word) }
            out.append(minutesLeft(n))
        }
        for prompt in [heavy, lighter, heavier, otherSide] { add(prompt) }
        out += [familyTitle, capsuleTop, minutesWord, visaWord] + CatBalanceMode.allCases.map(modeTitle)
        out += [confirmButton.title, confirmLabel] + (confirmButton.subtitle.map { [$0] } ?? [])
        out += [pauseCard.thinkPause.0, pauseCard.thinkPause.1, pauseCard.fuelHalved, pauseCard.fuelDropLine(from: 15, to: 7)]
        return out
    }

    /// Every spoken prompt (tests: English prompts are English-only and keyed `en.`).
    public var allSpokenPrompts: [SpokenPrompt] {
        var out: [SpokenPrompt] = [heavy, lighter, heavier, otherSide]
        for question in everyQuestion {
            out += [intro(question), done(question), demo(question)]
            out += additionRecap(question)
        }
        for n in 1...10 { out += [total(n), count(n), numeral(n)] }
        return out
    }
}

/// Seconds from the board's `.completed` until the practice stamp.
/// Never below the usual 2.4 s. 加埋 adds the three-group recap and the done line, so the stamp's
/// 「蓋印！」 does not cut them off (`guideVoice.speak` stops whatever is playing).
///
/// Pace used here is above the Mac mini `say` measurements (Sinji and Daniel, default rate):
/// five counted numbers 3.13 s / 3.40 s, ten counted numbers 6.23 s / 6.83 s, the done line
/// 3.47 s / 3.86 s. The app speaks Cantonese at 0.9× and English at 0.88× the default rate.
public enum CatBalanceFinishTiming {
    public static let minimum = 2.4

    public static func delay(given: CatBalanceGiven) -> Double {
        guard case .sum(let a, let b) = given else { return minimum }
        let spokenNumbers = 2 * (a + b)
        return max(minimum, 0.95 * Double(spokenNumbers) + 7.0)
    }
}
