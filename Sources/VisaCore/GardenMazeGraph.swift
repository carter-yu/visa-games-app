import Foundation

// 椰子糖車車迷宮 / Coconut Candy's Car Maze (garden maze Batch 1, ADR 0027). The corridor graph every sub-mode drives on:
// nodes on the centre lines (cell centres, road ends, sockets), edges as sampled polylines with their own judged
// half-width. A grid maze (車車搵路), a broken road map (補條馬路) and an S-curve highway (數住兜風＋派禮物) all become one of
// these, so one walker (`GardenMazeWalker`) drives them all. Pure values in stage units (1280 × 720).

// MARK: - Nodes, edges, positions

public enum GardenMazeNodeRole: String, Sendable, Equatable, Codable {
    case start
    case goal
    /// Three or more ways out: the car stops here until the pen has clearly chosen one (`GardenMazeWalker.junctionCommit`).
    case junction
    /// Two ways out at a right angle (the car turns without stopping).
    case corner
    /// Two ways out in a line.
    case straight
    /// One way out that is neither the start nor a goal: a short friendly dead end.
    case deadEnd
    /// 補條馬路: the edge of the missing road slot, a dead end until the right tile is placed.
    case socket
}

public struct GardenMazeNode: Sendable, Equatable {
    public let id: Int
    public let point: LineMatchPoint
    public let role: GardenMazeNodeRole

    public init(id: Int, point: LineMatchPoint, role: GardenMazeNodeRole) {
        self.id = id
        self.point = point
        self.role = role
    }
}

/// Where a point lies on an edge: arc length `s` from the edge's `from` end, the point there and the distance to it.
public struct GardenMazeProjection: Sendable, Equatable {
    public let edge: Int
    public let s: Double
    public let point: LineMatchPoint
    public let offset: Double
}

/// A place on the graph: arc length `s` from `edge`'s `from` node (0 at `from`, the edge's length at `to`).
public struct GardenMazePosition: Sendable, Equatable, Hashable {
    public let edge: Int
    public let s: Double

    public init(edge: Int, s: Double) {
        self.edge = edge
        self.s = s
    }
}

public struct GardenMazeEdge: Sendable, Equatable {
    public let id: Int
    public let from: Int
    public let to: Int
    /// The centre line from `from` to `to` (first point = `from`'s point, last = `to`'s point).
    public let points: [LineMatchPoint]
    /// Arc length at each point.
    public let cumulative: [Double]
    /// Half of the judged corridor: a pen further than this from the centre line is off the road. Grid corridors judge
    /// up to the wall's centre line (half the pitch); open roads use the road's half-width plus some slack.
    public let judgeHalfWidth: Double

    public init(id: Int, from: Int, to: Int, points: [LineMatchPoint], judgeHalfWidth: Double) {
        self.id = id
        self.from = from
        self.to = to
        self.points = points
        self.judgeHalfWidth = judgeHalfWidth
        var running = 0.0
        var lengths = [0.0]
        for (a, b) in zip(points, points.dropFirst()) {
            running += a.distance(to: b)
            lengths.append(running)
        }
        cumulative = lengths
    }

    public var length: Double { cumulative.last ?? 0 }

    /// The node at the other end.
    public func other(_ node: Int) -> Int { node == from ? to : from }

    public func point(at s: Double) -> LineMatchPoint {
        guard points.count > 1 else { return points.first ?? LineMatchPoint(x: 0, y: 0) }
        let clamped = min(max(s, 0), length)
        var index = 1
        while index < cumulative.count - 1, cumulative[index] < clamped { index += 1 }
        let a = points[index - 1], b = points[index]
        let span = cumulative[index] - cumulative[index - 1]
        guard span > 0 else { return b }
        let t = (clamped - cumulative[index - 1]) / span
        return LineMatchPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }

    /// Unit direction of travel at `s` (toward `to`).
    public func direction(at s: Double) -> LineMatchPoint {
        guard points.count > 1 else { return LineMatchPoint(x: 1, y: 0) }
        let clamped = min(max(s, 0), length)
        var index = 1
        while index < cumulative.count - 1, cumulative[index] < clamped { index += 1 }
        let a = points[index - 1], b = points[index]
        let d = a.distance(to: b)
        guard d > 0 else { return LineMatchPoint(x: 1, y: 0) }
        return LineMatchPoint(x: (b.x - a.x) / d, y: (b.y - a.y) / d)
    }

    /// The nearest point of the centre line to `p` (exact on each segment).
    public func project(_ p: LineMatchPoint) -> GardenMazeProjection {
        guard points.count > 1 else {
            let only = points.first ?? p
            return GardenMazeProjection(edge: id, s: 0, point: only, offset: only.distance(to: p))
        }
        var best = GardenMazeProjection(edge: id, s: 0, point: points[0], offset: points[0].distance(to: p))
        for index in 1..<points.count {
            let a = points[index - 1], b = points[index]
            let dx = b.x - a.x, dy = b.y - a.y
            let span = dx * dx + dy * dy
            let t = span > 0 ? min(max(((p.x - a.x) * dx + (p.y - a.y) * dy) / span, 0), 1) : 0
            let q = LineMatchPoint(x: a.x + dx * t, y: a.y + dy * t)
            let offset = q.distance(to: p)
            if offset < best.offset {
                best = GardenMazeProjection(edge: id, s: cumulative[index - 1] + (cumulative[index] - cumulative[index - 1]) * t,
                                            point: q, offset: offset)
            }
        }
        return best
    }
}

/// One stretch of a route: along `edge` from arc length `fromS` to `toS` (either direction).
public struct GardenMazeLeg: Sendable, Equatable {
    public let edge: Int
    public let fromS: Double
    public let toS: Double

    public var length: Double { abs(toS - fromS) }
}

/// The shortest way between two positions, leg by leg, with the nodes it passes through on the way.
public struct GardenMazeRoute: Sendable, Equatable {
    public let legs: [GardenMazeLeg]
    /// Nodes between legs, in order, with the distance travelled when each is reached.
    public let waypoints: [(node: Int, at: Double)]

    public var length: Double { legs.reduce(0) { $0 + $1.length } }

    public static func == (lhs: GardenMazeRoute, rhs: GardenMazeRoute) -> Bool {
        lhs.legs == rhs.legs && lhs.waypoints.map(\.node) == rhs.waypoints.map(\.node)
            && lhs.waypoints.map(\.at) == rhs.waypoints.map(\.at)
    }
}

// MARK: - The graph

public struct GardenMazeGraph: Sendable, Equatable {
    public let nodes: [GardenMazeNode]
    public let edges: [GardenMazeEdge]
    /// The node the car starts on.
    public let start: Int
    /// Incident edge ids per node.
    public let adjacency: [[Int]]
    /// Graph distance from the start node to every node (infinity when unreachable).
    public let startDistances: [Double]

    /// Roles come from the structure: the start and the goals as given; then three or more ways out = junction, one way
    /// out = dead end (or socket), two ways out = corner or straight by the angle between them.
    public init(points: [LineMatchPoint], edges: [GardenMazeEdge], start: Int, goals: Set<Int>, sockets: Set<Int> = []) {
        var adjacency = Array(repeating: [Int](), count: points.count)
        for edge in edges where points.indices.contains(edge.from) && points.indices.contains(edge.to) {
            adjacency[edge.from].append(edge.id)
            adjacency[edge.to].append(edge.id)
        }
        self.adjacency = adjacency
        self.edges = edges
        self.start = start
        nodes = points.indices.map { id in
            let role: GardenMazeNodeRole
            let incident = adjacency[id]
            if id == start {
                role = .start
            } else if goals.contains(id) {
                role = .goal
            } else if sockets.contains(id) {
                role = .socket
            } else if incident.count >= 3 {
                role = .junction
            } else if incident.count <= 1 {
                role = .deadEnd
            } else {
                let a = Self.leaving(edges[incident[0]], node: id), b = Self.leaving(edges[incident[1]], node: id)
                role = abs(a.x * b.x + a.y * b.y) < 0.5 ? .corner : .straight
            }
            return GardenMazeNode(id: id, point: points[id], role: role)
        }
        startDistances = Self.distances(from: [(start, 0)], points: points.count, edges: edges, adjacency: adjacency).distance
    }

    /// Unit direction leaving `node` along `edge`.
    static func leaving(_ edge: GardenMazeEdge, node: Int) -> LineMatchPoint {
        if node == edge.from { return edge.direction(at: 0) }
        let d = edge.direction(at: edge.length)
        return LineMatchPoint(x: -d.x, y: -d.y)
    }

    public var goals: [Int] { nodes.filter { $0.role == .goal }.map(\.id) }
    public var deadEnds: [Int] { nodes.filter { $0.role == .deadEnd }.map(\.id) }
    public var junctions: [Int] { nodes.filter { $0.role == .junction }.map(\.id) }

    public func degree(_ node: Int) -> Int { adjacency.indices.contains(node) ? adjacency[node].count : 0 }

    /// The position of a node (on its first edge), for placing the car.
    public func position(of node: Int) -> GardenMazePosition? {
        guard let edgeID = adjacency.indices.contains(node) ? adjacency[node].first : nil else { return nil }
        let edge = edges[edgeID]
        return GardenMazePosition(edge: edgeID, s: node == edge.from ? 0 : edge.length)
    }

    public func point(at position: GardenMazePosition) -> LineMatchPoint {
        edges.indices.contains(position.edge) ? edges[position.edge].point(at: position.s) : nodes[start].point
    }

    /// The node a position sits on (within `tolerance` of an end), if any.
    public func node(at position: GardenMazePosition, tolerance: Double = 0.5) -> Int? {
        guard edges.indices.contains(position.edge) else { return nil }
        let edge = edges[position.edge]
        if position.s <= tolerance { return edge.from }
        if position.s >= edge.length - tolerance { return edge.to }
        return nil
    }

    /// The nearest centre line to `p` over the whole graph (the Voronoi rule: a pen across a hedge is nearer the other
    /// corridor's centre line than the car's).
    public func nearest(to p: LineMatchPoint) -> GardenMazeProjection? {
        var best: GardenMazeProjection?
        for edge in edges {
            let projection = edge.project(p)
            if best == nil || projection.offset < best!.offset { best = projection }
        }
        return best
    }

    // MARK: Distances

    /// Shortest node-to-node distances from `sources` (Dijkstra over a few dozen nodes), with each node's predecessor.
    func dijkstra(from sources: [(node: Int, cost: Double)]) -> (distance: [Double], previous: [(node: Int, edge: Int)?]) {
        Self.distances(from: sources, points: nodes.count, edges: edges, adjacency: adjacency)
    }

    static func distances(from sources: [(node: Int, cost: Double)], points count: Int, edges: [GardenMazeEdge],
                          adjacency: [[Int]]) -> (distance: [Double], previous: [(node: Int, edge: Int)?]) {
        var distance = Array(repeating: Double.infinity, count: count)
        var previous: [(node: Int, edge: Int)?] = Array(repeating: nil, count: count)
        var done = Array(repeating: false, count: count)
        for (node, cost) in sources where (0..<count).contains(node) && cost < distance[node] { distance[node] = cost }
        for _ in 0..<count {
            var current = -1
            for index in 0..<count where !done[index] && distance[index].isFinite {
                if current < 0 || distance[index] < distance[current] { current = index }
            }
            guard current >= 0 else { break }
            done[current] = true
            for edgeID in adjacency[current] where edges.indices.contains(edgeID) {
                let edge = edges[edgeID]
                let next = edge.other(current)
                let candidate = distance[current] + edge.length
                if candidate < distance[next] {
                    distance[next] = candidate
                    previous[next] = (current, edgeID)
                }
            }
        }
        return (distance, previous)
    }

    /// The shortest route between two positions (nil when they are not connected).
    public func route(from a: GardenMazePosition, to b: GardenMazePosition) -> GardenMazeRoute? {
        guard edges.indices.contains(a.edge), edges.indices.contains(b.edge) else { return nil }
        let ea = edges[a.edge], eb = edges[b.edge]
        var best: GardenMazeRoute?
        if a.edge == b.edge {
            best = GardenMazeRoute(legs: [GardenMazeLeg(edge: a.edge, fromS: a.s, toS: b.s)], waypoints: [])
        }
        let search = dijkstra(from: [(ea.from, a.s), (ea.to, ea.length - a.s)])
        for (end, tail) in [(eb.from, b.s), (eb.to, eb.length - b.s)] where search.distance[end].isFinite {
            let total = search.distance[end] + tail
            if let current = best, current.length <= total { continue }
            // Walk the predecessors back to the first node, then build the legs forward.
            var chain: [(node: Int, edge: Int)] = []
            var cursor = end
            while let step = search.previous[cursor] {
                chain.append((cursor, step.edge))
                cursor = step.node
            }
            chain.reverse()
            let first = cursor
            var legs = [GardenMazeLeg(edge: a.edge, fromS: a.s, toS: first == ea.from ? 0 : ea.length)]
            var waypoints: [(node: Int, at: Double)] = [(first, legs[0].length)]
            var travelled = legs[0].length
            var at = first
            for (node, edgeID) in chain {
                let edge = edges[edgeID]
                let leg = GardenMazeLeg(edge: edgeID, fromS: at == edge.from ? 0 : edge.length,
                                        toS: at == edge.from ? edge.length : 0)
                legs.append(leg)
                travelled += leg.length
                waypoints.append((node, travelled))
                at = node
            }
            legs.append(GardenMazeLeg(edge: b.edge, fromS: end == eb.from ? 0 : eb.length, toS: b.s))
            best = GardenMazeRoute(legs: legs.filter { $0.length > 0 || legs.count == 1 }, waypoints: waypoints)
        }
        return best
    }

    /// The position `distance` along `route` (its end when the route is shorter).
    public func position(along route: GardenMazeRoute, by distance: Double) -> GardenMazePosition? {
        var left = max(0, distance)
        for leg in route.legs {
            if left <= leg.length + 1e-9 {
                // A whole leg lands exactly on its end (no drift off a node).
                let s = left >= leg.length - 1e-9 ? leg.toS : leg.fromS + (leg.toS >= leg.fromS ? left : -left)
                return GardenMazePosition(edge: leg.edge, s: s)
            }
            left -= leg.length
        }
        guard let last = route.legs.last else { return nil }
        return GardenMazePosition(edge: last.edge, s: last.toS)
    }

    /// Points along `route` every `spacing` units (the ribbon trail, the ghost hint).
    public func samples(along route: GardenMazeRoute, spacing: Double) -> [LineMatchPoint] {
        guard spacing > 0 else { return [] }
        var result: [LineMatchPoint] = []
        var d = 0.0
        let total = route.length
        while d <= total {
            if let position = position(along: route, by: d) { result.append(point(at: position)) }
            d += spacing
        }
        return result
    }
}

// MARK: - Grids (車車搵路)

/// A cell of a grid maze: column from the left, row from the top.
public struct GardenMazeCell: Sendable, Equatable, Hashable, Comparable {
    public let col: Int
    public let row: Int

    public init(col: Int, row: Int) {
        self.col = col
        self.row = row
    }

    /// "A1" style (column letter, row number from 1), as the packs are written.
    public init?(code: String) {
        let upper = code.uppercased()
        guard let letter = upper.unicodeScalars.first, (65...90).contains(letter.value), let row = Int(upper.dropFirst()),
              row >= 1 else { return nil }
        self.init(col: Int(letter.value) - 65, row: row - 1)
    }

    public var code: String { "\(Character(UnicodeScalar(UInt8(65 + col))))\(row + 1)" }

    public func isAdjacent(to other: GardenMazeCell) -> Bool { abs(col - other.col) + abs(row - other.row) == 1 }

    public static func < (lhs: GardenMazeCell, rhs: GardenMazeCell) -> Bool { (lhs.row, lhs.col) < (rhs.row, rhs.col) }
}

public enum GardenMazeSide: String, Sendable, Equatable, Codable, CaseIterable {
    case left, right, top, bottom

    public var mirrored: GardenMazeSide {
        switch self {
        case .left: return .right
        case .right: return .left
        case .top, .bottom: return self
        }
    }

    /// The side facing this one across a boundary.
    public var opposite: GardenMazeSide {
        switch self {
        case .left: return .right
        case .right: return .left
        case .top: return .bottom
        case .bottom: return .top
        }
    }
}

/// The grid a 車車搵路 puzzle is drawn on: `columns × rows` cells of `pitch` units, walls `wall` thick on the cell
/// boundaries (so the floor between two walls is `pitch − wall` wide), the top-left cell corner at `origin`, and the
/// cells that are outside the maze (flowerbeds, e.g. the corners kept clear of the parent's long-press corner).
public struct GardenMazeGridFrame: Sendable, Equatable {
    public let columns: Int
    public let rows: Int
    public let pitch: Double
    public let wall: Double
    public let origin: LineMatchPoint
    public let outside: Set<GardenMazeCell>

    public init(columns: Int, rows: Int, pitch: Double, wall: Double, origin: LineMatchPoint,
                outside: Set<GardenMazeCell> = []) {
        self.columns = columns
        self.rows = rows
        self.pitch = pitch
        self.wall = wall
        self.origin = origin
        self.outside = outside
    }

    public var floor: Double { pitch - wall }
    public var width: Double { Double(columns) * pitch }
    public var height: Double { Double(rows) * pitch }
    /// The vertical line the mirror turns the maze about (the frame's own centre, so its footprint stays put).
    public var mirrorAxis: Double { origin.x + width / 2 }
    public var allCells: [GardenMazeCell] {
        (0..<rows).flatMap { row in (0..<columns).map { GardenMazeCell(col: $0, row: row) } }
    }

    public func contains(_ cell: GardenMazeCell) -> Bool {
        (0..<columns).contains(cell.col) && (0..<rows).contains(cell.row)
    }

    public func centre(_ cell: GardenMazeCell) -> LineMatchPoint {
        LineMatchPoint(x: origin.x + pitch * (Double(cell.col) + 0.5), y: origin.y + pitch * (Double(cell.row) + 0.5))
    }

    /// The cell's square between the boundary lines.
    public func rect(_ cell: GardenMazeCell) -> LineMatchRect {
        LineMatchRect(x: origin.x + pitch * Double(cell.col), y: origin.y + pitch * Double(cell.row), width: pitch, height: pitch)
    }

    /// The floor inside the cell's walls.
    public func floorRect(_ cell: GardenMazeCell) -> LineMatchRect {
        let r = rect(cell)
        return LineMatchRect(x: r.x + wall / 2, y: r.y + wall / 2, width: floor, height: floor)
    }

    /// The cell's square grown by half a wall on every side (a hedge block meets the walls around it).
    public func blockRect(_ cell: GardenMazeCell) -> LineMatchRect {
        let r = rect(cell)
        return LineMatchRect(x: r.x - wall / 2, y: r.y - wall / 2, width: pitch + wall, height: pitch + wall)
    }

    /// The wall on `side` of `cell`: a band `wall` thick on the boundary line, grown by half a wall at both ends so walls
    /// meet at the corners.
    public func wallRect(_ cell: GardenMazeCell, side: GardenMazeSide) -> LineMatchRect {
        let r = rect(cell)
        switch side {
        case .left: return LineMatchRect(x: r.x - wall / 2, y: r.y - wall / 2, width: wall, height: pitch + wall)
        case .right: return LineMatchRect(x: r.maxX - wall / 2, y: r.y - wall / 2, width: wall, height: pitch + wall)
        case .top: return LineMatchRect(x: r.x - wall / 2, y: r.y - wall / 2, width: pitch + wall, height: wall)
        case .bottom: return LineMatchRect(x: r.x - wall / 2, y: r.maxY - wall / 2, width: pitch + wall, height: wall)
        }
    }

    public func neighbour(_ cell: GardenMazeCell, side: GardenMazeSide) -> GardenMazeCell {
        switch side {
        case .left: return GardenMazeCell(col: cell.col - 1, row: cell.row)
        case .right: return GardenMazeCell(col: cell.col + 1, row: cell.row)
        case .top: return GardenMazeCell(col: cell.col, row: cell.row - 1)
        case .bottom: return GardenMazeCell(col: cell.col, row: cell.row + 1)
        }
    }

    /// The same frame turned about its centre line (columns reversed).
    public func mirroredCell(_ cell: GardenMazeCell) -> GardenMazeCell {
        GardenMazeCell(col: columns - 1 - cell.col, row: cell.row)
    }

    public var mirrored: GardenMazeGridFrame {
        GardenMazeGridFrame(columns: columns, rows: rows, pitch: pitch, wall: wall, origin: origin,
                            outside: Set(outside.map(mirroredCell)))
    }
}

/// A grid maze laid out: which cells are open, which neighbours are joined, the start and goal cells and their gates
/// (the openings in the outer hedge where the green and coral arrows stand).
public struct GardenMazeGrid: Sendable, Equatable {
    public let frame: GardenMazeGridFrame
    /// Open cells in graph node order (node id = index).
    public let cells: [GardenMazeCell]
    /// Joined neighbour pairs in edge order (edge id = index).
    public let passages: [(GardenMazeCell, GardenMazeCell)]
    public let startCell: GardenMazeCell
    public let goalCell: GardenMazeCell
    public let startGate: GardenMazeSide
    public let goalGate: GardenMazeSide

    public init(frame: GardenMazeGridFrame, cells: [GardenMazeCell], passages: [(GardenMazeCell, GardenMazeCell)],
                startCell: GardenMazeCell, goalCell: GardenMazeCell, startGate: GardenMazeSide, goalGate: GardenMazeSide) {
        self.frame = frame
        self.cells = cells
        self.passages = passages
        self.startCell = startCell
        self.goalCell = goalCell
        self.startGate = startGate
        self.goalGate = goalGate
    }

    public static func == (lhs: GardenMazeGrid, rhs: GardenMazeGrid) -> Bool {
        lhs.frame == rhs.frame && lhs.cells == rhs.cells && lhs.passages.map(\.0) == rhs.passages.map(\.0)
            && lhs.passages.map(\.1) == rhs.passages.map(\.1) && lhs.startCell == rhs.startCell
            && lhs.goalCell == rhs.goalCell && lhs.startGate == rhs.startGate && lhs.goalGate == rhs.goalGate
    }

    public var openCells: Set<GardenMazeCell> { Set(cells) }

    /// Cells inside the frame that are neither open nor outside: hedge blocks (drawn as flowerbeds).
    public var hedgeCells: [GardenMazeCell] {
        let open = openCells
        return frame.allCells.filter { !open.contains($0) && !frame.outside.contains($0) }
    }

    public func isJoined(_ a: GardenMazeCell, _ b: GardenMazeCell) -> Bool {
        passages.contains { ($0.0 == a && $0.1 == b) || ($0.0 == b && $0.1 == a) }
    }

    /// Every wall band to draw: each side of an open cell that is not joined to an open neighbour and is not its gate.
    /// (Hedge blocks cover the boundaries between blocks; outside cells draw nothing.)
    public var walls: [LineMatchRect] {
        var result: [LineMatchRect] = []
        let open = openCells
        for cell in cells {
            for side in GardenMazeSide.allCases {
                if cell == startCell, side == startGate { continue }
                if cell == goalCell, side == goalGate { continue }
                let next = frame.neighbour(cell, side: side)
                if open.contains(next), isJoined(cell, next) { continue }
                // Each shared wall once: from the cell above / to the left when both are open.
                if open.contains(next), side == .left || side == .top { continue }
                result.append(frame.wallRect(cell, side: side))
            }
        }
        return result
    }

    /// The centre-line graph: a node per open cell, an edge per passage, judged up to the walls' centre lines.
    public var graph: GardenMazeGraph {
        let index = Dictionary(uniqueKeysWithValues: cells.enumerated().map { ($0.element, $0.offset) })
        let edges = passages.enumerated().compactMap { offset, pair -> GardenMazeEdge? in
            guard let a = index[pair.0], let b = index[pair.1] else { return nil }
            return GardenMazeEdge(id: offset, from: a, to: b, points: [frame.centre(pair.0), frame.centre(pair.1)],
                                  judgeHalfWidth: frame.pitch / 2)
        }
        return GardenMazeGraph(points: cells.map(frame.centre), edges: edges, start: index[startCell] ?? 0,
                               goals: [index[goalCell] ?? 0])
    }
}

// MARK: - Curves (補條馬路 and 數住兜風＋派禮物 roads)

public enum GardenMazeCurve {
    /// The spacing of sampled road points (like `TracePath.sampleSpacing`).
    public static let spacing = 6.0

    /// A cubic Bézier sampled every ≤ `spacing` units (always including both ends). Its speed never exceeds three times
    /// its longest control leg, so that many steps keep every chord within the spacing.
    public static func cubic(_ p0: LineMatchPoint, _ c1: LineMatchPoint, _ c2: LineMatchPoint, _ p3: LineMatchPoint,
                             spacing: Double = spacing) -> [LineMatchPoint] {
        let fastest = 3 * max(p0.distance(to: c1), c1.distance(to: c2), c2.distance(to: p3))
        let steps = max(2, Int((fastest / max(spacing, 0.5)).rounded(.up)))
        return (0...steps).map { step in
            let t = Double(step) / Double(steps), u = 1 - t
            let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
            return LineMatchPoint(x: a * p0.x + b * c1.x + c * c2.x + d * p3.x, y: a * p0.y + b * c1.y + c * c2.y + d * p3.y)
        }
    }

    /// A chain of cubic segments `[p0, c1, c2, p3]` sharing their ends, sampled into one polyline.
    public static func path(_ segments: [[LineMatchPoint]], spacing: Double = spacing) -> [LineMatchPoint] {
        var result: [LineMatchPoint] = []
        for segment in segments where segment.count == 4 {
            let points = cubic(segment[0], segment[1], segment[2], segment[3], spacing: spacing)
            result += result.isEmpty ? points : Array(points.dropFirst())
        }
        return result
    }

    /// A polyline through `corners` with every inner corner rounded (radius up to `radius`, never more than half of
    /// either neighbouring stretch), sampled every ≤ `spacing` units.
    public static func rounded(_ corners: [LineMatchPoint], radius: Double, spacing: Double = spacing) -> [LineMatchPoint] {
        guard corners.count > 2 else { return straight(corners, spacing: spacing) }
        var result: [LineMatchPoint] = [corners[0]]
        for index in 1..<(corners.count - 1) {
            let a = corners[index - 1], b = corners[index], c = corners[index + 1]
            let r = min(radius, a.distance(to: b) / 2, b.distance(to: c) / 2)
            let inPoint = toward(b, a, r), outPoint = toward(b, c, r)
            result += straight([result.last ?? a, inPoint], spacing: spacing).dropFirst()
            // A quadratic corner with its control point on the corner itself (its speed is at most 2r).
            let steps = max(2, Int((2 * r / max(spacing, 0.5)).rounded(.up)))
            for step in 1...steps {
                let t = Double(step) / Double(steps), u = 1 - t
                result.append(LineMatchPoint(x: u * u * inPoint.x + 2 * u * t * b.x + t * t * outPoint.x,
                                             y: u * u * inPoint.y + 2 * u * t * b.y + t * t * outPoint.y))
            }
        }
        result += straight([result.last ?? corners[0], corners[corners.count - 1]], spacing: spacing).dropFirst()
        return result
    }

    /// Straight stretches through `corners`, sampled every ≤ `spacing` units.
    public static func straight(_ corners: [LineMatchPoint], spacing: Double = spacing) -> [LineMatchPoint] {
        guard let first = corners.first else { return [] }
        var result = [first]
        for (a, b) in zip(corners, corners.dropFirst()) {
            let steps = max(1, Int((a.distance(to: b) / max(spacing, 0.5)).rounded(.up)))
            for step in 1...steps {
                let t = Double(step) / Double(steps)
                result.append(LineMatchPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
            }
        }
        return result
    }

    /// The point `distance` from `from` toward `to`.
    static func toward(_ from: LineMatchPoint, _ to: LineMatchPoint, _ distance: Double) -> LineMatchPoint {
        let d = from.distance(to: to)
        guard d > 0 else { return from }
        return LineMatchPoint(x: from.x + (to.x - from.x) * distance / d, y: from.y + (to.y - from.y) * distance / d)
    }

    /// `points` turned about the vertical line `x = axis`.
    public static func mirrored(_ points: [LineMatchPoint], axis: Double) -> [LineMatchPoint] {
        points.map { LineMatchPoint(x: 2 * axis - $0.x, y: $0.y) }
    }

    public static func mirrored(_ rect: LineMatchRect, axis: Double) -> LineMatchRect {
        LineMatchRect(x: 2 * axis - rect.maxX, y: rect.y, width: rect.width, height: rect.height)
    }
}
