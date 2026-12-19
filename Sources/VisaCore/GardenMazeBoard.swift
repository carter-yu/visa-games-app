import Foundation

// 椰子糖車車迷宮: one dealt round (ADR 0027). The walker drives every sub-mode; 補條馬路 adds the tile in the slot and
// 數住兜風＋派禮物 the stones that bloom and the gifts delivered. A value on the model clock: the view runs pen events on a
// local copy and hands it to the model, which keeps only a board that grew from its own (`isSuccessor`). Practice only:
// no event here is a miss, a wrong tile simply bounces back, nothing touches fuel.

public enum GardenMazeEvent: Sendable, Equatable {
    case walker(GardenMazeMove)
    /// 數住兜風＋派禮物: the stone `number` bloomed as the car reached it (said once per round, in order).
    case bloomed(number: Int)
    /// 數住兜風＋派禮物: the car pulled up at (or the child tapped) a mailbox: the gift went in, its flag popped up.
    case delivered(mailbox: Int)
}

/// What putting a tile into the 補條馬路 slot did.
public enum GardenMazeTilePlacement: Sendable, Equatable {
    /// The one right tile: the whole road now leads to this place; the car can drive there.
    case fixed(GardenMazeDestination)
    /// Any other tile: it wobbles and floats back to the tray (never a miss).
    case wrong(tile: Int)
    case alreadyFixed
    case ignored
}

public struct GardenMazeBoard: Sendable, Equatable {
    /// How long a wrong tile wobbles before it is back in the tray.
    public static let wrongTileSeconds = 1.2
    /// A stone blooms once the car is this close to it along the road.
    public static let bloomReach = 12.0

    public let question: GardenMazeQuestion
    public private(set) var walker: GardenMazeWalker
    /// 補條馬路: the tile in the slot (only ever the right one) and every tile tried, in order.
    public private(set) var placedTile: Int?
    public private(set) var tileTries: [Int] = []
    public private(set) var lastWrongTile: Int?
    public private(set) var lastWrongAt: Double?
    /// When the right tile went in (the board's clock): the tile's snap and the road lighting up.
    public private(set) var placedAt: Double?
    /// 數住兜風＋派禮物: the stones bloomed (1, 2, 3 … in order) and the mailboxes delivered, each with when it happened
    /// (the bloom's pop, the flag going up).
    public private(set) var bloomed: [Int] = []
    public private(set) var bloomTimes: [Double] = []
    public private(set) var delivered: [Int] = []
    public private(set) var deliveryTimes: [Double] = []

    public init(question: GardenMazeQuestion) {
        self.question = question
        let key = "\(question.round)|\(question.itemID)"
        switch question.submode {
        case .carWalk:
            let grid = GardenMazePack.walkPuzzle(question.puzzleID).grid(mirrored: question.mirrored)
            walker = GardenMazeWalker(graph: grid.graph, key: key, facingLeft: grid.startGate == .right)
        case .fixRoad:
            let puzzle = GardenMazePack.fixRoadPuzzle(question.puzzleID).oriented(mirrored: question.mirrored)
            walker = GardenMazeWalker(graph: puzzle.graph(), key: key)
        case .countDelivery:
            let puzzle = GardenMazePack.countDeliveryPuzzle(question.puzzleID).oriented(mirrored: question.mirrored)
            walker = GardenMazeWalker(graph: puzzle.graph, key: key)
        }
    }

    // MARK: The round's puzzle, as laid out

    public var walkPuzzle: GardenMazeWalkPuzzle? {
        question.submode == .carWalk ? GardenMazePack.walkPuzzle(question.puzzleID) : nil
    }

    public var walkGrid: GardenMazeGrid? { walkPuzzle?.grid(mirrored: question.mirrored) }

    public var fixRoadPuzzle: GardenMazeFixRoadPuzzle? {
        question.submode == .fixRoad
            ? GardenMazePack.fixRoadPuzzle(question.puzzleID).oriented(mirrored: question.mirrored) : nil
    }

    public var countPuzzle: GardenMazeCountDeliveryPuzzle? {
        question.submode == .countDelivery
            ? GardenMazePack.countDeliveryPuzzle(question.puzzleID).oriented(mirrored: question.mirrored) : nil
    }

    public var isComplete: Bool { walker.isComplete }

    /// 數住兜風＋派禮物: every gift delivered (the arch's flowers open).
    public var allDelivered: Bool { countPuzzle.map { delivered.count == $0.mailboxes.count } ?? true }

    /// The goal the round heads for on 車車搵路 (the garage or the fish treats).
    public var goalProp: GardenMazeGoalProp? { walkPuzzle?.goalProp }

    // MARK: Pen events

    public mutating func penDown(at point: LineMatchPoint, now: Double) -> GardenMazePenDown {
        walker.penDown(at: point, now: now)
    }

    /// The walker's moves, with the stones and gifts passed on the way said before an arrival.
    public mutating func penMove(to point: LineMatchPoint, now: Double) -> [GardenMazeEvent] {
        let moves = walker.penMove(to: point, now: now)
        var events = moves.filter { if case .arrived = $0 { return false } else { return true } }.map(GardenMazeEvent.walker)
        if question.submode == .countDelivery { events += collectRoadside(now: now) }
        events += moves.filter { if case .arrived = $0 { return true } else { return false } }.map(GardenMazeEvent.walker)
        return events
    }

    public mutating func penUp() { walker.penUp() }
    public mutating func cancelStroke() { walker.cancelStroke() }

    /// 數住兜風＋派禮物: stones reached bloom in order; mailboxes reached get their gift.
    private mutating func collectRoadside(now: Double) -> [GardenMazeEvent] {
        guard let puzzle = countPuzzle else { return [] }
        let s = walker.position.s
        var events: [GardenMazeEvent] = []
        let stones = puzzle.stoneArcLengths(question.countRange)
        while bloomed.count < stones.count, s >= stones[bloomed.count] - Self.bloomReach {
            bloomed.append(bloomed.count + 1)
            bloomTimes.append(now)
            events.append(.bloomed(number: bloomed.count))
        }
        for index in puzzle.mailboxes.indices where !delivered.contains(index)
            && s >= puzzle.mailboxArcLength(index) - GardenMazeCountDeliveryPuzzle.pullUpReach {
            delivered.append(index)
            deliveryTimes.append(now)
            events.append(.delivered(mailbox: index))
        }
        return events
    }

    /// 數住兜風＋派禮物: a tap on a friend's mailbox delivers the gift when the car is near it.
    public mutating func tapMailbox(_ index: Int, now: Double) -> Bool {
        guard let puzzle = countPuzzle, puzzle.mailboxes.indices.contains(index), !delivered.contains(index),
              abs(walker.position.s - puzzle.mailboxArcLength(index)) <= GardenMazeCountDeliveryPuzzle.tapReach else {
            return false
        }
        delivered.append(index)
        deliveryTimes.append(now)
        return true
    }

    /// 補條馬路: put tray tile `index` into the slot. The right one stays and grows the road; any other bounces back.
    public mutating func placeTile(_ index: Int, now: Double) -> GardenMazeTilePlacement {
        guard let puzzle = fixRoadPuzzle, !walker.isComplete, puzzle.tiles.indices.contains(index) else { return .ignored }
        guard placedTile == nil else { return .alreadyFixed }
        tileTries.append(index)
        let tile = puzzle.tiles[index]
        if let destination = puzzle.destination(with: tile) {
            placedTile = index
            placedAt = now
            walker.adopt(graph: puzzle.graph(tile: tile))
            return .fixed(destination)
        }
        lastWrongTile = index
        lastWrongAt = now
        return .wrong(tile: index)
    }

    /// The wrong tile still wobbling at `now`, if any. None once the right tile is in (it takes the slot; the wrong one is
    /// back in the tray at once).
    public func wobblingTile(now: Double) -> Int? {
        // Against the deadline itself (now − at drifts below the span in floating point).
        guard placedTile == nil, let tile = lastWrongTile, let at = lastWrongAt, now >= at,
              now < at + Self.wrongTileSeconds else { return nil }
        return tile
    }

    // MARK: Successor rule and records

    /// Only a board that grew from `older` on the same round: the walker's rule, and the tiles tried, stones bloomed and
    /// gifts delivered only ever grow (a fixed road stays fixed).
    public func isSuccessor(of older: GardenMazeBoard) -> Bool {
        question == older.question && walker.isSuccessor(of: older.walker) && tileTries.starts(with: older.tileTries)
            && (older.placedTile == nil || placedTile == older.placedTile) && bloomed.starts(with: older.bloomed)
            && bloomTimes.starts(with: older.bloomTimes) && deliveryTimes.starts(with: older.deliveryTimes)
            && delivered.starts(with: older.delivered)
    }

    /// `round_result` extras: practice exposure (never mastery evidence).
    public var resultFields: [String: PerfValue] {
        var fields = walker.resultFields
        fields["practice"] = .string(GardenMazeFacts.practice)
        fields["submode"] = .string(question.submode.rawValue)
        fields["puzzle"] = .string(question.puzzleID)
        fields["mirrored"] = .bool(question.mirrored)
        if let puzzle = fixRoadPuzzle {
            fields["tiles_tried"] = .int(tileTries.count)
            fields["tile_first_try"] = .bool(tileTries.first == puzzle.correctTile)
        }
        if let puzzle = countPuzzle {
            fields["stones_bloomed"] = .int(bloomed.count)
            fields["stones_total"] = .int(question.countRange.rawValue)
            fields["gifts_delivered"] = .int(delivered.count)
            fields["gifts_total"] = .int(puzzle.mailboxes.count)
        }
        return fields
    }
}

// MARK: - Deal facts

public enum GardenMazeFacts {
    /// `practice` of every 椰子糖車車迷宮 deal and result.
    public static let practice = "garden_maze"
    /// One way to go: the route (nothing to pick, nothing to guess).
    public static let slots = ["route"]
}

extension PerfChoiceCatalog {
    /// A dealt 椰子糖車車迷宮 round: practice for the review (chance 1, no correct choice, `match_mode: guided`, never
    /// mastery evidence), with the round's own settings snapshot.
    public static func facts(gardenMaze question: GardenMazeQuestion, settings: GardenMazeSettings) -> PerfDealFacts {
        let extra: [String: PerfValue] = [
            "practice": .string(GardenMazeFacts.practice),
            "submode": .string(question.submode.rawValue),
            "puzzle": .string(question.puzzleID),
            "mirrored": .bool(question.mirrored),
            "count_range": .int(question.countRange.rawValue),
            "english": .bool(question.englishCounting),
            "enabled_submodes": .strings(settings.enabledSubmodes.map(\.rawValue)),
            LineMatchMode.fieldKey: .string(LineMatchMode.guided.rawValue)
        ]
        return PerfDealFacts(item: question.itemID, gen: QuestionGeneration.variants, level: question.level, chance: 1,
                             slots: GardenMazeFacts.slots, correctChoice: nil, tagsByChoice: [:], assetByChoice: [:],
                             extraDealtFields: extra)
    }
}
