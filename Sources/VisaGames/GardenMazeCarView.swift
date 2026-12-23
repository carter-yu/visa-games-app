import SwiftUI
import VisaCore

/// 椰子糖車車迷宮's chunky toy cars (ADR 0027; mockups 01–03): a rounded convertible with a big ink outline, fat tyres, mint
/// fenders and bumpers, a round headlight and a tall windscreen. Each car game has its own paint (車車搵路's pastel yellow
/// with a pink door; 補條馬路's red and 數住兜風's sky-blue convertibles); the round's theme tints the trim and the seat
/// (UAT round 1). Vector only, so it stays sharp on the TV.
struct GardenMazeCarStyle: Equatable {
    let body: Color
    let trim: Color
    let door: Color
    let seat: Color

    /// 車車搵路: pastel yellow, mint trim, a pink door (mockup 01).
    static let toyYellow = GardenMazeCarStyle(body: Color(hex: 0xFFE27A), trim: Color(hex: 0x8EDCC4),
                                              door: Color(hex: 0xF7B5C9), seat: Color(hex: 0xE58FAE))
    /// 補條馬路 (Batch 2): the red convertible (mockup 02).
    static let red = GardenMazeCarStyle(body: Color(hex: 0xEE6A5E), trim: Color(hex: 0xF4F1EA),
                                        door: Color(hex: 0xD9534A), seat: Color(hex: 0x8C3B36))
    /// 數住兜風＋派禮物 (Batch 2): the sky-blue convertible (mockup 03).
    static let skyBlue = GardenMazeCarStyle(body: Color(hex: 0x8CC6F0), trim: Color(hex: 0xF4F1EA),
                                            door: Color(hex: 0x6FB1E6), seat: Color(hex: 0x5D8FC9))

    static func of(_ submode: GardenMazeSubmode) -> GardenMazeCarStyle {
        switch submode {
        case .carWalk: return .toyYellow
        case .fixRoad: return .red
        case .countDelivery: return .skyBlue
        }
    }

    /// The car game's car with the theme's trim and seat (its body and door stay the game's own).
    static func of(_ submode: GardenMazeSubmode, theme: GardenMazeTheme) -> GardenMazeCarStyle {
        let base = of(submode), palette = theme.palette
        return GardenMazeCarStyle(body: base.body, trim: Color(hex: palette.carTrim), door: base.door,
                                  seat: Color(hex: palette.carSeat))
    }
}

/// The car in its own units: facing right, the origin on the road between the wheels, y down. The caller places, mirrors,
/// turns and scales it (`scale` maps car units to stage units). Drawn in two layers so the driver sits in the cabin: the
/// seat behind her (`back`), then the body, door, wheels and windscreen in front of her (`front`).
enum GardenMazeCarDrawing {
    /// Car units to stage units: about 112u nose to tail on the stage, a little under the corridor floor.
    static let scale = 0.8
    static let ink = Color(hex: DesignTokens.Palette.ink)
    static let tyre = Color(hex: 0x4A3B30)
    static let hub = Color(hex: DesignTokens.Palette.paper)
    static let glass = Color(hex: 0xCFEAF7)
    static let headlight = Color(hex: 0xFFF6C8)
    static let tailLight = Color(hex: 0xF28A7A)
    static let wheels = [CGPoint(x: -40, y: 22), CGPoint(x: 42, y: 22)]
    static let tyreRadius = 17.0
    /// The cabin's rim (the door's top edge): the driver's waist sits on it.
    static let rimY = -22.0
    /// Where the driver sits: the cabin's middle, between the seat and the windscreen.
    static let driverX = -8.0

    /// The soft shadow under the car (drawn first, on the road).
    static func shadow(in g: inout GraphicsContext) {
        g.fill(Path(ellipseIn: CGRect(x: -74, y: 26, width: 150, height: 20)), with: .color(ink.opacity(0.16)))
    }

    /// Behind the driver: the seat back.
    static func back(_ style: GardenMazeCarStyle, in g: inout GraphicsContext) {
        let seat = Path(roundedRect: CGRect(x: -40, y: -50, width: 20, height: 34), cornerRadius: 8)
        g.fill(seat, with: .color(style.seat))
        g.stroke(seat, with: .color(ink), lineWidth: 3)
    }

    /// In front of the driver: body, door, fenders, bumpers, lights, wheels (turned by `wheelTurn` radians), the steering
    /// wheel and the windscreen.
    static func front(_ style: GardenMazeCarStyle, wheelTurn: Double, in g: inout GraphicsContext) {
        var body = Path()
        body.move(to: CGPoint(x: -62, y: 18))
        body.addLine(to: CGPoint(x: -66, y: -4))
        body.addQuadCurve(to: CGPoint(x: -56, y: -24), control: CGPoint(x: -68, y: -20))
        body.addLine(to: CGPoint(x: -32, y: -26))
        body.addLine(to: CGPoint(x: -30, y: rimY))
        body.addLine(to: CGPoint(x: 16, y: rimY))
        body.addLine(to: CGPoint(x: 20, y: -26))
        body.addQuadCurve(to: CGPoint(x: 56, y: -18), control: CGPoint(x: 40, y: -28))
        body.addQuadCurve(to: CGPoint(x: 68, y: 2), control: CGPoint(x: 68, y: -14))
        body.addLine(to: CGPoint(x: 64, y: 18))
        body.closeSubpath()
        g.fill(body, with: .color(style.body))
        // A soft highlight along the top of the body.
        g.stroke(Path { p in
            p.move(to: CGPoint(x: -54, y: -16))
            p.addLine(to: CGPoint(x: -36, y: -18))
        }, with: .color(.white.opacity(0.7)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        g.stroke(body, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineJoin: .round))

        let door = Path(roundedRect: CGRect(x: -28, y: -17, width: 38, height: 29), cornerRadius: 8)
        g.fill(door, with: .color(style.door))
        g.stroke(door, with: .color(ink), lineWidth: 3)
        g.stroke(Path { p in
            p.move(to: CGPoint(x: 0, y: -8))
            p.addLine(to: CGPoint(x: 6, y: -8))
        }, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineCap: .round))

        for (x, width) in [(60.0, 12.0), (-72.0, 12.0)] {
            let bumper = Path(roundedRect: CGRect(x: x, y: 6, width: width, height: 12), cornerRadius: 5)
            g.fill(bumper, with: .color(style.trim))
            g.stroke(bumper, with: .color(ink), lineWidth: 3)
        }
        let lamp = Path(ellipseIn: CGRect(x: 51, y: -15, width: 14, height: 14))
        g.fill(lamp, with: .color(headlight))
        g.stroke(lamp, with: .color(ink), lineWidth: 3)
        g.fill(Path(ellipseIn: CGRect(x: 55, y: -12, width: 4, height: 4)), with: .color(.white))
        let tail = Path(roundedRect: CGRect(x: -68, y: -14, width: 6, height: 10), cornerRadius: 2)
        g.fill(tail, with: .color(tailLight))
        g.stroke(tail, with: .color(ink), lineWidth: 2)

        for wheel in wheels {
            // The fender: an ink arc with the trim colour inside it.
            let fender = Path { p in
                p.addArc(center: wheel, radius: 23, startAngle: .degrees(195), endAngle: .degrees(345), clockwise: false)
            }
            g.stroke(fender, with: .color(ink), style: StrokeStyle(lineWidth: 13, lineCap: .round))
            g.stroke(fender, with: .color(style.trim), style: StrokeStyle(lineWidth: 8, lineCap: .round))
            let tyreRect = CGRect(x: wheel.x - tyreRadius, y: wheel.y - tyreRadius, width: 2 * tyreRadius, height: 2 * tyreRadius)
            g.fill(Path(ellipseIn: tyreRect), with: .color(tyre))
            g.stroke(Path(ellipseIn: tyreRect), with: .color(ink), lineWidth: 3)
            let hubRect = CGRect(x: wheel.x - 8, y: wheel.y - 8, width: 16, height: 16)
            g.fill(Path(ellipseIn: hubRect), with: .color(hub))
            g.stroke(Path(ellipseIn: hubRect), with: .color(ink), lineWidth: 2.5)
            var spokes = Path()
            for index in 0..<3 {
                let angle = wheelTurn + Double(index) * 2 * Double.pi / 3
                spokes.move(to: wheel)
                spokes.addLine(to: CGPoint(x: wheel.x + 7 * cos(angle), y: wheel.y + 7 * sin(angle)))
            }
            g.stroke(spokes, with: .color(ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        }

        // The steering wheel the driver holds, then the windscreen in front of her.
        g.stroke(Path { p in
            p.move(to: CGPoint(x: 14, y: rimY))
            p.addLine(to: CGPoint(x: 9, y: -32))
        }, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        g.stroke(Path(ellipseIn: CGRect(x: -1, y: -42, width: 18, height: 18)), with: .color(ink), lineWidth: 3.5)
        var screen = Path()
        screen.move(to: CGPoint(x: 18, y: -24))
        screen.addLine(to: CGPoint(x: 27, y: -24))
        screen.addLine(to: CGPoint(x: 40, y: -58))
        screen.addLine(to: CGPoint(x: 31, y: -58))
        screen.closeSubpath()
        g.fill(screen, with: .color(glass.opacity(0.85)))
        g.stroke(screen, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
        g.stroke(Path { p in
            p.move(to: CGPoint(x: 26, y: -30))
            p.addLine(to: CGPoint(x: 32, y: -46))
        }, with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
    }
}

/// A car with 椰子糖 at the wheel, drawn into its frame (it has no size of its own): for small places such as 迷宮設定's
/// header. The board draws the same pieces into its own canvas.
struct GardenMazeCarView: View {
    var style: GardenMazeCarStyle = .toyYellow
    var facingLeft = false

    var body: some View {
        let sticker = GardenMazeCharacterArt.sticker
        Canvas { context, size in
            // The car and its driver span about 150 × 160 car units around (0, −40).
            let scale = min(size.width / 160, size.height / 160)
            var g = context
            g.translateBy(x: size.width / 2, y: size.height / 2 + 40 * scale)
            g.scaleBy(x: facingLeft ? -scale : scale, y: scale)
            let image = sticker.map { g.resolve(Image(nsImage: $0)) }
            GardenMazeCarDrawing.shadow(in: &g)
            GardenMazeCarDrawing.back(style, in: &g)
            GardenMazeCharacterDrawing.driver(image, pose: .resting, in: &g)
            GardenMazeCarDrawing.front(style, wheelTurn: 0, in: &g)
        }
        .accessibilityHidden(true)
    }
}
