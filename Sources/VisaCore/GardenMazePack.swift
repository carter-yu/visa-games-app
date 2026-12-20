import Foundation

// 椰子糖車車迷宮 route banks (ADR 0027; UAT round 1 grew them to 15 + 12 + 12): handcrafted for a 4-year-old on a Wacom
// and a big TV, never generated at run time, each checked as written and mirrored by `GardenMazePackTests` (car walk:
// one way through, the bank's turns and dead ends, floors ≥ 100u, hedges ≥ 20u; fix road: exactly one completing tile
// and the bank's distractor rule; count: forks whose right way shows the next number, wrong lanes that are short dead
// ends, roads apart; everything clear of the header, the clock and the parent corner). Each bank has ★ / ★★ / ★★★
// routes; the ticket's stars pick the bank. The chains, corners and forks are the data; the session's Python design aid
// rendered and pre-checked them (`yeyetong-maze-uat1-20261220/geom/`).

public enum GardenMazePack {
    // MARK: Frames (both centred on the stage, so a mirror keeps the footprint)

    /// 5 × 3 cells of 150u (floor 120u, hedge 30u): the widest corridors. Gates on rows 1–2 (row 3's right gate would put
    /// the coral arrow in the parent corner, and a mirror swaps the sides).
    public static let bigFrame = GardenMazeGridFrame(columns: 5, rows: 3, pitch: 150, wall: 30,
                                                     origin: LineMatchPoint(x: 265, y: 192))
    /// 6 × 4 cells of 134u (floor 106u, hedge 28u). Gates on rows 1–3.
    public static let wideFrame = GardenMazeGridFrame(columns: 6, rows: 4, pitch: 134, wall: 28,
                                                      origin: LineMatchPoint(x: 238, y: 140))

    private static func p(_ x: Double, _ y: Double) -> LineMatchPoint { LineMatchPoint(x: x, y: y) }
    private static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> LineMatchRect {
        LineMatchRect(x: x, y: y, width: w, height: h)
    }

    // MARK: 車車搵路 (★ 5 × 3, 3–4 turns; ★★ 6 × 4, 3–5 turns, two dead ends; ★★★ 6 × 4, 5–8 turns, up to three dead ends
    // three cells deep; w09 and w12 start and finish on the same side)

    public static let walk: [GardenMazeWalkPuzzle] = [
        GardenMazeWalkPuzzle(id: "w01", level: .l1, frame: bigFrame,
                             chains: ["A1 B1 C1 C2 C3 D3 E3 E2", "C1 D1 E1", "C3 B3"],
                             startGate: .left, goalGate: .right, goalProp: .garage),
        GardenMazeWalkPuzzle(id: "w02", level: .l1, frame: bigFrame,
                             chains: ["A2 A3 B3 C3 D3 D2 D1 E1", "D3 E3 E2", "B3 B2"],
                             startGate: .left, goalGate: .right, goalProp: .fishTreat),
        GardenMazeWalkPuzzle(id: "w03", level: .l1, frame: bigFrame,
                             chains: ["A1 B1 B2 B3 C3 D3 D2 E2", "B1 C1 D1", "D3 E3"],
                             startGate: .left, goalGate: .right, goalProp: .garage),
        GardenMazeWalkPuzzle(id: "w08", level: .l1, frame: bigFrame,
                             chains: ["A2 B2 B3 C3 D3 D2 D1 E1", "B2 B1 C1"],
                             startGate: .left, goalGate: .right, goalProp: .iceCream),
        GardenMazeWalkPuzzle(id: "w09", level: .l1, frame: bigFrame,
                             chains: ["A1 B1 C1 D1 E1 E2 E3 D3 C3 C2 B2 A2", "C3 B3 A3"],
                             startGate: .left, goalGate: .left, goalProp: .picnic),
        GardenMazeWalkPuzzle(id: "w04", level: .l2, frame: wideFrame,
                             chains: ["A1 B1 C1 D1 E1 F1 F2 E2 D2 C2 B2 A2 A3 B3 C3 D3 E3 F3", "B3 B4 C4", "E3 E4 D4"],
                             startGate: .left, goalGate: .right, goalProp: .fishTreat),
        GardenMazeWalkPuzzle(id: "w05", level: .l2, frame: wideFrame,
                             chains: ["A1 A2 A3 A4 B4 C4 D4 E4 E3 E2 F2", "B4 B3 C3", "E2 E1 F1"],
                             startGate: .left, goalGate: .right, goalProp: .garage),
        GardenMazeWalkPuzzle(id: "w06", level: .l2, frame: wideFrame,
                             chains: ["A3 B3 B2 B1 C1 D1 D2 D3 E3 F3 F2 F1", "D3 D4 C4", "E3 E2 E1"],
                             startGate: .left, goalGate: .right, goalProp: .fishTreat),
        GardenMazeWalkPuzzle(id: "w07", level: .l2, frame: wideFrame,
                             chains: ["A1 B1 C1 C2 C3 C4 D4 E4 F4 F3 F2", "C3 B3 A3", "E4 E3 E2"],
                             startGate: .left, goalGate: .right, goalProp: .garage),
        GardenMazeWalkPuzzle(id: "w10", level: .l2, frame: wideFrame,
                             chains: ["A3 B3 C3 C2 C1 D1 E1 E2 F2", "B3 B4 C4", "E2 E3 D3"],
                             startGate: .left, goalGate: .right, goalProp: .picnic),
        GardenMazeWalkPuzzle(id: "w11", level: .l3, frame: wideFrame,
                             chains: ["A1 B1 B2 A2 A3 A4 B4 C4 C3 C2 D2 E2 E3 F3", "C2 C1 D1 E1", "D2 D3 D4", "B4 B3"],
                             startGate: .left, goalGate: .right, goalProp: .iceCream),
        GardenMazeWalkPuzzle(id: "w12", level: .l3, frame: wideFrame,
                             chains: ["A2 B2 B1 C1 D1 E1 F1 F2 F3 E3 E4 D4 C4 C3 B3 A3", "E1 E2 D2", "F3 F4", "C3 C2"],
                             startGate: .left, goalGate: .left, goalProp: .garage),
        GardenMazeWalkPuzzle(id: "w13", level: .l3, frame: wideFrame,
                             chains: ["A3 A2 A1 B1 C1 C2 B2 B3 B4 C4 D4 D3 D2 E2 F2", "D2 D1 E1 F1", "D4 E4 F4 F3", "C2 C3"],
                             startGate: .left, goalGate: .right, goalProp: .fishTreat),
        GardenMazeWalkPuzzle(id: "w14", level: .l3, frame: wideFrame,
                             chains: ["A1 B1 C1 C2 B2 A2 A3 B3 C3 D3 D2 D1 E1 F1 F2 F3", "C3 C4 B4 A4", "D3 D4 E4", "E1 E2 E3"],
                             startGate: .left, goalGate: .right, goalProp: .picnic),
        GardenMazeWalkPuzzle(id: "w15", level: .l3, frame: wideFrame,
                             chains: ["A2 B2 C2 C1 D1 E1 E2 E3 D3 C3 C4 D4 E4 F4 F3", "B2 B1 A1", "E1 F1 F2", "C3 B3 A3 A4"],
                             startGate: .left, goalGate: .right, goalProp: .iceCream)
    ]

    // MARK: 補條馬路 (exactly one road whole; the right tile joins the road from the car to it. ★ neither wrong tile meets
    // the road from the car; ★★ one does; ★★★ both do)

    public static let fixRoad: [GardenMazeFixRoadPuzzle] = [
        GardenMazeFixRoadPuzzle(
            id: "f01", level: .l3, slot: box(360, 300, 130, 130), entry: .north,
            approach: [p(170, 212), p(425, 212), p(425, 300)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(360, 365), p(200, 365), p(200, 580)],
                                 destination: .carWash, prop: box(140, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(425, 430), p(425, 580)],
                                 destination: .fishStand, prop: box(365, 600, 120, 96)),
                GardenMazeBranch(exit: .east, corners: [p(490, 365), p(650, 365), p(650, 580)],
                                 destination: .parkBench, prop: box(590, 600, 120, 96), blockedFraction: 0.55)],
            tiles: [GardenMazeTile(.north, .west), GardenMazeTile(.north, .south), GardenMazeTile(.north, .east)],
            correctTile: 1),
        GardenMazeFixRoadPuzzle(
            id: "f02", level: .l1, slot: box(420, 280, 130, 130), entry: .north,
            approach: [p(170, 212), p(485, 212), p(485, 280)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(420, 345), p(230, 345), p(230, 580)],
                                 destination: .fishStand, prop: box(170, 600, 120, 96)),
                GardenMazeBranch(exit: .south, corners: [p(485, 410), p(485, 580)],
                                 destination: .parkBench, prop: box(425, 600, 120, 96), blockedFraction: 0.5),
                GardenMazeBranch(exit: .east, corners: [p(550, 345), p(740, 345), p(740, 580)],
                                 destination: .carWash, prop: box(680, 600, 120, 96), blockedFraction: 0.55)],
            tiles: [GardenMazeTile(.west, .east), GardenMazeTile(.south, .east), GardenMazeTile(.north, .west)],
            correctTile: 2),
        GardenMazeFixRoadPuzzle(
            id: "f03", level: .l2, slot: box(380, 330, 130, 130), entry: .west,
            approach: [p(170, 395), p(380, 395)],
            branches: [
                GardenMazeBranch(exit: .north, corners: [p(445, 330), p(445, 210), p(740, 210)],
                                 destination: .parkBench, prop: box(760, 160, 96, 100)),
                GardenMazeBranch(exit: .east, corners: [p(510, 395), p(700, 395), p(700, 580)],
                                 destination: .carWash, prop: box(640, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(445, 460), p(445, 580)],
                                 destination: .fishStand, prop: box(385, 600, 120, 96), blockedFraction: 0.5)],
            tiles: [GardenMazeTile(.west, .north), GardenMazeTile(.west, .south), GardenMazeTile(.east, .south)],
            correctTile: 0),
        GardenMazeFixRoadPuzzle(
            id: "f04", level: .l2, slot: box(400, 290, 130, 130), entry: .north,
            approach: [p(170, 212), p(465, 212), p(465, 290)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(400, 355), p(220, 355), p(220, 580)],
                                 destination: .parkBench, prop: box(160, 600, 120, 96), blockedFraction: 0.5),
                GardenMazeBranch(exit: .south, corners: [p(465, 420), p(465, 580)],
                                 destination: .carWash, prop: box(405, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .east, corners: [p(530, 355), p(720, 355), p(720, 580)],
                                 destination: .fishStand, prop: box(660, 600, 120, 96))],
            tiles: [GardenMazeTile(.north, .south), GardenMazeTile(.west, .east), GardenMazeTile(.north, .east)],
            correctTile: 2),
        GardenMazeFixRoadPuzzle(
            id: "f05", level: .l2, slot: box(360, 300, 130, 130), entry: .west,
            approach: [p(170, 365), p(360, 365)],
            branches: [
                GardenMazeBranch(exit: .north, corners: [p(425, 300), p(425, 212), p(720, 212)],
                                 destination: .fishStand, prop: box(740, 148, 100, 96), blockedFraction: 0.6),
                GardenMazeBranch(exit: .east, corners: [p(490, 365), p(680, 365), p(680, 580)],
                                 destination: .parkBench, prop: box(620, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(425, 430), p(425, 580)],
                                 destination: .carWash, prop: box(365, 600, 120, 96))],
            tiles: [GardenMazeTile(.west, .east), GardenMazeTile(.west, .south), GardenMazeTile(.north, .south)],
            correctTile: 1),
        GardenMazeFixRoadPuzzle(
            id: "f06", level: .l1, slot: box(360, 300, 130, 130), entry: .east,
            approach: [p(730, 600), p(640, 600), p(640, 365), p(490, 365)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(360, 365), p(200, 365), p(200, 580)],
                                 destination: .carWash, prop: box(140, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .north, corners: [p(425, 300), p(425, 212), p(720, 212)],
                                 destination: .fishStand, prop: box(740, 160, 96, 100), blockedFraction: 0.6),
                GardenMazeBranch(exit: .south, corners: [p(425, 430), p(425, 580)],
                                 destination: .parkBench, prop: box(365, 600, 120, 96))],
            tiles: [GardenMazeTile(.north, .west), GardenMazeTile(.east, .south), GardenMazeTile(.north, .south)],
            correctTile: 1),
        GardenMazeFixRoadPuzzle(
            id: "f07", level: .l1, slot: box(500, 330, 130, 130), entry: .north,
            approach: [p(170, 212), p(565, 212), p(565, 330)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(500, 395), p(300, 395), p(300, 580)],
                                 destination: .parkBench, prop: box(240, 600, 120, 96)),
                GardenMazeBranch(exit: .south, corners: [p(565, 460), p(565, 580)],
                                 destination: .carWash, prop: box(505, 600, 120, 96), blockedFraction: 0.5),
                GardenMazeBranch(exit: .east, corners: [p(630, 395), p(780, 395), p(780, 580)],
                                 destination: .fishStand, prop: box(720, 600, 120, 96), blockedFraction: 0.55)],
            tiles: [GardenMazeTile(.north, .west), GardenMazeTile(.south, .east), GardenMazeTile(.west, .east)],
            correctTile: 0),
        GardenMazeFixRoadPuzzle(
            id: "f08", level: .l1, slot: box(400, 335, 130, 130), entry: .west,
            approach: [p(170, 230), p(300, 230), p(300, 400), p(400, 400)],
            branches: [
                GardenMazeBranch(exit: .north, corners: [p(465, 335), p(465, 230), p(740, 230)],
                                 destination: .carWash, prop: box(760, 180, 96, 100), blockedFraction: 0.6),
                GardenMazeBranch(exit: .east, corners: [p(530, 400), p(700, 400), p(700, 580)],
                                 destination: .fishStand, prop: box(640, 600, 120, 96)),
                GardenMazeBranch(exit: .south, corners: [p(465, 465), p(465, 580)],
                                 destination: .parkBench, prop: box(405, 600, 120, 96), blockedFraction: 0.5)],
            tiles: [GardenMazeTile(.north, .south), GardenMazeTile(.north, .east), GardenMazeTile(.west, .east)],
            correctTile: 2),
        GardenMazeFixRoadPuzzle(
            id: "f09", level: .l2, slot: box(420, 300, 130, 130), entry: .south,
            approach: [p(170, 600), p(485, 600), p(485, 430)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(420, 365), p(160, 365)],
                                 destination: .fishStand, prop: box(44, 317, 106, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .north, corners: [p(485, 300), p(485, 212), p(740, 212)],
                                 destination: .carWash, prop: box(760, 162, 96, 100)),
                GardenMazeBranch(exit: .east, corners: [p(550, 365), p(720, 365), p(720, 580)],
                                 destination: .parkBench, prop: box(660, 600, 120, 96), blockedFraction: 0.55)],
            tiles: [GardenMazeTile(.south, .east), GardenMazeTile(.north, .south), GardenMazeTile(.west, .east)],
            correctTile: 1),
        GardenMazeFixRoadPuzzle(
            id: "f10", level: .l3, slot: box(420, 300, 130, 130), entry: .east,
            approach: [p(730, 212), p(650, 212), p(650, 365), p(550, 365)],
            branches: [
                GardenMazeBranch(exit: .north, corners: [p(485, 300), p(485, 212), p(250, 212)],
                                 destination: .parkBench, prop: box(130, 164, 100, 96), blockedFraction: 0.6),
                GardenMazeBranch(exit: .west, corners: [p(420, 365), p(230, 365), p(230, 580)],
                                 destination: .carWash, prop: box(170, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(485, 430), p(485, 580)],
                                 destination: .fishStand, prop: box(425, 600, 120, 96))],
            tiles: [GardenMazeTile(.east, .north), GardenMazeTile(.east, .south), GardenMazeTile(.east, .west)],
            correctTile: 1),
        GardenMazeFixRoadPuzzle(
            id: "f11", level: .l3, slot: box(380, 355, 130, 130), entry: .west,
            approach: [p(170, 600), p(300, 600), p(300, 420), p(380, 420)],
            branches: [
                GardenMazeBranch(exit: .north, corners: [p(445, 355), p(445, 212), p(740, 212)],
                                 destination: .parkBench, prop: box(760, 162, 96, 100)),
                GardenMazeBranch(exit: .east, corners: [p(510, 420), p(700, 420), p(700, 580)],
                                 destination: .fishStand, prop: box(640, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(445, 485), p(445, 580)],
                                 destination: .carWash, prop: box(385, 600, 120, 96), blockedFraction: 0.5)],
            tiles: [GardenMazeTile(.west, .south), GardenMazeTile(.west, .east), GardenMazeTile(.west, .north)],
            correctTile: 2),
        GardenMazeFixRoadPuzzle(
            id: "f12", level: .l3, slot: box(480, 360, 130, 130), entry: .north,
            approach: [p(170, 290), p(300, 290), p(300, 212), p(545, 212), p(545, 360)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(480, 425), p(300, 425), p(300, 580)],
                                 destination: .carWash, prop: box(240, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(545, 490), p(545, 580)],
                                 destination: .parkBench, prop: box(485, 600, 120, 96), blockedFraction: 0.5),
                GardenMazeBranch(exit: .east, corners: [p(610, 425), p(780, 425), p(780, 580)],
                                 destination: .fishStand, prop: box(720, 600, 120, 96))],
            tiles: [GardenMazeTile(.north, .east), GardenMazeTile(.north, .west), GardenMazeTile(.north, .south)],
            correctTile: 0)
    ]

    // MARK: 數住兜風 (★ 1–5 with two forks; ★★ 1–6 / 1–7 with three; ★★★ 1–8 / 1–10 with four, one or two of them three
    // ways; c03 and c12 hide a wrong lane straight ahead where the road turns)

    public static let countDelivery: [GardenMazeCountRoute] = [
        GardenMazeCountRoute(
            id: "c01", level: .l1,
            corners: [p(175, 420), p(425, 420), p(495, 350), p(700, 350), p(780, 430), p(900, 430), p(980, 350), p(1090, 350)],
            forks: [1: [(45, 125, 3, .pond)], 4: [(45, 125, 5, .fence)]],
            stonesPerPiece: [1, 2, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.127, offset: 150, friend: .bunny),
                        GardenMazeMailbox(fraction: 0.43, offset: -150, friend: .duckling)]),
        GardenMazeCountRoute(
            id: "c02", level: .l1,
            corners: [p(175, 360), p(400, 360), p(470, 430), p(600, 430), p(680, 430), p(750, 360), p(950, 360), p(1090, 360)],
            forks: [1: [(-45, 125, 4, .flowerbed)], 4: [(45, 125, 2, .mushrooms)]],
            stonesPerPiece: [1, 2, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.12, offset: 150, friend: .squirrel),
                        GardenMazeMailbox(fraction: 0.8, offset: -150, friend: .bunny)]),
        GardenMazeCountRoute(
            id: "c03", level: .l1,
            corners: [p(175, 280), p(400, 280), p(400, 470), p(600, 470), p(690, 470), p(690, 300), p(900, 300), p(1090, 300)],
            forks: [1: [(0, 120, 4, .fence)], 4: [(0, 120, 5, .pond)]],
            stonesPerPiece: [1, 2, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.29, offset: 150, friend: .duckling),
                        GardenMazeMailbox(fraction: 0.41, offset: 150, friend: .squirrel)]),
        GardenMazeCountRoute(
            id: "c04", level: .l1,
            corners: [p(175, 420), p(400, 420), p(470, 490), p(640, 490), p(720, 490), p(860, 490), p(940, 410), p(1000, 350),
                      p(1090, 350)],
            forks: [1: [(-45, 125, 3, .mushrooms)], 4: [(-90, 120, 5, .flowerbed)]],
            stonesPerPiece: [1, 2, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.1, offset: -150, friend: .bunny),
                        GardenMazeMailbox(fraction: 0.42, offset: 150, friend: .duckling)]),
        GardenMazeCountRoute(
            id: "c05", level: .l2,
            corners: [p(175, 300), p(420, 300), p(640, 300), p(980, 300), p(980, 580), p(840, 580), p(520, 580)],
            forks: [1: [(72, 115, 4, .pond)], 2: [(72, 115, 5, .mushrooms)], 5: [(72, 115, 7, .fence)]],
            stonesPerPiece: [1, 1, 3, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.05, offset: 130, friend: .bunny),
                        GardenMazeMailbox(fraction: 0.57, offset: -150, friend: .squirrel)]),
        GardenMazeCountRoute(
            id: "c06", level: .l2,
            corners: [p(175, 450), p(400, 450), p(470, 380), p(700, 380), p(740, 380), p(810, 450), p(1000, 450), p(1070, 380),
                      p(1190, 380)],
            forks: [1: [(45, 125, 4, .mushrooms)], 4: [(-90, 120, 6, .pond)], 6: [(90, 120, 4, .flowerbed)]],
            stonesPerPiece: [1, 2, 2, 1],
            mailboxes: [GardenMazeMailbox(fraction: 0.1, offset: -150, friend: .duckling),
                        GardenMazeMailbox(fraction: 0.725, offset: -150, friend: .squirrel)]),
        GardenMazeCountRoute(
            id: "c07", level: .l2,
            corners: [p(175, 300), p(430, 300), p(980, 300), p(980, 440), p(980, 580), p(700, 580), p(380, 580)],
            forks: [1: [(72, 115, 4, .fence)], 3: [(-90, 120, 7, .pond)], 5: [(72, 115, 4, .mushrooms)]],
            stonesPerPiece: [1, 3, 1, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.051, offset: 130, friend: .bunny),
                        GardenMazeMailbox(fraction: 0.384, offset: 140, friend: .duckling)]),
        GardenMazeCountRoute(
            id: "c08", level: .l2,
            corners: [p(175, 330), p(400, 330), p(630, 560), p(700, 560), p(800, 560), p(960, 400), p(1170, 400)],
            forks: [1: [(-45, 125, 3, .flowerbed)], 3: [(-90, 120, 6, .fence)], 5: [(-45, 120, 2, .pond)]],
            stonesPerPiece: [1, 2, 2, 1],
            mailboxes: [GardenMazeMailbox(fraction: 0.289, offset: 163, friend: .squirrel),
                        GardenMazeMailbox(fraction: 0.761, offset: -163, friend: .bunny)]),
        GardenMazeCountRoute(
            id: "c09", level: .l3,
            corners: [p(175, 280), p(430, 280), p(690, 280), p(980, 280), p(980, 440), p(980, 586), p(620, 586), p(300, 586)],
            forks: [1: [(72, 115, 4, .pond)], 2: [(72, 115, 5, .flowerbed)], 4: [(-75, 120, 7, .fence), (90, 120, 9, .mushrooms)],
                    6: [(72, 115, 10, .pond)]],
            stonesPerPiece: [1, 1, 3, 3, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.048, offset: 140, friend: .duckling),
                        GardenMazeMailbox(fraction: 0.485, offset: -150, friend: .bunny)]),
        GardenMazeCountRoute(
            id: "c10", level: .l3,
            corners: [p(175, 330), p(420, 330), p(720, 330), p(1000, 330), p(1000, 586), p(880, 586), p(560, 586), p(330, 586)],
            forks: [1: [(-72, 115, 3, .mushrooms)], 2: [(-72, 115, 6, .pond)], 5: [(72, 115, 8, .flowerbed)],
                    6: [(72, 115, 4, .fence)]],
            stonesPerPiece: [1, 2, 2, 2, 1],
            mailboxes: [GardenMazeMailbox(fraction: 0.546, offset: -130, friend: .duckling),
                        GardenMazeMailbox(fraction: 0.781, offset: 126, friend: .squirrel)]),
        GardenMazeCountRoute(
            id: "c11", level: .l3,
            corners: [p(175, 300), p(410, 300), p(1000, 300), p(1000, 460), p(1000, 586), p(880, 586), p(595, 586), p(300, 586)],
            forks: [1: [(72, 115, 5, .flowerbed)], 3: [(-90, 120, 8, .pond)], 5: [(72, 115, 4, .mushrooms)],
                    6: [(72, 115, 10, .fence)]],
            stonesPerPiece: [1, 4, 1, 2, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.484, offset: -133, friend: .squirrel),
                        GardenMazeMailbox(fraction: 0.762, offset: 136, friend: .bunny)]),
        GardenMazeCountRoute(
            id: "c12", level: .l3,
            corners: [p(175, 280), p(450, 280), p(980, 280), p(980, 440), p(980, 586), p(640, 586), p(320, 586)],
            forks: [1: [(72, 115, 4, .mushrooms)], 2: [(0, 120, 6, .fence)], 3: [(-75, 120, 8, .pond), (90, 120, 7, .flowerbed)],
                    5: [(72, 115, 3, .mushrooms)]],
            stonesPerPiece: [1, 2, 1, 2, 2],
            mailboxes: [GardenMazeMailbox(fraction: 0.048, offset: 140, friend: .duckling)])
    ]

    // MARK: Lookup

    public static func ids(_ submode: GardenMazeSubmode) -> [String] {
        switch submode {
        case .carWalk: return walk.map(\.id)
        case .fixRoad: return fixRoad.map(\.id)
        case .countDelivery: return countDelivery.map(\.id)
        }
    }

    /// One star's bank of a car game, in pack order.
    public static func ids(_ submode: GardenMazeSubmode, _ level: ActivityLevel) -> [String] {
        switch submode {
        case .carWalk: return walk.filter { $0.level == level }.map(\.id)
        case .fixRoad: return fixRoad.filter { $0.level == level }.map(\.id)
        case .countDelivery: return countDelivery.filter { $0.level == level }.map(\.id)
        }
    }

    /// The bank a route belongs to (★ for an unknown id).
    public static func level(_ submode: GardenMazeSubmode, _ id: String) -> ActivityLevel {
        switch submode {
        case .carWalk: return walk.first { $0.id == id }?.level ?? .l1
        case .fixRoad: return fixRoad.first { $0.id == id }?.level ?? .l1
        case .countDelivery: return countDelivery.first { $0.id == id }?.level ?? .l1
        }
    }

    /// The route with `id` (the first of its pack for an unknown id: a deal never fails).
    public static func walkPuzzle(_ id: String) -> GardenMazeWalkPuzzle { walk.first { $0.id == id } ?? walk[0] }
    public static func fixRoadPuzzle(_ id: String) -> GardenMazeFixRoadPuzzle { fixRoad.first { $0.id == id } ?? fixRoad[0] }
    public static func countRoute(_ id: String) -> GardenMazeCountRoute {
        countDelivery.first { $0.id == id } ?? countDelivery[0]
    }
}

// MARK: - Deals

public enum GardenMazeGenerator {
    /// A round of `submode` at the ticket's `level`: a route of that star's bank not dealt yet in this round of its deck and
    /// never the game's last route, mirrored or not, in a theme not shown yet in this round of themes and never the last
    /// one, with the settings snapshot. A re-deal of the avoided item tries again (at most `QuestionGeneration.maxRerolls`).
    public static func make(seed: String, submode: GardenMazeSubmode, level: ActivityLevel,
                            settings: GardenMazeSettings = .defaults, history: GardenMazeHistory = GardenMazeHistory(),
                            avoidingItem: String? = nil) -> GardenMazeQuestion {
        var question = deal(seed: seed, salt: 0, submode: submode, level: level, settings: settings, history: history)
        var salt = 1
        while question.itemID == avoidingItem, salt <= QuestionGeneration.maxRerolls {
            question = deal(seed: seed, salt: salt, submode: submode, level: level, settings: settings, history: history)
            salt += 1
        }
        return question
    }

    private static func deal(seed: String, salt: Int, submode: GardenMazeSubmode, level: ActivityLevel,
                             settings: GardenMazeSettings, history: GardenMazeHistory) -> GardenMazeQuestion {
        var rng = QuestionRNG(seed: seed, salt: "gardenMaze.\(submode.code).\(salt)")
        let route = rng.pick(history.routeCandidates(submode, level))
        let mirrored = rng.below(2) == 1
        let theme = rng.pick(history.themeCandidates())
        return GardenMazeQuestion(round: seed, submode: submode, puzzleID: route, mirrored: mirrored, theme: theme,
                                  englishCounting: settings.englishCounting)
    }

    /// Each card's fixed reference round (performance catalogue slots, the parent card's picture): its first ★ route as
    /// written, in 繡球草地.
    public static func reference(_ submode: GardenMazeSubmode) -> GardenMazeQuestion {
        GardenMazeQuestion(round: "reference", submode: submode, puzzleID: GardenMazePack.ids(submode, .l1)[0], mirrored: false)
    }

    /// Every round `submode` can deal (both orientations), or one star's: the pack checks' domain.
    public static func allQuestions(_ submode: GardenMazeSubmode, level: ActivityLevel? = nil) -> [GardenMazeQuestion] {
        let ids = level.map { GardenMazePack.ids(submode, $0) } ?? GardenMazePack.ids(submode)
        return ids.flatMap { id in
            [false, true].map { GardenMazeQuestion(round: "all", submode: submode, puzzleID: id, mirrored: $0) }
        }
    }
}
