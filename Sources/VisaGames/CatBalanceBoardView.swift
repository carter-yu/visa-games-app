import AppKit
import CoreText
import SwiftUI
import VisaCore

/// 貓貓天平 / Cat Balance (0.43.0; CAT-BALANCE-DESIGN §3–§5, DECISIONS-20261203). Style 1 「繡球花園繪本」 as accepted:
/// samples/01-繡球花園繪本-*.png, drawn from their generator's constants (samples/source/生成畫面.py), which live in
/// `VisaCore.CatBalanceLayout`.
///
/// The standing butterfly cat holds the fulcrum (she never turns); the app's side sits on one pan (numerals or lying
/// cats, never a plus, D5); the child taps lying cats from the café counter onto the other pan (tap first, drag second).
/// The beam tilts by the weight gap and the pans stay level. The equation lives off the balance, above the given pan:
/// 「7 = ?」 / 「1 + 2 = ?」, and the 「?」 becomes the answer once the beam is level and still; the fulcrum then turns mint
/// (it never shows an equals sign). Only 「確認」 (bottom left, 0.43.1) judges the count: a wrong one brings the Think
/// Pause card. Every rule lives in `VisaCore.CatBalanceBoard`: this view draws a snapshot and sends taps, drags and
/// 確認. Nothing is drawn or hittable in the parent corner (x ≥ 1060, y ≥ 560). No text input, no menus.
struct CatBalanceBoardView: View {
    let board: CatBalanceBoard
    let settings: CatBalanceSettings
    let ticketStars: Int
    let pendingMinutes: Int
    /// A wrong 確認's Think Pause (seconds left; 0 = none) and the minutes before it halved the fuel.
    let thinkPauseRemaining: Int
    let fuelBefore: Int
    /// Finished (the success line plays, then the stamp), in a Think Pause or input closed: taps, new drags and 確認 do
    /// nothing.
    let locked: Bool
    /// Stampy / the header line: hear it again.
    let onSpeak: () -> Void
    /// A tap at a stage point (canvas units): the board routes it (counter slot, the child's pan, the given pan).
    let onTap: (LineMatchPoint) -> Void
    /// A press that moved 12u, from where the pen went down: true when a cat went on the stylus.
    let onBeginDrag: (LineMatchPoint) -> Bool
    let onEndDrag: (LineMatchPoint) -> Void
    /// The drag was cut off (the board went away, the system cancelled it): the cat floats back.
    let onCancelDrag: () -> Void
    /// 確認: judge the cats on the child's pan.
    let onConfirm: () -> Void

    var body: some View {
        CanvasStage {
            CatBalanceBleed()
        } content: {
            CatBalanceStageContent(view: self)
        }
        .onAppear(perform: onSpeak)
    }
}

// MARK: - Stage content

private struct CatBalanceStageContent: View {
    let view: CatBalanceBoardView
    @Environment(\.canvasMetrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Where the pen went down (canvas units) and when.
    @State private var pressStart: LineMatchPoint?
    @State private var pressedAt = Date.distantPast
    /// A cat is on the stylus at `stylus`.
    @State private var dragging = false
    @State private var stylus: LineMatchPoint?
    @GestureState private var gestureActive = false

    private var board: CatBalanceBoard { view.board }
    private var lines: CatBalanceLines { CatBalanceLines(kind: board.question.kind) }

    var body: some View {
        let animating = CatBalanceDrawing.isAnimating(board, now: Date().timeIntervalSinceReferenceDate,
                                                      reduceMotion: reduceMotion) || dragging
        let scale = metrics.scale
        let snapshotBoard = board
        let settings = view.settings
        let lines = self.lines
        let held = dragging ? stylus : nil
        let reduce = reduceMotion
        let art = CatBalanceArt.images
        ZStack(alignment: .topLeading) {
            CatBalancePictureBook()
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animating)) { context in
                let now = animating ? context.date.timeIntervalSinceReferenceDate : Date().timeIntervalSinceReferenceDate
                Canvas { canvas, _ in
                    var g = canvas
                    g.scaleBy(x: scale, y: scale)
                    CatBalanceDrawing.scene(CatBalanceDrawing.Snapshot(
                        board: snapshotBoard, settings: settings, lines: lines, now: now, reduceMotion: reduce,
                        held: held, art: art), in: &g)
                }
                .frame(width: scale * 1280, height: scale * 720)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            confirmButton
            header
            touchLayer
            if view.thinkPauseRemaining > 0 {
                // A wrong 確認 (the existing wrong-answer policy): 一架一架數's tray card, which takes every tap until it ends.
                ThinkPauseOverlay(remainingSeconds: view.thinkPauseRemaining, placement: .tray,
                                  minutesBefore: view.fuelBefore, minutesAfter: view.pendingMinutes,
                                  trayLines: lines.pauseCard)
                    .transition(.opacity)
            }
        }
        .frame(width: metrics.u(1280), height: metrics.u(720), alignment: .topLeading)
        .animation(.easeInOut(duration: 0.2), value: view.thinkPauseRemaining > 0)
        .onChange(of: gestureActive) { active in
            // Cancelled by the system (no onEnded): one main-queue turn later, so a real onEnded always runs first.
            guard !active else { return }
            DispatchQueue.main.async { cancelDrag() }
        }
        .onDisappear { cancelDrag() }
    }

    // MARK: Touch (tap first; a press that moves 12u drags)

    private func stagePoint(_ point: CGPoint) -> LineMatchPoint {
        let scale = max(metrics.scale, 0.0001)
        return LineMatchPoint(x: Double(point.x / scale), y: Double(point.y / scale))
    }

    private var touchLayer: some View {
        Color.clear
            .frame(width: metrics.u(1280), height: metrics.u(720))
            .contentShape(CatBalanceTouchShape())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .updating($gestureActive) { _, active, _ in active = true }
                    .onChanged { value in changed(at: stagePoint(value.location), start: stagePoint(value.startLocation)) }
                    .onEnded { value in ended(at: stagePoint(value.location), start: stagePoint(value.startLocation)) }
            )
            .accessibilityElement()
            .accessibilityLabel("\(lines.familyTitle) \(lines.modeTitle(board.question.mode))")
    }

    private func changed(at point: LineMatchPoint, start: LineMatchPoint) {
        if pressStart == nil {
            pressStart = start
            pressedAt = Date()
        }
        if dragging {
            stylus = point
            return
        }
        guard !view.locked, let origin = pressStart, origin.distance(to: point) > CatBalanceBoard.dragThreshold else { return }
        if view.onBeginDrag(origin) {
            dragging = true
            stylus = point
        }
    }

    private func ended(at point: LineMatchPoint, start: LineMatchPoint) {
        defer {
            pressStart = nil
            dragging = false
            stylus = nil
        }
        if dragging {
            view.onEndDrag(point)
            return
        }
        // Moved less than 12u and held less than 0.6 s: a tap, where the pen went down.
        let origin = pressStart ?? start
        guard !view.locked, origin.distance(to: point) <= CatBalanceBoard.dragThreshold,
              Date().timeIntervalSince(pressedAt) < 0.6 else { return }
        view.onTap(origin)
    }

    /// The gesture ended without `onEnded` (the system cancelled it): the press is forgotten first, so the next one starts
    /// fresh even when no cat was lifted; a cat on the stylus floats back.
    private func cancelDrag() {
        pressStart = nil
        guard dragging else { return }
        dragging = false
        stylus = nil
        view.onCancelDrag()
    }

    // MARK: 確認 (Carter, 2026-12-06: 連一連's 完成 face; only it judges the count)

    private var confirmButton: some View {
        let rect = CatBalanceLayout.confirm
        let on = board.canConfirm && !view.locked
        let words = lines.confirmButton
        return Button(action: view.onConfirm) {
            DoneFace(on: on, glow: on, pulse: false, compact: true, title: words.title, subtitle: words.subtitle)
                .frame(width: metrics.u(CGFloat(rect.width)), height: metrics.u(CGFloat(rect.height)))
        }
        .buttonStyle(.plain)
        // Lit once a cat lies on the pan, right count or not. A grey 確認 still answers a tap (an empty pan hears the
        // opening line again; never a miss); only a lock (the finish, a Think Pause) blocks it.
        .disabled(view.locked)
        .canvasPlaced(x: CGFloat(rect.x), y: CGFloat(rect.y))
        .accessibilityLabel(lines.confirmLabel)
    }

    // MARK: Header (Stampy + the line = hear it again; the family capsule; the visa ticket)

    private func fitSize(_ text: String, base: CGFloat, width: CGFloat) -> CGFloat {
        let ems = text.unicodeScalars.reduce(0.0) { $0 + ($1.value >= 0x2E80 ? 1.0 : 0.56) }
        return max(14, min(base, width / CGFloat(max(ems, 1))))
    }

    private var header: some View {
        let prompt = lines.intro(board.question)
        let panel = CatBalanceLayout.headerPrompt
        let capsule = CatBalanceLayout.capsule
        let mode = lines.modeTitle(board.question.mode)
        let ink = Color.ink
        return ZStack(alignment: .topLeading) {
            CatBalanceHardPanel(cornerRadius: 22, fill: Color(hex: DesignTokens.Palette.paper))
                .frame(width: metrics.u(CGFloat(panel.width)), height: metrics.u(CGFloat(panel.height)))
                .canvasPlaced(x: CGFloat(panel.x), y: CGFloat(panel.y))
                .allowsHitTesting(false)

            Button(action: view.onSpeak) {
                HStack(alignment: .center, spacing: metrics.u(12)) {
                    // The official yellow Stampy vehicle-card (CanvasArt), not a new mascot.
                    VectorArtView(artwork: CanvasArt.stampy)
                        .frame(width: metrics.u(82), height: metrics.u(82))
                    CanvasText(prompt.mainText, size: fitSize(prompt.mainText, base: 32, width: 670), weight: 700, color: ink)
                }
                .padding(.leading, metrics.u(14))
                .frame(width: metrics.u(800), height: metrics.u(92), alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .canvasPlaced(x: CGFloat(panel.x), y: CGFloat(panel.y))
            .accessibilityLabel(lines.hearAgain(prompt))

            VStack(spacing: 0) {
                CanvasText(lines.capsuleTop, size: 16, weight: 700, color: ink.opacity(0.78))
                CanvasText(mode, size: fitSize(mode, base: 25, width: 140), weight: 700, color: ink)
            }
            .frame(width: metrics.u(CGFloat(capsule.width)), height: metrics.u(CGFloat(capsule.height)))
            .background(CatBalanceHardPanel(cornerRadius: 34, fill: CatBalanceDrawing.capsule))
            .canvasPlaced(x: CGFloat(capsule.x), y: CGFloat(capsule.y))
            .allowsHitTesting(false)

            CatBalanceTicket(stars: min(max(view.ticketStars, 1), 3), minutes: max(0, view.pendingMinutes),
                             minutesWord: lines.minutesWord)
                .frame(width: metrics.u(CGFloat(CatBalanceLayout.ticket.width)),
                       height: metrics.u(CGFloat(CatBalanceLayout.ticket.height)))
                .canvasPlaced(x: CGFloat(CatBalanceLayout.ticket.x), y: CGFloat(CatBalanceLayout.ticket.y))
                .allowsHitTesting(false)
                .accessibilityLabel(lines.minutesLeft(view.pendingMinutes))
        }
    }
}

/// Only the play area and the counter take a touch (`CatBalanceLayout.touchAreas`): never the header band (Stampy has
/// its own button), the sign, or the parent corner.
private struct CatBalanceTouchShape: Shape {
    func path(in rect: CGRect) -> Path {
        let k = rect.width / 1280
        var path = Path()
        for area in CatBalanceLayout.touchAreas {
            path.addRect(CGRect(x: area.x * k, y: area.y * k, width: area.width * k, height: area.height * k))
        }
        return path
    }
}

/// Style 1's panels: ink outline (4u) and a hard ink shadow 5u down, no blur.
private struct CatBalanceHardPanel: View {
    let cornerRadius: CGFloat
    let fill: Color
    @Environment(\.canvasMetrics) private var metrics

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: metrics.u(cornerRadius), style: .continuous)
        ZStack {
            shape.fill(Color.ink).offset(y: metrics.u(CGFloat(CatBalanceLayout.hardShadow)))
            shape.fill(fill)
            shape.strokeBorder(Color.ink, lineWidth: metrics.u(4))
        }
    }
}

/// The passport-blue visa ticket of the accepted screens: the star stub, a dashed tear line at x 1102, the minutes.
private struct CatBalanceTicket: View {
    let stars: Int
    let minutes: Int
    let minutesWord: String
    @Environment(\.canvasMetrics) private var metrics

    var body: some View {
        let stubWidth = CGFloat(CatBalanceLayout.ticketStubX - CatBalanceLayout.ticket.x)
        ZStack(alignment: .topLeading) {
            CatBalanceTicketShape(stub: stubWidth / CGFloat(CatBalanceLayout.ticket.width))
                .fill(Color.ink)
                .offset(y: metrics.u(CGFloat(CatBalanceLayout.hardShadow)))
            CatBalanceTicketShape(stub: stubWidth / CGFloat(CatBalanceLayout.ticket.width))
                .fill(Color(hex: DesignTokens.Palette.passportBlue))
            CatBalanceTicketShape(stub: stubWidth / CGFloat(CatBalanceLayout.ticket.width))
                .stroke(Color.ink, lineWidth: metrics.u(4))
            Path { p in
                p.move(to: CGPoint(x: metrics.u(stubWidth), y: metrics.u(13)))
                p.addLine(to: CGPoint(x: metrics.u(stubWidth), y: metrics.u(61)))
            }
            .stroke(Color.white.opacity(0.75), style: StrokeStyle(lineWidth: metrics.u(2.5), dash: [metrics.u(4), metrics.u(5)]))
            HStack(spacing: metrics.u(stars == 1 ? 0 : 2)) {
                ForEach(0..<stars, id: \.self) { _ in
                    VectorArtView(artwork: CanvasArt.star)
                        .frame(width: metrics.u(stars == 1 ? 44 : (stars == 2 ? 32 : 23)),
                               height: metrics.u(stars == 1 ? 44 : (stars == 2 ? 32 : 23)))
                }
            }
            .frame(width: metrics.u(stubWidth), height: metrics.u(74))
            HStack(alignment: .lastTextBaseline, spacing: metrics.u(7)) {
                CanvasText("\(minutes)", size: 44, weight: 800, color: .white, lineHeight: 1.0)
                CanvasText(minutesWord, size: 25, weight: 700, color: .white, lineHeight: 1.0)
            }
            .frame(width: metrics.u(220 - stubWidth), height: metrics.u(74))
            .offset(x: metrics.u(stubWidth))
        }
    }
}

/// A rounded ticket with a half-circle notch top and bottom on the tear line.
private struct CatBalanceTicketShape: Shape {
    /// The tear line as a fraction of the width.
    let stub: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = rect.height * 12 / 74
        let notch = rect.height * 8 / 74
        let xs = rect.minX + rect.width * stub
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        p.addLine(to: CGPoint(x: xs - notch, y: rect.minY))
        p.addArc(center: CGPoint(x: xs, y: rect.minY), radius: notch, startAngle: .degrees(180), endAngle: .degrees(0),
                 clockwise: true)
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.minY + r), radius: r, startAngle: .degrees(-90),
                 endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addArc(center: CGPoint(x: rect.maxX - r, y: rect.maxY - r), radius: r, startAngle: .degrees(0),
                 endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: xs + notch, y: rect.maxY))
        p.addArc(center: CGPoint(x: xs, y: rect.maxY), radius: notch, startAngle: .degrees(0), endAngle: .degrees(180),
                 clockwise: true)
        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.maxY - r), radius: r, startAngle: .degrees(90),
                 endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addArc(center: CGPoint(x: rect.minX + r, y: rect.minY + r), radius: r, startAngle: .degrees(180),
                 endAngle: .degrees(270), clockwise: false)
        p.closeSubpath()
        return p
    }
}

// MARK: - Backdrops

/// Beyond the stage (the TV's overscan margin): the picture-book sky, and the meadow under stage y 600.
private struct CatBalanceBleed: View {
    var body: some View {
        GeometryReader { proxy in
            let layout = DesignTokens.stageLayout(screenWidth: Double(proxy.size.width),
                                                  screenHeight: Double(proxy.size.height))
            let meadowTop = CGFloat(layout.originY + 600 * layout.scale)
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [Color(hex: 0xE6EEFA), Color(hex: 0xF3EFF8), Color(hex: 0xF1EEF4)],
                               startPoint: .top, endPoint: .bottom)
                Color(hex: 0xD3E3CD)
                    .frame(height: max(0, proxy.size.height - meadowTop))
                    .offset(y: meadowTop)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .allowsHitTesting(false)
    }
}

/// Style 1's vector picture-book garden (generator `bg_picturebook`): a soft sky, three faint clouds, three hills, a far
/// row of small hydrangeas, big clusters left (behind the sign) and right (above the parent corner), a light haze. No
/// photo. Flowers never enter the parent corner. Static: drawn once per stage size.
private struct CatBalancePictureBook: View {
    @Environment(\.canvasMetrics) private var metrics

    var body: some View {
        let scale = metrics.scale
        Canvas { canvas, _ in
            var g = canvas
            g.scaleBy(x: scale, y: scale)
            CatBalanceDrawing.pictureBook(in: &g)
        }
        .frame(width: metrics.u(1280), height: metrics.u(720))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Art (Resources/CatBalance, bundled by scripts/bundle.sh)

/// The polished clean stickers, loaded once (a missing file draws a plain paw block instead; the game still plays).
@MainActor
enum CatBalanceArt {
    struct Images {
        let mascot: NSImage?
        let lying: NSImage?
        let lyingFlip: NSImage?
    }

    static let images = Images(mascot: load(CatBalanceLayout.stickerNames[0]), lying: load(CatBalanceLayout.stickerNames[1]),
                               lyingFlip: load(CatBalanceLayout.stickerNames[2]))

    private static func load(_ name: String) -> NSImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "CatBalance")
            ?? Bundle.main.url(forResource: name, withExtension: "png") {
            return NSImage(contentsOf: url)
        }
        // `swift run` from the repository root has no app bundle.
        let local = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("Resources/CatBalance/\(name).png")
        return NSImage(contentsOf: local)
    }
}

// MARK: - Drawing (pure functions of a snapshot; canvas units)

enum CatBalanceDrawing {
    static let wood = Color(hex: DesignTokens.Palette.wood)
    static let woodDark = Color(hex: DesignTokens.Palette.woodDark)
    static let panTop = Color(hex: 0xF6D7A8)
    static let stageTop = Color(hex: 0xF1D19F)
    static let counterLip = Color(hex: 0xF3D09E)
    static let cell = Color(hex: 0xFFF1DA)
    static let cellEdge = Color(hex: 0xC99A62)
    static let capsule = Color(hex: 0xE2D9F4)
    static let glowEdge = Color(hex: 0xB98500)
    static let answerFill = Color(hex: 0xD8F4EA)
    static let catHeight = CatBalanceLayout.panCatWidth * 433 / 800

    struct Snapshot {
        let board: CatBalanceBoard
        let settings: CatBalanceSettings
        let lines: CatBalanceLines
        let now: Double
        let reduceMotion: Bool
        /// The stylus while a cat is on it.
        let held: LineMatchPoint?
        let art: CatBalanceArt.Images
    }

    /// Anything moving at `now`: the beam, a cat in the air, a wiggle, paw prints, counting together, the finish.
    static func isAnimating(_ board: CatBalanceBoard, now: Double, reduceMotion: Bool) -> Bool {
        if !board.isStill(at: now) || board.isAirborne { return true }
        if let wiggle = board.wiggle, now - wiggle.startedAt < 1.4 { return true }
        if let flash = board.pawFlash, now - flash.startedAt < CatBalanceBoard.pawFlashSeconds { return true }
        if let demo = board.hintDemoStartedAt, now - demo < demoSeconds(board) + 1 { return true }
        if let done = board.completedAt, now - done < 1.5 { return true }
        // A right 確認 waiting for the beam to settle (a count that only balances waits for 確認, so nothing moves).
        return board.isComplete && board.completedAt == nil
    }

    static func demoSeconds(_ board: CatBalanceBoard) -> Double { 0.6 * Double(board.question.target) + 1.5 }

    // MARK: Scene (generator `compose` order)

    static func scene(_ s: Snapshot, in g: inout GraphicsContext) {
        let board = s.board
        let geometry = board.geometry(at: s.now)
        let balanced = board.showsBalanced(at: s.now)
        let mascot = s.art.mascot.map { g.resolve(Image(nsImage: $0)) }
        let lying = s.art.lying.map { g.resolve(Image(nsImage: $0)) }
        let lyingFlip = s.art.lyingFlip.map { g.resolve(Image(nsImage: $0)) }
        let cats = CatImages(right: lying, left: lyingFlip)
        platform(in: &g)
        mascotLayer(mascot, s, in: &g)
        beam(tilt: geometry.tilt, in: &g)
        for side in CatBalanceSide.allCases { pan(geometry, side: side, in: &g) }
        knob(balanced: balanced, in: &g)
        given(s, geometry: geometry, cats: cats, in: &g)
        childPan(s, geometry: geometry, balanced: balanced, cats: cats, in: &g)
        equation(s, balanced: balanced, in: &g)
        bubble(s, in: &g)
        counter(s, cats: cats, in: &g)
        flights(s, geometry: geometry, cats: cats, in: &g)
        if let held = s.held, let cat = board.heldCat {
            // On the stylus: a little bigger, with a soft shadow; it faces the way it came from.
            let facesLeft = board.places[cat] == .held(origin: .pan) && board.question.childSide == .right
            lyingCat(cats, facingLeft: facesLeft, centreX: held.x, bottomY: held.y + 22, width: 84, shadow: true, in: &g)
        }
    }

    struct CatImages {
        let right: GraphicsContext.ResolvedImage?
        let left: GraphicsContext.ResolvedImage?
    }

    // MARK: Pieces

    /// The little round stage under her feet: x 516–764, top ellipse at y 534, bottom 556.
    static func platform(in g: inout GraphicsContext) {
        var side = Path()
        side.move(to: CGPoint(x: 516, y: 534))
        side.addLine(to: CGPoint(x: 516, y: 547))
        side.addArc(center: CGPoint(x: 640, y: 547), radius: 124, startAngle: .degrees(180), endAngle: .degrees(0),
                    clockwise: true, transform: CGAffineTransform(translationX: 640, y: 547).scaledBy(x: 1, y: 9.0 / 124)
                        .translatedBy(x: -640, y: -547))
        side.addLine(to: CGPoint(x: 764, y: 534))
        side.closeSubpath()
        g.fill(side, with: .color(woodDark))
        g.stroke(side, with: .color(.ink), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        let top = Path(ellipseIn: CGRect(x: 516, y: 525, width: 248, height: 18))
        g.fill(top, with: .color(stageTop))
        g.stroke(top, with: .color(.ink), lineWidth: 3)
    }

    /// The standing butterfly cat (never turns); she hops once when the round is done (not with Reduce Motion).
    static func mascotLayer(_ image: GraphicsContext.ResolvedImage?, _ s: Snapshot, in g: inout GraphicsContext) {
        var hop = 0.0
        if !s.reduceMotion, let done = s.board.completedAt {
            let t = s.now - done
            if t >= 0, t < 0.45 { hop = 18 * sin(Double.pi * t / 0.45) }
        }
        let r = CatBalanceLayout.mascotImage
        let rect = CGRect(x: r.x, y: r.y - hop, width: r.width, height: r.height)
        if let image {
            g.draw(image, in: rect)
        } else {
            let body = Path(roundedRect: rect.insetBy(dx: 40, dy: 30), cornerRadius: 40)
            g.fill(body, with: .color(Color(hex: 0xF7C9DC)))
            g.stroke(body, with: .color(.ink), lineWidth: 4)
        }
    }

    /// The wooden beam, 740 × 20, turned about the fulcrum (positive tilt = the left side down).
    static func beam(tilt: Double, in g: inout GraphicsContext) {
        let p = CatBalanceLayout.pivot
        var layer = g
        layer.translateBy(x: p.x, y: p.y)
        layer.rotate(by: .degrees(-tilt))
        let x = -CatBalanceLayout.beamLength / 2, y = -CatBalanceLayout.beamThickness / 2
        let bar = Path(roundedRect: CGRect(x: x, y: y, width: CatBalanceLayout.beamLength, height: CatBalanceLayout.beamThickness),
                       cornerRadius: 10)
        layer.fill(bar, with: .color(wood))
        layer.stroke(bar, with: .color(.ink), lineWidth: CatBalanceLayout.lineWidth)
        var grain = Path()
        for (from, to, dy) in [(40.0, 230.0, 7.0), (300, 520, 13), (560, 700, 8)] {
            grain.move(to: CGPoint(x: x + from, y: y + dy))
            grain.addLine(to: CGPoint(x: x + to, y: y + dy))
        }
        layer.stroke(grain, with: .color(woodDark.opacity(0.7)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        layer.fill(Path(roundedRect: CGRect(x: x + 12, y: y + 3, width: CatBalanceLayout.beamLength - 24, height: 4),
                        cornerRadius: 2), with: .color(.white.opacity(0.35)))
    }

    /// A pan: its column, the bolt on the beam, and the level wooden pan 64u above the bolt (it never rotates).
    static func pan(_ geometry: CatBalanceGeometry, side: CatBalanceSide, in g: inout GraphicsContext) {
        let post = geometry.postRect(side), hang = geometry.hang(side), rect = geometry.panRect(side)
        let column = Path(roundedRect: CGRect(x: post.x, y: post.y, width: post.width, height: post.height), cornerRadius: 3)
        g.fill(column, with: .color(woodDark))
        g.stroke(column, with: .color(.ink), lineWidth: 3)
        let bolt = Path(ellipseIn: CGRect(x: hang.x - 7.5, y: hang.y - 7.5, width: 15, height: 15))
        g.fill(bolt, with: .color(Color(hex: DesignTokens.Palette.paper)))
        g.stroke(bolt, with: .color(.ink), lineWidth: 3)
        let plate = Path(roundedRect: CGRect(x: rect.x, y: rect.y, width: rect.width, height: rect.height), cornerRadius: 8)
        g.fill(plate, with: .color(wood))
        g.stroke(plate, with: .color(.ink), lineWidth: CatBalanceLayout.lineWidth)
        g.fill(Path(roundedRect: CGRect(x: rect.x + 8, y: rect.y + 3, width: rect.width - 16, height: 4), cornerRadius: 2),
               with: .color(panTop))
        var grain = Path()
        grain.move(to: CGPoint(x: rect.x + 30, y: rect.y + 10.5))
        grain.addLine(to: CGPoint(x: rect.x + 150, y: rect.y + 10.5))
        grain.move(to: CGPoint(x: rect.x + 200, y: rect.y + 11))
        grain.addLine(to: CGPoint(x: rect.x + 340, y: rect.y + 11))
        g.stroke(grain, with: .color(woodDark.opacity(0.6)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
    }

    /// The fulcrum button: paper, mint once level and still. It carries no sign (the equals sign is only in the
    /// equation, D5).
    static func knob(balanced: Bool, in g: inout GraphicsContext) {
        let p = CatBalanceLayout.pivot, r = CatBalanceLayout.knobRadius
        let disc = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
        g.fill(disc, with: .color(Color(hex: CatBalanceLayout.knobFill(balanced: balanced))))
        g.stroke(disc, with: .color(.ink), lineWidth: CatBalanceLayout.lineWidth)
        var shine = g
        shine.translateBy(x: p.x - 8, y: p.y - 9)
        shine.rotate(by: .degrees(-30))
        shine.fill(Path(ellipseIn: CGRect(x: -8, y: -5, width: 16, height: 10)), with: .color(.white.opacity(0.6)))
    }

    /// The given pan: numeral blocks (tap → read + paw prints) or lying cats (tap → counted, badge k); they never move.
    static func given(_ s: Snapshot, geometry: CatBalanceGeometry, cats: CatImages, in g: inout GraphicsContext) {
        let board = s.board, question = board.question, side = question.givenSide
        let centre = geometry.panCentreX(side), surface = geometry.surfaceY(side)
        let facesLeft = side == .right
        switch question.given {
        case .cats(let n):
            for cell in 0..<CatBalanceBoard.catCount where cell >= n {
                paw(at: emptyCellPaw(cell, centre: centre, surface: surface), scale: 0.95, colour: .ink,
                    opacity: cell >= 5 ? 0.105 : 0.15, in: &g)
            }
            let lit = demoCount(s)
            // The back row first, so the front row lies in front of it.
            for cell in (0..<n).sorted(by: { ($0 >= 5 ? 0 : 1, $0) < ($1 >= 5 ? 0 : 1, $1) }) {
                let x = CatBalanceLayout.cellCentreX(cell, panCentreX: centre)
                let bottom = CatBalanceLayout.cellBottomY(cell, surfaceY: surface)
                let counted = board.givenCounted.firstIndex(of: cell).map { $0 + 1 }
                let shown = counted ?? (cell < lit ? cell + 1 : nil)
                if shown != nil {
                    g.fill(Path(ellipseIn: CGRect(x: x - 42, y: bottom - 46, width: 84, height: 56)),
                           with: .radialGradient(Gradient(colors: [Color(hex: DesignTokens.Palette.sunny).opacity(0.7),
                                                                    Color(hex: DesignTokens.Palette.sunny).opacity(0)]),
                                                  center: CGPoint(x: x, y: bottom - 18), startRadius: 0, endRadius: 44))
                }
                lyingCat(cats, facingLeft: facesLeft, centreX: x, bottomY: bottom, width: CatBalanceLayout.panCatWidth,
                         shadow: true, wiggle: finishWiggle(s), in: &g)
                if let shown { badge(shown, at: CGPoint(x: x, y: bottom - 46), in: &g) }
            }
        case .numeral, .sum:
            let blocks = CatBalanceLayout.numeralBlocks(question.given.numerals, panCentreX: centre, surfaceY: surface)
            for block in blocks { numeral(block, in: &g) }
            // Paw prints under a tapped numeral (1.5 s), or one by one while counting together.
            var shown: [LineMatchPoint] = []
            if let flash = board.pawFlash, s.now - flash.startedAt < CatBalanceBoard.pawFlashSeconds,
               blocks.indices.contains(flash.index) {
                shown += CatBalanceLayout.pawCentres(blocks[flash.index], surfaceY: surface)
            }
            let lit = demoCount(s)
            if lit > 0 {
                let all = blocks.flatMap { CatBalanceLayout.pawCentres($0, surfaceY: surface) }
                shown += all.prefix(lit)
            }
            for point in shown { paw(at: point, scale: 0.75, colour: glowEdge, opacity: 0.9, in: &g) }
        }
    }

    /// Counting together (hint level 2): how many given things are lit at `now` (one every 0.6 s).
    static func demoCount(_ s: Snapshot) -> Int {
        guard let start = s.board.hintDemoStartedAt, !s.board.isComplete else { return 0 }
        let t = s.now - start
        guard t >= 0, t < demoSeconds(s.board) else { return 0 }
        return min(s.board.question.target, Int(t / 0.6) + 1)
    }

    /// The child's pan: ten faint paw-print cells (the next one glows), the cats lying there, facing the mascot.
    static func childPan(_ s: Snapshot, geometry: CatBalanceGeometry, balanced: Bool, cats: CatImages,
                         in g: inout GraphicsContext) {
        let board = s.board, side = board.question.childSide
        let centre = geometry.panCentreX(side), surface = geometry.surfaceY(side)
        let order = board.panOrder
        let next = order.count
        for cell in 0..<CatBalanceBoard.catCount where cell >= order.count || board.landedCat(inCell: cell) == nil {
            let point = emptyCellPaw(cell, centre: centre, surface: surface)
            if cell == next, !balanced, next < CatBalanceBoard.catCount {
                let x = CatBalanceLayout.cellCentreX(cell, panCentreX: centre)
                let bottom = CatBalanceLayout.cellBottomY(cell, surfaceY: surface)
                g.fill(Path(ellipseIn: CGRect(x: x - 44, y: point.y - 32, width: 88, height: 64)),
                       with: .radialGradient(Gradient(stops: [
                           .init(color: Color(hex: DesignTokens.Palette.sunny).opacity(0.75), location: 0),
                           .init(color: Color(hex: DesignTokens.Palette.sunny).opacity(0.28), location: 0.6),
                           .init(color: Color(hex: DesignTokens.Palette.sunny).opacity(0), location: 1)]),
                           center: CGPoint(x: x, y: point.y), startRadius: 0, endRadius: 44))
                g.stroke(Path(roundedRect: CGRect(x: x - 31, y: bottom - 40, width: 62, height: 38), cornerRadius: 12),
                         with: .color(glowEdge.opacity(0.75)), style: StrokeStyle(lineWidth: 2.5, dash: [6, 5]))
                paw(at: point, scale: 1.05, colour: glowEdge, opacity: 0.8, in: &g)
            } else {
                paw(at: point, scale: cell >= 5 ? 0.9 : 0.95, colour: .ink, opacity: cell >= 5 ? 0.105 : 0.15, in: &g)
            }
        }
        // The back row first, so the front row lies in front of it.
        let landed = (0..<CatBalanceBoard.catCount).compactMap { cell in board.landedCat(inCell: cell).map { (cell, $0) } }
            .sorted { ($0.0 >= 5 ? 0 : 1, $0.0) < ($1.0 >= 5 ? 0 : 1, $1.0) }
        let wiggleCell: Int? = {
            if case .panCell(let cell)? = board.wiggle?.target { return cell }
            return nil
        }()
        for (cell, _) in landed {
            let x = CatBalanceLayout.cellCentreX(cell, panCentreX: centre)
            let bottom = CatBalanceLayout.cellBottomY(cell, surfaceY: surface)
            var angle = finishWiggle(s)
            if cell == wiggleCell, let wiggle = board.wiggle { angle += hintWiggle(since: wiggle.startedAt, s) }
            lyingCat(cats, facingLeft: side == .right, centreX: x, bottomY: bottom, width: CatBalanceLayout.panCatWidth,
                     shadow: true, wiggle: angle, in: &g)
        }
    }

    /// Where an empty cell's faint paw print sits (generator `kid_pan`).
    static func emptyCellPaw(_ cell: Int, centre: Double, surface: Double) -> LineMatchPoint {
        LineMatchPoint(x: CatBalanceLayout.cellCentreX(cell, panCentreX: centre),
                       y: CatBalanceLayout.cellBottomY(cell, surfaceY: surface) - catHeight / 2 + 1)
    }

    /// Both pans' ears wiggle once when the round is done (a small rock; none with Reduce Motion).
    static func finishWiggle(_ s: Snapshot) -> Double {
        guard !s.reduceMotion, let done = s.board.completedAt else { return 0 }
        let t = s.now - done
        guard t >= 0, t < 0.8 else { return 0 }
        return 3 * sin(Double.pi * 2 * t / 0.4)
    }

    /// A level-1 hint's cat rocks for 1.2 s (with Reduce Motion it only glows).
    static func hintWiggle(since start: Double, _ s: Snapshot) -> Double {
        guard !s.reduceMotion else { return 0 }
        let t = s.now - start
        guard t >= 0, t < 1.2 else { return 0 }
        return 6 * sin(Double.pi * 2 * t / 0.3) * (1 - t / 1.2)
    }

    /// The off-balance equation card over the given pan (D5): 「n = ?」 / 「a + b = ?」, the answer once level and still.
    static func equation(_ s: Snapshot, balanced: Bool, in g: inout GraphicsContext) {
        let question = s.board.question
        guard let frame = CatBalanceLayout.equationFrame(question, tilt: s.board.targetTilt) else { return }
        let equation = CatBalanceLayout.equation(question, balanced: balanced)
        let card = CGRect(x: frame.x, y: frame.y, width: frame.width, height: frame.height)
        hardPanel(card, radius: 20, fill: .white, in: &g)
        for (token, slot) in CatBalanceLayout.equationSlots(equation, question: question, frame: frame) {
            let rect = CGRect(x: slot.x, y: slot.y, width: slot.width, height: slot.height)
            let centre = CGPoint(x: rect.midX, y: frame.y + frame.height / 2)
            var ink = Color.ink
            switch token {
            case .unknown:
                let box = Path(roundedRect: rect, cornerRadius: 9)
                g.fill(box, with: .color(.white.opacity(0.7)))
                g.stroke(box, with: .color(Color.ink.opacity(0.55)), style: StrokeStyle(lineWidth: 2.5, dash: [5, 4]))
                ink = Color.ink.opacity(0.7)
            case .answer:
                let box = Path(roundedRect: rect, cornerRadius: 9)
                g.fill(box, with: .color(answerFill))
                g.stroke(box, with: .color(Color(hex: DesignTokens.Palette.mint)), lineWidth: 3)
            default:
                break
            }
            g.draw(Text(token.text).font(CanvasFont.font(size: CGFloat(CatBalanceLayout.equationFontSize), weight: 800))
                .foregroundColor(ink), at: centre, anchor: .center)
        }
    }

    /// The count bubble over the child's pan (讀數 on): 「4 four」, the word with 加英文 (always on the English cards).
    static func bubble(_ s: Snapshot, in g: inout GraphicsContext) {
        let count = s.board.childWeight
        guard s.settings.countVoice, count > 0 else { return }
        let r = CatBalanceLayout.bubbleRect(childSide: s.board.question.childSide)
        let rect = CGRect(x: r.x, y: r.y, width: r.width, height: r.height)
        let tail = CGFloat(CatBalanceLayout.bubbleTail)
        var path = Path(roundedRect: rect, cornerRadius: 22)
        var pointer = Path()
        pointer.move(to: CGPoint(x: rect.midX - 11, y: rect.maxY - 2))
        pointer.addLine(to: CGPoint(x: rect.midX, y: rect.maxY + tail))
        pointer.addLine(to: CGPoint(x: rect.midX + 11, y: rect.maxY - 2))
        pointer.closeSubpath()
        path.addPath(pointer)
        var shadow = g
        shadow.translateBy(x: 0, y: CatBalanceLayout.hardShadow)
        shadow.fill(path, with: .color(.ink))
        g.fill(path, with: .color(.white))
        g.stroke(Path(roundedRect: rect, cornerRadius: 22), with: .color(.ink), lineWidth: CatBalanceLayout.lineWidth)
        var tailLine = Path()
        tailLine.move(to: CGPoint(x: rect.midX - 11, y: rect.maxY))
        tailLine.addLine(to: CGPoint(x: rect.midX, y: rect.maxY + tail))
        tailLine.addLine(to: CGPoint(x: rect.midX + 11, y: rect.maxY))
        g.fill(Path(CGRect(x: rect.midX - 9, y: rect.maxY - 3, width: 18, height: 4)), with: .color(.white))
        g.stroke(tailLine, with: .color(.ink), style: StrokeStyle(lineWidth: CatBalanceLayout.lineWidth, lineJoin: .round))
        let words = s.lines.bubble(count, addEnglish: s.settings.english)
        var text = Text(words.digit).font(CanvasFont.font(size: 42, weight: 800)).foregroundColor(.ink)
        if let word = words.word {
            text = text + Text(" " + word).font(CanvasFont.font(size: 28, weight: 700))
                .foregroundColor(Color(hex: DesignTokens.Palette.passportBlue))
        }
        g.draw(text, at: CGPoint(x: rect.midX, y: rect.midY + 2), anchor: .center)
    }

    /// The café counter: ten 112 × 62 slots in two rows of five; each counter cat faces right.
    static func counter(_ s: Snapshot, cats: CatImages, in g: inout GraphicsContext) {
        let board = s.board
        let tray = CatBalanceLayout.tray
        hardPanel(CGRect(x: tray.x, y: tray.y, width: tray.width, height: tray.height), radius: 16, fill: wood, in: &g)
        g.fill(Path(roundedRect: CGRect(x: tray.x + 10, y: tray.y + 3, width: tray.width - 20, height: 7), cornerRadius: 3.5),
               with: .color(counterLip))
        let wiggleSlot: Int? = {
            if case .traySlot(let slot)? = board.wiggle?.target { return slot }
            return nil
        }()
        for slot in 0..<CatBalanceLayout.traySlotCount {
            let r = CatBalanceLayout.traySlotRect(slot)
            let inner = Path(roundedRect: CGRect(x: r.x + 4, y: r.y + 4, width: 104, height: 54), cornerRadius: 12)
            g.fill(inner, with: .color(cell))
            g.stroke(inner, with: .color(cellEdge), lineWidth: 2)
            let bottom = CatBalanceLayout.trayCatBottomCentre(slot)
            if board.catInTray(slot: slot) != nil {
                if slot == wiggleSlot, let wiggle = board.wiggle, s.now - wiggle.startedAt < 1.4 {
                    g.fill(Path(ellipseIn: CGRect(x: r.x - 4, y: r.y - 8, width: r.width + 8, height: r.height + 12)),
                           with: .radialGradient(Gradient(colors: [Color(hex: DesignTokens.Palette.sunny).opacity(0.7),
                                                                    Color(hex: DesignTokens.Palette.sunny).opacity(0)]),
                                                  center: CGPoint(x: r.midX, y: r.midY), startRadius: 0, endRadius: 64))
                }
                let angle = slot == wiggleSlot ? (board.wiggle.map { hintWiggle(since: $0.startedAt, s) } ?? 0) : 0
                g.fill(Path(ellipseIn: CGRect(x: bottom.x + 2 - 44, y: bottom.y - 2 - 4.5, width: 88, height: 9)),
                       with: .color(Color.ink.opacity(0.2)))
                lyingCat(cats, facingLeft: false, centreX: bottom.x, bottomY: bottom.y, width: CatBalanceLayout.trayCatWidth,
                         shadow: false, wiggle: angle, in: &g)
            } else {
                g.stroke(Path(roundedRect: CGRect(x: r.x + 9, y: r.y + 9, width: 94, height: 44), cornerRadius: 10),
                         with: .color(cellEdge.opacity(0.35)), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                paw(at: LineMatchPoint(x: r.x + 56, y: r.y + 31), scale: 1, colour: .ink, opacity: 0.19, in: &g)
            }
        }
    }

    /// Cats in the air: a 0.35 s arc that shrinks 100u → 66u onto the pan (back again to the counter), or with Reduce
    /// Motion a straight 0.15 s glide. A cat on its way weighs nothing.
    static func flights(_ s: Snapshot, geometry: CatBalanceGeometry, cats: CatImages, in g: inout GraphicsContext) {
        let board = s.board
        for place in board.places {
            switch place {
            case .flying(let cell, let from, let start, let lands):
                let side = board.question.childSide
                let to = board.cellPoint(cell, side: side, geometry: geometry)
                let width0 = from.y > CatBalanceLayout.tray.y ? CatBalanceLayout.trayCatWidth : 84
                flight(cats, from: from, to: to, start: start, lands: lands, width0: width0,
                       width1: CatBalanceLayout.panCatWidth, facingLeft: side == .right, s, in: &g)
            case .returning(let slot, let from, let start, let lands):
                flight(cats, from: from, to: board.trayPoint(slot), start: start, lands: lands,
                       width0: from.y > CatBalanceLayout.tray.y ? CatBalanceLayout.trayCatWidth : CatBalanceLayout.panCatWidth,
                       width1: CatBalanceLayout.trayCatWidth, facingLeft: false, s, in: &g)
            default:
                continue
            }
        }
    }

    static func flight(_ cats: CatImages, from: LineMatchPoint, to: LineMatchPoint, start: Double, lands: Double,
                       width0: Double, width1: Double, facingLeft: Bool, _ s: Snapshot, in g: inout GraphicsContext) {
        let u = max(0, min(1, (s.now - start) / max(lands - start, 0.001)))
        let eased = u * u * (3 - 2 * u)
        let arc = s.reduceMotion ? 0 : 80 * sin(Double.pi * u)
        let x = from.x + (to.x - from.x) * eased
        let y = from.y + (to.y - from.y) * eased - arc
        var layer = g
        if s.reduceMotion { layer.opacity = 0.4 + 0.6 * u }
        lyingCat(cats, facingLeft: facingLeft, centreX: x, bottomY: y, width: width0 + (width1 - width0) * eased,
                 shadow: false, in: &layer)
    }

    // MARK: Shared shapes

    /// A lying cat sticker whose outline touches down at (`centreX`, `bottomY`), `width` wide (the cat frame).
    static func lyingCat(_ cats: CatImages, facingLeft: Bool, centreX: Double, bottomY: Double, width: Double,
                         shadow: Bool, wiggle: Double = 0, in g: inout GraphicsContext) {
        if shadow {
            g.fill(Path(ellipseIn: CGRect(x: centreX + 2 - width * 0.44, y: bottomY - 1 - 3.5, width: width * 0.88, height: 7)),
                   with: .color(Color.ink.opacity(0.18)))
        }
        let r = CatBalanceLayout.lyingCatImageRect(centreX: centreX, bottomY: bottomY, width: width)
        var layer = g
        if wiggle != 0 {
            layer.translateBy(x: centreX, y: bottomY)
            layer.rotate(by: .degrees(wiggle))
            layer.translateBy(x: -centreX, y: -bottomY)
        }
        let rect = CGRect(x: r.x, y: r.y, width: r.width, height: r.height)
        if let image = facingLeft ? cats.left : cats.right {
            layer.draw(image, in: rect)
        } else {
            // No sticker bundled: a plain paw block of the same footprint, so the game still plays.
            let block = Path(roundedRect: CGRect(x: centreX - width / 2, y: bottomY - width * 0.5, width: width,
                                                 height: width * 0.5), cornerRadius: width * 0.18)
            layer.fill(block, with: .color(Color(hex: 0xC9CCD6)))
            layer.stroke(block, with: .color(.ink), lineWidth: 3)
            paw(at: LineMatchPoint(x: centreX, y: bottomY - width * 0.25), scale: width / 80, colour: .ink, opacity: 0.6,
                in: &layer)
        }
    }

    /// A chunky numeral block: the glyph is the block (Baloo 2 ExtraBold scaled to H(n)), its solid thickness below in the
    /// darker colour, a 5u ink outline, the face lit from the top. Colour is never the only difference: so is the size.
    static func numeral(_ block: CatBalanceNumeralBlock, in g: inout GraphicsContext) {
        guard let outline = glyphPath("\(block.value)", in: CGRect(x: block.glyph.x, y: block.glyph.y,
                                                                   width: block.glyph.width, height: block.glyph.height)) else {
            return
        }
        let colours = CatBalanceLayout.numeralColours(block.value)
        let side = Color(hex: colours.side)
        let edge = StrokeStyle(lineWidth: 2 * CatBalanceLayout.numeralStroke, lineJoin: .round)
        var depth = Int(block.thickness)
        while depth > 0 {
            let layer = outline.applying(CGAffineTransform(translationX: 0, y: CGFloat(depth)))
            g.fill(layer, with: .color(side))
            g.stroke(layer, with: .color(side), style: edge)
            depth -= 1
        }
        g.stroke(outline, with: .color(.ink), style: edge)
        g.fill(outline, with: .linearGradient(
            Gradient(stops: [.init(color: Color(hex: colours.highlight), location: 0),
                             .init(color: Color(hex: colours.face), location: 0.55)]),
            startPoint: CGPoint(x: block.glyph.midX, y: block.glyph.y),
            endPoint: CGPoint(x: block.glyph.midX, y: block.glyph.maxY)))
    }

    /// The glyphs of `text` (Baloo 2 ExtraBold; the system's heaviest rounded face if the font is missing), laid out with
    /// their advances and scaled so their ink fills `rect` exactly.
    static func glyphPath(_ text: String, in rect: CGRect) -> Path? {
        let font: CTFont = CanvasFont.isAvailable
            ? CTFontCreateWithName("Baloo2-ExtraBold" as CFString, 200, nil)
            : NSFont.systemFont(ofSize: 200, weight: .black) as CTFont
        let path = CGMutablePath()
        var x: CGFloat = 0
        for unit in text.utf16 {
            var character = unit
            var glyph: CGGlyph = 0
            guard CTFontGetGlyphsForCharacters(font, &character, &glyph, 1) else { return nil }
            if let shape = CTFontCreatePathForGlyph(font, glyph, nil) {
                path.addPath(shape, transform: CGAffineTransform(translationX: x, y: 0))
            }
            var advance = CGSize.zero
            CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, &advance, 1)
            x += advance.width
        }
        let bounds = path.boundingBoxOfPath
        guard bounds.width > 0, bounds.height > 0 else { return nil }
        let sx = rect.width / bounds.width, sy = rect.height / bounds.height
        // Font space is y-up: flip it so the glyph's top lands on the rect's top.
        let fit = CGAffineTransform(a: sx, b: 0, c: 0, d: -sy, tx: rect.minX - bounds.minX * sx, ty: rect.minY + bounds.maxY * sy)
        return Path(path).applying(fit)
    }

    static func hardPanel(_ rect: CGRect, radius: CGFloat, fill: Color, in g: inout GraphicsContext) {
        let shape = Path(roundedRect: rect, cornerRadius: radius)
        g.fill(shape.applying(CGAffineTransform(translationX: 0, y: CatBalanceLayout.hardShadow)), with: .color(.ink))
        g.fill(shape, with: .color(fill))
        g.stroke(shape, with: .color(.ink), lineWidth: CatBalanceLayout.lineWidth)
    }

    /// The counting badge over a given cat: 1, 2, 3 … as it is counted.
    static func badge(_ k: Int, at point: CGPoint, in g: inout GraphicsContext) {
        let disc = Path(ellipseIn: CGRect(x: point.x - 14, y: point.y - 14, width: 28, height: 28))
        g.fill(disc, with: .color(Color(hex: DesignTokens.Palette.sunny)))
        g.stroke(disc, with: .color(.ink), lineWidth: 3)
        g.draw(Text("\(k)").font(CanvasFont.font(size: 18, weight: 800)).foregroundColor(.ink), at: point, anchor: .center)
    }

    /// The paw print (generator `#paw`): a pad and four toes, about 24 × 21 at scale 1.
    static func paw(at point: LineMatchPoint, scale: Double, colour: Color, opacity: Double, in g: inout GraphicsContext) {
        var shape = Path()
        shape.move(to: CGPoint(x: 0, y: 1.5))
        shape.addCurve(to: CGPoint(x: -7.5, y: 10.5), control1: CGPoint(x: -6.5, y: 1.5), control2: CGPoint(x: -9.5, y: 7.5))
        shape.addCurve(to: CGPoint(x: 0, y: 11.8), control1: CGPoint(x: -5.5, y: 13.2), control2: CGPoint(x: -2.5, y: 11.8))
        shape.addCurve(to: CGPoint(x: 7.5, y: 10.5), control1: CGPoint(x: 2.5, y: 11.8), control2: CGPoint(x: 5.5, y: 13.2))
        shape.addCurve(to: CGPoint(x: 0, y: 1.5), control1: CGPoint(x: 9.5, y: 7.5), control2: CGPoint(x: 6.5, y: 1.5))
        shape.closeSubpath()
        for (x, y, rx, ry, angle) in [(-9.2, -2.6, 2.9, 3.6, -24.0), (-3.4, -7.4, 3.0, 3.9, -8.0), (3.4, -7.4, 3.0, 3.9, 8.0),
                                      (9.2, -2.6, 2.9, 3.6, 24.0)] {
            let toe = Path(ellipseIn: CGRect(x: -rx, y: -ry, width: 2 * rx, height: 2 * ry))
                .applying(CGAffineTransform(rotationAngle: angle * Double.pi / 180).concatenating(
                    CGAffineTransform(translationX: x, y: y)))
            shape.addPath(toe)
        }
        let placed = shape.applying(CGAffineTransform(scaleX: scale, y: scale)
            .concatenating(CGAffineTransform(translationX: point.x, y: point.y)))
        g.fill(placed, with: .color(colour.opacity(opacity)))
    }

    // MARK: Picture-book garden (generator `bg_picturebook`, seed 11)

    static func pictureBook(in g: inout GraphicsContext) {
        g.fill(Path(CGRect(x: 0, y: 0, width: 1280, height: 720)), with: .linearGradient(
            Gradient(stops: [.init(color: Color(hex: 0xE6EEFA), location: 0), .init(color: Color(hex: 0xF3EFF8), location: 0.62),
                             .init(color: Color(hex: 0xF1EEF4), location: 1)]),
            startPoint: CGPoint(x: 640, y: 0), endPoint: CGPoint(x: 640, y: 720)))
        for (cx, cy, scale) in [(96.0, 300.0, 0.9), (1196, 212, 0.62), (430, 238, 0.55)] {
            var cloud = Path()
            for (x, y, rx, ry) in [(0.0, 0.0, 58.0, 20.0), (-26, -12, 28, 20), (18, -18, 32, 24)] {
                cloud.addEllipse(in: CGRect(x: cx + (x - rx) * scale, y: cy + (y - ry) * scale, width: 2 * rx * scale,
                                            height: 2 * ry * scale))
            }
            g.fill(cloud, with: .color(.white.opacity(0.55)))
        }
        let hills: [([CGPoint], UInt32)] = [
            ([CGPoint(x: 0, y: 500), CGPoint(x: 180, y: 452), CGPoint(x: 360, y: 470), CGPoint(x: 520, y: 488),
              CGPoint(x: 700, y: 508), CGPoint(x: 860, y: 452), CGPoint(x: 1040, y: 462), CGPoint(x: 1150, y: 468),
              CGPoint(x: 1230, y: 484), CGPoint(x: 1280, y: 478)], 0xDDE8D8),
            ([CGPoint(x: 0, y: 548), CGPoint(x: 200, y: 520), CGPoint(x: 420, y: 540), CGPoint(x: 640, y: 546),
              CGPoint(x: 860, y: 552), CGPoint(x: 1060, y: 516), CGPoint(x: 1280, y: 530)], 0xD2E3CC),
            ([CGPoint(x: 0, y: 600), CGPoint(x: 260, y: 580), CGPoint(x: 520, y: 600), CGPoint(x: 760, y: 598),
              CGPoint(x: 980, y: 596), CGPoint(x: 1140, y: 584), CGPoint(x: 1280, y: 592)], 0xC9DDC2)]
        for (points, colour) in hills {
            var hill = Path()
            hill.move(to: points[0])
            var index = 1
            while index + 2 < points.count {
                hill.addCurve(to: points[index + 2], control1: points[index], control2: points[index + 1])
                index += 3
            }
            hill.addLine(to: CGPoint(x: 1280, y: 720))
            hill.addLine(to: CGPoint(x: 0, y: 720))
            hill.closeSubpath()
            g.fill(hill, with: .color(Color(hex: colour)))
        }
        var flowers = g
        // Nothing in the parent corner (x ≥ 1060, y ≥ 560): the flowers are clipped out of it.
        var open = Path()
        open.move(to: CGPoint(x: 0, y: 0))
        open.addLine(to: CGPoint(x: 1280, y: 0))
        open.addLine(to: CGPoint(x: 1280, y: 560))
        open.addLine(to: CGPoint(x: 1060, y: 560))
        open.addLine(to: CGPoint(x: 1060, y: 720))
        open.addLine(to: CGPoint(x: 0, y: 720))
        open.closeSubpath()
        flowers.clip(to: open)
        var rng = CatBalanceGardenRNG(seed: 11)
        let far: [[UInt32]] = [[0xB7C1E6, 0xC9D1F0, 0xD6DCF4, 0xE1E5F7], [0xC7B9E6, 0xD5CAEE, 0xE0D7F3, 0xEAE3F7]]
        var k = 0
        for x in stride(from: 20.0, to: 1300, by: 74) {
            defer { k += 1 }
            if x > 470, x < 810 { continue }
            let y = 505 + 10 * sin(x / 90)
            hydrangea(&rng, centre: CGPoint(x: x, y: y), radius: 24 + Double(k % 3) * 4, palette: far[k % 2],
                      leaf: 0xBCD3B7, leaves: [165, 200], floret: 5.2, stroke: nil, in: &flowers)
        }
        let blue: [UInt32] = [0x7F95D6, 0x93A8E2, 0xA9BAEA, 0xC4D0F2]
        let purple: [UInt32] = [0x9C86D3, 0xB09DDD, 0xC3B3E6, 0xD7CBEF]
        for (x, y, r, palette) in [(34.0, 420.0, 52.0, blue), (92, 486, 44, purple), (24, 540, 46, purple), (110, 568, 40, blue),
                                   (40, 640, 54, blue)] {
            hydrangea(&rng, centre: CGPoint(x: x, y: y), radius: r, palette: palette, leaf: 0x93BC8E, leaves: nil,
                      floret: 7, stroke: 0x5E6FB0, in: &flowers)
        }
        for (x, y, r, palette) in [(1250.0, 384.0, 50.0, purple), (1196, 446, 42, blue), (1254, 488, 44, blue)] {
            hydrangea(&rng, centre: CGPoint(x: x, y: y), radius: r, palette: palette, leaf: 0x93BC8E, leaves: [150, 190, 230],
                      floret: 7, stroke: 0x5E6FB0, in: &flowers)
        }
        // A soft haze keeps the garden low-contrast behind the numbers.
        g.fill(Path(CGRect(x: 0, y: 0, width: 1280, height: 720)), with: .color(.white.opacity(0.22)))
    }

    /// One hydrangea: leaves behind, a dome, then many four-petal florets lit from the top left.
    static func hydrangea(_ rng: inout CatBalanceGardenRNG, centre: CGPoint, radius r: Double, palette: [UInt32], leaf: UInt32,
                          leaves fixed: [Double]?, floret: Double, stroke: UInt32?, in g: inout GraphicsContext) {
        let angles = fixed ?? (0..<3).map { _ in rng.uniform(100, 260) }
        for angle in angles {
            let rad = angle * Double.pi / 180
            var shape = Path()
            shape.move(to: .zero)
            shape.addCurve(to: CGPoint(x: 42, y: 0), control1: CGPoint(x: 9, y: -11), control2: CGPoint(x: 27, y: -13))
            shape.addCurve(to: .zero, control1: CGPoint(x: 27, y: 13), control2: CGPoint(x: 9, y: 11))
            let s = r / 38
            let placed = shape.applying(CGAffineTransform(scaleX: s, y: s)
                .concatenating(CGAffineTransform(rotationAngle: rad))
                .concatenating(CGAffineTransform(translationX: centre.x + r * 0.55 * cos(rad), y: centre.y + r * 0.55 * sin(rad))))
            g.fill(placed, with: .color(Color(hex: leaf)))
        }
        g.fill(Path(ellipseIn: CGRect(x: centre.x - r * 0.96, y: centre.y - r * 0.96, width: r * 1.92, height: r * 1.92)),
               with: .color(Color(hex: palette[0])))
        let count = Int((r / floret) * (r / floret) * 1.9) + 6
        var florets: [(y: Double, x: Double, colour: UInt32, rotation: Double, scale: Double)] = []
        for _ in 0..<count {
            let a = rng.next() * 2 * Double.pi
            let d = r * 0.93 * rng.next().squareRoot()
            let x = centre.x + d * cos(a), y = centre.y + d * sin(a)
            let light = -((x - centre.x) + (y - centre.y)) / (2 * r) + rng.uniform(-0.25, 0.25)
            let index = min(light < -0.15 ? 1 : (light < 0.2 ? 2 : 3), palette.count - 1)
            florets.append((y, x, palette[index], rng.uniform(0, 90), floret / 8.5 * rng.uniform(0.85, 1.15)))
        }
        florets.sort { ($0.y, $0.x) < ($1.y, $1.x) }
        var petals = Path()
        for (x, y, rx, ry) in [(0.0, -4.4, 3.9, 4.5), (4.4, 0, 4.5, 3.9), (0, 4.4, 3.9, 4.5), (-4.4, 0, 4.5, 3.9)] {
            petals.addEllipse(in: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry))
        }
        let eye = Path(ellipseIn: CGRect(x: -1.5, y: -1.5, width: 3, height: 3))
        for one in florets {
            let place = CGAffineTransform(scaleX: one.scale, y: one.scale)
                .concatenating(CGAffineTransform(rotationAngle: one.rotation * Double.pi / 180))
                .concatenating(CGAffineTransform(translationX: one.x, y: one.y))
            let shape = petals.applying(place)
            g.fill(shape, with: .color(Color(hex: one.colour)))
            if let stroke { g.stroke(shape, with: .color(Color(hex: stroke).opacity(0.45)), lineWidth: 0.9) }
            g.fill(eye.applying(place), with: .color(.white.opacity(0.75)))
        }
    }
}

/// A small deterministic generator for the garden (the same flowers on every launch).
struct CatBalanceGardenRNG {
    private var state: UInt64

    init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 }

    /// In [0, 1).
    mutating func next() -> Double {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        z ^= z >> 31
        return Double(z >> 11) / Double(1 << 53)
    }

    mutating func uniform(_ low: Double, _ high: Double) -> Double { low + (high - low) * next() }
}
