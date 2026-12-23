import Foundation
import VisaCore

/// 椰子糖貼紙拼圖 (design §3.11, §4.1, §4.5, §4.6, §2.4): slot numbers that clear their outline, the tray's joint scale and
/// red-badge fit against the die-cut, the prototype's overlapping badge rule as a regression, whole-cell hit targets, the
/// layout's keep-outs and the 6-and-9 rules.
final class StickerLabelTrayTests {
    private typealias S = StickerTestSupport
    private let catalog = StickerSceneCatalog.builtIn

    /// Deals of every card and star on both scenes (one per seed).
    private func deals(seeds: Int, tag: String) -> [StickerPuzzleQuestion] {
        var questions: [StickerPuzzleQuestion] = []
        for (card, level) in StickerPuzzleCard.ladder {
            var history = StickerPuzzleHistory()
            for index in 0..<seeds * 2 {
                let question = StickerPuzzleGenerator.make(seed: "\(tag)-\(index)", card: card, level: level, catalog: catalog,
                                                           history: history)
                history.note(question, catalog: catalog)
                questions.append(question)
            }
        }
        return questions
    }

    func testSlotNumberClearsTheOutline() {
        var labels = 0
        for question in deals(seeds: 2, tag: "labels") {
            let card = question.card
            for piece in question.partition.pieces.indices {
                let label = question.labels[piece]
                let polygon = question.slotPolygon(piece)
                let number = question.numbers[piece]
                expectEqual(label.digitHeight, card.digitHeight, "a validated cut never shrinks the digits")
                expectTrue(label.digitHeight >= card.minimumDigitHeight)
                let need = StickerPolylabel.clearance(number: number, digitHeight: label.digitHeight, boardScale: S.k)
                expectTrue(polygon.signedDistance(label.centre) >= need * (1 - 1e-12), "\(question.itemID) piece \(piece)")
                // The glyph box itself sits at least halo + margin (4u + 6u) inside, "10" included.
                let halfWidth = label.digitHeight * CatBalanceLayout.numeralAspect(number) / 2 / S.k
                let halfHeight = label.digitHeight / 2 / S.k
                for (dx, dy) in [(-1.0, -1.0), (1, -1), (1, 1), (-1, 1)] {
                    let corner = S.point(label.centre.x + dx * halfWidth, label.centre.y + dy * halfHeight)
                    expectTrue(polygon.signedDistance(corner) >= (StickerPuzzleLayout.labelHalo + StickerPuzzleLayout.labelMargin)
                               / S.k * (1 - 1e-9), "glyph corner of \(number) in \(question.itemID)")
                }
                labels += 1
            }
        }
        print("  sticker label: \(labels) slot numbers (every card and star, both scenes; 40 / 36 / 32u digits) keep their full height and clear the outline by half the glyph box's diagonal + 4u halo + 6u margin, \"10\" included")
    }

    func testLabelSitsAtTheCentroidWhenItCan() {
        let square = S.polygon([(400, 200), (800, 200), (800, 600), (400, 600)])
        let octagon = S.polygon([(500, 200), (700, 200), (850, 350), (850, 550), (700, 700), (500, 700), (350, 550), (350, 350)])
        for shape in [square, octagon] {
            let label = StickerPolylabel.label(for: shape, number: 10, preferredHeight: 40, minimumHeight: 32, boardScale: S.k)
            expectEqual(label.centre, shape.centroid, "a symmetric convex piece: the centroid")
            expectEqual(label.digitHeight, 40)
        }
        // An L: its centroid hugs the inner corner, so the number slides toward the pole until it clears.
        let l = S.polygon([(0, 0), (400, 0), (400, 200), (200, 200), (200, 400), (0, 400)])
        let label = StickerPolylabel.label(for: l, number: 10, preferredHeight: 40, minimumHeight: 32, boardScale: S.k)
        let need = StickerPolylabel.clearance(number: 10, digitHeight: label.digitHeight, boardScale: S.k)
        expectTrue(label.centre != l.centroid)
        expectTrue(l.signedDistance(label.centre) >= need * (1 - 1e-12))
        let pole = StickerPolylabel.pole(of: l).point
        let cross = StickerGeometry.cross(pole, l.centroid, label.centre)
        expectEqual(cross, 0, accuracy: 1e-6 * pole.distance(to: l.centroid) * pole.distance(to: l.centroid) + 1e-6)
        print("  sticker label: square and octagon numbers sit exactly on the centroid; an L's number moves from its centroid toward the pole, along that line, just far enough to clear")
    }

    /// Every sticker of `question` fitted into its tray cell (waiting stickers into the cell they will slide into).
    private func fits(_ question: StickerPuzzleQuestion) -> [(piece: Int, cell: LineMatchRect, fit: StickerTrayFit)] {
        let cells = StickerTrayLayout.cells(for: question.card)
        return question.trayOrder.enumerated().map { position, piece in
            let cell = cells[position % cells.count]
            return (piece, cell, StickerTrayLayout.fit(question.localPolygon(piece), number: question.numbers[piece], cell: cell,
                                                       boardScale: S.k))
        }
    }

    func testBadgeNeverTouchesTheDieCutOrLeavesItsCell() {
        let keep = StickerTrayLayout.border + StickerTrayLayout.shadowReach + StickerTrayLayout.badgeGap
        var count = 0
        for question in deals(seeds: 1, tag: "badge") {
            for (piece, cell, fit) in fits(question) {
                let local = question.localPolygon(piece)
                expectFalse(fit.isFallback, "\(question.itemID) piece \(piece) fits without the fallback")
                expectEqual(fit.badgeRadius, question.numbers[piece] >= 10 ? 25 : 21)
                func outside(_ point: LineMatchPoint) -> Double {
                    -local.signedDistance(StickerPoint(x: (point.x - fit.origin.x) / fit.scale,
                                                       y: (point.y - fit.origin.y) / fit.scale)) * fit.scale
                }
                expectTrue(outside(fit.badgeCentre) >= fit.badgeRadius + keep - 1e-9, "badge centre too near the die-cut")
                for step in 0..<64 {
                    let angle = Double(step) * Double.pi / 32
                    let rim = LineMatchPoint(x: fit.badgeCentre.x + fit.badgeRadius * cos(angle),
                                             y: fit.badgeCentre.y + fit.badgeRadius * sin(angle))
                    expectTrue(outside(rim) >= keep - 1e-6, "badge rim touches the border or shadow")
                }
                let margin = StickerTrayLayout.cellMargin
                expectTrue(fit.badgeCentre.x - fit.badgeRadius >= cell.x + margin - 1e-9
                           && fit.badgeCentre.x + fit.badgeRadius <= cell.maxX - margin + 1e-9
                           && fit.badgeCentre.y - fit.badgeRadius >= cell.y + margin - 1e-9
                           && fit.badgeCentre.y + fit.badgeRadius <= cell.maxY - margin + 1e-9, "the badge stays in its cell")
                let b = local.bounds, s = fit.scale, border = StickerTrayLayout.border
                expectTrue(fit.origin.x + b.minX * s - border >= cell.x - 1e-9 && fit.origin.x + b.maxX * s + border <= cell.maxX + 1e-9
                           && fit.origin.y + b.minY * s - border >= cell.y - 1e-9
                           && fit.origin.y + b.maxY * s + border <= cell.maxY + 1e-9, "the die-cut stays in its cell")
                count += 1
            }
        }
        print("  sticker tray: \(count) stickers (every card and star, both scenes) — the red badge (r 21u, 25u for 10) stays ≥ 17u (border 7 + shadow 6 + gap 4) outside the die-cut at its centre and on 64 rim points, inside its cell by 6u; die-cut boxes inside their cells; no fallback fit")
    }

    func testPrototypeBadgeRuleOverlapsAndTheNewOneDoesNot() {
        // Mockup 2 (sticker_mockups.py): the fire engine cut from the prototype's nine hand seeds (1280 × 720 px), its
        // numbers and the six tray stickers 7, 3, 9, 5, 8, 6.
        let seedsPx: [(Double, Double)] = [(800, 90), (450, 200), (790, 240), (300, 480), (520, 470), (700, 330), (680, 560),
                                           (900, 380), (1040, 450)]
        let fire = catalog.scene("fireEngine")
        let seeds = seedsPx.map { S.point($0.0 * 1.25, $0.1 * 1.25) }
        guard case .success(let cut) = StickerPartitioner.cut(silhouette: fire.silhouette, seeds: seeds,
                                                               recipe: .exactOnly(pieceCount: 9)) else {
            preconditionFailure("the prototype seeds must cut")
        }
        let numberOfCell = [3: 1, 0: 2, 6: 4, 1: 3, 4: 5, 5: 6, 2: 7, 7: 8, 8: 9]
        let trayNumbers = [7, 3, 9, 5, 8, 6]
        let cellOfNumber = Dictionary(uniqueKeysWithValues: numberOfCell.map { ($0.value, $0.key) })
        // The prototype's tray (mockup canvas px): a common scale for all, the badge from the leftmost vertex of the top
        // 35% band, 8 px left of it, clamped back into the cell; glyph half-width 12 px, die-cut 7 px.
        let (tx, ty, tw, th, pad, numw) = (1104.0, 112.0, 472.0, 764.0, 18.0, 34.0)
        let cw = (tw - pad * 3) / 2, chh = (th - pad * 4) / 3
        let boardScale = 1064.0 / 1280
        let piecesPx = trayNumbers.map { number -> [StickerPoint] in
            let polygon = cut.partition.polygon(cellOfNumber[number] ?? 0)
            return polygon.points.map { S.point($0.x / 1.25, $0.y / 1.25) }
        }
        let boxes = piecesPx.map { StickerRect(bounding: $0) }
        let tscale = min(boxes.map { min((cw - numw - 8) / $0.width, (chh - 10) / $0.height) }.min() ?? 1, boardScale)
        var prototypeOverlaps: [Int] = []
        for (position, number) in trayNumbers.enumerated() {
            let row = Double(position / 2), column = Double(position % 2)
            let sx = tx + pad + column * (cw + pad), sy = ty + pad + row * (chh + pad)
            let b = boxes[position]
            let ox = sx + numw + (cw - numw - b.width * tscale) / 2 - b.minX * tscale
            let oy = sy + (chh - b.height * tscale) / 2 - b.minY * tscale
            let band = piecesPx[position].filter { $0.y < b.minY + 0.35 * b.height }.map(\.x)
            var nx = ox + (band.min() ?? b.minX) * tscale - 8
            let ny = oy + b.minY * tscale + 6
            nx = max(sx + 16, nx)
            let glyph = S.point(nx - 12, ny + 8)
            let drawn = StickerPolygon(normalizing: piecesPx[position].map { S.point(ox + $0.x * tscale, oy + $0.y * tscale) })
            if drawn.signedDistance(glyph) > -(12 + 7) { prototypeOverlaps.append(number) }
        }
        expectTrue(!prototypeOverlaps.isEmpty, "the prototype's rule puts a badge on a die-cut")
        // The fit on the same stickers: never.
        let cells = StickerTrayLayout.cells(for: .challenge)
        let keep = StickerTrayLayout.border + StickerTrayLayout.shadowReach + StickerTrayLayout.badgeGap
        for (position, number) in trayNumbers.enumerated() {
            let piece = cellOfNumber[number] ?? 0
            let polygon = cut.partition.polygon(piece)
            let local = polygon.translated(dx: -polygon.centroid.x, dy: -polygon.centroid.y)
            let fit = StickerTrayLayout.fit(local, number: number, cell: cells[position], boardScale: S.k)
            let badge = StickerPoint(x: (fit.badgeCentre.x - fit.origin.x) / fit.scale, y: (fit.badgeCentre.y - fit.origin.y) / fit.scale)
            expectTrue(-local.signedDistance(badge) * fit.scale >= fit.badgeRadius + keep - 1e-9, "sticker \(number)")
        }
        print("  sticker tray: regression — on mockup 2's own cut (prototype seeds, fire engine) the prototype's badge rule touches the die-cut of stickers \(prototypeOverlaps.sorted()); StickerTrayLayout.fit keeps all six clear")
    }

    func testTrayScaleNormalization() {
        var fills: [Double] = []
        var capped = 0
        for question in deals(seeds: 1, tag: "scale") {
            for (piece, cell, fit) in fits(question) {
                expectTrue(fit.scale <= S.k + 1e-12, "a tray sticker is never bigger than its space")
                let b = question.localPolygon(piece).bounds
                let outset = StickerTrayLayout.cellMargin + StickerTrayLayout.border + StickerTrayLayout.shadowReach
                let box = min((cell.width - 2 * outset) / b.width, (cell.height - 2 * outset) / b.height)
                if box >= S.k {
                    capped += 1
                } else {
                    let fill = fit.scale / box
                    expectTrue(fill >= StickerTrayLayout.minFillOfBox - 1e-9, "the limiting axis fills ≥ 70% (\(fill))")
                    fills.append(fill)
                }
            }
        }
        // A small piece is shown at board size (capped), whatever room its cell has.
        let small = S.polygon([(-30, -30), (30, -30), (30, 30), (-30, 30)])
        let fit = StickerTrayLayout.fit(small, number: 3, cell: StickerTrayLayout.cells(for: .bigPieces)[0], boardScale: S.k)
        expectEqual(fit.scale, S.k)
        expectFalse(fit.isFallback)
        let sorted = fills.sorted()
        print("  sticker tray: every sticker at most board scale; box-limited ones fill ≥ 70% of their cell's box on the limiting axis (min \(String(format: "%.3f", sorted.first ?? 1)), median \(String(format: "%.3f", sorted.isEmpty ? 1 : sorted[sorted.count / 2])) over \(sorted.count)), \(capped) capped at board scale; a small piece stays at board scale")
    }

    func testHitTargetsAreWholeCellsNearestWins() {
        var presses = 0
        for card in StickerPuzzleCard.allCases {
            let cells = StickerTrayLayout.cells(for: card)
            var y = 110.0
            while y <= 570 {
                var x = 860.0
                while x <= 1270 {
                    let point = LineMatchPoint(x: x, y: y)
                    func gap(_ cell: LineMatchRect) -> Double {
                        let dx = max(cell.x - x, 0, x - cell.maxX), dy = max(cell.y - y, 0, y - cell.maxY)
                        return (dx * dx + dy * dy).squareRoot()
                    }
                    let hit = StickerTrayLayout.cell(at: point, card: card)
                    let near = cells.indices.filter { gap(cells[$0]) <= StickerPuzzleLayout.trayHitMargin }
                    if near.isEmpty {
                        expectNil(hit)
                    } else if let hit {
                        expectTrue(near.contains(hit))
                        for other in near { expectTrue(gap(cells[hit]) <= gap(cells[other]), "the nearest cell wins") }
                        if let inside = cells.indices.first(where: { cells[$0].contains(point) }) { expectEqual(hit, inside) }
                    } else {
                        expectTrue(false, "a press within 12u of a cell picks it (\(x), \(y))")
                    }
                    presses += 1
                    x += 2
                }
                y += 2
            }
        }
        print("  sticker tray: \(presses) presses on a 2u grid over both tray layouts — inside a cell picks it, within 12u picks the nearest cell, farther picks nothing (the whole cell is the target, whatever the sticker's size)")
    }

    func testTrayAndBoardStayClearOfKeepOuts() {
        let layout = StickerPuzzleLayout.self
        var rects = [layout.board, layout.tray, StickerTrayLayout.stackStrip] + layout.touchAreas
        for card in StickerPuzzleCard.allCases { rects += StickerTrayLayout.cells(for: card) }
        for rect in rects {
            expectTrue(rect.y >= layout.headerBottom, "under the header: \(rect)")
            expectTrue(rect.x >= 0 && rect.maxX <= 1280 && rect.maxY <= 720, "on the stage: \(rect)")
            for keepOut in layout.keepOuts { expectFalse(rect.intersects(keepOut), "\(rect) meets \(keepOut)") }
        }
        // The cells sit inside the tray, the stack strip below 對號碼's and 挑戰版's cells.
        for card in StickerPuzzleCard.allCases {
            for cell in StickerTrayLayout.cells(for: card) {
                expectTrue(cell.x >= layout.tray.x && cell.maxX <= layout.tray.maxX && cell.y >= layout.tray.y
                           && cell.maxY <= layout.tray.maxY)
                if card.usesWaitingStack { expectTrue(cell.maxY <= StickerTrayLayout.stackStrip.y) }
            }
        }
        // 16:9 board at k = 0.52 over the 1600 × 900 scene; a held sticker's pen point never enters the parent corner.
        expectEqual(layout.board.width / layout.board.height, 16.0 / 9, accuracy: 1e-12)
        expectEqual(layout.board.width, 1600 * layout.boardScale)
        expectEqual(layout.board.height, 900 * layout.boardScale)
        var y = -50.0
        while y <= 780 {
            var x = -50.0
            while x <= 1330 {
                let pen = layout.clampedPen(LineMatchPoint(x: x, y: y))
                expectTrue(layout.dragBounds.contains(pen))
                expectFalse(pen.x > layout.parentCornerClear.x && pen.y > layout.parentCornerClear.y, "pen in the parent corner")
                expectFalse(layout.parentZone.contains(pen) && pen.x > layout.parentZone.x && pen.y > layout.parentZone.y)
                x += 10
            }
            y += 10
        }
        print("  sticker layout: board (28, 132, 832 × 468, k 0.52), tray, cells, stack strip and touch areas stay under the header (y ≥ 116), on the stage and clear of the parent corner and the clock keep-out; a held sticker's pen point is clamped into the drag bounds and out of the parent corner")
    }

    func testSixAndNineRules() {
        var checked = 0
        for level in ActivityLevel.allCases {
            var history = StickerPuzzleHistory()
            for index in 0..<6 {
                let question = StickerPuzzleGenerator.make(seed: "six-nine-\(index)", card: .challenge, level: level,
                                                           catalog: catalog, history: history)
                history.note(question, catalog: catalog)
                expectTrue(question.pieceCount >= 9)
                guard let six = question.piece(numbered: 6), let nine = question.piece(numbered: 9) else {
                    preconditionFailure("6 and 9 are dealt")
                }
                expectFalse(question.partition.adjacency[six].contains(nine), "6 and 9 are never neighbours")
                let visible = question.trayOrder.prefix(StickerTray.visibleCells)
                expectFalse(visible.contains(six) && visible.contains(nine), "6 and 9 never start in view together")
                expectEqual(Set(question.numbers), Set(1...question.pieceCount))
                expectEqual(Set(question.trayOrder), Set(0..<question.pieceCount))
                checked += 1
            }
        }
        // A refill skips a waiting 6 while 9 is in view and another sticker waits; the last one comes in anyway.
        let numbers = [1, 2, 3, 4, 5, 9, 6, 7, 8]
        var tray = StickerTray(order: Array(0..<9), numbers: numbers)
        expectEqual(tray.visible, [0, 1, 2, 3, 4, 5])
        expectEqual(tray.queue, [6, 7, 8])
        let first = tray.take(0)
        expectEqual(first?.refill, 7, "the waiting 6 is skipped while 9 is in view")
        expectEqual(tray.queue, [6, 8])
        _ = tray.take(5)
        expectEqual(tray.cells[5], 6, "with 9 placed the 6 comes in")
        expectEqual(tray.queue, [8])
        print("  sticker numbers: \(checked) 挑戰版 deals keep 6 and 9 apart on the board and out of view together at the start; a refill skips a waiting 6 while 9 shows and another waits")
    }
}
