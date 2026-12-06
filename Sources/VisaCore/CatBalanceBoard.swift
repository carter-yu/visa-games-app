import Foundation

// 貓貓天平 board state (design §2.1, §3.1–§3.5, §4.5, §4.6, §5.2, §5.5). A value type on the model clock (seconds; the app
// passes `Date().timeIntervalSinceReferenceDate`): the view draws it and sends taps and drags, the AppModel advances it,
// speaks and records. The given pan never changes; the child only moves lying cats, and no move is ever a miss. Only 確認
// judges the count (Carter, 2026-12-06, replacing D2's practice-only rule; the 連一連 完成 pattern): a count that merely
// balances never completes the round. The board says right or wrong; the app applies the existing wrong-answer policy
// to a wrong 確認. Nothing here touches fuel.

// MARK: - Beam motion (design §3.2, §4.6)

/// The beam turning to a new tilt: about 0.5 s with one spring past the target (at most 1.5°), or with Reduce Motion
/// 0.2 s straight there. The pans only follow the beam's ends; they never rotate.
public struct CatBalanceTiltMotion: Sendable, Equatable {
    public static let maxOvershoot = 1.5
    /// Where the spring turns back: the beam is furthest past the target at this fraction of the motion.
    static let turn = 0.6

    public let from: Double
    public let to: Double
    public let startedAt: Double
    public let duration: Double
    public let springs: Bool

    public init(from: Double, to: Double, startedAt: Double, duration: Double, springs: Bool) {
        self.from = from
        self.to = to
        self.startedAt = startedAt
        self.duration = duration
        self.springs = springs
    }

    public var settlesAt: Double { startedAt + max(0, duration) }

    /// Degrees past the target at the turn: a quarter of the swing, never more than 1.5° (so a one-cat change still
    /// visibly settles, and a full swing never flings).
    public var overshoot: Double { springs ? min(Self.maxOvershoot, abs(to - from) / 4) : 0 }

    public func tilt(at time: Double) -> Double {
        guard duration > 0 else { return time >= startedAt ? to : from }
        let u = (time - startedAt) / duration
        if u <= 0 { return from }
        if u >= 1 { return to }
        let delta = to - from
        guard overshoot > 0 else { return from + delta * Self.smoothstep(u) }
        let sign: Double = delta >= 0 ? 1 : -1
        if u < Self.turn {
            // Ease out to the turn (target + overshoot)…
            let v = 1 - u / Self.turn
            return from + (delta + sign * overshoot) * (1 - v * v * v)
        }
        // …then ease back onto the target, once.
        return to + sign * overshoot * (1 - Self.smoothstep((u - Self.turn) / (1 - Self.turn)))
    }

    static func smoothstep(_ x: Double) -> Double { x * x * (3 - 2 * x) }
}

// MARK: - Results

/// What a tap did. Every move is allowed; none is a miss.
public enum CatBalanceTap: Sendable, Equatable {
    /// A counter cat jumps to this cell of the child's pan (assigned at the tap, in tap order).
    case launched(cat: Int, cell: Int)
    /// A pan cat jumps back to this counter slot (the first empty one); the cats behind it close up.
    case returning(cat: Int, slot: Int)
    /// 貓對貓: a given cat counted (badge k of total); it stays put.
    case countedGiven(k: Int, total: Int)
    /// A given cat already counted: no reaction.
    case givenAlreadyCounted
    /// 數字對貓 / 加埋: the numeral block at `index` is read and flashes its paw prints; it stays put.
    case numeral(index: Int, value: Int)
    /// Nothing tappable there (an empty slot, a cat in the air, a pan tap more than 30u from every cat).
    case empty
    /// Within 120 ms of the last tap, or a second tap on the same pan spot (a double tap removes one cat).
    case tooSoon
    /// The round is complete.
    case locked
}

/// Where a dragged cat went when it was let go (never a miss).
public enum CatBalanceDrop: Sendable, Equatable {
    /// In the child's column: it lands in the next cell.
    case placed(cell: Int)
    /// A counter cat let go anywhere else floats back to its own slot.
    case floatedBack
    /// A pan cat let go outside the column goes to the counter's first empty slot.
    case toTray(slot: Int)
    /// Let go over the given pan: it floats back where it came from; the line is said the first time.
    case otherSide(firstTime: Bool)
    /// No cat was held.
    case none
}

public enum CatBalanceEvent: Sendable, Equatable {
    /// A cat landed on the child's pan; `count` cats lie there now (said aloud with 讀數).
    case landed(count: Int)
    /// The child's side became the heavier one for the first time this round (「呢邊重咗！」, once).
    case firstHeavy
    /// After a right 確認, once the beam is level and still: the round's finish begins (once).
    case completed
}

/// What a tap on 確認 did. Only a judged 確認 (right or wrong) is an answer; nothing else is ever a miss.
public enum CatBalanceConfirm: Sendable, Equatable {
    /// The cats on the child's pan weigh what the given pan weighs: the round is won and input closes; the finish
    /// follows once the beam is still.
    case right(count: Int)
    /// Any other count: one miss, for the app's wrong-answer policy. The cats stay where they are; the round stays open.
    case wrong(count: Int)
    /// No cat lies on the child's pan yet: nothing is judged.
    case empty
    /// A cat is in the air or on the stylus: nothing is judged (it settles in a moment).
    case moving
    /// The round is already won.
    case locked
}

/// Idle hints (design §5.5): level 1 says which way the beam leans, level 2 counts together. Never a miss.
public enum CatBalanceHint: String, Sendable, Equatable {
    case lighter
    case heavier
    case countTogether

    public var level: Int { self == .countTogether ? 2 : 1 }
}

public enum CatBalanceWiggleTarget: Sendable, Equatable {
    case traySlot(Int)
    case panCell(Int)
}

/// The cat a level-1 hint points at: the next counter cat (lighter) or the last pan cat (heavier).
public struct CatBalanceWiggle: Sendable, Equatable {
    public let target: CatBalanceWiggleTarget
    public let startedAt: Double
}

/// The paw prints under a tapped numeral block (design §4.5: 1.5 s).
public struct CatBalancePawFlash: Sendable, Equatable {
    public let index: Int
    public let value: Int
    public let startedAt: Double
}

public enum CatBalanceDragOrigin: Sendable, Equatable {
    case tray(slot: Int)
    case pan
}

/// Where one of the ten lying cats is. Points are where the cat touches down (its bottom centre), in canvas units.
public enum CatBalanceCatPlace: Sendable, Equatable {
    case tray(slot: Int)
    case pan(cell: Int)
    /// On its way to the child's pan (weighs nothing until it lands).
    case flying(cell: Int, from: LineMatchPoint, startedAt: Double, landsAt: Double)
    /// On its way back to the counter slot kept for it.
    case returning(slot: Int, from: LineMatchPoint, startedAt: Double, landsAt: Double)
    /// On the stylus (weighs nothing). A counter cat keeps its slot until it is let go.
    case held(origin: CatBalanceDragOrigin)
}

// MARK: - Board

public struct CatBalanceBoard: Sendable, Equatable {
    public static let catCount = 10
    public static let flightSeconds = 0.35
    public static let reducedFlightSeconds = 0.15
    public static let beamSeconds = 0.5
    public static let reducedBeamSeconds = 0.2
    /// The opening: the given things drop onto their pan, then the beam goes down on that side.
    public static let openingDropSeconds = 0.4
    /// Taps closer than this are one tap (design §4.5).
    public static let minTapGap = 0.12
    /// A second pan tap on the same spot within this is the second half of a double tap.
    public static let doubleTapSeconds = 0.4
    /// A pan tap between cats takes the nearest cat within this (canvas units).
    public static let nearCatDistance = 30.0
    /// Pen travel that turns a press into a drag (design §4.5; the view measures it).
    public static let dragThreshold = 12.0
    public static let idleHintSeconds = 8.0
    public static let countTogetherSeconds = 10.0
    public static let maxLevelOneHints = 2
    public static let pawFlashSeconds = 1.5

    public let question: CatBalanceQuestion
    public let startedAt: Double
    public let reduceMotion: Bool
    /// The ten lying cats, by id (each starts in the counter slot of its id).
    public private(set) var places: [CatBalanceCatPlace]
    public private(set) var motion: CatBalanceTiltMotion
    /// 貓對貓: the given cells counted, in tap order (badge k = index + 1).
    public private(set) var givenCounted: [Int] = []
    public private(set) var pawFlash: CatBalancePawFlash?
    public private(set) var wiggle: CatBalanceWiggle?
    /// When the level-2 hint began (the given cats light up / paw prints appear one by one).
    public private(set) var hintDemoStartedAt: Double?
    /// A right 確認 won the round: input is closed for good.
    public private(set) var isComplete = false
    /// When the right 確認 came.
    public private(set) var confirmedAt: Double?
    /// When the round completed: the beam level and still after the right 確認 (the mascot hops, the ears wiggle, the
    /// success line is said).
    public private(set) var completedAt: Double?
    /// 確認s judged (right or wrong), and the wrong ones: each wrong one is one miss.
    public private(set) var confirms = 0
    public private(set) var wrongConfirms = 0
    public private(set) var taps = 0
    public private(set) var givenTaps = 0
    public private(set) var drags = 0
    public private(set) var adds = 0
    public private(set) var removes = 0
    /// Times the child's side became the heavier one.
    public private(set) var overshoots = 0
    public private(set) var maxChildCount = 0
    public private(set) var otherSideDrops = 0
    /// 0 none, 1 a lean hint, 2 counted together.
    public private(set) var helpLevel = 0
    public private(set) var levelOneHints = 0
    private var levelTwoUsed = false
    /// The level of the hint given since the last action (0 after any action).
    private var lastHintLevel = 0
    private var lastActivityAt: Double
    private var lastTapAt: Double?
    private var lastPanTapPoint: LineMatchPoint?
    /// When the air last became empty (the hold starts no earlier).
    private var quietSince: Double
    private var childHeavy = false

    public init(question: CatBalanceQuestion, now: Double, reduceMotion: Bool) {
        self.question = question
        startedAt = now
        self.reduceMotion = reduceMotion
        places = (0..<Self.catCount).map { .tray(slot: $0) }
        lastActivityAt = now
        quietSince = now
        let target = question.givenSide == .left ? CatBalanceScale.tilt(left: question.target, right: 0)
                                                 : CatBalanceScale.tilt(left: 0, right: question.target)
        motion = reduceMotion
            ? CatBalanceTiltMotion(from: target, to: target, startedAt: now, duration: 0, springs: false)
            : CatBalanceTiltMotion(from: 0, to: target, startedAt: now + Self.openingDropSeconds,
                                   duration: Self.beamSeconds, springs: true)
    }

    // MARK: Weights (D4)

    public var givenWeight: Int { question.given.weight }
    /// Only cats lying on the child's pan weigh; in the air or on the stylus they weigh nothing.
    public var childWeight: Int { places.filter { if case .pan = $0 { return true } else { return false } }.count }
    public var leftWeight: Int { question.givenSide == .left ? givenWeight : childWeight }
    public var rightWeight: Int { question.givenSide == .right ? givenWeight : childWeight }
    public var targetTilt: Double { CatBalanceScale.tilt(left: leftWeight, right: rightWeight) }
    public var isBalanced: Bool { childWeight == givenWeight }

    public var isAirborne: Bool {
        places.contains {
            switch $0 {
            case .flying, .returning, .held: return true
            case .tray, .pan: return false
            }
        }
    }

    public var heldCat: Int? {
        places.firstIndex { if case .held = $0 { return true } else { return false } }
    }

    // MARK: The counter and the pan

    public var trayCount: Int { places.filter { if case .tray = $0 { return true } else { return false } }.count }

    public func catInTray(slot: Int) -> Int? { places.firstIndex(of: .tray(slot: slot)) }

    /// Cats lying on, or flying to, the child's pan, in cell order (the ten-frame stays contiguous).
    public var panOrder: [Int] {
        places.indices.compactMap { cat in cell(of: cat).map { (cat, $0) } }.sorted { $0.1 < $1.1 }.map(\.0)
    }

    public func cell(of cat: Int) -> Int? {
        guard places.indices.contains(cat) else { return nil }
        switch places[cat] {
        case .pan(let cell), .flying(let cell, _, _, _): return cell
        default: return nil
        }
    }

    /// The cat lying in `cell` (not one still flying there).
    public func landedCat(inCell cell: Int) -> Int? { places.firstIndex(of: .pan(cell: cell)) }

    /// The first counter slot that holds no cat and is not kept for one coming back or on the stylus.
    public var firstFreeTraySlot: Int? {
        (0..<Self.catCount).first { slot in
            !places.contains {
                switch $0 {
                case .tray(let s), .returning(let s, _, _, _), .held(.tray(let s)): return s == slot
                default: return false
                }
            }
        }
    }

    private var firstOccupiedTraySlot: Int? { (0..<Self.catCount).first { catInTray(slot: $0) != nil } }
    private var nextCell: Int? { panOrder.count < Self.catCount ? panOrder.count : nil }

    // MARK: Beam

    public func displayedTilt(at now: Double) -> Double { motion.tilt(at: now) }
    /// Every frame's pans come from the displayed tilt alone, so they stay level while the beam moves.
    public func geometry(at now: Double) -> CatBalanceGeometry { CatBalanceLayout.geometry(tilt: displayedTilt(at: now)) }
    public func isStill(at now: Double) -> Bool { now >= motion.settlesAt }
    /// The mint fulcrum and the answer in the equation: level, settled, nothing in the air (and after a right 確認). This
    /// is the balance's own feedback; it never completes the round.
    public func showsBalanced(at now: Double) -> Bool { isComplete || (isBalanced && !isAirborne && isStill(at: now)) }

    /// When `advance` next has something to do: a cat arriving, or a right 確認's beam coming to rest.
    public var nextCheckAt: Double? {
        var times = places.compactMap { place -> Double? in
            switch place {
            case .flying(_, _, _, let at), .returning(_, _, _, let at): return at
            default: return nil
            }
        }
        if let due = completionDue { times.append(due) }
        return times.min()
    }

    /// Only after a right 確認 (no hold: it already waited for the child): once the beam is still and nothing is in the air.
    private var completionDue: Double? {
        guard isComplete, completedAt == nil, let confirmedAt, isBalanced, !isAirborne else { return nil }
        return max(motion.settlesAt, quietSince, confirmedAt)
    }

    // MARK: Positions (bottom centres, canvas units)

    public func trayPoint(_ slot: Int) -> LineMatchPoint { CatBalanceLayout.trayCatBottomCentre(slot) }

    public func cellPoint(_ cell: Int, side: CatBalanceSide, geometry: CatBalanceGeometry) -> LineMatchPoint {
        LineMatchPoint(x: CatBalanceLayout.cellCentreX(cell, panCentreX: geometry.panCentreX(side)),
                       y: CatBalanceLayout.cellBottomY(cell, surfaceY: geometry.surfaceY(side)))
    }

    private var flightSeconds: Double { reduceMotion ? Self.reducedFlightSeconds : Self.flightSeconds }

    // MARK: Taps

    private func acceptsTap(at now: Double) -> Bool { lastTapAt.map { now - $0 >= Self.minTapGap } ?? true }

    private mutating func noteTap(at now: Double, panPoint: LineMatchPoint?) {
        lastTapAt = now
        lastPanTapPoint = panPoint
        noteActivity(now)
    }

    private mutating func noteActivity(_ time: Double) {
        lastActivityAt = max(lastActivityAt, time)
        lastHintLevel = 0
    }

    /// A counter cat: it jumps to the next cell of the child's pan.
    public mutating func tapTray(slot: Int, now: Double) -> CatBalanceTap {
        guard !isComplete else { return .locked }
        guard acceptsTap(at: now) else { return .tooSoon }
        guard let cat = catInTray(slot: slot), let cell = nextCell else { return .empty }
        places[cat] = .flying(cell: cell, from: trayPoint(slot), startedAt: now, landsAt: now + flightSeconds)
        taps += 1
        adds += 1
        noteTap(at: now, panPoint: nil)
        return .launched(cat: cat, cell: cell)
    }

    /// The child's pan: the cat there (or the nearest within 30u) jumps back to the counter's first empty slot.
    public mutating func tapChildPan(at point: LineMatchPoint, now: Double) -> CatBalanceTap {
        guard !isComplete else { return .locked }
        guard acceptsTap(at: now) else { return .tooSoon }
        if let previous = lastPanTapPoint, let last = lastTapAt, now - last < Self.doubleTapSeconds,
           previous.distance(to: point) <= Self.nearCatDistance {
            return .tooSoon
        }
        let geometry = geometry(at: now)
        guard let cell = landedCell(near: point, geometry: geometry), let cat = landedCat(inCell: cell),
              let slot = firstFreeTraySlot else { return .empty }
        let from = cellPoint(cell, side: question.childSide, geometry: geometry)
        places[cat] = .returning(slot: slot, from: from, startedAt: now, landsAt: now + flightSeconds)
        closeUp(after: cell)
        taps += 1
        removes += 1
        noteTap(at: now, panPoint: point)
        weightChanged(at: now)
        return .returning(cat: cat, slot: slot)
    }

    /// The given pan: 貓對貓 counts a given cat; a numeral is read and flashes its paw prints. Nothing there moves.
    public mutating func tapGiven(at point: LineMatchPoint, now: Double) -> CatBalanceTap {
        guard !isComplete else { return .locked }
        guard acceptsTap(at: now) else { return .tooSoon }
        let geometry = geometry(at: now)
        let side = question.givenSide
        switch question.given {
        case .cats(let n):
            let rects = (0..<n).map {
                CatBalanceLayout.cellRect($0, panCentreX: geometry.panCentreX(side), surfaceY: geometry.surfaceY(side))
            }
            guard let cell = Self.nearest(point, in: rects, within: Self.nearCatDistance) else { return .empty }
            givenTaps += 1
            noteTap(at: now, panPoint: nil)
            if givenCounted.contains(cell) { return .givenAlreadyCounted }
            givenCounted.append(cell)
            return .countedGiven(k: givenCounted.count, total: n)
        case .numeral, .sum:
            let blocks = CatBalanceLayout.numeralBlocks(question.given.numerals, panCentreX: geometry.panCentreX(side),
                                                        surfaceY: geometry.surfaceY(side))
            guard let index = Self.nearest(point, in: blocks.map(\.bounds), within: 12) else { return .empty }
            givenTaps += 1
            noteTap(at: now, panPoint: nil)
            pawFlash = CatBalancePawFlash(index: index, value: blocks[index].value, startedAt: now)
            return .numeral(index: index, value: blocks[index].value)
        }
    }

    /// One tap on the stage, routed by where it lands: a counter slot, the child's column, or the given pan's column.
    public mutating func tap(at point: LineMatchPoint, now: Double) -> CatBalanceTap {
        if let slot = CatBalanceLayout.traySlot(at: point) { return tapTray(slot: slot, now: now) }
        if CatBalanceLayout.childColumn(question.childSide).contains(point) { return tapChildPan(at: point, now: now) }
        if CatBalanceLayout.childColumn(question.givenSide).contains(point) { return tapGiven(at: point, now: now) }
        return isComplete ? .locked : .empty
    }

    // MARK: Drags (design §4.5: secondary to taps)

    /// A press that became a drag at `point` (where the pen went down): a counter cat or a cat on the child's pan.
    public mutating func beginDrag(at point: LineMatchPoint, now: Double) -> Int? {
        if let slot = CatBalanceLayout.traySlot(at: point) { return beginDrag(fromTraySlot: slot, now: now) }
        if CatBalanceLayout.childColumn(question.childSide).contains(point) { return beginDrag(fromPanAt: point, now: now) }
        return nil
    }

    /// The drag ended without a drop (the stylus left, the board went away): the held cat floats back where it came from.
    public mutating func cancelDrag(now: Double) {
        guard let cat = heldCat, case .held(let origin) = places[cat] else { return }
        switch origin {
        case .tray(let slot):
            places[cat] = .returning(slot: slot, from: trayPoint(slot), startedAt: now, landsAt: now + flightSeconds)
        case .pan:
            let cell = nextCell ?? 0
            places[cat] = .flying(cell: cell, from: cellPoint(cell, side: question.childSide, geometry: geometry(at: now)),
                                  startedAt: now, landsAt: now + flightSeconds)
        }
    }

    /// Picks up a counter cat; it keeps its slot until it is let go. Nil when nothing can be picked up.
    public mutating func beginDrag(fromTraySlot slot: Int, now: Double) -> Int? {
        guard !isComplete, heldCat == nil, let cat = catInTray(slot: slot) else { return nil }
        places[cat] = .held(origin: .tray(slot: slot))
        drags += 1
        noteActivity(now)
        return cat
    }

    /// Picks up a cat lying on the child's pan: it leaves the pan at once (the beam reacts), the rest close up.
    public mutating func beginDrag(fromPanAt point: LineMatchPoint, now: Double) -> Int? {
        guard !isComplete, heldCat == nil else { return nil }
        guard let cell = landedCell(near: point, geometry: geometry(at: now)), let cat = landedCat(inCell: cell) else {
            return nil
        }
        places[cat] = .held(origin: .pan)
        closeUp(after: cell)
        drags += 1
        noteActivity(now)
        weightChanged(at: now)
        return cat
    }

    /// Lets the held cat go at `point` (the stylus).
    public mutating func endDrag(at point: LineMatchPoint, now: Double) -> CatBalanceDrop {
        guard let cat = heldCat, case .held(let origin) = places[cat] else { return .none }
        noteActivity(now)
        let landsAt = now + flightSeconds
        if CatBalanceLayout.childColumn(question.childSide).contains(point), let cell = nextCell {
            places[cat] = .flying(cell: cell, from: point, startedAt: now, landsAt: landsAt)
            if case .tray = origin { adds += 1 }
            return .placed(cell: cell)
        }
        if CatBalanceLayout.childColumn(question.givenSide).contains(point) {
            otherSideDrops += 1
            switch origin {
            case .tray(let slot):
                places[cat] = .returning(slot: slot, from: point, startedAt: now, landsAt: landsAt)
            case .pan:
                // Floats back onto the child's pan, where it came from.
                places[cat] = .flying(cell: nextCell ?? 0, from: point, startedAt: now, landsAt: landsAt)
            }
            return .otherSide(firstTime: otherSideDrops == 1)
        }
        switch origin {
        case .tray(let slot):
            places[cat] = .returning(slot: slot, from: point, startedAt: now, landsAt: landsAt)
            return .floatedBack
        case .pan:
            let slot = firstFreeTraySlot ?? 0
            places[cat] = .returning(slot: slot, from: point, startedAt: now, landsAt: landsAt)
            removes += 1
            return .toTray(slot: slot)
        }
    }

    // MARK: 確認 (Carter, 2026-12-06: the child decides when to be judged, like 連一連's 完成)

    /// 確認 lights up once a cat lies on the child's pan and none is in the air or on the stylus. It never says whether
    /// the count is right.
    public var canConfirm: Bool { !isComplete && childWeight > 0 && !isAirborne }

    /// Judges the cats lying on the child's pan against the given side. Right: the round is won and input closes; the
    /// finish follows once the beam is still. Wrong: one miss for the app's wrong-answer policy; the cats stay put and the
    /// idle hints wait until its Think Pause is over. An empty pan, or a cat still moving, is never judged.
    public mutating func confirm(now: Double) -> CatBalanceConfirm {
        guard !isComplete else { return .locked }
        guard !isAirborne else { return .moving }
        let count = childWeight
        guard count > 0 else { return .empty }
        confirms += 1
        guard count == givenWeight else {
            wrongConfirms += 1
            noteActivity(now + Double(WrongAnswerPolicy.thinkPauseSeconds))
            return .wrong(count: count)
        }
        isComplete = true
        confirmedAt = now
        noteActivity(now)
        return .right(count: count)
    }

    // MARK: Time

    /// Lands every cat due by `now` (in time order; the beam turns at each landing), then, after a right 確認, completes
    /// the round once the beam is level and still. A count that only balances never completes it.
    public mutating func advance(now: Double) -> [CatBalanceEvent] {
        var events: [CatBalanceEvent] = []
        while let (cat, time) = nextArrival(upTo: now) {
            switch places[cat] {
            case .flying(let cell, _, _, _):
                places[cat] = .pan(cell: cell)
                let count = childWeight
                maxChildCount = max(maxChildCount, count)
                events.append(.landed(count: count))
                weightChanged(at: time)
                if childWeight > givenWeight, !childHeavy {
                    childHeavy = true
                    overshoots += 1
                    if overshoots == 1 { events.append(.firstHeavy) }
                }
            case .returning(let slot, _, _, _):
                places[cat] = .tray(slot: slot)
            default:
                break
            }
            noteActivity(time)
            if !isAirborne { quietSince = time }
        }
        if let due = completionDue, now >= due {
            completedAt = due
            pawFlash = nil
            wiggle = nil
            events.append(.completed)
        }
        return events
    }

    private func nextArrival(upTo now: Double) -> (Int, Double)? {
        var best: (Int, Double)?
        for (cat, place) in places.enumerated() {
            switch place {
            case .flying(_, _, _, let at), .returning(_, _, _, let at):
                if at <= now, best.map({ at < $0.1 }) ?? true { best = (cat, at) }
            default:
                continue
            }
        }
        return best
    }

    /// The child's weight changed at `time`: the beam turns from where it is to the new tilt (unless it already heads
    /// there), and the heavy state is read again.
    private mutating func weightChanged(at time: Double) {
        if childWeight <= givenWeight { childHeavy = false }
        let target = targetTilt
        guard target != motion.to else { return }
        motion = CatBalanceTiltMotion(from: motion.tilt(at: time), to: target, startedAt: time,
                                      duration: reduceMotion ? Self.reducedBeamSeconds : Self.beamSeconds,
                                      springs: !reduceMotion)
    }

    /// A pan cat left `cell`: every cat behind it (lying or still flying in) moves down one cell.
    private mutating func closeUp(after cell: Int) {
        for cat in places.indices {
            switch places[cat] {
            case .pan(let c) where c > cell:
                places[cat] = .pan(cell: c - 1)
            case .flying(let c, let from, let start, let at) where c > cell:
                places[cat] = .flying(cell: c - 1, from: from, startedAt: start, landsAt: at)
            default:
                continue
            }
        }
    }

    // MARK: Hints (design §5.5)

    /// Polled on the model clock. After 8 s idle (not level, nothing in the air): level 1 — the lean, with the next
    /// counter cat or the last pan cat wiggling (twice a round at most). 10 s more with no action after a level 1:
    /// level 2 — count together (once a round). Any action restarts the wait. Never a miss.
    public mutating func idleHint(now: Double) -> CatBalanceHint? {
        guard !isComplete, !isBalanced, !isAirborne else { return nil }
        let level: Int
        let due: Double
        if lastHintLevel == 1, !levelTwoUsed {
            (level, due) = (2, lastActivityAt + Self.countTogetherSeconds)
        } else if levelOneHints < Self.maxLevelOneHints {
            (level, due) = (1, lastActivityAt + Self.idleHintSeconds)
        } else {
            return nil
        }
        guard now >= due else { return nil }
        lastActivityAt = now
        lastHintLevel = level
        helpLevel = max(helpLevel, level)
        if level == 2 {
            levelTwoUsed = true
            hintDemoStartedAt = now
            wiggle = nil
            return .countTogether
        }
        levelOneHints += 1
        if childWeight < givenWeight {
            wiggle = firstOccupiedTraySlot.map { CatBalanceWiggle(target: .traySlot($0), startedAt: now) }
            return .lighter
        }
        wiggle = CatBalanceWiggle(target: .panCell(childWeight - 1), startedAt: now)
        return .heavier
    }

    // MARK: Hit-testing

    /// The cell of the cat lying on the child's pan at `point`, or the nearest one within 30u.
    private func landedCell(near point: LineMatchPoint, geometry: CatBalanceGeometry) -> Int? {
        let side = question.childSide
        let cells = places.compactMap { place -> Int? in if case .pan(let cell) = place { return cell } else { return nil } }
        let rects = cells.map {
            CatBalanceLayout.cellRect($0, panCentreX: geometry.panCentreX(side), surfaceY: geometry.surfaceY(side))
        }
        return Self.nearest(point, in: rects, within: Self.nearCatDistance).map { cells[$0] }
    }

    /// The index of the rect containing `point` (the one whose centre is closest when several do), else of the nearest
    /// rect within `limit`.
    static func nearest(_ point: LineMatchPoint, in rects: [LineMatchRect], within limit: Double) -> Int? {
        var best: (index: Int, gap: Double, centre: Double)?
        for (index, rect) in rects.enumerated() {
            let dx = max(rect.x - point.x, 0, point.x - rect.maxX)
            let dy = max(rect.y - point.y, 0, point.y - rect.maxY)
            let gap = (dx * dx + dy * dy).squareRoot()
            let centre = point.distance(to: LineMatchPoint(x: rect.midX, y: rect.midY))
            guard gap <= limit else { continue }
            if let current = best, (gap, centre) >= (current.gap, current.centre) { continue }
            best = (index, gap, centre)
        }
        return best?.index
    }

    // MARK: Record (design §6.4; each judged 確認 is an `answer_attempt`, so answers, misses and first tries are the
    // tracker's, never these extras)

    /// A judged 確認's `answer_attempt` record: the count on the pan, which 確認 it was, and 一架一架數's off-by tags.
    public func confirmRecord(count: Int) -> (tags: [String], fields: [String: PerfValue]) {
        let diff = count - givenWeight
        var tags: [String] = []
        if diff == 1 { tags.append("over_by_1") }
        if diff == -1 { tags.append("under_by_1") }
        if abs(diff) >= 2 { tags.append("off_by_2plus") }
        return (tags, ["confirm": .int(confirms), "child_count": .int(count)])
    }

    public var resultFields: [String: PerfValue] {
        var fields: [String: PerfValue] = [
            "practice": .string(CatBalanceFacts.practice),
            "mode": .int(question.mode.rawValue),
            "target": .int(question.target),
            "given": .string(question.given.code),
            "given_side": .string(question.givenSide.code),
            "child_count": .int(childWeight),
            "adds": .int(adds),
            "removes": .int(removes),
            "overshoots": .int(overshoots),
            "max_child_count": .int(maxChildCount),
            "help_level": .int(helpLevel),
            "taps": .int(taps),
            "drags": .int(drags),
            "given_taps": .int(givenTaps),
            "other_side_drops": .int(otherSideDrops),
            "balanced": .bool(isComplete)
        ]
        if let confirmedAt { fields["seconds_to_confirm"] = .double(((confirmedAt - startedAt) * 10).rounded() / 10) }
        return fields
    }
}

// MARK: - Deal facts (design §6.4)

public enum CatBalanceFacts {
    /// `practice` of every 貓貓天平 deal and result.
    public static let practice = "cat_balance"

    /// Choice id of a judged 確認 in `answer_attempt` (the same id as 連一連's 完成 and 一架一架數's OK).
    public static let confirmChoice = "submit"

    /// The counter's ten slots, left to right, top row first.
    public static let slots = (0..<CatBalanceLayout.traySlotCount).map { "tray-\($0)" }
}

extension PerfChoiceCatalog {
    /// A dealt 貓貓天平 round: practice for the review (chance 1, no correct choice, `match_mode: guided`, never mastery
    /// evidence; unchanged by 確認, whose judged taps are still recorded as answers), with the round's own settings
    /// snapshot.
    public static func facts(catBalance question: CatBalanceQuestion, settings: CatBalanceSettings,
                             recentTargets: [Int]) -> PerfDealFacts {
        let extra: [String: PerfValue] = [
            "practice": .string(CatBalanceFacts.practice),
            "mode": .int(question.mode.rawValue),
            "target": .int(question.target),
            "given": .string(question.given.code),
            "given_side": .string(question.givenSide.code),
            "range": .int(settings.range.rawValue),
            "count_voice": .bool(settings.countVoice),
            "english": .bool(settings.english),
            "random_sides": .bool(settings.randomSides),
            "recent_targets": .strings(recentTargets.map(String.init)),
            LineMatchMode.fieldKey: .string(LineMatchMode.guided.rawValue)
        ]
        return PerfDealFacts(item: question.itemID, gen: QuestionGeneration.variants, level: question.level, chance: 1,
                             slots: CatBalanceFacts.slots, correctChoice: nil, tagsByChoice: [:], assetByChoice: [:],
                             extraDealtFields: extra)
    }
}
