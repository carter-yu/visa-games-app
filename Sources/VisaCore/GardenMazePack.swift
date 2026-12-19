import Foundation

// 椰子糖車車迷宮 packs (ADR 0027): handcrafted for a 4-year-old on a Wacom and a big TV, never generated at run time, each
// checked as written and mirrored by `GardenMazePackTests` (one way through, 3–5 right-angle turns, one or two dead ends at
// most two cells deep, floors ≥ 100u and hedges ≥ 20u, everything clear of the header, the clock and the parent corner).
// The ASCII pictures are for review; the chains are the data.

public enum GardenMazePack {
    // MARK: Frames (both centred on the stage, so a mirror keeps the footprint)

    /// 5 × 3 cells of 150u (floor 120u, hedge 30u): the widest corridors. Gates on rows 1–2 (row 3's right gate would put
    /// the coral arrow in the parent corner, and a mirror swaps the sides).
    public static let bigFrame = GardenMazeGridFrame(columns: 5, rows: 3, pitch: 150, wall: 30,
                                                     origin: LineMatchPoint(x: 265, y: 192))
    /// 6 × 4 cells of 134u (floor 106u, hedge 28u). Gates on rows 1–3.
    public static let wideFrame = GardenMazeGridFrame(columns: 6, rows: 4, pitch: 134, wall: 28,
                                                      origin: LineMatchPoint(x: 238, y: 140))

    // MARK: 車車搵路

    public static let walk: [GardenMazeWalkPuzzle] = [
        // w01, first drive (S = start, G = goal, ### = flowerbed)
        //   +---+---+---+---+---+
        //     S                 |
        //   +---+---+   +---+---+
        //   |###|###|   |###| G
        //   +---+---+   +---+   +
        //   |###|               |
        //   +---+---+---+---+---+
        GardenMazeWalkPuzzle(id: "w01", frame: bigFrame, chains: ["A1 B1 C1 C2 C3 D3 E3 E2", "C1 D1 E1", "C3 B3"],
                             startGate: .left, goalGate: .right, goalProp: .garage),
        // w02, round the flowerbed
        //   +---+---+---+---+---+
        //   |###|###|###|     G
        //   +---+---+---+   +---+
        //     S |   |###|   |   |
        //   +   +   +---+   +   +
        //   |                   |
        //   +---+---+---+---+---+
        GardenMazeWalkPuzzle(id: "w02", frame: bigFrame, chains: ["A2 A3 B3 C3 D3 D2 D1 E1", "D3 E3 E2", "B3 B2"],
                             startGate: .left, goalGate: .right, goalProp: .fishTreat),
        // w03, the S road
        //   +---+---+---+---+---+
        //     S             |###|
        //   +---+   +---+---+---+
        //   |###|   |###|     G
        //   +---+   +---+   +---+
        //   |###|               |
        //   +---+---+---+---+---+
        GardenMazeWalkPuzzle(id: "w03", frame: bigFrame, chains: ["A1 B1 B2 B3 C3 D3 D2 E2", "B1 C1 D1", "D3 E3"],
                             startGate: .left, goalGate: .right, goalProp: .garage),
        // w04, the long snake
        //   +---+---+---+---+---+---+
        //     S                     |
        //   +---+---+---+---+---+   +
        //   |                       |
        //   +   +---+---+---+---+---+
        //   |                     G
        //   +---+   +---+---+   +---+
        //   |###|       |       |###|
        //   +---+---+---+---+---+---+
        GardenMazeWalkPuzzle(id: "w04", frame: wideFrame,
                             chains: ["A1 B1 C1 D1 E1 F1 F2 E2 D2 C2 B2 A2 A3 B3 C3 D3 E3 F3", "B3 B4 C4", "E3 E4 D4"],
                             startGate: .left, goalGate: .right, goalProp: .fishTreat),
        // w05, the big flowerbed
        //   +---+---+---+---+---+---+
        //     S |###|###|###|       |
        //   +   +---+---+---+   +---+
        //   |   |###|###|###|     G
        //   +   +---+---+---+   +---+
        //   |   |       |###|   |###|
        //   +   +   +---+---+   +---+
        //   |                   |###|
        //   +---+---+---+---+---+---+
        GardenMazeWalkPuzzle(id: "w05", frame: wideFrame, chains: ["A1 A2 A3 A4 B4 C4 D4 E4 E3 E2 F2", "B4 B3 C3", "E2 E1 F1"],
                             startGate: .left, goalGate: .right, goalProp: .garage),
        // w06, up and over
        //   +---+---+---+---+---+---+
        //   |###|           |   | G
        //   +---+   +---+   +   +   +
        //   |###|   |###|   |   |   |
        //   +---+   +---+   +   +   +
        //     S     |###|           |
        //   +---+---+---+   +---+---+
        //   |###|###|       |###|###|
        //   +---+---+---+---+---+---+
        GardenMazeWalkPuzzle(id: "w06", frame: wideFrame,
                             chains: ["A3 B3 B2 B1 C1 D1 D2 D3 E3 F3 F2 F1", "D3 D4 C4", "E3 E2 E1"],
                             startGate: .left, goalGate: .right, goalProp: .fishTreat),
        // w07, to the fish treats
        //   +---+---+---+---+---+---+
        //     S         |###|###|###|
        //   +---+---+   +---+---+---+
        //   |###|###|   |###|   | G
        //   +---+---+   +---+   +   +
        //   |           |###|   |   |
        //   +---+---+   +---+   +   +
        //   |###|###|               |
        //   +---+---+---+---+---+---+
        GardenMazeWalkPuzzle(id: "w07", frame: wideFrame,
                             chains: ["A1 B1 C1 C2 C3 C4 D4 E4 F4 F3 F2", "C3 B3 A3", "E4 E3 E2"],
                             startGate: .left, goalGate: .right, goalProp: .garage)
    ]

    // MARK: 補條馬路 (exactly one road whole; the right tile joins the road from the car to it)

    private static func p(_ x: Double, _ y: Double) -> LineMatchPoint { LineMatchPoint(x: x, y: y) }
    private static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> LineMatchRect {
        LineMatchRect(x: x, y: y, width: w, height: h)
    }

    public static let fixRoad: [GardenMazeFixRoadPuzzle] = [
        // f01: the road comes down into the slot; only the middle road (魚仔小食檔) is whole.
        GardenMazeFixRoadPuzzle(
            id: "f01", slot: box(360, 300, 130, 130), entry: .north, approach: [p(130, 212), p(425, 212), p(425, 300)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(360, 365), p(200, 365), p(200, 580)], destination: .carWash,
                                 prop: box(140, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(425, 430), p(425, 580)], destination: .fishStand,
                                 prop: box(365, 600, 120, 96)),
                GardenMazeBranch(exit: .east, corners: [p(490, 365), p(650, 365), p(650, 580)], destination: .parkBench,
                                 prop: box(590, 600, 120, 96), blockedFraction: 0.55)],
            tiles: [GardenMazeTile(.north, .west), GardenMazeTile(.north, .south), GardenMazeTile(.north, .east)],
            correctTile: 1),
        // f02: only the left road (魚仔小食檔) is whole; two tiles never meet the road from the car.
        GardenMazeFixRoadPuzzle(
            id: "f02", slot: box(420, 280, 130, 130), entry: .north, approach: [p(130, 212), p(485, 212), p(485, 280)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(420, 345), p(230, 345), p(230, 580)], destination: .fishStand,
                                 prop: box(170, 600, 120, 96)),
                GardenMazeBranch(exit: .south, corners: [p(485, 410), p(485, 580)], destination: .parkBench,
                                 prop: box(425, 600, 120, 96), blockedFraction: 0.5),
                GardenMazeBranch(exit: .east, corners: [p(550, 345), p(740, 345), p(740, 580)], destination: .carWash,
                                 prop: box(680, 600, 120, 96), blockedFraction: 0.55)],
            tiles: [GardenMazeTile(.west, .east), GardenMazeTile(.south, .east), GardenMazeTile(.north, .west)],
            correctTile: 2),
        // f03: the road comes in from the left; only the top road (花園長凳) is whole.
        GardenMazeFixRoadPuzzle(
            id: "f03", slot: box(380, 330, 130, 130), entry: .west, approach: [p(130, 395), p(380, 395)],
            branches: [
                GardenMazeBranch(exit: .north, corners: [p(445, 330), p(445, 210), p(740, 210)], destination: .parkBench,
                                 prop: box(760, 160, 96, 100)),
                GardenMazeBranch(exit: .east, corners: [p(510, 395), p(700, 395), p(700, 580)], destination: .carWash,
                                 prop: box(640, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(445, 460), p(445, 580)], destination: .fishStand,
                                 prop: box(385, 600, 120, 96), blockedFraction: 0.5)],
            tiles: [GardenMazeTile(.west, .north), GardenMazeTile(.west, .south), GardenMazeTile(.east, .south)],
            correctTile: 0),
        // f04: only the right road (魚仔小食檔) is whole.
        GardenMazeFixRoadPuzzle(
            id: "f04", slot: box(400, 290, 130, 130), entry: .north, approach: [p(140, 212), p(465, 212), p(465, 290)],
            branches: [
                GardenMazeBranch(exit: .west, corners: [p(400, 355), p(220, 355), p(220, 580)], destination: .parkBench,
                                 prop: box(160, 600, 120, 96), blockedFraction: 0.5),
                GardenMazeBranch(exit: .south, corners: [p(465, 420), p(465, 580)], destination: .carWash,
                                 prop: box(405, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .east, corners: [p(530, 355), p(720, 355), p(720, 580)], destination: .fishStand,
                                 prop: box(660, 600, 120, 96))],
            tiles: [GardenMazeTile(.north, .south), GardenMazeTile(.west, .east), GardenMazeTile(.north, .east)],
            correctTile: 2),
        // f05: from the left again; only the bottom road (泡泡洗車屋) is whole.
        GardenMazeFixRoadPuzzle(
            id: "f05", slot: box(360, 300, 130, 130), entry: .west, approach: [p(130, 365), p(360, 365)],
            branches: [
                GardenMazeBranch(exit: .north, corners: [p(425, 300), p(425, 212), p(720, 212)], destination: .fishStand,
                                 prop: box(740, 148, 100, 96), blockedFraction: 0.6),
                GardenMazeBranch(exit: .east, corners: [p(490, 365), p(680, 365), p(680, 580)], destination: .parkBench,
                                 prop: box(620, 600, 120, 96), blockedFraction: 0.55),
                GardenMazeBranch(exit: .south, corners: [p(425, 430), p(425, 580)], destination: .carWash,
                                 prop: box(365, 600, 120, 96))],
            tiles: [GardenMazeTile(.west, .east), GardenMazeTile(.west, .south), GardenMazeTile(.north, .south)],
            correctTile: 1)
    ]

    // MARK: 數住兜風＋派禮物 (S-curve flower roads; the stones are spaced evenly for 1–5 or 1–10)

    public static let countDelivery: [GardenMazeCountDeliveryPuzzle] = [
        GardenMazeCountDeliveryPuzzle(
            id: "h01",
            segments: [[p(150, 220), p(400, 220), p(330, 470), p(560, 470)],
                       [p(560, 470), p(790, 470), p(720, 250), p(930, 250)],
                       [p(930, 250), p(1080, 250), p(1060, 420), p(1150, 420)]],
            mailboxes: [GardenMazeMailbox(fraction: 0.24, offset: 150, friend: .bunny),
                        GardenMazeMailbox(fraction: 0.50, offset: 140, friend: .duckling),
                        GardenMazeMailbox(fraction: 0.80, offset: 150, friend: .squirrel)]),
        GardenMazeCountDeliveryPuzzle(
            id: "h02",
            segments: [[p(160, 240), p(380, 240), p(300, 500), p(520, 500)],
                       [p(520, 500), p(720, 500), p(660, 300), p(840, 300)],
                       [p(840, 300), p(960, 300), p(980, 410), p(1140, 410)]],
            mailboxes: [GardenMazeMailbox(fraction: 0.30, offset: 150, friend: .duckling),
                        GardenMazeMailbox(fraction: 0.70, offset: 150, friend: .bunny)]),
        GardenMazeCountDeliveryPuzzle(
            id: "h03",
            segments: [[p(150, 400), p(300, 400), p(300, 230), p(480, 230)],
                       [p(480, 230), p(680, 230), p(600, 520), p(800, 520)],
                       [p(800, 520), p(960, 520), p(960, 330), p(1140, 330)]],
            mailboxes: [GardenMazeMailbox(fraction: 0.22, offset: 150, friend: .squirrel),
                        GardenMazeMailbox(fraction: 0.55, offset: -150, friend: .bunny),
                        GardenMazeMailbox(fraction: 0.86, offset: 150, friend: .duckling)]),
        GardenMazeCountDeliveryPuzzle(
            id: "h04",
            segments: [[p(150, 210), p(330, 210), p(330, 380), p(480, 380)],
                       [p(480, 380), p(630, 380), p(600, 560), p(760, 560)],
                       [p(760, 560), p(900, 560), p(900, 300), p(1000, 300)],
                       [p(1000, 300), p(1080, 300), p(1100, 400), p(1150, 400)]],
            mailboxes: [GardenMazeMailbox(fraction: 0.18, offset: -150, friend: .bunny),
                        GardenMazeMailbox(fraction: 0.50, offset: 140, friend: .squirrel),
                        GardenMazeMailbox(fraction: 0.75, offset: -140, friend: .duckling)])
    ]

    // MARK: Lookup

    public static func ids(_ submode: GardenMazeSubmode) -> [String] {
        switch submode {
        case .carWalk: return walk.map(\.id)
        case .fixRoad: return fixRoad.map(\.id)
        case .countDelivery: return countDelivery.map(\.id)
        }
    }

    /// The puzzle with `id` (the first of its pack for an unknown id: a deal never fails).
    public static func walkPuzzle(_ id: String) -> GardenMazeWalkPuzzle { walk.first { $0.id == id } ?? walk[0] }
    public static func fixRoadPuzzle(_ id: String) -> GardenMazeFixRoadPuzzle { fixRoad.first { $0.id == id } ?? fixRoad[0] }
    public static func countDeliveryPuzzle(_ id: String) -> GardenMazeCountDeliveryPuzzle {
        countDelivery.first { $0.id == id } ?? countDelivery[0]
    }

    /// The puzzles `submode` may deal now: its pack without the last 3 dealt (the oldest come back first when the pack
    /// would run dry). Never empty.
    public static func candidates(_ submode: GardenMazeSubmode, recent: [String]) -> [String] {
        let all = ids(submode)
        var avoid = Array(recent.suffix(GardenMazeRecentPuzzles.window))
        while !avoid.isEmpty, all.allSatisfy(avoid.contains) { avoid.removeFirst() }
        return all.filter { !avoid.contains($0) }
    }
}

// MARK: - The last puzzles dealt (in memory, like 貓貓天平's recent targets)

public struct GardenMazeRecentPuzzles: Sendable, Equatable {
    /// The last 3 puzzles of each sub-mode are not dealt again.
    public static let window = 3

    public private(set) var bySubmode: [GardenMazeSubmode: [String]] = [:]

    public init() {}

    public func recent(_ submode: GardenMazeSubmode) -> [String] { bySubmode[submode] ?? [] }

    public mutating func note(_ question: GardenMazeQuestion) {
        bySubmode[question.submode] = Array((recent(question.submode) + [question.puzzleID]).suffix(Self.window))
    }
}

// MARK: - Deals

public enum GardenMazeGenerator {
    /// A round: a sub-mode this build can deal from 迷宮設定 (or `submode`, the parent's 試玩 of one sub-mode, when this
    /// build has it), a puzzle that is not one of that sub-mode's last 3, mirrored or not, and the settings snapshot. A
    /// re-deal of the avoided item tries again (at most `QuestionGeneration.maxRerolls` times).
    public static func make(seed: String, settings: GardenMazeSettings = .defaults,
                            recent: GardenMazeRecentPuzzles = GardenMazeRecentPuzzles(), avoidingItem: String? = nil,
                            submode wanted: GardenMazeSubmode? = nil,
                            build: [GardenMazeSubmode] = GardenMazeSubmode.availableInCurrentBuild) -> GardenMazeQuestion {
        var question = deal(seed: seed, salt: 0, settings: settings, recent: recent, wanted: wanted, build: build)
        var salt = 1
        while question.itemID == avoidingItem, salt <= QuestionGeneration.maxRerolls {
            question = deal(seed: seed, salt: salt, settings: settings, recent: recent, wanted: wanted, build: build)
            salt += 1
        }
        return question
    }

    private static func deal(seed: String, salt: Int, settings: GardenMazeSettings, recent: GardenMazeRecentPuzzles,
                             wanted: GardenMazeSubmode?, build: [GardenMazeSubmode]) -> GardenMazeQuestion {
        var rng = QuestionRNG(seed: seed, salt: "gardenMaze.\(salt)")
        let submodes = wanted.map { build.contains($0) ? [$0] : settings.playableSubmodes(in: build) }
            ?? settings.playableSubmodes(in: build)
        let submode = rng.pick(submodes)
        let puzzle = rng.pick(GardenMazePack.candidates(submode, recent: recent.recent(submode)))
        let mirrored = rng.below(2) == 1
        return GardenMazeQuestion(round: seed, submode: submode, puzzleID: puzzle, mirrored: mirrored,
                                  countRange: settings.countRange, englishCounting: settings.englishCounting)
    }

    /// The fixed reference round (performance catalogue slots, the parent card's picture): 車車搵路 w01 as written.
    public static let reference = GardenMazeQuestion(round: "reference", submode: .carWalk, puzzleID: "w01", mirrored: false)

    /// Every round `submode` can deal (both orientations): the pack checks' domain.
    public static func allQuestions(_ submode: GardenMazeSubmode,
                                    range: GardenMazeCountRange = .upTo5) -> [GardenMazeQuestion] {
        GardenMazePack.ids(submode).flatMap { id in
            [false, true].map { GardenMazeQuestion(round: "all", submode: submode, puzzleID: id, mirrored: $0, countRange: range) }
        }
    }
}
