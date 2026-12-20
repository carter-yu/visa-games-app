import Foundation
import VisaCore

/// 椰子糖車車迷宮 route banks (ADR 0027; UAT round 1: 15 + 12 + 12 routes, ★ / ★★ / ★★★), every route as written and
/// mirrored: 車車搵路 mazes are trees with one way through and their bank's turns and dead ends, floors ≥ 100u and hedges
/// ≥ 20u; 補條馬路 maps have exactly one tile that completes a road from the start to a place and their bank's distractor
/// rule; 數住兜風 routes fork with the next number on the right way, short dead-end lanes with other numbers, and count
/// 1…N in order; everything stays clear of the header, the clock, the parent corner and the stage's edges, every road
/// leaves 椰子糖's head under the header, and the green arrow stands clear of the waiting car.
final class GardenMazePackTests {
    private static let orientations = [false, true]

    /// `rects` all inside the play area, clear of the parent corner and the clock.
    private func expectClear(_ rects: [LineMatchRect], _ name: String) {
        for rect in rects {
            expectTrue(GardenMazeLayout.isClear(rect), "\(name): \(rect) is clear of the header, clock, parent corner and edges")
            expectTrue(rect.y >= GardenMazeLayout.headerBottom + 4, "\(name): under the header")
        }
    }

    private func gap(_ rect: LineMatchRect, _ point: LineMatchPoint) -> Double {
        let dx = max(rect.x - point.x, 0, point.x - rect.maxX), dy = max(rect.y - point.y, 0, point.y - rect.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }

    // MARK: 車車搵路

    func testEveryWalkMazeIsATreeWithOneWayThrough() {
        expectEqual(Set(GardenMazePack.walk.map(\.id)).count, GardenMazePack.walk.count, "ids are unique")
        expectTrue(GardenMazePack.walk.count >= 12, "at least twelve mazes")
        for level in ActivityLevel.allCases {
            expectTrue(GardenMazePack.ids(.carWalk, level).count >= 4, "\(level.code): at least four mazes")
        }
        // Distinct layouts: no two mazes share their way through.
        expectEqual(Set(GardenMazePack.walk.map { $0.chains[0].map(\.code).joined(separator: " ") }).count, GardenMazePack.walk.count)
        var summary: [String] = []
        for puzzle in GardenMazePack.walk {
            expectTrue(puzzle.frame.floor >= 100, "\(puzzle.id): floor ≥ 100u")
            expectTrue(puzzle.frame.wall >= 20, "\(puzzle.id): hedge ≥ 20u")
            // The bank's rules: ★ the 5 × 3 frame, 3–4 turns, one or two dead ends; ★★ the 6 × 4 frame, 3–5 turns, two;
            // ★★★ the 6 × 4 frame, 5–8 turns, two or three dead ends up to three cells deep, a way of at least 11 cells.
            let (frame, turnsRange, deadRange, depth) : (GardenMazeGridFrame, ClosedRange<Int>, ClosedRange<Int>, Int)
            switch puzzle.level {
            case .l1: (frame, turnsRange, deadRange, depth) = (GardenMazePack.bigFrame, 3...4, 1...2, 2)
            case .l2: (frame, turnsRange, deadRange, depth) = (GardenMazePack.wideFrame, 3...5, 2...2, 2)
            case .l3: (frame, turnsRange, deadRange, depth) = (GardenMazePack.wideFrame, 5...8, 2...3, 3)
            }
            expectEqual(puzzle.frame, frame, "\(puzzle.id): its bank's frame")
            for mirrored in Self.orientations {
                let name = "\(puzzle.id)\(mirrored ? " mirrored" : "")"
                let grid = puzzle.grid(mirrored: mirrored)
                let graph = grid.graph
                // Every chain step joins neighbours inside the frame, never an outside cell.
                for (a, b) in grid.passages { expectTrue(a.isAdjacent(to: b), "\(name): \(a.code)–\(b.code) neighbours") }
                for cell in grid.cells {
                    expectTrue(grid.frame.contains(cell) && !grid.frame.outside.contains(cell), "\(name): \(cell.code) inside")
                }
                // A tree over the open cells: connected, one edge fewer than nodes, so one way from the start to the goal.
                expectEqual(graph.edges.count, graph.nodes.count - 1, "\(name): a tree")
                expectTrue(graph.startDistances.allSatisfy(\.isFinite), "\(name): every open cell is reachable")
                expectEqual(Set(grid.passages.map { [$0.0, $0.1].sorted() }).count, grid.passages.count, "\(name): no passage twice")
                expectEqual(graph.goals.count, 1)
                expectEqual(graph.degree(graph.goals[0]), 1, "\(name): the goal is the end of the way")
                let way = puzzle.chains[0]
                var turns = 0
                for index in way.indices.dropFirst().dropLast() {
                    let a = way[index - 1], b = way[index], c = way[index + 1]
                    if (b.col - a.col, b.row - a.row) != (c.col - b.col, c.row - b.row) { turns += 1 }
                }
                expectTrue(turnsRange.contains(turns), "\(name): \(turns) turns")
                if puzzle.level == .l3 { expectTrue(way.count >= 11, "\(name): a long way through") }
                let deadEnds = graph.deadEnds
                expectTrue(deadRange.contains(deadEnds.count), "\(name): \(deadEnds.count) dead ends")
                expectEqual(deadEnds.count, puzzle.chains.count - 1, "\(name): one dead end per branch")
                for (index, branch) in puzzle.chains.enumerated().dropFirst() {
                    expectTrue((2...(depth + 1)).contains(branch.count), "\(name): dead end \(index) is 1–\(depth) cells deep")
                    expectTrue(puzzle.chains[..<index].contains { $0.contains(branch[0]) }, "\(name): branch \(index) starts on the way")
                }
                // Gates on the outer edge of the frame, at the start and the goal (same side or opposite sides).
                for (cell, side) in [(grid.startCell, grid.startGate), (grid.goalCell, grid.goalGate)] {
                    expectFalse(grid.frame.contains(grid.frame.neighbour(cell, side: side)), "\(name): the \(side) gate is on the edge")
                }
                expectFalse(grid.startCell == grid.goalCell)
                // The hedge between every two open neighbours that are not joined (the walker's Voronoi rule needs it).
                let walls = Set(grid.walls)
                for cell in grid.cells {
                    for side in [GardenMazeSide.right, .bottom] {
                        let next = grid.frame.neighbour(cell, side: side)
                        if grid.openCells.contains(next), !grid.isJoined(cell, next) {
                            expectTrue(walls.contains(grid.frame.wallRect(cell, side: side)), "\(name): hedge \(cell.code)|\(next.code)")
                        }
                    }
                }
                // The green arrow clears the waiting car's rear; the two arrows and the goal prop never overlap.
                let start = puzzle.startBadge(mirrored: mirrored), goal = puzzle.goalBadge(mirrored: mirrored)
                expectTrue(start.distance(to: grid.frame.centre(grid.startCell))
                           >= GardenMazeLayout.badgeRadius + GardenMazeLayout.carRearReach, "\(name): the car's rear clears the arrow")
                let badges = [GardenMazeLayout.badgeRect(start), GardenMazeLayout.badgeRect(goal), puzzle.goalPropRect(mirrored: mirrored)]
                expectFalse(badges[0].intersects(badges[1]) || badges[0].intersects(badges[2]), "\(name): arrows and prop apart")
                expectClear(puzzle.footprint(mirrored: mirrored), name)
                if !mirrored { summary.append("\(puzzle.id) \(puzzle.level.code) \(turns)t/\(deadEnds.count)d") }
            }
        }
        // The mirror really turns the maze (the start swaps sides) and twice is the original.
        for puzzle in GardenMazePack.walk {
            expectEqual(puzzle.startBadge(mirrored: true).x, 2 * puzzle.frame.mirrorAxis - puzzle.startBadge(mirrored: false).x,
                        accuracy: 1e-9)
            expectEqual(puzzle.frame.mirrored.mirrored, puzzle.frame)
        }
        // Every goal prop appears, and some mazes start and finish on the same side.
        expectEqual(Set(GardenMazePack.walk.map(\.goalProp)), Set(GardenMazeGoalProp.allCases))
        expectTrue(GardenMazePack.walk.contains { $0.startGate == $0.goalGate }, "a U-turn maze")
        print("  garden maze pack: \(GardenMazePack.walk.count) 車車搵路 mazes × 2 orientations — trees with one way through and their bank's turns and dead ends (\(summary.joined(separator: ", "))), floors ≥ 100u, hedges ≥ 20u, gates on the edge, hedges between unjoined neighbours, all four goal props, all clear of header / clock / parent corner")
    }

    // MARK: 補條馬路

    func testExactlyOneTileCompletesEachBrokenRoad() {
        expectEqual(Set(GardenMazePack.fixRoad.map(\.id)).count, GardenMazePack.fixRoad.count)
        expectTrue(GardenMazePack.fixRoad.count >= 12, "at least twelve broken roads")
        for level in ActivityLevel.allCases {
            expectTrue(GardenMazePack.ids(.fixRoad, level).count >= 4, "\(level.code): at least four maps")
        }
        var correctSlots: [Int] = []
        var entries = Set<GardenMazeSocket>()
        for puzzle in GardenMazePack.fixRoad {
            for mirrored in Self.orientations {
                let name = "\(puzzle.id)\(mirrored ? " mirrored" : "")"
                let road = puzzle.oriented(mirrored: mirrored)
                expectEqual(road.level, puzzle.level)
                expectEqual(road.tiles.count, 3, "\(name): three tiles")
                expectEqual(Set(road.tiles.map(\.sockets)).count, 3, "\(name): three different shapes")
                expectEqual(Set(road.branches.map(\.destination)), Set(GardenMazeDestination.allCases), "\(name): three places")
                expectEqual(Set(road.branches.map(\.exit) + [road.entry]), Set(GardenMazeSocket.allCases), "\(name): four sides")
                expectEqual(road.branches.filter(\.isIntact).count, 1, "\(name): one whole road")
                expectEqual(road.approach.last, road.entry.point(in: road.slot), "\(name): the road reaches the slot")
                for branch in road.branches {
                    expectEqual(branch.corners.first, branch.exit.point(in: road.slot), "\(name): each road leaves a socket")
                }
                // Before the tile: no road from the start reaches any place.
                let empty = road.graph()
                expectTrue(empty.goals.allSatisfy { !empty.startDistances[$0].isFinite }, "\(name): broken until fixed")
                // Exactly one tile completes a continuous road from the start to a place: the intact road's place.
                let completing = road.tiles.indices.filter { road.destination(with: road.tiles[$0]) != nil }
                expectEqual(completing, [road.correctTile], "\(name): only the right tile completes a road")
                expectEqual(road.destination(with: road.tiles[road.correctTile]), road.branches[road.intactBranch!].destination)
                for index in road.tiles.indices where index != road.correctTile {
                    let graph = road.graph(tile: road.tiles[index])
                    expectFalse(graph.goals.contains { graph.startDistances[$0].isFinite }, "\(name): tile \(index) completes nothing")
                }
                // The bank's distractor rule: how many wrong tiles meet the road from the car (★ none, ★★ one, ★★★ both).
                let meeting = road.tiles.indices.filter { $0 != road.correctTile && road.tiles[$0].sockets.contains(road.entry) }
                let wanted = ["L1": 0, "L2": 1, "L3": 2][puzzle.level.code]
                expectEqual(meeting.count, wanted, "\(name): \(meeting.count) wrong tiles meet the car's road")
                // The preview lights what a tile would join: the right one meets the road from the car and the whole road.
                let preview = road.preview(road.tiles[road.correctTile])
                expectTrue(preview.meetsApproach && preview.branches == [road.intactBranch!], "\(name): preview")
                // Roads keep apart away from the slot; props sit clear of the other roads; all clear of the tray.
                let lines = [road.approachLine] + road.branches.indices.map(road.branchLine)
                let centre = road.slot.gardenMazeCentre
                for i in lines.indices {
                    for j in lines.indices where j > i {
                        var apart = Double.infinity
                        for a in lines[i] where a.distance(to: centre) >= 130 {
                            for b in lines[j] where b.distance(to: centre) >= 130 { apart = min(apart, a.distance(to: b)) }
                        }
                        expectTrue(apart >= GardenMazeLayout.roadWidth + 20, "\(name): roads \(i) and \(j) \(Int(apart))u apart")
                    }
                }
                for (index, branch) in road.branches.enumerated() {
                    for (other, line) in lines.enumerated() where other != index + 1 {
                        let clearance = line.map { gap(branch.prop, $0) }.min() ?? 0
                        expectTrue(clearance >= GardenMazeLayout.roadWidth / 2 + 8, "\(name): \(branch.destination) clear of road \(other)")
                    }
                }
                // The green arrow stands behind the start, clear of the waiting car's rear (UAT round 1: it hid under it).
                expectEqual(road.startBadge.distance(to: road.start), GardenMazeLayout.startBadgeGap, accuracy: 1e-6)
                expectTrue(GardenMazeLayout.startBadgeGap >= GardenMazeLayout.badgeRadius + GardenMazeLayout.carRearReach + 8)
                let map = GardenMazeLayout.fixRoadMap
                for rect in road.footprint {
                    expectTrue(rect.x >= map.x - 0.001 || rect == GardenMazeLayout.badgeRect(road.startBadge), "\(name): in the map")
                    expectFalse(rect.intersects(GardenMazeLayout.tray), "\(name): clear of the tray")
                }
                expectClear(road.footprint, name)
                if !mirrored {
                    correctSlots.append(road.correctTile)
                    entries.insert(road.entry)
                }
            }
        }
        // The tray: three chunky cards, 24u apart at least, clear of every keep-out; the right tile is not always in one slot.
        let slots = GardenMazeLayout.traySlots
        expectEqual(slots.count, 3)
        for (a, b) in zip(slots, slots.dropFirst()) { expectTrue(a.gap(to: b) >= 24) }
        expectClear(slots + [GardenMazeLayout.tray], "tray")
        expectTrue(Set(correctSlots).count >= 3, "the right tile moves between tray slots")
        expectEqual(entries, Set(GardenMazeSocket.allCases), "the road comes into the slot from every side across the bank")
        print("  garden maze pack: \(GardenMazePack.fixRoad.count) 補條馬路 maps × 2 orientations — one whole road of three places, exactly one of three distinct tiles completes start → place, the bank's distractor rule (★ 0 / ★★ 1 / ★★★ 2 wrong tiles meet the car's road), roads apart, props clear, the green arrow behind the waiting car, the road in from all four sides")
    }

    // MARK: 數住兜風

    func testCountRoutesForkAndCountInOrder() {
        expectEqual(Set(GardenMazePack.countDelivery.map(\.id)).count, GardenMazePack.countDelivery.count)
        expectTrue(GardenMazePack.countDelivery.count >= 12, "at least twelve routes")
        var drives = 0, wrongLanes = 0
        for route in GardenMazePack.countDelivery {
            // The bank's scale: ★ counts to 5 through two forks; ★★ to 6 or 7 through three; ★★★ to 8 or 10 through four.
            switch route.level {
            case .l1: expectTrue(route.stoneCount == 5 && route.forks.count == 2, "\(route.id): ★ shape")
            case .l2: expectTrue([6, 7].contains(route.stoneCount) && route.forks.count == 3, "\(route.id): ★★ shape")
            case .l3: expectTrue([8, 10].contains(route.stoneCount) && route.forks.count == 4, "\(route.id): ★★★ shape")
            }
            expectEqual(route.pieces.count, route.forks.count + 1)
            expectEqual(route.stonesPerPiece.count, route.pieces.count)
            expectTrue(route.stonesPerPiece.dropFirst().allSatisfy { $0 >= 1 }, "\(route.id): every fork's right way shows a number")
            for mirrored in Self.orientations {
                let name = "\(route.id)\(mirrored ? " mirrored" : "")"
                let road = route.oriented(mirrored: mirrored)
                let graph = road.graph
                let rad = GardenMazeCountRoute.stoneRadius(road.stoneCount)
                // The graph: a tree, the lanes its dead ends, the arch its one goal.
                expectEqual(graph.edges.count, graph.nodes.count - 1, "\(name): a tree")
                expectTrue(graph.startDistances.allSatisfy(\.isFinite))
                expectEqual(graph.goals, [road.pieces.count])
                expectEqual(graph.deadEnds.count, road.laneCount, "\(name): every lane is a dead end")
                expectEqual(graph.junctions.count, road.forks.count, "\(name): every fork is a junction")
                // Each fork: its ways at least 70° apart; the right way's stone and each lane's stone 96u from the junction;
                // a wrong lane short (110–145u) and its number never the next one (nor the one just counted).
                let next = road.nextNumbers
                for (fork, lanes) in road.forks.enumerated() {
                    let incoming = road.mainEdges[fork], outgoing = road.mainEdges[fork + 1]
                    let back = incoming.direction(at: incoming.length)
                    var ways = [LineMatchPoint(x: -back.x, y: -back.y), outgoing.direction(at: 0)]
                    ways += lanes.indices.map { road.laneEdge(fork: fork, lane: $0).direction(at: 0) }
                    for i in ways.indices {
                        for j in ways.indices where j > i {
                            let dot = max(-1, min(1, ways[i].x * ways[j].x + ways[i].y * ways[j].y))
                            expectTrue(acos(dot) * 180 / Double.pi >= 70 - 1e-6, "\(name): fork \(fork) ways \(i)/\(j) apart")
                        }
                    }
                    expectEqual(road.stoneArcLengths()[next[fork] - 1], road.pieceOffsets[fork + 1] + GardenMazeCountRoute.forkStone,
                                accuracy: 1e-6)
                    expectEqual(Set(lanes.map(\.number)).count, lanes.count, "\(name): fork \(fork) lanes show different numbers")
                    for (index, lane) in lanes.enumerated() {
                        let edge = road.laneEdge(fork: fork, lane: index)
                        expectTrue((110...145).contains(edge.length), "\(name): lane \(fork).\(index) is \(Int(edge.length))u")
                        expectTrue((1...road.stoneCount).contains(lane.number), "\(name): lane number in range")
                        expectFalse(lane.number == next[fork] || lane.number == next[fork] - 1,
                                    "\(name): fork \(fork) lane shows \(lane.number), the next is \(next[fork])")
                        expectEqual(road.laneStone(fork: fork, lane: index).distance(to: road.junction(fork)),
                                    GardenMazeCountRoute.forkStone, accuracy: 1)
                    }
                }
                // Roads apart: two points far apart along the roads (≥ 260u) are never near in a straight line (a main road
                // 150u, a lane 130u), so no stretch is a shortcut across the lawn and every road reads on its own.
                var samples: [(edge: GardenMazeEdge, s: Double, point: LineMatchPoint)] = []
                for edge in graph.edges {
                    for index in stride(from: 0, to: edge.points.count, by: 3) {
                        samples.append((edge, edge.cumulative[index], edge.points[index]))
                    }
                }
                func along(_ a: (edge: GardenMazeEdge, s: Double, point: LineMatchPoint),
                           _ b: (edge: GardenMazeEdge, s: Double, point: LineMatchPoint)) -> Double {
                    let from = GardenMazePosition(edge: a.edge.id, s: a.s), to = GardenMazePosition(edge: b.edge.id, s: b.s)
                    return graph.route(from: from, to: to)?.length ?? .infinity
                }
                var tooClose = 0
                for i in samples.indices {
                    for j in samples.indices where j > i {
                        let lane = samples[i].edge.id >= road.pieces.count || samples[j].edge.id >= road.pieces.count
                        let limit = lane ? 130.0 : GardenMazeLayout.roadWidth + 40
                        let d = samples[i].point.distance(to: samples[j].point)
                        if d < limit, along(samples[i], samples[j]) >= 260 { tooClose += 1 }
                    }
                }
                expectEqual(tooClose, 0, "\(name): roads keep apart")
                // Stones: in order along the main road, apart, the first beyond the car's nose, the last before the arch;
                // no two stones (lanes' included) overlap.
                let arcs = road.stoneArcLengths()
                expectEqual(arcs.count, road.stoneCount)
                expectTrue(arcs[0] >= GardenMazeCountRoute.leadIn - 1e-6, "\(name): the first stone after the car's nose")
                for (a, b) in zip(arcs, arcs.dropFirst()) { expectTrue(b - a >= 2 * rad + 12, "\(name): stones apart along the road") }
                expectTrue(arcs.last! <= road.mainLength - 100, "\(name): the last stone before the arch")
                var stones = arcs.map { road.mainPoint(at: $0).point }
                for (fork, lanes) in road.forks.enumerated() { stones += lanes.indices.map { road.laneStone(fork: fork, lane: $0) } }
                for i in stones.indices {
                    for j in stones.indices where j > i {
                        expectTrue(stones[i].distance(to: stones[j]) >= 2 * rad + 12, "\(name): stones \(i)/\(j) apart")
                    }
                }
                // Houses beside the main road, clear of every road, stone and nook, apart, in order, before the arch.
                expectTrue((1...3).contains(road.mailboxes.count), "\(name): one to three friends")
                let stops = road.mailboxes.indices.map(road.mailboxArcLength)
                expectEqual(stops, stops.sorted(), "\(name): in order")
                for (index, s) in stops.enumerated() {
                    expectTrue(s < road.mainLength - 160, "\(name): mailbox \(index) before the arch")
                    let house = road.house(index)
                    for edge in graph.edges {
                        let clearance = edge.points.map { gap(house, $0) }.min() ?? 0
                        expectTrue(clearance >= GardenMazeLayout.roadWidth / 2 + 8, "\(name): house \(index) beside road \(edge.id)")
                    }
                    for stone in stones { expectTrue(gap(house, stone) >= rad + 6, "\(name): house \(index) off the stones") }
                    for other in road.mailboxes.indices where other > index {
                        expectFalse(house.intersects(road.house(other)), "\(name): houses apart")
                    }
                }
                // The green arrow behind the waiting car; everything clear of the header, clock and parent corner; every road
                // (lanes too) leaves 椰子糖's head under the header.
                expectEqual(road.startBadge.distance(to: road.start), GardenMazeLayout.startBadgeGap, accuracy: 1e-6)
                expectClear(road.footprint, name)
                let floor = GardenMazeLayout.headerBottom + GardenMazeLayout.carHeadroom
                expectTrue(graph.edges.allSatisfy { $0.points.allSatisfy { $0.y >= floor } }, "\(name): headroom")
                // Driving the main road blooms 1 … N in order, stops at every fork and delivers every gift before arriving.
                var board = GardenMazeBoard(question: GardenMazeQuestion(round: "drive", submode: .countDelivery,
                                                                       puzzleID: route.id, mirrored: mirrored))
                var events: [GardenMazeEvent] = []
                _ = board.penDown(at: road.start, now: 0)
                var now = 0.0
                for s in stride(from: 8.0, through: road.mainLength + 8, by: 8) {
                    now += 1.0 / 60
                    events += board.penMove(to: road.mainPoint(at: min(s, road.mainLength)).point, now: now)
                }
                let numbers = events.compactMap { event -> Int? in if case .bloomed(let n) = event { return n } else { return nil } }
                expectEqual(numbers, Array(1...road.stoneCount), "\(name): counted in order, once each")
                let arrival = events.firstIndex(of: .walker(.arrived(node: road.pieces.count)))
                let lastGift = events.lastIndex { if case .delivered = $0 { return true } else { return false } }
                expectTrue(arrival != nil && lastGift != nil && lastGift! < arrival!, "\(name): every gift before the arch")
                expectEqual(board.delivered.sorted(), Array(road.mailboxes.indices))
                expectTrue(board.allDelivered && board.isComplete && board.wrongTurns.isEmpty)
                drives += 1
                // Each wrong lane: the car reaches its number once (one soft bump, never a bloom) and can back out.
                for (fork, lanes) in road.forks.enumerated() {
                    for index in lanes.indices {
                        var probe = GardenMazeBoard(question: board.question)
                        var clock = 0.0
                        _ = probe.penDown(at: road.start, now: clock)
                        let junctionArc = road.pieceOffsets[fork + 1]
                        for s in stride(from: 8.0, through: junctionArc, by: 8) {
                            clock += 1.0 / 60
                            _ = probe.penMove(to: road.mainPoint(at: s).point, now: clock)
                        }
                        let lane = road.laneEdge(fork: fork, lane: index)
                        var laneEvents: [GardenMazeEvent] = []
                        for s in stride(from: 0.0, through: lane.length, by: 6) {
                            clock += 1.0 / 60
                            laneEvents += probe.penMove(to: lane.point(at: s), now: clock)
                        }
                        let turns = laneEvents.filter { $0 == .wrongTurn(fork: fork, lane: index) }.count
                        expectEqual(turns, 1, "\(name): lane \(fork).\(index) bumps once")
                        expectEqual(probe.bloomed.count, next[fork] - 1, "\(name): a wrong number never blooms")
                        expectFalse(probe.isComplete)
                        wrongLanes += 1
                    }
                }
            }
        }
        // ★★★ has the richest branching: three-way forks in at least two routes.
        let threeWay = GardenMazePack.countDelivery.filter { $0.level == .l3 && $0.forks.contains { $0.count >= 2 } }
        expectTrue(threeWay.count >= 2, "three-way forks on ★★★")
        expectTrue(GardenMazePack.countDelivery.filter { $0.level != .l3 }.allSatisfy { $0.forks.allSatisfy { $0.count == 1 } },
                   "★ and ★★ forks are two-way")
        print("  garden maze pack: \(GardenMazePack.countDelivery.count) 數住兜風 routes × 2 orientations — ★ 1–5 / 2 forks, ★★ 1–6 or 1–7 / 3 forks, ★★★ 1–8 or 1–10 / 4 forks (\(threeWay.count) with three-way forks); ways ≥ 70° apart, the next number 96u down the right way, short lanes with other numbers, roads apart, stones and houses clear; \(drives) full drives bloom 1…N in order with every gift before the arch; \(wrongLanes) wrong lanes each bump once and never bloom")
    }

    // MARK: Banks and deals

    func testBanksAndDealsByStar() {
        for submode in GardenMazeSubmode.allCases {
            let all = GardenMazePack.ids(submode)
            expectTrue(all.count >= 12, "\(submode): at least twelve routes")
            expectEqual(ActivityLevel.allCases.flatMap { GardenMazePack.ids(submode, $0) }.sorted(), all.sorted(),
                        "\(submode): every route in exactly one bank")
            for level in ActivityLevel.allCases {
                let bank = GardenMazePack.ids(submode, level)
                for id in bank { expectEqual(GardenMazePack.level(submode, id), level) }
                // The ticket's stars pick the bank, every time.
                for index in 0..<40 {
                    let question = GardenMazeGenerator.make(seed: "bank-\(index)", submode: submode, level: level)
                    expectTrue(bank.contains(question.puzzleID), "\(submode) \(level.code): from its bank")
                    expectEqual(question.level, level)
                    expectEqual(question.kind, submode.kind)
                }
            }
            // Each card's reference round is its first ★ route as written.
            let reference = GardenMazeGenerator.reference(submode)
            expectEqual(reference.puzzleID, GardenMazePack.ids(submode, .l1)[0])
            expectFalse(reference.mirrored)
            expectEqual(GardenMazeGenerator.allQuestions(submode).count, 2 * all.count)
        }
        // Same seed, card, star and history: the same round; item ids v2.
        let a = GardenMazeGenerator.make(seed: "same", submode: .fixRoad, level: .l2)
        let b = GardenMazeGenerator.make(seed: "same", submode: .fixRoad, level: .l2)
        expectEqual(a, b)
        expectEqual(a.itemID, "gardenMaze.v2.fix.\(a.puzzleID).\(a.mirrored ? "m" : "n")")
        expectEqual(GardenMazeGenerator.reference(.carWalk).itemID, "gardenMaze.v2.walk.w01.n")
        expectEqual(GardenMazeGenerator.reference(.countDelivery).itemID, "gardenMaze.v2.count.c01.n")
        // A re-deal of the avoided item rerolls.
        let avoided = GardenMazeGenerator.make(seed: "avoid", submode: .countDelivery, level: .l1)
        let reroll = GardenMazeGenerator.make(seed: "avoid", submode: .countDelivery, level: .l1, avoidingItem: avoided.itemID)
        expectTrue(reroll.itemID != avoided.itemID)
        print("  garden maze pack: each card has ≥ 12 routes in ★ / ★★ / ★★★ banks (car walk \(GardenMazePack.walk.count), fix road \(GardenMazePack.fixRoad.count), count \(GardenMazePack.countDelivery.count)); the ticket's stars pick the bank; deals are deterministic; the avoided item rerolls; item ids gardenMaze.v2.<walk|fix|count>.<id>.<n|m>")
    }
}
