import Foundation

// 迷宮設定 (椰子糖車車迷宮, ADR 0027): shared by the three car game cards. Since UAT round 1 (0.44.1) each card has its own
// stars (which tickets deal it, and which ★ / ★★ / ★★★ bank), its own 試玩 and its own on/off (every star off), so the
// panel no longer turns car games on or off, and the ticket's stars replaced 數數範圍 (★ counts to 5, ★★ to 6 or 7, ★★★ to
// 8 or 10). What is left: 英文數數. UserDefaults only (`GardenMazeSettingsStore`), never the reward snapshot; read at
// the next deal.

public struct GardenMazeSettings: Equatable, Sendable {
    /// 英文數數 (數住兜風): each stone's number is said in English after the Cantonese (default off).
    public var englishCounting: Bool

    public init(englishCounting: Bool = false) {
        self.englishCounting = englishCounting
    }

    /// Cantonese only.
    public static let defaults = GardenMazeSettings()
}
