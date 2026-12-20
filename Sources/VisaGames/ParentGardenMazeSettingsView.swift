import SwiftUI
import VisaCore

/// 迷宮設定: shared by 椰子糖車車迷宮's three cards (ADR 0027), beside 天平設定. Since UAT round 1 each car game is its own
/// card in the grid above, with its own stars (its on/off: every star off hides it), its own 試玩 and its own ★ / ★★ / ★★★
/// banks, so this panel only says what each star deals, that themes and routes rotate, and holds 英文數數. UserDefaults
/// only (`VisaGames.gardenMazeSettings.v1`), never the reward snapshot; a change applies at once and is read at the next
/// deal. No text input.
struct ParentGardenMazeSettingsView: View {
    let settings: GardenMazeSettings
    let onEnglish: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                GardenMazeIconView(submode: .carWalk)
                    .frame(width: 72, height: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    ParentLabel("\(GardenMazeCopy.familyTitle) · \(GardenMazeCopy.settingsTitle)", size: 20, weight: 900)
                    ParentLabel("\(GardenMazeCopy.familyEnglish) · \(GardenMazeCopy.settingsSubtitle)", size: 12, weight: 700,
                                color: .inkSoft)
                }
            }
            ParentLabel("\(GardenMazeCopy.cardsNote) / \(GardenMazeCopy.cardsNoteEnglish)", size: 12, weight: 700,
                        color: .ink)
                .fixedSize(horizontal: false, vertical: true)
            ParentLabel("\(GardenMazeCopy.parentDefaultOff) / \(GardenMazeCopy.parentDefaultOffEnglish)", size: 12, weight: 600,
                        color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            ParentLabel(GardenMazeCopy.practiceNote, size: 12, weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 8) {
                ParentLabel("\(GardenMazeCopy.laddersTitle) / \(GardenMazeCopy.laddersEnglish)", size: 15, weight: 800)
                ForEach(GardenMazeSubmode.allCases, id: \.self) { submode in
                    ladderRow(submode)
                }
            }
            ParentLabel("\(GardenMazeCopy.themesNote) / \(GardenMazeCopy.themesNoteEnglish)", size: 12, weight: 600,
                        color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            toggleRow(title: GardenMazeCopy.englishTitle, detail: GardenMazeCopy.englishEnglish, on: settings.englishCounting,
                      action: onEnglish)
            ParentLabel(GardenMazeCopy.appliesNext, size: 12, weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .modifier(ChunkyPanel(fill: Color(hex: DesignTokens.Palette.paper), cornerRadius: 18,
                              shadowDepth: 4, lineWidth: 3))
    }

    /// One card: its car, its name and what each star deals.
    private func ladderRow(_ submode: GardenMazeSubmode) -> some View {
        HStack(alignment: .top, spacing: 10) {
            GardenMazeCarView(style: GardenMazeCarStyle.of(submode))
                .frame(width: 40, height: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                ParentLabel(GardenMazeCopy.cardTitle(submode), size: 14, weight: 800)
                ForEach(ActivityLevel.allCases, id: \.self) { level in
                    ParentLabel("\(GardenMazeCopy.ladder(submode, level)) / \(GardenMazeCopy.ladderEnglish(submode, level))",
                                size: 11, weight: 600, color: .inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func toggleRow(title: String, detail: String, on: Bool, action: @escaping (Bool) -> Void) -> some View {
        HStack(spacing: 10) {
            Button(action: { action(!on) }) {
                ParentLabel(ParentToggleCopy.pill(on), size: 14, weight: 900)
                    .frame(width: 70)
                    .padding(.vertical, 5)
            }
            .buttonStyle(ChunkyButtonStyle(
                fill: on ? Color(hex: DesignTokens.Palette.sunny) : Color(hex: DesignTokens.Palette.paper),
                cornerRadius: 12, shadowDepth: on ? 2 : 3, lineWidth: 2))
            .accessibilityLabel("\(title) \(on ? GardenMazeCopy.on : GardenMazeCopy.off)")
            VStack(alignment: .leading, spacing: 0) {
                ParentLabel(title, size: 14, weight: 800, color: .ink)
                ParentLabel(detail, size: 11, weight: 600, color: .inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

/// Each card's art (ADR 0027, UAT round 1: three cards, three pictures), drawn with the board's own pieces in 繡球草地:
/// 車車搵路 the reference hedge maze (w01, mirrored so the start stays clear of the card's label in the top-left corner)
/// with 椰子糖's car part-way along its trail; 補條馬路 the reference broken road with its empty slot, the tray of three
/// tiles and the red car at the start; 數住兜風 the reference forked road with its first stone bloomed and the sky-blue car
/// on the way to the first fork. It fills whatever its frame gives it (no size of its own), so it can never stretch or
/// squeeze the 16:9 well it is drawn over. Static.
struct GardenMazeIconView: View {
    var submode: GardenMazeSubmode = .carWalk

    /// 車車搵路's reference round driven a little way in (start → the junction → one corridor down), worked out once.
    private static let walkWalker: GardenMazeWalker = {
        let reference = GardenMazeGenerator.reference(.carWalk)
        let board = GardenMazeBoard(question: GardenMazeQuestion(round: "icon", submode: .carWalk,
                                                                 puzzleID: reference.puzzleID, mirrored: true))
        var walker = board.walker
        guard let grid = board.walkGrid, let way = board.walkPuzzle?.chains.first else { return walker }
        let cells = way.prefix(4).map { grid.frame.centre(grid.frame.mirroredCell($0)) }
        var now = 0.0
        _ = walker.penDown(at: cells[0], now: now)
        for (a, b) in zip(cells, cells.dropFirst()) {
            for step in 1...15 {
                let t = Double(step) / 15
                now += 0.05
                _ = walker.penMove(to: LineMatchPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), now: now)
            }
        }
        walker.penUp()
        return walker
    }()

    /// 數住兜風's reference round driven past its first stone (it has bloomed), short of the first fork, worked out once.
    private static let countBoard: GardenMazeBoard = {
        var board = GardenMazeBoard(question: GardenMazeQuestion(round: "icon", submode: .countDelivery,
                                                                 puzzleID: GardenMazeGenerator.reference(.countDelivery).puzzleID,
                                                                 mirrored: false))
        guard let road = board.countRoute, let first = road.stoneArcLengths().first else { return board }
        var now = 0.0
        _ = board.penDown(at: road.start, now: now)
        for arc in stride(from: 8.0, through: first + 40, by: 8) {
            now += 0.05
            _ = board.penMove(to: road.mainPoint(at: arc).point, now: now)
        }
        board.penUp()
        return board
    }()

    var body: some View {
        let sticker = GardenMazeCharacterArt.sticker
        let submode = self.submode
        let palette = GardenMazeTheme.hydrangeaMeadow.palette
        Canvas { context, size in
            // The part of the stage each picture shows.
            let box: CGRect
            switch submode {
            case .carWalk: box = CGRect(x: 40, y: 160, width: 1100, height: 510)
            case .fixRoad: box = CGRect(x: 30, y: 120, width: 1220, height: 590)
            case .countDelivery: box = CGRect(x: 40, y: 150, width: 1200, height: 560)
            }
            let scale = min(size.width / box.width, size.height / box.height)
            var g = context
            g.translateBy(x: (size.width - box.width * scale) / 2, y: (size.height - box.height * scale) / 2)
            g.scaleBy(x: scale, y: scale)
            g.translateBy(x: -box.minX, y: -box.minY)
            let image = sticker.map { g.resolve(Image(nsImage: $0)) }
            switch submode {
            case .carWalk:
                let walker = Self.walkWalker
                let puzzle = GardenMazePack.walkPuzzle(GardenMazeGenerator.reference(.carWalk).puzzleID)
                GardenMazeDrawing.walkMaze(puzzle, mirrored: true, palette: palette, in: &g)
                GardenMazeDrawing.trail(GardenMazeCoach.trail(walker), car: walker.carPoint, in: &g)
                GardenMazeDrawing.driver(walker: walker, finishTarget: puzzle.goalBadge(mirrored: true), style: .toyYellow,
                                         sticker: image, now: 100, reduceMotion: true, in: &g)
            case .fixRoad:
                let board = GardenMazeBoard(question: GardenMazeGenerator.reference(.fixRoad))
                if let road = board.fixRoadPuzzle {
                    GardenMazeRoadDrawing.fixRoadMap(road, palette: palette, in: &g)
                    GardenMazeRoadDrawing.fixRoadUnder(board, held: nil, hover: nil, roundStart: 100, now: 100,
                                                       reduceMotion: true, in: &g)
                }
                GardenMazeDrawing.driver(walker: board.walker, finishTarget: board.walker.carPoint, style: .red, sticker: image,
                                         now: 100, reduceMotion: true, in: &g)
            case .countDelivery:
                let board = Self.countBoard
                if let road = board.countRoute {
                    GardenMazeRoadDrawing.countMap(road, palette: palette, in: &g)
                    GardenMazeRoadDrawing.countLayer(board, now: 100, reduceMotion: true, in: &g)
                }
                GardenMazeDrawing.driver(walker: board.walker, finishTarget: board.walker.carPoint, style: .skyBlue,
                                         sticker: image, now: 100, reduceMotion: true, in: &g)
            }
        }
        .accessibilityHidden(true)
    }
}
