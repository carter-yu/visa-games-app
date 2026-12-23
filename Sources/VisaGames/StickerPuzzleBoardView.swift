import AppKit
import SwiftUI
import VisaCore

/// 椰子糖貼紙拼圖 / Coconut Candy's Sticker Puzzles (sticker puzzle design §4, §5; Carter's decisions of 2026-12-23): the
/// one board of the three sticker cards (大塊塊, 對號碼, 挑戰版). The whole scene picture on the left; inside its outline
/// every empty space shows a faint watermark and a clear number. The cream tray on the right holds six stickers cut from
/// the same picture, each with the same number in red; on 對號碼 and 挑戰版 the rest wait in a small stack and slide into
/// the cell a placed sticker leaves.
///
/// Drag only (Carter's lock): a press that never moves only peeks (the sticker bobs and Stampy says its number); a
/// sticker peels off, grows to full size about the pen tip and rides the pen; its own space glows when near; let go near
/// it and it snaps in; over another empty space it moves onto it, wobbles and floats home (never a miss); anywhere else
/// it floats home silently. A tap on an empty space says its number. A hovering pen only lifts a tray sticker. Every rule
/// lives in VisaCore (`StickerPuzzleBoard`, `StickerPuzzleLayout`, `StickerDragMath`, `StickerPuzzleCoach`): this view keeps
/// view state only, runs each drop and peek on a local copy and hands the board to the model at once, which says the
/// lines and finishes the round. Nothing is drawn or touchable in the parent corner (x ≥ 1060, y ≥ 560). No text input,
/// no menus.
struct StickerPuzzleBoardView: View {
    let board: StickerPuzzleBoard
    let ticketStars: Int
    let pendingMinutes: Int
    /// When the lane's round began (the coach's quiet time before the first drop or peek).
    let roundStart: Double
    /// Finished (the celebration plays, then the stamp) or input closed: presses do nothing.
    let locked: Bool
    /// The model clock (seconds since the reference date): the 20 s re-prompt.
    let now: Double
    /// Stampy / the header line: hear it again (also the board appearing and the 20 s re-prompt).
    let onSpeak: () -> Void
    /// The board after every drop and peek.
    let onCommit: (StickerPuzzleBoard) -> Void

    var body: some View {
        CanvasStage {
            StickerPuzzleBleed(lighting: StickerPuzzleScenes.lighting(for: board.question))
        } content: {
            StickerPuzzleStageContent(view: self)
        }
        .onAppear(perform: onSpeak)
    }
}

/// What the press that started a gesture landed on.
private enum StickerPress: Equatable {
    /// A sticker in the tray: lifted without moving, it peeks; moved more than 12u, it peels off and rides the pen.
    case tray(piece: Int, cell: Int)
    /// An empty space on the board: a tap says its number.
    case slot(piece: Int)
    /// Anything else (a placed sticker stays put, a sticker flying home cannot be taken mid-air).
    case nothing
}

// MARK: - Stage content

private struct StickerPuzzleStageContent: View {
    let view: StickerPuzzleBoardView
    @Environment(\.canvasMetrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @State private var local: StickerPuzzleBoard?
    @State private var press: StickerPress?
    @State private var pressPoint: LineMatchPoint?
    @State private var held: StickerHeld?
    @State private var flights: [StickerFlight] = []
    /// The tray cell a hovering pen or pointer is over (no press yet).
    @State private var hoverCell: Int?
    /// When the round's line was last said again here (the 20 s re-prompt counts from it).
    @State private var lastPromptAt: Double?
    /// Bumped as each snap ends, so the board picture takes the sticker over in the same frame the flight stops drawing.
    @State private var settleTick = 0
    @GestureState private var gestureActive = false

    /// The model's board, or this view's copy while it is ahead of it.
    private var board: StickerPuzzleBoard {
        if let local, local.isSuccessor(of: view.board) { return local }
        return view.board
    }

    /// Device pixels per scene unit on the board: the stickers' art is cut at exactly the board's resolution.
    private var pixelsPerUnit: Double {
        StickerPuzzleLayout.boardScale * Double(metrics.scale) * Double(max(displayScale, 1))
    }

    private var kit: StickerPuzzleKit {
        StickerPuzzleArt.kit(for: board.question, pixelsPerUnit: pixelsPerUnit, finished: board.isComplete)
    }

    /// The round's line again after 20 s without a drop or peek, once per quiet stretch; never while a press is down.
    private var idleDue: Bool {
        guard !view.locked, press == nil, held == nil else { return false }
        return StickerPuzzleCoach.repromptDue(board, roundStart: view.roundStart, lastReprompt: lastPromptAt, now: view.now)
    }

    /// Placed pieces whose snap is over. `body` passes `settleTick` as `redrawnBy`, so reading it there makes each snap's
    /// end draw the board again.
    private func settledPieces(_ board: StickerPuzzleBoard, at clock: Double, redrawnBy tick: Int) -> [Int] {
        zip(board.placed, board.placedTimes)
            .filter { reduceMotion || clock >= $0.1 + StickerPuzzleLayout.snapSeconds }
            .map { $0.0 }
            .sorted()
    }

    var body: some View {
        let clock = Date().timeIntervalSinceReferenceDate
        let board = self.board
        let settled = settledPieces(board, at: clock, redrawnBy: settleTick)
        let lighting = StickerPuzzleScenes.lighting(for: board.question)
        ZStack(alignment: .topLeading) {
            StickerPuzzleBackdrop(lighting: lighting)
                .equatable()
            StickerPuzzlePicture(question: board.question, settled: settled, lighting: lighting)
                .equatable()
            movingLayer(board: board, settled: settled, lighting: lighting, clock: clock)
            touchLayer
            header
        }
        .frame(width: metrics.u(1280), height: metrics.u(720), alignment: .topLeading)
        .onChange(of: view.board.question) { _ in
            local = nil
            press = nil
            pressPoint = nil
            held = nil
            flights = []
            hoverCell = nil
            lastPromptAt = nil
        }
        .onChange(of: view.locked) { isLocked in
            if isLocked { cancelPress() }
        }
        .onChange(of: gestureActive) { active in
            // Cancelled by the system (no onEnded): one main-queue turn later, so a real onEnded always runs first.
            guard !active else { return }
            DispatchQueue.main.async {
                if press != nil || held != nil { cancelPress() }
            }
        }
        .onChange(of: idleDue) { due in
            guard due else { return }
            lastPromptAt = view.now
            view.onSpeak()
        }
    }

    // MARK: The moving layer (stickers, lines, numbers, hints, the finished picture)

    private func movingLayer(board: StickerPuzzleBoard, settled: [Int], lighting: StickerSceneLighting,
                             clock: Double) -> some View {
        let scale = metrics.scale
        let kit = self.kit
        let held = self.held, flights = self.flights, hover = press == nil ? hoverCell : nil
        let roundStart = view.roundStart, reduce = reduceMotion
        let scene = StickerPuzzleScenes.scene(for: board.question)
        // Runs while the round is open and through the celebration; still after that.
        let running = board.completedAt.map { clock < $0 + StickerPuzzleCoach.celebrationSeconds + 1 } ?? true
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !running)) { context in
            let now = context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, _ in
                var g = canvas
                g.scaleBy(x: scale, y: scale)
                let moment = StickerPuzzleMoment(board: board, kit: kit, settled: settled, now: now, roundStart: roundStart,
                                                 reduceMotion: reduce, held: held, flights: flights, hoverCell: hover,
                                                 scene: scene, lighting: lighting)
                StickerPuzzleDrawing.moment(moment, in: &g)
            }
            .frame(width: scale * 1280, height: scale * 720)
        }
        .frame(width: scale * 1280, height: scale * 720)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Pen (drag only; every drop and peek on a local copy, committed at once)

    private func stagePoint(_ point: CGPoint) -> LineMatchPoint {
        let scale = max(metrics.scale, 0.0001)
        return LineMatchPoint(x: Double(point.x / scale), y: Double(point.y / scale))
    }

    private var touchLayer: some View {
        Color.clear
            .frame(width: metrics.u(1280), height: metrics.u(720))
            .contentShape(StickerPuzzleTouchShape())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .updating($gestureActive) { _, active, _ in active = true }
                    .onChanged { value in dragChanged(value) }
                    .onEnded { value in dragEnded(value) }
            )
            .onContinuousHover(coordinateSpace: .local) { phase in hover(phase) }
            .allowsHitTesting(!view.locked && !board.isComplete)
            .accessibilityElement()
            .accessibilityLabel("\(StickerPuzzleCopy.familyTitle) \(StickerPuzzleCopy.cardTitle(board.question.card))")
    }

    /// A sticker held, or flying back to (or into) its cell: not to be taken again until it is home.
    private func isAway(_ piece: Int, at clock: Double) -> Bool {
        if held?.piece == piece || board.inFlight(piece, now: clock) { return true }
        return flights.contains { $0.piece == piece && $0.isFlying(at: clock, reduceMotion: reduceMotion) }
    }

    /// Where a press lands: a sticker in the tray that is home (the whole cell plus 12u is its target, the nearest cell
    /// wins), an empty space on the board, else nothing.
    private func pressKind(at point: LineMatchPoint, clock: Double) -> StickerPress {
        let board = self.board
        if let cell = StickerTrayLayout.cell(at: point, card: board.question.card), board.tray.cells.indices.contains(cell),
           let piece = board.tray.cells[cell] {
            return isAway(piece, at: clock) ? .nothing : .tray(piece: piece, cell: cell)
        }
        if let slot = board.question.slot(at: point), !board.isPlaced(slot) { return .slot(piece: slot) }
        return .nothing
    }

    /// A hovering pen or pointer over a tray sticker lifts it (only while nothing is pressed). Hover never moves or
    /// places anything.
    private func hover(_ phase: HoverPhase) {
        var cell: Int?
        if case .active(let location) = phase, press == nil, !view.locked, !board.isComplete,
           let over = StickerTrayLayout.cell(at: stagePoint(location), card: board.question.card),
           board.tray.cells.indices.contains(over), board.tray.cells[over] != nil {
            cell = over
        }
        if hoverCell != cell { hoverCell = cell }
    }

    private func dragChanged(_ value: DragGesture.Value) {
        guard !view.locked else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        let point = stagePoint(value.location), start = stagePoint(value.startLocation)
        if press == nil {
            press = pressKind(at: start, clock: clock)
            pressPoint = start
            hoverCell = nil
        }
        guard case .tray(let piece, let cell)? = press else { return }
        if held == nil, start.distance(to: point) > StickerPuzzleLayout.dragThreshold,
           let fit = kit.fit(piece, cell: cell, card: board.question.card) {
            // It peels off: the grip is where the pen pressed (pulled inside the piece), the lead keeps it from jumping.
            let pick = StickerDragMath.pickUp(press: start, fit: fit, piece: board.question.localPolygon(piece))
            held = StickerHeld(piece: piece, cell: cell, grip: pick.grip, lead: pick.lead, trayScale: fit.scale, pickedAt: clock,
                               pen: StickerPuzzleLayout.clampedPen(point))
            StickerPuzzleSound.shared.peel()
        }
        held?.pen = StickerPuzzleLayout.clampedPen(point)
    }

    private func dragEnded(_ value: DragGesture.Value) {
        let clock = Date().timeIntervalSinceReferenceDate
        let point = stagePoint(value.location)
        let kind = press, carried = held
        let tapped = (pressPoint ?? point).distance(to: point) <= StickerPuzzleLayout.dragThreshold
        press = nil
        held = nil
        switch kind {
        case .tray(let piece, let cell)?:
            var next = board
            if let carried {
                let pose = carried.pose(now: clock, reduceMotion: reduceMotion)
                let outcome = next.drop(piece: piece, centroidAt: pose.origin, now: clock)
                land(piece, cell: cell, from: pose, outcome: outcome, before: board, after: next, clock: clock)
            } else {
                // Drag only: a press that never moved peeks (a bob and its number). It never places a sticker.
                guard tapped, next.peek(piece: piece, now: clock) else { return }
            }
            local = next
            view.onCommit(next)
        case .slot(let piece)?:
            // A tap on an empty space says its number (when 貼紙設定 allows it); a slot never starts a drag.
            var next = board
            guard tapped, next.peekSlot(piece, now: clock) else { return }
            local = next
            view.onCommit(next)
        case .nothing?, nil:
            break
        }
    }

    /// A drop's flight and sound: a snap into its own space (with the pat and the stick), a wrong space (onto it, a
    /// wobble, home; the soft boing), or home silently; a placed sticker's cell takes the next waiting one.
    private func land(_ piece: Int, cell: Int, from pose: StickerDragPose, outcome: StickerDropOutcome,
                      before: StickerPuzzleBoard, after: StickerPuzzleBoard, clock: Double) {
        flights.removeAll { clock > $0.start + 3 }
        switch outcome {
        case .placed:
            flights.append(StickerFlight(piece: piece, cell: cell, kind: .snap, from: pose, start: clock))
            StickerPuzzleSound.shared.stick()
            DispatchQueue.main.asyncAfter(deadline: .now() + StickerPuzzleLayout.snapSeconds + 0.02) {
                settleTick += 1
            }
            if after.tray.cells.indices.contains(cell), let refill = after.tray.cells[cell], refill != before.tray.cells[cell],
               let fit = kit.fit(refill, cell: cell, card: after.question.card) {
                let strip = StickerTrayLayout.stackStrip
                flights.append(StickerFlight(piece: refill, cell: cell, kind: .refill,
                                             from: StickerDragPose(scale: fit.scale * 0.35,
                                                                   origin: LineMatchPoint(x: strip.midX, y: strip.midY)),
                                             start: clock))
            }
            if after.isComplete {
                // The ta-da with the cheer; the horn only for a scene that honks (and only once a horn clip ships).
                let horn = StickerPuzzleScenes.scene(for: after.question)?.celebration.horn ?? false
                DispatchQueue.main.asyncAfter(deadline: .now() + StickerPuzzleCoach.cheerAtSeconds) {
                    StickerPuzzleSound.shared.celebrate(horn: horn)
                }
            }
        case .wrongSlot(_, let slot):
            flights.append(StickerFlight(piece: piece, cell: cell, kind: .wrong(slot: slot), from: pose, start: clock))
            StickerPuzzleSound.shared.wobble()
        case .returned:
            flights.append(StickerFlight(piece: piece, cell: cell, kind: .home, from: pose, start: clock))
        case .ignored:
            break
        }
    }

    /// The gesture was lost (the board locked, the system cancelled it, the parent's corner hold): a sticker on the pen
    /// floats home and no drop is recorded; a press on the board does nothing.
    private func cancelPress() {
        let clock = Date().timeIntervalSinceReferenceDate
        if let carried = held {
            flights.removeAll { clock > $0.start + 3 }
            flights.append(StickerFlight(piece: carried.piece, cell: carried.cell, kind: .home,
                                         from: carried.pose(now: clock, reduceMotion: reduceMotion), start: clock))
        }
        press = nil
        pressPoint = nil
        held = nil
    }

    // MARK: Header (Stampy + the line = hear it again; the capsule: the scene over the card; the visa ticket)

    private func fitSize(_ text: String, base: CGFloat, width: CGFloat) -> CGFloat {
        let ems = text.unicodeScalars.reduce(0.0) { $0 + ($1.value >= 0x2E80 ? 1.0 : 0.56) }
        return max(14, min(base, width / CGFloat(max(ems, 1))))
    }

    private var header: some View {
        let prompt = StickerPuzzleCopy.intro(board.question)
        let panel = CatBalanceLayout.headerPrompt
        let capsule = CatBalanceLayout.capsule
        let ticket = CatBalanceLayout.ticket
        let card = StickerPuzzleCopy.shortLabel(board.question.card)
        let sceneTitle = StickerPuzzleScenes.scene(for: board.question)?.titleZh ?? StickerPuzzleCopy.familyTitle
        let scale = metrics.scale
        return ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                var g = context
                g.scaleBy(x: scale, y: scale)
                CatBalanceDrawing.hardPanel(StickerPuzzleDrawing.cg(panel), radius: 22, fill: Color(hex: DesignTokens.Palette.paper),
                                            in: &g)
                CatBalanceDrawing.hardPanel(StickerPuzzleDrawing.cg(capsule), radius: 34, fill: CatBalanceDrawing.capsule, in: &g)
            }
            .frame(width: metrics.u(1280), height: metrics.u(CGFloat(StickerPuzzleLayout.headerBottom + 8)))
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            Button(action: view.onSpeak) {
                HStack(alignment: .center, spacing: metrics.u(12)) {
                    // The official yellow Stampy vehicle-card (CanvasArt), as on the maze: Stampy says, 椰子糖 does.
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
            .accessibilityLabel(StickerPuzzleCopy.hearAgain(prompt))

            VStack(spacing: 0) {
                CanvasText(sceneTitle, size: fitSize(sceneTitle, base: 15, width: 140), weight: 700, color: Color.ink.opacity(0.78))
                CanvasText(card, size: fitSize(card, base: 25, width: 140), weight: 800, color: .ink)
            }
            .frame(width: metrics.u(CGFloat(capsule.width)), height: metrics.u(CGFloat(capsule.height)))
            .canvasPlaced(x: CGFloat(capsule.x), y: CGFloat(capsule.y))
            .allowsHitTesting(false)

            VisaTicketBadge(stars: min(max(view.ticketStars, 1), 3), minutes: max(0, view.pendingMinutes),
                            minutesWord: StickerPuzzleCopy.minutesWord)
                .frame(width: metrics.u(CGFloat(ticket.width)), height: metrics.u(CGFloat(ticket.height)))
                .canvasPlaced(x: CGFloat(ticket.x), y: CGFloat(ticket.y))
                .allowsHitTesting(false)
                .accessibilityLabel(StickerPuzzleCopy.minutesLeft(view.pendingMinutes))
        }
    }
}

// MARK: - Static layers

/// The sky, the board's shadow and the cream tray: drawn only when the light (or the stage size) changes.
private struct StickerPuzzleBackdrop: View, Equatable {
    let lighting: StickerSceneLighting
    @Environment(\.canvasMetrics) private var metrics

    /// Nonisolated (Swift 6): compares only the Sendable light.
    nonisolated static func == (lhs: StickerPuzzleBackdrop, rhs: StickerPuzzleBackdrop) -> Bool {
        lhs.lighting == rhs.lighting
    }

    var body: some View {
        let scale = metrics.scale
        let lighting = self.lighting
        Canvas { canvas, _ in
            var g = canvas
            g.scaleBy(x: scale, y: scale)
            StickerPuzzleDrawing.backdrop(lighting, in: &g)
        }
        .frame(width: scale * 1280, height: scale * 720)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The board's picture with the cream, the watermark and every settled piece in full colour (§4.3): drawn only when the
/// round, its settled pieces or the stage size change, never per frame.
private struct StickerPuzzlePicture: View, Equatable {
    let question: StickerPuzzleQuestion
    let settled: [Int]
    let lighting: StickerSceneLighting
    @Environment(\.canvasMetrics) private var metrics

    /// Nonisolated (Swift 6): compares only the Sendable round, pieces and light.
    nonisolated static func == (lhs: StickerPuzzlePicture, rhs: StickerPuzzlePicture) -> Bool {
        lhs.question == rhs.question && lhs.settled == rhs.settled && lhs.lighting == rhs.lighting
    }

    var body: some View {
        let scale = metrics.scale
        let question = self.question, settled = self.settled, lighting = self.lighting
        let picture = StickerPuzzleArt.picture(for: question)
        Canvas { canvas, _ in
            var g = canvas
            g.scaleBy(x: scale, y: scale)
            let image = picture.map { g.resolve(Image(decorative: $0, scale: 1).interpolation(.high)) }
            StickerPuzzleDrawing.boardPicture(question, settled: settled, picture: image, lighting: lighting, in: &g)
        }
        .frame(width: scale * 1280, height: scale * 720)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Only the board (grown by 8u) and the tray take a touch (`StickerPuzzleLayout.touchAreas`): never the header band
/// (Stampy has its own button) or the parent corner.
private struct StickerPuzzleTouchShape: Shape {
    func path(in rect: CGRect) -> Path {
        let k = rect.width / 1280
        var path = Path()
        for area in StickerPuzzleLayout.touchAreas {
            path.addRect(CGRect(x: area.x * k, y: area.y * k, width: area.width * k, height: area.height * k))
        }
        return path
    }
}

/// Beyond the stage (the TV's overscan margin): the round's soft sky.
private struct StickerPuzzleBleed: View {
    let lighting: StickerSceneLighting

    var body: some View {
        LinearGradient(colors: StickerPuzzleDrawing.skyColours(lighting).map { Color(hex: $0) }, startPoint: .top,
                       endPoint: .bottom)
            .allowsHitTesting(false)
    }
}
