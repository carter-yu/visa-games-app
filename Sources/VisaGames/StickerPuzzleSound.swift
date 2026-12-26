import AppKit
import AVFoundation
import VisaCore

/// 椰子糖貼紙拼圖's short effects (sticker puzzle design §5.6): a bundled clip when one ships
/// (`Resources/StickerPuzzle/sfx-*.m4a`), else a built-in macOS sound, always at 0.8 × the parent's 旁白音量, read again at
/// every play as the narration's level is, so an effect never shouts over narration on the TV. The peel is heard when a
/// drag starts (a peek stays silent until Stampy says the number), the stick when a sticker snaps in, a soft boing on a
/// wrong space (no built-in fallback: never the app's own wrong-answer sound), and a ta-da with the horn's beep beep when
/// the picture is finished (the horn only for a scene that honks and only with a clip). Voice lines never come from here:
/// the model says them.
@MainActor
final class StickerPuzzleSound {
    static let shared = StickerPuzzleSound()

    /// Effects sit a little under the narration.
    static let shareOfNarration: Float = 0.8

    /// The parent's 旁白音量 now (default 60%), times the effects' share.
    private static var volume: Float { NarrationVolumeStore().load() * shareOfNarration }

    /// Sounds and clips playing (kept alive until they finish).
    private var sounds: [NSSound] = []
    private var clips: [AVAudioPlayer] = []

    func peel() { play("sfx-peel", fallback: "Pop") }

    func stick() { play("sfx-stick", fallback: "Glass") }

    func wobble() { play("sfx-wobble", fallback: nil) }

    /// The ta-da (or "Hero"), played at the cheer (0.6 s after the last snap); when the scene honks (`celebration.horn`)
    /// and a horn clip ships, its beep beep at 0.7 and 1.0 s (`StickerPuzzleCoach.hornDelays`; no built-in horn).
    func celebrate(horn: Bool) {
        play("sfx-tada", fallback: "Hero")
        for delay in StickerPuzzleCoach.hornDelays(sceneHorn: horn, clipShips: Self.clipURL("sfx-horn") != nil) {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.play("sfx-horn", fallback: nil)
            }
        }
    }

    private func play(_ clip: String, fallback: String?) {
        sounds.removeAll { !$0.isPlaying }
        clips.removeAll { !$0.isPlaying }
        let level = Self.volume
        guard level > 0 else { return }
        if let url = Self.clipURL(clip), let player = try? AVAudioPlayer(contentsOf: url) {
            player.volume = level
            player.prepareToPlay()
            if player.play() { clips.append(player) }
            return
        }
        // A copy of the named sound, so the shared one (the app's "right" Glass) keeps its own volume.
        guard let fallback, let sound = NSSound(named: NSSound.Name(fallback))?.copy() as? NSSound else { return }
        sound.volume = level
        if sound.play() { sounds.append(sound) }
    }

    /// The bundle's `StickerPuzzle/<name>.m4a`, then `Resources/StickerPuzzle/<name>.m4a` for `swift run`.
    private static func clipURL(_ name: String) -> URL? {
        if let bundled = Bundle.main.url(forResource: name, withExtension: "m4a", subdirectory: "StickerPuzzle") {
            return bundled
        }
        let local = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("Resources/StickerPuzzle/\(name).m4a")
        return FileManager.default.fileExists(atPath: local.path) ? local : nil
    }
}
