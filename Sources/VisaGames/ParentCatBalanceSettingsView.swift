import SwiftUI
import VisaCore

/// 天平設定: shared by the six 貓貓天平 cards (0.43.0, design §6.2). UserDefaults only (`VisaGames.catBalanceSettings.v1`),
/// never the reward snapshot. Each change applies at once and is read at the next deal. No text input.
struct ParentCatBalanceSettingsView: View {
    let settings: CatBalanceSettings
    let onRange: (CatBalanceRange) -> Void
    let onCountVoice: (Bool) -> Void
    let onEnglish: (Bool) -> Void
    let onRandomSides: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                CatBalanceIconView(kind: .catBalanceNumber)
                    .frame(width: 72, height: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    ParentLabel("\(CatBalanceCopy.familyTitle) · \(CatBalanceCopy.settingsTitle)", size: 20, weight: 900)
                    ParentLabel("\(CatBalanceCopy.familyEnglish) · \(CatBalanceCopy.settingsSubtitle)", size: 12, weight: 700,
                                color: .inkSoft)
                }
            }
            ParentLabel("\(CatBalanceCopy.parentDefaultOff) / \(CatBalanceCopy.parentDefaultOffEnglish)", size: 12, weight: 600,
                        color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 8) {
                ParentLabel("\(CatBalanceCopy.rangeTitle) / \(CatBalanceCopy.rangeEnglish)", size: 15, weight: 800)
                HStack(spacing: 10) {
                    ForEach(CatBalanceRange.allCases, id: \.self) { range in
                        choiceButton(title: range.label, selected: settings.range == range) { onRange(range) }
                    }
                }
                ParentLabel(CatBalanceCopy.rangeDetail, size: 12, weight: 600, color: .inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: 8) {
                toggleRow(title: CatBalanceCopy.countVoiceTitle, detail: CatBalanceCopy.countVoiceEnglish,
                          on: settings.countVoice, action: onCountVoice)
                toggleRow(title: CatBalanceCopy.englishTitle, detail: CatBalanceCopy.englishEnglish,
                          on: settings.english, action: onEnglish)
                toggleRow(title: CatBalanceCopy.randomSidesTitle,
                          detail: "\(CatBalanceCopy.randomSidesEnglish) · \(CatBalanceCopy.randomSidesDetail)",
                          on: settings.randomSides, action: onRandomSides)
            }
            ParentLabel(CatBalanceCopy.appliesNext, size: 12, weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .modifier(ChunkyPanel(fill: Color(hex: DesignTokens.Palette.paper), cornerRadius: 18,
                              shadowDepth: 4, lineWidth: 3))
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
            .accessibilityLabel("\(title) \(on ? CatBalanceCopy.on : CatBalanceCopy.off)")
            VStack(alignment: .leading, spacing: 0) {
                ParentLabel(title, size: 14, weight: 800)
                ParentLabel(detail, size: 11, weight: 600, color: .inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

/// The parent card's art (design §6.1): a little level balance with the card's reference round — 3 cats against 3, 7
/// against 7 cats, 1 and 2 against 3 cats — drawn with the board's own pieces and stickers. Static.
struct CatBalanceIconView: View {
    let kind: ActivityKind

    /// The reference round, played to level (the counter cats tapped on, all landed).
    private var board: CatBalanceBoard {
        var board = CatBalanceBoard(question: CatBalanceGenerator.reference(kind: kind), now: 0, reduceMotion: true)
        for slot in 0..<board.question.target { _ = board.tapTray(slot: slot, now: Double(slot)) }
        _ = board.advance(now: 100)
        return board
    }

    var body: some View {
        let board = self.board
        let art = CatBalanceArt.images
        let lines = CatBalanceLines(kind: kind)
        Canvas { context, size in
            // The balance's part of the stage: x 80–1200, y 150–560.
            let scale = min(size.width / 1120, size.height / 410)
            var g = context
            g.translateBy(x: (size.width - 1120 * scale) / 2, y: (size.height - 410 * scale) / 2)
            g.scaleBy(x: scale, y: scale)
            g.translateBy(x: -80, y: -150)
            let snapshot = CatBalanceDrawing.Snapshot(board: board, settings: .defaults, lines: lines, now: 100,
                                                      reduceMotion: true, held: nil, art: art)
            let geometry = board.geometry(at: 100)
            let cats = CatBalanceDrawing.CatImages(right: art.lying.map { g.resolve(Image(nsImage: $0)) },
                                                   left: art.lyingFlip.map { g.resolve(Image(nsImage: $0)) })
            CatBalanceDrawing.platform(in: &g)
            CatBalanceDrawing.mascotLayer(art.mascot.map { g.resolve(Image(nsImage: $0)) }, snapshot, in: &g)
            CatBalanceDrawing.beam(tilt: geometry.tilt, in: &g)
            for side in CatBalanceSide.allCases { CatBalanceDrawing.pan(geometry, side: side, in: &g) }
            CatBalanceDrawing.knob(balanced: true, in: &g)
            CatBalanceDrawing.given(snapshot, geometry: geometry, cats: cats, in: &g)
            CatBalanceDrawing.childPan(snapshot, geometry: geometry, balanced: true, cats: cats, in: &g)
        }
        .accessibilityHidden(true)
    }
}
