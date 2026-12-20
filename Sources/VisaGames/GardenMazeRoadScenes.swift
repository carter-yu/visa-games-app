import AppKit
import SwiftUI
import VisaCore

// 椰子糖車車迷宮 (ADR 0027): the scenes of 補條馬路 (mockup yeyetong-maze-02-fix-road) and 數住兜風 (mockup
// yeyetong-maze-03-count-delivery; forks since UAT round 1), plugged into `GardenMazeBoardView`'s car game switch, each in
// the round's garden theme. The shell owns the pen; these scenes only draw the round (and the tile the shell holds on the
// pen). Every rule lives in VisaCore: `GardenMazeBoard` (the walker, the tile in the slot, the stones, gifts, forks and
// wrong lanes) and `GardenMazeCoach` (hints). Practice only: a wrong tile only wobbles and floats back; a wrong lane is a
// soft bump and a glow back to its fork.

/// 補條馬路: a tray tile on the pen (dragged more than 12u), with the pen's stage point.
struct GardenMazeHeldTile: Equatable {
    let tile: Int
    var at: LineMatchPoint
}

/// 補條馬路: a tapped or dropped tile flying into the slot, from where and since when (the board's clock).
struct GardenMazeTileFlight: Equatable {
    let tile: Int
    let from: LineMatchPoint
    let start: Double
}

// MARK: - 補條馬路

struct GardenMazeFixRoadScene: View {
    let board: GardenMazeBoard
    let roundStart: Double
    /// The model clock: with Reduce Motion the timeline is paused, so this once-a-second input redraws timed hints.
    let tick: Double
    let held: GardenMazeHeldTile?
    let flight: GardenMazeTileFlight?
    /// The tray tile a hovering pen or pointer is over (no press): its roads light up softly.
    let hover: Int?
    let reduceMotion: Bool
    @Environment(\.canvasMetrics) private var metrics

    var body: some View {
        let scale = metrics.scale
        let snapshot = board
        let walker = board.walker
        let trail = GardenMazeCoach.trail(walker)
        let sticker = GardenMazeCharacterArt.sticker
        let style = GardenMazeCarStyle.of(.fixRoad, theme: board.question.theme)
        let held = self.held, flight = self.flight, hover = self.hover, roundStart = self.roundStart, reduce = reduceMotion
        let clock = Date().timeIntervalSinceReferenceDate
        let celebrating = walker.finishedAt.map { clock < $0 + GardenMazeCoach.celebrationSeconds + 1 } ?? false
        ZStack(alignment: .topLeading) {
            GardenMazeFixRoadBackdrop(question: board.question)
                .equatable()
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduce || (walker.isComplete && !celebrating))) { context in
                let now = reduce ? Date().timeIntervalSinceReferenceDate : context.date.timeIntervalSinceReferenceDate
                Canvas { canvas, _ in
                    var g = canvas
                    g.scaleBy(x: scale, y: scale)
                    let image = sticker.map { g.resolve(Image(nsImage: $0)) }
                    GardenMazeRoadDrawing.fixRoadUnder(snapshot, held: held, hover: hover, roundStart: roundStart, now: now,
                                                       reduceMotion: reduce, in: &g)
                    GardenMazeDrawing.trail(trail, car: walker.carPoint, in: &g)
                    GardenMazeDrawing.wayAhead(GardenMazeCoach.wayAhead(walker, roundStart: roundStart, now: now), now: now,
                                               reduceMotion: reduce, in: &g)
                    if walker.showsHint(now: now) {
                        GardenMazeDrawing.hintRing(at: walker.carPoint, now: now, reduceMotion: reduce, in: &g)
                    }
                    GardenMazeDrawing.driver(walker: walker, finishTarget: walker.carPoint, style: style, sticker: image, now: now,
                                             reduceMotion: reduce, in: &g)
                    GardenMazeRoadDrawing.fixRoadOver(snapshot, held: held, flight: flight, now: now, reduceMotion: reduce, in: &g)
                    if let finished = walker.finishedAt, !reduce, let road = snapshot.fixRoadPuzzle, let whole = road.intactBranch {
                        GardenMazeDrawing.petals(around: road.branches[whole].prop, since: finished, now: now, in: &g)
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

/// The garden (the round's theme), the lawn map, the roads (a fence across each broken one), the three places, the green
/// start arrow and the empty tray: drawn only when the question (or the stage size) changes.
private struct GardenMazeFixRoadBackdrop: View, Equatable {
    let question: GardenMazeQuestion
    @Environment(\.canvasMetrics) private var metrics

    /// Nonisolated (Swift 6): compares only the Sendable question.
    nonisolated static func == (lhs: GardenMazeFixRoadBackdrop, rhs: GardenMazeFixRoadBackdrop) -> Bool {
        lhs.question == rhs.question
    }

    var body: some View {
        let scale = metrics.scale
        let road = GardenMazePack.fixRoadPuzzle(question.puzzleID).oriented(mirrored: question.mirrored)
        let theme = question.theme
        Canvas { canvas, _ in
            var g = canvas
            g.scaleBy(x: scale, y: scale)
            GardenMazeThemeDrawing.backdrop(theme, in: &g)
            GardenMazeRoadDrawing.fixRoadMap(road, palette: theme.palette, in: &g)
        }
        .frame(width: scale * 1280, height: scale * 720)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - 數住兜風

struct GardenMazeCountScene: View {
    let board: GardenMazeBoard
    let roundStart: Double
    /// The model clock (see `GardenMazeFixRoadScene.tick`).
    let tick: Double
    let reduceMotion: Bool
    @Environment(\.canvasMetrics) private var metrics

    var body: some View {
        let scale = metrics.scale
        let snapshot = board
        let walker = board.walker
        let trail = GardenMazeCoach.trail(walker)
        let sticker = GardenMazeCharacterArt.sticker
        let style = GardenMazeCarStyle.of(.countDelivery, theme: board.question.theme)
        let roundStart = self.roundStart, reduce = reduceMotion
        let clock = Date().timeIntervalSinceReferenceDate
        let celebrating = walker.finishedAt.map { clock < $0 + GardenMazeCoach.celebrationSeconds + 1 } ?? false
        ZStack(alignment: .topLeading) {
            GardenMazeCountBackdrop(question: board.question)
                .equatable()
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduce || (walker.isComplete && !celebrating))) { context in
                let now = reduce ? Date().timeIntervalSinceReferenceDate : context.date.timeIntervalSinceReferenceDate
                Canvas { canvas, _ in
                    var g = canvas
                    g.scaleBy(x: scale, y: scale)
                    let image = sticker.map { g.resolve(Image(nsImage: $0)) }
                    GardenMazeRoadDrawing.pawTrail(trail, car: walker.carPoint, in: &g)
                    GardenMazeRoadDrawing.countLayer(snapshot, now: now, reduceMotion: reduce, in: &g)
                    // Stop and choose: the fork's ways shimmer alike (the numbers, not the glow, say which is right).
                    if let shimmer = GardenMazeCoach.shimmer(walker, now: now) {
                        GardenMazeDrawing.shimmer(at: walker.graph.nodes[shimmer.node].point, ways: shimmer.ways, now: now,
                                                  reduceMotion: reduce, in: &g)
                    }
                    GardenMazeRoadDrawing.backToFork(GardenMazeCoach.backToFork(snapshot), now: now, reduceMotion: reduce, in: &g)
                    GardenMazeDrawing.wayAhead(GardenMazeCoach.wayAhead(walker, roundStart: roundStart, now: now), now: now,
                                               reduceMotion: reduce, in: &g)
                    if walker.showsHint(now: now) {
                        GardenMazeDrawing.hintRing(at: walker.carPoint, now: now, reduceMotion: reduce, in: &g)
                    }
                    GardenMazeDrawing.driver(walker: walker, finishTarget: walker.carPoint, style: style, sticker: image, now: now,
                                             reduceMotion: reduce, mood: GardenMazeCoach.mood(snapshot, now: now),
                                             squash: GardenMazeCoach.wrongTurnSquash(snapshot, now: now), in: &g)
                    if let finished = walker.finishedAt, !reduce, let road = snapshot.countRoute {
                        GardenMazeDrawing.petals(around: road.arch, since: finished, now: now, in: &g)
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

/// The garden (the round's theme), the rainbow road with its forks and lanes, the lanes' nooks, the friends' houses, the
/// flower arch and both arrows: drawn only when the question (or the stage size) changes.
private struct GardenMazeCountBackdrop: View, Equatable {
    let question: GardenMazeQuestion
    @Environment(\.canvasMetrics) private var metrics

    /// Nonisolated (Swift 6): compares only the Sendable question.
    nonisolated static func == (lhs: GardenMazeCountBackdrop, rhs: GardenMazeCountBackdrop) -> Bool {
        lhs.question == rhs.question
    }

    var body: some View {
        let scale = metrics.scale
        let road = GardenMazePack.countRoute(question.puzzleID).oriented(mirrored: question.mirrored)
        let theme = question.theme
        Canvas { canvas, _ in
            var g = canvas
            g.scaleBy(x: scale, y: scale)
            GardenMazeThemeDrawing.backdrop(theme, in: &g)
            GardenMazeRoadDrawing.countMap(road, palette: theme.palette, in: &g)
        }
        .frame(width: scale * 1280, height: scale * 720)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Drawing (pure functions of the round; stage units)

enum GardenMazeRoadDrawing {
    static let ink = Color(hex: DesignTokens.Palette.ink)
    static let dirt = Color(hex: 0xE6CC9C)
    static let picket = Color(hex: 0xFFFDF6)
    static let sunny = Color(hex: DesignTokens.Palette.sunny)
    static let glowEdge = Color(hex: 0xB98500)
    static let goal = Color(hex: 0xEE5A4C)
    /// The tray shows each tile at this fraction of the slot's size.
    static let trayScale = 0.74
    /// The rainbow road's six bands, outside in (the theme gives their colours).
    static let rainbowWidths: [Double] = [110, 92, 74, 56, 38, 20]
    /// A stone's colour goes with its number, so a 4 looks the same on the right way and on a wrong lane: only the number
    /// tells them apart.
    static let stoneColours: [UInt32] = [0xA6D96A, 0x7FB8EC, 0xF4A9C0, 0xFFD166, 0xC3B3E6]

    static func stoneColour(_ number: Int) -> UInt32 { stoneColours[(max(number, 1) - 1) % stoneColours.count] }

    static func cg(_ p: LineMatchPoint) -> CGPoint { CGPoint(x: p.x, y: p.y) }
    static func cg(_ r: LineMatchRect) -> CGRect { CGRect(x: r.x, y: r.y, width: r.width, height: r.height) }

    static func polyline(_ points: [LineMatchPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: cg(first))
        for point in points.dropFirst() { path.addLine(to: cg(point)) }
        return path
    }

    // MARK: 補條馬路: the map (static)

    /// The lawn map in the round's theme, the four roads (outlines first, then sand, then the dashed centre lines, so roads
    /// meeting at the slot share one outline), a fence across each broken road, the three places and the green start arrow
    /// (behind the waiting car, never under it); then the tray.
    static func fixRoadMap(_ road: GardenMazeFixRoadPuzzle, palette: GardenMazeThemePalette, in g: inout GraphicsContext) {
        let lawn = Color(hex: palette.lawn), lawnEdge = Color(hex: palette.lawnEdge)
        let sand = Color(hex: palette.sand), sandEdge = Color(hex: palette.sandEdge)
        let map = cg(GardenMazeLayout.fixRoadMap)
        g.fill(Path(roundedRect: map, cornerRadius: 30), with: .color(lawn))
        g.stroke(Path(roundedRect: map, cornerRadius: 30), with: .color(lawnEdge), lineWidth: 5)
        var rng = CatBalanceGardenRNG(seed: UInt64(road.slot.x * 7 + road.slot.y * 13))
        for _ in 0..<70 {
            let x = rng.uniform(Double(map.minX) + 20, Double(map.maxX) - 20)
            let y = rng.uniform(Double(map.minY) + 20, Double(map.maxY) - 20)
            var tuft = Path()
            tuft.move(to: CGPoint(x: x - 5, y: y + 4))
            tuft.addLine(to: CGPoint(x: x - 2, y: y - 4))
            tuft.move(to: CGPoint(x: x, y: y + 4))
            tuft.addLine(to: CGPoint(x: x + 1, y: y - 6))
            tuft.move(to: CGPoint(x: x + 5, y: y + 4))
            tuft.addLine(to: CGPoint(x: x + 3, y: y - 3))
            g.stroke(tuft, with: .color(lawnEdge), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        let lines = [road.approachLine] + road.branches.indices.map(road.branchLine)
        let width = GardenMazeLayout.roadWidth
        for line in lines {
            g.stroke(polyline(line), with: .color(ink), style: StrokeStyle(lineWidth: width + 8, lineCap: .round, lineJoin: .round))
        }
        for line in lines {
            g.stroke(polyline(line), with: .color(sandEdge), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            g.stroke(polyline(line), with: .color(sand), style: StrokeStyle(lineWidth: width - 14, lineCap: .round, lineJoin: .round))
        }
        for line in lines {
            g.stroke(polyline(line), with: .color(.white.opacity(0.85)),
                     style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [18, 16]))
        }
        for index in road.branches.indices {
            if let fence = road.fencePoint(index) {
                let line = road.drivableLine(index)
                let before = line.count > 1 ? line[line.count - 2] : fence
                self.fence(at: cg(fence), along: GardenMazeDrawing.direction(from: before, to: fence), in: &g)
            }
            destination(road.branches[index].destination, in: cg(road.branches[index].prop), in: &g)
        }
        let start = road.approachLine
        let pointing = start.count > 1 ? GardenMazeDrawing.direction(from: start[0], to: start[1]) : CGPoint(x: 1, y: 0)
        GardenMazeDrawing.badge(at: cg(road.startBadge), fill: GardenMazeDrawing.go, pointing: pointing, in: &g)
        // The tray: a wooden board with three cards (the tiles themselves move, so they are drawn on the moving layer).
        CatBalanceDrawing.hardPanel(cg(GardenMazeLayout.tray), radius: 24, fill: Color(hex: 0xF6E3C0), in: &g)
        for slot in GardenMazeLayout.traySlots {
            let card = Path(roundedRect: cg(slot), cornerRadius: 16)
            g.fill(card, with: .color(Color(hex: DesignTokens.Palette.paper)))
            g.stroke(card, with: .color(ink), lineWidth: 3)
        }
    }

    /// A little white picket fence across a broken road at `point` (the road runs along `d`).
    static func fence(at point: CGPoint, along d: CGPoint, in g: inout GraphicsContext) {
        let n = CGPoint(x: -d.y, y: d.x)
        var layer = g
        layer.translateBy(x: point.x, y: point.y)
        layer.rotate(by: .radians(atan2(n.y, n.x)))
        // In this frame x runs across the road; the pickets stand up (−y).
        for x in stride(from: -48.0, through: 48, by: 24) {
            var slat = Path()
            slat.move(to: CGPoint(x: x - 6, y: 14))
            slat.addLine(to: CGPoint(x: x - 6, y: -12))
            slat.addLine(to: CGPoint(x: x, y: -20))
            slat.addLine(to: CGPoint(x: x + 6, y: -12))
            slat.addLine(to: CGPoint(x: x + 6, y: 14))
            slat.closeSubpath()
            layer.fill(slat, with: .color(picket))
            layer.stroke(slat, with: .color(ink), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        }
        for y in [-6.0, 6.0] {
            let rail = Path(roundedRect: CGRect(x: -58, y: y - 3, width: 116, height: 6), cornerRadius: 3)
            layer.fill(rail, with: .color(picket))
            layer.stroke(rail, with: .color(ink), lineWidth: 2.5)
        }
    }

    /// 泡泡洗車屋, 魚仔小食檔 or 花園長凳, filling `rect` (about 120 × 96).
    static func destination(_ place: GardenMazeDestination, in r: CGRect, in g: inout GraphicsContext) {
        g.fill(Path(ellipseIn: CGRect(x: r.minX + 4, y: r.maxY - 14, width: r.width - 8, height: 16)), with: .color(ink.opacity(0.12)))
        switch place {
        case .carWash:
            let puddle = Path(ellipseIn: CGRect(x: r.minX + 4, y: r.maxY - 30, width: r.width - 8, height: 26))
            g.fill(puddle, with: .color(Color(hex: 0xBFE3F7)))
            g.stroke(puddle, with: .color(ink), lineWidth: 2.5)
            let body = Path(roundedRect: CGRect(x: r.midX - 40, y: r.maxY - 52, width: 80, height: 28), cornerRadius: 12)
            let roof = Path(roundedRect: CGRect(x: r.midX - 22, y: r.maxY - 70, width: 44, height: 24), cornerRadius: 10)
            for part in [roof, body] {
                g.fill(part, with: .color(Color(hex: 0x8CC6F0)))
                g.stroke(part, with: .color(ink), lineWidth: 3)
            }
            g.fill(Path(roundedRect: CGRect(x: r.midX - 16, y: r.maxY - 66, width: 32, height: 14), cornerRadius: 5),
                   with: .color(Color(hex: 0xE8F6FD)))
            for x in [r.midX - 24, r.midX + 24] {
                let wheel = Path(ellipseIn: CGRect(x: x - 9, y: r.maxY - 33, width: 18, height: 18))
                g.fill(wheel, with: .color(Color(hex: 0x4A3B30)))
                g.stroke(wheel, with: .color(ink), lineWidth: 2)
            }
            for (dx, dy, br) in [(-44.0, -74.0, 9.0), (-30.0, -88.0, 6.0), (36.0, -80.0, 8.0), (48.0, -64.0, 5.0), (10.0, -92.0, 6.5)] {
                let bubble = Path(ellipseIn: CGRect(x: r.midX + dx - br, y: r.maxY + dy - br, width: 2 * br, height: 2 * br))
                g.fill(bubble, with: .color(.white.opacity(0.85)))
                g.stroke(bubble, with: .color(Color(hex: 0x6FB1E6)), lineWidth: 2)
            }
        case .fishStand:
            let stand = Path(roundedRect: CGRect(x: r.midX - 38, y: r.maxY - 46, width: 76, height: 40), cornerRadius: 6)
            g.fill(stand, with: .color(Color(hex: 0x4C8FE0)))
            g.stroke(stand, with: .color(ink), lineWidth: 3)
            for x in [r.midX - 34, r.midX + 28] {
                g.fill(Path(CGRect(x: x, y: r.maxY - 80, width: 6, height: 36)), with: .color(Color(hex: 0x8A6A4A)))
            }
            let awning = Path(roundedRect: CGRect(x: r.midX - 46, y: r.maxY - 88, width: 92, height: 16), cornerRadius: 6)
            g.fill(awning, with: .color(.white))
            var stripes = g
            stripes.clip(to: awning)
            for x in stride(from: Double(r.midX) - 46, to: Double(r.midX) + 46, by: 16) {
                stripes.fill(Path(CGRect(x: x, y: Double(r.maxY) - 88, width: 8, height: 16)), with: .color(Color(hex: 0x4C8FE0)))
            }
            g.stroke(awning, with: .color(ink), lineWidth: 3)
            fish(at: CGPoint(x: r.midX, y: r.maxY - 30), size: 22, in: &g)
        case .parkBench:
            for x in [r.midX - 40, r.midX + 34] {
                g.fill(Path(CGRect(x: x, y: r.maxY - 32, width: 6, height: 24)), with: .color(Color(hex: 0x5B4636)))
            }
            for (y, h) in [(r.maxY - 70, 12.0), (r.maxY - 54, 12.0)] {
                let plank = Path(roundedRect: CGRect(x: r.midX - 50, y: y, width: 100, height: h), cornerRadius: 4)
                g.fill(plank, with: .color(Color(hex: 0xE8B77A)))
                g.stroke(plank, with: .color(ink), lineWidth: 2.5)
            }
            let seat = Path(roundedRect: CGRect(x: r.midX - 54, y: r.maxY - 38, width: 108, height: 12), cornerRadius: 4)
            g.fill(seat, with: .color(Color(hex: 0xD99B5E)))
            g.stroke(seat, with: .color(ink), lineWidth: 2.5)
        }
    }

    /// A little orange fish (the stand's sign).
    static func fish(at c: CGPoint, size: Double, in g: inout GraphicsContext) {
        let body = Path(ellipseIn: CGRect(x: c.x - size, y: c.y - size * 0.55, width: size * 1.6, height: size * 1.1))
        var tail = Path()
        tail.move(to: CGPoint(x: c.x + size * 0.5, y: c.y))
        tail.addLine(to: CGPoint(x: c.x + size, y: c.y - size * 0.45))
        tail.addLine(to: CGPoint(x: c.x + size, y: c.y + size * 0.45))
        tail.closeSubpath()
        for part in [tail, body] {
            g.fill(part, with: .color(Color(hex: 0xF2A65A)))
            g.stroke(part, with: .color(ink), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        }
        g.fill(Path(ellipseIn: CGRect(x: c.x - size * 0.6, y: c.y - size * 0.2, width: 5, height: 5)), with: .color(ink))
    }

    /// One road tile, centred at `centre`, `size` units square (130 = the slot), turned by `rotation` (only a wobble; tiles
    /// never rotate in play): a dirt square with the road from socket to socket in the theme's sand, exactly as it lies in
    /// the slot.
    static func tile(_ tile: GardenMazeTile, centre: CGPoint, size: Double, rotation: Double, palette: GardenMazeThemePalette,
                     in g: inout GraphicsContext) {
        let sand = Color(hex: palette.sand), sandEdge = Color(hex: palette.sandEdge)
        let k = size / 130
        var layer = g
        layer.translateBy(x: centre.x, y: centre.y)
        if rotation != 0 { layer.rotate(by: .radians(rotation)) }
        layer.scaleBy(x: k, y: k)
        let square = Path(roundedRect: CGRect(x: -65, y: -65, width: 130, height: 130), cornerRadius: 14)
        layer.fill(square.applying(CGAffineTransform(translationX: 0, y: 6)), with: .color(ink.opacity(0.85)))
        layer.fill(square, with: .color(dirt))
        var inside = layer
        inside.clip(to: square)
        let line = tile.centreLine(in: LineMatchRect(x: -65, y: -65, width: 130, height: 130))
        let width = GardenMazeLayout.roadWidth
        inside.stroke(polyline(line), with: .color(sandEdge), style: StrokeStyle(lineWidth: width, lineCap: .butt, lineJoin: .round))
        inside.stroke(polyline(line), with: .color(sand), style: StrokeStyle(lineWidth: width - 14, lineCap: .butt, lineJoin: .round))
        inside.stroke(polyline(line), with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [18, 16]))
        layer.stroke(square, with: .color(ink), lineWidth: 4)
    }

    // MARK: 補條馬路: the moving layer

    /// Under the car: the slot (empty, previewing, or with the right tile snapping in and the road lighting up), the tray
    /// glow, the tiles resting in the tray (the hovered one ringed), and the coral flag on the place once the road is whole.
    static func fixRoadUnder(_ board: GardenMazeBoard, held: GardenMazeHeldTile?, hover: Int?, roundStart: Double, now: Double,
                             reduceMotion: Bool, in g: inout GraphicsContext) {
        guard let road = board.fixRoadPuzzle else { return }
        let palette = board.question.theme.palette
        let slot = cg(road.slot)
        let centre = CGPoint(x: slot.midX, y: slot.midY)
        if let placed = board.placedTile {
            // The road lights up once along its whole length (1.2 s), then the coral flag stays on the place.
            if let at = board.placedAt, now >= at, now < at + 1.2, let whole = road.intactBranch {
                let glow = 0.55 * (1 - (now - at) / 1.2)
                for line in [road.approachLine, road.branchLine(whole)] {
                    g.stroke(polyline(line), with: .color(sunny.opacity(glow)),
                             style: StrokeStyle(lineWidth: GardenMazeLayout.roadWidth - 20, lineCap: .round, lineJoin: .round))
                }
            }
            let snap = board.placedAt.map { reduceMotion ? 1 : min(max((now - $0) / GardenMazeLayout.tileFlightSeconds, 0), 1) } ?? 1
            if snap >= 1 { tile(road.tiles[placed], centre: centre, size: 130, rotation: 0, palette: palette, in: &g) }
            if let whole = road.intactBranch { flag(on: cg(road.branches[whole].prop), in: &g) }
        } else {
            let previewing = held.map { GardenMazeLayout.previews($0.at, over: road.slot) } ?? false
            // "Hold it over first": a tile held over the slot (or, softer, a tray tile the pen hovers over) lights up the
            // roads it would join.
            let hovered = held == nil ? hover.flatMap { road.tiles.indices.contains($0) && $0 != board.wobblingTile(now: now) ? $0 : nil } : nil
            if let shown = previewing ? held?.tile : hovered, road.tiles.indices.contains(shown) {
                let joins = road.preview(road.tiles[shown])
                var lines = joins.branches.map(road.branchLine)
                if joins.meetsApproach { lines.append(road.approachLine) }
                for line in lines {
                    g.stroke(polyline(line), with: .color(sunny.opacity(previewing ? 0.45 : 0.3)),
                             style: StrokeStyle(lineWidth: GardenMazeLayout.roadWidth - 24, lineCap: .round, lineJoin: .round))
                }
            }
            if let hovered {
                g.stroke(Path(roundedRect: cg(GardenMazeLayout.traySlots[hovered]).insetBy(dx: -5, dy: -5), cornerRadius: 20),
                         with: .color(sunny), lineWidth: 6)
            }
            let hole = Path(roundedRect: slot, cornerRadius: 14)
            g.fill(hole, with: .color(previewing ? Color(hex: DesignTokens.Palette.sunnyPale) : dirt.opacity(0.9)))
            g.stroke(hole, with: .color(previewing ? glowEdge : ink),
                     style: StrokeStyle(lineWidth: previewing ? 6 : 4, lineCap: .round, dash: [14, 10]))
        }
        if GardenMazeCoach.trayGlows(board, roundStart: roundStart, now: now) {
            let alpha = reduceMotion ? 0.8 : 0.45 + 0.4 * (0.5 + 0.5 * sin(now * 2 * Double.pi * 0.9))
            for slot in GardenMazeLayout.traySlots {
                g.stroke(Path(roundedRect: cg(slot).insetBy(dx: -6, dy: -6), cornerRadius: 20), with: .color(sunny.opacity(alpha)),
                         lineWidth: 8)
            }
        }
        // The tiles still in the tray (not placed, not on the pen, not flying or wobbling in the slot).
        let away = board.wobblingTile(now: now)
        for index in road.tiles.indices where index != board.placedTile && index != held?.tile && index != away {
            let card = cg(GardenMazeLayout.traySlots[index])
            tile(road.tiles[index], centre: CGPoint(x: card.midX, y: card.midY), size: 130 * trayScale, rotation: 0,
                 palette: palette, in: &g)
        }
    }

    /// Over the car: a tile flying into the slot, a wrong tile wobbling there and floating back, and the tile on the pen
    /// (full size, so the child sees how it would lie).
    static func fixRoadOver(_ board: GardenMazeBoard, held: GardenMazeHeldTile?, flight: GardenMazeTileFlight?, now: Double,
                            reduceMotion: Bool, in g: inout GraphicsContext) {
        guard let road = board.fixRoadPuzzle else { return }
        let palette = board.question.theme.palette
        let slot = CGPoint(x: road.slot.midX, y: road.slot.midY)
        func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
        func ease(_ t: Double) -> Double { 1 - (1 - t) * (1 - t) }
        let flightSeconds = GardenMazeLayout.tileFlightSeconds
        // The right tile on its way in (it rests in the slot once the flight is over).
        if let placed = board.placedTile, let at = board.placedAt, !reduceMotion, now < at + flightSeconds {
            let from = flight.map { $0.tile == placed ? cg($0.from) : slot } ?? slot
            let t = ease(min(max((now - at) / flightSeconds, 0), 1))
            tile(road.tiles[placed], centre: lerp(from, slot, t), size: 130 * (trayScale + (1 - trayScale) * t), rotation: 0,
                 palette: palette, in: &g)
        }
        // A wrong tile: in, a wobble with a little 「?」-free shake, then back to its card (never a miss).
        if let wrong = board.wobblingTile(now: now), let at = board.lastWrongAt, road.tiles.indices.contains(wrong) {
            let home = cg(GardenMazeLayout.traySlots[wrong])
            let card = CGPoint(x: home.midX, y: home.midY)
            let t = now - at, back = GardenMazeBoard.wrongTileSeconds - flightSeconds
            let from = flight.map { $0.tile == wrong ? cg($0.from) : card } ?? card
            if reduceMotion {
                tile(road.tiles[wrong], centre: slot, size: 130, rotation: 0, palette: palette, in: &g)
            } else if t < flightSeconds {
                let k = ease(t / flightSeconds)
                tile(road.tiles[wrong], centre: lerp(from, slot, k), size: 130 * (trayScale + (1 - trayScale) * k), rotation: 0,
                     palette: palette, in: &g)
            } else if t < back {
                let wobble = 0.12 * sin((t - flightSeconds) * 26) * max(0, 1 - (t - flightSeconds) / (back - flightSeconds))
                tile(road.tiles[wrong], centre: slot, size: 130, rotation: wobble, palette: palette, in: &g)
            } else {
                let k = ease(min((t - back) / flightSeconds, 1))
                tile(road.tiles[wrong], centre: lerp(slot, card, k), size: 130 * (1 - (1 - trayScale) * k), rotation: 0,
                     palette: palette, in: &g)
            }
        }
        if let held, road.tiles.indices.contains(held.tile), board.placedTile == nil {
            tile(road.tiles[held.tile], centre: cg(held.at), size: 130, rotation: 0, palette: palette, in: &g)
        }
    }

    /// The coral flag on the place the whole road leads to (shown once the road is fixed, so it never gives the answer).
    static func flag(on prop: CGRect, in g: inout GraphicsContext) {
        let pole = CGPoint(x: prop.minX + 10, y: prop.minY + 4)
        g.stroke(Path { p in
            p.move(to: CGPoint(x: pole.x, y: pole.y + 46))
            p.addLine(to: pole)
        }, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        var pennant = Path()
        pennant.move(to: pole)
        pennant.addLine(to: CGPoint(x: pole.x + 30, y: pole.y + 9))
        pennant.addLine(to: CGPoint(x: pole.x, y: pole.y + 18))
        pennant.closeSubpath()
        g.fill(pennant, with: .color(goal))
        g.stroke(pennant, with: .color(ink), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
    }

    // MARK: 數住兜風: the road (static)

    /// The rainbow road in the theme's colours through every fork, its wrong lanes painted the same (a fork is a real
    /// choice: only the numbers tell the ways apart; every outline first, so roads meeting at a junction share one), each
    /// lane's nook, the friends' houses, the flower arch over the end, the green start arrow (behind the waiting car) and
    /// the coral goal arrow under the arch.
    static func countMap(_ road: GardenMazeCountRoute, palette: GardenMazeThemePalette, in g: inout GraphicsContext) {
        let lines = road.graph.edges.map { polyline($0.points) }
        for line in lines {
            g.stroke(line, with: .color(GardenMazeDrawing.ink),
                     style: StrokeStyle(lineWidth: GardenMazeLayout.roadWidth + 8, lineCap: .round, lineJoin: .round))
        }
        for (index, width) in rainbowWidths.enumerated() {
            let colour = Color(hex: palette.rainbow[index % palette.rainbow.count])
            for line in lines {
                g.stroke(line, with: .color(colour), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
        }
        for (fork, lanes) in road.forks.enumerated() {
            for (index, lane) in lanes.enumerated() {
                GardenMazeThemeDrawing.nook(lane.nook, at: cg(road.nook(fork: fork, lane: index)), palette: palette, in: &g)
            }
        }
        for index in road.mailboxes.indices { house(road.mailboxes[index].friend, in: cg(road.house(index)), in: &g) }
        arch(cg(road.arch), in: &g)
        let main = road.mainEdges
        let start = main.first.map { CGPoint(x: $0.direction(at: 0).x, y: $0.direction(at: 0).y) } ?? CGPoint(x: 1, y: 0)
        let end = main.last.map { edge -> CGPoint in
            let d = edge.direction(at: edge.length)
            return CGPoint(x: d.x, y: d.y)
        } ?? CGPoint(x: 1, y: 0)
        GardenMazeDrawing.badge(at: cg(road.startBadge), fill: GardenMazeDrawing.go, pointing: start, in: &g)
        GardenMazeDrawing.badge(at: cg(road.goalBadge), fill: GardenMazeDrawing.goal, pointing: end, in: &g)
    }

    /// A friend's cottage (each with its own roof and door sign), 120 × 104; its mailbox is on the moving layer.
    static func house(_ friend: GardenMazeFriend, in r: CGRect, in g: inout GraphicsContext) {
        let roofColour: UInt32
        switch friend {
        case .bunny: roofColour = 0xF49AB0
        case .duckling: roofColour = 0xFFD966
        case .squirrel: roofColour = 0xF2A65A
        }
        g.fill(Path(ellipseIn: CGRect(x: r.minX + 4, y: r.maxY - 12, width: r.width - 30, height: 14)), with: .color(ink.opacity(0.14)))
        let walls = Path(CGRect(x: r.minX + 14, y: r.minY + 42, width: 70, height: 58))
        g.fill(walls, with: .color(Color(hex: 0xFFF1DA)))
        g.stroke(walls, with: .color(ink), lineWidth: 3)
        var roof = Path()
        roof.move(to: CGPoint(x: r.minX + 4, y: r.minY + 48))
        roof.addLine(to: CGPoint(x: r.minX + 49, y: r.minY + 8))
        roof.addLine(to: CGPoint(x: r.minX + 94, y: r.minY + 48))
        roof.closeSubpath()
        g.fill(roof, with: .color(Color(hex: roofColour)))
        g.stroke(roof, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        let door = Path(roundedRect: CGRect(x: r.minX + 38, y: r.minY + 66, width: 22, height: 34), cornerRadius: 8)
        g.fill(door, with: .color(Color(hex: 0x8CC6F0)))
        g.stroke(door, with: .color(ink), lineWidth: 2.5)
        let window = Path(ellipseIn: CGRect(x: r.minX + 20, y: r.minY + 54, width: 14, height: 14))
        g.fill(window, with: .color(Color(hex: 0xFFF6C8)))
        g.stroke(window, with: .color(ink), lineWidth: 2)
        // The door sign says whose house it is (no words): two ears, a beak, a curly tail.
        let sign = CGPoint(x: r.minX + 49, y: r.minY + 34)
        switch friend {
        case .bunny:
            for dx in [-5.0, 5.0] {
                g.fill(Path(ellipseIn: CGRect(x: sign.x + dx - 3, y: sign.y - 9, width: 6, height: 16)), with: .color(.white))
                g.stroke(Path(ellipseIn: CGRect(x: sign.x + dx - 3, y: sign.y - 9, width: 6, height: 16)), with: .color(ink), lineWidth: 1.5)
            }
        case .duckling:
            g.fill(Path(ellipseIn: CGRect(x: sign.x - 7, y: sign.y - 7, width: 14, height: 14)), with: .color(Color(hex: 0xFFE071)))
            g.stroke(Path(ellipseIn: CGRect(x: sign.x - 7, y: sign.y - 7, width: 14, height: 14)), with: .color(ink), lineWidth: 1.5)
            g.fill(Path(ellipseIn: CGRect(x: sign.x + 5, y: sign.y - 2, width: 7, height: 4)), with: .color(Color(hex: 0xF5963C)))
        case .squirrel:
            g.stroke(Path { p in
                p.addArc(center: sign, radius: 7, startAngle: .degrees(90), endAngle: .degrees(400), clockwise: false)
            }, with: .color(Color(hex: 0xA0673A)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        }
    }

    /// The flower arch over the road's end: two posts, a leafy bow with pastel flowers, a yellow star on top.
    static func arch(_ r: CGRect, in g: inout GraphicsContext) {
        for x in [r.minX + 6, r.maxX - 20] {
            let post = Path(roundedRect: CGRect(x: x, y: r.minY + 30, width: 14, height: r.height - 30), cornerRadius: 5)
            g.fill(post, with: .color(Color(hex: 0xC9A27A)))
            g.stroke(post, with: .color(ink), lineWidth: 3)
        }
        var bow = Path()
        bow.move(to: CGPoint(x: r.minX + 13, y: r.minY + 44))
        bow.addQuadCurve(to: CGPoint(x: r.maxX - 13, y: r.minY + 44), control: CGPoint(x: r.midX, y: r.minY - 18))
        g.stroke(bow, with: .color(ink), style: StrokeStyle(lineWidth: 24, lineCap: .round))
        g.stroke(bow, with: .color(Color(hex: 0x93BC8E)), style: StrokeStyle(lineWidth: 18, lineCap: .round))
        let colours: [UInt32] = [0xF49AB0, 0xFFE071, 0xC3B3E6, 0xFFFFFF, 0x93A8E2]
        for index in 0..<9 {
            let t = Double(index) / 8, u = 1 - t
            let x = u * u * (r.minX + 13) + 2 * u * t * r.midX + t * t * (r.maxX - 13)
            let y = u * u * (r.minY + 44) + 2 * u * t * (r.minY - 18) + t * t * (r.minY + 44)
            GardenMazeDrawing.floret(at: CGPoint(x: x, y: y), radius: 5.5, colour: colours[index % colours.count], in: &g)
        }
        GardenMazeCharacterDrawing.sparkle(at: CGPoint(x: r.midX, y: r.minY + 2), radius: 14, in: &g)
    }

    // MARK: 數住兜風: the moving layer

    /// Paw prints behind the car (left, right, left …) instead of the maze's dots.
    static func pawTrail(_ dots: [LineMatchPoint], car: LineMatchPoint, in g: inout GraphicsContext) {
        let shown = dots.enumerated().filter { $0.offset % 2 == 0 && $0.element.distance(to: car) > 60 }
        for (step, item) in shown.enumerated() {
            let index = item.offset
            let next = dots[min(index + 1, dots.count - 1)], point = item.element
            let d = GardenMazeDrawing.direction(from: point, to: next)
            let side = step % 2 == 0 ? 10.0 : -10.0
            CatBalanceDrawing.paw(at: LineMatchPoint(x: point.x - d.y * side, y: point.y + d.x * side), scale: 0.7,
                                  colour: .white, opacity: 0.85, in: &g)
        }
    }

    /// The stepping stones 1…N on the main road (a bloomed one brightens, pops and grows petals), each wrong lane's stone
    /// with its number (it shakes when the car reaches it, never blooms), and the friends' mailboxes (the flag pops up with
    /// a gift in the slot once delivered).
    static func countLayer(_ board: GardenMazeBoard, now: Double, reduceMotion: Bool, in g: inout GraphicsContext) {
        guard let road = board.countRoute else { return }
        let radius = GardenMazeCountRoute.stoneRadius(road.stoneCount)
        for (index, s) in road.stoneArcLengths().enumerated() {
            let number = index + 1
            let bloomed = board.bloomed.contains(number)
            var pop = 1.0
            if bloomed, !reduceMotion, board.bloomTimes.indices.contains(index) {
                let t = now - board.bloomTimes[index]
                if t >= 0, t < 0.35 { pop = 1 + 0.2 * sin(Double.pi * t / 0.35) }
            }
            stone(number, at: cg(road.mainPoint(at: s).point), radius: radius * pop, colour: stoneColour(number), bloomed: bloomed,
                  in: &g)
        }
        for (fork, lanes) in road.forks.enumerated() {
            for (index, lane) in lanes.enumerated() {
                var shake = 0.0
                if !reduceMotion, let turn = board.wrongTurns.last(where: { $0.fork == fork && $0.lane == index }) {
                    let t = now - turn.at
                    if t >= 0, t < 0.6 { shake = 0.18 * sin(t * 32) * (1 - t / 0.6) }
                }
                stone(lane.number, at: cg(road.laneStone(fork: fork, lane: index)), radius: radius,
                      colour: stoneColour(lane.number), bloomed: false, tilt: shake, in: &g)
            }
        }
        for index in road.mailboxes.indices {
            let delivered = board.delivered.firstIndex(of: index)
            var pop = 1.0
            if let order = delivered, !reduceMotion, board.deliveryTimes.indices.contains(order) {
                let t = now - board.deliveryTimes[order]
                if t >= 0, t < 0.4 { pop = 1 + 0.25 * sin(Double.pi * t / 0.4) }
            }
            mailbox(road.mailboxes[index].friend, in: cg(road.house(index)), delivered: delivered != nil, pop: pop, in: &g)
        }
    }

    /// The way back from a wrong lane: sunny dots from the car to its fork and a slowly turning dashed ring round the
    /// junction ("drive back to the fork"; it never points along the right way).
    static func backToFork(_ guide: (junction: LineMatchPoint, dots: [LineMatchPoint])?, now: Double, reduceMotion: Bool,
                           in g: inout GraphicsContext) {
        guard let guide else { return }
        GardenMazeDrawing.wayAhead(guide.dots, now: now, reduceMotion: reduceMotion, in: &g)
        let r = 62 + (reduceMotion ? 0 : 5 * sin(now * 2 * Double.pi * 1.2))
        let ring = Path(ellipseIn: CGRect(x: guide.junction.x - r, y: guide.junction.y - r, width: 2 * r, height: 2 * r))
        g.fill(ring, with: .color(sunny.opacity(0.18)))
        g.stroke(ring, with: .color(sunny),
                 style: StrokeStyle(lineWidth: 8, dash: [14, 10], dashPhase: reduceMotion ? 0 : CGFloat(now * 20)))
        g.stroke(ring, with: .color(glowEdge.opacity(0.7)), lineWidth: 2)
    }

    /// One round stepping stone (seen from above and a little to the side) with its number, tilted by `tilt` radians (a
    /// wrong lane's shake); bloomed: pale gold with petals.
    static func stone(_ number: Int, at c: CGPoint, radius r: Double, colour: UInt32, bloomed: Bool, tilt: Double = 0,
                      in context: inout GraphicsContext) {
        var g = context
        if tilt != 0 {
            g.translateBy(x: c.x, y: c.y)
            g.rotate(by: .radians(tilt))
            g.translateBy(x: -c.x, y: -c.y)
        }
        let top = CGRect(x: c.x - r, y: c.y - r * 0.78, width: 2 * r, height: r * 1.56)
        g.fill(Path(ellipseIn: top.offsetBy(dx: 0, dy: 7)), with: .color(Color(hex: colour)))
        g.fill(Path(ellipseIn: top.offsetBy(dx: 0, dy: 7)), with: .color(ink.opacity(0.25)))
        g.stroke(Path(ellipseIn: top.offsetBy(dx: 0, dy: 7)), with: .color(ink), lineWidth: 3)
        if bloomed {
            for k in 0..<6 {
                let angle = Double(k) * Double.pi / 3
                let petal = CGRect(x: c.x + cos(angle) * r * 1.02 - r * 0.32, y: c.y + sin(angle) * r * 0.8 - r * 0.32,
                                   width: r * 0.64, height: r * 0.64)
                g.fill(Path(ellipseIn: petal), with: .color(Color(hex: 0xF7B5C9)))
                g.stroke(Path(ellipseIn: petal), with: .color(ink), lineWidth: 2)
            }
        }
        g.fill(Path(ellipseIn: top), with: .color(bloomed ? Color(hex: DesignTokens.Palette.sunnyPale) : Color(hex: colour)))
        g.stroke(Path(ellipseIn: top), with: .color(ink), lineWidth: 3)
        g.draw(Text("\(number)").font(CanvasFont.font(size: r * 1.05, weight: 900)).foregroundColor(ink),
               at: CGPoint(x: c.x, y: c.y - 2), anchor: .center)
    }

    /// The friend's mailbox at the house's side: its flag down until the gift is in, then up (coral) with the envelope.
    static func mailbox(_ friend: GardenMazeFriend, in r: CGRect, delivered: Bool, pop: Double, in g: inout GraphicsContext) {
        let colour: UInt32
        switch friend {
        case .bunny: colour = 0xE8584A
        case .duckling: colour = 0x4C8FE0
        case .squirrel: colour = 0x9C86D3
        }
        // At the cottage's corner, inside the house's box (the flag up just reaches its edge).
        g.fill(Path(CGRect(x: r.maxX - 29, y: r.minY + 66, width: 6, height: 36)), with: .color(Color(hex: 0x8A6A4A)))
        var layer = g
        layer.translateBy(x: r.maxX - 26, y: r.minY + 60)
        layer.scaleBy(x: pop, y: pop)
        let box = Path(roundedRect: CGRect(x: -16, y: -12, width: 32, height: 20), cornerRadius: 8)
        layer.fill(box, with: .color(Color(hex: colour)))
        layer.stroke(box, with: .color(ink), lineWidth: 2.5)
        if delivered {
            let envelope = Path(CGRect(x: -12, y: -22, width: 18, height: 12))
            layer.fill(envelope, with: .color(.white))
            layer.stroke(envelope, with: .color(ink), lineWidth: 1.5)
            layer.fill(Path(ellipseIn: CGRect(x: -6, y: -19, width: 6, height: 6)), with: .color(Color(hex: 0xF49AB0)))
        }
        // The flag: down along the box before, up after.
        let flag = delivered
            ? Path(CGRect(x: 14, y: -30, width: 4, height: 28)) : Path(CGRect(x: 14, y: -2, width: 4, height: 10))
        layer.fill(flag, with: .color(Color(hex: 0x6E6862)))
        let cloth = delivered
            ? Path(roundedRect: CGRect(x: 18, y: -30, width: 14, height: 10), cornerRadius: 2)
            : Path(roundedRect: CGRect(x: 18, y: 0, width: 10, height: 8), cornerRadius: 2)
        layer.fill(cloth, with: .color(delivered ? goal : Color(hex: 0xC9C4BE)))
        layer.stroke(cloth, with: .color(ink), lineWidth: 1.5)
    }
}
