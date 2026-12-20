import Foundation

// 椰子糖車車迷宮 (ADR 0027): three car games, each its own card since UAT round 1 (0.44.1): 椰子糖車車搵路, 椰子糖補條馬路
// and 椰子糖數住兜風, each with its own stars, 試玩 and on/off (`ActivityKind.gardenMazeCarWalk` …). Every round is a route
// from a ★ / ★★ / ★★★ bank (the ticket's stars pick the bank) in one of six garden themes, both rotated so a child never
// meets the same route or theme twice in a row (`GardenMazeHistory`).

// MARK: - The three car games

public enum GardenMazeSubmode: String, CaseIterable, Sendable, Codable, Hashable {
    /// 椰子糖車車搵路: drive through a wide hedge maze to the garage, the fish treats, the ice-cream van or the picnic.
    case carWalk
    /// 椰子糖補條馬路: pick the one road tile that joins the broken road, then drive along it.
    case fixRoad
    /// 椰子糖數住兜風: follow the numbers 1, 2, 3 … through the forks of a flower road, delivering gifts on the way.
    case countDelivery

    /// "walk" / "fix" / "count" in item ids, speech keys and history keys.
    public var code: String {
        switch self {
        case .carWalk: return "walk"
        case .fixRoad: return "fix"
        case .countDelivery: return "count"
        }
    }

    /// The card that plays this car game.
    public var kind: ActivityKind {
        switch self {
        case .carWalk: return .gardenMazeCarWalk
        case .fixRoad: return .gardenMazeFixRoad
        case .countDelivery: return .gardenMazeCountDelivery
        }
    }
}

// MARK: - Stage layout and keep-outs

public enum GardenMazeLayout {
    /// Everything the board draws or judges stays here: under the header (bottom 116) and inside the stage.
    public static let playArea = LineMatchRect(x: 24, y: 126, width: 1232, height: 582)
    /// The header's lowest edge (as on 一架一架數 and 貓貓天平).
    public static let headerBottom = CatBalanceLayout.headerBottom
    /// 椰子糖's antennae stand this far above the road at the board's car scale (0.8), so every drivable road stays at least
    /// this far below the header: her head is never hidden behind it.
    public static let carHeadroom = 90.0
    /// The parent's long-press corner (x ≥ 1060, y ≥ 560): nothing drawn or touchable there.
    public static let parentZone = ShapeTraceLayout.parentZone
    /// The clock chip's keep-out (hidden on pen boards, kept clear anyway).
    public static let clockKeepOut = StatusSlot.mainKeepOut
    public static let keepOuts = [parentZone, clockKeepOut]
    /// The touch area: the play area minus the parent corner (the header has its own Stampy button).
    public static let touchAreas = [LineMatchRect(x: 0, y: 118, width: 1280, height: 442),
                                    LineMatchRect(x: 0, y: 560, width: 1060, height: 160)]
    /// The green start and coral goal arrow badges (circles).
    public static let badgeRadius = 38.0
    /// Gap between the outer hedge and a badge.
    public static let badgeGap = 10.0
    /// The car's rear bumper reaches this far behind the road point it stands on, at the board's car scale (0.8).
    public static let carRearReach = 58.0
    /// On the open roads (補條馬路, 數住兜風) the green arrow stands this far behind the start, so the waiting car's rear never
    /// covers it (UAT round 1: it did in 0.44.0): its radius, the car's rear and an 8u gap.
    public static let startBadgeGap = badgeRadius + carRearReach + 8
    /// 車車搵路's goal prop (花園車房 / 魚仔小食): beyond the coral arrow, the way the car leaves through the goal gate.
    public static let goalPropSize = (width: 104.0, height: 92.0)
    public static let goalPropGap = 6.0
    /// 補條馬路's road map stays left of the tile tray; its mirror turns about the map's centre line.
    public static let fixRoadMap = LineMatchRect(x: 40, y: 130, width: 820, height: 572)
    public static var fixRoadAxis: Double { fixRoadMap.midX }
    /// The tray: three chunky tiles, stacked, clear of the parent corner (tap first, drag second, Batch 2).
    public static let tray = LineMatchRect(x: 892, y: 134, width: 344, height: 400)
    public static let traySlots = [LineMatchRect(x: 924, y: 160, width: 280, height: 104),
                                   LineMatchRect(x: 924, y: 288, width: 280, height: 104),
                                   LineMatchRect(x: 924, y: 416, width: 280, height: 104)]
    /// A tile is picked up within this much of its card.
    public static let trayHitMargin = 24.0
    /// Tap first, drag second (as on 貓貓天平): a press that moves more than 12u drags the tile; one that moves less and lifts
    /// within 0.6 s is a tap (the tile flies into the slot, or a friend's mailbox takes its gift).
    public static let dragThreshold = 12.0
    public static let tapSeconds = 0.6
    /// A tapped or dropped tile flies into the slot in this long (a wrong one wobbles there, then floats back by
    /// `GardenMazeBoard.wrongTileSeconds`).
    public static let tileFlightSeconds = 0.35
    /// A dragged tile snaps into the slot once its centre is this close (Batch 2).
    public static let snapRadius = 90.0
    /// Within this distance the slot glows and the tile's roads light up (the "hold it over first" preview).
    public static let previewRadius = 140.0
    /// 數住兜風＋派禮物 turns about the stage centre.
    public static let stageAxis = 640.0
    /// Drawn road width on the open-road sub-modes (the judged half-width adds slack on top of its half).
    public static let roadWidth = 110.0
    public static let roadJudgeHalfWidth = 80.0

    /// A badge's square, centred on `centre`.
    public static func badgeRect(_ centre: LineMatchPoint) -> LineMatchRect {
        LineMatchRect(x: centre.x - badgeRadius, y: centre.y - badgeRadius, width: 2 * badgeRadius, height: 2 * badgeRadius)
    }

    /// The tray card a press at `point` picks up: inside a card grown by `trayHitMargin`, the nearest card when two grown
    /// cards overlap (they are 24u apart). Nil elsewhere.
    public static func trayTile(at point: LineMatchPoint) -> Int? {
        func gap(_ slot: LineMatchRect) -> Double {
            let dx = max(slot.x - point.x, 0, point.x - slot.maxX), dy = max(slot.y - point.y, 0, point.y - slot.maxY)
            return (dx * dx + dy * dy).squareRoot()
        }
        let near = traySlots.indices.filter { gap(traySlots[$0]) <= trayHitMargin }
        return near.min { (gap(traySlots[$0]), traySlots[$0].gardenMazeCentre.distance(to: point))
            < (gap(traySlots[$1]), traySlots[$1].gardenMazeCentre.distance(to: point)) }
    }

    /// A tile held with its centre at `centre` snaps into `slot` (magnetic) when dropped this close.
    public static func snaps(_ centre: LineMatchPoint, into slot: LineMatchRect) -> Bool {
        centre.distance(to: slot.gardenMazeCentre) <= snapRadius
    }

    /// Held this close, the slot glows and the tile's roads light up (the "hold it over first" preview).
    public static func previews(_ centre: LineMatchPoint, over slot: LineMatchRect) -> Bool {
        centre.distance(to: slot.gardenMazeCentre) <= previewRadius
    }

    /// Inside the play area, clear of the parent corner and the clock.
    public static func isClear(_ rect: LineMatchRect) -> Bool {
        rect.x >= playArea.x && rect.maxX <= playArea.maxX && rect.y >= playArea.y && rect.maxY <= playArea.maxY
            && !keepOuts.contains { $0.intersects(rect) }
    }
}

// MARK: - 車車搵路 (grid mazes)

/// Where the round ends on 車車搵路 (beyond the coral arrow, the way the car leaves the maze).
public enum GardenMazeGoalProp: String, CaseIterable, Sendable, Codable, Hashable {
    /// 花園車房: a pastel garden garage.
    case garage
    /// 魚仔小食: fish treats on a picnic mat.
    case fishTreat
    /// 雪糕車: a little ice-cream van (UAT round 1).
    case iceCream
    /// 野餐墊: a picnic blanket with a basket (UAT round 1).
    case picnic
}

/// A handcrafted grid maze. `chains[0]` runs from the start cell to the goal cell (the one way through); every later
/// chain is a dead-end branch that starts on a cell of an earlier chain. Cells not in any chain are hedge blocks
/// (flowerbeds); the frame's outside cells are open garden. Joined neighbours are exactly the consecutive pairs of each
/// chain, so the maze is a tree with exactly one way from the start to the goal.
public struct GardenMazeWalkPuzzle: Sendable, Equatable {
    public let id: String
    /// Its bank: ★ a 5 × 3 maze, 3–4 turns; ★★ a 6 × 4 maze, 3–5 turns, two dead ends; ★★★ a long 6 × 4 maze, 5–8 turns,
    /// two or three dead ends up to three cells deep.
    public let level: ActivityLevel
    public let frame: GardenMazeGridFrame
    public let chains: [[GardenMazeCell]]
    public let startGate: GardenMazeSide
    public let goalGate: GardenMazeSide
    public let goalProp: GardenMazeGoalProp

    public init(id: String, level: ActivityLevel, frame: GardenMazeGridFrame, chains: [[GardenMazeCell]],
                startGate: GardenMazeSide, goalGate: GardenMazeSide, goalProp: GardenMazeGoalProp) {
        self.id = id
        self.level = level
        self.frame = frame
        self.chains = chains
        self.startGate = startGate
        self.goalGate = goalGate
        self.goalProp = goalProp
    }

    /// Chains written as "A1 B1 C1" (column letter, row from 1).
    public init(id: String, level: ActivityLevel, frame: GardenMazeGridFrame, chains codes: [String],
                startGate: GardenMazeSide, goalGate: GardenMazeSide, goalProp: GardenMazeGoalProp) {
        let chains = codes.map { line in line.split(separator: " ").compactMap { GardenMazeCell(code: String($0)) } }
        self.init(id: id, level: level, frame: frame, chains: chains, startGate: startGate, goalGate: goalGate,
                  goalProp: goalProp)
    }

    public var startCell: GardenMazeCell? { chains.first?.first }
    public var goalCell: GardenMazeCell? { chains.first?.last }

    /// The maze laid out, as written or turned about the frame's centre line.
    public func grid(mirrored: Bool) -> GardenMazeGrid {
        let frame = mirrored ? self.frame.mirrored : self.frame
        let turn: (GardenMazeCell) -> GardenMazeCell = { mirrored ? self.frame.mirroredCell($0) : $0 }
        var cells: [GardenMazeCell] = []
        var passages: [(GardenMazeCell, GardenMazeCell)] = []
        for chain in chains {
            for (index, raw) in chain.enumerated() {
                let cell = turn(raw)
                if !cells.contains(cell) { cells.append(cell) }
                if index > 0 { passages.append((turn(chain[index - 1]), cell)) }
            }
        }
        let start = turn(startCell ?? GardenMazeCell(col: 0, row: 0))
        let goal = turn(goalCell ?? GardenMazeCell(col: 0, row: 0))
        return GardenMazeGrid(frame: frame, cells: cells, passages: passages, startCell: start, goalCell: goal,
                              startGate: mirrored ? startGate.mirrored : startGate,
                              goalGate: mirrored ? goalGate.mirrored : goalGate)
    }

    /// The green arrow's centre: outside the start gate, beyond the outer hedge.
    public func startBadge(mirrored: Bool) -> LineMatchPoint {
        let grid = grid(mirrored: mirrored)
        return Self.badgeCentre(frame: grid.frame, cell: grid.startCell, side: grid.startGate)
    }

    /// The coral arrow's centre: outside the goal gate.
    public func goalBadge(mirrored: Bool) -> LineMatchPoint {
        let grid = grid(mirrored: mirrored)
        return Self.badgeCentre(frame: grid.frame, cell: grid.goalCell, side: grid.goalGate)
    }

    static func badgeCentre(frame: GardenMazeGridFrame, cell: GardenMazeCell, side: GardenMazeSide) -> LineMatchPoint {
        let c = frame.centre(cell)
        let away = frame.pitch / 2 + frame.wall / 2 + GardenMazeLayout.badgeGap + GardenMazeLayout.badgeRadius
        switch side {
        case .left: return LineMatchPoint(x: c.x - away, y: c.y)
        case .right: return LineMatchPoint(x: c.x + away, y: c.y)
        case .top: return LineMatchPoint(x: c.x, y: c.y - away)
        case .bottom: return LineMatchPoint(x: c.x, y: c.y + away)
        }
    }

    /// The garage or the fish treats: beyond the coral arrow, the way the car leaves through the goal gate (where it
    /// drives at the finish).
    public func goalPropRect(mirrored: Bool) -> LineMatchRect {
        let grid = grid(mirrored: mirrored)
        let badge = goalBadge(mirrored: mirrored)
        let size = GardenMazeLayout.goalPropSize
        let away = GardenMazeLayout.badgeRadius + GardenMazeLayout.goalPropGap
        let centre: LineMatchPoint
        switch grid.goalGate {
        case .left: centre = LineMatchPoint(x: badge.x - away - size.width / 2, y: badge.y)
        case .right: centre = LineMatchPoint(x: badge.x + away + size.width / 2, y: badge.y)
        case .top: centre = LineMatchPoint(x: badge.x, y: badge.y - away - size.height / 2)
        case .bottom: centre = LineMatchPoint(x: badge.x, y: badge.y + away + size.height / 2)
        }
        return LineMatchRect(x: centre.x - size.width / 2, y: centre.y - size.height / 2, width: size.width,
                             height: size.height)
    }

    /// Everything drawn: walls, hedge blocks, floors, both badges and the goal prop (the layout checks' domain).
    public func footprint(mirrored: Bool) -> [LineMatchRect] {
        let grid = grid(mirrored: mirrored)
        return grid.walls + grid.hedgeCells.map(grid.frame.blockRect) + grid.cells.map(grid.frame.floorRect)
            + [GardenMazeLayout.badgeRect(startBadge(mirrored: mirrored)), GardenMazeLayout.badgeRect(goalBadge(mirrored: mirrored)),
               goalPropRect(mirrored: mirrored)]
    }
}

// MARK: - 補條馬路 (one missing road slot, three ways on)

/// A side of the missing road slot (each side's midpoint is a socket where a road meets the slot).
public enum GardenMazeSocket: String, CaseIterable, Sendable, Codable, Hashable {
    case north, east, south, west

    public var mirrored: GardenMazeSocket {
        switch self {
        case .east: return .west
        case .west: return .east
        case .north, .south: return self
        }
    }

    public func point(in slot: LineMatchRect) -> LineMatchPoint {
        switch self {
        case .north: return LineMatchPoint(x: slot.midX, y: slot.y)
        case .east: return LineMatchPoint(x: slot.maxX, y: slot.midY)
        case .south: return LineMatchPoint(x: slot.midX, y: slot.maxY)
        case .west: return LineMatchPoint(x: slot.x, y: slot.midY)
        }
    }
}

/// A chunky road tile: one road through the slot between two sockets (straight across, or a quarter turn). Tiles never
/// rotate: the tray offers them exactly as they would lie.
public struct GardenMazeTile: Sendable, Equatable, Hashable {
    public let a: GardenMazeSocket
    public let b: GardenMazeSocket

    public init(_ a: GardenMazeSocket, _ b: GardenMazeSocket) {
        self.a = a
        self.b = b
    }

    public var sockets: Set<GardenMazeSocket> { [a, b] }
    public var isStraight: Bool { sockets == [.west, .east] || sockets == [.north, .south] }
    public var mirrored: GardenMazeTile { GardenMazeTile(a.mirrored, b.mirrored) }
    /// "NS", "WE", "NW" …: the tile's id within a puzzle.
    public var code: String {
        let order: [GardenMazeSocket] = [.north, .south, .west, .east]
        return order.filter(sockets.contains).map { String($0.rawValue.prefix(1)).uppercased() }.joined()
    }

    /// The road through the slot: straight between opposite sockets, otherwise a quarter circle about the shared corner.
    public func centreLine(in slot: LineMatchRect) -> [LineMatchPoint] {
        let p = a.point(in: slot), q = b.point(in: slot)
        guard !isStraight else { return GardenMazeCurve.straight([p, q]) }
        let corner = LineMatchPoint(x: sockets.contains(.west) ? slot.x : slot.maxX,
                                    y: sockets.contains(.north) ? slot.y : slot.maxY)
        let radius = slot.width / 2
        let start = atan2(p.y - corner.y, p.x - corner.x), end = atan2(q.y - corner.y, q.x - corner.x)
        var sweep = end - start
        if sweep > Double.pi { sweep -= 2 * Double.pi }
        if sweep < -Double.pi { sweep += 2 * Double.pi }
        let steps = max(2, Int((abs(sweep) * radius / GardenMazeCurve.spacing).rounded(.up)))
        return (0...steps).map { step in
            let angle = start + sweep * Double(step) / Double(steps)
            return LineMatchPoint(x: corner.x + radius * cos(angle), y: corner.y + radius * sin(angle))
        }
    }
}

/// The three places a 補條馬路 road can lead to.
public enum GardenMazeDestination: String, CaseIterable, Sendable, Codable, Hashable {
    /// 泡泡洗車屋 (bubble car wash).
    case carWash
    /// 魚仔小食檔 (fish-treat stand).
    case fishStand
    /// 花園長凳 (park bench).
    case parkBench
}

/// One of the three roads leaving the slot. A broken road (`blockedFraction` set) is closed by a little garden fence that
/// far along it, so it never reaches its place; exactly one road per puzzle is whole.
public struct GardenMazeBranch: Sendable, Equatable {
    public let exit: GardenMazeSocket
    /// From the exit socket to the destination (rounded at each corner).
    public let corners: [LineMatchPoint]
    public let destination: GardenMazeDestination
    /// The destination picture's box, beside the road's end.
    public let prop: LineMatchRect
    public let blockedFraction: Double?

    public init(exit: GardenMazeSocket, corners: [LineMatchPoint], destination: GardenMazeDestination, prop: LineMatchRect,
                blockedFraction: Double? = nil) {
        self.exit = exit
        self.corners = corners
        self.destination = destination
        self.prop = prop
        self.blockedFraction = blockedFraction
    }

    public var isIntact: Bool { blockedFraction == nil }
}

public struct GardenMazeFixRoadPuzzle: Sendable, Equatable {
    public static let cornerRadius = 40.0

    public let id: String
    /// Its bank: ★ neither wrong tile meets the road from the car; ★★ one does; ★★★ both do (each would join it to a
    /// fenced road), so the child has to see which road is whole.
    public let level: ActivityLevel
    public let slot: LineMatchRect
    public let entry: GardenMazeSocket
    /// From the start (the car) to the entry socket.
    public let approach: [LineMatchPoint]
    public let branches: [GardenMazeBranch]
    /// The tray, top to bottom.
    public let tiles: [GardenMazeTile]
    public let correctTile: Int

    public init(id: String, level: ActivityLevel, slot: LineMatchRect, entry: GardenMazeSocket, approach: [LineMatchPoint],
                branches: [GardenMazeBranch], tiles: [GardenMazeTile], correctTile: Int) {
        self.id = id
        self.level = level
        self.slot = slot
        self.entry = entry
        self.approach = approach
        self.branches = branches
        self.tiles = tiles
        self.correctTile = correctTile
    }

    /// The same puzzle turned about the road map's centre line (east and west swap; the tray order stays).
    public var mirroredPuzzle: GardenMazeFixRoadPuzzle {
        let axis = GardenMazeLayout.fixRoadAxis
        return GardenMazeFixRoadPuzzle(
            id: id, level: level, slot: GardenMazeCurve.mirrored(slot, axis: axis), entry: entry.mirrored,
            approach: GardenMazeCurve.mirrored(approach, axis: axis),
            branches: branches.map {
                GardenMazeBranch(exit: $0.exit.mirrored, corners: GardenMazeCurve.mirrored($0.corners, axis: axis),
                                 destination: $0.destination, prop: GardenMazeCurve.mirrored($0.prop, axis: axis),
                                 blockedFraction: $0.blockedFraction)
            },
            tiles: tiles.map(\.mirrored), correctTile: correctTile)
    }

    public func oriented(mirrored: Bool) -> GardenMazeFixRoadPuzzle { mirrored ? mirroredPuzzle : self }

    public var start: LineMatchPoint { approach.first ?? LineMatchPoint(x: 0, y: 0) }
    public var approachLine: [LineMatchPoint] { GardenMazeCurve.rounded(approach, radius: Self.cornerRadius) }
    public func branchLine(_ index: Int) -> [LineMatchPoint] {
        branches.indices.contains(index) ? GardenMazeCurve.rounded(branches[index].corners, radius: Self.cornerRadius) : []
    }

    /// The drivable part of a branch: all of it, or up to its fence.
    public func drivableLine(_ index: Int) -> [LineMatchPoint] {
        let line = branchLine(index)
        guard let fraction = branches[index].blockedFraction else { return line }
        let edge = GardenMazeEdge(id: 0, from: 0, to: 1, points: line, judgeHalfWidth: 0)
        let cut = edge.length * fraction
        var result: [LineMatchPoint] = []
        for (point, at) in zip(edge.points, edge.cumulative) where at < cut { result.append(point) }
        result.append(edge.point(at: cut))
        return result
    }

    /// The fence across a broken branch, if any.
    public func fencePoint(_ index: Int) -> LineMatchPoint? {
        guard branches.indices.contains(index), branches[index].blockedFraction != nil else { return nil }
        return drivableLine(index).last
    }

    /// The green arrow, `GardenMazeLayout.startBadgeGap` behind the start along the road's first stretch (clear of the
    /// waiting car's rear), pointing the way the road leaves.
    public var startBadge: LineMatchPoint {
        let edge = GardenMazeEdge(id: 0, from: 0, to: 1, points: approachLine, judgeHalfWidth: 0)
        let d = edge.direction(at: 0), gap = GardenMazeLayout.startBadgeGap
        return LineMatchPoint(x: start.x - d.x * gap, y: start.y - d.y * gap)
    }

    public var intactBranch: Int? { branches.firstIndex(where: \.isIntact) }

    /// The road map with `tile` in the slot (nil = the slot still empty). Ids are stable: node 0 the start, 1 the entry
    /// socket, 2…4 the branches' exit sockets, 5…7 their ends (the destination, or the fence on a broken road); edge 0
    /// the approach, 1…3 the branches, 4 the tile. So the car keeps its place when the right tile goes in.
    public func graph(tile: GardenMazeTile? = nil) -> GardenMazeGraph {
        let half = GardenMazeLayout.roadJudgeHalfWidth
        var points = [start, entry.point(in: slot)]
        points += branches.map { $0.exit.point(in: slot) }
        points += branches.indices.map { drivableLine($0).last ?? slot.gardenMazeCentre }
        var edges = [GardenMazeEdge(id: 0, from: 0, to: 1, points: approachLine, judgeHalfWidth: half)]
        for index in branches.indices {
            edges.append(GardenMazeEdge(id: 1 + index, from: 2 + index, to: 2 + branches.count + index,
                                        points: drivableLine(index), judgeHalfWidth: half))
        }
        var entryJoined = false
        if let tile {
            let node: (GardenMazeSocket) -> Int? = { socket in
                if socket == self.entry { return 1 }
                return self.branches.firstIndex { $0.exit == socket }.map { 2 + $0 }
            }
            if let a = node(tile.a), let b = node(tile.b) {
                // The tile's road runs from socket a to socket b, so the edge runs between their nodes the same way.
                edges.append(GardenMazeEdge(id: 1 + branches.count, from: a, to: b, points: tile.centreLine(in: slot),
                                            judgeHalfWidth: half))
                entryJoined = a == 1 || b == 1
            }
        }
        let goals = Set(branches.indices.filter { branches[$0].isIntact }.map { 2 + branches.count + $0 })
        return GardenMazeGraph(points: points, edges: edges, start: 0, goals: goals, sockets: entryJoined ? [] : [1])
    }

    /// The place a whole road from the start reaches with `tile` in the slot (nil: no whole road).
    public func destination(with tile: GardenMazeTile) -> GardenMazeDestination? {
        let graph = graph(tile: tile)
        let reach = graph.startDistances
        return graph.goals.first { reach[$0].isFinite }.map { branches[$0 - 2 - branches.count].destination }
    }

    /// Which branches light up while `tile` is held over the slot (the "hold it over first" preview), and whether it
    /// meets the road from the car.
    public func preview(_ tile: GardenMazeTile) -> (meetsApproach: Bool, branches: [Int]) {
        (tile.sockets.contains(entry), branches.indices.filter { tile.sockets.contains(branches[$0].exit) })
    }

    /// Everything drawn (the layout checks' domain): roads sampled as squares of the road's width, the slot, the props
    /// and the start badge.
    public var footprint: [LineMatchRect] {
        let half = GardenMazeLayout.roadWidth / 2
        var lines = [approachLine]
        lines += branches.indices.map(branchLine)
        var rects = lines.flatMap { line in
            line.map { LineMatchRect(x: $0.x - half, y: $0.y - half, width: 2 * half, height: 2 * half) }
        }
        rects.append(slot)
        rects += branches.map(\.prop)
        rects.append(GardenMazeLayout.badgeRect(startBadge))
        return rects
    }
}

extension LineMatchRect {
    /// The rectangle's centre (named for this family so no other extension can clash).
    public var gardenMazeCentre: LineMatchPoint { LineMatchPoint(x: midX, y: midY) }
}

// MARK: - 數住兜風 (a flower road with forks: follow the numbers)

/// The friends whose houses stand beside the road (each gets a gift envelope).
public enum GardenMazeFriend: String, CaseIterable, Sendable, Codable, Hashable {
    case bunny
    case duckling
    case squirrel
}

/// A friend's house and mailbox beside the main road: `fraction` of the way along it, `offset` units to the right of
/// the way the car drives (negative = to its left).
public struct GardenMazeMailbox: Sendable, Equatable {
    public let fraction: Double
    public let offset: Double
    public let friend: GardenMazeFriend

    public init(fraction: Double, offset: Double, friend: GardenMazeFriend) {
        self.fraction = fraction
        self.offset = offset
        self.friend = friend
    }
}

/// What waits at the end of a fork's wrong lane: a little garden nook, never anything scary.
public enum GardenMazeNook: String, CaseIterable, Sendable, Codable, Hashable {
    case pond
    case flowerbed
    case fence
    case mushrooms
}

/// A fork's wrong way: a short dead-end lane from the junction, its stone showing a number that is not the next one.
public struct GardenMazeCountLane: Sendable, Equatable {
    /// From the junction (first) to the lane's end, rounded like the main road.
    public let corners: [LineMatchPoint]
    public let number: Int
    public let nook: GardenMazeNook

    public init(corners: [LineMatchPoint], number: Int, nook: GardenMazeNook) {
        self.corners = corners
        self.number = number
        self.nook = nook
    }
}

/// A route of 數住兜風 (UAT round 1): the flower road from the green arrow to the flower arch, through forks. At each fork
/// the right way's first stone shows the next number and each wrong lane's stone another one; a wrong lane is a short
/// dead end (a soft bump and 「揸返去路口」, never a miss). The stones 1…N stand along the main road in order, so the car
/// can only reach N by passing 1…N − 1.
public struct GardenMazeCountRoute: Sendable, Equatable {
    /// Every road's corners are rounded this much.
    public static let cornerRadius = 70.0
    /// A fork's labelled stones (the right way's and each wrong lane's) stand this far from the junction.
    public static let forkStone = 96.0
    /// The first stone at least this far after the start (clear of the waiting car's nose); the last this far before
    /// the arch; no stone in the last stretch before a junction.
    public static let leadIn = 120.0
    public static let leadOut = 120.0
    public static let beforeFork = 100.0
    /// A house: 120 × 104, centred beside the road.
    public static let houseSize = (width: 120.0, height: 104.0)
    /// The car pulls up at a mailbox once it is this close along the road; a tap delivers within `tapReach`.
    public static let pullUpReach = 30.0
    public static let tapReach = 160.0
    /// A lane's nook sits on its rounded end, this far past its last point (a circle of `nookRadius`).
    public static let nookAhead = 40.0
    public static let nookRadius = 34.0

    public let id: String
    /// Its bank: ★ counts to 5 through two forks; ★★ to 6 or 7 through three; ★★★ to 8 or 10 through four, at least one
    /// of them three ways.
    public let level: ActivityLevel
    /// The main road from the start to the arch, split at every junction: piece k ends where fork k's lanes leave it.
    public let pieces: [[LineMatchPoint]]
    /// One per junction, in order along the road.
    public let forks: [[GardenMazeCountLane]]
    /// The stones on each piece (every piece after a fork starts with that fork's labelled stone).
    public let stonesPerPiece: [Int]
    public let mailboxes: [GardenMazeMailbox]

    public init(id: String, level: ActivityLevel, pieces: [[LineMatchPoint]], forks: [[GardenMazeCountLane]],
                stonesPerPiece: [Int], mailboxes: [GardenMazeMailbox]) {
        self.id = id
        self.level = level
        self.pieces = pieces
        self.forks = forks
        self.stonesPerPiece = stonesPerPiece
        self.mailboxes = mailboxes
    }

    /// Written as the main road's corners with the fork corners named: `forks[i]` holds each wrong lane's angle from the
    /// road's way in (degrees, clockwise on screen), length, number and nook.
    public init(id: String, level: ActivityLevel, corners: [LineMatchPoint],
                forks: [Int: [(angle: Double, length: Double, number: Int, nook: GardenMazeNook)]],
                stonesPerPiece: [Int], mailboxes: [GardenMazeMailbox]) {
        let splits = forks.keys.sorted()
        var pieces: [[LineMatchPoint]] = []
        var last = 0
        for index in splits {
            pieces.append(Array(corners[last...index]))
            last = index
        }
        pieces.append(Array(corners[last...]))
        let lanes = splits.map { index -> [GardenMazeCountLane] in
            let junction = corners[index], before = corners[index - 1]
            let base = atan2(junction.y - before.y, junction.x - before.x)
            return (forks[index] ?? []).map { lane in
                let angle = base + lane.angle * Double.pi / 180
                let end = LineMatchPoint(x: ((junction.x + lane.length * cos(angle)) * 10).rounded() / 10,
                                         y: ((junction.y + lane.length * sin(angle)) * 10).rounded() / 10)
                return GardenMazeCountLane(corners: [junction, end], number: lane.number, nook: lane.nook)
            }
        }
        self.init(id: id, level: level, pieces: pieces, forks: lanes, stonesPerPiece: stonesPerPiece, mailboxes: mailboxes)
    }

    /// The same route turned about the stage centre: the car drives the other way round, so "right of the way it drives"
    /// flips too.
    public func oriented(mirrored: Bool) -> GardenMazeCountRoute {
        guard mirrored else { return self }
        let axis = GardenMazeLayout.stageAxis
        return GardenMazeCountRoute(
            id: id, level: level, pieces: pieces.map { GardenMazeCurve.mirrored($0, axis: axis) },
            forks: forks.map { $0.map { GardenMazeCountLane(corners: GardenMazeCurve.mirrored($0.corners, axis: axis),
                                                              number: $0.number, nook: $0.nook) } },
            stonesPerPiece: stonesPerPiece,
            mailboxes: mailboxes.map { GardenMazeMailbox(fraction: $0.fraction, offset: -$0.offset, friend: $0.friend) })
    }

    public var stoneCount: Int { stonesPerPiece.reduce(0, +) }
    public var laneCount: Int { forks.reduce(0) { $0 + $1.count } }
    public var start: LineMatchPoint { pieces.first?.first ?? LineMatchPoint(x: 0, y: 0) }

    // MARK: The graph

    /// The main road's pieces, start to arch (edge ids 0 …).
    public var mainEdges: [GardenMazeEdge] {
        pieces.enumerated().map { index, corners in
            GardenMazeEdge(id: index, from: index, to: index + 1,
                           points: GardenMazeCurve.rounded(corners, radius: Self.cornerRadius),
                           judgeHalfWidth: GardenMazeLayout.roadJudgeHalfWidth)
        }
    }

    /// Edge id of fork `fork`'s lane `lane` (the lanes follow the main road's pieces, fork by fork).
    public func laneEdgeID(fork: Int, lane: Int) -> Int {
        pieces.count + forks.prefix(fork).reduce(0) { $0 + $1.count } + lane
    }

    /// The fork and lane an edge is, or nil for the main road.
    public func lane(ofEdge edge: Int) -> (fork: Int, lane: Int)? {
        var id = pieces.count
        for (fork, lanes) in forks.enumerated() {
            for lane in lanes.indices {
                if id == edge { return (fork, lane) }
                id += 1
            }
        }
        return nil
    }

    /// Node ids: 0 the start, 1 … F the junctions (fork k's is k + 1), F + 1 the arch, then each lane's end.
    public var graph: GardenMazeGraph {
        let main = mainEdges
        var points = [start] + pieces.dropLast().map { $0.last ?? start } + [pieces.last?.last ?? start]
        var edges = main
        for (fork, lanes) in forks.enumerated() {
            for (index, lane) in lanes.enumerated() {
                points.append(lane.corners.last ?? start)
                edges.append(GardenMazeEdge(id: laneEdgeID(fork: fork, lane: index), from: fork + 1, to: points.count - 1,
                                            points: GardenMazeCurve.rounded(lane.corners, radius: Self.cornerRadius),
                                            judgeHalfWidth: GardenMazeLayout.roadJudgeHalfWidth))
            }
        }
        return GardenMazeGraph(points: points, edges: edges, start: 0, goals: [pieces.count])
    }

    /// Where each piece starts along the main road.
    public var pieceOffsets: [Double] {
        var run = 0.0
        return mainEdges.map { edge in
            defer { run += edge.length }
            return run
        }
    }

    public var mainLength: Double { mainEdges.reduce(0) { $0 + $1.length } }

    /// How far along the main road a place on the graph is (nil on a lane).
    public func mainArc(of position: GardenMazePosition) -> Double? {
        guard position.edge >= 0, position.edge < pieces.count else { return nil }
        return pieceOffsets[position.edge] + position.s
    }

    /// The point and the way the road runs `arc` along the main road.
    public func mainPoint(at arc: Double) -> (point: LineMatchPoint, direction: LineMatchPoint) {
        let main = mainEdges, offsets = pieceOffsets
        var index = main.count - 1
        for (k, edge) in main.enumerated() where arc <= offsets[k] + edge.length + 1e-9 {
            index = k
            break
        }
        let edge = main[index]
        return (edge.point(at: arc - offsets[index]), edge.direction(at: arc - offsets[index]))
    }

    // MARK: Stones and forks

    /// Arc length of each stone along the main road, 1 first: the first piece's stones spread evenly after the lead-in;
    /// each later piece starts with its fork's labelled stone, the rest spread evenly to its end.
    public func stoneArcLengths() -> [Double] {
        let main = mainEdges, offsets = pieceOffsets
        var arcs: [Double] = []
        for (k, edge) in main.enumerated() {
            let count = k < stonesPerPiece.count ? stonesPerPiece[k] : 0
            guard count > 0 else { continue }
            let end: Double = edge.length - (k == main.count - 1 ? Self.leadOut : Self.beforeFork)
            let origin: Double = offsets[k]
            if k == 0 {
                let first = Self.leadIn
                let step: Double = (end - first) / Double(count)
                for index in 0..<count { arcs.append(origin + first + (Double(index) + 0.5) * step) }
            } else {
                arcs.append(origin + Self.forkStone)
                if count > 1 {
                    let step: Double = (end - Self.forkStone) / Double(count - 1)
                    for index in 1..<count { arcs.append(origin + Self.forkStone + Double(index) * step) }
                }
            }
        }
        return arcs
    }

    /// Stone `number` (1 …) on the road.
    public func stonePoint(_ number: Int) -> LineMatchPoint {
        let arcs = stoneArcLengths()
        guard arcs.indices.contains(number - 1) else { return start }
        return mainPoint(at: arcs[number - 1]).point
    }

    /// The next number at each fork: its right way's first stone.
    public var nextNumbers: [Int] {
        var count = stonesPerPiece.first ?? 0
        return stonesPerPiece.dropFirst().map { stones in
            defer { count += stones }
            return count + 1
        }
    }

    /// The junction of fork `fork`.
    public func junction(_ fork: Int) -> LineMatchPoint {
        pieces.indices.contains(fork) ? (pieces[fork].last ?? start) : start
    }

    /// A lane as the car drives it (from its junction).
    public func laneEdge(fork: Int, lane: Int) -> GardenMazeEdge {
        GardenMazeEdge(id: laneEdgeID(fork: fork, lane: lane), from: fork + 1, to: 0,
                       points: GardenMazeCurve.rounded(forks[fork][lane].corners, radius: Self.cornerRadius),
                       judgeHalfWidth: GardenMazeLayout.roadJudgeHalfWidth)
    }

    /// The wrong number's stone on a lane, `forkStone` from its junction.
    public func laneStone(fork: Int, lane: Int) -> LineMatchPoint {
        laneEdge(fork: fork, lane: lane).point(at: Self.forkStone)
    }

    /// The lane's nook, on its rounded end.
    public func nook(fork: Int, lane: Int) -> LineMatchPoint {
        let edge = laneEdge(fork: fork, lane: lane)
        let end = edge.points.last ?? start, d = edge.direction(at: edge.length)
        return LineMatchPoint(x: end.x + d.x * Self.nookAhead, y: end.y + d.y * Self.nookAhead)
    }

    /// A stone's drawn radius (bigger when there are fewer).
    public static func stoneRadius(_ count: Int) -> Double { count <= 5 ? 40 : count <= 7 ? 34 : 30 }

    // MARK: Houses, the arch, the arrows

    public func mailboxArcLength(_ index: Int) -> Double { mainLength * mailboxes[index].fraction }

    /// Where the car pulls up for mailbox `index` (on the main road).
    public func mailboxStop(_ index: Int) -> LineMatchPoint { mainPoint(at: mailboxArcLength(index)).point }

    /// The friend's house, beside the main road.
    public func house(_ index: Int) -> LineMatchRect {
        let place = mainPoint(at: mailboxArcLength(index))
        // Right of travel (screen y points down).
        let normal = LineMatchPoint(x: -place.direction.y, y: place.direction.x)
        let offset = mailboxes[index].offset
        let c = LineMatchPoint(x: place.point.x + normal.x * offset, y: place.point.y + normal.y * offset)
        return LineMatchRect(x: c.x - Self.houseSize.width / 2, y: c.y - Self.houseSize.height / 2,
                             width: Self.houseSize.width, height: Self.houseSize.height)
    }

    /// The friend's house (with its mailbox) a tap at `point` lands on, within 16u of it; nil elsewhere.
    public func mailbox(at point: LineMatchPoint) -> Int? {
        mailboxes.indices.first { index in
            let r = house(index)
            return point.x >= r.x - 16 && point.x <= r.maxX + 16 && point.y >= r.y - 16 && point.y <= r.maxY + 16
        }
    }

    /// The green arrow, `GardenMazeLayout.startBadgeGap` behind the start (clear of the waiting car's rear).
    public var startBadge: LineMatchPoint {
        let d = mainEdges.first?.direction(at: 0) ?? LineMatchPoint(x: 1, y: 0)
        let gap = GardenMazeLayout.startBadgeGap
        return LineMatchPoint(x: start.x - d.x * gap, y: start.y - d.y * gap)
    }

    /// The flower arch over the road's end.
    public var arch: LineMatchRect {
        let p = pieces.last?.last ?? start
        return LineMatchRect(x: p.x - 56, y: p.y - 92, width: 112, height: 128)
    }

    /// The coral arrow, just under the arch.
    public var goalBadge: LineMatchPoint {
        LineMatchPoint(x: arch.midX, y: arch.maxY + GardenMazeLayout.badgeGap + GardenMazeLayout.badgeRadius)
    }

    /// Everything drawn: every road as squares of its width, the houses, the nooks, the arch and both arrows.
    public var footprint: [LineMatchRect] {
        let half = GardenMazeLayout.roadWidth / 2
        var rects = graph.edges.flatMap { edge in
            edge.points.map { LineMatchRect(x: $0.x - half, y: $0.y - half, width: 2 * half, height: 2 * half) }
        }
        rects += mailboxes.indices.map(house)
        for (fork, lanes) in forks.enumerated() {
            for lane in lanes.indices {
                let c = nook(fork: fork, lane: lane), r = Self.nookRadius
                rects.append(LineMatchRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            }
        }
        rects += [arch, GardenMazeLayout.badgeRect(startBadge), GardenMazeLayout.badgeRect(goalBadge)]
        return rects
    }
}

// MARK: - A dealt round

/// A dealt round: a pure function of (seed, the card, the ticket's stars, 迷宮設定, the history of routes and themes, the
/// avoided item). The round keeps its own settings snapshot; the open round never reads the live store again.
public struct GardenMazeQuestion: Sendable, Equatable {
    /// The deal seed (the same round is never mistaken for a re-deal of the same route).
    public let round: String
    public let submode: GardenMazeSubmode
    public let puzzleID: String
    public let mirrored: Bool
    /// The garden the round is drawn in (UAT round 1: six themes, rotated).
    public let theme: GardenMazeTheme
    /// 英文數數 (數住兜風): each stone's number in English after the Cantonese.
    public let englishCounting: Bool

    public init(round: String, submode: GardenMazeSubmode, puzzleID: String, mirrored: Bool,
                theme: GardenMazeTheme = .hydrangeaMeadow, englishCounting: Bool = false) {
        self.round = round
        self.submode = submode
        self.puzzleID = puzzleID
        self.mirrored = mirrored
        self.theme = theme
        self.englishCounting = englishCounting
    }

    /// `gardenMaze.v2.<walk|fix|count>.<route>.<n|m>` (v2 since the three cards; the theme is a deal fact, not the item).
    public var itemID: String { "gardenMaze.v2.\(submode.code).\(puzzleID).\(mirrored ? "m" : "n")" }

    /// The route's bank: ★ / ★★ / ★★★ (the ticket's stars dealt it).
    public var level: ActivityLevel { GardenMazePack.level(submode, puzzleID) }

    /// The card this round belongs to.
    public var kind: ActivityKind { submode.kind }
}
