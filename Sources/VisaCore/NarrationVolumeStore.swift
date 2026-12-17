import Foundation

/// 旁白音量 / Narration volume (0.43.5; Carter t470u / t471u): the level of every narration utterance and recorded clip
/// in `SystemSpeechPrompt` (0 is silent, 1 is full volume), chosen in 家長設定 with minus / plus. UserDefaults on this Mac
/// under its own key, never the reward snapshot. A missing key, a value that is not a number, or a number that is not
/// finite reads as 0.6 (the 0.43.4 level); any other number is clamped to 0…1 on the 0.1 grid, on load and on save.
/// Nothing is cached: each `load()` reads the key, so the next narration uses a level saved a moment before. YouTube
/// playback never reads it.
public struct NarrationVolumeStore {
    public static let key = "VisaGames.narrationVolume"
    public static let defaultLevel: Float = 0.6
    /// One minus / plus press.
    public static let step: Float = 0.1
    public let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public func load() -> Float {
        // `as? NSNumber` reads a stored Double, Float or Int on macOS and Linux alike; text ("0.8" too), data, a list
        // or a dictionary is not a number.
        guard let stored = defaults.object(forKey: Self.key) as? NSNumber else { return Self.defaultLevel }
        return Self.clamped(stored.doubleValue)
    }

    /// Saved as the tenth itself (0.7, not 0.699999988).
    public func save(_ level: Float) {
        defaults.set(Double(Self.tenths(Double(level))) / 10, forKey: Self.key)
    }

    /// `level` clamped to 0…1 on the 0.1 grid (the nearest tenth); NaN or ±infinity → 0.6.
    public static func clamped(_ level: Double) -> Float {
        Float(tenths(level)) / 10
    }

    /// The level after `presses` minus (−1) or plus (+1) presses of 0.1, clamped to 0…1. Counted in whole tenths, so
    /// presses never drift (0.6 + 0.1 is not 0.7 in Float).
    public static func stepped(_ level: Float, by presses: Int) -> Float {
        Float(min(10, max(0, tenths(Double(level)) + max(-10, min(10, presses))))) / 10
    }

    /// False at the ends: minus at 0, plus at 1.
    public static func canStep(_ level: Float, by presses: Int) -> Bool {
        stepped(level, by: presses) != clamped(Double(level))
    }

    /// The parent's reading, e.g. "60%".
    public static func percentLabel(_ level: Float) -> String { "\(tenths(Double(level)) * 10)%" }

    /// Whole tenths, 0…10; a level that is not finite counts as the default.
    private static func tenths(_ level: Double) -> Int {
        guard level.isFinite else { return Int((Double(defaultLevel) * 10).rounded()) }
        return Int(min(10, max(0, (level * 10).rounded())))
    }
}
