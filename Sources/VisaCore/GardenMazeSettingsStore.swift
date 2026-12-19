import Foundation

/// 迷宮設定 in UserDefaults (not the reward snapshot), like `OrientedLineSettingsStore`: missing or corrupt data gives
/// the defaults, field by field for a partial payload (a missing, wrongly typed or unknown value falls back on its own);
/// unknown sub-modes are dropped and an empty list means the defaults, so at least one sub-mode is always on. A failed
/// save never blocks the child (the settings simply stay in memory).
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
        let fallback = GardenMazeSettings.defaults
        let enabled = (object["enabledSubmodes"] as? [Any])?.compactMap { ($0 as? String).flatMap(GardenMazeSubmode.init(rawValue:)) }
        // 5 or 10 only: any other number, text or list falls back on its own.
        let range = (object["countRange"] as? Int).flatMap(GardenMazeCountRange.init(rawValue:))
        return GardenMazeSettings(enabledSubmodes: enabled ?? fallback.enabledSubmodes, countRange: range ?? fallback.countRange,
                                  englishCounting: (object["englishCounting"] as? Bool) ?? fallback.englishCounting)
    }

    public static func encode(_ settings: GardenMazeSettings) -> Data {
        let object: [String: Any] = [
            "enabledSubmodes": settings.enabledSubmodes.map(\.rawValue),
            "countRange": settings.countRange.rawValue,
            "englishCounting": settings.englishCounting
        ]
        return (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])) ?? Data()
    }
}
