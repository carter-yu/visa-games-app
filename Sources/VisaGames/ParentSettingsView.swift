import AppKit
import SwiftUI
import VisaCore

// MARK: - Parent controls (v0.12.0)

/// Parent-authenticated settings. Rebuilt in v0.12.0: less text, canvas look (ink outlines,
/// chunky controls, canvas palette + fonts), allowlist as thumbnail cards, paste preview
/// before Add, and legalese / UAT tools folded into Advanced. Capabilities are unchanged:
/// theme, test 1-minute visa, test viewing budget, allowlist add / remove / preview, reset
/// entry activity, logs folder, storage reset, Return and Quit. Never reachable from the
/// child path except through the existing parent authentication (ADR 0007 §5).
struct ParentSettingsView: View {
    @ObservedObject var model: AppModel
    @State private var showAdvanced = false
    @StateObject private var letterState = ParentLetterSettingsState()
    @StateObject private var scrollTrace = ParentScrollViewTrace("ParentSettingsView")
    /// Remembered for this parent visit only. Default 影片 so today's screen does not jump.
    @State private var library: ParentLibrary = .videos
    /// 旁白音量 (0.43.5): this Mac's narration level, read from the store on appear and saved on each press.
    @State private var narrationVolume = NarrationVolumeStore.defaultLevel

    /// Parent footer version (Info.plist `CFBundleShortVersionString` must match).
    static let versionLabel = "Visa Games v0.45.0"

    /// v0.21.0: 表現 (Review) is the third parent segment (layout L5).
    private enum ParentLibrary { case videos, games, review }

    var body: some View {
        let _ = scrollTrace.body("tab=\(library) mode=\(model.session.mode) draft=\(letterState.draft != nil)")
        ZStack {
            VStack(spacing: 0) {
                // v0.21.3: pin 返回 / 離開 above the scroll so TV chrome + banners
                // never push exit off-screen (one outer ScrollView below).
                if model.playtestKind == nil {
                    bottomBar
                    if library == .games {
                        ParentLetterSettingsSaveBar(model: model, state: letterState)
                    }
                }
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            header
                            notices
                            quickActions
                            narrationVolumeSection
                            librarySegment
                            switch library {
                            case .videos:
                                allowlistSection
                            case .games:
                                gamesSection(proxy: proxy)
                            case .review:
                                reviewSection
                            }
                            advancedSection(proxy: proxy)
                        }
                        .padding(.horizontal, 28)
                        .padding(.top, 16)
                        .padding(.bottom, 32)
                        .frame(maxWidth: 940, alignment: .leading)
                        .frame(maxWidth: .infinity)
                        .background(ParentScrollProbe(parentID: scrollTrace.id, tab: String(describing: library)))
                    }
                    // D13: after the finder closes, scroll to the new (or 睇吓張卡) card.
                    .onChange(of: model.parentFlashRequest) { _ in
                        scrollTrace.event("TAB from=\(library) to=videos reason=parentFlashRequest")
                        library = .videos
                        letterState.clear()
                        if let id = model.parentFlashVideoID {
                            scrollTrace.event("SCROLL_TO reason=parentFlashRequest anchor=center")
                            proxy.scrollTo(id, anchor: .center)
                        }
                    }
                }
            }
            if model.session.mode == .parent, let kind = model.playtestKind {
                ParentPlaytestCover(model: model, kind: kind)
            }
            // v0.27.0 (ADR 0016): full-page YouTube finder in this same view and window.
            if model.session.mode == .parent, model.parentBrowserOpen, model.playtestKind == nil {
                ParentYouTubeBrowserView(model: model)
            }
        }
        .background(Color(hex: DesignTokens.Palette.paper).ignoresSafeArea())
        .environment(\.canvasMetrics, CanvasMetrics(scale: 1))
        .foregroundStyle(Color.ink)
        .onAppear {
            scrollTrace.event("appear tab=\(library) version=\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown") build=\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "unknown")")
            if library == .games { letterState.open(model: model) }
            narrationVolume = NarrationVolumeStore().load()
        }
        .onChange(of: model.gameAssignment) { _ in
            if library == .games { letterState.recheck(model: model) }
        }
        // Build 78: records cleared or a session (un)excluded — refresh the 90-day history.
        .onChange(of: model.letterResourcesRevision) { _ in
            if library == .games { letterState.reloadResources(model: model) }
        }
        .onDisappear {
            scrollTrace.event("disappear tab=\(library)")
            letterState.clear()
        }
    }

    private var librarySegment: some View {
        HStack(spacing: 12) {
            libraryButton(
                title: "影片",
                subtitle: "Videos · \(model.allowlist.videos.count)",
                selected: library == .videos,
                action: { selectLibrary(.videos) }
            )
            libraryButton(
                title: "遊戲",
                subtitle: "Games · \(ActivityCatalog.playableKinds.count)",
                selected: library == .games,
                action: { selectLibrary(.games) }
            )
            libraryButton(
                title: "表現",
                subtitle: "Review",
                selected: library == .review,
                action: { selectLibrary(.review) }
            )
        }
        .accessibilityElement(children: .contain)
    }

    private func selectLibrary(_ next: ParentLibrary) {
        guard library != next else { return }
        scrollTrace.event("TAB from=\(library) to=\(next) reason=button")
        if next == .games { letterState.open(model: model) }
        library = next
        if next != .games { letterState.clear() }
        model.stopParentPreview()
        VisaGamesLog.append("parent library — \(next)")
        // 表現: build the report once per open, off-main (never from body / onAppear).
        if next == .review { model.perfRefreshReview() }
    }

    /// `.equatable()`: the 0.5 s clock tick re-renders this view only when the report,
    /// window or 🧪 switch actually changes. W5: the 每週報告 block sits above it, with the same rule.
    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            ParentWeeklyReportView(
                panel: model.weeklyPanel,
                onMake: { week in model.weeklyMake(weekStart: week) },
                onShow: { model.weeklyShowInFinder() }
            )
            .equatable()
            ParentReviewView(
                state: model.perfReview,
                window: model.perfReviewWindow,
                uatOn: model.perfUATOn,
                onRefresh: { model.perfRefreshReview() },
                onWindow: { window in model.perfSetReviewWindow(window) },
                onSetSessionExcluded: { id, excluded in model.perfReviewSetSessionExcluded(id, excluded: excluded) }
            )
            .equatable()
        }
    }

    private func libraryButton(
        title: String,
        subtitle: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                ParentLabel(title, size: 22, weight: 900)
                ParentLabel(subtitle, size: 13, weight: 700, color: .inkSoft)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .buttonStyle(ChunkyButtonStyle(
            fill: selected ? Color(hex: DesignTokens.Palette.sunnyPale) : Color(hex: DesignTokens.Palette.paper),
            cornerRadius: 16,
            shadowDepth: selected ? 2 : 4,
            lineWidth: 3
        ))
        .accessibilityLabel("\(title) \(subtitle)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Build 78: inner card width for the eager rows. The kiosk window is always full screen
    /// (≥ 1280 pt) and the page content is capped at 940 pt, so this is a constant 852 pt; no
    /// geometry reader or measured row feeds back into the scroll document.
    private static let cardWidth = ParentGridColumns.parentContentWidth(
        viewportWidth: ParentGridColumns.kioskMinimumViewportWidth)

    private func gamesSection(proxy: ScrollViewProxy) -> some View {
        ParentSection(
            title: "遊戲",
            subtitle: "Games · \(ActivityCatalog.playableKinds.count)"
        ) {
            VStack(alignment: .leading, spacing: 16) {
                if let banner = model.gameAssignmentBanner {
                    ParentBanner(text: banner, fill: Color(hex: DesignTokens.Palette.taxiTicket))
                }
                // Build 78 (HYPOTHESIS): eager rows replace the adaptive lazy grid
                // (minimum 230, maximum 320, spacing 18, row spacing 22).
                ParentEagerRows(
                    items: ActivityCatalog.playableKinds,
                    columns: ParentGridColumns(width: Self.cardWidth, minimum: 230, maximum: 320, spacing: 18),
                    spacing: 18,
                    rowSpacing: 22
                ) { kind in
                    ParentGameCard(
                        kind: kind,
                        assignment: model.gameAssignment,
                        isHighlighted: model.playtestHighlightedKind == kind,
                        playtestedOn: model.parentPlaytestLog.playtestedOn(kind),
                        onToggleStar: { model.toggleMissionStar(kind: kind, star: $0) },
                        onPlaytest: { model.startPlaytest(kind: kind) }
                    )
                    .id(kind)
                }
                .padding(.bottom, 6)
                ParentLineMatchSettingsView(
                    settings: model.lineMatchSettings,
                    banner: model.lineMatchSettingsBanner,
                    onTolerance: { model.setLineMatchTolerance($0) },
                    onAdjust: { category, steps in model.adjustLineMatchWeight(category, steps: steps) },
                    onResetMix: { model.resetLineMatchMix() }
                )
                ParentShapeTraceSettingsView(
                    settings: model.shapeTraceSettings,
                    lineMatchTolerance: model.lineMatchSettings.tolerance,
                    banner: model.shapeTraceSettingsBanner,
                    onAdjust: { shape, steps in model.adjustShapeTraceWeight(shape, steps: steps) },
                    onResetMix: { model.resetShapeTraceMix() },
                    onTolerance: { model.setShapeTraceTolerance($0) },
                    onDirectionHint: { model.setShapeTraceDirectionHint($0) },
                    onCornerStop: { model.setShapeTraceCornerStop($0) },
                    onSlantLines: { model.setShapeTraceSlantLines($0) },
                    onDotStyle: { model.setShapeTraceDotStyle($0) }
                )
                // 畫直線・四方: its own panel (線形, 方向, 畫線提示, 畫線寬容度); none of these rows is on 畫直線 · 熱身.
                ParentOrientedLineSettingsView(
                    settings: model.orientedLineSettings,
                    advisory: model.orientedLineAdvisory,
                    playtestedOn: model.parentPlaytestLog.playtestedOn(.traceOrientedLines),
                    learned: model.orientedLineProgress.learned,
                    onShape: { model.setOrientedLineShape($0) },
                    onDirection: { model.setOrientedLineDirection($0) },
                    onHelp: { model.setOrientedLineHelp($0) },
                    onTolerance: { model.setOrientedLineTolerance($0) }
                )
                ParentTapCountSettingsView(
                    settings: model.tapCountSettings,
                    shapeTraceSettings: model.shapeTraceSettings,
                    lineMatchTolerance: model.lineMatchSettings.tolerance,
                    onRange: { model.setTapCountRange($0) },
                    onCountVoice: { model.setTapCountCountVoice($0) },
                    onEnglish: { model.setTapCountEnglish($0) },
                    onBadgeStyle: { model.setTapCountBadgeStyle($0) },
                    onScaffold: { model.setTapCountTraceScaffold($0) },
                    onTolerance: { model.setTapCountTolerance($0) },
                    learnedNumerals: model.tapCountGuideProgress.learnedNumerals(language: .cantonese),
                    onGuidance: { model.setTapCountGuidance($0) },
                    onStrokeOrder: { model.setTapCountStrokeOrder($0) }
                )
                // 貓貓天平 (0.43.0): 天平設定, one panel for the six cards, beside 數字設定.
                ParentCatBalanceSettingsView(
                    settings: model.catBalanceSettings,
                    onRange: { model.setCatBalanceRange($0) },
                    onCountVoice: { model.setCatBalanceCountVoice($0) },
                    onEnglish: { model.setCatBalanceEnglish($0) },
                    onRandomSides: { model.setCatBalanceRandomSides($0) }
                )
                // 椰子糖車車迷宮 (ADR 0027): 迷宮設定, shared by its three cards, beside its garden neighbour's 天平設定.
                ParentGardenMazeSettingsView(
                    settings: model.gardenMazeSettings,
                    onEnglish: { model.setGardenMazeEnglishCounting($0) }
                )
                // 椰子糖貼紙拼圖: 貼紙設定, shared by its three cards, after its neighbour 迷宮設定.
                ParentStickerPuzzleSettingsView(
                    settings: model.stickerPuzzleSettings,
                    onEnglish: { model.setStickerPuzzleEnglishNumbers($0) },
                    onSlotTap: { model.setStickerPuzzleSlotTapReadsNumber($0) },
                    onFacetLines: { model.setStickerPuzzleFacetLines($0) }
                )
                ParentTapLetterSettingsView(model: model, state: letterState,
                    onShowWriteAssignment: {
                        scrollTrace.event("SCROLL_TO reason=writeAssignment anchor=center")
                        proxy.scrollTo(ActivityKind.tapLetterWrite, anchor: .center)
                    })
                // Hanzi H4: 中文字設定, one draft for both 中文字 cards; it lives only while this tab is shown.
                ParentTapHanziSettingsView(model: model)
                // patterns-sorting P1: 分類設定 (邊個唔同類; 分車房 joins it in P4). Applies at once.
                ParentSortSettingsView(model: model)
                unbuiltRow
            }
        }
    }

    /// ADR 0005 genres that have no ActivityKind. Muted — not fake cards.
    private var unbuiltRow: some View {
        VStack(alignment: .leading, spacing: 4) {
            ParentLabel("未做好 / Not built yet", size: 14, weight: 800, color: .inkSoft)
            Text(ActivityCatalog.unbuiltParentActivities
                .map { "\($0.traditionalChinese) \($0.english)" }
                .joined(separator: " · "))
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.inkSoft.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
        .accessibilityElement(children: .combine)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            VectorArtView(artwork: CanvasArt.stampy)
                .frame(width: 60, height: 60)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                ParentLabel("家長設定", size: 30, weight: 900)
                ParentLabel("Parent controls", size: 16, weight: 700, color: .inkSoft)
            }
            Spacer(minLength: 12)
            if model.perfUATOn {
                ParentPill(text: "🧪 測試中 · 唔計 / Testing", fill: Color(hex: DesignTokens.Palette.sunnyPale))
            }
            ParentPill(text: "🔒 10 分鐘自動鎖 / Auto-lock 10 min", fill: Color(hex: DesignTokens.Palette.sky))
        }
    }

    // MARK: Notices (auth / storage first, then last action)

    @ViewBuilder
    private var notices: some View {
        if let message = model.message {
            ParentBanner(text: message, fill: Color(hex: DesignTokens.Palette.fireTicket))
        }
        if let playbackMessage = model.playbackMessage,
           playbackMessage != model.providerBlockedParentHint {
            ParentBanner(text: playbackMessage, fill: Color(hex: DesignTokens.Palette.taxiTicket))
        }
        if let hint = model.providerBlockedParentHint {
            ParentBanner(
                text: hint,
                fill: Color(hex: DesignTokens.Palette.taxiTicket),
                onDismiss: { model.dismissProviderBlockedParentHint() }
            )
        }
        if let warning = model.storageSaveWarning {
            ParentBanner(text: warning, fill: Color(hex: DesignTokens.Palette.sand))
        }
        if model.perfWriteFailed {
            ParentBanner(text: "表現紀錄未能儲存（唔影響小朋友玩）。 / Performance records could not be saved.",
                         fill: Color(hex: DesignTokens.Palette.sand))
        }
    }

    // MARK: Quick actions — test visa / budget + theme

    private var quickActions: some View {
        ParentSection(title: "測試同主題", subtitle: "Test & theme") {
            VStack(alignment: .leading, spacing: 16) {
                if !model.session.snapshot.configured {
                    ParentActionButton(
                        title: "完成設定", subtitle: "Finish setup", symbol: "checkmark.seal.fill",
                        fill: Color(hex: DesignTokens.Palette.mint), action: { model.setup() }
                    )
                } else {
                    HStack(spacing: 14) {
                        ParentActionButton(
                            title: "測試一分鐘簽證", subtitle: "Test 1-min visa", symbol: "timer",
                            fill: Color(hex: DesignTokens.Palette.sunny), action: { model.grant() }
                        )
                        ParentActionButton(
                            title: "測試觀看時間", subtitle: "Test viewing budget", symbol: "hourglass",
                            fill: Color(hex: DesignTokens.Palette.sunnyPale), action: { model.seedTestViewingBudget() }
                        )
                    }
                    // D10: parent play on the TV is tagged and never counted (auto-off after 60 min).
                    ParentSmallButton(
                        title: model.perfUATOn
                            ? "🧪 家長測試中（唔計表現）· 仲有 \(model.perfUATMinutesLeft) 分鐘 — 撳一下關 / Testing on · tap to stop"
                            : "🧪 家長測試模式：關 — 撳一下開 60 分鐘 / Parent testing off · tap for 60 min",
                        symbol: model.perfUATOn ? "flask.fill" : "flask",
                        fill: model.perfUATOn ? Color(hex: DesignTokens.Palette.sunnyPale) : Color(hex: DesignTokens.Palette.paper),
                        action: { model.perfToggleUAT() }
                    )
                }
                // Build 78 (HYPOTHESIS): eager rows replace the adaptive lazy grid (minimum 190, spacing 12).
                ParentEagerRows(
                    items: ThemePaletteID.allCases,
                    columns: ParentGridColumns(width: Self.cardWidth, minimum: 190, spacing: 12),
                    spacing: 12,
                    rowSpacing: 12
                ) { palette in
                    ThemeChip(
                        pack: ThemePack.forID(palette),
                        selected: model.themePaletteID == palette,
                        action: { model.selectTheme(palette) }
                    )
                }
            }
        }
    }

    // MARK: Narration volume (0.43.5) — 旁白音量

    /// Every spoken prompt and recorded clip, 0–100% in 10% presses (default 60%), with 連一連's minus / plus. Always
    /// shown, not in 進階. A press is saved on this Mac at once and the next narration uses it; YouTube keeps its own volume.
    private var narrationVolumeSection: some View {
        ParentSection(title: "旁白音量", subtitle: "Narration volume") {
            HStack(spacing: 10) {
                stepButton(symbol: "minus", enabled: NarrationVolumeStore.canStep(narrationVolume, by: -1)) { stepNarrationVolume(by: -1) }
                ParentLabel(NarrationVolumeStore.percentLabel(narrationVolume), size: 18, weight: 900)
                    .frame(width: 64)
                stepButton(symbol: "plus", enabled: NarrationVolumeStore.canStep(narrationVolume, by: 1)) { stepNarrationVolume(by: 1) }
                ParentLabel("讀出嚟嘅提示；預設 60%；YouTube 影片音量唔變 / Spoken prompts · default 60% · YouTube volume unchanged",
                            size: 13, weight: 700, color: .inkSoft)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("旁白音量 \(NarrationVolumeStore.percentLabel(narrationVolume)) / Narration volume")
        }
    }

    /// One minus / plus press, in parent mode only: saved at once, then shown as stored.
    private func stepNarrationVolume(by presses: Int) {
        guard model.session.mode == .parent else { return }
        let store = NarrationVolumeStore()
        store.save(NarrationVolumeStore.stepped(narrationVolume, by: presses))
        narrationVolume = store.load()
        VisaGamesLog.append("parent narration volume — 旁白音量 \(NarrationVolumeStore.percentLabel(narrationVolume))")
    }

    /// 連一連's weight stepper (`ParentLineMatchSettingsView.stepButton`, copied as 畫形狀設定 does): the same minus / plus.
    private func stepButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.ink)
                .frame(width: 34, height: 28)
        }
        .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.sunnyPale),
                                       cornerRadius: 10, shadowDepth: 3, lineWidth: 2))
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    // MARK: Allowlist — paste preview + cards

    private var allowlistSection: some View {
        ParentSection(
            title: "准許影片",
            subtitle: "Allowlist · \(model.allowlist.videos.count)"
        ) {
            VStack(alignment: .leading, spacing: 16) {
                pasteRow
                draftPreview
                addOverrides
                if let videoID = model.activePlayVideoID {
                    previewPlayer(videoID: videoID)
                }
                if model.allowlist.videos.isEmpty {
                    ParentLabel("未有影片，貼上連結加入。 / No videos yet — paste a link above.",
                                size: 16, weight: 600, color: .inkSoft)
                        .padding(.vertical, 8)
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 230, maximum: 320), spacing: 18)],
                        alignment: .leading,
                        spacing: 22
                    ) {
                        ForEach(model.allowlist.videos) { video in
                            AllowlistVideoCard(
                                video: video,
                                isPlaying: model.activePlayVideoID == video.id,
                                isFlashing: model.isCardFlashing(video.id)
                                    && Int(model.now.timeIntervalSince1970 * 2) % 2 == 0,
                                onPlay: { _ = model.playAllowlisted(id: video.id) },
                                onDelete: { model.removeAllowlistedVideo(id: video.id) }
                            )
                            .id(video.id)
                        }
                    }
                    .padding(.bottom, 6)
                }
            }
        }
    }

    private var hasAddOverride: Bool {
        !model.parentVideoTitleDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || model.parentVideoDurationDraft.trimmingCharacters(in: .whitespacesAndNewlines) != "120"
    }

    /// New id → Add. Already listed → Update only when an Advanced override was typed
    /// (keeps the old re-add-to-rename capability without inviting accidental duplicates).
    private var addEnabled: Bool {
        guard !model.isFetchingAllowlistMetadata, model.parentDraftEmbedCheck.allowsAdd else { return false }
        switch model.parentDraftStatus {
        case .ready: return true
        case .alreadyAllowlisted: return hasAddOverride
        case .empty, .invalid: return false
        }
    }

    /// 00: paste field (kept as the fallback) + the yellow 「喺 YouTube 搵片」 button with 「新 NEW」.
    private var pasteRow: some View {
        HStack(spacing: 14) {
            pasteField
            Button(action: { model.openParentBrowser() }) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .heavy))
                    VStack(alignment: .leading, spacing: 0) {
                        ParentLabel("喺 YouTube 搵片", size: 18, weight: 900)
                        ParentLabel("Find on YouTube", size: 11, weight: 700, color: .inkSoft)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.sunny),
                                           cornerRadius: 16, shadowDepth: 5, lineWidth: 3))
            .disabled(model.isFetchingAllowlistMetadata)
            .accessibilityLabel("喺 YouTube 搵片 / Find on YouTube")
            .overlay(alignment: .topTrailing) {
                Text("新 NEW")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color(hex: DesignTokens.Palette.tomato)))
                    .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 2))
                    .offset(x: 8, y: -10)
                    .allowsHitTesting(false)
            }
        }
    }

    private var pasteField: some View {
        HStack(spacing: 12) {
            Image(systemName: "link")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.inkSoft)
            TextField("貼上 YouTube 網址或編號 / Paste YouTube URL or ID", text: $model.parentVideoIDDraft)
                .textFieldStyle(.plain)
                .font(.system(size: 17, design: .rounded))
                .disabled(model.isFetchingAllowlistMetadata)
                .onSubmit { if addEnabled { model.addAllowlistedVideo() } }
            Button(action: { model.addAllowlistedVideo() }) {
                HStack(spacing: 6) {
                    if model.isFetchingAllowlistMetadata {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: model.parentDraftStatus.canAdd ? "plus" : "arrow.triangle.2.circlepath")
                            .font(.system(size: 15, weight: .heavy))
                    }
                    ParentLabel(model.parentDraftStatus.canAdd || model.parentDraftStatus == .empty
                                ? "加入 Add" : "更新 Update", size: 16, weight: 800)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.mint),
                                           cornerRadius: 14, shadowDepth: 4, lineWidth: 3))
            .disabled(!addEnabled)
            .opacity(addEnabled ? 1 : 0.45)
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .modifier(ChunkyPanel(fill: .white, cornerRadius: 16, shadowDepth: 4, lineWidth: 3))
    }

    @ViewBuilder
    private var draftPreview: some View {
        switch model.parentDraftStatus {
        case .empty:
            EmptyView()
        case .invalid:
            Label("認唔到呢條連結 / Not a YouTube video link", systemImage: "exclamationmark.circle.fill")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(hex: DesignTokens.Palette.stampRed))
        case .ready(let id), .alreadyAllowlisted(let id):
            HStack(alignment: .center, spacing: 14) {
                AllowlistThumbnail(videoID: id)
                    .frame(width: 176, height: 99)
                VStack(alignment: .leading, spacing: 6) {
                    if let title = model.parentDraftTitle {
                        Text(title)
                            .font(CanvasFont.font(size: 17, weight: 800))
                            .lineLimit(2)
                    } else if model.isFetchingDraftTitle {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            ParentLabel("取得片名中… / Fetching title…", size: 14, weight: 600, color: .inkSoft)
                        }
                    } else {
                        ParentLabel("未有片名 / No title found", size: 14, weight: 600, color: .inkSoft)
                    }
                    Text(id)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Color.inkSoft)
                    HStack(spacing: 8) {
                        if case .alreadyAllowlisted = model.parentDraftStatus {
                            ParentPill(text: "✓ 已經加咗 / Already added", fill: Color(hex: DesignTokens.Palette.mint))
                        } else {
                            ParentPill(text: "預覽 / Preview — 撳「加入」 / press Add",
                                       fill: Color(hex: DesignTokens.Palette.mint).opacity(0.35))
                        }
                        if let length = model.parentDraftLengthLabel {
                            ParentPill(text: "片長 \(length) / Length", fill: .white)
                        }
                    }
                    // v0.27.1 (08): oEmbed embeddability.
                    switch model.parentDraftEmbedCheck {
                    case .blocked:
                        ParentLabel("擁有者唔准喺其他地方播，加咗小朋友都播唔到。 / Owner blocks embedding.",
                                    size: 13, weight: 800, color: Color(hex: DesignTokens.Palette.stampRed))
                    case .checking:
                        ParentLabel("檢查緊可唔可以嵌入… / Checking embedding…", size: 12, weight: 600, color: .inkSoft)
                    case .embeddable:
                        ParentLabel("可以喺小朋友嘅播放器播 / Embeddable", size: 12, weight: 700, color: .inkSoft)
                    case .unknown:
                        EmptyView()
                    }
                }
                Spacer(minLength: 0)
                // v0.27.0: 試播 the draft in the child's scoped player before adding.
                Button(action: {
                    if model.parentDraftTrialVideoID == id { model.stopDraftTrial() } else { model.startDraftTrial() }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: model.parentDraftTrialVideoID == id ? "stop.fill" : "play.fill")
                        ParentLabel(model.parentDraftTrialVideoID == id ? "停止 Stop" : "試播 Preview", size: 15, weight: 800)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                }
                .buttonStyle(ChunkyButtonStyle(fill: .white, cornerRadius: 12, shadowDepth: 3, lineWidth: 3))
            }
            .padding(12)
            .modifier(ChunkyPanel(fill: Color(hex: DesignTokens.Palette.taxiTicket),
                                  cornerRadius: 16, shadowDepth: 4, lineWidth: 3))
            if let trialID = model.parentDraftTrialVideoID, trialID == id {
                draftTrialPlayer(videoID: trialID)
            }
        }
    }

    /// 試播 for a not-yet-added id: the same scoped embed the child uses (ADR 0016).
    private func draftTrialPlayer(videoID: String) -> some View {
        ScopedPlayerView(
            videoID: videoID,
            onNavigationRejected: { model.stopDraftTrial() },
            onPlaybackEnded: { _ in model.stopDraftTrial() },
            onDurationKnown: { model.noteDraftTrialDuration(videoID: $0, seconds: $1) },
            onCurrentTime: nil,
            onProviderBlocked: { id, _ in model.handleDraftTrialBlocked(videoID: id) }
        )
        .frame(height: 340)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.ink, lineWidth: 3))
    }

    /// Optional per-add overrides (title / D4 budget-fit seconds). Same fields as before.
    private var addOverrides: some View {
        DisclosureGroup(isExpanded: $model.showAllowlistAdvanced) {
            VStack(alignment: .leading, spacing: 8) {
                TextField("標題覆寫（可選） / Title override (optional)", text: $model.parentVideoTitleDraft)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 460)
                    .disabled(model.isFetchingAllowlistMetadata)
                TextField("片長秒數（觀看預算） / Duration seconds (viewing budget)", text: $model.parentVideoDurationDraft)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 300)
                    .disabled(model.isFetchingAllowlistMetadata)
                Text("預設 120 秒；卡上「~」= 未知真實片長。 / Default 120 s; “~” on a card = real length not known yet.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
            }
            .padding(.top, 6)
        } label: {
            ParentLabel("片名／片長（可選） / Title & length (optional)", size: 14, weight: 700, color: .inkSoft)
        }
    }

    private func previewPlayer(videoID: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "play.tv.fill")
                ParentLabel(model.allowlist.video(id: videoID)?.parentListTitle ?? videoID,
                            size: 16, weight: 800, color: Color(hex: DesignTokens.Palette.paper))
                    .lineLimit(1)
                Spacer()
                Button(action: { model.stopParentPreview() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "stop.fill")
                        ParentLabel("停止 Stop", size: 14, weight: 800)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                }
                .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.sand),
                                               cornerRadius: 12, shadowDepth: 3, lineWidth: 3))
            }
            ScopedPlayerView(
                videoID: videoID,
                onNavigationRejected: { model.stopScopedPlayback(reason: .navigationRejected) },
                onPlaybackEnded: { model.handleScopedPlaybackEnded(videoID: $0) },
                onDurationKnown: { model.recordPlayerDuration(videoID: $0, seconds: $1) },
                onCurrentTime: { _, _ in model.noteProviderPlaybackProgress() },
                onProviderBlocked: { model.handleProviderBlocked(videoID: $0, via: $1) }
            )
            .frame(height: 380)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.ink, lineWidth: 3))
        }
        .padding(12)
        .modifier(ChunkyPanel(fill: Color(hex: DesignTokens.Palette.ink), cornerRadius: 18,
                              shadowDepth: 4, lineWidth: 3))
        .foregroundStyle(Color(hex: DesignTokens.Palette.paper))
    }

    // MARK: Advanced — UAT tools, storage, legal

    /// v0.20.1: a plain full-width button instead of `DisclosureGroup`. On macOS a
    /// DisclosureGroup only toggles from its small chevron, so tapping 「進階」 did nothing
    /// (UAT 2026-10-09). The section sits at the bottom of the scroll view, so opening it
    /// also scrolls it to the top. No animation, no grid (parent layout SIGBUS history).
    private func advancedSection(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: { toggleAdvanced(proxy: proxy) }) {
                HStack(spacing: 10) {
                    Image(systemName: showAdvanced ? "chevron.down" : "chevron.right")
                        .font(.system(size: 16, weight: .heavy))
                        .frame(width: 18)
                    ParentLabel("進階 / Advanced", size: 18, weight: 800)
                    Spacer(minLength: 8)
                    Text(showAdvanced ? "收埋 / Hide" : "打開 / Show")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.inkSoft)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("進階 / Advanced")
            if showAdvanced {
                advancedContent
            }
        }
        .padding(16)
        .modifier(ChunkyPanel(fill: .white, cornerRadius: 18, shadowDepth: 4, lineWidth: 3))
        .id(Self.advancedAnchor)
    }

    private static let advancedAnchor = "parent.advanced"

    private func toggleAdvanced(proxy: ScrollViewProxy) {
        showAdvanced.toggle()
        VisaGamesLog.append("parent advanced — 進階 \(showAdvanced ? "open" : "close")")
        guard showAdvanced else { return }
        // Next main-loop turn, after the content exists; no animation.
        DispatchQueue.main.async {
            scrollTrace.event("SCROLL_TO reason=advanced anchor=top")
            proxy.scrollTo(Self.advancedAnchor, anchor: .top)
        }
    }

    private var advancedContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ParentSmallButton(title: "重設入口活動（兒童 UAT）/ Reset entry activity (child UAT)",
                                  symbol: "arrow.counterclockwise",
                                  action: { model.resetEntryActivityForChildUAT() })
                ParentSmallButton(title: "開啟日誌資料夾 / Open logs folder",
                                  symbol: "folder",
                                  action: { model.openScopedPlayerLogsFolder() })
            }
            // D6: only the finder's own website data; the child player's store is untouched.
            ParentSmallButton(title: "清除搵片器資料（cookie）/ Clear finder data",
                              symbol: "globe",
                              action: { ParentFinderWebData.clear { model.noteFinderDataCleared() } })
            // Same confirmation as the top banner, next to the UAT buttons (no scrolling back).
            if let playbackMessage = model.playbackMessage {
                Text(playbackMessage)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ParentPerformanceRecordsBlock(model: model)
            if model.message != nil {
                ParentSmallButton(title: "清除簽證及重設儲存 / Clear visa and reset storage",
                                  symbol: "trash",
                                  fill: Color(hex: DesignTokens.Palette.fireTicket),
                                  action: { model.resetStorage() })
            }
            ParentLicenseFooter()
        }
        .padding(.top, 14)
    }

    // MARK: Pinned bottom bar — Return always visible

    private var bottomBar: some View {
        HStack(spacing: 16) {
            Button(action: { model.returnToChild() }) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 18, weight: .heavy))
                    ParentLabel("返回 Return", size: 20, weight: 900)
                }
                .padding(.horizontal, 26)
                .padding(.vertical, 10)
            }
            .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.mint),
                                           cornerRadius: 18, shadowDepth: 5, lineWidth: 3))
            .accessibilityLabel("返回 Return")

            Spacer()

            Text(Self.versionLabel)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.inkSoft)

            Button(action: { model.quitFromParent() }) {
                HStack(spacing: 6) {
                    Image(systemName: "power")
                    ParentLabel("離開程式 Quit", size: 14, weight: 800)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
            }
            .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.fireTicket),
                                           cornerRadius: 12, shadowDepth: 3, lineWidth: 3))
            .accessibilityLabel("離開程式 Quit app")
        }
        .padding(.horizontal, 28)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(
            Color(hex: DesignTokens.Palette.sand)
                .overlay(Rectangle().fill(Color.ink).frame(height: 3), alignment: .top)
                .ignoresSafeArea()
        )
    }
}

// MARK: - D10 performance records (v0.20.0) — parent-only, Advanced

/// Export, 「唔計呢段」 for recent sessions, and 「清除表現紀錄」. Plain VStack/HStack only:
/// no grid, no file I/O in `body` (all work happens in `AppModel` / `PerformanceRecorder`).
private struct ParentPerformanceRecordsBlock: View {
    @ObservedObject var model: AppModel
    @State private var confirmClear = false

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Asia/Hong_Kong")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ParentLabel("表現紀錄 / Performance records", size: 16, weight: 800)
            Text("只存喺呢部機，唔會上載，亦唔會入 GitHub。清除簽證唔會清走表現紀錄。 / Stored on this Mac only; never uploaded.")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                ParentSmallButton(title: "匯出表現 (CSV) / Export CSV",
                                  symbol: "square.and.arrow.up",
                                  action: { model.perfExport() })
                if confirmClear {
                    ParentSmallButton(title: "確定清除 / Clear",
                                      symbol: "trash",
                                      fill: Color(hex: DesignTokens.Palette.fireTicket),
                                      action: {
                                          confirmClear = false
                                          model.perfClear()
                                      })
                    ParentSmallButton(title: "取消 / Cancel",
                                      symbol: "xmark",
                                      action: { confirmClear = false })
                } else {
                    ParentSmallButton(title: "清除表現紀錄 / Clear records",
                                      symbol: "trash",
                                      action: { confirmClear = true })
                }
            }
            if confirmClear {
                // W5 (design §11): weekly PDFs in stats/ go too; copies already shared stay where they are.
                Text("清除所有表現紀錄？簽證同准許影片唔會變。" + WeeklyReportUILabels.clearNote.zh
                     + " / Clear all performance records? " + WeeklyReportUILabels.clearNote.en)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let status = model.perfStatusMessage {
                Text(status)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.inkSoft)
            }
            let sessions = Array(model.perfRecentSessions.prefix(3))
            if !sessions.isEmpty {
                ParentLabel("最近幾段（今次開機） / Recent sessions", size: 13, weight: 800, color: .inkSoft)
                ForEach(sessions) { summary in
                    sessionRow(summary)
                }
            }
        }
        .padding(.top, 4)
    }

    private func sessionRow(_ summary: PerfSessionSummary) -> some View {
        let excluded = model.perf.excludedSessions.contains(summary.id)
        let start = Self.timeFormatter.string(from: summary.start)
        let end = Self.timeFormatter.string(from: summary.end)
        let tested = summary.actors.contains(.parentUAT) || summary.actors.contains(.parentTestVisa)
        let line = "\(start)–\(end) · \(summary.rounds) 局 · \(summary.plays) 條片"
            + (tested ? " · 測試" : "")
            + (excluded ? " · 唔計" : "")
        return HStack(spacing: 10) {
            Text(line)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(excluded ? Color.inkSoft : Color.ink)
            Spacer(minLength: 8)
            ParentSmallButton(title: excluded ? "計返 / Count" : "唔計呢段 / Don't count",
                              symbol: excluded ? "arrow.uturn.backward" : "minus.circle",
                              action: { model.perfToggleSessionExcluded(summary.id) })
        }
    }
}

// MARK: - Building blocks

/// Canvas-font text for parent screens (wraps, unlike the one-line `CanvasText`).
struct ParentLabel: View {
    let text: String
    let size: CGFloat
    let weight: Int
    var color: Color = .ink

    init(_ text: String, size: CGFloat, weight: Int, color: Color = .ink) {
        self.text = text
        self.size = size
        self.weight = weight
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(CanvasFont.font(size: size, weight: weight))
            .foregroundStyle(color)
    }
}

struct ParentPill: View {
    let text: String
    let fill: Color

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(fill))
            .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 2))
    }
}

struct ParentBanner: View {
    let text: String
    let fill: Color
    var onDismiss: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(text)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Color.ink)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("關閉提示 Dismiss")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .modifier(ChunkyPanel(fill: fill, cornerRadius: 14, shadowDepth: 3, lineWidth: 3))
    }
}

/// Section heading (HK Trad big, English small) above a white chunky panel.
private struct ParentSection<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                ParentLabel(title, size: 22, weight: 900)
                ParentLabel(subtitle, size: 14, weight: 700, color: .inkSoft)
            }
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .modifier(ChunkyPanel(fill: .white, cornerRadius: 20, shadowDepth: 5, lineWidth: 3))
        }
    }
}

struct ParentActionButton: View {
    let title: String
    let subtitle: String
    let symbol: String
    let fill: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 20, weight: .heavy))
                VStack(alignment: .leading, spacing: 0) {
                    ParentLabel(title, size: 17, weight: 900)
                    ParentLabel(subtitle, size: 12, weight: 700, color: .inkSoft)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .buttonStyle(ChunkyButtonStyle(fill: fill, cornerRadius: 16, shadowDepth: 5, lineWidth: 3))
        .accessibilityLabel("\(title) \(subtitle)")
    }
}

/// Chunky small action button. Internal from build 79 so the letter picker reuses it (UX M1).
struct ParentSmallButton: View {
    let title: String
    let symbol: String
    var fill: Color = Color(hex: DesignTokens.Palette.paper)
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
        }
        .buttonStyle(ChunkyButtonStyle(fill: fill, cornerRadius: 12, shadowDepth: 3, lineWidth: 2))
    }
}

private struct ThemeChip: View {
    let pack: ThemePack
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(Color(rgb: pack.sand))
                    Circle().fill(Color(rgb: pack.accent)).padding(6)
                    Circle().strokeBorder(Color.ink, lineWidth: 2)
                }
                .frame(width: 28, height: 28)
                Text(pack.parentLabel)
                    .font(.system(size: 13, weight: selected ? .heavy : .semibold, design: .rounded))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color(hex: DesignTokens.Palette.mint))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .buttonStyle(ChunkyButtonStyle(
            fill: selected ? Color(hex: DesignTokens.Palette.sunnyPale) : Color(hex: DesignTokens.Palette.paper),
            cornerRadius: 14, shadowDepth: selected ? 2 : 4, lineWidth: selected ? 3 : 2
        ))
        .accessibilityLabel(pack.parentLabel)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// One allowlisted video: thumbnail + duration chip, title, Preview + Delete.
private struct AllowlistVideoCard: View {
    let video: ApprovedVideo
    let isPlaying: Bool
    /// D13: the card just added from the finder blinks (time-based, no animation).
    var isFlashing = false
    let onPlay: () -> Void
    let onDelete: () -> Void
    @State private var confirmDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 0.43.9, as the game card's well: a clear 16:9 box of the card's width, its height fixed from that width, is
            // the thumbnail's size, so the loading spinner, the failure icon or YouTube's 4:3 image cannot resize it.
            Color.clear
                .aspectRatio(16 / 9, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .fixedSize(horizontal: false, vertical: true)
                .overlay { AllowlistThumbnail(videoID: video.id) }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.ink, lineWidth: 2))
                .overlay(
                    Image(systemName: isPlaying ? "speaker.wave.2.fill" : "play.circle.fill")
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .shadow(color: .black.opacity(0.4), radius: 4)
                )
                .overlay(alignment: .bottomTrailing) {
                    Text(video.parentDurationLabel)
                        .font(.system(size: 12, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.black.opacity(0.75)))
                        .padding(8)
                        .help(video.hasPlayerDuration
                              ? "片長 / Length"
                              : "未知真實片長（觀看預算 \(Int(video.durationSeconds)) 秒） / Real length unknown (budget \(Int(video.durationSeconds)) s)")
                }
                .contentShape(Rectangle())
                .onTapGesture { onPlay() }
                .accessibilityElement()
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("試播 \(video.parentListTitle) / Preview")
                .accessibilityAction { onPlay() }

            Text(video.parentListTitle)
                .font(CanvasFont.font(size: 15, weight: 800))
                .foregroundStyle(Color.ink)
                .lineLimit(2, reservesSpace: true)
                .help(video.id)

            HStack(spacing: 10) {
                Button(action: onPlay) {
                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                        Text("試播 Preview")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(Color.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
                .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.sunny),
                                               cornerRadius: 12, shadowDepth: 3, lineWidth: 2))
                Spacer()
                Button { confirmDelete = true } label: {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                }
                .buttonStyle(ChunkyButtonStyle(fill: Color(hex: DesignTokens.Palette.fireTicketHeader),
                                               cornerRadius: 12, shadowDepth: 3, lineWidth: 2))
                .accessibilityLabel("移除 \(video.parentListTitle) / Remove")
                .confirmationDialog(
                    "移除呢條片？ / Remove this video?",
                    isPresented: $confirmDelete
                ) {
                    Button("移除 / Remove", role: .destructive, action: onDelete)
                    Button("取消 / Cancel", role: .cancel) {}
                } message: {
                    Text(video.parentListTitle)
                }
            }
        }
        .padding(12)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color(hex: DesignTokens.Palette.sunny), lineWidth: isFlashing ? 8 : 0)
                .padding(-6)
        )
        .modifier(ChunkyPanel(
            fill: isPlaying ? Color(hex: DesignTokens.Palette.sunnyPale) : Color(hex: DesignTokens.Palette.paper),
            cornerRadius: 18, shadowDepth: 5, lineWidth: 3
        ))
    }
}

/// Parent-only thumbnail: YouTube thumbnail CDN via AsyncImage (never child playback).
/// Network failure / invalid id → placeholder (never crash). Fills its frame.
struct AllowlistThumbnail: View {
    let videoID: String

    var body: some View {
        ZStack {
            Color(hex: DesignTokens.Palette.glass)
            if let url = YouTubeEmbedURL.thumbnailURL(videoID: videoID) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    case .empty:
                        ProgressView().controlSize(.small)
                    case .failure:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.ink, lineWidth: 2))
        .accessibilityLabel("預覽圖 / Preview")
    }

    private var placeholder: some View {
        Image(systemName: "play.rectangle.fill")
            .font(.system(size: 26))
            .foregroundStyle(Color.inkSoft)
    }
}

/// Parent-visible home-use + original-art license note (HK Trad + English).
/// Names third-party companies only here for non-affiliation clarity — never on the child path.
private struct ParentLicenseFooter: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("關於插圖／版權說明 / About artwork & license")
                .font(.system(size: 15, weight: .bold, design: .rounded))
            Text("本應用程式僅作家中教育用途。畫面上嘅插圖同友善車輛角色均為原創作品，並非任何第三方商標角色。本應用程式與 Takara Tomy、HIT Entertainment、Mattel 或其他玩具／動畫品牌無關，亦無授權關係。家中免責聲明並不授予使用第三方角色肖像嘅權利。")
                .font(.system(size: 13, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
            Text("This app is for home educational use. On-screen art and friendly vehicle characters are original works, not third-party trademark characters. Visa Games is not affiliated with Takara Tomy, HIT Entertainment, Mattel, or other toy/animation brands. A home-use disclaimer does not grant rights to use third-party character likenesses.")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Color.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.ink.opacity(0.05))
        )
        .accessibilityLabel("Artwork and license notice")
    }
}
