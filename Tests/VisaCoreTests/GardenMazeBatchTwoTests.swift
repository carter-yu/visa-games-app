import Foundation
import VisaCore

/// 椰子糖車車迷宮 Batch 2 (ADR 0027): the rules the 補條馬路 and 數住兜風＋派禮物 boards lean on — picking a tray tile up,
/// the magnetic snap and the preview; every broken road played through: to the slot, each wrong tile bouncing back, the
/// right one staying, then the drive to the one whole road's place; the counting road's blooms and gifts with their times;
/// the tray glow. Practice only throughout: a wrong tile is never a miss.
final class GardenMazeBatchTwoTests {
    private func drive(_ board: inout GardenMazeBoard, along points: [LineMatchPoint], from clock: Double) -> (events: [GardenMazeEvent], clock: Double) {
        var now = clock
        var events: [GardenMazeEvent] = []
        guard let first = points.first else { return ([], now) }
        _ = board.penDown(at: first, now: now)
        for point in points.dropFirst() {
            now += 1.0 / 60
            events += board.penMove(to: point, now: now)
        }
        board.penUp()
        return (events, now)
    }

    func testTrayPickUpSnapAndPreview() {
        let slots = GardenMazeLayout.traySlots
        for (index, slot) in slots.enumerated() {
            expectEqual(GardenMazeLayout.trayTile(at: slot.gardenMazeCentre), index)
            expectEqual(GardenMazeLayout.trayTile(at: LineMatchPoint(x: slot.x - 20, y: slot.midY)), index, "within the margin")
        }
        // Between two cards (24u apart) the nearer card is picked up; the middle goes to the upper one, never both.
        let gapMiddle = (slots[0].maxY + slots[1].y) / 2
        expectEqual(GardenMazeLayout.trayTile(at: LineMatchPoint(x: slots[0].midX, y: slots[0].maxY + 4)), 0)
        expectEqual(GardenMazeLayout.trayTile(at: LineMatchPoint(x: slots[0].midX, y: slots[1].y - 4)), 1)
        expectTrue(GardenMazeLayout.trayTile(at: LineMatchPoint(x: slots[0].midX, y: gapMiddle)) != nil)
        // Far from the tray, on the road map, or in the parent corner: nothing.
        for far in [LineMatchPoint(x: 400, y: 400), LineMatchPoint(x: slots[0].maxX + 40, y: slots[0].midY),
                    LineMatchPoint(x: 1200, y: 650)] {
            expectNil(GardenMazeLayout.trayTile(at: far))
        }
        // The snap (90u) and the preview (140u), measured from the slot's centre.
        let slot = GardenMazePack.fixRoad[0].slot
        let c = slot.gardenMazeCentre
        expectTrue(GardenMazeLayout.snaps(LineMatchPoint(x: c.x + 90, y: c.y), into: slot))
        expectFalse(GardenMazeLayout.snaps(LineMatchPoint(x: c.x + 90.5, y: c.y), into: slot))
        expectTrue(GardenMazeLayout.previews(LineMatchPoint(x: c.x, y: c.y + 140), over: slot))
        expectFalse(GardenMazeLayout.previews(LineMatchPoint(x: c.x, y: c.y + 141), over: slot))
        // The tray never reaches the parent corner or the road map.
        expectFalse(GardenMazeLayout.tray.intersects(GardenMazeLayout.parentZone))
        expectTrue(GardenMazeLayout.tray.x > GardenMazeLayout.fixRoadMap.maxX)
        print("  garden maze batch 2: a press within 24u of a tray card picks it up (the nearer of two), nothing elsewhere; a tile snaps within 90u of the slot's centre and previews within 140u")
    }

    func testEveryBrokenRoadPlaysThroughWrongTilesThenTheRightOne() {
        var rounds = 0
        for puzzle in GardenMazePack.fixRoad {
            for mirrored in [false, true] {
                let name = "\(puzzle.id)\(mirrored ? " mirrored" : "")"
                var board = GardenMazeBoard(question: GardenMazeQuestion(round: "fix", submode: .fixRoad, puzzleID: puzzle.id,
                                                                       mirrored: mirrored))
                let road = board.fixRoadPuzzle!
                var clock = 100.0
                // To the slot: the broken edge stops the car (a socket dead end) and the tray glows at once.
                var result = drive(&board, along: road.approachLine, from: clock)
                clock = result.clock
                expectTrue(result.events.contains(.walker(.deadEnd(node: 1, firstTime: true))), "\(name): the slot stops the car")
                expectTrue(GardenMazeCoach.trayGlows(board, roundStart: 100, now: clock), "\(name): the tray glows at the slot")
                // Each wrong tile wobbles in the slot and goes back (never placed, never a miss), the tray quiet meanwhile.
                for wrong in road.tiles.indices where wrong != road.correctTile {
                    clock += 2
                    expectEqual(board.placeTile(wrong, now: clock), .wrong(tile: wrong), name)
                    expectEqual(board.wobblingTile(now: clock + 0.5), wrong)
                    expectFalse(GardenMazeCoach.trayGlows(board, roundStart: 100, now: clock + 0.5), "\(name): no glow while it wobbles")
                    expectNil(board.placedTile)
                    expectNil(board.placedAt)
                }
                // The right tile while the last wrong one still wobbles: the slot is the right tile's alone.
                clock += 0.5
                expectEqual(board.wobblingTile(now: clock), road.tiles.indices.last { $0 != road.correctTile }, "\(name): still wobbling")
                let before = board
                let destination = road.branches[road.intactBranch!].destination
                expectEqual(board.placeTile(road.correctTile, now: clock), .fixed(destination), name)
                expectNil(board.wobblingTile(now: clock + 0.1))
                expectEqual(board.placedAt, clock)
                expectTrue(board.isSuccessor(of: before), "\(name): placing grows the board")
                expectFalse(GardenMazeCoach.trayGlows(board, roundStart: 100, now: clock + 60), "\(name): no glow once fixed")
                expectEqual(board.placeTile(road.correctTile, now: clock + 1), .alreadyFixed)
                // Across the tile and down the whole road to the place.
                let grown = road.graph(tile: road.tiles[road.correctTile])
                let points = grown.edges[4].points + grown.edges[1 + road.intactBranch!].points
                result = drive(&board, along: [board.walker.carPoint] + points, from: clock + 1)
                expectTrue(board.isComplete, "\(name): arrived at \(destination)")
                expectEqual(result.events.filter { if case .walker(.arrived) = $0 { return true } else { return false } }.count, 1)
                expectEqual(board.resultFields["tiles_tried"], .int(3))
                expectEqual(board.resultFields["tile_first_try"], .bool(false))
                expectEqual(GardenMazeCopy.arrive(board).key, "gardenMaze.fix.arrive.\(destination.rawValue)")
                rounds += 1
            }
        }
        print("  garden maze batch 2: all \(rounds) broken roads (as written and mirrored): the slot stops the car and the tray glows, two wrong tiles wobble back (never placed, no glow meanwhile), the right one stays (once) and the car drives across it to the one whole road's place")
    }

    func testCountRoadBloomsAndGiftsCarryTheirTimes() {
        // One route of each bank (★ 1–5, ★★ 1–7, ★★★ 1–10), driven along its main road through every fork.
        for id in ["c01", "c05", "c09"] {
            var board = GardenMazeBoard(question: GardenMazeQuestion(round: "count", submode: .countDelivery, puzzleID: id,
                                                                   mirrored: false))
            let road = board.countRoute!
            let points = stride(from: 0.0, through: road.mainLength, by: 8).map { road.mainPoint(at: $0).point }
            let result = drive(&board, along: points, from: 10)
            expectEqual(board.bloomed, Array(1...road.stoneCount), id)
            expectEqual(board.bloomTimes.count, road.stoneCount)
            expectEqual(board.bloomTimes, board.bloomTimes.sorted(), "\(id): blooms in time order")
            expectTrue(board.bloomTimes.allSatisfy { $0 > 10 && $0 <= result.clock })
            expectEqual(board.deliveryTimes.count, board.delivered.count)
            expectEqual(board.deliveryTimes, board.deliveryTimes.sorted())
            expectEqual(board.forksReached, Array(road.forks.indices), "\(id): every fork reached once, in order")
            expectTrue(board.wrongTurns.isEmpty, "\(id): the right way never bumps")
            expectTrue(board.isComplete)
        }
        // A tap on a friend's house delivers within reach of the car, with its time; elsewhere it finds no house.
        var board = GardenMazeBoard(question: GardenMazeQuestion(round: "tap", submode: .countDelivery, puzzleID: "c01",
                                                               mirrored: true))
        let road = board.countRoute!
        for index in road.mailboxes.indices {
            expectEqual(road.mailbox(at: road.house(index).gardenMazeCentre), index)
        }
        expectNil(road.mailbox(at: road.mainPoint(at: road.mainLength / 2).point))  // the road is not a house
        let reach = road.mailboxArcLength(0) - 60
        let points = stride(from: 0.0, through: reach, by: 8).map { road.mainPoint(at: $0).point }
        _ = drive(&board, along: points, from: 0)
        let older = board
        expectTrue(board.tapMailbox(0, now: 99))
        expectEqual(board.deliveryTimes, [99])
        expectTrue(board.isSuccessor(of: older))
        expectFalse(older.isSuccessor(of: board))
        print("  garden maze batch 2: the counting road keeps each bloom's and gift's time (in order, for the pop and the flag) on a ★, a ★★ and a ★★★ route, every fork reached once and no bump on the right way; a tap finds its friend's house and delivers near the car with its time")
    }

    func testEveryRoadLeavesHeadroomUnderTheHeader() {
        // 椰子糖's head (90u above the road) never slips under the header, on any road the car can drive, in any pack and
        // orientation (補條馬路 with its tile in, so the tile and the whole branch count too).
        let floor = GardenMazeLayout.headerBottom + GardenMazeLayout.carHeadroom
        var lowest = Double.infinity
        var graphs: [(String, GardenMazeGraph)] = []
        for mirrored in [false, true] {
            for puzzle in GardenMazePack.walk { graphs.append(("\(puzzle.id) \(mirrored)", puzzle.grid(mirrored: mirrored).graph)) }
            for puzzle in GardenMazePack.fixRoad {
                let road = puzzle.oriented(mirrored: mirrored)
                graphs.append(("\(puzzle.id) \(mirrored)", road.graph(tile: road.tiles[road.correctTile])))
            }
            for puzzle in GardenMazePack.countDelivery { graphs.append(("\(puzzle.id) \(mirrored)", puzzle.oriented(mirrored: mirrored).graph)) }
        }
        for (name, graph) in graphs {
            for edge in graph.edges {
                for point in edge.points {
                    lowest = min(lowest, point.y)
                    expectTrue(point.y >= floor, "\(name): a road at y \(point.y) leaves 椰子糖's head under the header")
                }
            }
        }
        expectEqual(graphs.count, 2 * (GardenMazePack.walk.count + GardenMazePack.fixRoad.count + GardenMazePack.countDelivery.count))
        print("  garden maze batch 2: every drivable road of all \(graphs.count) puzzle faces stays ≥ \(Int(floor)) (header 116 + 90u headroom; highest road at y \(Int(lowest))), so 椰子糖's head is never hidden")
    }

    func testTrayGlowWaitsAndNeverNags() {
        var board = GardenMazeBoard(question: GardenMazeQuestion(round: "glow", submode: .fixRoad, puzzleID: "f03", mirrored: false))
        expectFalse(GardenMazeCoach.trayGlows(board, roundStart: 0, now: GardenMazeCoach.wayAheadAfterSeconds - 0.01))
        expectTrue(GardenMazeCoach.trayGlows(board, roundStart: 0, now: GardenMazeCoach.wayAheadAfterSeconds))
        // A move starts the wait again.
        let road = board.fixRoadPuzzle!
        _ = board.penDown(at: road.start, now: 20)
        _ = board.penMove(to: LineMatchPoint(x: road.start.x + 30, y: road.start.y), now: 20.1)
        board.penUp()
        expectFalse(GardenMazeCoach.trayGlows(board, roundStart: 0, now: 25))
        expectTrue(GardenMazeCoach.trayGlows(board, roundStart: 0, now: 20.1 + GardenMazeCoach.wayAheadAfterSeconds))
        // Never on the other sub-modes.
        for submode in [GardenMazeSubmode.carWalk, .countDelivery] {
            let other = GardenMazeBoard(question: GardenMazeQuestion(round: "glow", submode: submode,
                                                                   puzzleID: GardenMazePack.ids(submode)[0], mirrored: false))
            expectFalse(GardenMazeCoach.trayGlows(other, roundStart: 0, now: 1_000))
        }
        print("  garden maze batch 2: the tray glows after 8 s still (a move restarts the wait), at once at the broken edge, never while a wrong tile wobbles, never once fixed, never on the other car games")
    }
}
