import Foundation

/// v0.28.2: text the Cantonese system voice reads, which can differ from what is shown on screen.
///
/// macOS Sinji reads the sentence-final particle 喎 as 窩 (wo1, high level). Carter wants it to
/// sound like 禍 (low; sentence-final wo5 / wo6). Measured on the Mac mini through
/// AVSpeechSynthesizer (the app's path) with Sinji, the final syllable's median pitch was:
/// 「要八架喎！」 240 Hz, the same as the 窩 control (242 Hz); 「要八架禍！」 179 Hz, about 5 semitones
/// lower. 禍 has the single Cantonese reading wo6, so the substitution behaves the same in every
/// sentence. Only the spoken string changes; the screen keeps 喎, and recorded clips are untouched.
public enum CantoneseSpeech {
    /// Shown character → character the system voice should read instead.
    public static let substitutions: [(shown: Character, spoken: Character)] = [
        ("喎", "禍"),
    ]

    public static func spoken(_ text: String) -> String {
        spoken(text, key: "")
    }

    /// 貓貓天平 only (Carter, 2026-12-04): Sinji reads 重 as tone 4 (cung4, 重複). The heavy sense is
    /// tone 5 陽上 (cung5). 緟 is listed as cung5 and, measured on the Mac mini with Sinji, turns the
    /// falling 重 in 「呢邊重咗」「一樣重」 into a low rise. Screen text is unchanged. Keys `catBalance.*`
    /// only: `en.catBalance.*` is English, and other families keep 重設 / 重新 as tone 4.
    public static func spoken(_ text: String, key: String) -> String {
        var spoken = String(text.map { ch in substitutions.first { $0.shown == ch }?.spoken ?? ch })
        if key.hasPrefix("catBalance.") {
            spoken = spoken.replacingOccurrences(of: "重", with: "緟")
        }
        // 揀片睇 / 未有片睇 (Carter, 2026-12-21): Sinji reads 片 (video clip) as pin3, a level mid tone, not the
        // rising pin2 (gaan2 pin2 tai2). Recorded on the Mac mini with Sinji and measured with Praat, 覑 reads as a
        // rise and keeps the aspirated p, and Carter confirmed 「揀覑睇！」 (clip q01) sounds right. These two keys
        // only: any other 片 keeps its reading. Screen text keeps 片.
        if key == "play.pickVideo" || key == "play.emptyAllowlist" {
            spoken = spoken.replacingOccurrences(of: "片", with: "覑")
        }
        // 椰子糖 (Carter, 2026-12-21): the name takes the colloquial changed tone tong2 (as 倘 / 躺 / 淌), not the
        // citation tone tong4 that Sinji reads. Recorded on the Mac mini with Sinji and measured with Praat,
        // 「椰子倘」 dips and then rises (tong2); 倘, 躺 and 淌 sound the same. Keys `gardenMaze.*` and, since the
        // sticker puzzle cards (Slice 1), `stickerPuzzle.*` only. Screen text keeps 椰子糖.
        if key.hasPrefix("gardenMaze.") || key.hasPrefix("stickerPuzzle.") {
            spoken = spoken.replacingOccurrences(of: "椰子糖", with: "椰子倘")
        }
        return spoken
    }
}
