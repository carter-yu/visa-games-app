import Foundation

// 椰子糖貼紙拼圖 (design §5.7, §5.8): gentle hints and the finished picture's timeline, as pure functions of the board and
// the model clock (nothing here waits on a timer of its own; each answer is read again from the board and `now`). After a
// quiet spell the lowest-numbered sticker in view bobs and its space's number pulses; after a longer one the round's line
// comes back once; a sticker's second wrong drop brings 「搵吓…號喺邊度！」 and a dotted way from its cell to its space. None
// of it is ever a miss, and one spoken line (the same key) is never repeated within 8 s.

/// The nudge: tray sticker `piece` bobs (twice) and its space's number pulses (1.0 → 1.12).
public struct StickerNudge: Sendable, Equatable {
    public let piece: Int
    /// 0 … 1 through the two bobs.
    public let progress: Double
    /// The slot number's scale now (1 at rest, up to 1.12).
    public let pulse: Double
}

/// After a sticker's second wrong drop: sunny dots from its tray cell to its space for `guideSeconds`.
public struct StickerGuide: Sendable, Equatable {
    public let piece: Int
    /// 0 … 1 through the guide's time.
    public let progress: Double
}

/// The finished picture at one moment (§5.8).
public struct StickerCelebration: Sendable, Equatable {
    /// Seconds since the last sticker snapped in.
    public let elapsed: Double
    /// The slot numbers fade out over the first 0.6 s.
    public let numberOpacity: Double
    /// The grey cut lines fade out over the first 0.6 s ...
    public let cutLineOpacity: Double
    /// ... while faint white facet lines fade in (35%, 1.5u) when 貼紙設定 keeps them (Carter: like a real sticker book).
    public let facetLineOpacity: Double
    /// From 0.6 s: the scene's cheer, the ta-da and the horn.
    public let cheerDue: Bool
    /// 0 … 1 through the picture coming alive (0.6–2.2 s): headlights, the short drive or hop, petals or stars.
    public let alive: Double
    /// At 3.2 s the round finishes (the stamp follows).
    public let finished: Bool
}

public enum StickerPuzzleCoach {
    /// Quiet this long (no drop or peek, not dragging): the nudge starts, and repeats every `nudgeRepeatSeconds`.
    public static let nudgeAfterSeconds = 8.0
    public static let nudgeRepeatSeconds = 10.0
    /// The two bobs and the pulse last this long.
    public static let nudgeSeconds = 1.2
    public static let pulseScale = 1.12
    /// Quiet this long: the round's line again, once per quiet stretch (the other pen boards' 20 s re-prompt).
    public static let repromptAfterSeconds = 20.0
    /// The same sticker's second wrong drop brings the spoken hint and the dotted way (once per sticker).
    public static let helpAfterWrongDrops = 2
    public static let guideSeconds = 2.5
    /// One spoken line (the same key) at most once in this long, so a child bouncing a sticker is not talked at.
    public static let lineCooldownSeconds = 8.0
    /// The finished picture's timeline.
    public static let fadeSeconds = 0.6
    public static let cheerAtSeconds = 0.6
    public static let aliveUntilSeconds = 2.2
    public static let celebrationSeconds = 3.2
    public static let facetLineOpacity = 0.35
    public static let facetLineWidth = 1.5

    /// When the current quiet stretch began: the latest drop or peek, or the round's start.
    public static func quietSince(_ board: StickerPuzzleBoard, roundStart: Double) -> Double {
        max(roundStart, board.lastActivityAt ?? roundStart)
    }

    public static func idleSeconds(_ board: StickerPuzzleBoard, roundStart: Double, now: Double) -> Double {
        max(0, now - quietSince(board, roundStart: roundStart))
    }

    /// The lowest-numbered sticker in view (the one the nudge points at).
    public static func nudgedPiece(_ board: StickerPuzzleBoard) -> Int? {
        board.tray.visible.min { board.question.numbers[$0] < board.question.numbers[$1] }
    }

    /// The nudge at `now`: nil before `nudgeAfterSeconds` of quiet, while dragging, between repeats or once complete.
    public static func nudge(_ board: StickerPuzzleBoard, roundStart: Double, now: Double,
                             dragging: Bool) -> StickerNudge? {
        guard !dragging, !board.isComplete, let piece = nudgedPiece(board) else { return nil }
        let quiet = idleSeconds(board, roundStart: roundStart, now: now) - nudgeAfterSeconds
        guard quiet >= 0 else { return nil }
        let phase = quiet - nudgeRepeatSeconds * (quiet / nudgeRepeatSeconds).rounded(.down)
        guard phase < nudgeSeconds else { return nil }
        let progress = phase / nudgeSeconds
        // Up and back twice: a triangle wave, so no trigonometry is needed.
        let wave = 1 - abs(2 * (2 * progress - (2 * progress).rounded(.down)) - 1)
        return StickerNudge(piece: piece, progress: progress, pulse: 1 + (pulseScale - 1) * wave)
    }

    /// Whether the round's line is due again: `repromptAfterSeconds` of quiet, and not said yet in this quiet stretch
    /// (`lastReprompt`: when the coach last said it).
    public static func repromptDue(_ board: StickerPuzzleBoard, roundStart: Double, lastReprompt: Double?,
                                   now: Double) -> Bool {
        guard !board.isComplete else { return false }
        let since = quietSince(board, roundStart: roundStart)
        if let said = lastReprompt, said >= since { return false }
        return now >= since + repromptAfterSeconds
    }

    /// The spoken hint is due for `piece` right after its drop: exactly its second wrong drop (once per sticker).
    public static func helpDue(_ board: StickerPuzzleBoard, piece: Int) -> Bool {
        board.wrongDrops(of: piece) == helpAfterWrongDrops
    }

    /// The dotted way while it shows: `guideSeconds` from the second wrong drop of a sticker still in the tray.
    public static func guide(_ board: StickerPuzzleBoard, now: Double) -> StickerGuide? {
        guard !board.isComplete else { return nil }
        var count: [Int: Int] = [:]
        var latest: (piece: Int, at: Double)?
        for drop in board.drops {
            guard case .wrongSlot(let piece, _) = drop.outcome else { continue }
            count[piece, default: 0] += 1
            if count[piece] == helpAfterWrongDrops { latest = (piece, drop.at) }
        }
        guard let help = latest, !board.isPlaced(help.piece), now >= help.at, now < help.at + guideSeconds else { return nil }
        return StickerGuide(piece: help.piece, progress: (now - help.at) / guideSeconds)
    }

    /// The finished picture at `now` (nil before the last snap). Reduce Motion cross-fades: everything at its end state.
    public static func celebration(_ board: StickerPuzzleBoard, now: Double, reduceMotion: Bool) -> StickerCelebration? {
        guard let done = board.completedAt, now >= done else { return nil }
        let t = now - done
        let fade = reduceMotion ? 1 : min(t / fadeSeconds, 1)
        let alive = reduceMotion ? (t >= cheerAtSeconds ? 1 : 0)
            : min(max((t - cheerAtSeconds) / (aliveUntilSeconds - cheerAtSeconds), 0), 1)
        return StickerCelebration(elapsed: t, numberOpacity: 1 - fade, cutLineOpacity: 1 - fade,
                                  facetLineOpacity: board.question.retainFacetLines ? facetLineOpacity * fade : 0,
                                  cheerDue: t >= cheerAtSeconds, alive: alive, finished: t >= celebrationSeconds)
    }

    /// Whether a line with `key` may be said at `now`, given when each key was last said (the 8 s cooldown).
    public static func maySay(_ key: String, lastSaid: [String: Double], now: Double) -> Bool {
        guard let said = lastSaid[key] else { return true }
        return now >= said + lineCooldownSeconds
    }
}
