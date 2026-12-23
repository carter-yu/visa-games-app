import SwiftUI
import VisaCore

/// 椰子糖車車迷宮's six garden themes (ADR 0027, UAT round 1): the backdrop behind every car game and the little vector
/// accents a theme scatters round the garden and plants in 車車搵路's flowerbeds; plus the nooks at the ends of 數住兜風's
/// wrong lanes and 車車搵路's ice-cream van and picnic. Pure drawing in stage units (1280 × 720), the `#3A2718` ink outline
/// on everything that matters; nothing is drawn in the parent corner (x ≥ 1060, y ≥ 560). 繡球草地 is 貓貓天平's own picture
/// book, exactly as 0.44.0 drew it.
enum GardenMazeThemeDrawing {
    static let ink = Color(hex: DesignTokens.Palette.ink)

    static func colour(_ hex: UInt32) -> Color { Color(hex: hex) }

    /// The garden behind a round: the sky, a sun (or the dusk glow), clouds, three rolling hills, the theme's accents along
    /// the edges, then a soft haze so the board stays the strongest thing on screen.
    static func backdrop(_ theme: GardenMazeTheme, in g: inout GraphicsContext) {
        if theme == .hydrangeaMeadow {
            CatBalanceDrawing.pictureBook(in: &g)
            return
        }
        let palette = theme.palette
        g.fill(Path(CGRect(x: 0, y: 0, width: 1280, height: 720)), with: .linearGradient(
            Gradient(stops: [.init(color: colour(palette.sky[0]), location: 0), .init(color: colour(palette.sky[1]), location: 0.6),
                             .init(color: colour(palette.sky[2]), location: 1)]),
            startPoint: CGPoint(x: 640, y: 0), endPoint: CGPoint(x: 640, y: 720)))
        // The sun high on the left (a low peach sun at dusk), behind everything.
        let sun = palette.dusk ? CGRect(x: 120, y: 330, width: 120, height: 120) : CGRect(x: 70, y: 150, width: 96, height: 96)
        g.fill(Path(ellipseIn: sun.insetBy(dx: -26, dy: -26)), with: .color(.white.opacity(palette.dusk ? 0.22 : 0.35)))
        g.fill(Path(ellipseIn: sun), with: .color(colour(palette.dusk ? 0xFFC9A0 : 0xFFF1B8).opacity(0.9)))
        for (cx, cy, scale) in [(96.0, 300.0, 0.9), (1196, 212, 0.62), (430, 238, 0.55)] {
            var cloud = Path()
            for (x, y, rx, ry) in [(0.0, 0.0, 58.0, 20.0), (-26, -12, 28, 20), (18, -18, 32, 24)] {
                cloud.addEllipse(in: CGRect(x: cx + (x - rx) * scale, y: cy + (y - ry) * scale, width: 2 * rx * scale,
                                            height: 2 * ry * scale))
            }
            g.fill(cloud, with: .color(.white.opacity(palette.dusk ? 0.3 : 0.55)))
        }
        if palette.dusk {
            var rng = CatBalanceGardenRNG(seed: 29)
            for _ in 0..<26 {
                let x = rng.uniform(20, 1260), y = rng.uniform(130, 330), r = rng.uniform(1.2, 2.4)
                g.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(0.75)))
            }
        }
        let outlines: [[CGPoint]] = [
            [CGPoint(x: 0, y: 500), CGPoint(x: 180, y: 452), CGPoint(x: 360, y: 470), CGPoint(x: 520, y: 488),
             CGPoint(x: 700, y: 508), CGPoint(x: 860, y: 452), CGPoint(x: 1040, y: 462), CGPoint(x: 1150, y: 468),
             CGPoint(x: 1230, y: 484), CGPoint(x: 1280, y: 478)],
            [CGPoint(x: 0, y: 548), CGPoint(x: 200, y: 520), CGPoint(x: 420, y: 540), CGPoint(x: 640, y: 546),
             CGPoint(x: 860, y: 552), CGPoint(x: 1060, y: 516), CGPoint(x: 1280, y: 530)],
            [CGPoint(x: 0, y: 600), CGPoint(x: 260, y: 580), CGPoint(x: 520, y: 600), CGPoint(x: 760, y: 598),
             CGPoint(x: 980, y: 596), CGPoint(x: 1140, y: 584), CGPoint(x: 1280, y: 592)]]
        for (points, hex) in zip(outlines, palette.hills) {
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
            g.fill(hill, with: .color(colour(hex)))
        }
        if theme == .seasidePark {
            // A strip of sea along the bottom, with little white wave crests (out of the parent corner).
            g.fill(Path(CGRect(x: 0, y: 652, width: 1060, height: 68)), with: .color(colour(0x9ED8F0).opacity(0.85)))
            for x in stride(from: 24.0, to: 1040, by: 64) {
                var crest = Path()
                crest.addArc(center: CGPoint(x: x, y: 676), radius: 12, startAngle: .degrees(200), endAngle: .degrees(340),
                             clockwise: false)
                g.stroke(crest, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        }
        var edge = g
        edge.clip(to: openArea)
        var rng = CatBalanceGardenRNG(seed: 11)
        var k = 0
        for x in stride(from: 20.0, to: 1300, by: 74) {
            defer { k += 1 }
            if x > 470, x < 810 { continue }
            accent(palette.accent, &rng, centre: CGPoint(x: x, y: 505 + 10 * sin(x / 90)), radius: 22 + Double(k % 3) * 4,
                   palette: palette.blooms[k % 2], far: true, dusk: palette.dusk, in: &edge)
        }
        for (index, spot) in [(34.0, 420.0, 52.0), (92, 486, 44), (24, 540, 46), (110, 568, 40), (40, 640, 54),
                              (1250, 384, 50), (1196, 446, 42), (1254, 488, 44)].enumerated() {
            accent(palette.accent, &rng, centre: CGPoint(x: spot.0, y: spot.1), radius: spot.2,
                   palette: palette.blooms[index % 2], far: false, dusk: palette.dusk, in: &edge)
        }
        if palette.dusk { fireflies(in: &edge) }
        g.fill(Path(CGRect(x: 0, y: 0, width: 1280, height: 720)), with: .color(.white.opacity(palette.dusk ? 0.12 : 0.22)))
    }

    /// Everywhere but the parent corner (x ≥ 1060, y ≥ 560).
    static var openArea: Path {
        var open = Path()
        open.move(to: CGPoint(x: 0, y: 0))
        open.addLine(to: CGPoint(x: 1280, y: 0))
        open.addLine(to: CGPoint(x: 1280, y: 560))
        open.addLine(to: CGPoint(x: 1060, y: 560))
        open.addLine(to: CGPoint(x: 1060, y: 720))
        open.addLine(to: CGPoint(x: 0, y: 720))
        open.closeSubpath()
        return open
    }

    /// One accent of a theme, about `radius` across: a sunflower, a hydrangea, a shell, a maple bush, a blossom tree or a
    /// lantern. `far` draws it soft and outline-free (the distant row along the hills).
    static func accent(_ kind: GardenMazeThemeAccent, _ rng: inout CatBalanceGardenRNG, centre c: CGPoint, radius r: Double,
                       palette: [UInt32], far: Bool, dusk: Bool, in g: inout GraphicsContext) {
        var layer = g
        if far { layer.opacity = 0.75 }
        let line = far ? 0.0 : 2.5
        switch kind {
        case .hydrangea:
            CatBalanceDrawing.hydrangea(&rng, centre: c, radius: r, palette: palette, leaf: far ? 0xBCD3B7 : 0x93BC8E,
                                        leaves: nil, floret: far ? 5.2 : 6.5, stroke: far ? nil : 0x5E6FB0, in: &layer)
        case .sunflower:
            leaves(at: c, radius: r, colour: 0x8DBE6E, line: line, in: &layer)
            var petals = Path()
            for index in 0..<12 {
                let a = Double(index) * Double.pi / 6
                petals.addEllipse(in: CGRect(x: c.x + cos(a) * r * 0.55 - r * 0.22, y: c.y + sin(a) * r * 0.55 - r * 0.22,
                                             width: r * 0.44, height: r * 0.44))
            }
            layer.fill(petals, with: .color(colour(palette[0])))
            if line > 0 { layer.stroke(petals, with: .color(ink.opacity(0.6)), lineWidth: 1.2) }
            let eye = Path(ellipseIn: CGRect(x: c.x - r * 0.36, y: c.y - r * 0.36, width: r * 0.72, height: r * 0.72))
            layer.fill(eye, with: .color(colour(0x8A5A2B)))
            if line > 0 { layer.stroke(eye, with: .color(ink), lineWidth: line) }
        case .shell:
            var fan = Path()
            fan.move(to: CGPoint(x: c.x, y: c.y + r * 0.55))
            fan.addArc(center: CGPoint(x: c.x, y: c.y + r * 0.55), radius: r * 0.95, startAngle: .degrees(200),
                       endAngle: .degrees(340), clockwise: false)
            fan.closeSubpath()
            layer.fill(fan, with: .color(colour(palette[0])))
            var ridges = Path()
            for a in stride(from: 215.0, through: 325, by: 22) {
                ridges.move(to: CGPoint(x: c.x, y: c.y + r * 0.55))
                let rad = a * Double.pi / 180
                ridges.addLine(to: CGPoint(x: c.x + cos(rad) * r * 0.9, y: c.y + r * 0.55 + sin(rad) * r * 0.9))
            }
            layer.stroke(ridges, with: .color(colour(palette[1])), lineWidth: 2)
            if line > 0 { layer.stroke(fan, with: .color(ink), style: StrokeStyle(lineWidth: line, lineJoin: .round)) }
            starfish(at: CGPoint(x: c.x + r * 0.75, y: c.y + r * 0.55), radius: r * 0.32, line: line, in: &layer)
        case .maple:
            leaves(at: c, radius: r, colour: palette[1], line: line, in: &layer)
            for (dx, dy, k) in [(-0.35, -0.2, 0.42), (0.3, -0.25, 0.38), (0.0, 0.25, 0.4)] {
                mapleLeaf(at: CGPoint(x: c.x + dx * r, y: c.y + dy * r), radius: r * k, colour: palette[0], line: line, in: &layer)
            }
            if !far { pumpkin(at: CGPoint(x: c.x + r * 0.7, y: c.y + r * 0.62), radius: r * 0.34, in: &layer) }
        case .blossom:
            let trunk = Path(roundedRect: CGRect(x: c.x - r * 0.09, y: c.y, width: r * 0.18, height: r * 0.8), cornerRadius: r * 0.05)
            layer.fill(trunk, with: .color(colour(0x8A6A4A)))
            if line > 0 { layer.stroke(trunk, with: .color(ink), lineWidth: line * 0.8) }
            var canopy = Path()
            for (dx, dy, k) in [(0.0, -0.2, 0.55), (-0.45, 0.05, 0.42), (0.45, 0.05, 0.42), (0.0, 0.2, 0.4)] {
                canopy.addEllipse(in: CGRect(x: c.x + dx * r - k * r, y: c.y + dy * r - k * r, width: 2 * k * r, height: 2 * k * r))
            }
            layer.fill(canopy, with: .color(colour(palette[2])))
            if line > 0 { layer.stroke(canopy, with: .color(ink.opacity(0.7)), lineWidth: 1.6) }
            for _ in 0..<7 {
                let x = c.x + rng.uniform(-0.7, 0.7) * r, y = c.y + rng.uniform(-0.6, 0.4) * r
                GardenMazeDrawing.floret(at: CGPoint(x: x, y: y), radius: r * 0.12, colour: palette[0], in: &layer)
            }
        case .lantern:
            let post = Path(CGRect(x: c.x - 2, y: c.y - r * 0.2, width: 4, height: r * 1.1))
            layer.fill(post, with: .color(colour(0x6B5446)))
            if dusk {
                layer.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.75, y: c.y - r * 0.95, width: r * 1.5, height: r * 1.5)),
                           with: .color(colour(0xFFE6A8).opacity(0.35)))
            }
            let body = Path(ellipseIn: CGRect(x: c.x - r * 0.38, y: c.y - r * 0.62, width: r * 0.76, height: r * 0.66))
            layer.fill(body, with: .color(colour(palette[0])))
            var ribs = Path()
            for dx in [-0.16, 0.0, 0.16] {
                ribs.move(to: CGPoint(x: c.x + dx * r, y: c.y - r * 0.6))
                ribs.addLine(to: CGPoint(x: c.x + dx * r, y: c.y - r * 0.0))
            }
            layer.stroke(ribs, with: .color(colour(palette[2]).opacity(0.8)), lineWidth: 1.5)
            if line > 0 { layer.stroke(body, with: .color(ink), lineWidth: line) }
            for y in [c.y - r * 0.66, c.y + r * 0.02] {
                let cap = Path(roundedRect: CGRect(x: c.x - r * 0.18, y: y - 3, width: r * 0.36, height: 6), cornerRadius: 2)
                layer.fill(cap, with: .color(colour(0x6B5446)))
            }
        }
    }

    static func leaves(at c: CGPoint, radius r: Double, colour hex: UInt32, line: Double, in g: inout GraphicsContext) {
        for angle in [150.0, 210.0, 330.0, 30.0] {
            let a = angle * Double.pi / 180
            let leaf = Path(ellipseIn: CGRect(x: c.x + cos(a) * r * 0.55 - r * 0.32, y: c.y + r * 0.35 + sin(a) * r * 0.25 - r * 0.16,
                                              width: r * 0.64, height: r * 0.32))
            g.fill(leaf, with: .color(colour(hex)))
            if line > 0 { g.stroke(leaf, with: .color(ink.opacity(0.5)), lineWidth: 1.2) }
        }
    }

    /// A five-lobed maple leaf.
    static func mapleLeaf(at c: CGPoint, radius r: Double, colour hex: UInt32, line: Double, in g: inout GraphicsContext) {
        var leaf = Path()
        for index in 0..<10 {
            let a = -Double.pi / 2 + Double(index) * Double.pi / 5
            let k = index % 2 == 0 ? r : r * 0.48
            let p = CGPoint(x: c.x + cos(a) * k, y: c.y + sin(a) * k)
            if index == 0 { leaf.move(to: p) } else { leaf.addLine(to: p) }
        }
        leaf.closeSubpath()
        g.fill(leaf, with: .color(colour(hex)))
        if line > 0 { g.stroke(leaf, with: .color(ink), style: StrokeStyle(lineWidth: line * 0.7, lineJoin: .round)) }
    }

    static func starfish(at c: CGPoint, radius r: Double, line: Double, in g: inout GraphicsContext) {
        var star = Path()
        for index in 0..<10 {
            let a = -Double.pi / 2 + Double(index) * Double.pi / 5
            let k = index % 2 == 0 ? r : r * 0.45
            let p = CGPoint(x: c.x + cos(a) * k, y: c.y + sin(a) * k)
            if index == 0 { star.move(to: p) } else { star.addLine(to: p) }
        }
        star.closeSubpath()
        g.fill(star, with: .color(colour(0xF5A06A)))
        if line > 0 { g.stroke(star, with: .color(ink), style: StrokeStyle(lineWidth: line * 0.7, lineJoin: .round)) }
    }

    static func pumpkin(at c: CGPoint, radius r: Double, in g: inout GraphicsContext) {
        var body = Path()
        for dx in [-0.45, 0.0, 0.45] {
            body.addEllipse(in: CGRect(x: c.x + dx * r - r * 0.55, y: c.y - r * 0.62, width: r * 1.1, height: r * 1.24))
        }
        g.fill(body, with: .color(colour(0xF2A65A)))
        g.stroke(body, with: .color(ink), lineWidth: 2)
        g.fill(Path(CGRect(x: c.x - 2.5, y: c.y - r * 0.95, width: 5, height: r * 0.4)), with: .color(colour(0x6E9F63)))
    }

    /// Little glowing dots over the dusk garden (static: the board's motion stays the car's).
    static func fireflies(in g: inout GraphicsContext) {
        var rng = CatBalanceGardenRNG(seed: 41)
        for _ in 0..<18 {
            let x = rng.uniform(30, 1250), y = rng.uniform(380, 640)
            g.fill(Path(ellipseIn: CGRect(x: x - 7, y: y - 7, width: 14, height: 14)), with: .color(colour(0xFFF1A8).opacity(0.28)))
            g.fill(Path(ellipseIn: CGRect(x: x - 2.2, y: y - 2.2, width: 4.4, height: 4.4)), with: .color(colour(0xFFF6C8)))
        }
    }

    // MARK: 數住兜風: the nook at a wrong lane's end

    /// What waits where a wrong lane ends (centred on `c`, about 68u across): a pond with a duck, a flowerbed, a little
    /// picket fence with flowers, or a mushroom patch. Friendly, never a barrier that looks like trouble.
    static func nook(_ kind: GardenMazeNook, at c: CGPoint, palette: GardenMazeThemePalette, in g: inout GraphicsContext) {
        let r = GardenMazeCountRoute.nookRadius
        switch kind {
        case .pond:
            let pond = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r * 0.7, width: 2 * r, height: 1.4 * r))
            g.fill(pond, with: .color(colour(0xA9D8F2)))
            g.stroke(pond, with: .color(ink), lineWidth: 3)
            let duck = Path(ellipseIn: CGRect(x: c.x - 9, y: c.y - 6, width: 18, height: 12))
            g.fill(duck, with: .color(colour(0xFFE071)))
            g.stroke(duck, with: .color(ink), lineWidth: 1.8)
            let head = Path(ellipseIn: CGRect(x: c.x + 3, y: c.y - 13, width: 10, height: 10))
            g.fill(head, with: .color(colour(0xFFE071)))
            g.stroke(head, with: .color(ink), lineWidth: 1.8)
            g.fill(Path(ellipseIn: CGRect(x: c.x + 12, y: c.y - 9, width: 6, height: 3.5)), with: .color(colour(0xF5963C)))
        case .flowerbed:
            let bed = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r * 0.75, width: 2 * r, height: 1.5 * r))
            g.fill(bed, with: .color(colour(palette.hedgeTop)))
            g.stroke(bed, with: .color(ink), lineWidth: 3)
            for (index, spot) in [(-14.0, -6.0), (2, -12), (16, -2), (-4, 8), (12, 12), (-18, 10)].enumerated() {
                GardenMazeDrawing.floret(at: CGPoint(x: c.x + spot.0, y: c.y + spot.1), radius: 5.5,
                                         colour: palette.florets[index % palette.florets.count], in: &g)
            }
        case .fence:
            for x in stride(from: -30.0, through: 30, by: 15) {
                var slat = Path()
                slat.move(to: CGPoint(x: c.x + x - 5, y: c.y + 14))
                slat.addLine(to: CGPoint(x: c.x + x - 5, y: c.y - 8))
                slat.addLine(to: CGPoint(x: c.x + x, y: c.y - 15))
                slat.addLine(to: CGPoint(x: c.x + x + 5, y: c.y - 8))
                slat.addLine(to: CGPoint(x: c.x + x + 5, y: c.y + 14))
                slat.closeSubpath()
                g.fill(slat, with: .color(colour(0xFFFDF6)))
                g.stroke(slat, with: .color(ink), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            }
            let rail = Path(roundedRect: CGRect(x: c.x - 38, y: c.y - 2, width: 76, height: 6), cornerRadius: 3)
            g.fill(rail, with: .color(colour(0xFFFDF6)))
            g.stroke(rail, with: .color(ink), lineWidth: 2)
            for (index, x) in [-24.0, 8, 26].enumerated() {
                GardenMazeDrawing.floret(at: CGPoint(x: c.x + x, y: c.y + 18), radius: 5,
                                         colour: palette.florets[index % palette.florets.count], in: &g)
            }
        case .mushrooms:
            for (dx, dy, k) in [(-12.0, 4.0, 1.0), (14.0, 8.0, 0.75)] {
                let stem = Path(roundedRect: CGRect(x: c.x + dx - 5 * k, y: c.y + dy - 4 * k, width: 10 * k, height: 18 * k),
                                cornerRadius: 3)
                g.fill(stem, with: .color(colour(0xFFF6E6)))
                g.stroke(stem, with: .color(ink), lineWidth: 2)
                var cap = Path()
                cap.addArc(center: CGPoint(x: c.x + dx, y: c.y + dy - 2 * k), radius: 16 * k, startAngle: .degrees(180),
                           endAngle: .degrees(0), clockwise: false)
                cap.closeSubpath()
                g.fill(cap, with: .color(colour(0xE8584A)))
                g.stroke(cap, with: .color(ink), lineWidth: 2.5)
                for (sx, sy) in [(-7.0, -8.0), (5.0, -11.0), (9.0, -5.0)] {
                    g.fill(Path(ellipseIn: CGRect(x: c.x + dx + sx * k - 2.5, y: c.y + dy + sy * k - 2.5, width: 5, height: 5)),
                           with: .color(.white))
                }
            }
        }
    }

    // MARK: 車車搵路: the new goal props (104 × 92)

    /// 雪糕車: a little pastel van with a big cone on its roof and a serving hatch.
    static func iceCreamVan(in r: CGRect, in g: inout GraphicsContext) {
        g.fill(Path(ellipseIn: CGRect(x: r.minX + 4, y: r.maxY - 12, width: r.width - 8, height: 14)), with: .color(ink.opacity(0.14)))
        let body = Path(roundedRect: CGRect(x: r.minX + 6, y: r.minY + 40, width: r.width - 12, height: 40), cornerRadius: 10)
        g.fill(body, with: .color(colour(0xBFE6EF)))
        g.stroke(body, with: .color(ink), lineWidth: 3)
        let hatch = Path(roundedRect: CGRect(x: r.minX + 18, y: r.minY + 48, width: 38, height: 18), cornerRadius: 4)
        g.fill(hatch, with: .color(colour(0xFFF6C8)))
        g.stroke(hatch, with: .color(ink), lineWidth: 2.5)
        let awning = Path(roundedRect: CGRect(x: r.minX + 14, y: r.minY + 42, width: 46, height: 7), cornerRadius: 3)
        g.fill(awning, with: .color(colour(0xF49AB0)))
        g.stroke(awning, with: .color(ink), lineWidth: 2)
        for x in [r.minX + 26, r.maxX - 24] {
            let wheel = Path(ellipseIn: CGRect(x: x - 9, y: r.minY + 72, width: 18, height: 18))
            g.fill(wheel, with: .color(colour(0x4A3B30)))
            g.stroke(wheel, with: .color(ink), lineWidth: 2)
        }
        var cone = Path()
        cone.move(to: CGPoint(x: r.midX + 16, y: r.minY + 40))
        cone.addLine(to: CGPoint(x: r.midX + 4, y: r.minY + 18))
        cone.addLine(to: CGPoint(x: r.midX + 28, y: r.minY + 18))
        cone.closeSubpath()
        g.fill(cone, with: .color(colour(0xE8B77A)))
        g.stroke(cone, with: .color(ink), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        let scoop = Path(ellipseIn: CGRect(x: r.midX + 2, y: r.minY + 2, width: 28, height: 22))
        g.fill(scoop, with: .color(colour(0xF7B5C9)))
        g.stroke(scoop, with: .color(ink), lineWidth: 2.5)
        g.fill(Path(ellipseIn: CGRect(x: r.midX + 13, y: r.minY - 3, width: 7, height: 7)), with: .color(colour(0xE8584A)))
    }

    /// 野餐墊: a checked blanket with a basket and an apple.
    static func picnic(in r: CGRect, in g: inout GraphicsContext) {
        var blanket = Path()
        blanket.move(to: CGPoint(x: r.minX + 14, y: r.minY + 44))
        blanket.addLine(to: CGPoint(x: r.maxX - 4, y: r.minY + 44))
        blanket.addLine(to: CGPoint(x: r.maxX - 14, y: r.maxY - 6))
        blanket.addLine(to: CGPoint(x: r.minX + 4, y: r.maxY - 6))
        blanket.closeSubpath()
        g.fill(blanket.applying(CGAffineTransform(translationX: 0, y: 4)), with: .color(ink.opacity(0.18)))
        g.fill(blanket, with: .color(colour(0xFFF6DF)))
        var checks = g
        checks.clip(to: blanket)
        for row in 0..<4 {
            for column in 0..<7 where (row + column) % 2 == 0 {
                checks.fill(Path(CGRect(x: Double(r.minX) + Double(column) * 15, y: Double(r.minY) + 44 + Double(row) * 11,
                                        width: 15, height: 11)), with: .color(colour(0x9ED8F0).opacity(0.8)))
            }
        }
        g.stroke(blanket, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        let basket = Path(roundedRect: CGRect(x: r.midX - 26, y: r.minY + 30, width: 40, height: 26), cornerRadius: 6)
        g.fill(basket, with: .color(colour(0xD99B5E)))
        g.stroke(basket, with: .color(ink), lineWidth: 2.5)
        var handle = Path()
        handle.addArc(center: CGPoint(x: r.midX - 6, y: r.minY + 32), radius: 15, startAngle: .degrees(180), endAngle: .degrees(0),
                      clockwise: false)
        g.stroke(handle, with: .color(ink), lineWidth: 3)
        let apple = Path(ellipseIn: CGRect(x: r.midX + 20, y: r.minY + 50, width: 16, height: 16))
        g.fill(apple, with: .color(colour(0xE8584A)))
        g.stroke(apple, with: .color(ink), lineWidth: 2)
    }
}
