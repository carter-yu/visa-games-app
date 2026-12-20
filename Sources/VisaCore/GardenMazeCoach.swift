import Foundation

// 椰子糖車車迷宮: what 椰子糖 shows and which gentle hint is due, as pure functions of the round on the model clock (ADR
// 0027). The board view draws them and the model says the lines; nothing here is ever a miss, and nothing waits for a
// timer of its own (each answer is read again from the walker and `now`).

/// 椰子糖's state in the car. Puppeteered without distorting the photo sticker: sway, bob, tilt, hop.
public enum GardenMazeMood: String, Sendable, Equatable, CaseIterable {
    /// Before the first move: 椰子糖 waves from the car at the green arrow.
    case waving
    /// Driving (moved within `GardenMazeCoach.drivingSeconds`): the car bounces and 椰子糖 wiggles.
    case driving
    /// A hedge bump or a dead end within `GardenMazeCoach.curiousSeconds`: a curious tilt and a little "?" (curious, not
    /// sad; the car stays where it is).
    case curious
    /// Waiting for the pen: a slow breathing bob.
    case waiting
    /// At the goal: the car drives out to the garage or the fish treats, then a hop and petals.
    case cheering
}

public enum GardenMazeCoach {
    /// The car counts as driving this long after its last move.
    public static let drivingSeconds = 0.35
    /// The curious look lasts this long after a bump or a dead end.
    public static let curiousSeconds = 1.2
    /// No move for this long: the way on glows (ghost dots along the next stretch toward the goal, never into a dead end).
    public static let wayAheadAfterSeconds = 8.0
    /// The ghost dots reach about two corridors ahead, one every `wayAheadSpacing`.
    public static let wayAheadLength = 280.0
    public static let wayAheadSpacing = 20.0
    /// No move for this long: the round's line again (the other pen boards' 20 s re-prompt), once per quiet stretch.
    public static let repromptAfterSeconds = 20.0
    /// The dotted trail behind the car: one dot every this many units, from the start.
    public static let trailSpacing = 18.0
    /// After the arrival: the car drives out through the goal gate for `driveOutSeconds`, 椰子糖 cheers, and the stamp
    /// follows `celebrationSeconds` after the arrival.
    public static let driveOutSeconds = 0.9
    public static let celebrationSeconds = 2.2
    /// One spoken line (the same key) at most once in this long, so a child pushing at a hedge or a dead end is not
    /// talked at.
    public static let lineCooldownSeconds = 8.0

    /// 椰子糖's state at `now`.
    public static func mood(_ walker: GardenMazeWalker, now: Double) -> GardenMazeMood {
        if walker.isComplete { return .cheering }
        // Each span is compared against its deadline (now − start drifts below the span in floating point).
        if let recent = [walker.lastBumpAt, walker.lastDeadEndAt].compactMap({ $0 }).max(), now >= recent,
           now < recent + curiousSeconds {
            return .curious
        }
        if let moved = walker.lastMovedAt, now >= moved, now < moved + drivingSeconds { return .driving }
        return walker.distance > 0 ? .waiting : .waving
    }

    /// 椰子糖's state on a board: as `mood(_:now:)`, and curious for `curiousSeconds` after a wrong lane's number too.
    public static func mood(_ board: GardenMazeBoard, now: Double) -> GardenMazeMood {
        if !board.isComplete, let at = board.lastWrongTurnAt, now >= at, now < at + curiousSeconds { return .curious }
        return mood(board.walker, now: now)
    }

    /// 數住兜風: the soft bump at a wrong lane's number (the walker's 6% squash and rebound for 0.3 s), 0 otherwise.
    public static func wrongTurnSquash(_ board: GardenMazeBoard, now: Double) -> Double {
        guard let at = board.lastWrongTurnAt else { return 0 }
        let t = now - at
        guard t >= 0, t < GardenMazeWalker.bumpSeconds else { return 0 }
        return GardenMazeWalker.bumpSquash * sin(Double.pi * t / GardenMazeWalker.bumpSeconds)
    }

    /// 數住兜風: while the car waits on a wrong lane, the way back to its fork glows (dots from the car to the junction,
    /// the junction's ring): "drive back to the fork". It never points along the right way (the numbers do that).
    public static func backToFork(_ board: GardenMazeBoard) -> (junction: LineMatchPoint, dots: [LineMatchPoint])? {
        guard !board.isComplete, let route = board.countRoute, let resting = board.restingWrongLane,
              route.lane(ofEdge: board.walker.position.edge).map({ $0.fork == resting.fork && $0.lane == resting.lane }) == true
        else { return nil }
        let walker = board.walker
        guard let back = walker.graph.position(of: resting.fork + 1),
              let way = walker.graph.route(from: walker.position, to: back) else { return nil }
        return (route.junction(resting.fork), Array(walker.graph.samples(along: way, spacing: wayAheadSpacing).dropFirst()))
    }

    /// Seconds since the car last moved (since `roundStart` before its first move).
    public static func idleSeconds(_ walker: GardenMazeWalker, roundStart: Double, now: Double) -> Double {
        max(0, now - (walker.lastMovedAt ?? roundStart))
    }

    /// The ghost dots once the car has rested `wayAheadAfterSeconds`: along the one way on to the goal, from just ahead of
    /// the car, at most `wayAheadLength` long. Empty before that, when complete, or while no goal can be reached.
    public static func wayAhead(_ walker: GardenMazeWalker, roundStart: Double, now: Double) -> [LineMatchPoint] {
        guard !walker.isComplete, now >= (walker.lastMovedAt ?? roundStart) + wayAheadAfterSeconds,
              let way = walker.wayToGoal else { return [] }
        let dots = Int(wayAheadLength / wayAheadSpacing)
        return Array(walker.graph.samples(along: way, spacing: wayAheadSpacing).dropFirst().prefix(dots))
    }

    /// The junction the car rests at and the directions of its ways not driven yet: they shimmer (stop and choose).
    public static func shimmer(_ walker: GardenMazeWalker, now: Double) -> (node: Int, ways: [LineMatchPoint])? {
        guard let node = walker.restingJunction(now: now) else { return nil }
        let ways = walker.unexploredEdges(at: node).map { GardenMazeGraph.leaving(walker.graph.edges[$0], node: node) }
        return ways.isEmpty ? nil : (node, ways)
    }

    /// 補條馬路: the tray glows (pick a piece) while the slot is empty and no wrong tile is wobbling: at once when the car
    /// waits at the broken edge, otherwise after a quiet `wayAheadAfterSeconds`.
    public static func trayGlows(_ board: GardenMazeBoard, roundStart: Double, now: Double) -> Bool {
        guard board.question.submode == .fixRoad, board.placedTile == nil, !board.isComplete,
              board.wobblingTile(now: now) == nil else { return false }
        if let node = board.walker.carNode, board.walker.graph.nodes[node].role == .socket { return true }
        return now >= (board.walker.lastMovedAt ?? roundStart) + wayAheadAfterSeconds
    }

    /// The dotted trail from the start to the car (backing up pulls it in).
    public static func trail(_ walker: GardenMazeWalker) -> [LineMatchPoint] {
        guard let route = walker.trail else { return [] }
        return walker.graph.samples(along: route, spacing: trailSpacing)
    }

    /// Whether the round's line is due again: the car has rested `repromptAfterSeconds` since `since` (the later of its last
    /// move and the last time the line was said), and the round is still open.
    public static func repromptDue(_ walker: GardenMazeWalker, roundStart: Double, lastSaid: Double?, now: Double) -> Bool {
        guard !walker.isComplete else { return false }
        let since = max(walker.lastMovedAt ?? roundStart, lastSaid ?? roundStart)
        return now >= since + repromptAfterSeconds
    }

    /// The finish drive: 0 at the arrival, 1 once the car stands by the goal prop (eased out; at once with Reduce Motion).
    public static func driveOut(_ walker: GardenMazeWalker, now: Double, reduceMotion: Bool) -> Double {
        guard let finished = walker.finishedAt else { return 0 }
        if reduceMotion || now >= finished + driveOutSeconds { return 1 }
        let t = min(max((now - finished) / driveOutSeconds, 0), 1)
        return 1 - (1 - t) * (1 - t)
    }
}
