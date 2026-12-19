import AppKit
import SwiftUI
import VisaCore

/// 椰子糖, the family's silver tabby: the butterfly-fairy photo sticker 貓貓天平 already ships
/// (`Resources/CatBalance/cat-centre-butterfly-clean-sticker.png`, loaded once by `CatBalanceArt`; read from that folder,
/// never copied; ADR 0027). A missing file draws a vector cat instead, and the game still plays.
@MainActor
enum GardenMazeCharacterArt {
    static var sticker: NSImage? { CatBalanceArt.images.mascot }
}

/// How 椰子糖 sits at the wheel at one moment. The photo is never distorted: she only turns about her waist (`tilt`,
/// radians), rises (`lift`, car units), and may show the curious "?" or the waving sparkles.
struct GardenMazePose: Equatable {
    var tilt = 0.0
    var lift = 0.0
    var question = false
    var sparkles = false

    static let resting = GardenMazePose()
}

/// Draws 椰子糖 in the car's own units (see `GardenMazeCarDrawing`): her waist on the cabin's rim, everything below it
/// clipped away (the door covers it).
enum GardenMazeCharacterDrawing {
    /// The sticker's size in car units (745 × 1172 px) and where her paws are (60% down: on the rim, at the wheel).
    static let stickerHeight = 150.0
    static let stickerWidth = 150.0 * 745 / 1172
    static let waist = 0.6
    static let ink = Color(hex: DesignTokens.Palette.ink)

    /// Each mood's pose at `now` (Reduce Motion: no sway, bob or hop; the curious tilt and the "?" stay).
    static func pose(_ mood: GardenMazeMood, now: Double, reduceMotion: Bool) -> GardenMazePose {
        let still = reduceMotion
        switch mood {
        case .waving:
            // A gentle side-to-side sway, as if waving hello from the car, with two sparkles.
            return GardenMazePose(tilt: still ? 0 : 0.12 * sin(now * 2 * Double.pi * 1.2), sparkles: true)
        case .driving:
            return GardenMazePose(tilt: still ? 0 : 0.05 * sin(now * 2 * Double.pi * 3),
                                  lift: still ? 0 : 1.5 * abs(sin(now * 2 * Double.pi * 3.5)))
        case .curious:
            // Curious, not sad: she leans to look, a small "?" over her head.
            return GardenMazePose(tilt: -0.2, question: true)
        case .waiting:
            return GardenMazePose(lift: still ? 0 : 2 * sin(now * 2 * Double.pi * 0.5))
        case .cheering:
            return GardenMazePose(tilt: still ? 0 : 0.16 * sin(now * 2 * Double.pi * 1.6), sparkles: true)
        }
    }

    /// 椰子糖 at the wheel (`image` is the resolved sticker; nil draws the vector cat), in the car's units and mirror. The
    /// "?" and the sparkles are `extras`, drawn by the caller in stage space so the "?" never reads mirrored.
    static func driver(_ image: GraphicsContext.ResolvedImage?, pose: GardenMazePose, in g: inout GraphicsContext) {
        let pivot = CGPoint(x: GardenMazeCarDrawing.driverX, y: GardenMazeCarDrawing.rimY)
        var layer = g
        // Nothing below the rim: the door hides her tutu and her ballet shoes.
        layer.clip(to: Path(CGRect(x: -240, y: -420, width: 480, height: 420 + GardenMazeCarDrawing.rimY + 4)))
        layer.translateBy(x: pivot.x, y: pivot.y - pose.lift)
        if pose.tilt != 0 { layer.rotate(by: .radians(pose.tilt)) }
        if let image {
            let rect = CGRect(x: -stickerWidth / 2, y: -waist * stickerHeight, width: stickerWidth, height: stickerHeight)
            layer.draw(image, in: rect)
        } else {
            vectorCat(in: &layer)
        }
    }

    /// The "?" and the sparkles over the driver of a car at `car` (stage units; `scale` is the car's), placed for the way
    /// the car faces but never mirrored themselves.
    static func extras(_ pose: GardenMazePose, car: CGPoint, facingLeft: Bool, scale: Double, in g: inout GraphicsContext) {
        let side = facingLeft ? -1.0 : 1.0
        func stage(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: car.x + side * x * scale, y: car.y + (y - pose.lift) * scale)
        }
        if pose.question {
            questionBubble(at: stage(GardenMazeCarDrawing.driverX + 44, -124), trail: side, scale: scale, in: &g)
        }
        if pose.sparkles {
            for (x, y, r) in [(-50.0, -96.0, 9.0), (34.0, -110.0, 7.0)] {
                sparkle(at: stage(GardenMazeCarDrawing.driverX + x, y), radius: r * scale, in: &g)
            }
        }
    }

    /// The fallback: a round silver-tabby head with ears, stripes, green eyes and a pink bow (waist at the origin).
    static func vectorCat(in g: inout GraphicsContext) {
        let fur = Color(hex: 0xC9C4BE)
        for side in [-1.0, 1.0] {
            var ear = Path()
            ear.move(to: CGPoint(x: side * 10, y: -84))
            ear.addLine(to: CGPoint(x: side * 24, y: -104))
            ear.addLine(to: CGPoint(x: side * 28, y: -76))
            ear.closeSubpath()
            g.fill(ear, with: .color(fur))
            g.stroke(ear, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        }
        let chest = Path(roundedRect: CGRect(x: -20, y: -46, width: 40, height: 50), cornerRadius: 16)
        g.fill(chest, with: .color(fur))
        g.stroke(chest, with: .color(ink), lineWidth: 3)
        let head = Path(ellipseIn: CGRect(x: -28, y: -92, width: 56, height: 50))
        g.fill(head, with: .color(fur))
        g.stroke(head, with: .color(ink), lineWidth: 3.5)
        var stripes = Path()
        for x in [-8.0, 0, 8] {
            stripes.move(to: CGPoint(x: x, y: -90))
            stripes.addLine(to: CGPoint(x: x * 0.8, y: -80))
        }
        g.stroke(stripes, with: .color(Color(hex: 0x6E6862)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        for x in [-11.0, 11] {
            g.fill(Path(ellipseIn: CGRect(x: x - 5, y: -72, width: 10, height: 11)), with: .color(Color(hex: 0x8DBE6E)))
            g.fill(Path(ellipseIn: CGRect(x: x - 2, y: -69, width: 4, height: 7)), with: .color(ink))
        }
        g.fill(Path(ellipseIn: CGRect(x: -3, y: -59, width: 6, height: 4)), with: .color(Color(hex: 0xE8A0A8)))
        var bow = Path()
        bow.move(to: CGPoint(x: 0, y: -40))
        bow.addLine(to: CGPoint(x: -14, y: -47))
        bow.addLine(to: CGPoint(x: -14, y: -33))
        bow.closeSubpath()
        bow.move(to: CGPoint(x: 0, y: -40))
        bow.addLine(to: CGPoint(x: 14, y: -47))
        bow.addLine(to: CGPoint(x: 14, y: -33))
        bow.closeSubpath()
        g.fill(bow, with: .color(Color(hex: 0xF49AB0)))
        g.stroke(bow, with: .color(ink), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
    }

    /// A cream thought bubble with a "?" (no red, no cross); its two little dots trail back toward her (`trail` = the side
    /// the car faces).
    static func questionBubble(at centre: CGPoint, trail: Double, scale: Double, in g: inout GraphicsContext) {
        let r = 20 * scale
        let bubble = Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: 2 * r, height: 2 * r))
        g.fill(bubble, with: .color(Color(hex: DesignTokens.Palette.paper)))
        g.stroke(bubble, with: .color(ink), lineWidth: 3 * scale)
        for (dx, dy, dot) in [(-18.0, 22.0, 5.0), (-26.0, 32.0, 3.0)] {
            let c = CGPoint(x: centre.x + trail * dx * scale, y: centre.y + dy * scale)
            let shape = Path(ellipseIn: CGRect(x: c.x - dot * scale, y: c.y - dot * scale, width: 2 * dot * scale,
                                               height: 2 * dot * scale))
            g.fill(shape, with: .color(Color(hex: DesignTokens.Palette.paper)))
            g.stroke(shape, with: .color(ink), lineWidth: 2 * scale)
        }
        g.draw(Text("?").font(CanvasFont.font(size: 28 * scale, weight: 900)).foregroundColor(ink), at: centre, anchor: .center)
    }

    /// A little sunny sparkle (waving hello, cheering).
    static func sparkle(at centre: CGPoint, radius r: Double, in g: inout GraphicsContext) {
        var star = Path()
        for index in 0..<8 {
            let angle = Double(index) * Double.pi / 4
            let radius = index % 2 == 0 ? r : r * 0.38
            let point = CGPoint(x: centre.x + radius * cos(angle), y: centre.y + radius * sin(angle))
            if index == 0 { star.move(to: point) } else { star.addLine(to: point) }
        }
        star.closeSubpath()
        g.fill(star, with: .color(Color(hex: DesignTokens.Palette.sunny)))
        g.stroke(star, with: .color(ink), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
    }
}

/// 椰子糖 on her own, waist up, drawn into its frame (no size of its own): for small places that show her without a car.
struct GardenMazeCharacterView: View {
    var mood: GardenMazeMood = .waving

    var body: some View {
        let sticker = GardenMazeCharacterArt.sticker
        let mood = self.mood
        Canvas { context, size in
            // Waist up: about 100 × 130 car units above the rim.
            let scale = min(size.width / 110, size.height / 140)
            var g = context
            g.translateBy(x: size.width / 2 - GardenMazeCarDrawing.driverX * scale,
                          y: size.height - 8 * scale - GardenMazeCarDrawing.rimY * scale)
            g.scaleBy(x: scale, y: scale)
            let image = sticker.map { g.resolve(Image(nsImage: $0)) }
            GardenMazeCharacterDrawing.driver(image, pose: GardenMazeCharacterDrawing.pose(mood, now: 0, reduceMotion: true),
                                              in: &g)
        }
        .accessibilityHidden(true)
    }
}
