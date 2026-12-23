import Foundation

// 貼紙設定 (椰子糖貼紙拼圖, design §1.4 and Carter's decisions of 2026-12-23): shared by the three sticker cards. Each card
// has its own stars, 試玩 and on/off (every star off hides it), so the panel holds only family options, each read at the
// next deal (a round keeps its snapshot): 英文數字 (off), a tap on an empty space says its number (on; placement stays
// drag only) and faint white facet lines on the finished picture (on, like a real sticker book). UserDefaults only
// (`StickerPuzzleSettingsStore`), never the reward snapshot.

public struct StickerPuzzleSettings: Equatable, Sendable, Codable {
    /// 英文數字: each number is said in English after the Cantonese (default off).
    public var englishNumbers: Bool
    /// A tap on an empty space says its number (default on). A tap never places a sticker.
    public var tapEmptyReadsNumber: Bool
    /// The finished picture keeps its facet lines as faint white lines (default on).
    public var retainFacetLines: Bool

    public init(englishNumbers: Bool = false, tapEmptyReadsNumber: Bool = true, retainFacetLines: Bool = true) {
        self.englishNumbers = englishNumbers
        self.tapEmptyReadsNumber = tapEmptyReadsNumber
        self.retainFacetLines = retainFacetLines
    }

    public static let defaults = StickerPuzzleSettings()

    private enum CodingKeys: String, CodingKey {
        case englishNumbers, tapEmptyReadsNumber, retainFacetLines
    }

    /// Forward compatible, field by field: a missing or wrongly typed field takes its default; unknown fields are ignored.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = StickerPuzzleSettings.defaults
        englishNumbers = (try? container.decodeIfPresent(Bool.self, forKey: .englishNumbers)) ?? fallback.englishNumbers
        tapEmptyReadsNumber = (try? container.decodeIfPresent(Bool.self, forKey: .tapEmptyReadsNumber))
            ?? fallback.tapEmptyReadsNumber
        retainFacetLines = (try? container.decodeIfPresent(Bool.self, forKey: .retainFacetLines))
            ?? fallback.retainFacetLines
    }
}

/// 貼紙設定 in UserDefaults (`VisaGames.stickerPuzzleSettings.v1`, not the reward snapshot): missing or corrupt data gives
/// the defaults, field by field. A failed save never blocks the child (the settings simply stay in memory).
public struct StickerPuzzleSettingsStore {
    public static let key = "VisaGames.stickerPuzzleSettings.v1"
    public let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> StickerPuzzleSettings {
        guard let data = defaults.data(forKey: Self.key) else { return .defaults }
        return Self.decode(data)
    }

    public func save(_ settings: StickerPuzzleSettings) {
        defaults.set(Self.encode(settings), forKey: Self.key)
    }

    public static func decode(_ data: Data) -> StickerPuzzleSettings {
        (try? JSONDecoder().decode(StickerPuzzleSettings.self, from: data)) ?? .defaults
    }

    public static func encode(_ settings: StickerPuzzleSettings) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(settings)) ?? Data()
    }
}
