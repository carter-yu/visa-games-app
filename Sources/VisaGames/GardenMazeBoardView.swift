import AppKit
import SwiftUI
import VisaCore

/// 椰子糖車車迷宮 / Coconut Candy's Car Maze (ADR 0027; mockup yeyetong-maze-01-car-walk): the one board of the three car
/// game cards. The round's garden theme (UAT round 1: six, rotated) behind a wide hedge maze: hedges with florets and the
/// #3A2718 ink outline, a cream road, a glowing dotted trail from the green start arrow to 椰子糖's chunky toy car, and the
/// coral arrow with the garage, the fish treats, the ice-cream van or the picnic beyond it. The pen drives the car;
/// `VisaCore.GardenMazeWalker` keeps it on the corridors, so a hedge only ever gives a soft 6% squash and the car never
/// jumps across one. Practice only: nothing is a miss and no minute is lost.
///
/// The shell (backdrop, header, pen, the idle re-prompt and the waiting line) is the same for every car game; each draws
/// its scene in `scene`'s switch: 車車搵路 here, 補條馬路 and 數住兜風 in `GardenMazeRoadScenes`. A press is routed by where
/// it lands: a 補條馬路 tray tile (tap first, drag second, magnetic snap), a friend's house on 數住兜風 (a tap delivers the
/// gift near the car), otherwise the car. A pen or pointer hovering over a tray tile (no press) lights up the roads it
/// would join; it never places anything. Every rule lives in VisaCore (`GardenMazeBoard`, `GardenMazeCoach`): this view
/// runs the board on a local copy per pen event and hands it to the model on pen-up and whenever a line is due. Nothing is
/// drawn or touchable in the parent corner (x ≥ 1060, y ≥ 560). No text input, no menus.
struct GardenMazeBoardView: View {
    let board: GardenMazeBoard
    let ticketStars: Int
    let pendingMinutes: Int
    /// When the lane's round began (the coach's quiet time before the first move).
    let roundStart: Double
    /// Finished (the celebration plays, then the stamp) or input closed: pen events do nothing.
    let locked: Bool
    /// The model clock (seconds since the reference date): the idle re-prompt and the waiting line.
    let now: Double
    /// Stampy / the header line: hear it again (also the board appearing and the 20 s re-prompt).
    let onSpeak: () -> Void
    /// The board after a pen-up, a cancelled stroke, or an event that says something (a start on the goal, a dead end
    /// found, the arrival).
    let onCommit: (GardenMazeBoard) -> Void
    /// The pen has been away from the car for 2 s, on this board.
    let onWait: (GardenMazeBoard) -> Void

    var body: some View {
        CanvasStage {
            GardenMazeBleed(theme: board.question.theme)
        } content: {
            GardenMazeStageContent(view: self)
        }
        .onAppear(perform: onSpeak)
    }
}

// MARK: - Stage content (the shell)

private struct GardenMazeStageContent: View {
    let view: GardenMazeBoardView
    @Environment(\.canvasMetrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var local: GardenMazeBoard?
    @State private var dragSeen = false
    /// When the round's line was last said again here (the 20 s re-prompt counts from it).
    @State private var lastPromptAt: Double?
    /// The stroke whose waiting line was already asked for (once a stroke; the model also cools it down).
    @State private var waitStroke = -1
    /// What the press that started this gesture landed on, where and when (tap first, drag second).
    @State private var press: GardenMazePress?
    @State private var pressPoint: LineMatchPoint?
    @State private var pressedAt = 0.0
    /// 補條馬路: the tile on the pen, and a tapped or dropped tile on its way into the slot.
    @State private var heldTile: GardenMazeHeldTile?
    @State private var tileFlight: GardenMazeTileFlight?
    /// 補條馬路: the tray tile a hovering pen or pointer is over (no press yet).
    @State private var hoverTile: Int?
    @GestureState private var gestureActive = false

    /// The model's board, or this view's copy while it is ahead of it.
    private var board: GardenMazeBoard {
        if let local, local.isSuccessor(of: view.board) { return local }
        return view.board
    }

    /// The round's line again after 20 s without a move, once per quiet stretch; never while the pen is down.
    private var idleDue: Bool {
        guard !view.locked, !dragSeen else { return false }
        return GardenMazeCoach.repromptDue(board.walker, roundStart: view.roundStart, lastSaid: lastPromptAt, now: view.now)
    }

    /// 「椰子糖等緊你」: the pen away from the car for 2 s during a stroke.
    private var waitDue: Bool {
        guard !view.locked, dragSeen, board.walker.strokes != waitStroke else { return false }
        return board.walker.showsHint(now: view.now)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            scene
            touchLayer
            header
        }
        .frame(width: metrics.u(1280), height: metrics.u(720), alignment: .topLeading)
        .onChange(of: view.board.question) { _ in
            local = nil
            dragSeen = false
            lastPromptAt = nil
            waitStroke = -1
            press = nil
            heldTile = nil
            tileFlight = nil
            hoverTile = nil
        }
        .onChange(of: view.locked) { isLocked in
            if isLocked { cancelStroke() }
        }
        .onChange(of: gestureActive) { active in
            // Cancelled by the system (no onEnded): one main-queue turn later, so a real onEnded always runs first.
            guard !active else { return }
            DispatchQueue.main.async {
                if dragSeen || press != nil { cancelStroke() }
            }
        }
        .onChange(of: idleDue) { due in
            guard due else { return }
            lastPromptAt = view.now
            view.onSpeak()
        }
        .onChange(of: waitDue) { due in
            guard due else { return }
            waitStroke = board.walker.strokes
            view.onWait(board)
        }
    }

    // MARK: The car game's scene

    @ViewBuilder
    private var scene: some View {
        switch board.question.submode {
        case .carWalk:
            GardenMazeWalkScene(board: board, roundStart: view.roundStart, tick: view.now, reduceMotion: reduceMotion)
        case .fixRoad:
            GardenMazeFixRoadScene(board: board, roundStart: view.roundStart, tick: view.now, held: heldTile, flight: tileFlight,
                                   hover: hoverTile, reduceMotion: reduceMotion)
        case .countDelivery:
            GardenMazeCountScene(board: board, roundStart: view.roundStart, tick: view.now, reduceMotion: reduceMotion)
        }
    }

    // MARK: Pen (the walker on a local copy; a commit on pen-up and whenever a line is due)

    private func stagePoint(_ point: CGPoint) -> LineMatchPoint {
        let scale = max(metrics.scale, 0.0001)
        return LineMatchPoint(x: Double(point.x / scale), y: Double(point.y / scale))
    }

    private var touchLayer: some View {
        Color.clear
            .frame(width: metrics.u(1280), height: metrics.u(720))
            .contentShape(GardenMazeTouchShape())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .updating($gestureActive) { _, active, _ in active = true }
                    .onChanged { value in dragChanged(value) }
                    .onEnded { value in dragEnded(value) }
            )
            .onContinuousHover(coordinateSpace: .local) { phase in hover(phase) }
            .allowsHitTesting(!view.locked && !board.isComplete)
            .accessibilityElement()
            .accessibilityLabel("\(GardenMazeCopy.familyTitle) \(GardenMazeCopy.title(board.question.submode))")
    }

    /// Where a press lands: a tray tile still in the tray (補條馬路, until the road is fixed), a friend's house whose gift is
    /// still to go (數住兜風), else the car.
    private func pressKind(at point: LineMatchPoint, clock: Double) -> GardenMazePress {
        let board = self.board
        if let road = board.fixRoadPuzzle, board.placedTile == nil, let tile = GardenMazeLayout.trayTile(at: point),
           road.tiles.indices.contains(tile), board.wobblingTile(now: clock) != tile {
            return .tile(tile)
        }
        if let road = board.countRoute, let index = road.mailbox(at: point), !board.delivered.contains(index) {
            return .mailbox(index)
        }
        return .car
    }

    /// 補條馬路: which tray tile a hovering pen or pointer is over (only while the slot is empty and nothing is pressed);
    /// the scene lights up the roads that tile would join. Hover never places a tile.
    private func hover(_ phase: HoverPhase) {
        var tile: Int?
        if case .active(let location) = phase, press == nil, board.fixRoadPuzzle != nil, board.placedTile == nil {
            tile = GardenMazeLayout.trayTile(at: stagePoint(location))
        }
        if hoverTile != tile { hoverTile = tile }
    }

    private func dragChanged(_ value: DragGesture.Value) {
        guard !view.locked else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        let point = stagePoint(value.location), start = stagePoint(value.startLocation)
        if press == nil {
            let kind = pressKind(at: start, clock: clock)
            press = kind
            hoverTile = nil
            pressPoint = start
            pressedAt = clock
            if kind == .car { penDown(at: start, clock: clock) }
        }
        switch press {
        case .car?:
            penMove(to: point, clock: clock)
        case .tile(let index)?:
            // Tap first, drag second: once the press moves more than 12u the tile rides on the pen.
            if heldTile != nil || start.distance(to: point) > GardenMazeLayout.dragThreshold {
                heldTile = GardenMazeHeldTile(tile: index, at: point)
            }
        case .mailbox?, nil:
            break
        }
    }

    /// The car's stroke starts: the pen down on the local copy.
    private func penDown(at point: LineMatchPoint, clock: Double) {
        var next = board
        dragSeen = true
        let down = next.penDown(at: point, now: clock)
        local = next
        switch down {
        case .wrongStart:
            // 「要由椰子糖架車度開始揸呀！」 now; the stroke still takes hold if it slides onto the car.
            view.onCommit(next)
        case .grabbed, .slidOn, .notNear, .ignored:
            break
        }
    }

    private func penMove(to point: LineMatchPoint, clock: Double) {
        guard dragSeen else { return }
        var next = board
        let events = next.penMove(to: point, now: clock)
        local = next
        if events.contains(where: Self.saysSomething) { view.onCommit(next) }
    }

    /// A dead end found for the first time, a stone bloomed, a gift delivered, a fork reached, a wrong lane's number, or the
    /// arrival: the model says its line now, not at pen-up (the counting road's numbers come as the car reaches each stone).
    private static func saysSomething(_ event: GardenMazeEvent) -> Bool {
        switch event {
        case .bloomed, .delivered, .forkReached, .wrongTurn: return true
        case .walker(let move):
            switch move {
            case .deadEnd(_, let firstTime): return firstTime
            case .arrived: return true
            default: return false
            }
        }
    }

    private func dragEnded(_ value: DragGesture.Value) {
        let clock = Date().timeIntervalSinceReferenceDate
        let point = stagePoint(value.location)
        let kind = press
        let held = heldTile
        let tapped = (pressPoint ?? point).distance(to: point) <= GardenMazeLayout.dragThreshold
            && clock - pressedAt < GardenMazeLayout.tapSeconds
        press = nil
        heldTile = nil
        switch kind {
        case .car?:
            guard dragSeen else { return }
            dragSeen = false
            var next = board
            next.penUp()
            local = next
            view.onCommit(next)
        case .tile(let index)?:
            if let held {
                // A drag: the tile snaps in when let go close to the slot, else floats back to its card (no try).
                if let slot = board.fixRoadPuzzle?.slot, GardenMazeLayout.snaps(held.at, into: slot) {
                    place(index, from: held.at, clock: clock)
                }
            } else if tapped {
                // A tap: the tile flies from its card into the slot.
                place(index, from: GardenMazeLayout.traySlots[index].gardenMazeCentre, clock: clock)
            }
        case .mailbox(let index)?:
            if tapped { deliver(index, clock: clock) }
        case nil:
            break
        }
    }

    /// 補條馬路: the tile goes into the slot on the local copy (the right one stays, any other wobbles and floats back; never
    /// a miss) and the board goes to the model, which says 「駁好喇！」 or 「試吓第二塊？」.
    private func place(_ index: Int, from origin: LineMatchPoint, clock: Double) {
        var next = board
        switch next.placeTile(index, now: clock) {
        case .fixed, .wrong:
            local = next
            tileFlight = GardenMazeTileFlight(tile: index, from: origin, start: clock)
            view.onCommit(next)
        case .alreadyFixed, .ignored:
            break
        }
    }

    /// 數住兜風: a tap on a friend's house delivers the gift when the car is near it (else nothing happens).
    private func deliver(_ index: Int, clock: Double) {
        var next = board
        guard next.tapMailbox(index, now: clock) else { return }
        local = next
        view.onCommit(next)
    }

    /// The gesture was lost (the board locked, the system cancelled it): a car stroke ends without a lift; a tile on the pen
    /// floats back; a press on a house does nothing.
    private func cancelStroke() {
        press = nil
        heldTile = nil
        guard dragSeen else { return }
        dragSeen = false
        var next = board
        next.cancelStroke()
        local = next
        view.onCommit(next)
    }

    // MARK: Header (Stampy + the line = hear it again; the capsule: the theme over the car game; the visa ticket)

    private func fitSize(_ text: String, base: CGFloat, width: CGFloat) -> CGFloat {
        let ems = text.unicodeScalars.reduce(0.0) { $0 + ($1.value >= 0x2E80 ? 1.0 : 0.56) }
        return max(14, min(base, width / CGFloat(max(ems, 1))))
    }

    private var header: some View {
        let prompt = GardenMazeCopy.intro(board)
        let panel = CatBalanceLayout.headerPrompt
        let capsule = CatBalanceLayout.capsule
        let ticket = CatBalanceLayout.ticket
        let submode = GardenMazeCopy.title(board.question.submode)
        let scale = metrics.scale
        return ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                var g = context
                g.scaleBy(x: scale, y: scale)
                CatBalanceDrawing.hardPanel(GardenMazeDrawing.cg(panel), radius: 22, fill: Color(hex: DesignTokens.Palette.paper),
                                            in: &g)
                CatBalanceDrawing.hardPanel(GardenMazeDrawing.cg(capsule), radius: 34, fill: CatBalanceDrawing.capsule, in: &g)
            }
            .frame(width: metrics.u(1280), height: metrics.u(CGFloat(GardenMazeLayout.headerBottom + 8)))
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            Button(action: view.onSpeak) {
                HStack(alignment: .center, spacing: metrics.u(12)) {
                    // The official yellow Stampy vehicle-card (CanvasArt), as on 貓貓天平: Stampy says, 椰子糖 does.
                    VectorArtView(artwork: CanvasArt.stampy)
                        .frame(width: metrics.u(82), height: metrics.u(82))
                    VStack(alignment: .leading, spacing: metrics.u(2)) {
                        CanvasText(prompt.traditionalChinese, size: fitSize(prompt.traditionalChinese, base: 30, width: 660),
                                   weight: 800, color: .ink)
                        CanvasText(prompt.english, size: fitSize(prompt.english, base: 16, width: 660), weight: 700,
                                   color: .inkSoft)
                    }
                }
                .padding(.leading, metrics.u(14))
                .frame(width: metrics.u(CGFloat(panel.width)), height: metrics.u(CGFloat(panel.height)), alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .canvasPlaced(x: CGFloat(panel.x), y: CGFloat(panel.y))
            .accessibilityLabel(GardenMazeCopy.hearAgain(prompt))

            VStack(spacing: 0) {
                let theme = GardenMazeCopy.capsuleTop(board.question.theme)
                CanvasText(theme, size: fitSize(theme, base: 15, width: 140), weight: 700, color: Color.ink.opacity(0.78))
                CanvasText(submode, size: fitSize(submode, base: 25, width: 140), weight: 800, color: .ink)
            }
            .frame(width: metrics.u(CGFloat(capsule.width)), height: metrics.u(CGFloat(capsule.height)))
            .canvasPlaced(x: CGFloat(capsule.x), y: CGFloat(capsule.y))
            .allowsHitTesting(false)

            VisaTicketBadge(stars: min(max(view.ticketStars, 1), 3), minutes: max(0, view.pendingMinutes),
                            minutesWord: GardenMazeCopy.minutesWord)
                .frame(width: metrics.u(CGFloat(ticket.width)), height: metrics.u(CGFloat(ticket.height)))
                .canvasPlaced(x: CGFloat(ticket.x), y: CGFloat(ticket.y))
                .allowsHitTesting(false)
                .accessibilityLabel(GardenMazeCopy.minutesLeft(view.pendingMinutes))
        }
    }
}

// MARK: - 車車搵路's scene

/// The hedge maze (drawn once per puzzle and stage size) under the moving layer: the trail, the dead ends found, the
/// shimmer at a junction, the ghost dots, the waiting ring, the car and 椰子糖, the finish drive and the petals.
private struct GardenMazeWalkScene: View {
    let board: GardenMazeBoard
    let roundStart: Double
    /// The model clock: with Reduce Motion the timeline is paused, so this once-a-second input redraws the waiting ring and
    /// the ghost dots when they come due.
    let tick: Double
    let reduceMotion: Bool
    @Environment(\.canvasMetrics) private var metrics

    var body: some View {
        let scale = metrics.scale
        let walker = board.walker
        let puzzle = board.walkPuzzle
        let mirrored = board.question.mirrored
        let trail = GardenMazeCoach.trail(walker)
        let found = walker.deadEndsFound.sorted().map { walker.graph.nodes[$0].point }
        let style = GardenMazeCarStyle.of(board.question.submode, theme: board.question.theme)
        let sticker = GardenMazeCharacterArt.sticker
        let roundStart = self.roundStart
        let reduce = reduceMotion
        let clock = Date().timeIntervalSinceReferenceDate
        let celebrating = walker.finishedAt.map { clock < $0 + GardenMazeCoach.celebrationSeconds + 1 } ?? false
        ZStack(alignment: .topLeading) {
            GardenMazeWalkBackdrop(question: board.question)
                .equatable()
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduce || (walker.isComplete && !celebrating))) { context in
                let now = reduce ? Date().timeIntervalSinceReferenceDate : context.date.timeIntervalSinceReferenceDate
                Canvas { canvas, _ in
                    var g = canvas
                    g.scaleBy(x: scale, y: scale)
                    let image = sticker.map { g.resolve(Image(nsImage: $0)) }
                    GardenMazeDrawing.trail(trail, car: walker.carPoint, in: &g)
                    GardenMazeDrawing.deadEndBuds(found, in: &g)
                    if let shimmer = GardenMazeCoach.shimmer(walker, now: now) {
                        GardenMazeDrawing.shimmer(at: walker.graph.nodes[shimmer.node].point, ways: shimmer.ways, now: now,
                                                  reduceMotion: reduce, in: &g)
                    }
                    GardenMazeDrawing.wayAhead(GardenMazeCoach.wayAhead(walker, roundStart: roundStart, now: now), now: now,
                                               reduceMotion: reduce, in: &g)
                    if walker.showsHint(now: now) {
                        GardenMazeDrawing.hintRing(at: walker.carPoint, now: now, reduceMotion: reduce, in: &g)
                    }
                    if let puzzle {
                        GardenMazeDrawing.driver(walker: walker, finishTarget: puzzle.goalBadge(mirrored: mirrored),
                                                 style: style, sticker: image, now: now, reduceMotion: reduce, in: &g)
                        if let finished = walker.finishedAt, !reduce {
                            GardenMazeDrawing.petals(around: puzzle.goalPropRect(mirrored: mirrored),
                                                     since: finished + GardenMazeCoach.driveOutSeconds, now: now, in: &g)
                        }
                    }
                }
                .frame(width: scale * 1280, height: scale * 720)
            }
            .frame(width: scale * 1280, height: scale * 720)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// The garden (the round's theme) and the maze: drawn only when the question (or the stage size) changes.
private struct GardenMazeWalkBackdrop: View, Equatable {
    let question: GardenMazeQuestion
    @Environment(\.canvasMetrics) private var metrics

    /// Nonisolated (Swift 6): compares only the Sendable question.
    nonisolated static func == (lhs: GardenMazeWalkBackdrop, rhs: GardenMazeWalkBackdrop) -> Bool {
        lhs.question == rhs.question
    }

    var body: some View {
        let scale = metrics.scale
        let puzzle = GardenMazePack.walkPuzzle(question.puzzleID)
        let mirrored = question.mirrored
        let theme = question.theme
        Canvas { canvas, _ in
            var g = canvas
            g.scaleBy(x: scale, y: scale)
            GardenMazeThemeDrawing.backdrop(theme, in: &g)
            GardenMazeDrawing.walkMaze(puzzle, mirrored: mirrored, palette: theme.palette, in: &g)
        }
        .frame(width: scale * 1280, height: scale * 720)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// What a press landed on: the car (the pen drives it), a 補條馬路 tray tile, or a 數住兜風＋派禮物 friend's house.
private enum GardenMazePress: Equatable {
    case car
    case tile(Int)
    case mailbox(Int)
}

/// Only the play area takes a touch (`GardenMazeLayout.touchAreas`): never the header band (Stampy has its own button)
/// or the parent corner.
private struct GardenMazeTouchShape: Shape {
    func path(in rect: CGRect) -> Path {
        let k = rect.width / 1280
        var path = Path()
        for area in GardenMazeLayout.touchAreas {
            path.addRect(CGRect(x: area.x * k, y: area.y * k, width: area.width * k, height: area.height * k))
        }
        return path
    }
}

/// Beyond the stage (the TV's overscan margin): the theme's sky, and its meadow under stage y 600.
private struct GardenMazeBleed: View {
    let theme: GardenMazeTheme

    var body: some View {
        let palette = theme.palette
        GeometryReader { proxy in
            let layout = DesignTokens.stageLayout(screenWidth: Double(proxy.size.width),
                                                  screenHeight: Double(proxy.size.height))
            let meadowTop = CGFloat(layout.originY + 600 * layout.scale)
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: palette.sky.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)
                Color(hex: palette.meadow)
                    .frame(height: max(0, proxy.size.height - meadowTop))
                    .offset(y: meadowTop)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Drawing (pure functions of the round; stage units)

enum GardenMazeDrawing {
    static let ink = Color(hex: DesignTokens.Palette.ink)
    /// The app's start / finish colours (連一連, 畫直線・四方): green start, coral-red goal.
    static let go = Color(hex: 0x5DBB63)
    static let goal = Color(hex: 0xEE5A4C)
    static let trailGlow = Color(hex: 0xF6B3C6)
    static let trailCore = Color(hex: 0xFFFBEF)
    static let sunny = Color(hex: DesignTokens.Palette.sunny)
    static let glowEdge = Color(hex: 0xB98500)
    static let bud = Color(hex: 0xC3B3E6)
    /// The hedges' darker side shows this far below their tops (3/4 view).
    static let hedgeDepth = 8.0

    static func cg(_ p: LineMatchPoint) -> CGPoint { CGPoint(x: p.x, y: p.y) }
    static func cg(_ r: LineMatchRect) -> CGRect { CGRect(x: r.x, y: r.y, width: r.width, height: r.height) }

    /// The same flowers on every launch for each maze face.
    static func seed(_ grid: GardenMazeGrid) -> UInt64 {
        grid.cells.reduce(UInt64(grid.frame.columns * 31 + grid.frame.rows)) { ($0 &* 1_000_003) &+ UInt64($1.col * 17 + $1.row + 1) }
    }

    // MARK: The maze (static)

    /// 車車搵路's maze as laid out, in the round's theme: the sand panel, the cream corridors and the road out of each gate,
    /// the hedges (a darker side `hedgeDepth` below, one ink outline round them, leaves, the theme's florets, its accent in
    /// every flowerbed), the green and coral arrows and the goal prop.
    static func walkMaze(_ puzzle: GardenMazeWalkPuzzle, mirrored: Bool, palette: GardenMazeThemePalette,
                         in g: inout GraphicsContext) {
        let ground = Color(hex: palette.ground), floor = Color(hex: palette.floor), floorSpeck = Color(hex: palette.floorSpeck)
        let hedgeTop = Color(hex: palette.hedgeTop), hedgeLight = Color(hex: palette.hedgeLight)
        let hedgeSide = Color(hex: palette.hedgeSide), florets = palette.florets
        let grid = puzzle.grid(mirrored: mirrored)
        let frame = grid.frame
        let start = puzzle.startBadge(mirrored: mirrored), goalPoint = puzzle.goalBadge(mirrored: mirrored)
        let prop = puzzle.goalPropRect(mirrored: mirrored)
        var rng = CatBalanceGardenRNG(seed: seed(grid))
        // The sand panel under the maze.
        let panel = CGRect(x: frame.origin.x - frame.wall, y: frame.origin.y - frame.wall,
                           width: frame.width + 2 * frame.wall, height: frame.height + 2 * frame.wall + hedgeDepth)
        g.fill(Path(roundedRect: panel, cornerRadius: 26), with: .color(ground.opacity(0.92)))
        // The corridors, and a road out of each gate to its arrow (the goal's on to the prop).
        var floors = Path()
        for cell in grid.cells { floors.addRect(cg(frame.rect(cell))) }
        floors.addRect(gateRoad(frame: frame, cell: grid.startCell, side: grid.startGate, to: start))
        // The goal's road runs on under the prop's near edge, so the car's finish drive stays on it.
        let goalEnd: LineMatchPoint
        switch grid.goalGate {
        case .left: goalEnd = LineMatchPoint(x: prop.maxX - 10, y: goalPoint.y)
        case .right: goalEnd = LineMatchPoint(x: prop.x + 10, y: goalPoint.y)
        case .top: goalEnd = LineMatchPoint(x: goalPoint.x, y: prop.maxY - 10)
        case .bottom: goalEnd = LineMatchPoint(x: goalPoint.x, y: prop.y + 10)
        }
        floors.addRect(gateRoad(frame: frame, cell: grid.goalCell, side: grid.goalGate, to: goalEnd))
        g.fill(floors, with: .color(floor))
        var specks = g
        specks.clip(to: floors)
        let bounds = floors.boundingRect
        for _ in 0..<Int(bounds.width * bounds.height / 1_400) {
            let x = rng.uniform(Double(bounds.minX), Double(bounds.maxX)), y = rng.uniform(Double(bounds.minY), Double(bounds.maxY))
            specks.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 3, height: 3)), with: .color(floorSpeck.opacity(0.7)))
        }
        // The hedges: every wall band and flowerbed block in one shape.
        var hedge = Path()
        let blocks = grid.hedgeCells.map(frame.blockRect)
        for rect in grid.walls + blocks {
            hedge.addRoundedRect(in: cg(rect), cornerSize: CGSize(width: 7, height: 7))
        }
        let side = hedge.applying(CGAffineTransform(translationX: 0, y: hedgeDepth))
        g.stroke(side, with: .color(ink), lineWidth: 8)
        g.fill(side, with: .color(hedgeSide))
        g.stroke(hedge, with: .color(ink), lineWidth: 8)
        g.fill(hedge, with: .color(hedgeTop))
        var leaves = g
        leaves.clip(to: hedge)
        for rect in grid.walls + blocks {
            for _ in 0..<max(2, Int(rect.width * rect.height / 520)) {
                let x = rng.uniform(rect.x, rect.maxX), y = rng.uniform(rect.y, rect.maxY), r = rng.uniform(2.5, 4.5)
                leaves.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r * 0.7, width: 2 * r, height: 1.4 * r)),
                            with: .color(hedgeLight.opacity(0.85)))
            }
            // The theme's florets along each band, a little below its middle (the mockup's flowers at the hedge foot).
            let long = max(rect.width, rect.height)
            for index in 0..<max(1, Int(long / 24)) {
                let t = (Double(index) + rng.uniform(0.25, 0.75)) * 24 / long
                let x = rect.width >= rect.height ? rect.x + t * rect.width : rect.x + rect.width * rng.uniform(0.3, 0.7)
                let y = rect.width >= rect.height ? rect.y + rect.height * rng.uniform(0.45, 0.8) : rect.y + t * rect.height
                floret(at: CGPoint(x: x, y: y), radius: rng.uniform(3.2, 4.4),
                       colour: florets[Int(rng.uniform(0, Double(florets.count) - 0.001))], in: &leaves)
            }
        }
        // The theme's accent in every flowerbed (a hydrangea in 繡球草地, as on 貓貓天平; a sunflower, a shell …).
        for (index, cell) in grid.hedgeCells.enumerated() {
            let centre = frame.centre(cell)
            GardenMazeThemeDrawing.accent(palette.accent, &rng, centre: CGPoint(x: centre.x, y: centre.y),
                                          radius: frame.pitch * 0.27, palette: palette.blooms[index % 2], far: false,
                                          dusk: palette.dusk, in: &g)
        }
        goalProp(puzzle.goalProp, in: prop, in: &g)
        let startCell = frame.centre(grid.startCell), goalCell = frame.centre(grid.goalCell)
        badge(at: cg(start), fill: go, pointing: direction(from: start, to: startCell), in: &g)
        badge(at: cg(goalPoint), fill: goal, pointing: direction(from: goalCell, to: goalPoint), in: &g)
    }

    /// The road from a gate's cell edge out to `end` (a floor-wide strip).
    static func gateRoad(frame: GardenMazeGridFrame, cell: GardenMazeCell, side: GardenMazeSide, to end: LineMatchPoint) -> CGRect {
        let r = frame.rect(cell), c = frame.centre(cell), half = frame.floor / 2
        switch side {
        case .left: return CGRect(x: end.x, y: c.y - half, width: max(0, r.x - end.x), height: 2 * half)
        case .right: return CGRect(x: r.maxX, y: c.y - half, width: max(0, end.x - r.maxX), height: 2 * half)
        case .top: return CGRect(x: c.x - half, y: end.y, width: 2 * half, height: max(0, r.y - end.y))
        case .bottom: return CGRect(x: c.x - half, y: r.maxY, width: 2 * half, height: max(0, end.y - r.maxY))
        }
    }

    static func direction(from a: LineMatchPoint, to b: LineMatchPoint) -> CGPoint {
        let d = a.distance(to: b)
        guard d > 0 else { return CGPoint(x: 1, y: 0) }
        return CGPoint(x: (b.x - a.x) / d, y: (b.y - a.y) / d)
    }

    /// A four-petal floret with a white eye (the hydrangeas' own florets, smaller).
    static func floret(at centre: CGPoint, radius r: Double, colour: UInt32, in g: inout GraphicsContext) {
        var petals = Path()
        for (dx, dy) in [(0.0, -1.0), (1.0, 0.0), (0.0, 1.0), (-1.0, 0.0)] {
            petals.addEllipse(in: CGRect(x: centre.x + dx * r * 0.9 - r * 0.62, y: centre.y + dy * r * 0.9 - r * 0.62,
                                         width: r * 1.24, height: r * 1.24))
        }
        g.fill(petals, with: .color(Color(hex: colour)))
        g.stroke(petals, with: .color(Color(hex: 0x5E6FB0).opacity(0.45)), lineWidth: 0.8)
        g.fill(Path(ellipseIn: CGRect(x: centre.x - r * 0.3, y: centre.y - r * 0.3, width: r * 0.6, height: r * 0.6)),
               with: .color(.white.opacity(0.85)))
    }

    /// The green start / coral goal arrow badge: a disc with a hard ink shadow and outline, a thick white arrow along
    /// `pointing` (the way the car drives: into the maze at the start, out of it at the goal).
    static func badge(at centre: CGPoint, fill: Color, pointing d: CGPoint, in g: inout GraphicsContext) {
        let r = GardenMazeLayout.badgeRadius
        let disc = Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: 2 * r, height: 2 * r))
        g.fill(disc.applying(CGAffineTransform(translationX: 0, y: CatBalanceLayout.hardShadow)), with: .color(ink))
        g.fill(disc, with: .color(fill))
        g.stroke(disc, with: .color(ink), lineWidth: 4)
        let tail = CGPoint(x: centre.x - d.x * 17, y: centre.y - d.y * 17)
        let tip = CGPoint(x: centre.x + d.x * 17, y: centre.y + d.y * 17)
        let normal = CGPoint(x: -d.y, y: d.x)
        var arrow = Path()
        arrow.move(to: tail)
        arrow.addLine(to: tip)
        arrow.move(to: CGPoint(x: tip.x - d.x * 12 + normal.x * 12, y: tip.y - d.y * 12 + normal.y * 12))
        arrow.addLine(to: tip)
        arrow.addLine(to: CGPoint(x: tip.x - d.x * 12 - normal.x * 12, y: tip.y - d.y * 12 - normal.y * 12))
        g.stroke(arrow, with: .color(.white), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
    }

    /// 花園車房, 魚仔小食, 雪糕車 or 野餐墊, filling `rect` (104 × 92).
    static func goalProp(_ prop: GardenMazeGoalProp, in rect: LineMatchRect, in g: inout GraphicsContext) {
        switch prop {
        case .garage: garage(in: cg(rect), in: &g)
        case .fishTreat: fishTreat(in: cg(rect), in: &g)
        case .iceCream: GardenMazeThemeDrawing.iceCreamVan(in: cg(rect), in: &g)
        case .picnic: GardenMazeThemeDrawing.picnic(in: cg(rect), in: &g)
        }
    }

    /// A pastel garage (mockup 01): a striped pink roof arch, mint walls, a dark open doorway with a pink awning.
    static func garage(in r: CGRect, in g: inout GraphicsContext) {
        g.fill(Path(ellipseIn: CGRect(x: r.minX + 2, y: r.maxY - 12, width: r.width - 4, height: 14)), with: .color(ink.opacity(0.14)))
        let walls = Path(roundedRect: CGRect(x: r.minX + 10, y: r.minY + 34, width: r.width - 20, height: r.height - 38),
                         cornerRadius: 8)
        g.fill(walls, with: .color(Color(hex: 0xBFE6EF)))
        g.stroke(walls, with: .color(ink), lineWidth: 3.5)
        var roof = Path()
        roof.move(to: CGPoint(x: r.minX + 4, y: r.minY + 46))
        roof.addQuadCurve(to: CGPoint(x: r.maxX - 4, y: r.minY + 46), control: CGPoint(x: r.midX, y: r.minY - 18))
        roof.closeSubpath()
        g.fill(roof, with: .color(Color(hex: 0xF7B5C9)))
        var stripes = g
        stripes.clip(to: roof)
        for x in stride(from: Double(r.minX) + 14, to: Double(r.maxX), by: 16) {
            stripes.fill(Path(CGRect(x: x, y: Double(r.minY) - 20, width: 7, height: 70)), with: .color(Color(hex: 0xFCD9E3)))
        }
        g.stroke(roof, with: .color(ink), style: StrokeStyle(lineWidth: 3.5, lineJoin: .round))
        var door = Path()
        door.move(to: CGPoint(x: r.midX - 22, y: r.maxY - 4))
        door.addLine(to: CGPoint(x: r.midX - 22, y: r.minY + 56))
        door.addQuadCurve(to: CGPoint(x: r.midX + 22, y: r.minY + 56), control: CGPoint(x: r.midX, y: r.minY + 40))
        door.addLine(to: CGPoint(x: r.midX + 22, y: r.maxY - 4))
        door.closeSubpath()
        g.fill(door, with: .color(Color(hex: 0x6B5446)))
        g.stroke(door, with: .color(ink), lineWidth: 3)
        let awning = Path(roundedRect: CGRect(x: r.midX - 27, y: r.minY + 48, width: 54, height: 9), cornerRadius: 4)
        g.fill(awning, with: .color(Color(hex: 0xF49AB0)))
        g.stroke(awning, with: .color(ink), lineWidth: 2.5)
        let window = Path(ellipseIn: CGRect(x: r.maxX - 24, y: r.minY + 58, width: 12, height: 12))
        g.fill(window, with: .color(Color(hex: 0xFFF6C8)))
        g.stroke(window, with: .color(ink), lineWidth: 2)
    }

    /// Fish treats (mockup 01): a fish-shaped cake on a checked picnic mat.
    static func fishTreat(in r: CGRect, in g: inout GraphicsContext) {
        let mat = Path(roundedRect: CGRect(x: r.minX + 4, y: r.minY + 30, width: r.width - 8, height: r.height - 34), cornerRadius: 10)
        g.fill(mat.applying(CGAffineTransform(translationX: 0, y: 4)), with: .color(ink.opacity(0.18)))
        g.fill(mat, with: .color(Color(hex: 0xFFF6DF)))
        var checks = g
        checks.clip(to: mat)
        for row in 0..<4 {
            for column in 0..<6 where (row + column) % 2 == 0 {
                checks.fill(Path(CGRect(x: Double(r.minX) + 4 + Double(column) * 17, y: Double(r.minY) + 30 + Double(row) * 15,
                                        width: 17, height: 15)), with: .color(Color(hex: 0xF7B5C9).opacity(0.75)))
            }
        }
        g.stroke(mat, with: .color(ink), lineWidth: 3)
        let body = CGRect(x: r.midX - 34, y: r.minY + 34, width: 56, height: 32)
        var tail = Path()
        tail.move(to: CGPoint(x: body.maxX - 4, y: body.midY))
        tail.addLine(to: CGPoint(x: body.maxX + 16, y: body.minY + 2))
        tail.addLine(to: CGPoint(x: body.maxX + 16, y: body.maxY - 2))
        tail.closeSubpath()
        for shape in [tail, Path(ellipseIn: body)] {
            g.fill(shape, with: .color(Color(hex: 0xF2A65A)))
            g.stroke(shape, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        }
        var scales = Path()
        for x in [body.midX - 4, body.midX + 8] {
            scales.addArc(center: CGPoint(x: x, y: body.midY), radius: 7, startAngle: .degrees(-60), endAngle: .degrees(60),
                          clockwise: false)
        }
        g.stroke(scales, with: .color(Color(hex: 0xC5733A)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        g.fill(Path(ellipseIn: CGRect(x: body.minX + 9, y: body.midY - 7, width: 7, height: 7)), with: .color(ink))
        g.fill(Path(ellipseIn: CGRect(x: body.minX + 11, y: body.midY - 6, width: 2.5, height: 2.5)), with: .color(.white))
    }

    // MARK: The moving layer

    /// The glowing dotted trail from the start to the car (a soft pink band with cream dots; none under the car).
    static func trail(_ dots: [LineMatchPoint], car: LineMatchPoint, in g: inout GraphicsContext) {
        let shown = dots.filter { $0.distance(to: car) > 34 }
        guard shown.count > 1 else { return }
        var band = Path()
        band.move(to: cg(shown[0]))
        for point in shown.dropFirst() { band.addLine(to: cg(point)) }
        g.stroke(band, with: .color(trailGlow.opacity(0.32)), style: StrokeStyle(lineWidth: 18, lineCap: .round, lineJoin: .round))
        for point in shown {
            g.fill(Path(ellipseIn: CGRect(x: point.x - 7, y: point.y - 7, width: 14, height: 14)), with: .color(trailGlow.opacity(0.5)))
            g.fill(Path(ellipseIn: CGRect(x: point.x - 3.6, y: point.y - 3.6, width: 7.2, height: 7.2)), with: .color(trailCore))
        }
    }

    /// A lilac bud on each dead end found (no red, no cross: it only says "been here").
    static func deadEndBuds(_ points: [LineMatchPoint], in g: inout GraphicsContext) {
        for point in points {
            var petals = Path()
            for index in 0..<5 {
                let angle = Double(index) * 2 * Double.pi / 5 - Double.pi / 2
                petals.addEllipse(in: CGRect(x: point.x + 8 * cos(angle) - 6, y: point.y + 8 * sin(angle) - 6, width: 12, height: 12))
            }
            g.fill(petals, with: .color(bud.opacity(0.85)))
            g.stroke(petals, with: .color(ink.opacity(0.6)), lineWidth: 1.5)
            g.fill(Path(ellipseIn: CGRect(x: point.x - 3.5, y: point.y - 3.5, width: 7, height: 7)), with: .color(sunny))
        }
    }

    /// Sunny chevrons on the ways not driven yet out of the junction the car rests at (stop and choose).
    static func shimmer(at node: LineMatchPoint, ways: [LineMatchPoint], now: Double, reduceMotion: Bool,
                        in g: inout GraphicsContext) {
        let alpha = reduceMotion ? 0.85 : 0.55 + 0.45 * (0.5 + 0.5 * sin(now * 2 * Double.pi * 1.1))
        for d in ways {
            let centre = CGPoint(x: node.x + d.x * 54, y: node.y + d.y * 54)
            let normal = CGPoint(x: -d.y, y: d.x)
            var chevron = Path()
            chevron.move(to: CGPoint(x: centre.x - d.x * 9 + normal.x * 14, y: centre.y - d.y * 9 + normal.y * 14))
            chevron.addLine(to: CGPoint(x: centre.x + d.x * 9, y: centre.y + d.y * 9))
            chevron.addLine(to: CGPoint(x: centre.x - d.x * 9 - normal.x * 14, y: centre.y - d.y * 9 - normal.y * 14))
            var layer = g
            layer.opacity = alpha
            layer.stroke(chevron, with: .color(glowEdge), style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
            layer.stroke(chevron, with: .color(sunny), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
        }
    }

    /// The ghost dots toward the goal after a quiet 8 s: sunny dots with a light running along them.
    static func wayAhead(_ dots: [LineMatchPoint], now: Double, reduceMotion: Bool, in g: inout GraphicsContext) {
        for (index, point) in dots.enumerated() {
            let wave = reduceMotion ? 0.7 : 0.35 + 0.55 * (0.5 + 0.5 * sin(now * 4 - Double(index) * 0.55))
            let dot = Path(ellipseIn: CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12))
            g.fill(dot, with: .color(sunny.opacity(wave)))
            g.stroke(dot, with: .color(glowEdge.opacity(wave)), lineWidth: 2)
        }
    }

    /// The waiting ring round the car (the pen away from it for 2 s): a soft sunny glow with a slowly turning dashed edge.
    static func hintRing(at car: LineMatchPoint, now: Double, reduceMotion: Bool, in g: inout GraphicsContext) {
        let ring = Path(ellipseIn: CGRect(x: car.x - 72, y: car.y - 72, width: 144, height: 144))
        g.fill(ring, with: .color(LM.glow.opacity(0.45)))
        g.stroke(ring, with: .color(Color(hex: 0xF5B82E)),
                 style: StrokeStyle(lineWidth: 5, dash: [12, 9], dashPhase: reduceMotion ? 0 : CGFloat(now * 18)))
    }

    /// The car with 椰子糖 at the wheel: on the walker's place (eased out to `finishTarget` after the arrival), facing the
    /// way it drives, the nose a little up or down on a vertical corridor, squashed by a bump (or `squash`, 數住兜風's soft
    /// bump at a wrong number), bouncing while it drives, hopping at the end; her pose from `mood` (the coach's, by
    /// default), the "?" and sparkles never mirrored.
    static func driver(walker: GardenMazeWalker, finishTarget: LineMatchPoint, style: GardenMazeCarStyle,
                       sticker: GraphicsContext.ResolvedImage?, now: Double, reduceMotion: Bool, mood moodOverride: GardenMazeMood? = nil,
                       squash extraSquash: Double = 0, in g: inout GraphicsContext) {
        let mood = moodOverride ?? GardenMazeCoach.mood(walker, now: now)
        var point = cg(walker.carPoint)
        var facingLeft = walker.facingLeft
        var heading = walker.heading
        var travelled = walker.distance
        var hop = 0.0
        if walker.isComplete, walker.carPoint.distance(to: finishTarget) > 1 {
            // The finish drive (車車搵路: out past the coral arrow); a road that ends at its place stays put.
            let out = GardenMazeCoach.driveOut(walker, now: now, reduceMotion: reduceMotion)
            let from = walker.carPoint
            point = CGPoint(x: from.x + (finishTarget.x - from.x) * out, y: from.y + (finishTarget.y - from.y) * out)
            let d = direction(from: from, to: finishTarget)
            heading = LineMatchPoint(x: d.x, y: d.y)
            if abs(d.x) > 0.3 { facingLeft = d.x < 0 }
            travelled += from.distance(to: finishTarget) * out
        }
        if walker.isComplete {
            if let finished = walker.finishedAt, !reduceMotion {
                let t = now - finished - GardenMazeCoach.driveOutSeconds
                if t >= 0, t < 0.9 { hop = 18 * abs(sin(Double.pi * t / 0.45)) }
            }
        }
        let bob = mood == .driving && !reduceMotion ? 1.2 * abs(sin(now * 2 * Double.pi * 3.5)) : 0
        let squash = max(walker.bumpAmount(now: now), extraSquash)
        let nose = heading.y < -0.7 ? -0.12 : heading.y > 0.7 ? 0.1 : 0
        let pose = GardenMazeCharacterDrawing.pose(mood, now: now, reduceMotion: reduceMotion)
        let scale = GardenMazeCarDrawing.scale
        var layer = g
        layer.translateBy(x: point.x, y: point.y - bob - hop)
        layer.scaleBy(x: (facingLeft ? -scale : scale) * (1 + squash), y: scale * (1 - squash))
        if nose != 0 { layer.rotate(by: .radians(nose)) }
        GardenMazeCarDrawing.shadow(in: &layer)
        GardenMazeCarDrawing.back(style, in: &layer)
        GardenMazeCharacterDrawing.driver(sticker, pose: pose, in: &layer)
        GardenMazeCarDrawing.front(style, wheelTurn: travelled / (GardenMazeCarDrawing.tyreRadius * scale), in: &layer)
        GardenMazeCharacterDrawing.extras(pose, car: CGPoint(x: point.x, y: point.y - bob - hop), facingLeft: facingLeft,
                                          scale: scale, in: &g)
    }

    /// Petals drifting down round the goal prop once the car is there (about 2 s; never with Reduce Motion).
    static func petals(around rect: LineMatchRect, since start: Double, now: Double, in g: inout GraphicsContext) {
        let t = now - start
        guard t >= 0, t < 2.2 else { return }
        let colours: [UInt32] = [0xF49AB0, 0xC3B3E6, 0x93A8E2, 0xFFE071, 0xFFFFFF]
        for index in 0..<14 {
            let lane = Double(index) / 14
            let x = rect.x - 30 + (rect.width + 60) * lane + 12 * sin(t * 3 + Double(index))
            let y = rect.y - 40 + t * (60 + Double(index % 4) * 14)
            let alpha = max(0, 1 - t / 2.2)
            var petal = Path(ellipseIn: CGRect(x: -6, y: -3.5, width: 12, height: 7))
            petal = petal.applying(CGAffineTransform(rotationAngle: t * 2 + Double(index))
                .concatenating(CGAffineTransform(translationX: x, y: y)))
            g.fill(petal, with: .color(Color(hex: colours[index % colours.count]).opacity(alpha)))
        }
    }
}
