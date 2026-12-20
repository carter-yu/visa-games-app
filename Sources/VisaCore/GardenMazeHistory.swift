import Foundation

// 椰子糖車車迷宮 (ADR 0027, UAT round 1): what keeps every round fresh. Each car game deals every route of a star's bank
// once before any comes back (a deck per game and star), and never the same route twice in a row, even across a deck's
// end; the six garden themes go round the same way for all three games together. Saved in UserDefaults
// (`GardenMazeHistoryStore`), so a relaunch does not start the decks again; never the reward snapshot.

public struct GardenMazeHistory: Sendable, Equatable {
    /// The routes dealt in the current round of each deck ("walk.L1" …), oldest first (a finished deck has no entry).
    public private(set) var dealt: [String: [String]]
    /// Each car game's last route (never dealt twice in a row).
    public private(set) var lastRoute: [GardenMazeSubmode: String]
    /// The themes shown in the current round of themes, oldest first, and the last one (never twice in a row).
    public private(set) var themesShown: [GardenMazeTheme]
    public private(set) var lastTheme: GardenMazeTheme?

    public init(dealt: [String: [String]] = [:], lastRoute: [GardenMazeSubmode: String] = [:],
                themesShown: [GardenMazeTheme] = [], lastTheme: GardenMazeTheme? = nil) {
        self.dealt = dealt
        self.lastRoute = lastRoute
        self.themesShown = themesShown
        self.lastTheme = lastTheme
    }

    /// The deck of one car game at one star: "walk.L1", "fix.L3" ….
    public static func deck(_ submode: GardenMazeSubmode, _ level: ActivityLevel) -> String {
        "\(submode.code).\(level.code)"
    }

    /// The routes `submode` may deal at `level`: the bank's routes not yet dealt in this round of its deck (the whole
    /// bank once they all have been), never the game's last route while another is left. Never empty.
    public func routeCandidates(_ submode: GardenMazeSubmode, _ level: ActivityLevel) -> [String] {
        let bank = GardenMazePack.ids(submode, level)
        let seen = Set(dealt[Self.deck(submode, level)] ?? [])
        var left = bank.filter { !seen.contains($0) }
        if left.isEmpty { left = bank }
        if left.count > 1, let last = lastRoute[submode] { left.removeAll { $0 == last } }
        return left.isEmpty ? bank : left
    }

    /// The themes the next round may use: those not shown yet in this round of themes (all six once every one has
    /// been), never the last one. Never empty.
    public func themeCandidates() -> [GardenMazeTheme] {
        var left = GardenMazeTheme.allCases.filter { !themesShown.contains($0) }
        if left.isEmpty { left = GardenMazeTheme.allCases }
        if left.count > 1, let last = lastTheme { left.removeAll { $0 == last } }
        return left
    }

    /// A round was dealt: its route leaves its deck (a finished deck starts again) and its theme the round of themes.
    public mutating func note(_ question: GardenMazeQuestion) {
        let key = Self.deck(question.submode, question.level)
        let bank = GardenMazePack.ids(question.submode, question.level)
        var round = (dealt[key] ?? []).filter { $0 != question.puzzleID && bank.contains($0) }
        round.append(question.puzzleID)
        dealt[key] = Set(round).isSuperset(of: bank) ? nil : round
        lastRoute[question.submode] = question.puzzleID
        var shown = themesShown.filter { $0 != question.theme }
        shown.append(question.theme)
        themesShown = Set(shown).isSuperset(of: GardenMazeTheme.allCases) ? [] : shown
        lastTheme = question.theme
    }
}

/// The history in UserDefaults (`VisaGames.gardenMazeHistory.v1`): missing or corrupt data gives an empty history,
/// field by field; routes no longer in a bank and unknown themes are dropped. A failed save never blocks the child (the
/// history stays in memory).
public struct GardenMazeHistoryStore {
    public static let key = "VisaGames.gardenMazeHistory.v1"
    public let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> GardenMazeHistory {
        guard let data = defaults.data(forKey: Self.key) else { return GardenMazeHistory() }
        return Self.decode(data)
    }

    public func save(_ history: GardenMazeHistory) {
        defaults.set(Self.encode(history), forKey: Self.key)
    }

    public static func decode(_ data: Data) -> GardenMazeHistory {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return GardenMazeHistory() }
        var dealt: [String: [String]] = [:]
        for submode in GardenMazeSubmode.allCases {
            for level in ActivityLevel.allCases {
                let key = GardenMazeHistory.deck(submode, level)
                let bank = GardenMazePack.ids(submode, level)
                let ids = ((object["dealt"] as? [String: Any])?[key] as? [Any])?.compactMap { $0 as? String } ?? []
                let kept = ids.filter(bank.contains)
                if !kept.isEmpty { dealt[key] = kept }
            }
        }
        var last: [GardenMazeSubmode: String] = [:]
        for (raw, value) in (object["lastRoute"] as? [String: Any]) ?? [:] {
            guard let submode = GardenMazeSubmode(rawValue: raw), let id = value as? String,
                  GardenMazePack.ids(submode).contains(id) else { continue }
            last[submode] = id
        }
        let shown = ((object["themesShown"] as? [Any]) ?? []).compactMap { ($0 as? String).flatMap(GardenMazeTheme.init(rawValue:)) }
        let lastTheme = (object["lastTheme"] as? String).flatMap(GardenMazeTheme.init(rawValue:))
        return GardenMazeHistory(dealt: dealt, lastRoute: last, themesShown: shown, lastTheme: lastTheme)
    }

    public static func encode(_ history: GardenMazeHistory) -> Data {
        var object: [String: Any] = [
            "dealt": history.dealt,
            "lastRoute": Dictionary(uniqueKeysWithValues: history.lastRoute.map { ($0.key.rawValue, $0.value) }),
            "themesShown": history.themesShown.map(\.rawValue)
        ]
        if let theme = history.lastTheme { object["lastTheme"] = theme.rawValue }
        return (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])) ?? Data()
    }
}
