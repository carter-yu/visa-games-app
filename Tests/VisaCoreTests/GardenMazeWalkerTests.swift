import Foundation
import VisaCore

/// 椰子糖車車迷宮 (ADR 0027): the pen-follow walker on the model clock. Grabbing, sliding on, wrong starts; driving the way
/// through; the 60u step and the 150u lead (a 400u jump never teleports); a brute-force scan across every hedge of every
/// maze, as written and mirrored, that never lets the car into the corridor beyond (with the control that the naive
/// nearest-corridor rule would); the junction pause, the backing-up dead-band, dead ends with their soft bump, pen lifts
/// that keep the car where it is, the successor rule and the records. Practice only: nothing here is ever a miss.
final class GardenMazeWalkerTests {
    private func cell(_ code: String) -> GardenMazeCell { GardenMazeCell(code: code)! }

    /// Points equal to within a millionth of a unit.
    private func near(_ p: LineMatchPoint, _ q: LineMatchPoint) -> Bool { p.distance(to: q) < 1e-6 }

    /// Pen points along straight stretches through `corners`, every `step` units (the last corner included).
    private func line(_ corners: [LineMatchPoint], step: Double) -> [LineMatchPoint] {
        guard let first = corners.first else { return [] }
        var points: [LineMatchPoint] = []
        var last = first
        for corner in corners.dropFirst() {
            let span = last.distance(to: corner)
            let steps = max(1, Int((span / step).rounded(.up)))
            for index in 1...steps {
                let t = Double(index) / Double(steps)
                points.append(LineMatchPoint(x: last.x + (corner.x - last.x) * t, y: last.y + (corner.y - last.y) * t))
            }
            last = corner
        }
        return points
    }

    /// One stroke on the model clock: down at `start`, a move to each point (`dt` apart), then up unless `lift` is false.
    @discardableResult
    private func stroke(_ walker: inout GardenMazeWalker, from start: LineMatchPoint, through points: [LineMatchPoint],
                        now: inout Double, lift: Bool = true) -> (down: GardenMazePenDown, moves: [GardenMazeMove]) {
        let down = walker.penDown(at: start, now: now)
        var moves: [GardenMazeMove] = []
        for point in points {
            now += 1.0 / 60
            moves += walker.penMove(to: point, now: now)
        }
        if lift { walker.penUp() }
        return (down, moves)
    }

    private func walker(_ id: String, mirrored: Bool = false) -> (GardenMazeWalker, GardenMazeGrid) {
        let board = GardenMazeBoard(question: GardenMazeQuestion(round: "test", submode: .carWalk, puzzleID: id, mirrored: mirrored))
        return (board.walker, board.walkGrid!)
    }

    /// The car parked on every open cell but the goal (each reached by a fresh stroke from its parent cell), keyed by cell.
    private func parked(_ id: String, mirrored: Bool) -> (walkers: [GardenMazeCell: GardenMazeWalker], grid: GardenMazeGrid) {
        let (start, grid) = walker(id, mirrored: mirrored)
        var walkers = [grid.startCell: start]
        var queue = [grid.startCell]
        var now = 0.0
        while !queue.isEmpty {
            let from = queue.removeFirst()
            for next in grid.cells where grid.isJoined(from, next) && walkers[next] == nil && next != grid.goalCell {
                guard var w = walkers[from] else { continue }
                let a = grid.frame.centre(from), b = grid.frame.centre(next)
                stroke(&w, from: a, through: line([a, b], step: 12) + [b, b], now: &now)
                expectTrue(near(w.carPoint, b), "\(id) parked on \(next.code)")
                walkers[next] = w
                queue.append(next)
            }
        }
        return (walkers, grid)
    }

    // MARK: Taking hold

    func testGrabSlideOnWrongStartAndNotNear() {
        var (w, grid) = walker("w01")
        var now = 100.0
        let car = w.carPoint
        expectTrue(near(car, grid.frame.centre(cell("A1"))))
        expectEqual(w.penDown(at: LineMatchPoint(x: car.x + 20, y: car.y + 12), now: now), .grabbed)
        w.penUp()
        // On the corridor 140u ahead (within the 150u lead): it slides on and holds.
        expectEqual(w.penDown(at: LineMatchPoint(x: car.x + 140, y: car.y), now: now), .slidOn)
        w.penUp()
        // On the goal: start from the car (never a miss). The car waits; dragging back onto the car takes hold.
        let goal = grid.frame.centre(cell("E2"))
        expectEqual(w.penDown(at: goal, now: now), .wrongStart)
        expectEqual(w.wrongStarts, 1)
        expectEqual(w.penMove(to: LineMatchPoint(x: goal.x, y: goal.y + 10), now: now + 0.1), [.away], "the car waits")
        expectTrue(near(w.carPoint, car))
        expectEqual(w.penMove(to: LineMatchPoint(x: car.x + 10, y: car.y), now: now + 0.2), [.moved], "back on the car: it holds")
        expectEqual(w.carPoint.x, car.x + 10, accuracy: 1e-9)
        expectEqual(w.wallBumps, 0, "no stale sub-steps from the goal")
        w.penUp()
        // (The car is now 10u along; the checks below hold from there.)
        // Anywhere else: the car waits; the hint after 2 s of the stroke.
        expectEqual(w.penDown(at: grid.frame.centre(cell("C3")), now: now), .notNear)
        expectFalse(w.showsHint(now: now + 1.9), "not yet")
        expectTrue(w.showsHint(now: now + 2.0))
        // Sliding onto the car takes hold of it, and the car follows from there (no stale sub-steps, no bump).
        now += 2.5
        let moves = w.penMove(to: LineMatchPoint(x: car.x + 30, y: car.y), now: now)
        expectEqual(moves, [.moved])
        expectEqual(w.carPoint.x, car.x + 30, accuracy: 1e-9)
        expectEqual(w.wallBumps, 0)
        expectFalse(w.showsHint(now: now + 5))
        expectTrue(near(w.carPoint, w.graph.point(at: w.position)))
        print("  garden maze walker: grab within 90u, slide on within the 150u lead, the goal says start from the car, elsewhere the car waits (hint at 2 s); sliding onto the car takes hold without a stale bump")
    }

    // MARK: The way through

    func testEveryMazeDrivesThroughAndArrivesOnce() {
        var checked = 0
        for puzzle in GardenMazePack.walk {
            for mirrored in [false, true] {
                var (w, grid) = walker(puzzle.id, mirrored: mirrored)
                var now = 0.0
                let way = puzzle.chains[0].map { mirrored ? puzzle.frame.mirroredCell($0) : $0 }.map(grid.frame.centre)
                let result = stroke(&w, from: way[0], through: line(way, step: 10), now: &now, lift: false)
                expectEqual(result.down, .grabbed)
                expectEqual(result.moves.filter { if case .arrived = $0 { return true } else { return false } }.count, 1,
                            "\(puzzle.id) arrives once")
                expectTrue(w.isComplete && w.finishedAt != nil, puzzle.id)
                expectTrue(near(w.carPoint, grid.frame.centre(grid.goalCell)), puzzle.id)
                expectEqual(w.deadEndEntries, 0, "\(puzzle.id): the way through has no dead end")
                expectEqual(w.distance, Double(puzzle.chains[0].count - 1) * grid.frame.pitch, accuracy: 1e-6)
                expectEqual(w.trail?.length ?? 0, w.distance, accuracy: 1e-6)
                expectEqual(w.wallBumps, 0, puzzle.id)
                // Complete: input closes.
                expectEqual(w.penMove(to: way[0], now: now + 1), [.ignored])
                expectEqual(w.penDown(at: way.last!, now: now + 2), .ignored)
                checked += 1
            }
        }
        print("  garden maze walker: all \(checked) mazes (as written and mirrored) drive start → goal along the centre line, arrive exactly once, no bump, no dead end; input closes after")
    }

    // MARK: 60u per event, 150u lead, 400u jumps

    func testFourHundredUnitJumpMovesSixtyAndNeverTeleports() {
        var (w, grid) = walker("w04")
        var now = 0.0
        let car = w.carPoint
        expectTrue(near(car, grid.frame.centre(cell("A1"))))
        // Row 1 of w04 is one straight corridor: a 400u jump along it moves the car exactly 60u.
        expectEqual(w.penDown(at: car, now: now), .grabbed)
        let far = LineMatchPoint(x: car.x + 400, y: car.y)
        now += 0.02
        let first = w.penMove(to: far, now: now)
        expectEqual(first, [.moved])
        expectEqual(w.distance, GardenMazeWalker.maxStep, accuracy: 1e-9)
        expectEqual(w.carPoint.x, car.x + 60, accuracy: 1e-9)
        // The pen stays 340u ahead: beyond the lead, the car waits (no move, no teleport).
        now += 0.02
        expectEqual(w.penMove(to: far, now: now), [.away])
        expectEqual(w.carPoint.x, car.x + 60, accuracy: 1e-9)
        // Back beside the car, it follows again.
        now += 0.02
        _ = w.penMove(to: LineMatchPoint(x: car.x + 100, y: car.y), now: now)
        now += 0.02
        _ = w.penMove(to: LineMatchPoint(x: car.x + 100, y: car.y), now: now)
        expectEqual(w.carPoint.x, car.x + 100, accuracy: 1e-9)
        // From every parked cell of every maze, a 400u jump in any of eight directions moves the car at most 60u along
        // the graph, and never through a hedge.
        var jumps = 0
        for puzzle in GardenMazePack.walk {
            for mirrored in [false, true] {
                let (walkers, grid) = parked(puzzle.id, mirrored: mirrored)
                for (from, parkedWalker) in walkers {
                    let a = grid.frame.centre(from)
                    for (dx, dy) in [(1.0, 0.0), (-1, 0), (0, 1), (0, -1), (0.7071, 0.7071), (-0.7071, 0.7071),
                                     (0.7071, -0.7071), (-0.7071, -0.7071)] {
                        var w = parkedWalker
                        var clock = 50.0
                        _ = w.penDown(at: a, now: clock)
                        clock += 0.02
                        _ = w.penMove(to: LineMatchPoint(x: a.x + 400 * dx, y: a.y + 400 * dy), now: clock)
                        let moved = w.graph.route(from: parkedWalker.position, to: w.position)?.length ?? .infinity
                        expectTrue(moved <= GardenMazeWalker.maxStep + 1e-6, "\(puzzle.id) \(from.code) moved \(moved)")
                        expectFalse(w.isComplete, "\(puzzle.id) \(from.code): a jump never arrives")
                        jumps += 1
                    }
                }
            }
        }
        print("  garden maze walker: a 400u jump moves the car exactly 60u along its corridor, then it waits beyond the 150u lead and follows again; \(jumps) jumps (8 directions from every parked cell of every maze) never move it more than 60u")
    }

    // MARK: The brute-force hedge scan

    func testBruteForceScanAcrossEveryHedgeNeverTunnels() {
        var pairs = 0
        var bumps = 0
        var flowerbeds = 0
        for puzzle in GardenMazePack.walk {
            for mirrored in [false, true] {
                let (walkers, grid) = parked(puzzle.id, mirrored: mirrored)
                let open = grid.openCells
                let walls = Set(grid.walls)
                var facePairs = 0
                for (from, parkedWalker) in walkers.sorted(by: { $0.key < $1.key }) {
                    for side in GardenMazeSide.allCases {
                        let beyond = grid.frame.neighbour(from, side: side)
                        let block = beyond
                        let pastBlock = grid.frame.neighbour(block, side: side)
                        if grid.frame.contains(block), !open.contains(block), !grid.frame.outside.contains(block),
                           open.contains(pastBlock) {
                            // Across a whole flowerbed block to the corridor beyond: off the road, then out of reach.
                            let a = grid.frame.centre(from), b = grid.frame.centre(pastBlock)
                            let farEdges = Set(parkedWalker.graph.adjacency[grid.cells.firstIndex(of: pastBlock)!])
                            var w = parkedWalker
                            var now = 10.0
                            _ = w.penDown(at: a, now: now)
                            for point in line([a, LineMatchPoint(x: a.x + (b.x - a.x) * 1.1, y: a.y + (b.y - a.y) * 1.1)], step: 2) {
                                now += 1.0 / 120
                                _ = w.penMove(to: point, now: now)
                                expectFalse(farEdges.contains(w.position.edge),
                                            "\(puzzle.id) \(mirrored) \(from.code)→\(pastBlock.code): never across the flowerbed")
                                expectTrue(w.carPoint.distance(to: a) < 1, "\(puzzle.id) \(from.code)→\(pastBlock.code): the car stays put")
                                expectFalse(w.isComplete)
                            }
                            flowerbeds += 1
                            continue
                        }
                        guard open.contains(beyond), !grid.isJoined(from, beyond) else { continue }
                        // The independent view of the same pair: a hedge band is drawn on that boundary.
                        let drawn = walls.contains(grid.frame.wallRect(from, side: side))
                            || walls.contains(grid.frame.wallRect(beyond, side: side.opposite))
                        expectTrue(drawn, "\(puzzle.id) \(from.code)→\(beyond.code): a hedge is drawn there")
                        facePairs += 1
                        let a = grid.frame.centre(from), b = grid.frame.centre(beyond)
                        let target = grid.cells.firstIndex(of: beyond)!
                        let beyondEdges = Set(parkedWalker.graph.adjacency[target])
                        var w = parkedWalker
                        var now = 10.0
                        _ = w.penDown(at: a, now: now)
                        var bumped = false
                        // Every 2u from this cell's centre across the hedge to the far cell's centre and 20% beyond.
                        let end = LineMatchPoint(x: a.x + (b.x - a.x) * 1.2, y: a.y + (b.y - a.y) * 1.2)
                        for point in line([a, end], step: 2) {
                            now += 1.0 / 120
                            let moves = w.penMove(to: point, now: now)
                            if moves.contains(.bumped) { bumped = true }
                            expectFalse(beyondEdges.contains(w.position.edge),
                                        "\(puzzle.id) \(mirrored) \(from.code)→\(beyond.code): never in the far corridor")
                            expectTrue(w.carPoint.distance(to: a) < 1, "\(puzzle.id) \(from.code)→\(beyond.code): the car stays put")
                            expectFalse(w.isComplete, "\(puzzle.id) \(from.code)→\(beyond.code): never through to the goal")
                        }
                        expectTrue(bumped, "\(puzzle.id) \(from.code)→\(beyond.code): the hedge gives a soft bump")
                        // Control: the naive rule (follow the nearest centre line) would have pulled the car beyond.
                        let naive = w.graph.nearest(to: end)!
                        expectTrue(beyondEdges.contains(naive.edge), "\(puzzle.id) \(from.code)→\(beyond.code): the scan does cross")
                        pairs += 1
                        if bumped { bumps += 1 }
                    }
                }
                // Coverage, counted the other way round: every hedge drawn between two corridors, from each side the car
                // can park on (all but the goal), and never a hedge across a passage.
                let expected = grid.cells.filter { $0 != grid.goalCell }.reduce(0) { count, cell in
                    count + GardenMazeSide.allCases.filter { side in
                        let next = grid.frame.neighbour(cell, side: side)
                        return open.contains(next) && (walls.contains(grid.frame.wallRect(cell, side: side))
                            || walls.contains(grid.frame.wallRect(next, side: side.opposite)))
                    }.count
                }
                expectEqual(facePairs, expected, "\(puzzle.id) \(mirrored): every drawn hedge between corridors is scanned")
                expectTrue(facePairs >= 1, "\(puzzle.id) \(mirrored): at least one hedge scanned")
            }
        }
        expectEqual(bumps, pairs, "every hedge between corridors gives a soft bump")
        expectTrue(flowerbeds > 0, "flowerbed blocks are scanned too")
        print("  garden maze walker: brute-force scan — \(pairs) walled neighbour pairs (every drawn hedge between corridors of every maze, as written and mirrored, from each side) and \(flowerbeds) crossings over a whole flowerbed, the pen every 2u: the car never leaves its cell, never reaches the far corridor or the goal; every hedge gives a soft bump; the naive nearest-corridor rule would have crossed every time")
    }

    // MARK: Junctions, backing up, dead ends

    func testJunctionPauseWaitsForAClearChoice() {
        var (w, grid) = walker("w01")
        var now = 0.0
        let a1 = grid.frame.centre(cell("A1")), c1 = grid.frame.centre(cell("C1"))
        stroke(&w, from: a1, through: line([a1, c1], step: 10), now: &now, lift: false)
        expectTrue(near(w.carPoint, c1), "at the junction")
        expectEqual(w.junctionPauses, 0)
        // 20u into the way down: not clear yet, the car waits at the junction.
        now += 0.02
        expectEqual(w.penMove(to: LineMatchPoint(x: c1.x, y: c1.y + 20), now: now), [.junctionPause(node: w.carNode!)])
        expectTrue(near(w.carPoint, c1))
        expectEqual(w.junctionPauses, 1)
        now += 0.02
        _ = w.penMove(to: LineMatchPoint(x: c1.x, y: c1.y + 28), now: now)
        expectEqual(w.junctionPauses, 1, "one stop, counted once")
        expectEqual(w.restingJunction(now: now + 0.5), w.carNode, "the open ways shimmer while it waits")
        expectEqual(Set(w.unexploredEdges(at: w.carNode!)).count, 2, "down and straight on are still to try")
        // 40u in: the choice is clear and the car goes.
        now += 0.02
        expectEqual(w.penMove(to: LineMatchPoint(x: c1.x, y: c1.y + 40), now: now), [.moved])
        expectEqual(w.carPoint.y, c1.y + 40, accuracy: 1e-9)
        expectNil(w.restingJunction(now: now + 5))
        // A corner never stops the car: E3 in one sweep.
        var (v, _) = walker("w01")
        let way = ["A1", "B1", "C1", "C2", "C3", "D3", "E3"].map { grid.frame.centre(cell($0)) }
        stroke(&v, from: way[0], through: line(way, step: 10), now: &now, lift: false)
        expectTrue(near(v.carPoint, way.last!))
        print("  garden maze walker: at a junction the car waits until the pen is 30u into one way (one pause, the open ways shimmer), then goes; corners never stop it")
    }

    func testBackingUpHasADeadBandAndShortensTheTrail() {
        var (w, grid) = walker("w01")
        var now = 0.0
        let a1 = grid.frame.centre(cell("A1")), b1 = grid.frame.centre(cell("B1"))
        stroke(&w, from: a1, through: line([a1, b1], step: 10), now: &now, lift: false)
        expectEqual(w.trail?.length ?? 0, 150, accuracy: 1e-9)
        now += 0.02
        expectEqual(w.penMove(to: LineMatchPoint(x: b1.x - 10, y: b1.y), now: now), [.held], "10u back: hand shake, no move")
        expectTrue(near(w.carPoint, b1))
        now += 0.02
        expectEqual(w.penMove(to: LineMatchPoint(x: b1.x - 30, y: b1.y), now: now), [.moved], "30u back: it backs up")
        expectEqual(w.carPoint.x, b1.x - 30, accuracy: 1e-9)
        expectEqual(w.backtrackDistance, 30, accuracy: 1e-9)
        // The ribbon is pulled back in.
        expectEqual(w.trail?.length ?? 0, 120, accuracy: 1e-9)
        print("  garden maze walker: backing up needs the pen 24u behind (no jitter); the trail always runs start → car, so it shortens")
    }

    func testDeadEndsAreFoundOnceAndOnlyBumpSoftly() {
        var (w, grid) = walker("w01")
        var now = 0.0
        let way = ["A1", "B1", "C1", "D1", "E1"].map { grid.frame.centre(cell($0)) }
        let result = stroke(&w, from: way[0], through: line(way, step: 10), now: &now, lift: false)
        let e1 = grid.cells.firstIndex(of: cell("E1"))!
        expectTrue(result.moves.contains(.deadEnd(node: e1, firstTime: true)))
        expectEqual(w.deadEndsFound, [e1])
        expectEqual(w.deadEndEntries, 1)
        // The idle hint's way on leads back out of the dead end (E1 → D1 → C1, then down to the goal), never deeper in.
        let wayOut = w.wayToGoal!
        expectEqual(wayOut.length, 7 * 150, accuracy: 1e-6)
        expectEqual(wayOut.waypoints.map(\.node).prefix(2), [grid.cells.firstIndex(of: cell("D1"))!,
                                                            grid.cells.firstIndex(of: cell("C1"))!])
        var fresh = walker("w01").0
        expectEqual(fresh.wayToGoal!.length, 7 * 150, accuracy: 1e-6)
        expectTrue(fresh.wayToGoal!.waypoints.allSatisfy { fresh.graph.nodes[$0.node].role != .deadEnd },
                   "the way from the start never enters a dead end")
        fresh.cancelStroke()
        // Pushing into the hedge between the dead end and the goal: a soft bump, the car stays, nothing resets.
        let e2 = grid.frame.centre(cell("E2"))
        let parkedAt = w.position
        var bumped = false
        for point in line([way.last!, e2], step: 4) {
            now += 1.0 / 60
            if w.penMove(to: point, now: now).contains(.bumped) { bumped = true }
        }
        expectTrue(bumped)
        expectEqual(w.position, parkedAt, "the car never resets to the start")
        expectFalse(w.isComplete)
        expectEqual(w.wallBumps, 1, "one bump per 0.6 s, however many pen events")
        let squash = w.bumpAmount(now: w.lastBumpAt! + GardenMazeWalker.bumpSeconds / 2)
        // 6% at the middle of the rebound.
        expectEqual(squash, GardenMazeWalker.bumpSquash, accuracy: 1e-9)
        expectEqual(w.bumpAmount(now: w.lastBumpAt! + GardenMazeWalker.bumpSeconds + 0.01), 0)
        // Out past the outer hedge: just off the road (waiting), not a bump.
        w.penUp()
        expectEqual(w.penDown(at: way.last!, now: now), .grabbed)
        now += 0.02
        let outside = w.penMove(to: LineMatchPoint(x: way.last!.x + 140, y: way.last!.y), now: now)
        expectTrue(outside.contains(.away) && !outside.contains(.bumped))
        expectEqual(w.position, parkedAt)
        // Back out and in again: the second visit is not "first time".
        stroke(&w, from: way.last!, through: line([way.last!, way[3]], step: 10), now: &now)
        let again = stroke(&w, from: way[3], through: line([way[3], way[4]], step: 10), now: &now)
        expectTrue(again.moves.contains(.deadEnd(node: e1, firstTime: false)))
        expectEqual(w.deadEndEntries, 2)
        expectEqual(w.deadEndsFound, [e1])
        print("  garden maze walker: a dead end is found once (the next visit is counted, not first), the hedge beside it only squashes the car 6% for 0.3 s (one bump per 0.6 s), nothing resets")
    }

    // MARK: Pen lifts

    func testPenLiftKeepsTheCarAndAStrokeResumes() {
        var (w, grid) = walker("w01")
        var now = 0.0
        let a1 = grid.frame.centre(cell("A1")), c1 = grid.frame.centre(cell("C1")), c3 = grid.frame.centre(cell("C3"))
        stroke(&w, from: a1, through: line([a1, LineMatchPoint(x: c1.x - 40, y: c1.y)], step: 10), now: &now)
        let parkedAt = w.position
        expectEqual(w.lifts, 1, "a lift after moving is counted")
        expectEqual(w.strokes, 1)
        // Lifting never moves the car; a pen-down beside it or a little way back along the corridor takes hold again.
        expectEqual(w.position, parkedAt)
        expectEqual(w.penDown(at: LineMatchPoint(x: c1.x - 20, y: c1.y + 30), now: now), .grabbed)
        w.cancelStroke()
        expectEqual(w.lifts, 1, "a cancelled stroke is not a lift")
        expectEqual(w.penDown(at: LineMatchPoint(x: c1.x - 160, y: c1.y), now: now), .slidOn)
        w.penUp()
        expectEqual(w.position, parkedAt)
        // And the drive simply goes on to C3.
        let car = w.carPoint
        stroke(&w, from: car, through: line([car, c1, c3], step: 10), now: &now, lift: false)
        expectTrue(near(w.carPoint, c3))
        expectEqual(w.trail?.length ?? 0, 4 * 150, accuracy: 1e-9)
        print("  garden maze walker: lifting the pen never moves or resets the car; a new stroke beside it or along the way it came takes hold and goes on")
    }

    // MARK: Successors and records

    func testSuccessorRuleAndRecords() {
        var (w, grid) = walker("w01")
        var now = 0.0
        let older = w
        let a1 = grid.frame.centre(cell("A1")), b1 = grid.frame.centre(cell("B1"))
        stroke(&w, from: a1, through: line([a1, b1], step: 10), now: &now, lift: false)
        expectTrue(w.isSuccessor(of: older))
        expectFalse(older.isSuccessor(of: w), "an older copy is never taken")
        expectTrue(w.isSuccessor(of: w))
        let other = GardenMazeBoard(question: GardenMazeQuestion(round: "other", submode: .carWalk, puzzleID: "w01", mirrored: false))
        expectFalse(other.walker.isSuccessor(of: older), "another round's walker never is")
        // Backing up is allowed: still a successor.
        let forward = w
        now += 0.02
        _ = w.penMove(to: LineMatchPoint(x: b1.x - 40, y: b1.y), now: now)
        expectTrue(w.isSuccessor(of: forward))
        // Records after a whole drive.
        var (v, _) = walker("w01")
        let way = ["A1", "B1", "C1", "D1", "E1", "D1", "C1", "C2", "C3", "D3", "E3", "E2"].map { grid.frame.centre(cell($0)) }
        stroke(&v, from: way[0], through: line(way, step: 10), now: &now, lift: false)
        let fields = v.resultFields
        expectEqual(fields["arrived"], .bool(true))
        expectEqual(fields["dead_ends_entered"], .int(1))
        expectEqual(fields["dead_ends_found"], .int(1))
        expectEqual(fields["dead_ends_total"], .int(2))
        expectEqual(fields["wall_bumps"], .int(0))
        expectEqual(fields["distance_u"], .int(11 * 150))
        expectEqual(fields["backtrack_u"], .int(2 * 150))
        expectTrue(fields["duration_ms"]?.intValue ?? 0 > 0)
        print("  garden maze walker: only a board that grew from the model's (same round, counters never down; backing up allowed) is a successor; records: distance, backtrack, dead ends found / entered / total, bumps, lifts, duration")
    }

    // MARK: Open roads

    func testCountRoadNeverShortcutsAcrossTheLawn() {
        var jumps = 0
        for route in GardenMazePack.countDelivery {
            for mirrored in [false, true] {
                let board = GardenMazeBoard(question: GardenMazeQuestion(round: "road", submode: .countDelivery,
                                                                       puzzleID: route.id, mirrored: mirrored))
                let road = board.countRoute!
                let length = road.mainLength
                for startS in stride(from: 60.0, to: length - 400, by: 160) {
                    // Just past a fork the car waits at the junction until the pen is clearly into a way (stop and choose).
                    if road.pieceOffsets.dropFirst().contains(where: { startS >= $0 - 10 && startS < $0 + 2 * GardenMazeWalker.junctionCommit }) {
                        continue
                    }
                    var w = board.walker
                    var now = 0.0
                    let path = stride(from: 0.0, through: startS, by: 8).map { road.mainPoint(at: $0).point }
                    stroke(&w, from: path[0], through: path, now: &now, lift: false)
                    guard let s0 = road.mainArc(of: w.position) else { continue }
                    expectEqual(s0, startS, accuracy: 8.01)
                    // The main-road point at least 300u on that is nearest in a straight line: a shortcut across the lawn.
                    let car = w.carPoint
                    var best: (arc: Double, gap: Double)?
                    for arc in stride(from: s0 + 300, through: length - 30, by: 10) {
                        let gap: Double = road.mainPoint(at: arc).point.distance(to: car)
                        let ratio: Double = gap / (arc - s0)
                        if let current = best, current.gap / (current.arc - s0) <= ratio { continue }
                        best = (arc, gap)
                    }
                    guard let shortcut = best, shortcut.gap < 0.8 * (shortcut.arc - s0) else { continue }
                    let target = road.mainPoint(at: shortcut.arc).point
                    for _ in 0..<30 {
                        now += 1.0 / 60
                        _ = w.penMove(to: target, now: now)
                    }
                    let moved = (road.mainArc(of: w.position) ?? s0) - s0
                    expectTrue(moved <= GardenMazeWalker.maxStep + 1e-6,
                               "\(route.id) \(mirrored) from \(Int(s0)): the car waits instead of crossing the lawn")
                    expectFalse(w.isComplete)
                    jumps += 1
                }
            }
        }
        expectTrue(jumps >= 12, "\(jumps) shortcut jumps")
        print("  garden maze walker: \(jumps) jumps across the lawn onto a later stretch of a forked count road (pen held there): the car moves ≤ 60u and waits, never shortcuts")
    }
}
