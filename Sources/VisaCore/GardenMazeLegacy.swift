import Foundation

// 0.44.1 (UAT round 1) split the one 椰子糖車車迷宮 card of 0.43.9–0.44.0 (`ActivityKind` raw value "gardenMaze") into
// three cards. Saved data of those builds can still name the old card: its stars (`MissionGameAssignmentStore`), its
// 試玩 record (`ParentPlaytestLogStore`), its 迷宮設定 (`GardenMazeSettingsStore`, with the old car game switches) and its
// performance records. Nothing decodes "gardenMaze" as a kind any more; these read it into the three cards instead, so
// nothing crashes and no parent choice is lost.

public enum GardenMazeLegacy {
    /// The old card's raw value.
    public static let kindRawValue = "gardenMaze"

    /// The cards the old one became, in catalogue order.
    public static let kinds: [ActivityKind] = GardenMazeSubmode.allCases.map(\.kind)

    /// The car games the old 迷宮設定 had on (`enabledSubmodes`), from its saved JSON: all three when it is missing,
    /// unreadable or names none (the old panel always kept one on; its default was all three).
    public static func enabledSubmodes(settingsData data: Data?) -> [GardenMazeSubmode] {
        guard let data, let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let raw = object["enabledSubmodes"] as? [Any] else { return GardenMazeSubmode.allCases }
        let named = Set(raw.compactMap { ($0 as? String).flatMap(GardenMazeSubmode.init(rawValue:)) })
        let enabled = GardenMazeSubmode.allCases.filter(named.contains)
        return enabled.isEmpty ? GardenMazeSubmode.allCases : enabled
    }

    /// The old card's stars on the three cards: each car game the old card dealt keeps its stars; one the old 迷宮設定 had
    /// turned off starts with none (so the tickets deal exactly what they dealt before).
    public static func stars(_ legacy: Set<ChildDifficulty>, enabled: [GardenMazeSubmode]) -> [ActivityKind: Set<ChildDifficulty>] {
        Dictionary(uniqueKeysWithValues: GardenMazeSubmode.allCases.map { ($0.kind, enabled.contains($0) ? legacy : []) })
    }

    /// The legacy key in a saved star assignment payload (`{"starsByKind": {…}}`) or 試玩 record (`{kind: seconds}`).
    static func names(_ data: Data?, inside container: String? = nil) -> Bool {
        guard let data, let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return false }
        let map = container.map { object[$0] as? [String: Any] ?? [:] } ?? object
        return map[kindRawValue] != nil
    }

    /// Rewrites, once, the saved stars and 試玩 record that still name the old card in the three cards' own names (the
    /// stores already read the old name; writing it back makes the carry-over independent of later 迷宮設定 saves, which
    /// no longer keep the old switches). A no-op when nothing names it. Returns a line per store rewritten, for the log.
    public static func migrate(defaults: UserDefaults) -> [String] {
        var lines: [String] = []
        if names(defaults.data(forKey: MissionGameAssignmentStore.key), inside: "starsByKind") {
            let store = MissionGameAssignmentStore(defaults: defaults)
            let assignment = store.load()
            store.save(assignment)
            let summary = kinds.map { kind in
                "\(kind.rawValue)=\((assignment.enabledStars[kind] ?? []).map(\.rawValue).sorted())"
            }
            lines.append("gardenMaze legacy stars — 舊車車迷宮卡嘅星 carried to the three cards: \(summary.joined(separator: " "))")
        }
        if names(defaults.data(forKey: ParentPlaytestLogStore.key)) {
            let store = ParentPlaytestLogStore(defaults: defaults)
            store.save(store.load())
            lines.append("gardenMaze legacy 試玩 — 舊車車迷宮卡試玩紀錄 carried to the three cards")
        }
        return lines
    }
}
