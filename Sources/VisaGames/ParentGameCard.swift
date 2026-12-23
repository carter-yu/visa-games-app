import SwiftUI
import VisaCore

/// One built activity in the parent game catalog. Mirrors `AllowlistVideoCard`:
/// chunky paper panel, static art, title, and a sunny 試玩 button. Stars are
/// which ticket may deal the game — not difficulty and not a delete control.
struct ParentGameCard: View {
    let kind: ActivityKind
    let assignment: MissionGameAssignment
    let isHighlighted: Bool
    /// D11 (v0.25.0): when a full 試玩 finished (nil = not yet). Only read for cards that need it.
    var playtestedOn: Date? = nil
    let onToggleStar: (ChildDifficulty) -> Void
    let onPlaytest: () -> Void

    private var hidden: Bool { assignment.isHiddenFromMissions(kind) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ParentGameArtWell(kind: kind, onPlay: onPlaytest)

            Text(kind.parentCardTitle)
                .font(CanvasFont.font(size: 15, weight: 800))
                .foregroundStyle(Color.ink)
                .lineLimit(2, reservesSpace: true)
                .help("\(kind.parentHelpTraditionalChinese) / \(kind.parentHelpEnglish)")

            Text(kind.parentCardEnglish)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.inkSoft)
                .lineLimit(2, reservesSpace: true)

            if hidden {
                // Hanzi H4 (design: 「預設關閉」): a 中文字 card starts with no star.
                // patterns-sorting (design §7): the 分類 / 跟住排 cards use the same 「預設關閉」 line.
                Text(PatternSortParentCopy.defaultOffLine(kind)
                     ?? (kind.isTapHanziFamily ? HanziParentCopy.cardDefaultOff : "唔會出現 / Hidden from missions"))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color(hex: DesignTokens.Palette.sand)))
                    .overlay(Capsule().strokeBorder(Color.ink.opacity(0.45), lineWidth: 1.5))
            }

            if kind.requiresPlaytestBeforeStars {
                playtestStatus
            }

            if kind.isTapCountFamily {
                // Q8 (default A): any star may be ticked; the card only suggests one.
                Text(TapCountCopy.recommendedStar(kind))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
            }
            if kind.isCatBalanceFamily {
                // Design §6.3 (a suggestion, not a rule): ★ 貓對貓, ★★ 數字對貓, ★★★ 加埋.
                Text(CatBalanceCopy.recommendedStar(kind))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
            }
            if let submode = kind.gardenMazeSubmode {
                // 椰子糖車車迷宮 (UAT round 1): the ticket's stars pick this card's bank (a suggestion, not a rule).
                Text(GardenMazeCopy.recommendedStar(submode))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            if let card = kind.stickerPuzzleCard {
                // 椰子糖貼紙拼圖: the ticket's stars pick this card's piece count (a suggestion, not a rule).
                Text(StickerPuzzleCopy.recommendedStar(card))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            if kind.isTapLetterFamily {
                Text(kind == .tapLetterWrite ? "建議 ★★ / Suggested ★★" : "建議 ★ / Suggested ★")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
            }
            // Hanzi H4: each 中文字 card suggests its star (★ find, ★★ find then write) and says what it measures.
            if let suggested = HanziParentCopy.suggestedStar(kind) {
                Text(suggested)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
            }
            if let suggested = PatternSortParentCopy.suggestedStar(kind) {
                Text(suggested)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
            }
            if let detail = PatternSortParentCopy.cardDetail(kind) {
                Text(detail)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let detail = HanziParentCopy.cardDetail(kind) {
                Text(detail)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 6) {
                ForEach(ChildDifficulty.allCases, id: \.rawValue) { star in
                    starToggle(star)
                }
            }
            if starsLocked, let locked = PatternSortParentCopy.starsLockedLine(kind) {
                // Design §7: this card's own playtest unlocks its stars.
                Text(locked)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            if kind.isTapHanziFamily && starsLocked {
                // Design: 「試玩一次先開星」 — this card's own playtest, not the other 中文字 card's.
                Text(HanziParentCopy.starsLocked)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Button(action: onPlaytest) {
                HStack(spacing: 5) {
                    Image(systemName: "play.fill")
                    Text("試玩 Playtest")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundStyle(Color.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(ChunkyButtonStyle(
                fill: Color(hex: DesignTokens.Palette.sunny),
                cornerRadius: 12,
                shadowDepth: 3,
                lineWidth: 2
            ))
            .accessibilityLabel("試玩 \(kind.parentCardTitle) / Playtest")
        }
        .padding(12)
        .modifier(ChunkyPanel(
            fill: isHighlighted ? Color(hex: DesignTokens.Palette.sunnyPale) : Color(hex: DesignTokens.Palette.paper),
            cornerRadius: 18,
            shadowDepth: 5,
            lineWidth: 3
        ))
    }

    /// Stars stay grey until one full 試玩 (tapping one says 「試玩一次先開」).
    private var starsLocked: Bool { kind.requiresPlaytestBeforeStars && playtestedOn == nil }

    private var playtestStatus: some View {
        let text: String
        if let playtestedOn {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_Hant_HK")
            formatter.dateFormat = "M月d日"
            text = ShapeTraceCopy.playtested(formatter.string(from: playtestedOn))
        } else {
            text = ShapeTraceCopy.notPlaytested
        }
        return Text(text)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundStyle(Color.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(playtestedOn == nil ? Color(hex: DesignTokens.Palette.sand)
                                                            : Color(hex: DesignTokens.Palette.sunnyPale)))
            .overlay(Capsule().strokeBorder(Color.ink.opacity(0.45), lineWidth: 1.5))
    }

    private func starToggle(_ star: ChildDifficulty) -> some View {
        let on = assignment.isEnabled(kind, star: star)
        let ticket = MissionTicket.all.first { $0.difficulty == star }
        let ticketName = ticket?.titleTraditionalChinese ?? ""
        return Button(action: { onToggleStar(star) }) {
            VStack(spacing: 1) {
                HStack(spacing: 3) {
                    Image(systemName: on ? "star.fill" : "star")
                        .font(.system(size: 11, weight: .heavy))
                    Text("\(star.rawValue)")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                }
                Text("\(star.minutes) 分鐘")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .padding(.horizontal, 2)
            .opacity(starsLocked && !on ? 0.4 : 1)
        }
        .buttonStyle(ChunkyButtonStyle(
            fill: on ? Color(hex: DesignTokens.Palette.sunny) : Color(hex: DesignTokens.Palette.paper),
            cornerRadius: 12,
            shadowDepth: on ? 2 : 3,
            lineWidth: 2
        ))
        .accessibilityLabel("★\(star.rawValue) \(ticketName) \(star.minutes) 分鐘")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// 16:9 static hero. Play glyph only while the pointer is over the well.
/// 0.43.9: the sky fill is the well's size, 16:9 of the card's width with its height fixed from that width; the art,
/// label pill and play glyph are drawn over it, so neither the art (Canvas art has no size of its own) nor a squeezed
/// card can shrink the well (v0.43.8 on the TV: empty pills, ABC wells only as wide as their art). It takes the tap.
private struct ParentGameArtWell: View {
    let kind: ActivityKind
    let onPlay: () -> Void
    @State private var hovering = false

    var body: some View {
        Color(hex: DesignTokens.Palette.sky).opacity(0.45)
            .aspectRatio(16 / 9, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
            .overlay {
                art
                    .padding(8)
            }
            .overlay(alignment: .topLeading) {
                Text(kind.parentShortLabel)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color(hex: DesignTokens.Palette.paper)))
                    .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 1.5))
                    .padding(8)
            }
            .overlay {
                if hovering {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .shadow(color: .black.opacity(0.35), radius: 3)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.ink, lineWidth: 2)
            )
            .contentShape(Rectangle())
            .onTapGesture { onPlay() }
            .onHover { hovering = $0 }
            .accessibilityElement()
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("試玩 \(kind.parentCardTitle) / Playtest")
            .accessibilityAction { onPlay() }
    }

    @ViewBuilder
    private var art: some View {
        if kind == .halfMatch, let asset = kind.parentHeroAssetIDs.first {
            HalfVehicleClip(assetID: asset, side: .left, mood: .happy)
        } else if kind == .shadowMatch, let asset = kind.parentHeroAssetIDs.first {
            ActivityAssetView(assetID: asset, mood: .calm, asShadow: true)
        } else if kind.isTapLetterFamily {
            HStack(spacing: 8) {
                LatinLetterGlyph(letter: "d", ink: .ink, lineWidth: 20)
                    .frame(width: 42, height: 80)
                Image(systemName: "arrow.right")
                Image(systemName: "pawprint.fill").font(.system(size: 36))
            }
        } else if kind.isTapHanziFamily {
            // 中文字: the play board's robot and a cue picture, one illustration family (D8); no separate icon language.
            HStack(spacing: 6) {
                VectorArtView(artwork: HanziCueArt.robot)
                VectorArtView(artwork: HanziCueArt.personStanding)
            }
        } else if kind.isTapCountFamily {
            // 一架一架數: the mockup 09 tile (lit cars with badges / a half-painted 3 / picks + OK).
            TapCountIconView(kind: kind)
        } else if kind.isCatBalanceFamily {
            // 貓貓天平: a little level balance with the card's reference round (design §6.1).
            CatBalanceIconView(kind: kind)
        } else if let submode = kind.gardenMazeSubmode {
            // 椰子糖車車迷宮: each card's own scene (the hedge maze, the broken road with its tray, the forked number road)
            // with 椰子糖's car, drawn with the board's own pieces.
            GardenMazeIconView(submode: submode)
        } else if let card = kind.stickerPuzzleCard {
            // 椰子糖貼紙拼圖: each card's own reference board (its piece count and watermark), two stickers placed and two
            // in the tray, drawn with the board's own pieces.
            StickerPuzzleIconView(card: card)
        } else if kind == .traceOrientedLines {
            // 畫直線・四方: the four strokes, each from its green start to its red finish.
            HStack(spacing: 8) {
                ForEach(OrientedLineVariant.allCases, id: \.self) { variant in
                    Text(variant.arrow)
                        .font(.system(size: 30, weight: .black))
                        .foregroundStyle(Color.ink)
                        .fixedSize()
                }
            }
        } else if kind.isShapeTraceFamily {
            // 畫線畫形: the original fire engine / paint car on a coloured lane.
            HStack(spacing: 6) {
                ZStack {
                    Capsule().fill(Color.ink).frame(height: 16)
                    Capsule().fill(Color(hex: kind == .traceLines ? 0x2E9FA6 : 0xF49AB0)).frame(height: 10)
                        .padding(.horizontal, 3)
                    VectorArtView(artwork: kind == .traceLines ? ShapeTraceArt.fireEngine : ShapeTraceArt.paintCar)
                        .frame(height: kind == .traceLines ? 34 : 26)
                        .offset(y: kind == .traceLines ? -18 : 0)
                }
                if kind != .traceLines {
                    Text(kind == .traceShapesFree ? "自己畫" : "口 人 o")
                        .font(CanvasFont.font(size: 18, weight: 900))
                        .foregroundStyle(Color.ink)
                        .fixedSize()
                }
            }
        } else if kind.isLineMatchFamily {
            // 連一連: picture → word, the mini truck on a yellow line.
            HStack(spacing: 6) {
                VectorArtView(artwork: LineMatchArt.eye)
                ZStack {
                    Capsule().fill(Color.ink).frame(height: 10)
                    Capsule().fill(Color(hex: DesignTokens.Palette.sunny)).frame(height: 6).padding(.horizontal, 2)
                    VectorArtView(artwork: LineMatchArt.miniTruck).frame(height: 26).offset(y: -12)
                }
                Text("眼睛")
                    .font(CanvasFont.font(size: 18, weight: 900))
                    .foregroundStyle(Color.ink)
                    .fixedSize()
            }
        } else if kind == .emptyBay {
            HStack(spacing: 6) {
                ActivityAssetView(assetID: "silhouette.hkTaxi", mood: .happy)
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.ink, lineWidth: 2)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.35)))
                ActivityAssetView(assetID: "silhouette.fireEngine", mood: .happy)
            }
        } else {
            HStack(spacing: 4) {
                ForEach(Array(kind.parentHeroAssetIDs.enumerated()), id: \.offset) { _, assetID in
                    ActivityAssetView(assetID: assetID, mood: .happy)
                }
            }
        }
    }
}
