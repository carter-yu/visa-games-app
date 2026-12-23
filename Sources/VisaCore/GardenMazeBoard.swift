import Foundation

// 椰子糖車車迷宮: one dealt round (ADR 0027). The walker drives every car game; 補條馬路 adds the tile in the slot and
// 數住兜風 the stones that bloom, the gifts delivered, the forks reached and the wrong lanes tried. A value on the model
// clock: the view runs pen events on a local copy and hands it to the model, which keeps only a board that grew from its
// own (`isSuccessor`). Practice only: no event here is a miss, a wrong tile simply bounces back, a wrong lane is a soft
// bump, nothing touches fuel.

public enum GardenMazeEvent: Sendable, Equatable {
    case walker(GardenMazeMove)
    /// 數住兜風: the stone `number` bloomed as the car reached it (said once per round, in order).
    case bloomed(number: Int)
    /// 數住兜風: the car pulled up at (or the child tapped) a mailbox: the gift went in, its flag popped up.
    case delivered(mailbox: Int)
    /// 數住兜風: the car stopped at fork `fork` for the first time ("what comes after …?").
    case forkReached(fork: Int)
    /// 數住兜風: the car reached the wrong number on lane `lane` of fork `fork`: a soft bump and 「揸返去路口」 (never a miss).
    case wrongTurn(fork: Int, lane: Int)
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

/// 數住兜風: a wrong lane the car reached, and when.
public struct GardenMazeWrongTurn: Sendable, Equatable {
    public let fork: Int
    public let lane: Int
    public let at: Double

    public init(fork: Int, lane: Int, at: Double) {
        self.fork = fork
        self.lane = lane
        self.at = at
    }
}

public struct GardenMazeBoard: Sendable, Equatable {
    /// How long a wrong tile wobbles before it is back in the tray.
    public static let wrongTileSeconds = 1.2
    /// A stone blooms (or a wrong lane's stone bumps) once the car is this close to it along the road.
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
    /// 數住兜風: the forks the car has stopped at (each once, in order) and every wrong lane reached.
    public private(set) var forksReached: [Int] = []
    public private(set) var wrongTurns: [GardenMazeWrongTurn] = []
    /// The wrong lane the car is at now (a new visit counts again after it has left the lane's stone).
    public private(set) var restingWrongLane: GardenMazeWrongTurn?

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
            let route = GardenMazePack.countRoute(question.puzzleID).oriented(mirrored: question.mirrored)
            walker = GardenMazeWalker(graph: route.graph, key: key)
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

    public var countRoute: GardenMazeCountRoute? {
        question.submode == .countDelivery
            ? GardenMazePack.countRoute(question.puzzleID).oriented(mirrored: question.mirrored) : nil
    }

    public var isComplete: Bool { walker.isComplete }

    /// 數住兜風: every gift delivered (the arch's flowers open).
    public var allDelivered: Bool { countRoute.map { delivered.count == $0.mailboxes.count } ?? true }

    /// 數住兜風: the number the child is looking for now (nil once every stone has bloomed).
    public var nextNumber: Int? {
        guard let route = countRoute, bloomed.count < route.stoneCount else { return nil }
        return bloomed.count + 1
    }

    /// When the car last reached a wrong lane's stone (the soft bump and the curious look).
    public var lastWrongTurnAt: Double? { wrongTurns.last?.at }

    /// The goal the round heads for on 車車搵路 (the garage or the fish treats).
    public var goalProp: GardenMazeGoalProp? { walkPuzzle?.goalProp }

    // MARK: Pen events

    public mutating func penDown(at point: LineMatchPoint, now: Double) -> GardenMazePenDown {
        walker.penDown(at: point, now: now)
    }

    /// The walker's moves, with the stones, gifts, forks and wrong lanes passed on the way said before an arrival.
    public mutating func penMove(to point: LineMatchPoint, now: Double) -> [GardenMazeEvent] {
        let moves = walker.penMove(to: point, now: now)
        var events = moves.filter { if case .arrived = $0 { return false } else { return true } }.map(GardenMazeEvent.walker)
        if question.submode == .countDelivery { events += collectRoadside(moves: moves, now: now) }
        events += moves.filter { if case .arrived = $0 { return true } else { return false } }.map(GardenMazeEvent.walker)
        return events
    }

    public mutating func penUp() { walker.penUp() }
    public mutating func cancelStroke() { walker.cancelStroke() }

    /// 數住兜風: stones reached on the main road bloom in order and mailboxes reached get their gift; the car's first stop
    /// at a fork (a pause there, or resting on its junction) is noted; a wrong lane's stone reached gives a soft bump (once
    /// per visit).
    private mutating func collectRoadside(moves: [GardenMazeMove], now: Double) -> [GardenMazeEvent] {
        guard let route = countRoute else { return [] }
        var events: [GardenMazeEvent] = []
        var stops: [Int] = []
        for case .junctionPause(let node) in moves { stops.append(node) }
        if let node = walker.carNode { stops.append(node) }
        for node in stops {
            let fork = node - 1
            if route.forks.indices.contains(fork), !forksReached.contains(fork) {
                forksReached.append(fork)
                events.append(.forkReached(fork: fork))
            }
        }
        let position = walker.position
        if let lane = route.lane(ofEdge: position.edge) {
            if position.s >= GardenMazeCountRoute.forkStone - Self.bloomReach {
                if restingWrongLane.map({ $0.fork != lane.fork || $0.lane != lane.lane }) ?? true {
                    let turn = GardenMazeWrongTurn(fork: lane.fork, lane: lane.lane, at: now)
                    restingWrongLane = turn
                    wrongTurns.append(turn)
                    events.append(.wrongTurn(fork: lane.fork, lane: lane.lane))
                }
            } else {
                restingWrongLane = nil
            }
        } else {
            restingWrongLane = nil
        }
        guard let arc = route.mainArc(of: position) else { return events }
        let stones = route.stoneArcLengths()
        while bloomed.count < stones.count, arc >= stones[bloomed.count] - Self.bloomReach {
            bloomed.append(bloomed.count + 1)
            bloomTimes.append(now)
            events.append(.bloomed(number: bloomed.count))
        }
        for index in route.mailboxes.indices where !delivered.contains(index)
            && arc >= route.mailboxArcLength(index) - GardenMazeCountRoute.pullUpReach {
            delivered.append(index)
            deliveryTimes.append(now)
            events.append(.delivered(mailbox: index))
        }
        return events
    }

    /// 數住兜風: a tap on a friend's mailbox delivers the gift when the car is near it along the main road.
    public mutating func tapMailbox(_ index: Int, now: Double) -> Bool {
        guard let route = countRoute, route.mailboxes.indices.contains(index), !delivered.contains(index),
              let arc = route.mainArc(of: walker.position),
              abs(arc - route.mailboxArcLength(index)) <= GardenMazeCountRoute.tapReach else {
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
            && delivered.starts(with: older.delivered) && forksReached.starts(with: older.forksReached)
            && wrongTurns.starts(with: older.wrongTurns)
    }

    /// `round_result` extras: practice exposure (never mastery evidence).
    public var resultFields: [String: PerfValue] {
        var fields = walker.resultFields
        fields["practice"] = .string(GardenMazeFacts.practice)
        fields["submode"] = .string(question.submode.rawValue)
        fields["puzzle"] = .string(question.puzzleID)
        fields["mirrored"] = .bool(question.mirrored)
        fields["theme"] = .string(question.theme.rawValue)
        if let puzzle = fixRoadPuzzle {
            fields["tiles_tried"] = .int(tileTries.count)
            fields["tile_first_try"] = .bool(tileTries.first == puzzle.correctTile)
        }
        if let route = countRoute {
            fields["stones_bloomed"] = .int(bloomed.count)
            fields["stones_total"] = .int(route.stoneCount)
            fields["gifts_delivered"] = .int(delivered.count)
            fields["gifts_total"] = .int(route.mailboxes.count)
            fields["forks_reached"] = .int(forksReached.count)
            fields["forks_total"] = .int(route.forks.count)
            fields["wrong_turns"] = .int(wrongTurns.count)
        }
        return fields
    }
}

// MARK: - Deal facts

public enum GardenMazeFacts {
    /// `practice` of every deal and result of the three 椰子糖車車迷宮 cards.
    public static let practice = "garden_maze"
    /// One way to go: the route (nothing to pick, nothing to guess).
    public static let slots = ["route"]
}

extension PerfChoiceCatalog {
    /// A dealt 椰子糖車車迷宮 round: practice for the review (chance 1, no correct choice, `match_mode: guided`, never
    /// mastery evidence), with the round's route, bank, theme and 迷宮設定 snapshot (英文數數).
    public static func facts(gardenMaze question: GardenMazeQuestion) -> PerfDealFacts {
        var extra: [String: PerfValue] = [
            "practice": .string(GardenMazeFacts.practice),
            "submode": .string(question.submode.rawValue),
            "puzzle": .string(question.puzzleID),
            "mirrored": .bool(question.mirrored),
            "theme": .string(question.theme.rawValue),
            "english": .bool(question.englishCounting),
            LineMatchMode.fieldKey: .string(LineMatchMode.guided.rawValue)
        ]
        if question.submode == .countDelivery {
            let route = GardenMazePack.countRoute(question.puzzleID)
            extra["stones_total"] = .int(route.stoneCount)
            extra["forks_total"] = .int(route.forks.count)
        }
        return PerfDealFacts(item: question.itemID, gen: QuestionGeneration.variants, level: question.level, chance: 1,
                             slots: GardenMazeFacts.slots, correctChoice: nil, tagsByChoice: [:], assetByChoice: [:],
                             extraDealtFields: extra)
    }
}
