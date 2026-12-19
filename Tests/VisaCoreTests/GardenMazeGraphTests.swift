import Foundation
import VisaCore

/// 椰子糖車車迷宮 (ADR 0027): the corridor graph under every sub-mode. A grid maze becomes a node per open cell and an edge
/// per passage; the nearest centre line switches exactly on a hedge's centre line (the Voronoi rule the walker leans
/// on); routes, positions and curve sampling; the 補條馬路 graph keeps its ids when the tile goes in.
final class GardenMazeGraphTests {
    private func cell(_ code: String) -> GardenMazeCell { GardenMazeCell(code: code)! }

    func testGridBecomesTheCentreLineGraph() {
        let puzzle = GardenMazePack.walkPuzzle("w01")
        let grid = puzzle.grid(mirrored: false)
        let graph = grid.graph
        expectEqual(grid.frame.floor, 120)
        expectEqual(graph.nodes.count, 11, "one node per open cell")
        expectEqual(graph.edges.count, 10, "one edge per passage: a tree")
        expectEqual(graph.nodes[graph.start].point, grid.frame.centre(cell("A1")))
        expectEqual(graph.goals, [grid.cells.firstIndex(of: cell("E2"))!])
        // C1 and C3 have three ways out; E1 and B3 are the two dead ends; A1 → B1 is straight, B1 → C1 too.
        let node: (String) -> Int = { grid.cells.firstIndex(of: self.cell($0))! }
        expectEqual(Set(graph.junctions), [node("C1"), node("C3")])
        expectEqual(Set(graph.deadEnds), [node("E1"), node("B3")])
        expectEqual(graph.nodes[node("B1")].role, .straight)
        expectEqual(graph.nodes[node("E3")].role, .corner)
        for edge in graph.edges {
            expectEqual(edge.length, 150, accuracy: 1e-9)
            expectEqual(edge.judgeHalfWidth, 75, "judged up to the hedge's centre line")
        }
        // Walls: every closed side of an open cell once, never on a passage or a gate; flowerbeds for the rest.
        expectEqual(grid.hedgeCells.sorted(), ["A2", "B2", "D2", "A3"].map(cell).sorted())
        let gateLeft = grid.frame.wallRect(cell("A1"), side: .left)
        let gateRight = grid.frame.wallRect(cell("E2"), side: .right)
        expectFalse(grid.walls.contains(gateLeft) || grid.walls.contains(gateRight), "the gates are open")
        expectTrue(grid.walls.contains(grid.frame.wallRect(cell("E1"), side: .bottom)), "E1 and the goal E2 are walled apart")
        expectFalse(grid.walls.contains(grid.frame.wallRect(cell("C1"), side: .bottom)), "C1 → C2 is a passage")
        expectEqual(Set(grid.walls).count, grid.walls.count, "each wall once")
        // A mirror turns the frame about its own centre line: same footprint, columns reversed, gates swapped.
        let mirrored = puzzle.grid(mirrored: true)
        expectEqual(mirrored.frame.mirrorAxis, 640)
        expectEqual(mirrored.startCell, cell("E1"))
        expectEqual(mirrored.startGate, .right)
        expectEqual(mirrored.goalGate, .left)
        expectEqual(mirrored.graph.nodes.count, graph.nodes.count)
        expectEqual(Set(mirrored.walls.map(\.width)), Set(grid.walls.map(\.width)))
        print("  garden maze graph: a grid maze is one node per open cell and one edge per passage (a tree), junction / dead-end / corner roles from the structure, walls on every closed side once, gates open; the mirror keeps the frame")
    }

    func testNearestCentreLineSwitchesOnTheHedgeCentreLine() {
        // w04 rows 1 and 2 are parallel corridors with a hedge between them on the boundary y = 140 + 134.
        let grid = GardenMazePack.walkPuzzle("w04").grid(mirrored: false)
        let graph = grid.graph
        let boundary = grid.frame.origin.y + grid.frame.pitch
        var checked = 0
        // Clear of the F1 → F2 passage (x 975), the only one between these two rows.
        for x in stride(from: 360.0, through: 880, by: 40) {
            for dy in stride(from: -40.0, through: 40, by: 2) {
                guard dy != 0, let near = graph.nearest(to: LineMatchPoint(x: x, y: boundary + dy)) else { continue }
                let edge = graph.edges[near.edge]
                let edgeY = graph.nodes[edge.from].point.y
                // Above the hedge's centre line the top corridor is nearer, below it the second one.
                expectTrue(dy < 0 ? edgeY < boundary : edgeY > boundary, "x \(x) dy \(dy)")
                checked += 1
            }
        }
        expectTrue(checked > 500)
        print("  garden maze graph: across a hedge the nearest centre line changes exactly at the hedge's centre line (\(checked) points)")
    }

    func testRoutesAndPositionsFollowTheGraph() {
        let grid = GardenMazePack.walkPuzzle("w01").grid(mirrored: false)
        let graph = grid.graph
        let node: (String) -> Int = { grid.cells.firstIndex(of: self.cell($0))! }
        let start = graph.position(of: graph.start)!
        let goal = graph.position(of: node("E2"))!
        let route = graph.route(from: start, to: goal)!
        expectEqual(route.length, 7 * 150, accuracy: 1e-6)
        // The nodes passed on the way (the destination is reached along its own edge).
        expectEqual(route.waypoints.map(\.node).filter { $0 != graph.start }, ["B1", "C1", "C2", "C3", "D3", "E3"].map(node))
        expectEqual(graph.point(at: graph.position(along: route, by: route.length)!), grid.frame.centre(cell("E2")))
        expectEqual(graph.point(at: graph.position(along: route, by: 75)!).x, 340 + 75, accuracy: 1e-9)
        expectEqual(graph.point(at: graph.position(along: route, by: 9_999)!), grid.frame.centre(cell("E2")))
        // A dead end is reached the same way; the start distances are the routes' lengths.
        expectEqual(graph.route(from: start, to: graph.position(of: node("E1"))!)!.length, 4 * 150, accuracy: 1e-6)
        expectEqual(graph.startDistances[node("B3")], 5 * 150, accuracy: 1e-6)
        // Samples along a route are evenly spaced.
        let samples = graph.samples(along: route, spacing: 18)
        expectEqual(samples.count, Int(route.length / 18) + 1)
        for (a, b) in zip(samples, samples.dropFirst()) { expectTrue(a.distance(to: b) <= 18 + 1e-6) }
        print("  garden maze graph: shortest routes pass the right cells, positions along them land on the centre line, start distances match")
    }

    func testCurvesSampleWithinTheSpacingAndMirrorBack() {
        let p0 = LineMatchPoint(x: 150, y: 220), p3 = LineMatchPoint(x: 560, y: 470)
        let curve = GardenMazeCurve.cubic(p0, LineMatchPoint(x: 400, y: 220), LineMatchPoint(x: 330, y: 470), p3)
        expectEqual(curve.first, p0)
        expectEqual(curve.last, p3)
        for (a, b) in zip(curve, curve.dropFirst()) { expectTrue(a.distance(to: b) <= GardenMazeCurve.spacing + 1e-6) }
        let corners = [LineMatchPoint(x: 130, y: 190), LineMatchPoint(x: 425, y: 190), LineMatchPoint(x: 425, y: 300)]
        let rounded = GardenMazeCurve.rounded(corners, radius: 40)
        expectEqual(rounded.first, corners[0])
        expectEqual(rounded.last, corners[2])
        for (a, b) in zip(rounded, rounded.dropFirst()) { expectTrue(a.distance(to: b) <= GardenMazeCurve.spacing + 1e-6) }
        // The rounded corner cuts inside the sharp one, never through it.
        expectTrue(rounded.allSatisfy { $0.x <= 425 + 1e-9 && $0.y >= 190 - 1e-9 })
        let twice = GardenMazeCurve.mirrored(GardenMazeCurve.mirrored(curve, axis: 450), axis: 450)
        expectEqual(twice.count, curve.count)
        expectTrue(zip(twice, curve).allSatisfy { $0.distance(to: $1) < 1e-9 }, "a mirror twice is the original")
        let rect = LineMatchRect(x: 140, y: 600, width: 120, height: 96)
        expectEqual(GardenMazeCurve.mirrored(rect, axis: 450), LineMatchRect(x: 640, y: 600, width: 120, height: 96))
        print("  garden maze graph: Bézier and rounded roads are sampled every ≤ \(Int(GardenMazeCurve.spacing))u end to end; a mirror twice is the original")
    }

    func testFixRoadGraphKeepsItsIdsWhenTheTileGoesIn() {
        for puzzle in GardenMazePack.fixRoad {
            for mirrored in [false, true] {
                let oriented = puzzle.oriented(mirrored: mirrored)
                let empty = oriented.graph()
                let fixed = oriented.graph(tile: oriented.tiles[oriented.correctTile])
                expectEqual(empty.edges.count, 4, "\(puzzle.id): the approach and three branches")
                expectEqual(fixed.edges.count, 5, "\(puzzle.id): and the tile")
                for index in empty.edges.indices { expectEqual(fixed.edges[index], empty.edges[index], "\(puzzle.id) edge \(index)") }
                expectEqual(empty.nodes[1].role, .socket, "\(puzzle.id): the slot is a dead end until fixed")
                expectTrue(fixed.nodes[1].role != .socket, "\(puzzle.id): and part of the road after")
                expectEqual(empty.goals.count, 1, "\(puzzle.id): one whole road")
                expectFalse(empty.startDistances[empty.goals[0]].isFinite, "\(puzzle.id): unreachable while broken")
                expectTrue(fixed.startDistances[fixed.goals[0]].isFinite, "\(puzzle.id): reachable once fixed")
            }
        }
        print("  garden maze graph: 補條馬路's road map keeps node and edge ids when the right tile goes in (the car keeps its place); the slot is a socket until then")
    }
}
