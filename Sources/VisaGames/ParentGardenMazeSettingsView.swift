import SwiftUI
import VisaCore

/// 迷宮設定: 椰子糖車車迷宮's one panel (ADR 0027), beside 天平設定. UserDefaults only (`VisaGames.gardenMazeSettings.v1`),
/// never the reward snapshot; each change applies at once and is read at the next deal. The three car games are listed
/// with their ladder, each with its own switch and 試玩 (the card's 試玩 deals what 迷宮設定 deals). A car game this build
/// has no board for would show 「即將推出」 with its switch greyed and no 試玩 (Batch 1 did so for two of them). No text
/// input.
struct ParentGardenMazeSettingsView: View {
    let settings: GardenMazeSettings
    /// A refused change (the last car game on, the last playable one), until the next change.
    let banner: String?
    let onToggle: (GardenMazeSubmode) -> Void
    let onCountRange: (GardenMazeCountRange) -> Void
    let onEnglish: (Bool) -> Void
    let onPlaytest: (GardenMazeSubmode) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                GardenMazeIconView()
                    .frame(width: 72, height: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    ParentLabel("\(GardenMazeCopy.familyTitle) · \(GardenMazeCopy.settingsTitle)", size: 20, weight: 900)
                    ParentLabel("\(GardenMazeCopy.familyEnglish) · \(GardenMazeCopy.settingsSubtitle)", size: 12, weight: 700,
                                color: .inkSoft)
                }
            }
            ParentLabel("\(GardenMazeCopy.parentDefaultOff) / \(GardenMazeCopy.parentDefaultOffEnglish)", size: 12, weight: 600,
                        color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            ParentLabel(GardenMazeCopy.practiceNote, size: 12, weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 8) {
                ParentLabel("\(GardenMazeCopy.submodesTitle) / \(GardenMazeCopy.submodesEnglish)", size: 15, weight: 800)
                ForEach(GardenMazeSubmode.allCases, id: \.self) { submode in
                    submodeRow(submode)
                }
                if let banner {
                    ParentBanner(text: banner, fill: Color(hex: DesignTokens.Palette.taxiTicket))
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                ParentLabel("\(GardenMazeCopy.countRangeTitle) / \(GardenMazeCopy.countRangeEnglish)", size: 15, weight: 800)
                HStack(spacing: 10) {
                    ForEach(GardenMazeCountRange.allCases, id: \.self) { range in
                        choiceButton(title: range.label, selected: settings.countRange == range) { onCountRange(range) }
                    }
                }
                ParentLabel(GardenMazeCopy.countRangeDetail, size: 12, weight: 600, color: .inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            toggleRow(title: GardenMazeCopy.englishTitle, detail: GardenMazeCopy.englishEnglish,
                      on: settings.englishCounting, enabled: true, action: onEnglish)
            ParentLabel(GardenMazeCopy.appliesNext, size: 12, weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .modifier(ChunkyPanel(fill: Color(hex: DesignTokens.Palette.paper), cornerRadius: 18,
                              shadowDepth: 4, lineWidth: 3))
    }

    /// One car game: its switch (greyed while this build has no board for it), name, ladder and line, and its own 試玩.
    private func submodeRow(_ submode: GardenMazeSubmode) -> some View {
        let built = submode.isImplementedInUI
        let detail = built
            ? "\(GardenMazeCopy.ladder(submode)) · \(GardenMazeCopy.english(submode)) · \(GardenMazeCopy.submodeDetail(submode))"
            : "\(GardenMazeCopy.ladder(submode)) · \(GardenMazeCopy.comingSoon) / \(GardenMazeCopy.comingSoonEnglish) · \(GardenMazeCopy.submodeDetail(submode))"
        return HStack(spacing: 10) {
            toggleRow(title: GardenMazeCopy.title(submode), detail: detail, on: settings.isEnabled(submode), enabled: built) {
                _ in onToggle(submode)
            }
            if built { playtestButton(submode) }
        }
    }

    /// 試玩 of one car game (its own car on the button).
    private func playtestButton(_ submode: GardenMazeSubmode) -> some View {
        Button(action: { onPlaytest(submode) }) {
            HStack(spacing: 6) {
                GardenMazeCarView(style: GardenMazeCarStyle.of(submode))
                    .frame(width: 40, height: 36)
                    .accessibilityHidden(true)
                Image(systemName: "play.fill")
                ParentLabel(GardenMazeCopy.playtest(submode), size: 13, weight: 900)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
        }
        .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.sunny), cornerRadius: 12, shadowDepth: 3,
                                       lineWidth: 2))
        .accessibilityLabel("\(GardenMazeCopy.playtest(submode)) / \(GardenMazeCopy.playtestEnglish(submode))")
    }

    private func choiceButton(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ParentLabel(title, size: 16, weight: 900)
                .frame(width: 104)
                .padding(.vertical, 6)
        }
        .buttonStyle(ChunkyButtonStyle(
            fill: selected ? Color(hex: DesignTokens.Palette.sunny) : Color(hex: DesignTokens.Palette.paper),
            cornerRadius: 12, shadowDepth: selected ? 2 : 3, lineWidth: 2))
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func toggleRow(title: String, detail: String, on: Bool, enabled: Bool,
                           action: @escaping (Bool) -> Void) -> some View {
        HStack(spacing: 10) {
            Button(action: { action(!on) }) {
                ParentLabel(ParentToggleCopy.pill(on), size: 14, weight: 900)
                    .frame(width: 70)
                    .padding(.vertical, 5)
            }
            .buttonStyle(ChunkyButtonStyle(
                fill: on && enabled ? Color(hex: DesignTokens.Palette.sunny) : Color(hex: DesignTokens.Palette.paper),
                cornerRadius: 12, shadowDepth: on ? 2 : 3, lineWidth: 2))
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.45)
            .accessibilityLabel("\(title) \(on ? GardenMazeCopy.on : GardenMazeCopy.off)")
            VStack(alignment: .leading, spacing: 0) {
                ParentLabel(title, size: 14, weight: 800, color: enabled ? .ink : .inkSoft)
                ParentLabel(detail, size: 11, weight: 600, color: .inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

/// The parent card's art (ADR 0027): the reference maze (車車搵路 w01, mirrored so the start stays clear of the card's
/// label in the top-left corner) with 椰子糖's car part-way along its trail, the green start and coral goal arrows and the
/// garage — drawn with the board's own pieces. It fills whatever its frame gives it (no size of its own), so it can never
/// stretch or squeeze the 16:9 well it is drawn over. Static.
struct GardenMazeIconView: View {
    /// The reference round driven a little way in (start → the junction → one corridor down), worked out once.
    private static let walker: GardenMazeWalker = {
        let board = GardenMazeBoard(question: GardenMazeQuestion(round: "icon", submode: .carWalk,
                                                                 puzzleID: GardenMazeGenerator.reference.puzzleID, mirrored: true))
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

    var body: some View {
        let sticker = GardenMazeCharacterArt.sticker
        let walker = Self.walker
        let puzzle = GardenMazePack.walkPuzzle(GardenMazeGenerator.reference.puzzleID)
        Canvas { context, size in
            // The mirrored maze with its arrows and garage: about x 50–1120, y 170–660 of the stage.
            let box = CGRect(x: 40, y: 160, width: 1100, height: 510)
            let scale = min(size.width / box.width, size.height / box.height)
            var g = context
            g.translateBy(x: (size.width - box.width * scale) / 2, y: (size.height - box.height * scale) / 2)
            g.scaleBy(x: scale, y: scale)
            g.translateBy(x: -box.minX, y: -box.minY)
            GardenMazeDrawing.walkMaze(puzzle, mirrored: true, in: &g)
            GardenMazeDrawing.trail(GardenMazeCoach.trail(walker), car: walker.carPoint, in: &g)
            GardenMazeDrawing.driver(walker: walker, finishTarget: puzzle.goalBadge(mirrored: true), style: .toyYellow,
                                     sticker: sticker.map { g.resolve(Image(nsImage: $0)) }, now: 100, reduceMotion: true,
                                     in: &g)
        }
        .accessibilityHidden(true)
    }
}
