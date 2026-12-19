import Foundation

// 椰子糖車車迷宮 (ADR 0027): one card, three car sub-modes. Every sub-mode is modelled, packed and tested here; the build
// says which ones have their interactive board (`GardenMazeSubmode.isImplementedInUI`), and a round is only ever dealt
// from those, so the child never meets an unfinished screen (Batch 1 dealt 車車搵路 only; Batch 2 has all three boards).

// MARK: - Sub-modes

public enum GardenMazeSubmode: String, CaseIterable, Sendable, Codable, Hashable {
    /// ★ 入門 · 車車搵路: drive through a wide hedge maze to the garage or the fish treats.
    case carWalk
    /// ★★ 進階 · 補條馬路: pick the one road tile that joins the broken road, then drive along it.
    case fixRoad
    /// ★★★ 挑戰 · 數住兜風＋派禮物: drive an S-curve flower road, counting the stepping stones and delivering gifts.
    case countDelivery

    /// "walk" / "fix" / "count" in item ids and speech keys.
    public var code: String {
        switch self {
        case .carWalk: return "walk"
        case .fixRoad: return "fix"
        case .countDelivery: return "count"
        }
    }

    /// The sub-mode's place on the ladder (★ / ★★ / ★★★): a description, not the ticket's stars.
    public var stars: Int {
        switch self {
        case .carWalk: return 1
        case .fixRoad: return 2
        case .countDelivery: return 3
        }
    }

    /// The playability guard: only sub-modes with their interactive board in this build are dealt (child tickets and 試玩
    /// alike). Batch 1 had 車車搵路 only; Batch 2 (0.44.0) adds the boards of 補條馬路 and 數住兜風＋派禮物. A sub-mode
    /// added later stays false here until its board ships.
    public var isImplementedInUI: Bool {
        switch self {
        case .carWalk, .fixRoad, .countDelivery: return true
        }
    }

    /// The sub-modes this build can deal, in catalogue order (never empty: 車車搵路 is always built).
    public static var availableInCurrentBuild: [GardenMazeSubmode] { allCases.filter(\.isImplementedInUI) }

    /// Dealt when nothing enabled is built (never empty).
    public static let fallback = GardenMazeSubmode.carWalk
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

/// Where the round ends on 車車搵路 (drawn in the goal cell, outside the corridor's way in).
public enum GardenMazeGoalProp: String, CaseIterable, Sendable, Codable, Hashable {
    /// 花園車房: a pastel garden garage.
    case garage
    /// 魚仔小食: fish treats on a picnic mat.
    case fishTreat
}

/// A handcrafted grid maze. `chains[0]` runs from the start cell to the goal cell (the one way through); every later
/// chain is a dead-end branch that starts on a cell of an earlier chain. Cells not in any chain are hedge blocks
/// (flowerbeds); the frame's outside cells are open garden. Joined neighbours are exactly the consecutive pairs of each
/// chain, so the maze is a tree with exactly one way from the start to the goal.
public struct GardenMazeWalkPuzzle: Sendable, Equatable {
    public let id: String
    public let frame: GardenMazeGridFrame
    public let chains: [[GardenMazeCell]]
    public let startGate: GardenMazeSide
    public let goalGate: GardenMazeSide
    public let goalProp: GardenMazeGoalProp

    public init(id: String, frame: GardenMazeGridFrame, chains: [[GardenMazeCell]], startGate: GardenMazeSide,
                goalGate: GardenMazeSide, goalProp: GardenMazeGoalProp) {
        self.id = id
        self.frame = frame
        self.chains = chains
        self.startGate = startGate
        self.goalGate = goalGate
        self.goalProp = goalProp
    }

    /// Chains written as "A1 B1 C1" (column letter, row from 1).
    public init(id: String, frame: GardenMazeGridFrame, chains codes: [String], startGate: GardenMazeSide,
                goalGate: GardenMazeSide, goalProp: GardenMazeGoalProp) {
        let chains = codes.map { line in line.split(separator: " ").compactMap { GardenMazeCell(code: String($0)) } }
        self.init(id: id, frame: frame, chains: chains, startGate: startGate, goalGate: goalGate, goalProp: goalProp)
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
    public let slot: LineMatchRect
    public let entry: GardenMazeSocket
    /// From the start (the car) to the entry socket.
    public let approach: [LineMatchPoint]
    public let branches: [GardenMazeBranch]
    /// The tray, top to bottom.
    public let tiles: [GardenMazeTile]
    public let correctTile: Int

    public init(id: String, slot: LineMatchRect, entry: GardenMazeSocket, approach: [LineMatchPoint],
                branches: [GardenMazeBranch], tiles: [GardenMazeTile], correctTile: Int) {
        self.id = id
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
            id: id, slot: GardenMazeCurve.mirrored(slot, axis: axis), entry: entry.mirrored,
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

    /// The green arrow, beside the start, pointing the way the road leaves.
    public var startBadge: LineMatchPoint {
        let line = approachLine
        let away = line.count > 1 && line[1].x < line[0].x ? 1.0 : -1.0
        return LineMatchPoint(x: start.x + away * (GardenMazeLayout.badgeRadius + 24), y: start.y)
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

// MARK: - 數住兜風＋派禮物 (an S-curve flower road)

/// The friends whose houses stand beside the road (each gets a gift envelope).
public enum GardenMazeFriend: String, CaseIterable, Sendable, Codable, Hashable {
    case bunny
    case duckling
    case squirrel
}

/// A friend's house and mailbox beside the road: `fraction` of the way along, `offset` units to the right of the way
/// the car drives (negative = to its left).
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

/// How far 數住兜風＋派禮物 counts (數數範圍).
public enum GardenMazeCountRange: Int, CaseIterable, Sendable, Codable, Hashable {
    case upTo5 = 5
    case upTo10 = 10

    public var label: String { "1–\(rawValue)" }
}

public struct GardenMazeCountDeliveryPuzzle: Sendable, Equatable {
    /// The first stone this far after the start; the last this far before the arch.
    public static let leadIn = 96.0
    public static let leadOut = 120.0
    /// A house: 120 × 104, centred beside the road.
    public static let houseSize = (width: 120.0, height: 104.0)
    /// The car pulls up at a mailbox once it is this close along the road; a tap delivers within `tapReach`.
    public static let pullUpReach = 30.0
    public static let tapReach = 160.0

    public let id: String
    /// Cubic segments `[p0, c1, c2, p3]`, start to arch.
    public let segments: [[LineMatchPoint]]
    public let mailboxes: [GardenMazeMailbox]

    public init(id: String, segments: [[LineMatchPoint]], mailboxes: [GardenMazeMailbox]) {
        self.id = id
        self.segments = segments
        self.mailboxes = mailboxes
    }

    public func oriented(mirrored: Bool) -> GardenMazeCountDeliveryPuzzle {
        guard mirrored else { return self }
        // Turned about the stage centre: the car drives the other way, so "right of the way it drives" flips too.
        return GardenMazeCountDeliveryPuzzle(
            id: id, segments: segments.map { GardenMazeCurve.mirrored($0, axis: GardenMazeLayout.stageAxis) },
            mailboxes: mailboxes.map { GardenMazeMailbox(fraction: $0.fraction, offset: -$0.offset, friend: $0.friend) })
    }

    public var road: GardenMazeEdge {
        GardenMazeEdge(id: 0, from: 0, to: 1, points: GardenMazeCurve.path(segments),
                       judgeHalfWidth: GardenMazeLayout.roadJudgeHalfWidth)
    }

    public var graph: GardenMazeGraph {
        let road = self.road
        return GardenMazeGraph(points: [road.points.first ?? LineMatchPoint(x: 0, y: 0),
                                        road.points.last ?? LineMatchPoint(x: 0, y: 0)],
                               edges: [road], start: 0, goals: [1])
    }

    /// Arc length of each stepping stone, 1 first: evenly spaced between the lead-in and the lead-out.
    public func stoneArcLengths(_ range: GardenMazeCountRange) -> [Double] {
        let length = road.length
        let first = Self.leadIn, last = length - Self.leadOut
        let n = Double(range.rawValue)
        return (0..<range.rawValue).map { first + (Double($0) + 0.5) * (last - first) / n }
    }

    /// A stone's drawn radius (bigger when there are only five).
    public static func stoneRadius(_ range: GardenMazeCountRange) -> Double { range == .upTo5 ? 40 : 30 }

    public func mailboxArcLength(_ index: Int) -> Double { road.length * mailboxes[index].fraction }

    /// Where the car pulls up for mailbox `index` (on the road).
    public func mailboxStop(_ index: Int) -> LineMatchPoint { road.point(at: mailboxArcLength(index)) }

    /// The friend's house, beside the road.
    public func house(_ index: Int) -> LineMatchRect {
        let road = self.road
        let s = mailboxArcLength(index)
        let p = road.point(at: s), d = road.direction(at: s)
        // Right of travel (screen y points down).
        let normal = LineMatchPoint(x: -d.y, y: d.x)
        let offset = mailboxes[index].offset
        let c = LineMatchPoint(x: p.x + normal.x * offset, y: p.y + normal.y * offset)
        return LineMatchRect(x: c.x - Self.houseSize.width / 2, y: c.y - Self.houseSize.height / 2,
                             width: Self.houseSize.width, height: Self.houseSize.height)
    }

    public var startBadge: LineMatchPoint {
        let road = self.road
        let p = road.points.first ?? LineMatchPoint(x: 0, y: 0), d = road.direction(at: 0)
        let away = GardenMazeLayout.badgeRadius + 24
        return LineMatchPoint(x: p.x - d.x * away, y: p.y - d.y * away)
    }

    /// The friend's house (with its mailbox) a tap at `point` lands on, within 16u of it; nil elsewhere.
    public func mailbox(at point: LineMatchPoint) -> Int? {
        mailboxes.indices.first { index in
            let r = house(index)
            return point.x >= r.x - 16 && point.x <= r.maxX + 16 && point.y >= r.y - 16 && point.y <= r.maxY + 16
        }
    }

    /// The flower arch over the road's end.
    public var arch: LineMatchRect {
        let p = road.points.last ?? LineMatchPoint(x: 0, y: 0)
        return LineMatchRect(x: p.x - 56, y: p.y - 92, width: 112, height: 128)
    }

    /// The coral arrow, just under the arch.
    public var goalBadge: LineMatchPoint {
        LineMatchPoint(x: arch.midX, y: arch.maxY + GardenMazeLayout.badgeGap + GardenMazeLayout.badgeRadius)
    }

    /// Everything drawn: the road as squares of its width, the houses, the arch and both badges.
    public var footprint: [LineMatchRect] {
        let half = GardenMazeLayout.roadWidth / 2
        var rects = road.points.map { LineMatchRect(x: $0.x - half, y: $0.y - half, width: 2 * half, height: 2 * half) }
        rects += mailboxes.indices.map(house)
        rects += [arch, GardenMazeLayout.badgeRect(startBadge), GardenMazeLayout.badgeRect(goalBadge)]
        return rects
    }
}

// MARK: - A dealt round

/// A dealt round: a pure function of (seed, 迷宮設定, the sub-modes' last 3 puzzles, the avoided item, the build). The
/// round keeps its own settings snapshot; the open round never reads the live store again.
public struct GardenMazeQuestion: Sendable, Equatable {
    /// The deal seed (the same round is never mistaken for a re-deal of the same puzzle).
    public let round: String
    public let submode: GardenMazeSubmode
    public let puzzleID: String
    public let mirrored: Bool
    public let countRange: GardenMazeCountRange
    public let englishCounting: Bool

    public init(round: String, submode: GardenMazeSubmode, puzzleID: String, mirrored: Bool,
                countRange: GardenMazeCountRange = .upTo5, englishCounting: Bool = false) {
        self.round = round
        self.submode = submode
        self.puzzleID = puzzleID
        self.mirrored = mirrored
        self.countRange = countRange
        self.englishCounting = englishCounting
    }

    /// `gardenMaze.v1.<walk|fix|count>.<puzzle>.<n|m>` (+ `.r10` when 數住兜風 counts to ten).
    public var itemID: String {
        let range = submode == .countDelivery && countRange == .upTo10 ? ".r10" : ""
        return "gardenMaze.v1.\(submode.code).\(puzzleID).\(mirrored ? "m" : "n")\(range)"
    }

    /// The card has one level; its sub-modes are its ladder (`GardenMazeSubmode.stars`).
    public var level: ActivityLevel { ActivityLevel(stars: submode.stars) }
}
