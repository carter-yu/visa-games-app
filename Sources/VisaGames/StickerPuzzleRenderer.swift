import AppKit
import CoreGraphics
import ImageIO
import SwiftUI
import VisaCore

// 椰子糖貼紙拼圖 (sticker puzzle design §4.3, §4.4, §4.8; Carter's decisions 3 and 4 of 2026-12-23): the scenes and the
// pictures the board and its stickers are cut from. The catalog loads once for the whole app; the round's picture is
// decoded once (only the current one is kept); each sticker's art is the picture cut to its piece at board scale and at
// the screen's own resolution, so a tray sticker is only ever drawn smaller than its space and a placed one matches the
// board. A missing picture is logged once and every piece is drawn in a pastel colour fixed by its number instead: the
// numbers stay, so the round still plays to the end. Everything here is worked out once per round and size, so the
// board's 30 fps layer only draws. Once the round is finished the whole outline is cut once more as one sticker (the
// subject that hops, or drives over the variant's background plate when one ships).

/// The scenes, loaded once for the whole app (the deals, the board's pictures and the parent wells): the bundled
/// `StickerPuzzle/scenes.json`, then `Resources/StickerPuzzle/scenes.json` for `swift run`, else the built-in scenes
/// (logged). A missing or broken file never crashes.
enum StickerPuzzleScenes {
    static let catalog = StickerSceneCatalog.loadBundledOrFallback(log: { VisaGamesLog.append($0) })

    /// The dealt round's scene: the catalog's, or the built-in one a deal fell back to (nil: neither has it).
    static func scene(for question: StickerPuzzleQuestion) -> StickerScene? {
        if catalog.contains(question.sceneID) { return catalog.scene(question.sceneID) }
        if StickerSceneCatalog.builtIn.contains(question.sceneID) { return StickerSceneCatalog.builtIn.scene(question.sceneID) }
        return nil
    }

    /// The variant the round shows (its picture file and light).
    static func variant(for question: StickerPuzzleQuestion) -> StickerSceneVariant? {
        scene(for: question)?.variant(question.variantID)
    }

    /// The variant's light (day when the scene is unknown): the stage's sky and the celebration's petals or stars.
    static func lighting(for question: StickerPuzzleQuestion) -> StickerSceneLighting {
        variant(for: question)?.lighting ?? .day
    }
}

/// A sticker's art: the picture cut to its piece at board scale and device resolution, and where the bitmap sits in the
/// piece's own frame (scene units about the piece's centroid; for the finished subject, about the scene's origin).
struct StickerSprite {
    let image: CGImage
    let rect: StickerRect
}

/// One cut line between two pieces (scene units): grey while either side is empty, a faint white facet once both are
/// placed.
struct StickerCutLine: Equatable {
    let from: StickerPoint
    let to: StickerPoint
    let left: Int
    let right: Int
}

/// What the board's moving layer draws a round with, worked out once per round and size: each piece's sticker art, each
/// piece's tray fit in the card's first cell (all six cells are the same size, so the fit in another cell is the same fit
/// moved by the cells' offset), the cut lines, the number glyphs and 椰子糖's photo sticker for the finished picture.
struct StickerPuzzleKit {
    let sprites: [StickerSprite?]
    let fits: [StickerTrayFit]
    let cutLines: [StickerCutLine]
    /// Unit-height glyphs (Baloo 2 ExtraBold) of 1…10, each `numeralAspect(n)` wide; nil draws plain text instead.
    let glyphs: [Int: Path]
    let mascot: NSImage?
    /// Once the round is finished: the picture cut to the whole outline at board scale, so the subject can hop or drive
    /// as one sticker (`rect` in scene units about the scene's origin); nil before, or without a picture.
    let subject: StickerSprite?
    /// The variant's background plate (the scene without its subject) at the board's resolution; nil when none ships or
    /// the file is missing.
    let plate: CGImage?

    /// `piece`'s fit in tray cell `cell`.
    func fit(_ piece: Int, cell: Int, card: StickerPuzzleCard) -> StickerTrayFit? {
        let cells = StickerTrayLayout.cells(for: card)
        guard fits.indices.contains(piece), cells.indices.contains(cell), let first = cells.first else { return nil }
        let fit = fits[piece]
        let dx = cells[cell].x - first.x, dy = cells[cell].y - first.y
        return StickerTrayFit(scale: fit.scale, origin: LineMatchPoint(x: fit.origin.x + dx, y: fit.origin.y + dy),
                              badgeCentre: LineMatchPoint(x: fit.badgeCentre.x + dx, y: fit.badgeCentre.y + dy),
                              badgeRadius: fit.badgeRadius, isFallback: fit.isFallback)
    }
}

/// The pictures and the per-round work, cached on the main actor (views read them in `body` and hand the results to their
/// canvases).
@MainActor
enum StickerPuzzleArt {
    /// Only the current round's full picture is kept (a decoded 3200 × 1800 picture is about 23 MB).
    private static var pictureName: String?
    private static var pictureImage: CGImage?
    /// The parent wells' small pictures (about 1 MB each, decoded).
    private static var thumbnails: [String: CGImage] = [:]
    private static var missingLogged: Set<String> = []
    private static var roundKey = ""
    private static var roundFits: [StickerTrayFit] = []
    private static var roundCutLines: [StickerCutLine] = []
    private static var spriteKey = ""
    private static var spriteTable: [StickerSprite?] = []
    private static var subjectKey = ""
    private static var subjectSprite: StickerSprite?
    private static var plateKey = ""
    private static var plateImage: CGImage?
    private static var glyphTable: [Int: Path]?
    /// The parent wells' rounds (one per card), worked out once.
    private static var references: [StickerPuzzleCard: StickerPuzzleQuestion] = [:]
    private static var referenceFitTable: [StickerPuzzleCard: [StickerTrayFit]] = [:]

    /// The longest side of a parent well's picture (the well is a few hundred points wide).
    static let thumbnailPixels = 960

    // MARK: Pictures

    /// The round's picture, decoded once (nil when the file is missing or unreadable: pastel pieces instead).
    static func picture(for question: StickerPuzzleQuestion) -> CGImage? {
        guard let name = StickerPuzzleScenes.variant(for: question)?.image else { return nil }
        if name != pictureName {
            pictureName = name
            pictureImage = load(name, maxPixels: nil)
        }
        return pictureImage
    }

    /// A small copy of the round's picture for a parent well.
    static func thumbnail(for question: StickerPuzzleQuestion) -> CGImage? {
        guard let name = StickerPuzzleScenes.variant(for: question)?.image else { return nil }
        if let cached = thumbnails[name] { return cached }
        guard let image = load(name, maxPixels: thumbnailPixels) else { return nil }
        thumbnails[name] = image
        return image
    }

    /// The bundle's `StickerPuzzle/<name>`, then `Resources/StickerPuzzle/<name>` for `swift run`.
    private static func url(_ name: String) -> URL? {
        let file = name as NSString
        if let bundled = Bundle.main.url(forResource: file.deletingPathExtension, withExtension: file.pathExtension,
                                         subdirectory: "StickerPuzzle") {
            return bundled
        }
        let local = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("Resources/StickerPuzzle/\(name)")
        return FileManager.default.fileExists(atPath: local.path) ? local : nil
    }

    private static func load(_ name: String, maxPixels: Int?,
                             missing: String = "pastel pieces instead; the round still plays") -> CGImage? {
        var image: CGImage?
        if let url = url(name), let source = CGImageSourceCreateWithURL(url as CFURL, nil) {
            if let maxPixels {
                let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                                kCGImageSourceCreateThumbnailWithTransform: true,
                                                kCGImageSourceThumbnailMaxPixelSize: maxPixels]
                image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
            } else {
                let options: [CFString: Any] = [kCGImageSourceShouldCacheImmediately: true]
                image = CGImageSourceCreateImageAtIndex(source, 0, options as CFDictionary)
            }
        }
        if image == nil, !missingLogged.contains(name) {
            missingLogged.insert(name)
            VisaGamesLog.append("stickerPuzzle image missing — \(name) (\(missing))")
        }
        return image
    }

    // MARK: The round's kit

    /// The round's background plate at the board's resolution, decoded once per round and size; nil when the variant
    /// names none or the file is missing (logged once): the finished subject then squash-hops instead of driving.
    static func plate(for question: StickerPuzzleQuestion, pixelsPerUnit: Double) -> CGImage? {
        guard let name = StickerPuzzleScenes.variant(for: question)?.plate else { return nil }
        let pixels = max(Int((StickerScene.width * pixelsPerUnit).rounded(.up)), 1)
        let key = "\(name)|\(pixels)"
        if key != plateKey {
            plateKey = key
            plateImage = load(name, maxPixels: pixels, missing: "the finished picture hops instead of driving")
        }
        return plateImage
    }

    /// Everything the moving layer needs for `question` at `pixelsPerUnit` device pixels per scene unit; `finished` adds
    /// the subject cut as one sticker and the plate for the celebration.
    static func kit(for question: StickerPuzzleQuestion, pixelsPerUnit: Double, finished: Bool) -> StickerPuzzleKit {
        let round = "\(question.round)|\(question.itemID)"
        if round != roundKey {
            roundKey = round
            let cell = StickerTrayLayout.cells(for: question.card)[0]
            roundFits = question.partition.pieces.indices.map {
                StickerTrayLayout.fit(question.localPolygon($0), number: question.numbers[$0], cell: cell,
                                      boardScale: StickerPuzzleLayout.boardScale)
            }
            roundCutLines = StickerPuzzleDrawing.cutLines(question)
        }
        let picture = picture(for: question)
        let sprites = "\(round)|\(pixelsPerUnit)|\(picture == nil ? "pastel" : "picture")"
        if sprites != spriteKey {
            spriteKey = sprites
            spriteTable = question.partition.pieces.indices.map {
                sprite($0, of: question, picture: picture, pixelsPerUnit: pixelsPerUnit)
            }
        }
        var subject: StickerSprite?
        var plate: CGImage?
        if finished {
            if sprites != subjectKey {
                subjectKey = sprites
                subjectSprite = picture.flatMap {
                    cutOut(question.partition.silhouette, about: StickerPoint(x: 0, y: 0), picture: $0, pastel: 0xF7F5F0,
                           pixelsPerUnit: pixelsPerUnit)
                }
            }
            subject = subjectSprite
            plate = self.plate(for: question, pixelsPerUnit: pixelsPerUnit)
        } else if subjectSprite != nil {
            // A new round: the last finished picture's subject is not kept (about 8 MB at 4K).
            subjectSprite = nil
            subjectKey = ""
        }
        return StickerPuzzleKit(sprites: spriteTable, fits: roundFits, cutLines: roundCutLines, glyphs: glyphs(),
                                mascot: CatBalanceArt.images.mascot, subject: subject, plate: plate)
    }

    /// Each card's fixed reference round (the parent wells), worked out once.
    static func reference(_ card: StickerPuzzleCard) -> StickerPuzzleQuestion {
        if let cached = references[card] { return cached }
        let made = StickerPuzzleGenerator.reference(card, catalog: StickerPuzzleScenes.catalog)
        references[card] = made
        return made
    }

    /// The tray fits of a parent well's round (in the card's first cell), worked out once.
    static func referenceFits(_ card: StickerPuzzleCard) -> [StickerTrayFit] {
        if let cached = referenceFitTable[card] { return cached }
        let question = reference(card)
        let cell = StickerTrayLayout.cells(for: card)[0]
        let fits = question.partition.pieces.indices.map {
            StickerTrayLayout.fit(question.localPolygon($0), number: question.numbers[$0], cell: cell,
                                  boardScale: StickerPuzzleLayout.boardScale)
        }
        referenceFitTable[card] = fits
        return fits
    }

    /// 1…10 in Baloo 2 ExtraBold at unit height (the system's heaviest rounded face when the font is missing).
    static func glyphs() -> [Int: Path] {
        if let table = glyphTable { return table }
        var table: [Int: Path] = [:]
        for n in 1...10 {
            let rect = CGRect(x: 0, y: 0, width: CatBalanceLayout.numeralAspect(n), height: 1)
            if let path = CatBalanceDrawing.glyphPath("\(n)", in: rect) { table[n] = path }
        }
        glyphTable = table
        return table
    }

    /// The picture cut to `piece` at board scale (§4.4); a pastel fill when there is no picture.
    private static func sprite(_ piece: Int, of question: StickerPuzzleQuestion, picture: CGImage?,
                               pixelsPerUnit: Double) -> StickerSprite? {
        guard question.partition.pieces.indices.contains(piece) else { return nil }
        let polygon = question.slotPolygon(piece)
        return cutOut(polygon, about: polygon.centroid, picture: picture,
                      pastel: StickerPuzzleDrawing.pastel(question.numbers[piece]), pixelsPerUnit: pixelsPerUnit)
    }

    /// The picture (or `pastel`) cut to `polygon` at board scale: a bitmap whose pixels are the board's pixels, with a pixel
    /// of margin so the antialiased edge is never cut; its `rect` in scene units about `centre`.
    private static func cutOut(_ polygon: StickerPolygon, about centre: StickerPoint, picture: CGImage?, pastel: UInt32,
                               pixelsPerUnit: Double) -> StickerSprite? {
        guard pixelsPerUnit > 0 else { return nil }
        let bounds = polygon.bounds
        let margin = 1 / pixelsPerUnit
        let minX = bounds.minX - margin, minY = bounds.minY - margin
        let width = Int(((bounds.width + 2 * margin) * pixelsPerUnit).rounded(.up))
        let height = Int(((bounds.height + 2 * margin) * pixelsPerUnit).rounded(.up))
        guard width > 0, height > 0, width <= 8192, height <= 8192,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.interpolationQuality = .high
        // Scene units, y down, the piece's bounds at the bitmap's top-left.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: CGFloat(pixelsPerUnit), y: -CGFloat(pixelsPerUnit))
        context.translateBy(x: CGFloat(-minX), y: CGFloat(-minY))
        context.addPath(cgPath(polygon))
        context.clip()
        if let picture {
            // The picture spans the scene's 1600 × 900 units, drawn upright in the flipped space.
            context.saveGState()
            context.translateBy(x: 0, y: CGFloat(StickerScene.height))
            context.scaleBy(x: 1, y: -1)
            context.draw(picture, in: CGRect(x: 0, y: 0, width: StickerScene.width, height: StickerScene.height))
            context.restoreGState()
        } else {
            let rgb = DesignTokens.rgb(pastel)
            context.setFillColor(CGColor(red: CGFloat(rgb.red), green: CGFloat(rgb.green), blue: CGFloat(rgb.blue), alpha: 1))
            context.fill(CGRect(x: minX, y: minY, width: Double(width) / pixelsPerUnit, height: Double(height) / pixelsPerUnit))
        }
        guard let image = context.makeImage() else { return nil }
        let rect = StickerRect(minX: minX - centre.x, minY: minY - centre.y,
                               maxX: minX - centre.x + Double(width) / pixelsPerUnit,
                               maxY: minY - centre.y + Double(height) / pixelsPerUnit)
        return StickerSprite(image: image, rect: rect)
    }

    private static func cgPath(_ polygon: StickerPolygon) -> CGPath {
        let path = CGMutablePath()
        guard let first = polygon.points.first else { return path }
        path.move(to: CGPoint(x: first.x, y: first.y))
        for point in polygon.points.dropFirst() { path.addLine(to: CGPoint(x: point.x, y: point.y)) }
        path.closeSubpath()
        return path
    }
}
