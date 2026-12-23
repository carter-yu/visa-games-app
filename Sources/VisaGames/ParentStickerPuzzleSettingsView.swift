import SwiftUI
import VisaCore

/// 貼紙設定: shared by 椰子糖貼紙拼圖's three cards (大塊塊, 對號碼, 挑戰版), after 迷宮設定. Each card is its own card in the
/// grid above, with its own stars (its on/off: every star off hides it), its own 試玩 and its own ★ / ★★ / ★★★ piece
/// counts, so this panel only says what each star deals and that the scenes rotate, and holds the family's three switches:
/// 英文數字 (off), a tap on an empty space saying its number and faint white facet lines on the finished picture (both on,
/// Carter's decisions of 2026-12-23; placing stays drag only either way). UserDefaults only
/// (`VisaGames.stickerPuzzleSettings.v1`), never the reward snapshot; a change applies at once and is read at the next
/// deal. No text input.
struct ParentStickerPuzzleSettingsView: View {
    let settings: StickerPuzzleSettings
    let onEnglish: (Bool) -> Void
    let onSlotTap: (Bool) -> Void
    let onFacetLines: (Bool) -> Void

    var body: some View {
        let scenes = StickerPuzzleScenes.catalog.scenes.count
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                StickerPuzzleIconView(card: .bigPieces)
                    .frame(width: 72, height: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    ParentLabel("\(StickerPuzzleCopy.familyTitle) · \(StickerPuzzleCopy.settingsTitle)", size: 20, weight: 900)
                    ParentLabel("\(StickerPuzzleCopy.familyEnglish) · \(StickerPuzzleCopy.settingsSubtitle)", size: 12, weight: 700,
                                color: .inkSoft)
                }
            }
            ParentLabel("\(StickerPuzzleCopy.cardsNote) / \(StickerPuzzleCopy.cardsNoteEnglish)", size: 12, weight: 700,
                        color: .ink)
                .fixedSize(horizontal: false, vertical: true)
            ParentLabel("\(StickerPuzzleCopy.parentDefaultOff) / \(StickerPuzzleCopy.parentDefaultOffEnglish)", size: 12,
                        weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            ParentLabel(StickerPuzzleCopy.practiceNote, size: 12, weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 8) {
                ParentLabel("\(StickerPuzzleCopy.laddersTitle) / \(StickerPuzzleCopy.laddersEnglish)", size: 15, weight: 800)
                ForEach(StickerPuzzleCard.allCases, id: \.self) { card in
                    ladderRow(card)
                }
            }
            ParentLabel("\(StickerPuzzleCopy.scenesNote(count: scenes)) / \(StickerPuzzleCopy.scenesNoteEnglish(count: scenes))",
                        size: 12, weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            toggleRow(title: StickerPuzzleCopy.englishTitle, detail: StickerPuzzleCopy.englishEnglish, on: settings.englishNumbers,
                      action: onEnglish)
            toggleRow(title: StickerPuzzleCopy.slotTapTitle, detail: StickerPuzzleCopy.slotTapEnglish,
                      on: settings.tapEmptyReadsNumber, action: onSlotTap)
            toggleRow(title: StickerPuzzleCopy.facetLinesTitle, detail: StickerPuzzleCopy.facetLinesEnglish,
                      on: settings.retainFacetLines, action: onFacetLines)
            ParentLabel(StickerPuzzleCopy.appliesNext, size: 12, weight: 600, color: .inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .modifier(ChunkyPanel(fill: Color(hex: DesignTokens.Palette.paper), cornerRadius: 18,
                              shadowDepth: 4, lineWidth: 3))
    }

    /// One card: its little board, its name and what each star deals.
    private func ladderRow(_ card: StickerPuzzleCard) -> some View {
        HStack(alignment: .top, spacing: 10) {
            StickerPuzzleIconView(card: card)
                .frame(width: 56, height: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                ParentLabel(StickerPuzzleCopy.cardTitle(card), size: 14, weight: 800)
                ForEach(ActivityLevel.allCases, id: \.self) { level in
                    ParentLabel("\(StickerPuzzleCopy.ladder(card, level)) / \(StickerPuzzleCopy.ladderEnglish(card, level))",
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
            .accessibilityLabel("\(title) \(on ? StickerPuzzleCopy.on : StickerPuzzleCopy.off)")
            VStack(alignment: .leading, spacing: 0) {
                ParentLabel(title, size: 14, weight: 800, color: .ink)
                ParentLabel(detail, size: 11, weight: 600, color: .inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

/// Each card's well art (design §1.4): its reference round (the catalog's first scene, the card's ★ piece count and its
/// watermark) with the stickers numbered 1 and 2 placed, the next two in the tray and, on 對號碼 and 挑戰版, the waiting
/// stack, drawn with the board's own pieces from a small copy of the picture. It fills whatever its frame gives it (no
/// size of its own), so it can never stretch or squeeze the 16:9 well it is drawn over. Static.
struct StickerPuzzleIconView: View {
    var card: StickerPuzzleCard = .bigPieces

    var body: some View {
        let question = StickerPuzzleArt.reference(card)
        let picture = StickerPuzzleArt.thumbnail(for: question)
        let fits = StickerPuzzleArt.referenceFits(card)
        let glyphs = StickerPuzzleArt.glyphs()
        let lighting = StickerPuzzleScenes.lighting(for: question)
        Canvas { context, size in
            // The board and the tray.
            let box = CGRect(x: 16, y: 120, width: 1248, height: 492)
            let scale = min(size.width / box.width, size.height / box.height)
            var g = context
            g.translateBy(x: (size.width - box.width * scale) / 2, y: (size.height - box.height * scale) / 2)
            g.scaleBy(x: scale, y: scale)
            g.translateBy(x: -box.minX, y: -box.minY)
            let image = picture.map { g.resolve(Image(decorative: $0, scale: 1).interpolation(.high)) }
            StickerPuzzleDrawing.icon(question, picture: image, fits: fits, glyphs: glyphs, lighting: lighting, in: &g)
        }
        .accessibilityHidden(true)
    }
}
