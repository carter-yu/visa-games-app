import Foundation

// 椰子糖車車迷宮: the pen-follow reducer (ADR 0027). 椰子糖's toy car follows the pen along the corridor graph, on the model
// clock (seconds; the view passes `Date().timeIntervalSinceReferenceDate`). Unlike the three single-road engines
// (`LineMatchGuidedBoard`, `ShapeTraceBoard`, `OrientedLineBoard`) the maze branches, so the car may back up and may drive
// into a dead end. Practice only: nothing here is ever a miss, nothing resets the car, nothing touches fuel.
//
// Anti-tunnelling, for a 4-year-old's Wacom on a big TV:
// 1. The pen counts only through the nearest centre line of the WHOLE graph. A hedge sits on the boundary between two
//    corridors, so a pen across it is nearer the other corridor's centre line than the car's (the Voronoi rule).
// 2. That corridor must be within `leadLimit` of the car along the graph. A pen that is close to the car in space but far
//    along the graph has crossed a hedge: a soft bump (squash and rebound), never a jump.
// 3. Each pen event is walked in sub-steps of at most `interpolationStep` from the last pen point, and the car moves at
//    most `maxStep` per event, so even a 400u jump cannot skip a junction or cross a hedge.

public enum GardenMazePenDown: Sendable, Equatable {
    /// Within `grabRadius` of the car: the pen holds it.
    case grabbed
    /// On a corridor the car can reach within `leadLimit`: the pen holds it (lifting the pen never resets the car, so a
    /// stroke resumed beside it or along the way it came simply goes on).
    case slidOn
    /// On the goal: start from the car (a gentle line, never a miss); sliding onto the car takes hold.
    case wrongStart
    /// Anywhere else: the car waits (the hint after `hintAfterSeconds`).
    case notNear
    /// The round is complete.
    case ignored
}

public enum GardenMazeMove: Sendable, Equatable {
    /// The car drove.
    case moved
    /// The pen is on the car's corridor but only a little behind it (`backtrackDeadband`): the car holds still.
    case held
    /// The car waits at a junction until the pen is `junctionCommit` into one of its ways (counted once per stop).
    case junctionPause(node: Int)
    /// The car reached a dead end (`firstTime` for the first visit of that dead end this round).
    case deadEnd(node: Int, firstTime: Bool)
    /// The pen crossed a hedge near the car: a soft squash and rebound, the car stays (counted at most once per
    /// `bumpCooldown`).
    case bumped
    /// The pen is off the road or far from the car: the car waits.
    case away
    /// The car reached a goal: the round is complete.
    case arrived(node: Int)
    case ignored
}

public struct GardenMazeWalker: Sendable, Equatable {
    /// The three pen engines' numbers (`LineMatchGuidedBoard`): take hold within 90u, at most 60u per event, wait when the
    /// pen is more than 150u ahead.
    public static let grabRadius = 90.0
    public static let maxStep = 60.0
    public static let leadLimit = 150.0
    /// Each pen event is walked in sub-steps this long at most.
    public static let interpolationStep = 20.0
    /// The pen must be this far into a junction's way before the car leaves the junction (stop and choose).
    public static let junctionCommit = 30.0
    /// The pen must be this far behind the car before it backs up (no back-and-forth jitter).
    public static let backtrackDeadband = 24.0
    /// The car arrives once it is this close to a goal along the road.
    public static let arrivalSlack = 24.0
    /// The pen away from the car for this long during a stroke: the glow ring and 「椰子糖等緊你」.
    public static let hintAfterSeconds = 2.0
    /// A wall bump is counted at most once in this long (the squash still plays).
    public static let bumpCooldown = 0.6
    /// The squash and rebound: 6% for 0.3 s.
    public static let bumpSquash = 0.06
    public static let bumpSeconds = 0.3
    /// The car resting this long at a junction: the open ways shimmer.
    public static let shimmerAfterSeconds = 0.4

    /// The round this walker belongs to (deal seed and item): a copy from another round is never a successor.
    public let key: String
    public private(set) var graph: GardenMazeGraph
    public private(set) var position: GardenMazePosition
    /// Unit direction of the car's last move.
    public private(set) var heading = LineMatchPoint(x: 1, y: 0)
    /// The car faces left (the car and 椰子糖 are mirrored); it keeps its facing while it drives up or down.
    public private(set) var facingLeft: Bool
    public private(set) var dragging = false
    public private(set) var holding = false
    public private(set) var lastPen: LineMatchPoint?
    public private(set) var awaySince: Double?
    /// +1 on every accepted pen event: the model keeps only a board that grew from its own (`isSuccessor`).
    public private(set) var revision = 0
    public private(set) var visitedEdges: Set<Int> = []
    public private(set) var deadEndsFound: Set<Int> = []
    /// The dead end the car sits at (a new visit is counted after it has left).
    public private(set) var restingDeadEnd: Int?
    public private(set) var pausedJunction: Int?
    public private(set) var arrivedAt: Int?
    public private(set) var strokes = 0
    public private(set) var lifts = 0
    public private(set) var wrongStarts = 0
    public private(set) var wallBumps = 0
    public private(set) var deadEndEntries = 0
    public private(set) var junctionPauses = 0
    public private(set) var distance = 0.0
    public private(set) var backtrackDistance = 0.0
    public private(set) var deviationSum = 0.0
    public private(set) var deviationSamples = 0
    public private(set) var lastBumpAt: Double?
    public private(set) var lastCountedBumpAt: Double?
    public private(set) var lastMovedAt: Double?
    public private(set) var lastDeadEndAt: Double?
    public private(set) var startedAt: Double?
    public private(set) var finishedAt: Double?

    /// `facingLeft`: how the car first faces (into the maze from its gate); by default the way its first road leaves.
    public init(graph: GardenMazeGraph, key: String, facingLeft: Bool? = nil) {
        self.graph = graph
        self.key = key
        position = graph.position(of: graph.start) ?? GardenMazePosition(edge: 0, s: 0)
        var left = false
        if let first = graph.adjacency.indices.contains(graph.start) ? graph.adjacency[graph.start].first : nil {
            let leaving = GardenMazeGraph.leaving(graph.edges[first], node: graph.start)
            heading = leaving
            left = leaving.x < -0.3
        }
        self.facingLeft = facingLeft ?? left
    }

    public var isComplete: Bool { arrivedAt != nil }
    public var carPoint: LineMatchPoint { graph.point(at: position) }
    /// The node the car sits on, if any.
    public var carNode: Int? { graph.node(at: position, tolerance: 1) }

    /// The way from the start to the car: the dotted trail behind it. Backing up shortens it.
    public var trail: GardenMazeRoute? {
        guard let start = graph.position(of: graph.start) else { return nil }
        return graph.route(from: start, to: position)
    }

    /// The way on from the car to the nearest reachable goal: the idle hint's ghost dots. It never leads into a dead end
    /// (from inside one it leads back out); nil while no goal can be reached (補條馬路 before the tile).
    public var wayToGoal: GardenMazeRoute? {
        graph.goals.compactMap { goal in graph.position(of: goal).flatMap { graph.route(from: position, to: $0) } }
            .min { $0.length < $1.length }
    }

    /// The glow ring and the waiting line: the pen away from the car for 2 s during a stroke.
    public func showsHint(now: Double) -> Bool {
        guard dragging, let since = awaySince else { return false }
        return now >= since + Self.hintAfterSeconds
    }

    /// 0…1 squash of the bump rebound at `now` (0 when none is playing).
    public func bumpAmount(now: Double) -> Double {
        guard let at = lastBumpAt else { return 0 }
        let t = now - at
        guard t >= 0, t < Self.bumpSeconds else { return 0 }
        return Self.bumpSquash * sin(Double.pi * t / Self.bumpSeconds)
    }

    /// The junction the car has been resting at for `shimmerAfterSeconds` (its open ways shimmer), if any.
    public func restingJunction(now: Double) -> Int? {
        guard !isComplete, let node = carNode, graph.nodes[node].role == .junction else { return nil }
        // Against the deadline itself (now − moved drifts below the span in floating point).
        if let moved = lastMovedAt, now < moved + Self.shimmerAfterSeconds { return nil }
        return node
    }

    /// The ways out of `node` the car has not driven yet.
    public func unexploredEdges(at node: Int) -> [Int] {
        guard graph.adjacency.indices.contains(node) else { return [] }
        return graph.adjacency[node].filter { !visitedEdges.contains($0) }
    }

    // MARK: Pen events

    public mutating func penDown(at point: LineMatchPoint, now: Double) -> GardenMazePenDown {
        dragging = false
        holding = false
        awaySince = nil
        pausedJunction = nil
        lastPen = point
        guard !isComplete else { return .ignored }
        revision += 1
        strokes += 1
        if startedAt == nil { startedAt = now }
        if point.distance(to: carPoint) <= Self.grabRadius {
            dragging = true
            holding = true
            return .grabbed
        }
        if let projection = graph.nearest(to: point), projection.offset <= graph.edges[projection.edge].judgeHalfWidth,
           let route = graph.route(from: position, to: GardenMazePosition(edge: projection.edge, s: projection.s)),
           route.length <= Self.leadLimit {
            dragging = true
            holding = true
            return .slidOn
        }
        // Elsewhere the car waits; the stroke takes hold if it slides onto the car (a child who started on the goal
        // simply drags back to the car).
        dragging = true
        awaySince = now
        if graph.goals.contains(where: { graph.nodes[$0].point.distance(to: point) <= Self.grabRadius }) {
            wrongStarts += 1
            return .wrongStart
        }
        return .notNear
    }

    /// The pen moved to `point`: the way from the last pen point is walked in sub-steps; the car moves at most
    /// `maxStep` in all. Returns what happened, in order.
    public mutating func penMove(to point: LineMatchPoint, now: Double) -> [GardenMazeMove] {
        guard dragging, !isComplete else { return [.ignored] }
        revision += 1
        var from = lastPen ?? point
        lastPen = point
        if !holding {
            // Sliding onto the car takes hold of it, as a fresh pen-down near it would; the walk starts here, not at
            // the far-away point where the stroke began.
            guard point.distance(to: carPoint) <= Self.grabRadius else {
                if awaySince == nil { awaySince = now }
                return [.away]
            }
            holding = true
            awaySince = nil
            from = point
        }
        let span = from.distance(to: point)
        let steps = max(1, Int((span / Self.interpolationStep).rounded(.up)))
        var budget = Self.maxStep
        var events: [GardenMazeMove] = []
        for step in 1...steps {
            let t = Double(step) / Double(steps)
            let q = LineMatchPoint(x: from.x + (point.x - from.x) * t, y: from.y + (point.y - from.y) * t)
            let stop = follow(q, budget: &budget, now: now, events: &events)
            if stop || isComplete { break }
        }
        return events.isEmpty ? [.held] : events
    }

    /// Pen up. The car stays exactly where it is; a lift after it has moved is counted (never a miss).
    public mutating func penUp() {
        if dragging, holding, distance > 0, !isComplete { lifts += 1 }
        endStroke()
    }

    /// Gesture lost (window change, system cancel): like a lift, but not counted.
    public mutating func cancelStroke() { endStroke() }

    private mutating func endStroke() {
        revision += 1
        dragging = false
        holding = false
        awaySince = nil
        lastPen = nil
        pausedJunction = nil
    }

    /// The fix-road tile was placed: the same car on the grown graph (edge and node ids of the old graph are kept, so
    /// the car's place stays valid).
    public mutating func adopt(graph next: GardenMazeGraph) {
        guard next.edges.count >= graph.edges.count, next.edges.indices.contains(position.edge),
              next.edges[position.edge].points == graph.edges[position.edge].points else { return }
        graph = next
        revision += 1
        if let node = carNode, graph.nodes[node].role != .deadEnd { restingDeadEnd = nil }
    }

    // MARK: One sub-step

    /// One interpolated pen point. Returns true when the rest of the event should be dropped (off the road, out of
    /// reach, a bump, or the step budget spent).
    private mutating func follow(_ q: LineMatchPoint, budget: inout Double, now: Double,
                                 events: inout [GardenMazeMove]) -> Bool {
        guard let projection = graph.nearest(to: q) else {
            events.append(.away)
            return true
        }
        if projection.offset > graph.edges[projection.edge].judgeHalfWidth {
            if awaySince == nil { awaySince = now }
            events.append(.away)
            return true
        }
        let target = GardenMazePosition(edge: projection.edge, s: projection.s)
        guard let route = graph.route(from: position, to: target), route.length <= Self.leadLimit else {
            if q.distance(to: carPoint) <= Self.leadLimit {
                bump(now: now)
                events.append(.bumped)
            } else {
                if awaySince == nil { awaySince = now }
                events.append(.away)
            }
            return true
        }
        awaySince = nil
        deviationSum += projection.offset
        deviationSamples += 1
        let backward = isBackward(route)
        if backward, route.length < Self.backtrackDeadband {
            if events.last != .held { events.append(.held) }
            return false
        }
        // Stop and choose: never leave a junction (or pass one) until the pen is clearly into one of its ways.
        var reach = route.length
        var stopsAt: Int?
        if let node = carNode, graph.nodes[node].role == .junction, route.length < Self.junctionCommit {
            reach = 0
            stopsAt = node
        } else {
            // The first junction on the way that the pen is not yet clearly past.
            for waypoint in route.waypoints where waypoint.at > 0.5 && graph.nodes[waypoint.node].role == .junction
                && route.length - waypoint.at < Self.junctionCommit {
                reach = waypoint.at
                stopsAt = waypoint.node
                break
            }
        }
        let travel = min(reach, budget)
        if travel > 0.0001, let next = graph.position(along: route, by: travel) {
            for edge in Self.edges(of: route, upTo: travel) { visitedEdges.insert(edge) }
            if let facing = Self.direction(of: route, at: travel, graph: graph) {
                heading = facing
                if facing.x < -0.3 { facingLeft = true } else if facing.x > 0.3 { facingLeft = false }
            }
            backtrackDistance += Self.backwardLength(of: route, upTo: travel, graph: graph)
            position = next
            distance += travel
            budget -= travel
            lastMovedAt = now
            if events.last != .moved { events.append(.moved) }
            if let node = restingDeadEnd, graph.node(at: position, tolerance: 1) != node { restingDeadEnd = nil }
            if pausedJunction != nil, carNode != pausedJunction { pausedJunction = nil }
            arriveOrNoteDeadEnd(now: now, events: &events)
            if isComplete { return true }
        }
        if let node = stopsAt, carNode == node {
            if pausedJunction != node {
                pausedJunction = node
                junctionPauses += 1
            }
            if events.last != .junctionPause(node: node) { events.append(.junctionPause(node: node)) }
            return false
        }
        return budget <= 0.0001
    }

    private mutating func bump(now: Double) {
        lastBumpAt = now
        if let counted = lastCountedBumpAt, now < counted + Self.bumpCooldown { return }
        lastCountedBumpAt = now
        wallBumps += 1
    }

    private mutating func arriveOrNoteDeadEnd(now: Double, events: inout [GardenMazeMove]) {
        let edge = graph.edges[position.edge]
        for (node, along) in [(edge.from, position.s), (edge.to, edge.length - position.s)]
        where graph.nodes[node].role == .goal && along <= Self.arrivalSlack {
            // The car rolls the last few units onto the goal.
            distance += along
            position = GardenMazePosition(edge: edge.id, s: node == edge.from ? 0 : edge.length)
            arrivedAt = node
            finishedAt = now
            dragging = false
            holding = false
            awaySince = nil
            events.append(.arrived(node: node))
            return
        }
        guard let node = carNode, graph.nodes[node].role == .deadEnd || graph.nodes[node].role == .socket,
              restingDeadEnd != node else { return }
        restingDeadEnd = node
        deadEndEntries += 1
        lastDeadEndAt = now
        let first = deadEndsFound.insert(node).inserted
        events.append(.deadEnd(node: node, firstTime: first))
    }

    /// Backing up: the route's first stretch brings the car nearer the start.
    private func isBackward(_ route: GardenMazeRoute) -> Bool {
        guard let ahead = graph.position(along: route, by: min(1, route.length)) else { return false }
        return Self.startDistance(ahead, graph: graph) < Self.startDistance(position, graph: graph) - 0.0001
    }

    static func startDistance(_ position: GardenMazePosition, graph: GardenMazeGraph) -> Double {
        let distances = graph.startDistances
        guard graph.edges.indices.contains(position.edge) else { return 0 }
        let edge = graph.edges[position.edge]
        return min(distances[edge.from] + position.s, distances[edge.to] + edge.length - position.s)
    }

    /// How much of a route's first `travel` units brings the car nearer the start (each leg is all one way on a tree).
    static func backwardLength(of route: GardenMazeRoute, upTo travel: Double, graph: GardenMazeGraph) -> Double {
        var left = travel
        var back = 0.0
        for leg in route.legs where leg.length > 0 {
            guard left > 0 else { break }
            let part = min(left, leg.length)
            let a = startDistance(GardenMazePosition(edge: leg.edge, s: leg.fromS), graph: graph)
            let b = startDistance(GardenMazePosition(edge: leg.edge, s: leg.toS), graph: graph)
            if b < a { back += part }
            left -= part
        }
        return back
    }

    /// The edges a route touches within its first `travel` units.
    static func edges(of route: GardenMazeRoute, upTo travel: Double) -> [Int] {
        var result: [Int] = []
        var left = travel
        for leg in route.legs {
            guard left > 0 else { break }
            if leg.length > 0 { result.append(leg.edge) }
            left -= leg.length
        }
        return result
    }

    /// The direction of travel `travel` units along `route`.
    static func direction(of route: GardenMazeRoute, at travel: Double, graph: GardenMazeGraph) -> LineMatchPoint? {
        var left = travel
        for leg in route.legs where leg.length > 0 {
            if left <= leg.length + 0.0001 {
                let edge = graph.edges[leg.edge]
                let s = leg.fromS + (leg.toS >= leg.fromS ? left : -left)
                let d = edge.direction(at: min(max(s, 0), edge.length))
                return leg.toS >= leg.fromS ? d : LineMatchPoint(x: -d.x, y: -d.y)
            }
            left -= leg.length
        }
        return nil
    }

    // MARK: Successor rule and records

    /// True when `self` can only have come from `older` by pen events on the same round. Not "never backwards": backing
    /// up is allowed, so the car's place is not compared; the revision, the counters and the found dead ends never go
    /// down, and an arrival stays.
    public func isSuccessor(of older: GardenMazeWalker) -> Bool {
        guard key == older.key, revision >= older.revision else { return false }
        guard strokes >= older.strokes, lifts >= older.lifts, wrongStarts >= older.wrongStarts,
              wallBumps >= older.wallBumps, deadEndEntries >= older.deadEndEntries,
              junctionPauses >= older.junctionPauses, distance >= older.distance - 0.0001 else { return false }
        guard deadEndsFound.isSuperset(of: older.deadEndsFound), visitedEdges.isSuperset(of: older.visitedEdges) else {
            return false
        }
        return older.arrivedAt == nil || arrivedAt == older.arrivedAt
    }

    /// Mean distance of the pen from the centre line while it counted.
    public var meanDeviation: Double? { deviationSamples > 0 ? deviationSum / Double(deviationSamples) : nil }

    /// `round_result` extras (practice exposure; never mastery evidence).
    public var resultFields: [String: PerfValue] {
        var fields: [String: PerfValue] = [
            "distance_u": .int(Int(distance.rounded())),
            "backtrack_u": .int(Int(backtrackDistance.rounded())),
            "dead_ends_entered": .int(deadEndEntries),
            "dead_ends_found": .int(deadEndsFound.count),
            "dead_ends_total": .int(graph.deadEnds.count),
            "wall_bumps": .int(wallBumps),
            "lifts": .int(lifts),
            "strokes": .int(strokes),
            "wrong_start": .int(wrongStarts),
            "junction_pauses": .int(junctionPauses),
            "arrived": .bool(isComplete),
            "mean_dev_u": .seconds(meanDeviation)
        ]
        if let startedAt, let finishedAt {
            fields["duration_ms"] = .int(Int(((finishedAt - startedAt) * 1000).rounded()))
        }
        return fields
    }
}
