import Foundation

// 椰子糖車車迷宮 (ADR 0027, UAT round 1): six garden themes for every car game, rotated so no two rounds in a row look the
// same. A theme only changes the scenery (sky, hills, hedges, flowers, the roads' paint, the roadside accents and the
// car's trim): the #3A2718 ink outlines, the cream roads, the green and coral arrows and 椰子糖 stay, so the board reads
// the same on the TV in every theme (`GardenMazeThemeTests` checks the contrast). Colours are sRGB hex values; the app
// draws them.

public enum GardenMazeTheme: String, CaseIterable, Sendable, Codable, Hashable {
    /// 陽光花園: warm cream paths, bright hedges, sunflowers.
    case sunnyGarden
    /// 繡球草地: 貓貓天平's hydrangea storybook garden (the look of 0.44.0).
    case hydrangeaMeadow
    /// 海邊公園: sandy paths, sea-green hedges, shells and a strip of sea.
    case seasidePark
    /// 秋日楓葉徑: amber hedges, maple leaves, pumpkins.
    case autumnMaple
    /// 櫻花小路: blossom-dotted hedges, cherry trees, drifting petals.
    case cherryBlossom
    /// 黃昏燈籠園: a lavender-and-peach dusk sky, glowing lanterns, fireflies (the roads stay light).
    case twilightLantern

    /// The theme's name in 迷宮 header capsules (HK Traditional).
    public var name: String {
        switch self {
        case .sunnyGarden: return "陽光花園"
        case .hydrangeaMeadow: return "繡球草地"
        case .seasidePark: return "海邊公園"
        case .autumnMaple: return "秋日楓葉徑"
        case .cherryBlossom: return "櫻花小路"
        case .twilightLantern: return "黃昏燈籠園"
        }
    }

    public var english: String {
        switch self {
        case .sunnyGarden: return "Sunny Hedge Garden"
        case .hydrangeaMeadow: return "Hydrangea Meadow"
        case .seasidePark: return "Seaside Park"
        case .autumnMaple: return "Autumn Maple Lane"
        case .cherryBlossom: return "Cherry Blossom Garden"
        case .twilightLantern: return "Twilight Lantern Park"
        }
    }

    public var palette: GardenMazeThemePalette {
        switch self {
        case .sunnyGarden:
            return GardenMazeThemePalette(
                sky: [0xDDEFFC, 0xF1F7FB, 0xFBF6E8], hills: [0xDCEBC8, 0xCFE4B6, 0xC2DCA6], meadow: 0xCFE3B8,
                ground: 0xF2E4BF, floor: 0xFFF6DC, floorSpeck: 0xEED9A6,
                hedgeTop: 0x8FC979, hedgeLight: 0xB8E09C, hedgeSide: 0x5F9A55,
                florets: [0xFFE071, 0xFFFFFF, 0xFFC94D, 0xF49AB0, 0xFFF3B0],
                blooms: [[0xFFD23F, 0xFFC21A, 0xFFE27A, 0xFFF0B3], [0xFFB347, 0xFFC56E, 0xFFD89B, 0xFFE9C7]],
                lawn: 0xD9EEC4, lawnEdge: 0xA9CF94, sand: 0xF6E2B4, sandEdge: 0xD9BA86,
                rainbow: [0xF6B8C8, 0xF9CFA8, 0xFBE6A2, 0xC9E8B8, 0xB8DAF2, 0xD4C6EE],
                carTrim: 0x8EDCC4, carSeat: 0xE58FAE, accent: .sunflower, dusk: false)
        case .hydrangeaMeadow:
            return GardenMazeThemePalette(
                sky: [0xE6EEFA, 0xF3EFF8, 0xF1EEF4], hills: [0xDDE8D8, 0xD2E3CC, 0xC9DDC2], meadow: 0xD3E3CD,
                ground: 0xEFE3C6, floor: 0xFFF4DA, floorSpeck: 0xEBD7A8,
                hedgeTop: 0x9CCB86, hedgeLight: 0xBFE0A8, hedgeSide: 0x6E9F63,
                florets: [0xB09DDD, 0x93A8E2, 0xC3B3E6, 0xF49AB0, 0xFFFFFF],
                blooms: [[0x7F95D6, 0x93A8E2, 0xA9BAEA, 0xC4D0F2], [0x9C86D3, 0xB09DDD, 0xC3B3E6, 0xD7CBEF]],
                lawn: 0xD5EAC3, lawnEdge: 0xA9CF94, sand: 0xF3DDB0, sandEdge: 0xD7B98A,
                rainbow: [0xF6B8C8, 0xF9CFA8, 0xFBE6A2, 0xC9E8B8, 0xB8DAF2, 0xD4C6EE],
                carTrim: 0x8EDCC4, carSeat: 0xE58FAE, accent: .hydrangea, dusk: false)
        case .seasidePark:
            return GardenMazeThemePalette(
                sky: [0xD6F0F7, 0xEAF7F8, 0xF6F3E4], hills: [0xF1E2BE, 0xEAD7AE, 0xE2CC9E], meadow: 0xEBDDB4,
                ground: 0xF4E6C3, floor: 0xFFF8E6, floorSpeck: 0xE6D3A6,
                hedgeTop: 0x7DC4B0, hedgeLight: 0xA8DCCB, hedgeSide: 0x4F9484,
                florets: [0xFFFFFF, 0x9ED8F0, 0xFFD6E0, 0xFFE9A8, 0x7FC8E8],
                blooms: [[0xF7C6D0, 0xF4A9B8, 0xFFDDE4, 0xFFF0F3], [0x9ED8F0, 0x7FC8E8, 0xC2E8F6, 0xE2F5FB]],
                lawn: 0xDDF0DC, lawnEdge: 0xA9D3B8, sand: 0xF6E7C1, sandEdge: 0xD9C08A,
                rainbow: [0x9ED8F0, 0xB5E3F3, 0xFBE6A2, 0xF9CFA8, 0xF6C2CE, 0xD4C6EE],
                carTrim: 0x7FD0E0, carSeat: 0x4C9FC9, accent: .shell, dusk: false)
        case .autumnMaple:
            return GardenMazeThemePalette(
                sky: [0xFBE9D6, 0xFCF1E3, 0xF8EDE0], hills: [0xF2D3B0, 0xEBC39A, 0xE2B384], meadow: 0xE4C9A0,
                ground: 0xF2DFC0, floor: 0xFFF3DE, floorSpeck: 0xEBCF9E,
                hedgeTop: 0xE2A55A, hedgeLight: 0xF2C27F, hedgeSide: 0xB0743A,
                florets: [0xE8584A, 0xF2A65A, 0xFFD166, 0xC1633B, 0xFFE9B0],
                blooms: [[0xE8584A, 0xF07A50, 0xF5A06A, 0xF9C79A], [0xF2A65A, 0xF7BD72, 0xFAD196, 0xFCE4BE]],
                lawn: 0xEEDDB5, lawnEdge: 0xD1B27F, sand: 0xF6E2BC, sandEdge: 0xD6B684,
                rainbow: [0xF4A6A0, 0xF9C49A, 0xFBE0A0, 0xE6D6A0, 0xF3C9B8, 0xE8C8D8],
                carTrim: 0xF2C27F, carSeat: 0xC1633B, accent: .maple, dusk: false)
        case .cherryBlossom:
            return GardenMazeThemePalette(
                sky: [0xFBE7EE, 0xFDF1F5, 0xF6F0F4], hills: [0xE4ECD8, 0xD8E6CC, 0xCDE0C0], meadow: 0xD8E6CC,
                ground: 0xF4E4DA, floor: 0xFFF5F2, floorSpeck: 0xEED2CC,
                hedgeTop: 0x9CCB86, hedgeLight: 0xF7C6D8, hedgeSide: 0x6E9F63,
                florets: [0xF7B5C9, 0xFFFFFF, 0xF49AB0, 0xFCD9E3, 0xE58FAE],
                blooms: [[0xF7B5C9, 0xF49AB0, 0xFCD9E3, 0xFFEFF4], [0xE58FAE, 0xF0A8C0, 0xF7C6D8, 0xFCE4EC]],
                lawn: 0xDCEBD0, lawnEdge: 0xB0D29C, sand: 0xF7E3D8, sandEdge: 0xDDBFAE,
                rainbow: [0xF7B5C9, 0xF9CFC0, 0xFBE6C2, 0xD8EBC8, 0xC8DFF2, 0xE0CFF0],
                carTrim: 0xF7C6D8, carSeat: 0xE58FAE, accent: .blossom, dusk: false)
        case .twilightLantern:
            return GardenMazeThemePalette(
                sky: [0xB9B3E0, 0xE2C6E3, 0xF8DCC8], hills: [0xB7B4D6, 0xA9B3C9, 0x9DB0B8], meadow: 0xA9BFA9,
                ground: 0xE9DCC8, floor: 0xFFF4DA, floorSpeck: 0xE8D2A4,
                hedgeTop: 0x7FAF7A, hedgeLight: 0xA6CF9C, hedgeSide: 0x557F55,
                florets: [0xFFE071, 0xFFC94D, 0xF49AB0, 0xFFFFFF, 0xC3B3E6],
                blooms: [[0xF26B5B, 0xF58C6E, 0xF8AE8C, 0xFBD0B4], [0xFFC94D, 0xFFD873, 0xFFE59C, 0xFFF1C6]],
                lawn: 0xCFE0C6, lawnEdge: 0x93B48C, sand: 0xF1DDB2, sandEdge: 0xD1B47F,
                rainbow: [0xF6B8C8, 0xF9CFA8, 0xFBE6A2, 0xC9E8B8, 0xB8DAF2, 0xD4C6EE],
                carTrim: 0xFFD873, carSeat: 0x8F7BC8, accent: .lantern, dusk: true)
        }
    }
}

/// What a theme scatters round the garden's edges and plants in 車車搵路's flowerbeds.
public enum GardenMazeThemeAccent: String, CaseIterable, Sendable, Codable, Hashable {
    case sunflower, hydrangea, shell, maple, blossom, lantern
}

/// One theme's colours (sRGB hex). The roads (`floor`, `sand`, the rainbow) stay light in every theme.
public struct GardenMazeThemePalette: Sendable, Equatable {
    /// The sky, top to the horizon (three stops), and the hills, far to near.
    public let sky: [UInt32]
    public let hills: [UInt32]
    /// The ground beyond the stage's lower edge (the TV's overscan margin).
    public let meadow: UInt32
    /// 車車搵路: the sand panel under the maze, the corridors and their specks.
    public let ground: UInt32
    public let floor: UInt32
    public let floorSpeck: UInt32
    /// The hedges: top, leaf highlights, the darker side (3/4 view).
    public let hedgeTop: UInt32
    public let hedgeLight: UInt32
    public let hedgeSide: UInt32
    /// The little florets along the hedges, and two palettes for the flowerbed accents.
    public let florets: [UInt32]
    public let blooms: [[UInt32]]
    /// 補條馬路: the lawn map and its sandy roads.
    public let lawn: UInt32
    public let lawnEdge: UInt32
    public let sand: UInt32
    public let sandEdge: UInt32
    /// 數住兜風: the road's six bands, outside in.
    public let rainbow: [UInt32]
    /// The car's trim and seat in this theme (each car game keeps its own body colour).
    public let carTrim: UInt32
    public let carSeat: UInt32
    public let accent: GardenMazeThemeAccent
    /// 黃昏燈籠園: lanterns glow and fireflies drift.
    public let dusk: Bool

    public init(sky: [UInt32], hills: [UInt32], meadow: UInt32, ground: UInt32, floor: UInt32, floorSpeck: UInt32,
                hedgeTop: UInt32, hedgeLight: UInt32, hedgeSide: UInt32, florets: [UInt32], blooms: [[UInt32]],
                lawn: UInt32, lawnEdge: UInt32, sand: UInt32, sandEdge: UInt32, rainbow: [UInt32], carTrim: UInt32,
                carSeat: UInt32, accent: GardenMazeThemeAccent, dusk: Bool) {
        self.sky = sky
        self.hills = hills
        self.meadow = meadow
        self.ground = ground
        self.floor = floor
        self.floorSpeck = floorSpeck
        self.hedgeTop = hedgeTop
        self.hedgeLight = hedgeLight
        self.hedgeSide = hedgeSide
        self.florets = florets
        self.blooms = blooms
        self.lawn = lawn
        self.lawnEdge = lawnEdge
        self.sand = sand
        self.sandEdge = sandEdge
        self.rainbow = rainbow
        self.carTrim = carTrim
        self.carSeat = carSeat
        self.accent = accent
        self.dusk = dusk
    }

    /// WCAG relative luminance of an sRGB hex colour (the contrast checks).
    public static func luminance(_ hex: UInt32) -> Double {
        func channel(_ value: UInt32) -> Double {
            let c = Double(value & 0xFF) / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(hex >> 16) + 0.7152 * channel(hex >> 8) + 0.0722 * channel(hex)
    }

    /// WCAG contrast ratio of two colours (1 … 21).
    public static func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        let la = luminance(a), lb = luminance(b)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }
}
