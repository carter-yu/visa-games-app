import Foundation

/// 迷宮設定 in UserDefaults (not the reward snapshot), like `OrientedLineSettingsStore`: missing or corrupt data gives
/// the defaults, field by field (a missing or wrongly typed value falls back on its own). The same key as 0.43.9–0.44.0:
/// their `enabledSubmodes` and `countRange` are still readable (and ignored here; `GardenMazeLegacy` reads the old car
/// game switches once, to carry the old card's stars over), so an old payload loads without losing 英文數數. A failed save
/// never blocks the child (the settings simply stay in memory).
public struct GardenMazeSettingsStore {
    public static let key = "VisaGames.gardenMazeSettings.v1"
    public let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> GardenMazeSettings {
        guard let data = defaults.data(forKey: Self.key) else { return .defaults }
        return Self.decode(data)
    }

    public func save(_ settings: GardenMazeSettings) {
        defaults.set(Self.encode(settings), forKey: Self.key)
    }

    public static func decode(_ data: Data) -> GardenMazeSettings {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return .defaults }
        return GardenMazeSettings(englishCounting: (object["englishCounting"] as? Bool) ?? GardenMazeSettings.defaults.englishCounting)
    }

    public static func encode(_ settings: GardenMazeSettings) -> Data {
        let object: [String: Any] = ["englishCounting": settings.englishCounting]
        return (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])) ?? Data()
    }
}
