import Foundation
import VisaCore

/// 椰子糖車車迷宮 packs (ADR 0027), every puzzle as written and mirrored: 車車搵路 mazes are trees with one way through,
/// 3–5 right-angle turns, one or two dead ends at most two cells deep, floors ≥ 100u and hedges ≥ 20u; 補條馬路 maps have
/// exactly one tile that completes a road from the start to a place, and the other two complete none; 數住兜風＋派禮物
/// roads count 1…5 or 1…10 in order and deliver every gift before the arch; everything stays clear of the header, the
/// clock, the parent corner and the stage's edges; recent-3 selection and deterministic deals.
final class GardenMazePackTests {
    private static let orientations = [false, true]

    /// `rects` all inside the play area, clear of the parent corner and the clock.
    private func expectClear(_ rects: [LineMatchRect], _ name: String) {
        for rect in rects {
            expectTrue(GardenMazeLayout.isClear(rect), "\(name): \(rect) is clear of the header, clock, parent corner and edges")
            expectTrue(rect.y >= GardenMazeLayout.headerBottom + 4, "\(name): under the header")
        }
    }

    // MARK: 車車搵路

    func testEveryWalkMazeIsATreeWithOneWayThrough() {
        expectTrue(GardenMazePack.walk.count >= 6, "at least six mazes")
        expectEqual(Set(GardenMazePack.walk.map(\.id)).count, GardenMazePack.walk.count, "ids are unique")
        var summary: [String] = []
        for puzzle in GardenMazePack.walk {
            expectTrue(puzzle.frame.floor >= 100, "\(puzzle.id): floor ≥ 100u")
            expectTrue(puzzle.frame.wall >= 20, "\(puzzle.id): hedge ≥ 20u")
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
                // The way through: 3–5 right-angle turns.
                let way = puzzle.chains[0]
                var turns = 0
                for index in way.indices.dropFirst().dropLast() {
                    let a = way[index - 1], b = way[index], c = way[index + 1]
                    if (b.col - a.col, b.row - a.row) != (c.col - b.col, c.row - b.row) { turns += 1 }
                }
                expectTrue((3...5).contains(turns), "\(name): \(turns) turns")
                // One or two short friendly dead ends, each at most two cells deep, branching off an earlier chain.
                let deadEnds = graph.deadEnds
                expectTrue((1...2).contains(deadEnds.count), "\(name): \(deadEnds.count) dead ends")
                expectEqual(deadEnds.count, puzzle.chains.count - 1, "\(name): one dead end per branch")
                for (index, branch) in puzzle.chains.enumerated().dropFirst() {
                    expectTrue((2...3).contains(branch.count), "\(name): dead end \(index) is 1–2 cells deep")
                    expectTrue(puzzle.chains[..<index].contains { $0.contains(branch[0]) }, "\(name): branch \(index) starts on the way")
                }
                // Gates on the outer edge of the frame, at the start and the goal.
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
                expectClear(puzzle.footprint(mirrored: mirrored), name)
                if !mirrored { summary.append("\(puzzle.id) \(turns)t/\(deadEnds.count)d") }
            }
        }
        // The mirror really turns the maze (the start swaps sides) and twice is the original.
        for puzzle in GardenMazePack.walk {
            expectEqual(puzzle.startBadge(mirrored: true).x, 2 * puzzle.frame.mirrorAxis - puzzle.startBadge(mirrored: false).x,
                        accuracy: 1e-9)
            expectEqual(puzzle.frame.mirrored.mirrored, puzzle.frame)
        }
        print("  garden maze pack: \(GardenMazePack.walk.count) 車車搵路 mazes × 2 orientations — trees with one way through (\(summary.joined(separator: ", "))), floors ≥ 100u, hedges ≥ 20u, gates on the edge, hedges between unjoined neighbours, all clear of header / clock / parent corner")
    }

    // MARK: 補條馬路

    func testExactlyOneTileCompletesEachBrokenRoad() {
        expectTrue(GardenMazePack.fixRoad.count >= 5, "at least five broken roads")
        expectEqual(Set(GardenMazePack.fixRoad.map(\.id)).count, GardenMazePack.fixRoad.count)
        var correctSlots: [Int] = []
        for puzzle in GardenMazePack.fixRoad {
            for mirrored in Self.orientations {
                let name = "\(puzzle.id)\(mirrored ? " mirrored" : "")"
                let road = puzzle.oriented(mirrored: mirrored)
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
                // The preview lights what a tile would join: the right one meets the road from the car and the whole road.
                let preview = road.preview(road.tiles[road.correctTile])
                expectTrue(preview.meetsApproach && preview.branches == [road.intactBranch!], "\(name): preview")
                // Roads keep apart away from the slot; props sit clear of the other roads; all clear of the tray.
                let lines = [road.approachLine] + road.branches.indices.map(road.branchLine)
                let centre = road.slot.gardenMazeCentre
                for i in lines.indices {
                    for j in lines.indices where j > i {
                        var gap = Double.infinity
                        for a in lines[i] where a.distance(to: centre) >= 130 {
                            for b in lines[j] where b.distance(to: centre) >= 130 { gap = min(gap, a.distance(to: b)) }
                        }
                        expectTrue(gap >= GardenMazeLayout.roadWidth + 20, "\(name): roads \(i) and \(j) \(Int(gap))u apart")
                    }
                }
                for (index, branch) in road.branches.enumerated() {
                    for (other, line) in lines.enumerated() where other != index + 1 {
                        let gap = line.map { point -> Double in
                            let dx = max(branch.prop.x - point.x, 0, point.x - branch.prop.maxX)
                            let dy = max(branch.prop.y - point.y, 0, point.y - branch.prop.maxY)
                            return (dx * dx + dy * dy).squareRoot()
                        }.min() ?? 0
                        expectTrue(gap >= GardenMazeLayout.roadWidth / 2 + 8, "\(name): \(branch.destination) clear of road \(other)")
                    }
                }
                let map = GardenMazeLayout.fixRoadMap
                for rect in road.footprint {
                    expectTrue(rect.x >= map.x - 0.001 || rect == GardenMazeLayout.badgeRect(road.startBadge), "\(name): in the map")
                    expectFalse(rect.intersects(GardenMazeLayout.tray), "\(name): clear of the tray")
                }
                expectClear(road.footprint, name)
                if !mirrored { correctSlots.append(road.correctTile) }
            }
        }
        // The tray: three chunky cards, 24u apart at least, clear of every keep-out; the right tile is not always in one slot.
        let slots = GardenMazeLayout.traySlots
        expectEqual(slots.count, 3)
        for (a, b) in zip(slots, slots.dropFirst()) { expectTrue(a.gap(to: b) >= 24) }
        expectClear(slots + [GardenMazeLayout.tray], "tray")
        expectTrue(Set(correctSlots).count >= 3, "the right tile moves between tray slots")
        print("  garden maze pack: \(GardenMazePack.fixRoad.count) 補條馬路 maps × 2 orientations — one whole road of three places, exactly one of three distinct tiles completes start → place (the two distractors complete none), preview lights the right road, roads apart, props clear, tray clear")
    }

    // MARK: 數住兜風＋派禮物

    func testCountRoadsCountInOrderAndDeliverBeforeTheArch() {
        expectTrue(GardenMazePack.countDelivery.count >= 4, "at least four flower roads")
        expectEqual(Set(GardenMazePack.countDelivery.map(\.id)).count, GardenMazePack.countDelivery.count)
        var drives = 0
        for puzzle in GardenMazePack.countDelivery {
            for mirrored in Self.orientations {
                let name = "\(puzzle.id)\(mirrored ? " mirrored" : "")"
                let road = puzzle.oriented(mirrored: mirrored)
                let edge = road.road
                expectTrue((2...3).contains(road.mailboxes.count), "\(name): two or three friends")
                // Mailboxes in order along the road, every pull-up well before the arch, houses clear of the road.
                let stops = road.mailboxes.indices.map(road.mailboxArcLength)
                expectEqual(stops, stops.sorted(), "\(name): in order")
                for (index, s) in stops.enumerated() {
                    expectTrue(s < edge.length - 160, "\(name): mailbox \(index) before the arch")
                    let house = road.house(index)
                    let gap = edge.points.map { point -> Double in
                        let dx = max(house.x - point.x, 0, point.x - house.maxX)
                        let dy = max(house.y - point.y, 0, point.y - house.maxY)
                        return (dx * dx + dy * dy).squareRoot()
                    }.min() ?? 0
                    expectTrue(gap >= GardenMazeLayout.roadWidth / 2 + 8, "\(name): house \(index) beside the road (\(Int(gap))u)")
                    for other in road.mailboxes.indices where other > index {
                        expectFalse(house.intersects(road.house(other)), "\(name): houses apart")
                    }
                    expectFalse(house.intersects(road.arch) || house.intersects(GardenMazeLayout.badgeRect(road.startBadge))
                                    || house.intersects(GardenMazeLayout.badgeRect(road.goalBadge)), "\(name): house \(index) clear")
                }
                // The road never comes back near itself (no shortcut that looks like a road).
                for i in stride(from: 0, to: edge.points.count, by: 3) {
                    for j in stride(from: i + 1, to: edge.points.count, by: 3) where edge.cumulative[j] - edge.cumulative[i] >= 260 {
                        expectTrue(edge.points[i].distance(to: edge.points[j]) >= GardenMazeLayout.roadWidth + 40,
                                   "\(name): the road keeps apart from itself")
                    }
                }
                expectClear(road.footprint, name)
                for range in GardenMazeCountRange.allCases {
                    // Stones strictly increasing along the road, evenly spaced, wide enough apart for their size.
                    let stones = road.stoneArcLengths(range)
                    expectEqual(stones.count, range.rawValue)
                    expectTrue(stones[0] >= 80, "\(name) \(range.label): the first stone after the start")
                    for (a, b) in zip(stones, stones.dropFirst()) {
                        expectTrue(b - a >= 2 * GardenMazeCountDeliveryPuzzle.stoneRadius(range) + 12, "\(name) \(range.label): apart")
                    }
                    expectTrue(stones.last! < edge.length - 100, "\(name) \(range.label): the last stone before the arch")
                    // Driving the whole road blooms 1, 2, 3 … in order and delivers every gift before arriving.
                    var board = GardenMazeBoard(question: GardenMazeQuestion(round: "drive", submode: .countDelivery,
                                                                           puzzleID: puzzle.id, mirrored: mirrored, countRange: range))
                    var events: [GardenMazeEvent] = []
                    _ = board.penDown(at: edge.points[0], now: 0)
                    var now = 0.0
                    for s in stride(from: 8.0, through: edge.length + 8, by: 8) {
                        now += 1.0 / 60
                        events += board.penMove(to: edge.point(at: s), now: now)
                    }
                    let numbers = events.compactMap { event -> Int? in if case .bloomed(let n) = event { return n } else { return nil } }
                    expectEqual(numbers, Array(1...range.rawValue), "\(name) \(range.label): counted in order, once each")
                    let arrival = events.firstIndex(of: .walker(.arrived(node: 1)))
                    let lastGift = events.lastIndex { if case .delivered = $0 { return true } else { return false } }
                    expectTrue(arrival != nil && lastGift != nil && lastGift! < arrival!, "\(name): every gift before the arch")
                    expectEqual(board.delivered.sorted(), Array(road.mailboxes.indices))
                    expectTrue(board.allDelivered && board.isComplete)
                    drives += 1
                }
            }
        }
        print("  garden maze pack: \(GardenMazePack.countDelivery.count) 數住兜風＋派禮物 roads × 2 orientations × (1–5, 1–10) — stones strictly increasing and apart, 2–3 houses beside the road in order, the road never doubles back near itself; \(drives) full drives bloom 1…N in order and deliver every gift before the arch")
    }

    // MARK: Selection

    func testRecentThreeNeverRepeatAndDealsAreDeterministic() {
        // The last three puzzles of a sub-mode are skipped; with a short pack the oldest come back first.
        expectEqual(GardenMazePack.candidates(.carWalk, recent: ["w01", "w02", "w03"]), ["w04", "w05", "w06", "w07"])
        expectEqual(GardenMazePack.candidates(.carWalk, recent: ["w07", "w01", "w02", "w03"]), ["w04", "w05", "w06", "w07"],
                    "only the last three count")
        expectEqual(GardenMazePack.candidates(.countDelivery, recent: ["h01", "h02", "h03"]), ["h04"])
        expectEqual(GardenMazePack.candidates(.fixRoad, recent: []), ["f01", "f02", "f03", "f04", "f05"])
        // A sitting of 200 child deals with only 車車搵路 on: never one of its last three mazes, never the last item.
        let walkOnly = GardenMazeSettings(enabledSubmodes: [.carWalk])
        var recent = GardenMazeRecentPuzzles()
        var last: String?
        var seen = Set<String>()
        for index in 0..<200 {
            let question = GardenMazeGenerator.make(seed: "maze-\(index)", settings: walkOnly, recent: recent, avoidingItem: last)
            expectFalse(recent.recent(.carWalk).contains(question.puzzleID), "deal \(index) repeats a recent maze")
            expectTrue(question.itemID != last, "deal \(index) repeats the last item")
            recent.note(question)
            last = question.itemID
            seen.insert(question.itemID)
        }
        expectEqual(recent.recent(.carWalk).count, GardenMazeRecentPuzzles.window)
        expectEqual(seen.count, GardenMazePack.walk.count * 2, "every maze, both ways round, turns up")
        // With all three on (the defaults): each sub-mode never repeats one of its own last three, and all three come up.
        var mixed = GardenMazeRecentPuzzles()
        var lastMixed: String?
        var submodes = Set<GardenMazeSubmode>()
        for index in 0..<300 {
            let question = GardenMazeGenerator.make(seed: "mixed-\(index)", recent: mixed, avoidingItem: lastMixed)
            expectFalse(mixed.recent(question.submode).contains(question.puzzleID), "mixed deal \(index) repeats a recent puzzle")
            expectTrue(question.itemID != lastMixed)
            mixed.note(question)
            lastMixed = question.itemID
            submodes.insert(question.submode)
        }
        expectEqual(submodes, Set(GardenMazeSubmode.allCases))
        // Same seed, settings and history: the same round.
        let a = GardenMazeGenerator.make(seed: "same", settings: walkOnly, recent: recent)
        let b = GardenMazeGenerator.make(seed: "same", settings: walkOnly, recent: recent)
        expectEqual(a, b)
        expectEqual(a.itemID, "gardenMaze.v1.walk.\(a.puzzleID).\(a.mirrored ? "m" : "n")")
        expectEqual(GardenMazeGenerator.reference.itemID, "gardenMaze.v1.walk.w01.n")
        let counting = GardenMazeQuestion(round: "x", submode: .countDelivery, puzzleID: "h02", mirrored: true, countRange: .upTo10)
        expectEqual(counting.itemID, "gardenMaze.v1.count.h02.m.r10")
        expectEqual(GardenMazeGenerator.allQuestions(.fixRoad).count, 10)
        print("  garden maze pack: recent-3 per sub-mode (oldest back first on a short pack), 200 車車搵路 deals never repeat a recent maze or the last item and show all \(seen.count) maze faces; 300 mixed deals never repeat a sub-mode's recent puzzle and reach all three; deals are deterministic; item ids gardenMaze.v1.<walk|fix|count>.<id>.<n|m>[.r10]")
    }
}
