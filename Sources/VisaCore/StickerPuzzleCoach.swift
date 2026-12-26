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

/// How the finished subject comes alive (§5.8).
public enum StickerSubjectMotion: Sendable, Equatable {
    /// The variant ships a background plate (the scene without its subject): the vehicle drives a short way toward
    /// `driveOff` and springs back over the plate.
    case drive(StickerDriveOff)
    /// No plate: the outline squashes, hops and lands by 3%, its wheels back on the ground.
    case squashHop
}

/// The finished subject at one moment: shifted along x (the drive), lifted (the hop) and scaled about the outline's
/// bottom centre (the squash and stretch). Scene units.
public struct StickerSubjectPose: Sendable, Equatable {
    public let offsetX: Double
    public let lift: Double
    public let scaleX: Double
    public let scaleY: Double

    public init(offsetX: Double, lift: Double, scaleX: Double, scaleY: Double) {
        self.offsetX = offsetX
        self.lift = lift
        self.scaleX = scaleX
        self.scaleY = scaleY
    }

    public static let rest = StickerSubjectPose(offsetX: 0, lift: 0, scaleX: 1, scaleY: 1)

    public var isAtRest: Bool { self == .rest }
}

/// 椰子糖's photo sticker in the emptied tray (§5.8): how far she is from her resting spot (stage units; negative x is
/// toward the board), her tilt (radians) and her opacity. Tilt and lift only: the photo is never distorted.
public struct StickerMascotPose: Sendable, Equatable {
    public let dx: Double
    public let lift: Double
    public let tilt: Double
    public let opacity: Double

    public init(dx: Double, lift: Double, tilt: Double, opacity: Double) {
        self.dx = dx
        self.lift = lift
        self.tilt = tilt
        self.opacity = opacity
    }

    public static let hidden = StickerMascotPose(dx: 0, lift: 0, tilt: 0, opacity: 0)
    public static let rest = StickerMascotPose(dx: 0, lift: 0, tilt: 0, opacity: 1)
}

/// One petal or little star round the finished picture (§5.8). Scene units; `colour` indexes the drawing's palette.
public struct StickerParticle: Sendable, Equatable {
    public let centre: StickerPoint
    /// A petal's length or a star's radius.
    public let size: Double
    /// A petal's turn (radians); stars do not turn.
    public let angle: Double
    public let opacity: Double
    public let isStar: Bool
    public let colour: Int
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
    /// The horn's beep beep, from the last snap (the ta-da is at `cheerAtSeconds`): only for a scene that honks and only
    /// with a horn clip (there is no built-in horn).
    public static let hornAtSeconds = [0.7, 1.0]
    /// With a plate the subject drives this far (stage units) toward `driveOff`, then springs back past its place by this
    /// share of the distance and settles.
    public static let driveDistance = 40.0
    public static let driveOvershoot = 0.08
    /// Without a plate the outline squashes and stretches by this share and hops this share of its own height.
    public static let squashShare = 0.03
    public static let hopShare = 0.03
    /// 椰子糖 hops into the emptied tray from this far toward the board (stage units), this high, in this long.
    public static let mascotEntrySeconds = 0.35
    public static let mascotEntryReach = 200.0
    public static let mascotEntryHeight = 90.0
    /// Then two hops of this height and a wave of this tilt (radians) while the picture is alive.
    public static let mascotHopHeight = 26.0
    public static let mascotWaveTilt = 0.12
    /// Petals by day and at sunset, little stars at twilight and night.
    public static let particleCount = 12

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

    // MARK: The picture comes alive (§5.8): pure shapes of time, polynomials only (§3.12)

    /// The horn's delays after the ta-da (0.1 and 0.4 s, so 0.7 and 1.0 s from the last snap): none unless the scene honks
    /// (`celebration.horn`) and a horn clip ships.
    public static func hornDelays(sceneHorn: Bool, clipShips: Bool) -> [Double] {
        guard sceneHorn, clipShips else { return [] }
        return hornAtSeconds.map { $0 - cheerAtSeconds }
    }

    /// 0 … 1 while the picture comes alive (from the cheer to `aliveUntilSeconds`); nil when nothing moves: before, after
    /// and with Reduce Motion (a cross-fade).
    static func alivePhase(_ finish: StickerCelebration?, reduceMotion: Bool) -> Double? {
        guard let finish, finish.cheerDue, !reduceMotion, finish.alive > 0, finish.alive < 1 else { return nil }
        return finish.alive
    }

    /// One smooth hump: 0 at 0 and 1, 1 at ½.
    static func hump(_ t: Double) -> Double {
        let x = min(max(t, 0), 1)
        return 4 * x * (1 - x)
    }

    /// Smoothstep: 0 → 1 with flat ends.
    static func smooth(_ t: Double) -> Double {
        let x = min(max(t, 0), 1)
        return x * x * (3 - 2 * x)
    }

    /// A triangle wave: 0 at whole numbers, 1 halfway between.
    static func triangle(_ t: Double) -> Double { 1 - abs(2 * (t - t.rounded(.down)) - 1) }

    /// The headlights' glow (0 … 1): two soft pulses while the picture is alive; 0 before, after and with Reduce Motion.
    public static func headlightGlow(_ finish: StickerCelebration?, reduceMotion: Bool) -> Double {
        guard let a = alivePhase(finish, reduceMotion: reduceMotion) else { return 0 }
        return smooth(hump(a < 0.5 ? 2 * a : 2 * a - 1))
    }

    /// The finished subject's pose. With a plate: a drive of `driveDistance` toward `driveOff` (by 40% of the alive
    /// phase), back past its place by `driveOvershoot` (by 75%) and settled at the end. Without one: a squash (by 15%), a
    /// stretched hop of `hopShare` × `height` (the outline's height in scene units) landing with a squash at 62%, settled
    /// by 80%; the width stretches as the height squashes (2 − y), so the sticker keeps its size. At rest before the cheer,
    /// once the picture has come alive and with Reduce Motion.
    public static func subjectPose(_ finish: StickerCelebration?, motion: StickerSubjectMotion, height: Double,
                                   reduceMotion: Bool) -> StickerSubjectPose {
        guard let a = alivePhase(finish, reduceMotion: reduceMotion) else { return .rest }
        switch motion {
        case .drive(let direction):
            let reach = driveDistance / StickerPuzzleLayout.boardScale * (direction == .left ? -1 : 1)
            let share: Double
            if a < 0.4 {
                share = smooth(a / 0.4)
            } else if a < 0.75 {
                share = 1 - (1 + driveOvershoot) * smooth((a - 0.4) / 0.35)
            } else {
                share = -driveOvershoot * (1 - smooth((a - 0.75) / 0.25))
            }
            return StickerSubjectPose(offsetX: reach * share, lift: 0, scaleX: 1, scaleY: 1)
        case .squashHop:
            let keys: [(at: Double, y: Double)] = [(0, 1), (0.15, 1 - squashShare), (0.25, 1 + squashShare), (0.385, 1),
                                                   (0.52, 1 + squashShare * 0.6), (0.62, 1 - squashShare), (0.8, 1), (1, 1)]
            var y = 1.0
            for (from, to) in zip(keys, keys.dropFirst()) where a >= from.at && a < to.at {
                y = from.y + (to.y - from.y) * smooth((a - from.at) / (to.at - from.at))
            }
            let lift = a > 0.15 && a < 0.62 ? hopShare * max(height, 0) * hump((a - 0.15) / 0.47) : 0
            return StickerSubjectPose(offsetX: 0, lift: lift, scaleX: 2 - y, scaleY: y)
        }
    }

    /// 椰子糖's photo sticker: hidden before the cheer; from it she hops into the emptied tray from the board's side (an
    /// arc of `mascotEntrySeconds`), then hops twice and waves until the picture has come alive, then rests there until the
    /// stamp. Reduce Motion: at rest, fully shown.
    public static func mascotPose(_ finish: StickerCelebration?, reduceMotion: Bool) -> StickerMascotPose {
        guard let finish, finish.cheerDue else { return .hidden }
        if reduceMotion || finish.alive >= 1 { return .rest }
        let t = finish.elapsed - cheerAtSeconds
        if t < mascotEntrySeconds {
            let u = max(t, 0) / mascotEntrySeconds
            return StickerMascotPose(dx: -mascotEntryReach * (1 - smooth(u)), lift: mascotEntryHeight * hump(u),
                                     tilt: -mascotWaveTilt * (1 - u), opacity: min(1, u / 0.3))
        }
        let v = min((t - mascotEntrySeconds) / (aliveUntilSeconds - cheerAtSeconds - mascotEntrySeconds), 1)
        // Two hops, and a wave that starts level, swings four times and eases out.
        let lift = mascotHopHeight * hump(v < 0.5 ? 2 * v : 2 * v - 1)
        let swing = 2 * triangle(4 * v + 0.75) - 1
        return StickerMascotPose(dx: 0, lift: lift, tilt: mascotWaveTilt * swing * (1 - v), opacity: 1)
    }

    /// Where the little stars twinkle, as shares of the safe box (round its top, sides and lower corners).
    static let starSpots: [(x: Double, y: Double, size: Double)] = [
        (0.02, 0.18, 22), (0.2, -0.04, 18), (0.35, -0.06, 21), (0.5, -0.06, 24), (0.65, -0.05, 19), (0.8, -0.03, 21),
        (0.99, 0.2, 22), (1.02, 0.62, 18), (0.92, 0.98, 22), (0.5, 1.0, 17), (0.06, 0.9, 19), (-0.01, 0.55, 18)
    ]

    /// The finished picture's petals or little stars. By day and at sunset `particleCount` petals drift down from above
    /// the safe box while the picture is alive, swaying, turning and fading in and out (none with Reduce Motion). At
    /// twilight and night as many little stars twinkle round the safe box from the cheer, then stay until the stamp (still
    /// with Reduce Motion). Deterministic: one moment always gives the same particles.
    public static func particles(_ finish: StickerCelebration?, safeBox: StickerRect, lighting: StickerSceneLighting,
                                 reduceMotion: Bool) -> [StickerParticle] {
        guard let finish, finish.cheerDue else { return [] }
        if lighting.showsStars {
            let appear = reduceMotion ? 1 : min(1, (finish.elapsed - cheerAtSeconds) / 0.3)
            let alive = alivePhase(finish, reduceMotion: reduceMotion)
            return starSpots.prefix(particleCount).enumerated().map { index, spot in
                let twinkle = alive.map { 0.7 + 0.3 * triangle(3 * $0 + Double(index) * 0.37) } ?? 1
                return StickerParticle(centre: StickerPoint(x: safeBox.minX + safeBox.width * spot.x,
                                                            y: safeBox.minY + safeBox.height * spot.y),
                                       size: spot.size * twinkle, angle: 0, opacity: max(0, appear), isStar: true,
                                       colour: index % 4)
            }
        }
        guard let a = alivePhase(finish, reduceMotion: reduceMotion) else { return [] }
        var petals: [StickerParticle] = []
        for index in 0..<particleCount {
            let start = Double(index % 4) * 0.08
            let u = min(max((a - start) / 0.75, 0), 1)
            let opacity = min(1, u / 0.15) * min(1, (1 - u) / 0.25)
            guard opacity > 0 else { continue }
            let x = safeBox.minX + safeBox.width * (Double(index) + 0.5) / Double(particleCount)
                + 30 * (2 * triangle(2 * u + Double(index) * 0.21) - 1)
            let y = safeBox.minY - 60 - 50 * Double(index % 3) + safeBox.height * 0.9 * u
            petals.append(StickerParticle(centre: StickerPoint(x: x, y: y), size: 26 + 6 * Double(index % 3),
                                          angle: Double(index) * 0.9 + 3 * u, opacity: opacity, isStar: false,
                                          colour: index % 4))
        }
        return petals
    }

    /// Whether a line with `key` may be said at `now`, given when each key was last said (the 8 s cooldown).
    public static func maySay(_ key: String, lastSaid: [String: Double], now: Double) -> Bool {
        guard let said = lastSaid[key] else { return true }
        return now >= said + lineCooldownSeconds
    }
}
