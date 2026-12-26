import AppKit
import SwiftUI
import VisaCore

// 椰子糖貼紙拼圖 drawing (sticker puzzle design §4.3–§4.5, §5.1, §5.7, §5.8; Carter's decisions 1, 2 and 5 of 2026-12-23):
// pure functions of a snapshot, in stage units (the canvas is scaled to the 1280 × 720 stage first). The board shows the
// whole scene; inside the outline every empty space shows the cream fill, a faint watermark of its own part of the picture
// and a clear dark number; every placed piece is the picture itself, all of them through one path so abutting pieces
// leave no seam. Stickers wear a white die-cut border with a thin ink line, a soft shadow and, in the tray, the same
// number in red on a white badge outside the die-cut. Six stickers are in view; the rest wait in a small fanned stack of
// sticker backs (no numbers). The finished picture keeps faint white facet lines, like a real sticker book, and comes
// alive: the subject squash-hops (or drives over the variant's plate), its headlights glow, petals or little stars appear
// and 椰子糖 hops into the tray; every shape of that time comes from `StickerPuzzleCoach`. Nothing is drawn in the parent
// corner (x ≥ 1060, y ≥ 560).

/// A sticker on the pen: the grip under the pen tip, growing from its tray size to board size in 0.18 s (§4.7).
struct StickerHeld: Equatable {
    let piece: Int
    let cell: Int
    /// Piece-local scene units, inside the piece.
    let grip: StickerPoint
    let lead: LineMatchPoint
    let trayScale: Double
    let pickedAt: Double
    /// Clamped to `StickerPuzzleLayout.dragBounds`, never in the parent corner.
    var pen: LineMatchPoint

    func pose(now: Double, reduceMotion: Bool) -> StickerDragPose {
        StickerDragMath.pose(pen: pen, grip: grip, lead: lead, trayScale: trayScale, boardScale: StickerPuzzleLayout.boardScale,
                             elapsed: now - pickedAt, reduceMotion: reduceMotion)
    }
}

/// A sticker the board moves by itself, from where it was let go, on the board's clock.
struct StickerFlight: Equatable {
    enum Kind: Equatable {
        /// Into its own space (0.18 s, the border shrinking, a small pat); then the board picture takes it over.
        case snap
        /// Onto another empty space (the shapes visibly differ), a wobble, then home by 1.2 s: never a miss.
        case wrong(slot: Int)
        /// Back to its cell in 0.35 s: let go anywhere else, or the gesture was lost.
        case home
        /// From the waiting stack into the cell a placed sticker left, in 0.35 s.
        case refill
    }

    let piece: Int
    let cell: Int
    let kind: Kind
    let from: StickerDragPose
    let start: Double

    /// How long the sticker is away from its cell (Reduce Motion: a 0.3 s pause on a wrong space, everything else at
    /// once).
    func seconds(reduceMotion: Bool) -> Double {
        switch kind {
        case .snap: return reduceMotion ? 0 : StickerPuzzleLayout.snapSeconds
        case .wrong: return reduceMotion ? 0.3 : StickerPuzzleLayout.wrongSeconds
        case .home, .refill: return reduceMotion ? 0 : StickerPuzzleLayout.returnSeconds
        }
    }

    /// Still on its way (a frame drawn a moment before the flight began counts as its start).
    func isFlying(at now: Double, reduceMotion: Bool) -> Bool { now < start + seconds(reduceMotion: reduceMotion) }
}

/// Everything the board's moving layer draws at one moment.
struct StickerPuzzleMoment {
    let board: StickerPuzzleBoard
    let kit: StickerPuzzleKit
    /// Placed pieces the board picture already shows (a sticker still snapping in is drawn in the air instead).
    let settled: [Int]
    let now: Double
    let roundStart: Double
    let reduceMotion: Bool
    let held: StickerHeld?
    let flights: [StickerFlight]
    /// The tray cell a hovering pen or pointer is over (no press).
    let hoverCell: Int?
    let scene: StickerScene?
    let lighting: StickerSceneLighting
}

/// How a sticker is drawn: its die-cut border (7u, shrinking to nothing as it snaps in), its shadow, its badge's opacity,
/// its turn (a wobble) and how far it is lifted (hover, a peek's bob, the nudge).
struct StickerLook {
    var border = StickerTrayLayout.border
    var shadow: StickerShadow? = .tray
    var badge = 1.0
    var angle = 0.0
    var lift = 0.0
}

struct StickerShadow {
    let opacity: Double
    let radius: Double
    let y: Double

    /// In the tray: ink at 26%, blur 6u, 5u down; hovered: a little deeper; on the pen: blur 10u, 12u down, 30%.
    static let tray = StickerShadow(opacity: 0.26, radius: 6, y: 5)
    static let hover = StickerShadow(opacity: 0.3, radius: 8, y: 8)
    static let lifted = StickerShadow(opacity: 0.3, radius: 10, y: 12)
}

enum StickerPuzzleDrawing {
    static let ink = Color(hex: DesignTokens.Palette.ink)
    /// The empty spaces' cream (the mockup's `EMPTY_FILL`), the cut lines, the outline and the slot numbers.
    static let cream = Color(hex: 0xF7F5F0)
    static let cutLine = Color(hex: 0x8A857C)
    static let outline = Color(hex: 0x6E6962)
    static let numberInk = Color(hex: 0x46423C)
    static let stampRed = Color(hex: DesignTokens.Palette.stampRed)
    /// The held sticker's own space glows sunny (補條馬路's preview colours).
    static let sunny = Color(hex: DesignTokens.Palette.sunny)
    static let glowEdge = Color(hex: 0xB98500)
    static let trayFill = Color(hex: 0xFBF4E6)
    static let stickerBack = Color(hex: 0xFFFDF8)
    static let stickerBackEdge = Color(hex: 0xCEBA9E)
    static let lamp = Color(hex: DesignTokens.Palette.lamp)
    /// A tapped space pulses this long; a peeked sticker bobs this long.
    static let pulseSeconds = 0.6
    static let bobSeconds = 0.5

    /// The finished picture's petals: soft pink, peach, butter and mint.
    static let petalColours: [UInt32] = [0xF7B5C9, 0xFFD2A8, 0xFFE58A, 0xBFE6C9]

    /// Missing-picture pieces (§4.8): a pastel fixed by the number (colour is never the only clue: the numbers stay).
    static let pastels: [UInt32] = [0xF7B5C9, 0xBFE6EF, 0xFFE071, 0xC3B3E6, 0xA8E0C4, 0xFFC9A3, 0xB9D3F5, 0xE6D3A8, 0xF2A6A0,
                                    0xC9E59A]

    static func pastel(_ number: Int) -> UInt32 { pastels[(max(number, 1) - 1) % pastels.count] }

    /// The stage's soft sky for the round's light (light enough for ink text everywhere).
    static func skyColours(_ lighting: StickerSceneLighting) -> [UInt32] {
        switch lighting {
        case .day: return [0xE3F0FA, 0xF6F1E6]
        case .sunset: return [0xFBE3D2, 0xF8EEE3]
        case .twilight: return [0xDEDCF1, 0xF2EDF4]
        case .night: return [0xD6DDF0, 0xEDEBF3]
        }
    }

    static func cg(_ p: LineMatchPoint) -> CGPoint { CGPoint(x: p.x, y: p.y) }
    static func cg(_ r: LineMatchRect) -> CGRect { CGRect(x: r.x, y: r.y, width: r.width, height: r.height) }
    static func stage(_ p: StickerPoint) -> CGPoint { cg(StickerPuzzleLayout.transform.stage(p)) }

    static func ease(_ t: Double) -> Double {
        let x = min(max(t, 0), 1)
        return 1 - (1 - x) * (1 - x)
    }

    static func lerp(_ a: StickerDragPose, _ b: StickerDragPose, _ t: Double) -> StickerDragPose {
        StickerDragPose(scale: a.scale + (b.scale - a.scale) * t,
                        origin: LineMatchPoint(x: a.origin.x + (b.origin.x - a.origin.x) * t,
                                               y: a.origin.y + (b.origin.y - a.origin.y) * t))
    }

    /// A polygon in scene units, on the board.
    static func boardPath(_ polygon: StickerPolygon) -> Path {
        var path = Path()
        guard let first = polygon.points.first else { return path }
        path.move(to: stage(first))
        for point in polygon.points.dropFirst() { path.addLine(to: stage(point)) }
        path.closeSubpath()
        return path
    }

    /// A piece's own frame (scene units about its centroid) at `scale`, about the origin.
    static func localPath(_ polygon: StickerPolygon, scale: Double) -> Path {
        var path = Path()
        guard let first = polygon.points.first else { return path }
        path.move(to: CGPoint(x: first.x * scale, y: first.y * scale))
        for point in polygon.points.dropFirst() { path.addLine(to: CGPoint(x: point.x * scale, y: point.y * scale)) }
        path.closeSubpath()
        return path
    }

    /// The glyph of `n` at digit height `height`, centred on `centre` (nil when the font gave no glyph).
    static func numeral(_ n: Int, centre: CGPoint, height: Double, glyphs: [Int: Path]) -> Path? {
        guard let unit = glyphs[n] else { return nil }
        let width = height * CatBalanceLayout.numeralAspect(n)
        return unit.applying(CGAffineTransform(scaleX: height, y: height)
            .concatenating(CGAffineTransform(translationX: centre.x - width / 2, y: centre.y - height / 2)))
    }

    // MARK: Static layers

    /// The stage behind everything: the soft sky, the board's hard ink shadow (its outline is drawn over the picture) and
    /// the cream tray, which ends 12u above the parent corner.
    static func backdrop(_ lighting: StickerSceneLighting, in g: inout GraphicsContext) {
        let sky = skyColours(lighting).map { Color(hex: $0) }
        g.fill(Path(CGRect(x: 0, y: 0, width: 1280, height: 720)),
               with: .linearGradient(Gradient(colors: sky), startPoint: CGPoint(x: 640, y: 0), endPoint: CGPoint(x: 640, y: 720)))
        let board = cg(StickerPuzzleLayout.board)
        g.fill(Path(roundedRect: board.offsetBy(dx: 0, dy: CatBalanceLayout.hardShadow),
                    cornerRadius: StickerPuzzleLayout.boardCornerRadius), with: .color(ink))
        CatBalanceDrawing.hardPanel(cg(StickerPuzzleLayout.tray), radius: 24, fill: trayFill, in: &g)
    }

    /// The board's picture (§4.3), drawn only when the round or its settled pieces change: the whole scene clipped to the
    /// board's rounded rect; inside the outline the cream fill and the card's watermark (22 / 15 / 10%); every settled
    /// piece in full colour through ONE path, so CoreGraphics covers their shared edges fully and no seam shows. Without a
    /// picture: a soft sky and pastel pieces.
    static func boardPicture(_ question: StickerPuzzleQuestion, settled: [Int], picture: GraphicsContext.ResolvedImage?,
                             lighting: StickerSceneLighting, in g: inout GraphicsContext) {
        let board = cg(StickerPuzzleLayout.board)
        let frame = Path(roundedRect: board, cornerRadius: StickerPuzzleLayout.boardCornerRadius)
        var layer = g
        layer.clip(to: frame)
        if let picture {
            layer.draw(picture, in: board)
        } else {
            let sky = skyColours(lighting).map { Color(hex: $0) }
            layer.fill(frame, with: .linearGradient(Gradient(colors: sky), startPoint: CGPoint(x: board.midX, y: board.minY),
                                                    endPoint: CGPoint(x: board.midX, y: board.maxY)))
        }
        let silhouette = boardPath(question.partition.silhouette)
        layer.fill(silhouette, with: .color(cream))
        var watermark = layer
        watermark.clip(to: silhouette)
        watermark.opacity = question.watermarkOpacity
        art(question, pieces: Array(question.partition.pieces.indices), picture: picture, in: board, into: &watermark)
        guard !settled.isEmpty else { return }
        var placed = Path()
        for piece in settled where question.partition.pieces.indices.contains(piece) {
            placed.addPath(boardPath(question.slotPolygon(piece)))
        }
        var full = layer
        full.clip(to: placed)
        art(question, pieces: settled, picture: picture, in: board, into: &full)
    }

    /// The picture over `board`, or each listed piece in its pastel when there is none.
    private static func art(_ question: StickerPuzzleQuestion, pieces: [Int], picture: GraphicsContext.ResolvedImage?,
                            in board: CGRect, into g: inout GraphicsContext) {
        if let picture {
            g.draw(picture, in: board)
            return
        }
        for piece in pieces where question.numbers.indices.contains(piece) {
            g.fill(boardPath(question.slotPolygon(piece)), with: .color(Color(hex: pastel(question.numbers[piece]))))
        }
    }

    // MARK: The moving layer

    /// One frame of the board: the finished subject while it moves, its lines and numbers, the tray, the coach's dotted
    /// way, the finished picture coming alive, then every sticker in the air, the one on the pen on top.
    static func moment(_ m: StickerPuzzleMoment, in g: inout GraphicsContext) {
        subject(m, in: &g)
        boardOverlay(m, in: &g)
        tray(m, in: &g)
        guide(m, in: &g)
        celebration(m, in: &g)
        // The pen point is already kept out of the parent corner; a big sticker around it is clipped out of it too.
        var air = g
        air.clip(to: openStage)
        flights(m, in: &air)
        if let held = m.held { lifted(held, m, in: &air) }
    }

    /// The stage without the parent corner (x ≥ 1060, y ≥ 560): nothing moves into it.
    static var openStage: Path {
        let corner = StickerPuzzleLayout.parentZone
        var open = Path()
        open.move(to: CGPoint(x: 0, y: 0))
        open.addLine(to: CGPoint(x: 1280, y: 0))
        open.addLine(to: CGPoint(x: 1280, y: corner.y))
        open.addLine(to: CGPoint(x: corner.x, y: corner.y))
        open.addLine(to: CGPoint(x: corner.x, y: 720))
        open.addLine(to: CGPoint(x: 0, y: 720))
        open.closeSubpath()
        return open
    }

    /// The board's lines and numbers (§4.3 step 5): the held sticker's own space glowing, a tapped space pulsing, cut
    /// lines grey while either side is empty and faint white between placed pieces, the outline, the dark numbers with
    /// their cream halo on the empty spaces (the nudged one pulsing), and the board's ink frame. Once complete the grey
    /// fades and, when 貼紙設定 keeps them, faint white facet lines stay on the finished picture (moving with the subject
    /// while it hops or drives).
    static func boardOverlay(_ m: StickerPuzzleMoment, in g: inout GraphicsContext) {
        let board = m.board, question = board.question
        let settled = Set(m.settled)
        let finish = StickerPuzzleCoach.celebration(board, now: m.now, reduceMotion: m.reduceMotion)
        let lines = finish?.cutLineOpacity ?? 1
        let facets = finish?.facetLineOpacity ?? 0
        let numbers = finish?.numberOpacity ?? 1
        if let held = m.held, !board.isPlaced(held.piece) {
            let pose = held.pose(now: m.now, reduceMotion: m.reduceMotion)
            if StickerPuzzleLayout.previews(centroid: pose.origin, piece: held.piece, question: question) {
                glow(boardPath(question.slotPolygon(held.piece)), strength: 1, in: &g)
            }
        }
        if let tap = board.peeks.last(where: { $0.isSlot }), !board.isPlaced(tap.piece), m.now < tap.at + pulseSeconds {
            let t = max(0, m.now - tap.at) / pulseSeconds
            glow(boardPath(question.slotPolygon(tap.piece)), strength: m.reduceMotion ? 1 : 1 - t * t, in: &g)
        }
        var drawn = g
        if let move = subjectMove(m) { drawn.concatenate(move.transform) }
        for line in m.kit.cutLines {
            var segment = Path()
            segment.move(to: stage(line.from))
            segment.addLine(to: stage(line.to))
            let placed = settled.contains(line.left) && settled.contains(line.right)
            if lines > 0 {
                drawn.stroke(segment, with: .color(placed ? Color.white.opacity(0.6 * lines) : cutLine.opacity(lines)),
                             style: StrokeStyle(lineWidth: 2, lineCap: .round))
            }
            if facets > 0 {
                drawn.stroke(segment, with: .color(Color.white.opacity(facets)),
                             style: StrokeStyle(lineWidth: StickerPuzzleCoach.facetLineWidth, lineCap: .round))
            }
        }
        let silhouette = boardPath(question.partition.silhouette)
        if lines > 0 {
            drawn.stroke(silhouette, with: .color(outline.opacity(lines)), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        }
        if facets > 0 {
            drawn.stroke(silhouette, with: .color(Color.white.opacity(facets)),
                         style: StrokeStyle(lineWidth: StickerPuzzleCoach.facetLineWidth, lineJoin: .round))
        }
        if numbers > 0 {
            let nudge = StickerPuzzleCoach.nudge(board, roundStart: m.roundStart, now: m.now, dragging: m.held != nil)
            for piece in question.partition.pieces.indices
            where !settled.contains(piece) && question.labels.indices.contains(piece) && question.numbers.indices.contains(piece) {
                let label = question.labels[piece]
                let grow = (nudge?.piece == piece && !m.reduceMotion) ? (nudge?.pulse ?? 1) : 1
                slotNumber(question.numbers[piece], centre: stage(label.centre), height: label.digitHeight * grow,
                           opacity: numbers, glyphs: m.kit.glyphs, in: &g)
            }
        }
        g.stroke(Path(roundedRect: cg(StickerPuzzleLayout.board), cornerRadius: StickerPuzzleLayout.boardCornerRadius),
                 with: .color(ink), lineWidth: CatBalanceLayout.lineWidth)
    }

    /// A space glowing sunny: the cream brightens under a dashed sunny outline.
    static func glow(_ space: Path, strength: Double, in g: inout GraphicsContext) {
        guard strength > 0 else { return }
        var layer = g
        layer.opacity = strength
        layer.fill(space, with: .color(Color(hex: DesignTokens.Palette.paper).opacity(0.55)))
        layer.stroke(space, with: .color(glowEdge), style: StrokeStyle(lineWidth: 7, lineJoin: .round, dash: [14, 9]))
        layer.stroke(space, with: .color(sunny), style: StrokeStyle(lineWidth: 4, lineJoin: .round, dash: [14, 9]))
    }

    /// A dark slot number with its 4u cream halo (Baloo 2 ExtraBold; plain text when the font gave no glyph).
    static func slotNumber(_ n: Int, centre: CGPoint, height: Double, opacity: Double, glyphs: [Int: Path],
                           in g: inout GraphicsContext) {
        var layer = g
        layer.opacity = opacity
        if let glyph = numeral(n, centre: centre, height: height, glyphs: glyphs) {
            layer.stroke(glyph, with: .color(cream), style: StrokeStyle(lineWidth: 2 * StickerPuzzleLayout.labelHalo, lineJoin: .round))
            layer.fill(glyph, with: .color(numberInk))
        } else {
            layer.draw(Text("\(n)").font(CanvasFont.font(size: height * 1.35, weight: 800)).foregroundColor(numberInk), at: centre)
        }
    }

    // MARK: The tray

    /// The six cells' stickers at rest (hovered ones lifted, a peeked one bobbing, the nudged one bobbing twice; with
    /// Reduce Motion a still glow instead), the waiting stack, and 椰子糖 hopping into the empty tray at the end.
    static func tray(_ m: StickerPuzzleMoment, in g: inout GraphicsContext) {
        let board = m.board, question = board.question
        let nudge = StickerPuzzleCoach.nudge(board, roundStart: m.roundStart, now: m.now, dragging: m.held != nil)
        let peek = board.peeks.last(where: { !$0.isSlot })
        let cells = StickerTrayLayout.cells(for: question.card)
        for (cell, occupant) in board.tray.cells.enumerated() {
            guard let piece = occupant, !isAway(piece, m), let fit = m.kit.fit(piece, cell: cell, card: question.card) else { continue }
            var look = StickerLook()
            var ring = false
            if m.hoverCell == cell {
                look.lift = 4
                look.shadow = .hover
            }
            if let peek, peek.piece == piece, m.now < peek.at + bobSeconds {
                let t = max(0, m.now - peek.at) / bobSeconds
                if m.reduceMotion { ring = true } else { look.lift += 14 * sin(Double.pi * t) }
            }
            if let nudge, nudge.piece == piece {
                if m.reduceMotion { ring = true } else { look.lift += 12 * abs(sin(2 * Double.pi * nudge.progress)) }
            }
            if ring, cells.indices.contains(cell) {
                g.stroke(Path(roundedRect: cg(cells[cell]).insetBy(dx: 2, dy: 2), cornerRadius: 18), with: .color(sunny), lineWidth: 6)
            }
            sticker(piece, m, scale: fit.scale, origin: fit.origin, badge: badgeLocal(fit), look: look, in: &g)
        }
        if question.card.usesWaitingStack { waitingStack(board.tray.queue.count, in: &g) }
    }

    /// Held, or flying anywhere but into its own space: not drawn in its cell.
    static func isAway(_ piece: Int, _ m: StickerPuzzleMoment) -> Bool {
        if m.held?.piece == piece { return true }
        return m.flights.contains { $0.piece == piece && $0.kind != .snap && $0.isFlying(at: m.now, reduceMotion: m.reduceMotion) }
    }

    /// Where the badge sits in the sticker's own frame (scene units about the centroid), so it travels with the sticker.
    static func badgeLocal(_ fit: StickerTrayFit) -> StickerPoint {
        guard fit.scale > 0 else { return StickerPoint(x: 0, y: 0) }
        return StickerPoint(x: (fit.badgeCentre.x - fit.origin.x) / fit.scale, y: (fit.badgeCentre.y - fit.origin.y) / fit.scale)
    }

    /// The waiting stack (對號碼, 挑戰版): one plain sticker back per waiting sticker, fanned in the strip under the cells.
    static func waitingStack(_ count: Int, in g: inout GraphicsContext) {
        guard count > 0 else { return }
        let strip = StickerTrayLayout.stackStrip
        let shown = min(count, 4)
        for index in 0..<shown {
            let offset = (Double(index) - Double(shown - 1) / 2) * 34
            let tilt = (index % 2 == 0 ? -1.0 : 1.0) * 0.1
            var layer = g
            layer.translateBy(x: strip.midX + offset, y: strip.midY)
            layer.rotate(by: .radians(tilt))
            let back = Path(roundedRect: CGRect(x: -34, y: -15, width: 68, height: 30), cornerRadius: 8)
            layer.fill(back.applying(CGAffineTransform(translationX: 0, y: 3)), with: .color(ink.opacity(0.18)))
            layer.fill(back, with: .color(stickerBack))
            layer.stroke(back, with: .color(stickerBackEdge), lineWidth: 2)
            layer.stroke(Path(roundedRect: CGRect(x: -27, y: -9, width: 54, height: 18), cornerRadius: 5),
                         with: .color(stickerBackEdge.opacity(0.7)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
        }
    }

    // MARK: Stickers

    /// One sticker (§4.4): its shadow, the 2u ink line round the white die-cut border, the border, the picture cut to
    /// the piece (its pastel without a picture) and the red number badge, which travels with it (`badge`: its place in
    /// the sticker's own frame; never drawn when `look.badge` is 0).
    static func sticker(_ piece: Int, _ m: StickerPuzzleMoment, scale: Double, origin: LineMatchPoint, badge: StickerPoint?,
                        look: StickerLook, in g: inout GraphicsContext) {
        let question = m.board.question
        guard question.partition.pieces.indices.contains(piece), question.numbers.indices.contains(piece) else { return }
        let shape = localPath(question.localPolygon(piece), scale: scale)
        let art = m.kit.sprites.indices.contains(piece) ? m.kit.sprites[piece] : nil
        let pastelFill = Color(hex: pastel(question.numbers[piece]))
        let edge = min(max(look.border / StickerTrayLayout.border, 0), 1)
        var layer = g
        layer.translateBy(x: origin.x, y: origin.y - look.lift)
        if look.angle != 0 { layer.rotate(by: .radians(look.angle)) }
        layer.drawLayer { inner in
            if let shadow = look.shadow, shadow.opacity > 0 {
                inner.addFilter(.shadow(color: ink.opacity(shadow.opacity), radius: shadow.radius, x: 0, y: shadow.y))
            }
            if look.border > 0 {
                inner.stroke(shape, with: .color(ink.opacity(0.6 * edge)),
                             style: StrokeStyle(lineWidth: 2 * (look.border + 2 * edge), lineJoin: .round))
                inner.stroke(shape, with: .color(.white), style: StrokeStyle(lineWidth: 2 * look.border, lineJoin: .round))
                inner.fill(shape, with: .color(.white))
            }
            if let art {
                let image = inner.resolve(Image(decorative: art.image, scale: 1).interpolation(.high))
                inner.draw(image, in: CGRect(x: art.rect.minX * scale, y: art.rect.minY * scale, width: art.rect.width * scale,
                                             height: art.rect.height * scale))
            } else {
                inner.fill(shape, with: .color(pastelFill))
            }
        }
        guard let badge, look.badge > 0 else { return }
        let centre = CGPoint(x: origin.x + badge.x * scale, y: origin.y + badge.y * scale - look.lift)
        numberBadge(question.numbers[piece], at: centre, opacity: look.badge, glyphs: m.kit.glyphs, in: &g)
    }

    /// The red number on the sticker sheet (§4.5): a white disc (a 50 × 42 capsule for 10) with a 3u stamp-red ring and
    /// 24u red digits, legible from the sofa.
    static func numberBadge(_ n: Int, at centre: CGPoint, opacity: Double, glyphs: [Int: Path], in g: inout GraphicsContext) {
        var layer = g
        layer.opacity = opacity
        let r = StickerTrayLayout.badgeRadius
        let disc = n >= 10
            ? Path(roundedRect: CGRect(x: centre.x - StickerTrayLayout.badgeRadiusTen, y: centre.y - r,
                                       width: 2 * StickerTrayLayout.badgeRadiusTen, height: 2 * r), cornerRadius: r)
            : Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: 2 * r, height: 2 * r))
        layer.fill(disc.applying(CGAffineTransform(translationX: 0, y: 3)), with: .color(ink.opacity(0.18)))
        layer.fill(disc, with: .color(.white))
        layer.stroke(disc, with: .color(stampRed), lineWidth: StickerTrayLayout.badgeRing)
        if let glyph = numeral(n, centre: centre, height: StickerTrayLayout.badgeDigitHeight, glyphs: glyphs) {
            layer.fill(glyph, with: .color(stampRed))
        } else {
            layer.draw(Text("\(n)").font(CanvasFont.font(size: 30, weight: 800)).foregroundColor(stampRed), at: centre)
        }
    }

    /// The sticker on the pen: board size about the pen tip once picked up, its own space glowing when near.
    static func lifted(_ held: StickerHeld, _ m: StickerPuzzleMoment, in g: inout GraphicsContext) {
        guard let fit = m.kit.fit(held.piece, cell: held.cell, card: m.board.question.card) else { return }
        let pose = held.pose(now: m.now, reduceMotion: m.reduceMotion)
        sticker(held.piece, m, scale: pose.scale, origin: pose.origin, badge: badgeLocal(fit),
                look: StickerLook(shadow: .lifted), in: &g)
    }

    /// Every sticker the board moves by itself: snapping in (the board picture takes over once it lands), wobbling on a
    /// wrong space and floating home, floating home silently, sliding in from the waiting stack.
    static func flights(_ m: StickerPuzzleMoment, in g: inout GraphicsContext) {
        let question = m.board.question
        let k = StickerPuzzleLayout.boardScale
        let snap = StickerPuzzleLayout.snapSeconds, back = StickerPuzzleLayout.returnSeconds
        for flight in m.flights {
            guard let fit = m.kit.fit(flight.piece, cell: flight.cell, card: question.card) else { continue }
            let t = max(0, m.now - flight.start)
            let home = StickerDragPose(scale: fit.scale, origin: fit.origin)
            let badge = badgeLocal(fit)
            switch flight.kind {
            case .snap:
                guard !m.settled.contains(flight.piece) else { continue }
                let e = m.reduceMotion ? 1 : ease(t / snap)
                let pose = lerp(flight.from, StickerDragPose(scale: k, origin: question.slotCentroid(flight.piece)), e)
                // A small pat (1 → 0.96 → 1) that ends exactly at board size, the border and shadow gone as it lands.
                let pat = 1 - 0.04 * sin(Double.pi * e)
                let shadow = StickerShadow(opacity: StickerShadow.lifted.opacity * (1 - e), radius: StickerShadow.lifted.radius,
                                           y: StickerShadow.lifted.y * (1 - e))
                sticker(flight.piece, m, scale: pose.scale * pat, origin: pose.origin, badge: badge,
                        look: StickerLook(border: StickerTrayLayout.border * (1 - e), shadow: shadow, badge: 1 - e), in: &g)
            case .wrong(let slot):
                guard flight.isFlying(at: m.now, reduceMotion: m.reduceMotion), question.partition.pieces.indices.contains(slot) else {
                    continue
                }
                let onSpace = StickerDragPose(scale: k, origin: question.slotCentroid(slot))
                var look = StickerLook(shadow: .lifted)
                let pose: StickerDragPose
                if m.reduceMotion {
                    pose = onSpace
                } else {
                    let leave = StickerPuzzleLayout.wrongSeconds - back
                    if t < snap {
                        pose = lerp(flight.from, onSpace, ease(t / snap))
                    } else if t < leave {
                        // ±7° (0.122 rad), easing out: a gentle "not this one".
                        let u = (t - snap) / (leave - snap)
                        pose = onSpace
                        look.angle = 0.122 * sin(u * 6 * Double.pi) * (1 - u)
                    } else {
                        pose = lerp(onSpace, home, ease((t - leave) / back))
                    }
                }
                sticker(flight.piece, m, scale: pose.scale, origin: pose.origin, badge: badge, look: look, in: &g)
            case .home, .refill:
                guard flight.isFlying(at: m.now, reduceMotion: m.reduceMotion) else { continue }
                let pose = lerp(flight.from, home, ease(t / back))
                sticker(flight.piece, m, scale: pose.scale, origin: pose.origin, badge: badge, look: StickerLook(shadow: .lifted),
                        in: &g)
            }
        }
    }

    // MARK: Hints and the finished picture

    /// After a sticker's second wrong drop: sunny dots arcing from its tray cell to its space for 2.5 s (補條馬路's
    /// ghost-dot style).
    static func guide(_ m: StickerPuzzleMoment, in g: inout GraphicsContext) {
        let question = m.board.question
        guard let guide = StickerPuzzleCoach.guide(m.board, now: m.now), let cell = m.board.tray.cell(of: guide.piece),
              !isAway(guide.piece, m), let fit = m.kit.fit(guide.piece, cell: cell, card: question.card) else { return }
        let from = fit.origin, to = question.slotCentroid(guide.piece)
        let count = max(6, Int(from.distance(to: to) / 38))
        let dots = (1..<count).map { index -> LineMatchPoint in
            let t = Double(index) / Double(count)
            return LineMatchPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t - 70 * sin(Double.pi * t))
        }
        GardenMazeDrawing.wayAhead(dots, now: m.now, reduceMotion: m.reduceMotion, in: &g)
    }

    /// The finished subject coming alive (§5.8), drawn under the lines: with a plate the vehicle (the picture cut to the
    /// outline as one sticker) drives a short way along `driveOff` and springs back over the plate; without one it
    /// squashes and hops over the cream page, a soft shadow on the page while it is up. Nothing moves before the cheer,
    /// once the picture has come alive, with Reduce Motion, or without a picture.
    static func subject(_ m: StickerPuzzleMoment, in g: inout GraphicsContext) {
        guard let move = subjectMove(m), let sprite = m.kit.subject else { return }
        let board = cg(StickerPuzzleLayout.board)
        let outline = boardPath(m.board.question.partition.silhouette)
        var layer = g
        layer.clip(to: Path(roundedRect: board, cornerRadius: StickerPuzzleLayout.boardCornerRadius))
        var page = layer
        page.clip(to: outline)
        if let plate = m.kit.plate {
            page.draw(page.resolve(Image(decorative: plate, scale: 1).interpolation(.high)), in: board)
        } else {
            page.fill(outline, with: .color(cream))
            page.fill(outline, with: .color(ink.opacity(0.12 * move.liftShare)))
        }
        var moving = layer
        moving.concatenate(move.transform)
        let k = StickerPuzzleLayout.boardScale
        let corner = stage(StickerPoint(x: sprite.rect.minX, y: sprite.rect.minY))
        moving.draw(moving.resolve(Image(decorative: sprite.image, scale: 1).interpolation(.high)),
                    in: CGRect(x: corner.x, y: corner.y, width: sprite.rect.width * k, height: sprite.rect.height * k))
    }

    /// The subject's move at this moment (nil at rest): a stage transform about the outline's bottom centre, and how far
    /// up it is (0 … 1, the shadow). The drive needs the variant's plate; without one it is the 3% squash-hop.
    static func subjectMove(_ m: StickerPuzzleMoment) -> (transform: CGAffineTransform, liftShare: Double)? {
        guard let scene = m.scene, m.kit.subject != nil else { return nil }
        let finish = StickerPuzzleCoach.celebration(m.board, now: m.now, reduceMotion: m.reduceMotion)
        let bounds = m.board.question.partition.silhouette.bounds
        let motion: StickerSubjectMotion = m.kit.plate != nil ? .drive(scene.celebration.driveOff) : .squashHop
        let pose = StickerPuzzleCoach.subjectPose(finish, motion: motion, height: bounds.height, reduceMotion: m.reduceMotion)
        guard !pose.isAtRest else { return nil }
        let k = StickerPuzzleLayout.boardScale
        let anchor = stage(StickerPoint(x: (bounds.minX + bounds.maxX) / 2, y: bounds.maxY))
        let transform = CGAffineTransform(translationX: anchor.x + pose.offsetX * k, y: anchor.y - pose.lift * k)
            .scaledBy(x: pose.scaleX, y: pose.scaleY)
            .translatedBy(x: -anchor.x, y: -anchor.y)
        let top = StickerPuzzleCoach.hopShare * bounds.height
        return (transform, top > 0 ? min(max(pose.lift / top, 0), 1) : 0)
    }

    /// The picture comes alive (§5.8): from 0.6 s the headlights glow in two pulses (moving with the subject), petals
    /// drift round the scene by day and at sunset (little stars at twilight and night), the scene's cheer shows at the
    /// board's foot, and 椰子糖 hops into the empty tray and waves (the photo is never distorted: she only tilts and lifts).
    /// Reduce Motion: no pulsing and no petals, still stars, 椰子糖 at rest.
    static func celebration(_ m: StickerPuzzleMoment, in g: inout GraphicsContext) {
        guard let finish = StickerPuzzleCoach.celebration(m.board, now: m.now, reduceMotion: m.reduceMotion), finish.cheerDue else {
            return
        }
        let appear = m.reduceMotion ? 1 : min(max((finish.elapsed - StickerPuzzleCoach.cheerAtSeconds) / 0.3, 0), 1)
        if let scene = m.scene {
            let glow = StickerPuzzleCoach.headlightGlow(finish, reduceMotion: m.reduceMotion)
            if glow > 0 {
                var lights = g
                if let move = subjectMove(m) { lights.concatenate(move.transform) }
                for light in scene.celebration.headlights {
                    let p = stage(light)
                    for (radius, alpha) in [(34.0, 0.28), (20.0, 0.5)] {
                        lights.fill(Path(ellipseIn: CGRect(x: p.x - radius, y: p.y - radius, width: 2 * radius, height: 2 * radius)),
                                    with: .color(lamp.opacity(alpha * glow)))
                    }
                }
            }
            var sky = g
            sky.clip(to: Path(roundedRect: cg(StickerPuzzleLayout.board), cornerRadius: StickerPuzzleLayout.boardCornerRadius))
            let particles = StickerPuzzleCoach.particles(finish, safeBox: scene.safeBox, lighting: m.lighting,
                                                         reduceMotion: m.reduceMotion)
            for particle in particles {
                if particle.isStar {
                    var star = sky
                    star.opacity = particle.opacity
                    GardenMazeCharacterDrawing.sparkle(at: stage(particle.centre),
                                                       radius: particle.size * StickerPuzzleLayout.boardScale, in: &star)
                } else {
                    petal(particle, in: &sky)
                }
            }
            cheer(scene.cheerZh, opacity: appear, in: &g)
        }
        mascot(m, finish: finish, in: &g)
    }

    /// A petal: a soft oval in its colour with a faint ink edge, turned and faded as the coach says.
    static func petal(_ particle: StickerParticle, in g: inout GraphicsContext) {
        let length = particle.size * StickerPuzzleLayout.boardScale
        let centre = stage(particle.centre)
        var layer = g
        layer.opacity = particle.opacity
        layer.translateBy(x: centre.x, y: centre.y)
        layer.rotate(by: .radians(particle.angle))
        let shape = Path(ellipseIn: CGRect(x: -length / 2, y: -length * 0.275, width: length, height: length * 0.55))
        layer.fill(shape, with: .color(Color(hex: petalColours[particle.colour % petalColours.count])))
        layer.stroke(shape, with: .color(ink.opacity(0.25)), lineWidth: 1)
    }

    /// The scene's cheer in a cream pill at the board's foot.
    static func cheer(_ text: String, opacity: Double, in g: inout GraphicsContext) {
        guard opacity > 0, !text.isEmpty else { return }
        let board = StickerPuzzleLayout.board
        let ems = text.unicodeScalars.reduce(0.0) { $0 + ($1.value >= 0x2E80 ? 1.0 : 0.56) }
        let width = min(board.width - 60, ems * 28 + 64)
        let pill = CGRect(x: board.midX - width / 2, y: board.maxY - 22 - 54, width: width, height: 54)
        var layer = g
        layer.opacity = opacity
        let shape = Path(roundedRect: pill, cornerRadius: 27)
        layer.fill(shape.applying(CGAffineTransform(translationX: 0, y: 4)), with: .color(ink.opacity(0.22)))
        layer.fill(shape, with: .color(Color(hex: 0xFFF8E8)))
        layer.stroke(shape, with: .color(Color(hex: 0xF2B840)), lineWidth: 3)
        layer.draw(Text(text).font(CanvasFont.font(size: 26, weight: 800)).foregroundColor(Color(hex: 0x965020)),
                   at: CGPoint(x: pill.midX, y: pill.midY))
    }

    /// 椰子糖's photo sticker (貓貓天平's, never copied): she hops into the empty tray from the board's side, hops twice and
    /// waves while the picture comes alive, then rests there until the stamp (`StickerPuzzleCoach.mascotPose`); the vector
    /// cat when the photo is missing.
    static func mascot(_ m: StickerPuzzleMoment, finish: StickerCelebration, in g: inout GraphicsContext) {
        let pose = StickerPuzzleCoach.mascotPose(finish, reduceMotion: m.reduceMotion)
        guard pose.opacity > 0 else { return }
        let tray = StickerPuzzleLayout.tray
        let height = 236.0
        var layer = g
        layer.opacity = pose.opacity
        layer.translateBy(x: tray.midX + pose.dx, y: tray.y + tray.height - 40 - pose.lift)
        if pose.tilt != 0 { layer.rotate(by: .radians(pose.tilt)) }
        if let photo = m.kit.mascot {
            let width = height * 745 / 1172
            let image = layer.resolve(Image(nsImage: photo))
            layer.draw(image, in: CGRect(x: -width / 2, y: -height, width: width, height: height))
        } else {
            layer.scaleBy(x: 2, y: 2)
            GardenMazeCharacterDrawing.vectorCat(in: &layer)
        }
        var sparkles = g
        sparkles.opacity = pose.opacity
        for (dx, dy, r) in [(-110.0, -200.0, 13.0), (104.0, -230.0, 11.0), (-96.0, -40.0, 10.0), (112.0, -70.0, 12.0)] {
            GardenMazeCharacterDrawing.sparkle(at: CGPoint(x: tray.midX + dx, y: tray.y + tray.height - 40 + dy), radius: r,
                                               in: &sparkles)
        }
    }

    // MARK: The parent well

    /// A card's reference board for its parent well: the board with the pieces numbered 1 and 2 placed, the next two
    /// stickers in the tray and, for 對號碼 and 挑戰版, the waiting stack. Drawn from a small copy of the picture.
    static func icon(_ question: StickerPuzzleQuestion, picture: GraphicsContext.ResolvedImage?, fits: [StickerTrayFit],
                     glyphs: [Int: Path], lighting: StickerSceneLighting, in g: inout GraphicsContext) {
        backdrop(lighting, in: &g)
        let placed = [1, 2].compactMap { question.piece(numbered: $0) }
        boardPicture(question, settled: placed, picture: picture, lighting: lighting, in: &g)
        let set = Set(placed)
        for line in cutLines(question) {
            var segment = Path()
            segment.move(to: stage(line.from))
            segment.addLine(to: stage(line.to))
            let both = set.contains(line.left) && set.contains(line.right)
            g.stroke(segment, with: .color(both ? Color.white.opacity(0.6) : cutLine), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        g.stroke(boardPath(question.partition.silhouette), with: .color(outline), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        for piece in question.partition.pieces.indices where !set.contains(piece) && question.labels.indices.contains(piece) {
            let label = question.labels[piece]
            slotNumber(question.numbers[piece], centre: stage(label.centre), height: label.digitHeight, opacity: 1, glyphs: glyphs,
                       in: &g)
        }
        g.stroke(Path(roundedRect: cg(StickerPuzzleLayout.board), cornerRadius: StickerPuzzleLayout.boardCornerRadius),
                 with: .color(ink), lineWidth: CatBalanceLayout.lineWidth)
        let cells = StickerTrayLayout.cells(for: question.card)
        let waiting = [3, 4].compactMap { question.piece(numbered: $0) }
        for (cell, piece) in waiting.enumerated() where fits.indices.contains(piece) && cells.indices.contains(cell) {
            let fit = fits[piece]
            let dx = cells[cell].x - cells[0].x, dy = cells[cell].y - cells[0].y
            let origin = LineMatchPoint(x: fit.origin.x + dx, y: fit.origin.y + dy)
            let shape = localPath(question.localPolygon(piece), scale: fit.scale)
            var layer = g
            layer.translateBy(x: origin.x, y: origin.y)
            layer.fill(shape.applying(CGAffineTransform(translationX: 0, y: 5)), with: .color(ink.opacity(0.2)))
            layer.stroke(shape, with: .color(ink.opacity(0.6)),
                         style: StrokeStyle(lineWidth: 2 * (StickerTrayLayout.border + 2), lineJoin: .round))
            layer.stroke(shape, with: .color(.white), style: StrokeStyle(lineWidth: 2 * StickerTrayLayout.border, lineJoin: .round))
            layer.fill(shape, with: .color(.white))
            var inside = layer
            inside.clip(to: shape)
            if let picture {
                let centroid = question.slotPolygon(piece).centroid
                inside.draw(picture, in: CGRect(x: -centroid.x * fit.scale, y: -centroid.y * fit.scale,
                                                width: StickerScene.width * fit.scale, height: StickerScene.height * fit.scale))
            } else {
                inside.fill(shape, with: .color(Color(hex: pastel(question.numbers[piece]))))
            }
            numberBadge(question.numbers[piece], at: CGPoint(x: fit.badgeCentre.x + dx, y: fit.badgeCentre.y + dy), opacity: 1,
                        glyphs: glyphs, in: &g)
        }
        if question.card.usesWaitingStack { waitingStack(question.card == .challenge ? 3 : 1, in: &g) }
    }

    /// The cut lines with the pieces on each side (the parent well's round; the board's own come from its kit).
    static func cutLines(_ question: StickerPuzzleQuestion) -> [StickerCutLine] {
        let partition = question.partition
        var owner: [Int: [Int: Int]] = [:]
        for (piece, loop) in partition.pieces.enumerated() {
            for index in loop.indices { owner[loop[index], default: [:]][loop[(index + 1) % loop.count]] = piece }
        }
        return partition.cutEdges.compactMap { edge in
            guard let left = owner[edge.from]?[edge.to], let right = owner[edge.to]?[edge.from] else { return nil }
            return StickerCutLine(from: partition.vertices[edge.from], to: partition.vertices[edge.to], left: left, right: right)
        }
    }
}
