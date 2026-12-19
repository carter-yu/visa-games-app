import Foundation

// 迷宮設定 (椰子糖車車迷宮, ADR 0027): which car sub-modes the card deals, how far 數住兜風＋派禮物 counts, and whether it
// counts in English too. UserDefaults only (`GardenMazeSettingsStore`), never the reward snapshot; read at the next deal.

/// What a sub-mode toggle did. At least one sub-mode always stays on, and at least one this build can deal.
public enum GardenMazeSubmodeToggle: Equatable, Sendable {
    case updated(GardenMazeSettings)
    /// Turning it off would leave no sub-mode on.
    case rejectedLastEnabled
    /// Turning it off would leave only sub-modes this build cannot deal yet (Batch 1: 車車搵路 is the last playable one).
    case rejectedLastPlayable
}

public struct GardenMazeSettings: Equatable, Sendable {
    /// The sub-modes a round may deal, in catalogue order; never empty (an empty list means the defaults).
    public private(set) var enabledSubmodes: [GardenMazeSubmode]
    /// 數數範圍 for 數住兜風＋派禮物: 1–5 (default, for a 4-year-old) or 1–10.
    public var countRange: GardenMazeCountRange
    /// 英文數數: each stone's number is said in English after the Cantonese (default off).
    public var englishCounting: Bool

    public init(enabledSubmodes: [GardenMazeSubmode] = GardenMazeSubmode.allCases, countRange: GardenMazeCountRange = .upTo5,
                englishCounting: Bool = false) {
        let wanted = Set(enabledSubmodes)
        let ordered = GardenMazeSubmode.allCases.filter(wanted.contains)
        self.enabledSubmodes = ordered.isEmpty ? GardenMazeSubmode.allCases : ordered
        self.countRange = countRange
        self.englishCounting = englishCounting
    }

    /// Every sub-mode on (so 補條馬路 and 數住兜風＋派禮物 join as soon as their boards ship), counting to five, Cantonese only.
    public static let defaults = GardenMazeSettings()

    public func isEnabled(_ submode: GardenMazeSubmode) -> Bool { enabledSubmodes.contains(submode) }

    /// Turn `submode` on or off. Off is refused when it would leave none on, or none that `build` can deal.
    public func toggling(_ submode: GardenMazeSubmode,
                         build: [GardenMazeSubmode] = GardenMazeSubmode.availableInCurrentBuild) -> GardenMazeSubmodeToggle {
        guard isEnabled(submode) else {
            return .updated(GardenMazeSettings(enabledSubmodes: enabledSubmodes + [submode], countRange: countRange,
                                               englishCounting: englishCounting))
        }
        let rest = enabledSubmodes.filter { $0 != submode }
        guard !rest.isEmpty else { return .rejectedLastEnabled }
        if build.contains(submode), !rest.contains(where: build.contains) { return .rejectedLastPlayable }
        return .updated(GardenMazeSettings(enabledSubmodes: rest, countRange: countRange, englishCounting: englishCounting))
    }

    /// What a round may deal in `build`: the enabled sub-modes it has boards for, or 車車搵路 when there are none (a
    /// parent may have left only Batch 2 sub-modes on); never empty, never a sub-mode outside `build` unless `build`
    /// itself is empty.
    public func playableSubmodes(in build: [GardenMazeSubmode] = GardenMazeSubmode.availableInCurrentBuild)
        -> [GardenMazeSubmode] {
        let live = enabledSubmodes.filter(build.contains)
        if !live.isEmpty { return live }
        if build.isEmpty || build.contains(GardenMazeSubmode.fallback) { return [GardenMazeSubmode.fallback] }
        return [build[0]]
    }
}
