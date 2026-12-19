import Foundation
import VisaCore

/// 椰子糖車車迷宮 (ADR 0027): 椰子糖's mood and the gentle hints, pure functions of the walker on the model clock — a wave
/// before the first move, driving, a curious look after a bump or a dead end, waiting, cheering; the dotted trail; the
/// shimmer at a junction; the ghost dots toward the goal after 8 s (never into a dead end); the 20 s re-prompt; the
/// finish drive out to the goal prop, which stands beyond the coral arrow outside the goal gate.
final class GardenMazeCoachTests {
    private func cell(_ code: String) -> GardenMazeCell { GardenMazeCell(code: code)! }

    private func walker(_ id: String, mirrored: Bool = false) -> (GardenMazeWalker, GardenMazeGrid) {
        let board = GardenMazeBoard(question: GardenMazeQuestion(round: "coach", submode: .carWalk, puzzleID: id, mirrored: mirrored))
        return (board.walker, board.walkGrid!)
    }

    /// Drives through `cells` in one stroke (pen every 10u, 1/60 s apart) and leaves the pen down unless `lift`.
    private func drive(_ w: inout GardenMazeWalker, _ grid: GardenMazeGrid, _ cells: [String], now: inout Double,
                       lift: Bool = false) {
        let corners = cells.map { grid.frame.centre(cell($0)) }
        _ = w.penDown(at: corners[0], now: now)
        for (a, b) in zip(corners, corners.dropFirst()) {
            let steps = max(1, Int((a.distance(to: b) / 10).rounded(.up)))
            for step in 1...steps {
                let t = Double(step) / Double(steps)
                now += 1.0 / 60
                _ = w.penMove(to: LineMatchPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), now: now)
            }
        }
        if lift { w.penUp() }
    }

    func testMoodFollowsTheRound() {
        var (w, grid) = walker("w01")
        var now = 1_000.0
        expectEqual(GardenMazeCoach.mood(w, now: now), .waving, "before the first move 椰子糖 waves")
        drive(&w, grid, ["A1", "B1"], now: &now)
        expectEqual(GardenMazeCoach.mood(w, now: now), .driving)
        expectEqual(GardenMazeCoach.mood(w, now: now + GardenMazeCoach.drivingSeconds + 0.01), .waiting, "resting: waiting")
        // A bump into the hedge between E1 and the goal: curious for 1.2 s, then waiting again.
        drive(&w, grid, ["B1", "C1", "D1", "E1"], now: &now)
        expectEqual(GardenMazeCoach.mood(w, now: now), .curious, "the dead end E1: curious")
        let e2 = grid.frame.centre(cell("E2"))
        let e1 = grid.frame.centre(cell("E1"))
        now += 2
        expectEqual(GardenMazeCoach.mood(w, now: now), .waiting)
        for step in 1...20 {
            now += 1.0 / 60
            _ = w.penMove(to: LineMatchPoint(x: e1.x, y: e1.y + (e2.y - e1.y) * Double(step) / 20), now: now)
        }
        expectTrue(w.wallBumps >= 1)
        expectEqual(GardenMazeCoach.mood(w, now: now), .curious, "a bump: curious")
        expectEqual(GardenMazeCoach.mood(w, now: w.lastBumpAt! + GardenMazeCoach.curiousSeconds + 0.01), .waiting)
        // The goal: cheering, whatever happens next.
        w.penUp()
        drive(&w, grid, ["E1", "D1", "C1", "C2", "C3", "D3", "E3", "E2"], now: &now)
        expectTrue(w.isComplete)
        expectEqual(GardenMazeCoach.mood(w, now: now + 60), .cheering)
        // The finish drive: 0 at the arrival, eased to 1 after 0.9 s; at once with Reduce Motion.
        let finished = w.finishedAt!
        expectEqual(GardenMazeCoach.driveOut(w, now: finished, reduceMotion: false), 0)
        let half = GardenMazeCoach.driveOut(w, now: finished + GardenMazeCoach.driveOutSeconds / 2, reduceMotion: false)
        expectTrue(half > 0.5 && half < 1, "eased out (\(half))")
        expectEqual(GardenMazeCoach.driveOut(w, now: finished + GardenMazeCoach.driveOutSeconds, reduceMotion: false), 1)
        expectEqual(GardenMazeCoach.driveOut(w, now: finished, reduceMotion: true), 1)
        expectEqual(GardenMazeCoach.driveOut(walker("w01").0, now: finished, reduceMotion: false), 0, "no drive before the goal")
        expectTrue(GardenMazeCoach.celebrationSeconds > GardenMazeCoach.driveOutSeconds + 1, "the cheer is seen before the stamp")
        print("  garden maze coach: 椰子糖 waves before the first move, drives, waits, looks curious for 1.2 s after a dead end or a bump, cheers at the goal; the finish drive eases out over 0.9 s (at once with Reduce Motion)")
    }

    func testHintsWaitThenPointTheWayOn() {
        var (w, grid) = walker("w01")
        let roundStart = 500.0
        var now = roundStart
        // The ghost dots: nothing for 8 s, then the next 280u of the one way to the goal, starting just ahead of the car.
        expectEqual(GardenMazeCoach.wayAhead(w, roundStart: roundStart, now: roundStart + 7.9), [])
        let ghost = GardenMazeCoach.wayAhead(w, roundStart: roundStart, now: roundStart + 8)
        expectEqual(ghost.count, Int(GardenMazeCoach.wayAheadLength / GardenMazeCoach.wayAheadSpacing))
        let car = w.carPoint
        expectEqual(ghost.first!.distance(to: car), GardenMazeCoach.wayAheadSpacing, accuracy: 1e-6)
        expectTrue(ghost.allSatisfy { abs($0.y - car.y) < 1e-6 && $0.x > car.x }, "along row 1, toward B1 and C1")
        // Driving resets the wait; inside the dead end E1 the dots lead back out (toward D1), never deeper in.
        drive(&w, grid, ["A1", "B1", "C1", "D1", "E1"], now: &now, lift: true)
        expectEqual(GardenMazeCoach.wayAhead(w, roundStart: roundStart, now: now + 7), [], "the wait starts again after a move")
        let out = GardenMazeCoach.wayAhead(w, roundStart: roundStart, now: now + 8)
        let e1 = grid.frame.centre(cell("E1"))
        expectFalse(out.isEmpty)
        expectTrue(out.allSatisfy { $0.x < e1.x - 1e-6 && abs($0.y - e1.y) < 1e-6 }, "back out of the dead end")
        let moved = w.lastMovedAt!
        expectEqual(GardenMazeCoach.idleSeconds(w, roundStart: roundStart, now: moved + 3), 3, accuracy: 1e-9)
        // The re-prompt: 20 s after the later of the last move and the last time it was said.
        expectFalse(GardenMazeCoach.repromptDue(w, roundStart: roundStart, lastSaid: nil, now: moved + 19.9))
        expectTrue(GardenMazeCoach.repromptDue(w, roundStart: roundStart, lastSaid: nil, now: moved + 20))
        expectFalse(GardenMazeCoach.repromptDue(w, roundStart: roundStart, lastSaid: moved + 20, now: moved + 39.9),
                    "once per quiet stretch")
        expectTrue(GardenMazeCoach.repromptDue(w, roundStart: roundStart, lastSaid: moved + 20, now: moved + 40))
        // The trail: start → car, one dot every 18u; backing up pulls it in.
        let trail = GardenMazeCoach.trail(w)
        expectEqual(trail.first!.distance(to: grid.frame.centre(cell("A1"))), 0, accuracy: 1e-9)
        expectEqual(trail.count, Int(4 * 150 / GardenMazeCoach.trailSpacing) + 1)
        // The shimmer: at the junction C1 after the car has rested there 0.4 s, the two ways not driven yet.
        var (v, _) = walker("w01")
        var clock = 0.0
        drive(&v, grid, ["A1", "B1", "C1"], now: &clock)
        expectNil(GardenMazeCoach.shimmer(v, now: clock))  // not while it is still moving
        let shimmer = GardenMazeCoach.shimmer(v, now: clock + GardenMazeWalker.shimmerAfterSeconds)
        expectEqual(shimmer?.node, grid.cells.firstIndex(of: cell("C1")))
        let ways = Set((shimmer?.ways ?? []).map { "\(Int($0.x.rounded())),\(Int($0.y.rounded()))" })
        expectEqual(ways, ["1,0", "0,1"], "straight on (to D1) and down (to C2); never back the way it came")
        // Complete: no hint, no re-prompt.
        var (done, _) = walker("w01")
        drive(&done, grid, ["A1", "B1", "C1", "C2", "C3", "D3", "E3", "E2"], now: &clock)
        expectTrue(done.isComplete)
        expectEqual(GardenMazeCoach.wayAhead(done, roundStart: 0, now: clock + 60), [])
        expectFalse(GardenMazeCoach.repromptDue(done, roundStart: 0, lastSaid: nil, now: clock + 60))
        expectNil(GardenMazeCoach.shimmer(done, now: clock + 60))
        print("  garden maze coach: ghost dots after 8 s still (280u of the one way to the goal, out of a dead end, never in), the re-prompt after 20 s once per quiet stretch, the trail start → car, the junction shimmer on the ways not driven; none of it once arrived")
    }

    func testGoalPropStandsBeyondTheCoralArrow() {
        var faces = 0
        for puzzle in GardenMazePack.walk {
            for mirrored in [false, true] {
                let grid = puzzle.grid(mirrored: mirrored)
                let prop = puzzle.goalPropRect(mirrored: mirrored)
                let badge = puzzle.goalBadge(mirrored: mirrored)
                let goal = grid.frame.centre(grid.goalCell)
                let centre = prop.gardenMazeCentre
                // On the line from the goal cell through the gate and the badge, further out than the badge.
                let across = grid.goalGate == .left || grid.goalGate == .right
                expectEqual(across ? centre.y : centre.x, across ? goal.y : goal.x, accuracy: 1e-9)
                expectEqual(across ? badge.y : badge.x, across ? goal.y : goal.x, accuracy: 1e-9)
                let out = across ? abs(centre.x - goal.x) : abs(centre.y - goal.y)
                let arrow = across ? abs(badge.x - goal.x) : abs(badge.y - goal.y)
                expectTrue(out > arrow + GardenMazeLayout.badgeRadius, "\(puzzle.id) \(mirrored): beyond the arrow")
                // Clear of the arrow, the maze and every keep-out.
                expectFalse(prop.intersects(GardenMazeLayout.badgeRect(badge)), "\(puzzle.id) \(mirrored): clear of the arrow")
                let frame = LineMatchRect(x: grid.frame.origin.x - grid.frame.wall / 2, y: grid.frame.origin.y - grid.frame.wall / 2,
                                          width: grid.frame.width + grid.frame.wall, height: grid.frame.height + grid.frame.wall)
                expectFalse(prop.intersects(frame), "\(puzzle.id) \(mirrored): outside the hedges")
                expectTrue(GardenMazeLayout.isClear(prop), "\(puzzle.id) \(mirrored): clear of the edges and keep-outs")
                expectTrue(puzzle.footprint(mirrored: mirrored).contains(prop), "\(puzzle.id): in the layout checks")
                faces += 1
            }
        }
        print("  garden maze coach: on all \(faces) maze faces the garage / fish treats stand beyond the coral arrow, outside the hedges, clear of every keep-out")
    }
}
