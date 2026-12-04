import Foundation

// 貓貓天平 / Cat Balance (0.43.0; design CAT-BALANCE-DESIGN.md §2–§3, §6; DECISIONS-20261203 D1–D6).
// Three cards (★ 貓對貓, ★★ 數字對貓, ★★★ 加埋) and their English twins. The card fixes the game; the ticket's stars
// only set the visa minutes (D1). Practice only (D2): nothing to get wrong, no Think Pause, no fuel lost. The app
// fills the given pan (the left one unless 左右隨機 is on, D3); the child only lays lying cats on the other. A lying cat
// weighs 1, numeral n weighs n, equal totals level the beam, the heavier side goes down, 1–10 only (D4).

// MARK: - Modes, sides, what the app lays on the given pan

public enum CatBalanceMode: Int, CaseIterable, Sendable, Codable, Hashable {
    /// ★ 貓對貓: N lying cats on the given pan.
    case cats = 1
    /// ★★ 數字對貓: one numeral block n.
    case number = 2
    /// ★★★ 加埋: two numeral blocks a and b, side by side (no plus on the pan, D5).
    case add = 3

    /// "m1" / "m2" / "m3" in item ids and speech keys.
    public var code: String { "m\(rawValue)" }

    public init?(kind: ActivityKind) {
        switch kind.catBalanceBase {
        case .catBalanceCats?: self = .cats
        case .catBalanceNumber?: self = .number
        case .catBalanceAdd?: self = .add
        default: return nil
        }
    }
}

public enum CatBalanceSide: String, CaseIterable, Sendable, Codable, Hashable {
    case left
    case right

    /// "L" / "R" in item ids and records.
    public var code: String { self == .left ? "L" : "R" }
    public var other: CatBalanceSide { self == .left ? .right : .left }
}

/// What the app lays on the given pan. Only numerals and lying cats ever sit on a pan (D5: never a plus).
public enum CatBalanceGiven: Sendable, Equatable, Hashable {
    case cats(Int)
    case numeral(Int)
    case sum(Int, Int)

    /// D4: a lying cat weighs 1, numeral n weighs n.
    public var weight: Int {
        switch self {
        case .cats(let n), .numeral(let n): return n
        case .sum(let a, let b): return a + b
        }
    }

    /// The numeral blocks, left to right (none on 貓對貓).
    public var numerals: [Int] {
        switch self {
        case .cats: return []
        case .numeral(let n): return [n]
        case .sum(let a, let b): return [a, b]
        }
    }

    public var catCount: Int {
        if case .cats(let n) = self { return n }
        return 0
    }

    /// `given` in the records (design §6.4): "cats:3", "num:7", "num:1+2".
    public var code: String {
        switch self {
        case .cats(let n): return "cats:\(n)"
        case .numeral(let n): return "num:\(n)"
        case .sum(let a, let b): return "num:\(a)+\(b)"
        }
    }
}

// MARK: - 天平設定 (design §6.2; shared by the six cards)

public enum CatBalanceRange: Int, CaseIterable, Sendable, Codable, Hashable {
    case upTo5 = 5
    case upTo7 = 7
    case upTo10 = 10

    public var label: String { "1–\(rawValue)" }
    public var numbers: ClosedRange<Int> { 1...rawValue }
}

public struct CatBalanceSettings: Equatable, Sendable {
    /// 數字範圍: 1–5 / 1–7 / 1–10 (加埋 bounds the sum).
    public var range: CatBalanceRange
    /// 讀數: each cat that lands is counted aloud, and the count bubble shows.
    public var countVoice: Bool
    /// 加英文: the bubble's 「3 three」 (Cantonese cards only; the English cards are always English).
    public var english: Bool
    /// 左右隨機: the given pan left or right per deal (default off: always the left, D3).
    public var randomSides: Bool

    public init(range: CatBalanceRange = .upTo10, countVoice: Bool = true, english: Bool = true, randomSides: Bool = false) {
        self.range = range
        self.countVoice = countVoice
        self.english = english
        self.randomSides = randomSides
    }

    public static let defaults = CatBalanceSettings()
}

/// UserDefaults store (not the reward snapshot). Missing or corrupt → defaults, field by field for a partial payload; a
/// failed save never blocks the child (the settings simply stay in memory).
public struct CatBalanceSettingsStore {
    public static let key = "VisaGames.catBalanceSettings.v1"
    public let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> CatBalanceSettings {
        guard let data = defaults.data(forKey: Self.key),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else { return .defaults }
        return payload.settings
    }

    public func save(_ settings: CatBalanceSettings) {
        guard let data = try? JSONEncoder().encode(Payload(settings: settings)) else { return }
        defaults.set(data, forKey: Self.key)
    }

    private struct Payload: Codable {
        var range: Int?
        var countVoice: Bool?
        var english: Bool?
        var randomSides: Bool?

        init(settings: CatBalanceSettings) {
            range = settings.range.rawValue
            countVoice = settings.countVoice
            english = settings.english
            randomSides = settings.randomSides
        }

        var settings: CatBalanceSettings {
            let fallback = CatBalanceSettings.defaults
            return CatBalanceSettings(range: range.flatMap(CatBalanceRange.init(rawValue:)) ?? fallback.range,
                                      countVoice: countVoice ?? fallback.countVoice, english: english ?? fallback.english,
                                      randomSides: randomSides ?? fallback.randomSides)
        }
    }
}

// MARK: - Question

/// A dealt round: a pure function of (seed, base game, settings, the family's recent targets, the avoided item).
public struct CatBalanceQuestion: Sendable, Equatable {
    public let itemID: String
    public let kind: ActivityKind
    /// Pinned by the card (L1 / L2 / L3), never the ticket's stars.
    public let level: ActivityLevel
    public let mode: CatBalanceMode
    public let given: CatBalanceGiven
    /// The pan the app fills; the child's pan is the other one.
    public let givenSide: CatBalanceSide

    public init(kind: ActivityKind, given: CatBalanceGiven, givenSide: CatBalanceSide) {
        self.kind = kind
        self.given = given
        self.givenSide = givenSide
        mode = CatBalanceMode(kind: kind) ?? .cats
        level = kind.catBalanceLevel ?? .l1
        itemID = Self.itemID(mode: mode, given: given, side: givenSide)
    }

    /// `catBalance.v1.m1.n<N>.<L/R>`, `catBalance.v1.m2.n<n>.<L/R>`, `catBalance.v1.m3.a<a>b<b>.<L/R>`: the same item for
    /// both languages.
    public static func itemID(mode: CatBalanceMode, given: CatBalanceGiven, side: CatBalanceSide) -> String {
        let body: String
        switch given {
        case .cats(let n), .numeral(let n): body = "n\(n)"
        case .sum(let a, let b): body = "a\(a)b\(b)"
        }
        return "catBalance.v1.\(mode.code).\(body).\(side.code)"
    }

    public var childSide: CatBalanceSide { givenSide.other }
    /// How many lying cats balance the given pan (its weight).
    public var target: Int { given.weight }
    /// The game this card plays (the English twins play their Cantonese card's game exactly).
    public var base: ActivityKind { kind.catBalanceBase ?? kind }
    public var language: SpokenLanguage { kind.catBalanceLanguage ?? .cantonese }

    /// The card's game, its level, values 1–10 (D4), a ≥ 1 and b ≥ 1 with a + b ≤ 10 on 加埋.
    public var isWellFormed: Bool {
        guard kind.isCatBalanceFamily, level == kind.catBalanceLevel, CatBalanceMode(kind: kind) == mode,
              itemID == Self.itemID(mode: mode, given: given, side: givenSide) else { return false }
        switch (mode, given) {
        case (.cats, .cats(let n)), (.number, .numeral(let n)):
            return (1...CatBalanceGenerator.maxTotal).contains(n)
        case (.add, .sum(let a, let b)):
            return a >= 1 && b >= 1 && a + b <= CatBalanceGenerator.maxTotal
        default:
            return false
        }
    }
}

// MARK: - Generator (design §2.1–§2.4)

public enum CatBalanceGenerator {
    /// The family's last 3 targets (N, n or the sum) are not dealt again (shared by the six cards).
    public static let recentWindow = 3
    /// Values 1–10 only; 加埋's sum is capped at 10 too (D4, design §3.6).
    public static let maxTotal = 10

    /// 1 and 2 at half weight, the rest full (weights 1 / 2).
    public static func weight(_ n: Int) -> Int { n <= 2 ? 1 : 2 }

    /// The targets a card can deal under `range`: N or n in 1…cap; 加埋's sum s in 2…cap.
    public static func values(mode: CatBalanceMode, range: CatBalanceRange) -> [Int] {
        let cap = min(range.rawValue, maxTotal)
        return mode == .add ? Array(2...cap) : Array(1...cap)
    }

    /// Targets allowed now, with weights. Never empty: when the range is smaller than the recent window, the oldest
    /// recent targets are allowed again.
    public static func targetPool(mode: CatBalanceMode, range: CatBalanceRange, recentTargets: [Int]) -> [Int] {
        let numbers = values(mode: mode, range: range)
        var recent = Array(recentTargets.suffix(recentWindow))
        while !recent.isEmpty, numbers.allSatisfy({ recent.contains($0) }) { recent.removeFirst() }
        return numbers.filter { !recent.contains($0) }.flatMap { Array(repeating: $0, count: weight($0)) }
    }

    public static func make(seed: String, kind: ActivityKind, settings: CatBalanceSettings = .defaults,
                            recentTargets: [Int] = [], avoidingItem: String? = nil) -> CatBalanceQuestion {
        var question = deal(seed: seed, salt: 0, kind: kind, settings: settings, recentTargets: recentTargets)
        var salt = 1
        while question.itemID == avoidingItem, salt <= QuestionGeneration.maxRerolls {
            question = deal(seed: seed, salt: salt, kind: kind, settings: settings, recentTargets: recentTargets)
            salt += 1
        }
        return question
    }

    private static func deal(seed: String, salt: Int, kind: ActivityKind, settings: CatBalanceSettings,
                             recentTargets: [Int]) -> CatBalanceQuestion {
        // Seeded by the game, not the language: an English twin deals the very same round.
        let base = kind.catBalanceBase ?? kind
        var rng = QuestionRNG(seed: seed, salt: "catBalance.\(base.rawValue).\(salt)")
        let mode = CatBalanceMode(kind: kind) ?? .cats
        let target = rng.pick(targetPool(mode: mode, range: settings.range, recentTargets: recentTargets))
        let given: CatBalanceGiven
        switch mode {
        case .cats: given = .cats(target)
        case .number: given = .numeral(target)
        case .add:
            // The sum first (above), then a in 1…s−1 and b = s − a; doubles are allowed.
            let a = rng.int(in: 1...(target - 1))
            given = .sum(a, target - a)
        }
        let side: CatBalanceSide = settings.randomSides ? rng.pick(CatBalanceSide.allCases) : .left
        return CatBalanceQuestion(kind: kind, given: given, givenSide: side)
    }

    /// Fixed reference rounds (performance catalog slots, parent previews): 3 cats, the accepted screens' 7, and 1 + 2,
    /// all on the left.
    public static func reference(kind: ActivityKind) -> CatBalanceQuestion {
        let given: CatBalanceGiven
        switch CatBalanceMode(kind: kind) ?? .cats {
        case .cats: given = .cats(3)
        case .number: given = .numeral(7)
        case .add: given = .sum(1, 2)
        }
        return CatBalanceQuestion(kind: kind, given: given, givenSide: .left)
    }

    /// Every round `kind` can deal under `range`, on both sides (the layout checks' domain).
    public static func allQuestions(kind: ActivityKind, range: CatBalanceRange = .upTo10) -> [CatBalanceQuestion] {
        let mode = CatBalanceMode(kind: kind) ?? .cats
        var givens: [CatBalanceGiven] = []
        for value in values(mode: mode, range: range) {
            switch mode {
            case .cats: givens.append(.cats(value))
            case .number: givens.append(.numeral(value))
            case .add: givens += (1..<value).map { .sum($0, value - $0) }
            }
        }
        return CatBalanceSide.allCases.flatMap { side in
            givens.map { CatBalanceQuestion(kind: kind, given: $0, givenSide: side) }
        }
    }
}
