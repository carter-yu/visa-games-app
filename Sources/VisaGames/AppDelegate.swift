import AppKit
import Combine
import LocalAuthentication
import SwiftUI
import VisaCore

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var session: Session
    /// Not @Published (build 78): `tick()` decides whether a clock change must redraw.
    /// The child path redraws every tick as before; the plain parent settings page does
    /// not, so the whole page is no longer re-evaluated twice a second (snap HYPOTHESIS 2).
    private(set) var now = Date()
    /// Clock chip C1: `systemUptime` read once, at app start (`AppDelegate` builds the one AppModel before
    /// `app.run()`). The chip's bottom row counts from here: monotonic, so a wall-clock change cannot move it and Mac
    /// sleep is excluded; only a relaunch starts it again at 0 (design Q1).
    let launchUptime = ProcessInfo.processInfo.systemUptime
    @Published private(set) var message: String?
    @Published private(set) var authenticating = false
    @Published private(set) var themePaletteID: ThemePaletteID
    @Published private(set) var successFeedbackID: Int? = nil
    @Published private(set) var allowlist = VideoAllowlist()
    /// Which games each star may deal. UserDefaults, not the reward snapshot.
    @Published private(set) var gameAssignment = MissionGameAssignment.defaults
    /// Shown when the parent tries to turn off the last game on a star.
    @Published private(set) var gameAssignmentBanner: String?
    /// Build 78: the protected 「呢張遊戲票暫時玩唔到」 state (VisaCore `LetterTicketDesk`).
    @Published private(set) var letterTicketDesk = LetterTicketDesk()
    var unavailableLetterTicket: Bool { letterTicketDesk.unavailable }
    /// Hanzi H4: what the unavailable ticket could not deal, so its screen names the right settings.
    var unavailableTicketKinds: [ActivityKind] { letterTicketDesk.unavailableKinds }
    /// Playtest cover. Nil unless a parent is reviewing a game. Never a child round.
    @Published private(set) var playtestKind: ActivityKind?
    /// Card to mark sunny after 返回家長.
    @Published private(set) var playtestHighlightedKind: ActivityKind?
    @Published private(set) var playtestHintUsed = false
    @Published private(set) var playtestMissCount = 0
    @Published private(set) var playtestLastIncorrectID: String?
    @Published private(set) var playtestLastCorrectID: String?
    @Published private(set) var playtestCompleted = false
    /// Local fuel copy so the board gauge can be reviewed. Discarded. Starts at 5.
    @Published private(set) var playtestPendingMinutes = 5
    @Published private(set) var playtestStartingMinutes = 5
    @Published private(set) var playtestThinkRemaining = 0
    @Published private(set) var playtestFuelMessage: String?
    @Published private(set) var playtestSequenceTaps: [String] = []
    /// New UUID each playtest. Choice order is a function of this, not the catalog id.
    @Published private(set) var playtestChoiceDealSeed = ""
    /// v0.22.0: question tier of this playtest. Each 試玩 of a kind walks L1 → L2 → L3
    /// (memory only), so a parent can review every tier without a ticket.
    @Published private(set) var playtestLevel: ActivityLevel = .l1
    private var playtestNextLevel: [ActivityKind: ActivityLevel] = [:]
    /// Playtest copies of the generated questions. Never the child round's questions.
    private var playtestFindSameQuestion = ActivityCatalog.findSameQuestion()
    private var playtestCountQuestion = ActivityCatalog.countQuestion()
    /// v0.23.0 連一連 playtest board (never the child round's board).
    @Published private(set) var playtestLineMatchBoard = LineMatchBoard(question: ActivityCatalog.lineMatchQuestion())
    /// Guided 連一連 playtest board (nil when the playtest kind is free match / 自己配).
    @Published private(set) var playtestLineMatchGuidedBoard: LineMatchGuidedBoard?
    /// v0.25.0 畫線畫形 playtest board (nil unless the playtest kind is a shape-trace card).
    @Published private(set) var playtestShapeTraceBoard: ShapeTraceBoard?
    /// v0.28.0 一架一架數 playtest board (nil unless the playtest kind is a tap-count card).
    @Published private(set) var playtestTapCountBoard: TapCountBoard?
    @Published private(set) var playtestTapLetterBoard: TapLetterBoard?
    private var playtestThinkEndsAt: Date?
    var isParentPlaytest: Bool { playtestKind != nil && session.mode == .parent }
    var playtestChoicesLocked: Bool { playtestThinkEndsAt != nil || playtestCompleted }
    var playtestSequenceHintAssetID: String? {
        activityEvaluator.nextExpectedAssetID(
            question: sequenceQuestion,
            tappedSoFar: playtestSequenceTaps
        )
    }
    /// Parent-only draft for the allowlist text field (never shown on child path).
    @Published var parentVideoIDDraft = "" {
        didSet {
            if parentVideoIDDraft != oldValue { refreshParentDraftPreview() }
        }
    }
    /// Live paste status → preview card before Add (v0.12.0).
    @Published private(set) var parentDraftStatus: ParentAllowlistDraft = .empty
    /// oEmbed title for the pasted id (nil while fetching / unavailable).
    @Published private(set) var parentDraftTitle: String?
    @Published private(set) var isFetchingDraftTitle = false
    /// Parent-session cache so Add reuses the preview fetch instead of a second request.
    private var oEmbedTitleCache: [String: String] = [:]
    private var draftTitleTask: Task<Void, Never>?
    /// Optional advanced override — happy path uses oEmbed title (not required).
    @Published var parentVideoTitleDraft = ""
    /// Optional advanced override for D4 budget-fit seconds. Default 120 when empty/invalid.
    @Published var parentVideoDurationDraft = "120"
    @Published var showAllowlistAdvanced = false
    @Published private(set) var isFetchingAllowlistMetadata = false
    /// v0.27.0 (ADR 0016): full-page in-app YouTube finder over the parent view. Same window,
    /// same kiosk presentation; nothing in AppKit changes when it opens or closes.
    /// v0.27.1: finder flow (confirm card over the finder, stay after add, toast, undo, flash).
    @Published private(set) var parentFinder = ParentFinderState()
    var parentBrowserOpen: Bool { parentFinder.isOpen }
    /// D13: the list scrolls to and flashes this card after the finder closes.
    @Published private(set) var parentFlashVideoID: String?
    @Published private(set) var parentFlashUntil: Date?
    @Published private(set) var parentFlashRequest = 0
    /// 08: oEmbed embeddability of the draft id. Blocked → 加入 greyed out.
    @Published private(set) var parentDraftEmbedCheck: ParentEmbedCheck = .unknown
    private var embedCheckCache: [String: ParentEmbedCheck] = [:]
    /// Duration field value the confirm card started with (Update only after an edit).
    @Published private(set) var parentDraftDurationBaseline = "120"
    @Published private(set) var parentRecentSearches: [String] = []
    /// Length read from the YouTube page for the id handed over by the browser (D4 budget-fit).
    @Published private(set) var parentDraftPageDuration: (videoID: String, seconds: TimeInterval)?
    /// 試播 on the add card: the child's scoped player for a not-yet-added id (parent only).
    @Published private(set) var parentDraftTrialVideoID: String?
    @Published private(set) var activePlayVideoID: String? {
        didSet {
            // D10: every path that clears or swaps the player passes through here.
            if let oldValue, oldValue != activePlayVideoID { perfActivePlayCleared(oldValue) }
        }
    }
    /// Resume offset for the active child load (`start=`). Nil for fresh picks / parent preview.
    @Published private(set) var activePlayStartSeconds: TimeInterval?
    /// Last reported player position for the active child video (in-memory).
    private var lastKnownPlaybackSeconds: TimeInterval?
    @Published private(set) var playbackMessage: String?
    @Published private(set) var entryRetryMessage: String?
    @Published private(set) var entryHintUsed = false
    /// Incorrect taps this round; auto-hint at 2 (D7 assisted) after Think Pause when pending > 0.
    @Published private(set) var entryMissCount = 0
    @Published private(set) var lastIncorrectChoiceID: String? = nil
    @Published private(set) var lastCorrectChoiceID: String? = nil
    @Published private(set) var activityJustCompleted = false
    /// Pending visa minutes for this round (starts at chosen 5/10/15; halved on each miss; floor 0).
    @Published private(set) var pendingAwardMinutes = 0
    /// Ticket minutes when the round opened (fuel gauge denominator).
    @Published private(set) var roundStartingMinutes = 0
    /// Absolute end of the current Think Pause; nil when choices are unlocked.
    private var thinkPauseEndsAt: Date? = nil
    /// Whole seconds remaining on Think Pause (UI countdown). 0 = unlocked.
    @Published private(set) var thinkPauseRemainingSeconds = 0
    /// Earned minutes frozen at success (stamp/watch/road). Stars stay as difficulty chosen.
    @Published private(set) var earnedAwardMinutes = 0
    /// Soft status line after fuel-halve (cleared when pause ends or round resets).
    @Published private(set) var fuelFeedbackMessage: String? = nil
    /// Choices locked during Think Pause (mash ignored).
    var choicesLocked: Bool { thinkPauseEndsAt != nil }
    /// Board 3 stamp gate — visa already running; Go reveals watch UI.
    @Published private(set) var awaitingDeparture = false
    /// Board 5 park-and-sleep after visa expiry.
    @Published private(set) var showTimesUp = false
    @Published private(set) var timesUpTicket: MissionTicket? = nil
    /// v0.21.1: YouTube blocked this embed — show the child board, then picker / Time's up.
    @Published private(set) var showProviderBlocked = false
    /// Videos that failed the bot-check this visa (hidden on the picker).
    @Published private(set) var providerBlockedUnavailableIDs: Set<String> = []
    /// Sticky parent banner after a bot-check (cleared on dismiss / return).
    @Published private(set) var providerBlockedParentHint: String? = nil
    private var providerBlockedState = ProviderBlockedPolicy.CreditState()
    private var providerBlockedLoadStartedAt: Date?
    /// Skip board 5 when the child leaves play early (empty allowlist return).
    private var suppressNextTimesUp = false
    private var almostHomeSpoken = false
    private var playVisaTotalSeconds: TimeInterval = 0
    @Published private(set) var taskRoundOpen = false
    @Published private(set) var selectedStars: Int?
    @Published private(set) var activeActivityKind: ActivityKind?
    var targetVisaMinutes: Int? { selectedStars.flatMap { ChildDifficulty(rawValue: $0) }?.minutes }
    private var roundCompletionID: String?
    private var twoPictureQuestion = ActivityCatalog.twoPictureQuestion()
    private var findSameQuestion = ActivityCatalog.findSameQuestion()
    private var countQuestion = ActivityCatalog.countQuestion()
    /// v0.23.0 連一連 child board: question + unjudged / locked lines + eraser (VisaCore rules).
    @Published private(set) var lineMatchBoard = LineMatchBoard(question: ActivityCatalog.lineMatchQuestion())
    /// Parent 連一連 settings (tolerance, category weights). UserDefaults, not the snapshot.
    @Published private(set) var lineMatchSettings = LineMatchSettings.defaults
    /// Parent-only line when a weight change is refused (last category on).
    @Published private(set) var lineMatchSettingsBanner: String?
    /// Gentle line under the 連一連 board (start from green / not all joined / try Done). Never a miss.
    @Published private(set) var lineMatchNotice: SpokenPrompt?
    private let lineMatchSettingsStore = LineMatchSettingsStore()
    /// Guided 連一連 child board (沿路送 / 沿路過橋). Nil = free match (自己配).
    /// The question is also on `lineMatchBoard`, so prompts / deal facts read one place.
    @Published private(set) var lineMatchGuidedBoard: LineMatchGuidedBoard?
    /// v0.25.0 畫線畫形 child board (畫直線 / 畫形狀 · 跟虛線). Nil on every other kind.
    @Published private(set) var shapeTraceBoard: ShapeTraceBoard?
    /// 畫形狀設定 (shared by the shape-trace cards). UserDefaults, not the snapshot.
    @Published private(set) var shapeTraceSettings = ShapeTraceSettings.defaults
    @Published private(set) var shapeTraceSettingsBanner: String?
    /// Gentle line under the 畫線畫形 board (wrong start / reverse / 停). Never a miss.
    @Published private(set) var shapeTraceNotice: SpokenPrompt?
    /// D11: which cards a parent has played through in 試玩 (stars stay grey until then).
    @Published private(set) var parentPlaytestLog = ParentPlaytestLog()
    private let shapeTraceSettingsStore = ShapeTraceSettingsStore()
    private let parentPlaytestLogStore = ParentPlaytestLogStore()
    /// Strokes ("shape.stroke") whose off-path hint was already spoken (once per stroke).
    private var shapeTraceHintSpoken: Set<String> = []
    /// 畫直線・四方 (0.42.0): the child's board and its guidance record (nil on every other kind), the 試玩 copies, the
    /// card's own settings and 識咗 (never 畫形狀設定's, never another card's), the held finish and the gentle lines.
    @Published private(set) var orientedLineBoard: OrientedLineBoard?
    @Published private(set) var orientedLineGuide: OrientedLineGuideTally?
    @Published private(set) var playtestOrientedLineBoard: OrientedLineBoard?
    @Published private(set) var playtestOrientedLineGuide: OrientedLineGuideTally?
    @Published private(set) var orientedLineSettings = OrientedLineSettings.defaults
    @Published private(set) var orientedLineProgress = OrientedLineGuideProgress()
    /// 「改咗線款，建議試玩」 after a 線形 or 方向 change, until this card's next finished 試玩.
    @Published private(set) var orientedLineAdvisory = false
    /// Every line just said for this card, shown as it is said (`orientedLineSay`); the board hides it once F moves.
    @Published private(set) var orientedLineCaption: OrientedLineCaption?
    private let orientedLineSettingsStore = OrientedLineSettingsStore()
    private let orientedLineProgressStore = OrientedLineGuideProgressStore()
    /// A child round that came due under parent controls, held for its deal until Return (C6: this card only).
    private var orientedLineFinishHold = ChildFinishHold()
    /// Help lines already said on each lane's current line (each at most once a line); the child's and a 試玩's apart.
    private var orientedLineSpoken = OrientedLineSpokenLines()
    /// 貓貓天平 (0.43.0): the child's board and the 試玩's (nil on every other kind), 天平設定 (shared by the six cards), the
    /// family's last 3 targets, the held finish, and the generation that drops a board check of an older round.
    @Published private(set) var catBalanceBoard: CatBalanceBoard?
    @Published private(set) var playtestCatBalanceBoard: CatBalanceBoard?
    @Published private(set) var catBalanceSettings = CatBalanceSettingsStore().load()
    private let catBalanceSettingsStore = CatBalanceSettingsStore()
    private var catBalanceRecentTargets: [Int] = []
    private var catBalanceFinishHold = ChildFinishHold()
    private var catBalanceCheckGeneration = 0
    /// 0.43.1: the lane's minutes just before a wrong 確認 halved them (the Think Pause card's 「15 → 7」).
    @Published private(set) var catBalanceFuelBefore = 0
    /// 椰子糖車車迷宮 (ADR 0027; three cards since UAT round 1): the child's board and the 試玩's (nil on every other kind),
    /// 迷宮設定, when the lane's round began (the coach's quiet time), the routes and themes already dealt (saved, so a
    /// relaunch never repeats the last route or theme), the held finish and when each line was last said (each at most
    /// once in `GardenMazeCoach.lineCooldownSeconds`).
    @Published private(set) var gardenMazeBoard: GardenMazeBoard?
    @Published private(set) var playtestGardenMazeBoard: GardenMazeBoard?
    @Published private(set) var gardenMazeSettings = GardenMazeSettingsStore().load()
    @Published private(set) var gardenMazeRoundStart: Double = 0
    private let gardenMazeSettingsStore = GardenMazeSettingsStore()
    private let gardenMazeHistoryStore = GardenMazeHistoryStore()
    private var gardenMazeHistory = GardenMazeHistoryStore().load()
    private var gardenMazeFinishHold = ChildFinishHold()
    private var gardenMazeLinesSaid: [String: Double] = [:]
    /// 椰子糖貼紙拼圖 (sticker puzzle design, Slice 1): the child's board and the 試玩's (nil on every other kind), 貼紙設定
    /// (shared by the three cards), when the lane's round began (the coach's quiet time), the scene bag the three cards
    /// share (saved, so a relaunch never repeats the last outline), the held finish and when each line was last said (each
    /// at most once in `StickerPuzzleCoach.lineCooldownSeconds`). The scenes are `StickerPuzzleScenes.catalog`.
    @Published private(set) var stickerPuzzleBoard: StickerPuzzleBoard?
    @Published private(set) var playtestStickerPuzzleBoard: StickerPuzzleBoard?
    @Published private(set) var stickerPuzzleSettings = StickerPuzzleSettingsStore().load()
    @Published private(set) var stickerPuzzleRoundStart: Double = 0
    private let stickerPuzzleSettingsStore = StickerPuzzleSettingsStore()
    private let stickerPuzzleHistoryStore = StickerPuzzleHistoryStore()
    private var stickerPuzzleHistory = StickerPuzzleHistoryStore().load()
    private var stickerPuzzleFinishHold = ChildFinishHold()
    private var stickerPuzzleLinesSaid: [String: Double] = [:]
    /// v0.28.0 一架一架數 child board (點一點 / 數完畫 / 揀啱數). Nil on every other kind.
    @Published private(set) var tapCountBoard: TapCountBoard?
    @Published private(set) var tapLetterWriteRound: TapLetterWriteRound?
    @Published private(set) var tapLetterWriteGuide = "none"
    @Published private(set) var tapLetterWriteDemoStartedAt: Double = 0
    @Published private(set) var tapLetterGuideRun: TapCountGuideRun?
    private var tapLetterGuideSpeechGeneration = 0
    private var letterWriteProgress = LetterWriteProgressStore().load()
    private var tapLetterCuspSpoken = false
    private var tapLetterGlanceReason: StrokeOrderProgress.GlanceReason?
    @Published private(set) var tapLetterBoard: TapLetterBoard?
    @Published private(set) var tapLetterBubble: String?
    private var tapLetterBubbleGeneration = 0
    @Published private(set) var tapLetterCelebrating = false
    @Published private(set) var tapLetterStrokeReveal: StrokeOrderReveal?
    @Published private(set) var tapLetterPlaqueNudge = false
    @Published private(set) var tapLetterFuelBefore = 0
    private var tapLetterSettings = TapLetterSettingsStore().load()
    @Published private var letterSelectionLoad = LetterSelectionSettingsStore().load()
    /// One parent visit's letter editor inputs (bank + history), built off main. Reset on
    /// parent entry/exit so a later visit sees new child history.
    private var parentLetterResources = VersionedLoadCache<LetterPickerResources, @MainActor (LetterPickerResources) -> Void>()
    /// Bumped when performance records change under an open letter editor (clear / 唔計呢段 /
    /// 計返); the editor reloads its history snapshot and keeps the draft.
    @Published private(set) var letterResourcesRevision = 0
    private var letterSelectionSchedule = LetterSelectionScheduleStore().load()
    private var previewLetterSchedule: LetterSelectionSchedule?
    private var previewLetterProgress: LetterProgress?
    private var previewLetterDecks: LetterWordDecks?
    private var previewLetterRoundIndex: Int?
    private var previewLetterWriteProgress: LetterWriteProgress?
    private var previewStrokeOrderProgress: StrokeOrderProgress?
    private var tapLetterProgress = LetterProgressStore().load()
    private var tapLetterDecks = LetterWordDecksStore().load()
    private var tapLetterRoundIndex = LetterRoundIndexStore().load()
    private var tapLetterLastActionAt = Date().timeIntervalSinceReferenceDate
    private var tapLetterRoundStart = Date().timeIntervalSinceReferenceDate
    private var tapLetterIdleSpoken = false
    private var tapLetterPenaltyPending = false
    /// Hanzi H2 中文字 · 翻字卡 board (child round / playtest) and its transient state. Nil on every other kind.
    @Published private(set) var tapHanziBoard: TapHanziBoard?
    @Published private(set) var playtestTapHanziBoard: TapHanziBoard?
    @Published private(set) var tapHanziBubble: String?
    private var tapHanziBubbleGeneration = 0
    @Published private(set) var tapHanziCelebrating = false
    @Published private(set) var tapHanziStrokeReveal: StrokeOrderReveal?
    @Published private(set) var tapHanziPlaqueNudge = false
    @Published private(set) var tapHanziFuelBefore = 0
    private var tapHanziPenaltyPending = false
    private var tapHanziLastActionAt = Date().timeIntervalSinceReferenceDate
    private var tapHanziRoundStart = Date().timeIntervalSinceReferenceDate
    private var tapHanziIdleSpoken = false
    /// A child find that came due under parent controls, held for its round until Return (`ChildFinishHold`).
    private var tapHanziFinishHold = ChildFinishHold()
    /// The bundled pack and its find copy, loaded on first use. Nil keeps both Hanzi kinds off every ticket.
    private lazy var hanziPack: HanziPack? = try? HanziPack.loadBundled()
    private lazy var hanziCopy: HanziFindCopy? = hanziPack.flatMap(HanziFindCopy.init(pack:))
    /// Hanzi H1 stores: settings (廣東話語音 ON since Carter's 2026-11-13 override of D4; 粵拼 OFF, D4), recognition
    /// progress, cue decks, round index and writing progress. Since H4 the parent's 中文字設定 saves the settings
    /// (`saveHanziSettings`).
    @Published private(set) var hanziSettings = HanziTapSettingsStore().load()
    private var hanziProgress = HanziProgressStore().load()
    private var hanziDecks = HanziCueDecksStore().load()
    private var hanziRoundIndex = HanziRoundIndexStore().load()
    private var hanziWriteProgress = HanziWriteProgressStore().load()
    /// A parent's 試玩 rounds advance these copies, never the child's Hanzi stores; dropped on leaving parent.
    private var previewHanziProgress: HanziProgress?
    private var previewHanziDecks: HanziCueDecks?
    private var previewHanziRoundIndex: Int?
    private var previewHanziWriteProgress: HanziWriteProgress?
    /// Hanzi H3 中文字 · 搵完寫 write round per lane (child round / playtest): nil until that lane's find is complete.
    @Published private(set) var tapHanziWriteRound: TapHanziWriteRound?
    @Published private(set) var playtestTapHanziWriteRound: TapHanziWriteRound?
    @Published private(set) var tapHanziWriteBubble: HanziWriteLine?
    private var tapHanziWriteBubbleGeneration = 0
    private var tapHanziGuideSpeechGeneration = 0
    // patterns-sorting P1 (0.41.0 / 91): 分類 · 邊個唔同類 and the shared 分類設定.
    @Published private(set) var oddOneOutBoard: OddOneOutBoard?
    @Published private(set) var playtestOddOneOutBoard: OddOneOutBoard?
    @Published private(set) var sortSettings = SortSettingsStore().load()
    @Published private(set) var sortSettingsNotice: String?
    /// The automatic read-through each lane's deal got (`read_through`, decided at deal, design §5.2).
    private var oddOneOutReadThrough = false
    private var playtestOddOneOutReadThrough = false
    private var patternSortProgress = PatternSortProgressStore().load()
    /// Design §5.7: speech only. Every cancel (parent entry included) and every new deal bumps it; the deal seed keys
    /// the board, the reveal, the stamp, the hold and the release, and parent entry never changes that.
    private var patternSortSpeechGeneration = 0
    /// One reveal per lane: the child's holds at parent entry; the playtest's never holds and never touches the child's.
    private var childReveal = RoundReveal(lane: .child)
    private var playtestReveal = RoundReveal(lane: .playtest)
    @Published private(set) var oddOneOutCursor = ReadThroughCursor()
    @Published private(set) var oddOneOutTransientLine: PatternSortLine?
    private var oddOneOutBubbleGeneration = 0
    /// A new wrong card's 0.6 s wait, per lane and deal (astra R2): a 試玩's never blocks the child's board.
    private var oddOneOutPendingMiss = BoardPendingMiss()
    private var oddOneOutLastActionAt = Date().timeIntervalSinceReferenceDate
    private var oddOneOutIdleSpoken = false
    private lazy var hanziWriteCopy: HanziWriteCopy? = hanziPack.flatMap(HanziWriteCopy.init(pack:))
    /// 數字設定 (shared by the 3 tap-count cards). UserDefaults, not the snapshot.
    @Published private(set) var tapCountSettings = TapCountSettings.defaults
    /// Gentle line in the tap-count tray (未揀車喎 / wrong start / 試吓撳 OK). Never a miss.
    @Published private(set) var tapCountNotice: SpokenPrompt?
    /// Fuel before the latest ★★★ halving, for the Think Pause card 「15 → 7 分鐘」.
    @Published private(set) var tapCountFuelBefore = 0
    private let tapCountSettingsStore = TapCountSettingsStore()
    /// Last numerals dealt (memory only; the next deal avoids the last 3, design D3).
    private var tapCountRecentTargets: [Int] = []
    private var tapCountLastScene: TapCountScene?
    /// Strokes whose off-path hint was already spoken (once per stroke).
    private var tapCountTraceHintSpoken: Set<String> = []
    /// Model clock when the current tap-count board appeared (idle nudge / reprompt base).
    private var tapCountRoundStart: Double = 0
    /// v0.30.0 識咗 per numeral (2 clean traces in a row). UserDefaults; a failed save never blocks.
    @Published private(set) var tapCountGuideProgress = TapCountGuideProgress()
    private let tapCountGuideProgressStore = TapCountGuideProgressStore()
    /// v0.31.0 筆順動畫: glances left after 識咗 and the last trace day per numeral (UserDefaults, best effort).
    private(set) var strokeOrderProgress = StrokeOrderProgress()
    private let strokeOrderProgressStore = StrokeOrderProgressStore()
    /// The guidance line in the voice bubble beside the trace board (cue / hop / stall), until a time.
    @Published private(set) var tapCountGuideBubble: TapCountGuideBubble?
    /// Bumped to cancel the demo lines still scheduled (a touch ended the demo, a new round).
    private var tapCountGuideSpeechGeneration = 0
    /// Rows whose off-road hint was already spoken (at most once per road).
    private var guidedHintSpokenRows: Set<Int> = []
    /// Tags + fields of the 完成 being evaluated (consumed by the answer record).
    private var pendingAnswerRecord: (tags: [String], fields: [String: PerfValue])?
    /// v0.22.0: last generated item per kind (memory only). The next deal of that kind avoids it.
    private var lastDealtItem: [ActivityKind: String] = [:]
    /// 0.43.2 「唔好連住同一款」: the game family (`ticketGameFamily`) of the last child ticket dealt; memory only, so a
    /// relaunch forgets it. The next ticket skips that family while another is eligible; 試玩 never reads or writes it.
    private var lastDealtTicketFamily: String?
    private var sequenceQuestion = ActivityCatalog.sequenceQuestion()
    private var halfMatchQuestion = ActivityCatalog.halfMatchQuestion()
    private var shapeCousinQuestion = ActivityCatalog.shapeCousinQuestion()
    private var capacityCompareQuestion = ActivityCatalog.capacityCompareQuestion()
    private var moreFewerQuestion = ActivityCatalog.moreFewerQuestion()
    private var shadowMatchQuestion = ActivityCatalog.shadowMatchQuestion()
    private var emptyBayQuestion = ActivityCatalog.emptyBayQuestion()
    @Published private(set) var sequenceTappedAssetIDs: [String] = []
    /// New UUID each child round (`selectDifficulty`). Not the catalog completion id.
    @Published private(set) var choiceDealSeed = ""
    /// Video-picker visit. Minted when the picker is entered, not in `body` or `onAppear`
    /// (those can run again on the 0.5s `tick()` refresh). Not UserDefaults.
    @Published private(set) var videoPickerOrderSeed = ""
    /// 「出發！」 bay. Minted when the stamp gate opens. Stable until the child taps.
    @Published private(set) var departureDockSeed = ""
    /// 「再揀車票」 bay. Minted when Time's up is shown. Not `choiceDealSeed`
    /// (`resetTaskRound()` clears that seed on the same transition).
    @Published private(set) var timesUpDockSeed = ""
    private let activityEvaluator = ActivityEvaluator()
    /// Canvas guide voice (interim zh-HK system voice, ADR 0007). Also drives activity prompts.
    private let guideVoice = SystemSpeechPrompt()
    private var activityAudio: ActivityAudioPrompting { guideVoice }
    private let store: SnapshotStore
    private let themeStore = ThemePreferenceStore()
    private let allowlistStore = VideoAllowlistStore()
    private let gameAssignmentStore = MissionGameAssignmentStore()
    private let shuffleStore = VideoPlaybackShuffleStore()
    private var playbackShuffle = VideoPlaybackShuffle()
    private var nextFeedbackID = 0
    /// Load failure only (state.json unreadable). Save failures never set this (v0.21.4).
    private var storageFailed = false
    /// Parent-only banner: saves are queued in memory and retried. Never gates the child.
    @Published private(set) var storageSaveWarning: String? = nil
    private lazy var resilientStore = ResilientSnapshotStore { [store] snapshot in try store.save(snapshot) }
    private var authentication: LAContext?
    private var parentDeadline: Date?
    private let parentAccessSeconds: TimeInterval = 600
    /// Not assigned by AppDelegate since v0.21.5 (ADR 0011): kiosk presentation is constant.
    /// Any future AppKit work hung here must be coalesced and deferred with
    /// `DispatchQueue.main.async`, never run inside the model mutation.
    var changed: (() -> Void)?
    /// D10 performance records (v0.20.0). Local, parent-only, never blocks the child flow.
    let perf = PerformanceRecorder()
    /// Parent banner only: 「表現紀錄未能儲存（唔影響小朋友玩）」.
    @Published private(set) var perfWriteFailed = false
    /// Why the next player clear happens (consumed by `perfActivePlayCleared`).
    private var pendingVideoStopReason: PerfVideoStopReason?
    /// Source of the next `playAllowlisted` start (pick / continue). Nil → preview or legacy.
    private var pendingVideoStartSource: String?
    /// Why the next visa end happens (consumed in `update(_:)`).
    private var pendingVisaEndReason: String?
    /// Parent-only status line for export / clear.
    @Published var perfStatusMessage: String?
    /// v0.21 表現 report (parent-only). Computed off-main when the segment opens / 更新.
    @Published private(set) var perfReview: PerfReviewState = .idle
    @Published private(set) var perfReviewWindow: PerfReportWindow = .days30
    private var perfReviewGeneration = 0
    /// W5 每週報告 (ADR 0025): the 表現 row's weeks and make state (parent-only).
    @Published private(set) var weeklyPanel = WeeklyReportPanel()
    private lazy var weeklyReport = WeeklyReportCoordinator(recorder: perf)
    /// Convoy tap context for the answer being evaluated (step, expected asset, tapped before).
    private var pendingSequenceContext: (step: Int, expected: String?, tappedSoFar: [String])?

    init() {
        themePaletteID = ThemePreferenceStore().load()
        allowlist = VideoAllowlistStore().load()
        parentRecentSearches = UserDefaults.standard.stringArray(forKey: ParentYouTubeBrowser.recentSearchesKey) ?? []
        // 0.44.1: stars and 試玩 records saved for the one 椰子糖車車迷宮 card of 0.43.9–0.44.0 move to its three cards, once.
        for line in GardenMazeLegacy.migrate(defaults: .standard) { VisaGamesLog.append(line) }
        gameAssignment = MissionGameAssignmentStore().load()
        lineMatchSettings = LineMatchSettingsStore().load()
        shapeTraceSettings = ShapeTraceSettingsStore().load()
        // 畫直線・四方: its own stores only (C3, C4); nothing is read from 畫直線 · 熱身 or another card.
        orientedLineSettings = OrientedLineSettingsStore().load()
        orientedLineProgress = OrientedLineGuideProgressStore().load()
        tapCountSettings = TapCountSettingsStore().load()
        tapCountGuideProgress = TapCountGuideProgressStore().load()
        strokeOrderProgress = StrokeOrderProgressStore().load()
        parentPlaytestLog = ParentPlaytestLogStore().load()
        playbackShuffle = VideoPlaybackShuffleStore().load()
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        store = SnapshotStore(url: directory.appendingPathComponent("VisaGames/state.json"))
        do {
            session = Session(snapshot: try store.load(), now: Date())
        } catch {
            session = Session(snapshot: Snapshot(configured: true), now: Date())
            storageFailed = true
            message = "儲存資料有問題，請家長處理。 / Storage needs parent attention."
            VisaGamesLog.append("storage load FAILED — 載入失敗 storageFailed=true")
        }
        perf.contextProvider = { [weak self] in
            guard let self else { return PerfRecorderContext(mode: .lock, isPlaytest: false) }
            return PerfRecorderContext(mode: self.session.mode, isPlaytest: self.isParentPlaytest)
        }
        perf.onWriteFailed = { [weak self] in self?.perfWriteFailed = true }
        // Build 78: parse the bundled letter bank once, off main, before the first deal or parent visit.
        DispatchQueue.global(qos: .utility).async { _ = try? LetterWordBankCache.bundled.load() }
        weeklyReport.onChange = { [weak self] panel in self?.weeklyPanel = panel }
        weeklyReport.canReveal = { [weak self] in self?.session.mode == .parent }
        perf.launch(
            recoveredPlay: session.mode == .play,
            visaEndsAt: session.snapshot.endsAt,
            allowlistIDs: allowlist.videos.map(\.id),
            assignment: gameAssignment
        )
        // Durable endsAt can resume into .play while selectedStars is still nil → legacyShell.
        recoverPlayPresentationAfterLaunch()
    }

    /// Cold start mid-visa: restore stars/timer so canvas Picker/Watch/TimesUp can show.
    private func recoverPlayPresentationAfterLaunch() {
        guard session.mode == .play else { return }
        if selectedStars == nil {
            let records = session.snapshot.reward?.successRecords ?? []
            let inferred = records.reversed()
                .compactMap { PlayPresentation.stars(fromAwardedSeconds: $0.awardedSeconds) }
                .first
            selectedStars = inferred ?? ChildDifficulty.easy.rawValue
        }
        if playVisaTotalSeconds <= 0 {
            playVisaTotalSeconds = ChildDifficulty(rawValue: selectedStars ?? 1)?.seconds ?? ChildDifficulty.easy.seconds
        }
        // Stamp gate is in-memory; resume past it so the child picks (or watches) again.
        awaitingDeparture = false
        mintVideoPickerOrderIfRouteIsPicker(entry: "recovered")
        VisaGamesLog.append(
            "recoverPlayPresentation — 恢復遊玩 stars=\(selectedStars ?? -1) total=\(playVisaTotalSeconds) allowlist=\(allowlist.videos.count)"
        )
    }

    /// v0.21.4: log + parent-only banner; never touches routing or the child path.
    private func noteSaveOutcome(_ outcome: ResilientSnapshotStore.Outcome, context: String) {
        switch outcome {
        case .saved:
            break
        case .recovered:
            storageSaveWarning = nil
            VisaGamesLog.append("storage save recovered — 儲存回復 ctx=\(context)")
        case .queued(let error):
            storageSaveWarning = "未能儲存（已記喺記憶體，會自動再試；小朋友可以照玩）。 / Save failed — kept in memory, retrying."
            VisaGamesLog.append(
                "storage save FAILED — 儲存失敗 (queued, child continues) ctx=\(context) n=\(resilientStore.consecutiveFailures) error=\(error)"
            )
        }
    }

    func update(_ action: (inout Session) -> Void) {
        var next = session
        action(&next)
        if next.snapshot != session.snapshot {
            noteSaveOutcome(resilientStore.commit(next.snapshot), context: "update")
        }
        let visaEnded = session.snapshot.endsAt != nil && next.snapshot.endsAt == nil
        let incompleteToSave: IncompletePlayback? = {
            guard visaEnded, session.mode == .play || next.mode == .lock,
                  let id = activePlayVideoID,
                  let position = lastKnownPlaybackSeconds,
                  IncompletePlaybackPolicy.shouldSaveOnStop(
                    isChildPlay: true,
                    reason: .sessionExpired,
                    positionSeconds: position
                  ) else { return nil }
            return IncompletePlayback.make(videoID: id, positionSeconds: position)
        }()
        // Build 78: an unchanged session is not reassigned, so an idle tick does not
        // publish (the 76 log showed `PUBLISH session from=parent to=parent` every 0.5 s).
        if next != session {
            if session.mode == .parent || next.mode == .parent {
                ParentScrollDiagnostics.record("PUBLISH session from=\(session.mode) to=\(next.mode) snapshotChanged=\(next.snapshot != session.snapshot)")
            }
            session = next
        }
        if let incompleteToSave {
            // Persist cursor before clearing the in-memory player (visa tick expiry bypasses stopScopedPlayback).
            var stamped = session
            stamped.replaceLastIncomplete(incompleteToSave)
            session = stamped
            noteSaveOutcome(resilientStore.commit(stamped.snapshot), context: "resume")
            VisaGamesLog.append(
                "resume save — 簽證到期記進度 id=\(incompleteToSave.videoID) at=\(Int(incompleteToSave.positionSeconds))s"
            )
        }
        if visaEnded {
            awaitingDeparture = false
            almostHomeSpoken = false
            if pendingVideoStopReason == nil { pendingVideoStopReason = .visaExpired }
            activePlayVideoID = nil
            pendingVideoStopReason = nil
            perf.visaEnded(reason: pendingVisaEndReason ?? "expired")
            pendingVisaEndReason = nil
            activePlayStartSeconds = nil
            lastKnownPlaybackSeconds = nil
            let ticket = resolvedPlayTicket
            if suppressNextTimesUp {
                suppressNextTimesUp = false
                showTimesUp = false
                timesUpTicket = nil
            } else {
                timesUpTicket = ticket
                // New bay only when Time's up appears. A later tick must not move it.
                if !showTimesUp {
                    timesUpDockSeed = UUID().uuidString
                }
                showTimesUp = true
                guideVoice.speak(.timesUp(for: ticket))
            }
            resetTaskRound()
        }
        changed?()
    }

    func tick() {
        let tracingParent = session.mode == .parent
        let current = Date()
        let uatBefore = (on: perfUATOn, minutes: perfUATMinutesLeft)
        let publishClock = clockTickNeedsRedraw(at: current)
        if tracingParent {
            ParentScrollDiagnostics.record("TICK begin publish=\(publishClock ? "now" : "none") parentRemaining=\(parentAutoLockRemaining ?? 0) playtest=\(playtestKind != nil) browser=\(parentBrowserOpen)")
        }
        defer {
            if tracingParent { ParentScrollDiagnostics.record("TICK end mode=\(session.mode)") }
        }
        if publishClock { objectWillChange.send() }
        now = current
        advanceThinkPauseIfNeeded(now: current)
        advancePlaytestThinkPauseIfNeeded(now: current)
        tapCountIdleCheck(now: current.timeIntervalSinceReferenceDate)
        tapLetterIdleCheck(now: current.timeIntervalSinceReferenceDate)
        tapHanziIdleCheck(now: current.timeIntervalSinceReferenceDate)
        tapHanziWriteTick(now: current.timeIntervalSinceReferenceDate)
        oddOneOutIdleCheck(now: current.timeIntervalSinceReferenceDate)
        catBalanceTick(now: current.timeIntervalSinceReferenceDate)
        if let outcome = resilientStore.retryIfDue(now: current) {
            noteSaveOutcome(outcome, context: "retry")
        }
        let modeBefore = session.mode
        update { $0.tick(now: current) }
        if session.mode != modeBefore {
            VisaGamesLog.append("mode change — 模式變更 \(modeBefore) → \(session.mode) via tick")
            logShellBranch(context: "tick")
        }
        if let parentDeadline, current >= parentDeadline { returnToChild(reason: "auto_lock") }
        perf.tick(now: current)
        // The 🧪 badge/button read the clock: redraw once when it expires or its minute changes.
        if !publishClock, perfUATOn != uatBefore.on || perfUATMinutesLeft != uatBefore.minutes {
            objectWillChange.send()
        }
        if session.mode == .play, !awaitingDeparture, let endsAt = session.snapshot.endsAt {
            let progress = RoadTimerProgress.from(endsAt: endsAt, totalSeconds: playVisaTotalSeconds, now: current)
            if progress.almostHome, !almostHomeSpoken {
                almostHomeSpoken = true
                guideVoice.speak(.almostHome)
            }
        }
        if let id = activePlayVideoID {
            let decision = PlaybackPolicy().evaluateContinue(
                remainingViewingBudgetSeconds: remainingViewingBudget(at: current),
                sessionEndsAt: session.snapshot.endsAt,
                now: current
            )
            if !decision.allowed, let reason = decision.stopReason {
                stopScopedPlayback(reason: reason)
                _ = id
            }
        }
    }

    /// Whether this tick's new `now` must redraw. Child modes, the parent playtest cover and
    /// the parent finder draw from `now` (visa/road timers, think pauses, demos, toasts,
    /// auto-lock label): always. The plain parent settings page reads `now` only for the
    /// 2.5 s 加咗 card flash (and 🧪 minutes, handled in `tick`).
    private func clockTickNeedsRedraw(at date: Date) -> Bool {
        ParentClockRedraw.needed(isParent: session.mode == .parent, playtest: playtestKind != nil,
                                 browserOpen: parentBrowserOpen, flashUntil: parentFlashUntil,
                                 previous: now, current: date)
    }

    func unlock() {
        guard !authenticating, session.mode != .parent else { return }
        let context = LAContext()
        context.localizedCancelTitle = "取消 / Cancel"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            message = "請先設定 Mac 登入密碼。 / Configure Mac authentication first."
            return
        }
        authentication = context
        authenticating = true
        Task { @MainActor in
            let success = (try? await context.evaluatePolicy(.deviceOwnerAuthentication,
                localizedReason: "開啟家長設定 / Open parent controls")) == true
            guard authentication === context else { return }
            authenticating = false
            authentication = nil
            guard success else {
                message = "未能確認家長身份。 / Parent authentication cancelled or failed."
                return
            }
            enterParentAfterAuthentication()
        }
    }

    /// The LAContext success branch. The debug soak hook is the only other caller (ADR 0011).
    private func enterParentAfterAuthentication() {
        // patterns-sorting (design §5.7 step 5): a revealing 邊個唔同類 round is held for its own deal first, before
        // speech stops and before the mode changes, so no end event or deadline can stamp under parent controls.
        childReveal.enterParent()
        ParentScrollDiagnostics.record("PARENT enter authenticated")
        resetParentLetterResources()
        recoverLetterTicket(.parentEntered)
        parentDeadline = Date().addingTimeInterval(parentAccessSeconds)
        if !storageFailed { message = nil }
        guideVoice.stop()
        // A Hanzi write demo's scheduled beat lines belong to the child's lane: drop them, not just the current one.
        tapHanziGuideSpeechGeneration += 1
        // Speech only: the deal seed stays (design §5.7).
        patternSortSpeechGeneration += 1
        let modeBeforeParent = session.mode
        // The player is torn down under parent controls: close the child play first.
        perf.endPlay(reason: .parentUnlock, resumeSaved: false)
        update { $0.enterParent(authenticated: true, now: Date()) }
        perf.parentEntered(fromMode: modeBeforeParent)
        VisaGamesLog.append("mode → parent — 進入家長模式")
        logShellBranch(context: "enterParent")
    }

    /// Debug soak only (ADR 0011): enter parent without LAContext. No-op unless the launch
    /// environment opted in; called only from AppDelegate's soak timer, never from a view.
    func soakEnterParent() {
        guard KioskSoak.isEnabled else { return }
        guard !authenticating, session.mode != .parent else { return }
        VisaGamesLog.append("soak — enter parent (auth bypassed, soak only)")
        enterParentAfterAuthentication()
    }

    func returnToChild(reason: String = "return") {
        if session.mode == .parent { ParentScrollDiagnostics.record("PARENT leave reason=\(reason)") }
        resetParentLetterResources()
        // The child gets the depot again; the next ticket re-checks eligibility.
        recoverLetterTicket(.returnedToChild)
        providerBlockedParentHint = nil
        parentFinder = ParentFinderState()
        parentDraftTrialVideoID = nil
        // W5: a weekly PDF still being made stops here; nothing is revealed over the kiosk.
        weeklyReport.cancel()
        // Auto-lock, sleep, and Return all come through here. Drop a playtest
        // before leaveParent so it cannot resume as a child round.
        discardPlaytestCover(reason: "leaveParent")
        clearLetterPreview()
        clearHanziPreview()
        let beforeMode = session.mode
        if beforeMode == .parent {
            // An inline 試播 preview (if any) ends with parent controls.
            perf.endPlay(reason: .previewStopped, resumeSaved: false)
        }
        let beforeEntry = isEntryActivityCompleted
        authentication?.invalidate()
        authentication = nil
        authenticating = false
        parentDeadline = nil
        update { $0.leaveParent(now: Date()) }
        if beforeMode == .parent { perf.parentLeft(reason: reason, toMode: session.mode) }
        // Drop parent preview if we are no longer in play with a valid policy.
        pendingVideoStopReason = .previewStopped
        if session.mode != .play {
            activePlayVideoID = nil
        } else if let id = activePlayVideoID {
            let decision = PlaybackPolicy().evaluateStart(
                videoID: id,
                allowlist: allowlist,
                remainingViewingBudgetSeconds: remainingViewingBudget(at: Date()),
                sessionEndsAt: session.snapshot.endsAt,
                now: Date()
            )
            if !decision.allowed {
                activePlayVideoID = nil
            } else if beforeMode == .parent {
                // Watch is rebuilt after parent controls: the same id loads again from its start offset.
                perfVideoStarted(id: id, source: "after_parent")
            }
        }
        pendingVideoStopReason = nil
        VisaGamesLog.append(
            "returnToChild — 返回兒童 beforeMode=\(beforeMode) afterMode=\(session.mode) entryBefore=\(beforeEntry) entryAfter=\(isEntryActivityCompleted) rewardNil=\(session.snapshot.reward == nil)"
        )
        logShellBranch(context: "returnToChild")
        // Last, in the child lock: a Hanzi find that came due under parent controls stamps now, once.
        finishHeldTapHanziFind()
        // A 畫直線・四方 round finished under parent controls: once, for the same open deal (C6). Only one card's round
        // is open at a time, so its place beside the 邊個唔同類 release does not matter.
        finishHeldOrientedLineRound()
        // A 貓貓天平 round that finished under parent controls: once, for the same open deal (one open round at a time).
        finishHeldCatBalanceRound()
        // A 椰子糖車車迷宮 round that arrived under parent controls: the same.
        finishHeldGardenMazeRound()
        // A 椰子糖貼紙拼圖 picture finished under parent controls: the same.
        finishHeldStickerPuzzleRound()
        // And a 邊個唔同類 reveal held at parent entry: once, for the same open deal (design §5.7 step 6).
        finishHeldOddOneOutReveal()
    }

    func setup() {
        guard !storageFailed else { return }
        update { $0.completeSetup() }
    }

    func grant() {
        guard !storageFailed else { return }
        let modeBeforeGrant = session.mode
        update { $0.grant(seconds: 60, now: Date()) }
        guard session.mode == .play else { return }
        if modeBeforeGrant == .parent {
            clearLetterPreview()
            clearHanziPreview()
            resetParentLetterResources()
            recoverLetterTicket(.testVisa)
            // 測試一分鐘簽證 leaves parent controls straight into play (no returnToChild).
            weeklyReport.cancel()
            perf.endPlay(reason: .previewStopped, resumeSaved: false)
            perf.abandonRound(reason: "test_visa")
            perf.parentLeft(reason: "test_visa", toMode: session.mode)
        }
        // Parent test visa has no activity ticket — keep canvas (picker), never legacyShell.
        if selectedStars == nil {
            selectedStars = ChildDifficulty.easy.rawValue
        }
        playVisaTotalSeconds = 60
        awaitingDeparture = false
        pendingVideoStopReason = .previewStopped
        activePlayVideoID = nil
        pendingVideoStopReason = nil
        showTimesUp = false
        perf.visaStarted(id: "test-\(UUID().uuidString)", source: .parentTest, seconds: 60,
                         endsAt: session.snapshot.endsAt, stars: nil)
        // D10: give the test visa its own picker visit (deck order is per visit, as for 出發).
        mintVideoPickerOrderIfRouteIsPicker(entry: "test_visa")
        VisaGamesLog.append("grant — 測試一分鐘簽證 canvasPlay stars=\(selectedStars ?? -1)")
        logShellBranch(context: "grant")
    }

    func selectTheme(_ palette: ThemePaletteID) {
        guard session.mode == .parent else { return }
        themeStore.save(palette)
        themePaletteID = palette
    }

    func triggerSuccessFeedback() {
        guard session.mode == .lock || session.mode == .play else { return }
        nextFeedbackID += 1
        let id = nextFeedbackID
        successFeedbackID = id
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            if successFeedbackID == id { successFeedbackID = nil }
        }
    }

    private var budgetCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    func remainingViewingBudget(at date: Date) -> TimeInterval {
        guard let state = session.snapshot.reward else { return 0 }
        var ledger = RewardLedger(state: state)
        ledger.normalizeAfterLoad(now: date, calendar: budgetCalendar)
        return ledger.availableViewingSeconds(now: date, calendar: budgetCalendar)
    }

    /// Whether the first entry activity has unlocked today's / current ledger entry flag.
    var isEntryActivityCompleted: Bool {
        session.snapshot.reward?.entryActivityCompleted == true
    }

    /// Storage needs a parent: child screens then show a visible Parent button, not only the corner.
    var needsParentAttention: Bool { storageFailed }

    /// Board 1 bubble: speak (or replay) the depot line in Cantonese.
    func speakDepotPrompt() {
        guard session.mode == .lock, !taskRoundOpen else { return }
        guideVoice.speak(.depotPickTicket)
    }

    func guideSpeakStamped() {
        // The stamp's appearance and its replay both come here: 分類 cards keep 分類設定's 廣東話語音 (astra R2).
        guard PatternSortHelp.speaksStamp(activeActivityKind, sortAudio: sortSettings.audioEnabled) else { return }
        if activeActivityKind?.isTapLetterFamily == true { tapLetterSpeak("stamp", "Stamped!") }
        else if activeActivityKind?.isTapHanziFamily == true { tapHanziSpeak("stamp", SpokenPrompt.stamped.traditionalChinese) }
        else { guideVoice.speak(.stamped) }
    }
    func guideSpeakEmptyAllowlist() { guideVoice.speak(.emptyAllowlist) }
    func guideSpeakPickVideo() { guideVoice.speak(.pickVideo) }
    func guideSpeakResumeChoice() { guideVoice.speak(.resumeChoiceKeepWatching) }
    func guideSpeakResumeChoiceOrPick() { guideVoice.speak(.resumeChoiceOrPick) }

    /// Full allowlist in this visit's order. Pure function of `videoPickerOrderSeed`,
    /// so a shell refresh does not roll the cards.
    var pickerVideosInVisitOrder: [ApprovedVideo] {
        let ordered = VideoPickerDeck.ordered(allowlist.videos, seed: videoPickerOrderSeed)
        guard !providerBlockedUnavailableIDs.isEmpty else { return ordered }
        return ordered.filter { !providerBlockedUnavailableIDs.contains($0.id) }
    }

    private func mintVideoPickerOrderSeed(entry: String) {
        videoPickerOrderSeed = UUID().uuidString
        let now = Date()
        perf.pickerVisit(
            visit: videoPickerOrderSeed,
            entry: entry,
            deck: pickerVideosInVisitOrder.map(\.id),
            visaLeft: session.remaining(at: now),
            budgetLeft: remainingViewingBudget(at: now)
        )
    }

    /// D10: the picker reports each page it draws (no visual change).
    func videoPickerPageShown(page: Int, via: String) {
        guard session.mode == .play else { return }
        let now = Date()
        perf.pageShown(
            visit: videoPickerOrderSeed,
            deck: pickerVideosInVisitOrder.map(\.id),
            page: page,
            via: via,
            visaLeft: session.remaining(at: now),
            budgetLeft: remainingViewingBudget(at: now)
        )
    }

    /// New deck only when the route actually lands on the picker.
    private func mintVideoPickerOrderIfRouteIsPicker(entry: String) {
        let route = PlayStageRoute.route(
            awaitingDeparture: awaitingDeparture,
            allowlistCount: allowlist.videos.count,
            activeVideoID: activePlayVideoID,
            hasResumeCandidate: resumeCandidate != nil
        )
        if route == .videoPicker {
            mintVideoPickerOrderSeed(entry: entry)
        }
    }

    /// Board 4 prelude: child sees preview cards of allowlisted videos (Holiday P0).
    func videoPickerOpened() {
        if let candidate = resumeCandidate, session.mode == .play {
            perf.resumeOffered(video: candidate.videoID, position: candidate.positionSeconds, surface: "picker_banner")
        }
        let resume = resumeCandidate.map { "\($0.videoID)@\(Int($0.positionSeconds))s" } ?? "nil"
        VisaGamesLog.append(
            "videoPicker open — 揀片 allowlistCount=\(allowlist.videos.count) viewing=\(remainingViewingBudget(at: Date())) resume=\(resume)"
        )
    }

    /// Incomplete cursor still on the allowlist → show Continue on the picker.
    var resumeCandidate: IncompletePlayback? {
        IncompletePlaybackPolicy.shouldOfferContinue(
            incomplete: session.snapshot.lastIncomplete,
            allowlistContainsID: { allowlist.contains(id: $0) }
        )
    }

    /// Child tapped 繼續睇 — resume same id from saved position (does not clear cursor yet).
    func continueIncompleteVideo() {
        guard session.mode == .play, !awaitingDeparture,
              let candidate = resumeCandidate else { return }
        VisaGamesLog.append(
            "resume continue — 繼續睇 id=\(candidate.videoID) at=\(Int(candidate.positionSeconds))s"
        )
        activePlayStartSeconds = candidate.positionSeconds
        lastKnownPlaybackSeconds = candidate.positionSeconds
        perf.resumeUsed(video: candidate.videoID, position: candidate.positionSeconds, choice: "continue")
        pendingVideoStartSource = "continue"
        let decision = playAllowlisted(id: candidate.videoID)
        pendingVideoStartSource = nil
        if activePlayVideoID == nil {
            activePlayStartSeconds = nil
            VisaGamesLog.append(
                "resume continue rejected — 未能播放 id=\(candidate.videoID) message=\(playbackMessage ?? "nil")"
            )
            if let reason = decision.stopReason,
               VideoEndRouting.afterPlaybackStopped(reason: reason, isChildPlay: true) == .timesUp {
                finishPlayVisaToTimesUp(reason: "continueRejected-\(reason.rawValue)")
            }
        }
    }

    /// Resume Choice Right 「揀片睇」— clear incomplete cursor immediately (Carter 2026-10-02 lock),
    /// then land on VideoPicker (no mint Continue banner; cursor already gone).
    func pickOtherFromResumeChoice() {
        guard session.mode == .play, !awaitingDeparture else { return }
        VisaGamesLog.append("resumeChoice pickOther — 揀片睇 clearCursor=immediate")
        if let candidate = resumeCandidate {
            perf.resumeUsed(video: candidate.videoID, position: candidate.positionSeconds, choice: "pick_other")
        }
        clearLastIncomplete(reason: "resumeChoicePickOther")
        activePlayVideoID = nil
        activePlayStartSeconds = nil
        lastKnownPlaybackSeconds = nil
        playbackMessage = nil
        // 「揀片睇」enters the picker. Mint here, not in the view's onAppear.
        mintVideoPickerOrderIfRouteIsPicker(entry: "resume_pick_other")
        logShellBranch(context: "resumeChoicePickOther")
    }

    func resumeChoiceOpened() {
        if let candidate = resumeCandidate, session.mode == .play {
            perf.resumeOffered(video: candidate.videoID, position: candidate.positionSeconds, surface: "resume_choice")
        }
        let resume = resumeCandidate.map { "\($0.videoID)@\(Int($0.positionSeconds))s" } ?? "nil"
        VisaGamesLog.append(
            "resumeChoice open — 繼續定揀片 resume=\(resume) allowlistCount=\(allowlist.videos.count)"
        )
    }

    func notePlaybackCurrentTime(videoID: String, seconds: TimeInterval) {
        guard activePlayVideoID == videoID,
              seconds.isFinite, seconds > 0 else { return }
        if session.mode == .play {
            lastKnownPlaybackSeconds = seconds
            perf.playSample(video: videoID, seconds: seconds)
        }
        noteProviderPlaybackProgress()
    }

    /// Log reason → design §5.5 `resume_cleared.reason`.
    private static func perfResumeClearReason(_ reason: String) -> String {
        switch reason {
        case "resumeChoicePickOther": return "resume_choice_pick_other"
        case "pickOther": return "pick_other"
        case "allowlistRemove": return "allowlist_removed"
        case "ended": return "ended"
        default: return reason
        }
    }

    private func clearLastIncomplete(reason: String) {
        guard let cleared = session.snapshot.lastIncomplete else { return }
        perf.resumeCleared(video: cleared.videoID, position: cleared.positionSeconds,
                           reason: Self.perfResumeClearReason(reason))
        update { $0.replaceLastIncomplete(nil) }
        VisaGamesLog.append("resume clear — 清進度 reason=\(reason)")
    }

    private func persistLastIncomplete(videoID: String, positionSeconds: TimeInterval, reason: String) {
        guard let cursor = IncompletePlayback.make(videoID: videoID, positionSeconds: positionSeconds) else {
            return
        }
        update { $0.replaceLastIncomplete(cursor) }
        VisaGamesLog.append(
            "resume save — 記進度 id=\(cursor.videoID) at=\(Int(cursor.positionSeconds))s reason=\(reason)"
        )
    }

    /// Child tapped a preview card. Same D8 allowlist gate as every other start.
    /// Any card pick clears the resume cursor and starts from the beginning.
    func pickVideo(id: String) {
        guard session.mode == .play, !awaitingDeparture else { return }
        VisaGamesLog.append("videoPicker pick — 揀咗 id=\(id)")
        perf.pickTapped(visit: videoPickerOrderSeed, video: id, deck: pickerVideosInVisitOrder.map(\.id))
        clearLastIncomplete(reason: "pickOther")
        activePlayStartSeconds = nil
        lastKnownPlaybackSeconds = nil
        pendingVideoStartSource = "pick"
        let decision = playAllowlisted(id: id)
        pendingVideoStartSource = nil
        if activePlayVideoID == nil {
            perf.pickRefused(reason: decision.stopReason?.rawValue)
            VisaGamesLog.append("videoPicker pick rejected — 未能播放 id=\(id) message=\(playbackMessage ?? "nil")")
            // Dead budget on the picker (e.g. day rollover) → Time's up, not a stuck picker.
            if let reason = decision.stopReason,
               VideoEndRouting.afterPlaybackStopped(reason: reason, isChildPlay: true) == .timesUp {
                finishPlayVisaToTimesUp(reason: "pickRejected-\(reason.rawValue)")
            }
        }
    }
    func guideSpeakTimesUp() {
        if let ticket = timesUpTicket {
            guideVoice.speak(.timesUp(for: ticket))
        } else {
            guideVoice.speak(.timesUpPark)
        }
    }

    var currentTwoPictureQuestion: TwoPictureQuestion { twoPictureQuestion }
    var currentFindSameQuestion: FindSameQuestion { findSameQuestion }
    var currentCountQuestion: CountQuestion { countQuestion }
    var currentPlaytestFindSameQuestion: FindSameQuestion { playtestFindSameQuestion }
    var currentPlaytestCountQuestion: CountQuestion { playtestCountQuestion }
    var currentSequenceQuestion: SequenceQuestion { sequenceQuestion }
    var currentHalfMatchQuestion: HalfMatchQuestion { halfMatchQuestion }
    var currentShapeCousinQuestion: ShapeCousinQuestion { shapeCousinQuestion }
    var currentCapacityCompareQuestion: CapacityCompareQuestion { capacityCompareQuestion }
    var currentMoreFewerQuestion: MoreFewerQuestion { moreFewerQuestion }
    var currentShadowMatchQuestion: ShadowMatchQuestion { shadowMatchQuestion }
    var currentEmptyBayQuestion: EmptyBayQuestion { emptyBayQuestion }

    func selectDifficulty(stars: Int) {
        guard session.mode == .lock, !taskRoundOpen,
              let difficulty = ChildDifficulty(rawValue: stars) else { return }
        let assigned = gameAssignment.pool(for: difficulty)
        let pool = eligibleLetterTicketPool(eligibleHanziTicketPool(assigned))
        // Build 78: `LetterTicketDesk` picks the kind and deals the only fallible payload (a
        // letter board; since build 83 also a Hanzi board) before any round state changes; only
        // `.ready` touches the round. H4: it also keeps what could not be dealt, for the unavailable screen.
        // 0.43.2: it skips the family of the last ticket dealt while another family is eligible.
        var desk = letterTicketDesk
        let ticketSeed = UUID().uuidString
        let outcome: LetterTicketDesk.Outcome<TicketBoard> = desk.prepare(pool: pool, filtered: assigned.filter { !pool.contains($0) }, avoidingFamily: lastDealtTicketFamily, seed: ticketSeed) { kind in
            kind.isTapHanziFamily
                ? makeTapHanziBoard(seed: ticketSeed, kind: kind, playtest: false).map(TicketBoard.hanzi)
                : makeTapLetterBoard(seed: ticketSeed, kind: kind, playtest: false).map(TicketBoard.letter)
        }
        letterTicketDesk = desk
        guard case .ready(let seed, let kind, let preparedLetterBoard) = outcome else {
            if case .unavailable(let reason) = outcome {
                VisaGamesLog.append("letter ticket unavailable — 遊戲票暫時玩唔到 \(reason) stars=\(stars) load=\(letterSelectionLoad.logName)")
            }
            return
        }
        guideVoice.stop()
        resetTaskRound()
        selectedStars = stars
        roundCompletionID = seed
        choiceDealSeed = seed
        activeActivityKind = kind
        // D1 (v0.22.0): the ticket's stars are also the question tier for generated kinds.
        let level = ActivityLevel(difficulty)
        twoPictureQuestion = ActivityCatalog.twoPictureQuestion()
        findSameQuestion = ActivityCatalog.findSameQuestion(
            seed: seed, level: level, avoidingItem: lastDealtItem[.findTheSame])
        countQuestion = ActivityCatalog.countQuestion(
            seed: seed, level: level, avoidingItem: lastDealtItem[.countVehicles])
        let lineMatchQuestion: LineMatchQuestion
        if let deal = kind.lineMatchDeal(missionLevel: level) {
            lineMatchQuestion = ActivityCatalog.lineMatchQuestion(
                seed: seed, level: deal.level, avoidingItem: lastDealtItem[kind], settings: lineMatchSettings,
                mode: deal.mode)
        } else {
            lineMatchQuestion = ActivityCatalog.lineMatchQuestion()
        }
        lineMatchBoard = LineMatchBoard(question: lineMatchQuestion, tolerance: lineMatchSettings.tolerance)
        lineMatchGuidedBoard = lineMatchQuestion.isGuided
            ? LineMatchGuidedBoard(question: lineMatchQuestion, tolerance: lineMatchSettings.tolerance) : nil
        guidedHintSpokenRows = []
        lineMatchNotice = nil
        shapeTraceBoard = kind.isShapeTraceFamily ? makeShapeTraceBoard(
            seed: seed, kind: kind, avoidingItem: lastDealtItem[kind]) : nil
        shapeTraceHintSpoken = []
        shapeTraceNotice = nil
        // 畫直線・四方: dealt from its own settings; the question keeps them as the round's snapshot.
        orientedLineBoard = kind == .traceOrientedLines
            ? makeOrientedLineBoard(seed: seed, avoidingItem: lastDealtItem[kind]) : nil
        orientedLineGuide = orientedLineBoard.map { OrientedLineGuideTally(question: $0.question) }
        resetOrientedLineTransient(lane: .child)
        tapCountBoard = kind.isTapCountFamily ? makeTapCountBoard(
            seed: seed, kind: kind, avoidingItem: lastDealtItem[kind]) : nil
        // 貓貓天平: dealt from 天平設定 and the family's last 3 targets; the board keeps its own round.
        catBalanceBoard = kind.isCatBalanceFamily ? makeCatBalanceBoard(
            seed: seed, kind: kind, avoidingItem: lastDealtItem[kind]) : nil
        // 椰子糖車車迷宮: the card's car game from the ticket star's bank, never its last route or the last theme again.
        gardenMazeBoard = kind.isGardenMazeFamily
            ? makeGardenMazeBoard(seed: seed, kind: kind, level: level, avoidingItem: lastDealtItem[kind]) : nil
        // 椰子糖貼紙拼圖: the card at the ticket star's tier, the next scene of the shared bag, never its last item again.
        stickerPuzzleBoard = kind.isStickerPuzzleFamily
            ? makeStickerPuzzleBoard(seed: seed, kind: kind, level: level, avoidingItem: lastDealtItem[kind]) : nil
        tapLetterBoard = preparedLetterBoard?.letter
        tapHanziBoard = preparedLetterBoard?.hanzi
        tapHanziWriteRound = nil
        resetTapHanziTransient()
        // patterns-sorting P1: 邊個唔同類 deals on the child's ladder step; its read-through is fixed here.
        oddOneOutBoard = kind == .oddOneOut ? makeOddOneOutBoard(seed: seed, level: level, playtest: false) : nil
        resetOddOneOutTransient(lane: .child)
        tapLetterWriteRound = kind == .tapLetterWrite ? tapLetterBoard.map { TapLetterWriteRound(deal: $0.deal) } : nil
        tapLetterGuideRun = nil
        tapLetterGuideSpeechGeneration += 1
        tapLetterCuspSpoken = false
        tapLetterBubble = nil
        tapLetterCelebrating = false
        tapLetterStrokeReveal = nil
        tapLetterPlaqueNudge = false
        tapLetterLastActionAt = Date().timeIntervalSinceReferenceDate
        tapLetterRoundStart = tapLetterLastActionAt
        tapLetterIdleSpoken = false
        tapLetterPenaltyPending = false
        resetTapCountTransient()
        sequenceQuestion = ActivityCatalog.sequenceQuestion()
        halfMatchQuestion = ActivityCatalog.halfMatchQuestion()
        shapeCousinQuestion = ActivityCatalog.shapeCousinQuestion()
        capacityCompareQuestion = ActivityCatalog.capacityCompareQuestion()
        moreFewerQuestion = ActivityCatalog.moreFewerQuestion()
        shadowMatchQuestion = ActivityCatalog.shadowMatchQuestion()
        emptyBayQuestion = ActivityCatalog.emptyBayQuestion()
        sequenceTappedAssetIDs = []
        pendingAwardMinutes = difficulty.minutes
        roundStartingMinutes = difficulty.minutes
        earnedAwardMinutes = 0
        fuelFeedbackMessage = nil
        clearThinkPause()
        taskRoundOpen = true
        let facts = dealFacts(kind: kind, seed: seed, findSame: findSameQuestion, count: countQuestion,
                              lineMatch: lineMatchBoard.question, shapeTrace: shapeTraceBoard, tapCount: tapCountBoard,
                              orientedLine: orientedLineBoard, catBalance: catBalanceBoard)
        if QuestionGeneration.isGenerated(kind) { lastDealtItem[kind] = facts.item }
        lastDealtTicketFamily = kind.ticketGameFamily
        noteTapCountDealt(tapCountBoard)
        noteCatBalanceDealt(catBalanceBoard)
        noteGardenMazeDealt(gardenMazeBoard)
        noteStickerPuzzleDealt(stickerPuzzleBoard)
        perf.roundDealt(round: seed, kind: kind, stars: stars, pendingStart: difficulty.minutes, pool: pool,
                        facts: facts)
        if kind == .traceOrientedLines { orientedLineStartLine(playtest: false, lead: Self.orientedLineFirstLineLead) }
        VisaGamesLog.append("selectDifficulty — 選擇難度 stars=\(stars) kind=\(kind.rawValue) level=\(level.code) item=\(facts.item) seed=\(seed) pendingMin=\(pendingAwardMinutes) pool=\(pool.count)")
    }

    private func resetTaskRound() {
        // D10: a round still open here was left without an answer (specific reasons are logged earlier).
        perf.abandonRound(reason: "round_reset")
        taskRoundOpen = false
        selectedStars = nil
        roundCompletionID = nil
        activeActivityKind = nil
        entryHintUsed = false
        entryMissCount = 0
        lastIncorrectChoiceID = nil
        lastCorrectChoiceID = nil
        activityJustCompleted = false
        entryRetryMessage = nil
        pendingAwardMinutes = 0
        roundStartingMinutes = 0
        earnedAwardMinutes = 0
        fuelFeedbackMessage = nil
        clearThinkPause()
        // Keep activePlayVideoID / awaitingDeparture under caller's control during play.
        playbackMessage = nil
        successFeedbackID = nil
        sequenceTappedAssetIDs = []
        choiceDealSeed = ""
        tapLetterBoard = nil
        tapLetterWriteRound = nil
        tapLetterBubble = nil
        tapHanziBoard = nil
        tapHanziWriteRound = nil
        tapHanziBubble = nil
        tapHanziFinishHold.drop()
        // 畫直線・四方: a held finish goes with its round; a late finish callback of the old deal does nothing.
        orientedLineFinishHold.drop()
        // 貓貓天平: the same for its held finish; a scheduled board check of the old round does nothing.
        catBalanceFinishHold.drop()
        catBalanceBoard = nil
        catBalanceCheckGeneration += 1
        // 椰子糖車車迷宮: its held finish goes with its round; a late finish callback of the old deal does nothing.
        gardenMazeFinishHold.drop()
        gardenMazeBoard = nil
        // 椰子糖貼紙拼圖: the same for its held finish and its round.
        stickerPuzzleFinishHold.drop()
        stickerPuzzleBoard = nil
        // patterns-sorting: the round's reveal and any hold go with it; late events of the old deal do nothing.
        oddOneOutBoard = nil
        childReveal.reset()
        patternSortSpeechGeneration += 1
        oddOneOutCursor.reset()
        oddOneOutTransientLine = nil
        oddOneOutPendingMiss.drop(lane: .child)
    }

    func useEntryHint() {
        guard session.mode == .lock, taskRoundOpen, let kind = activeActivityKind else { return }
        guard !choicesLocked else { return }
        entryHintUsed = true
        entryRetryMessage = hintText(for: kind, findSame: findSameQuestion, count: countQuestion)
    }

    /// Generated questions carry their own hint (it names the vehicle / the detail to check).
    private func hintText(for kind: ActivityKind, findSame: FindSameQuestion, count: CountQuestion) -> String {
        switch kind {
        case .findTheSame: return findSame.hintTraditionalChinese
        case .countVehicles: return count.hintTraditionalChinese
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:
            return lineMatchBoard.question.hintTraditionalChinese
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree:
            return ShapeTraceCopy.hint
        case .tapCountAll, .tapCountTrace, .tapCountPick:
            return TapCountCopy.hint
        case .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish:
            return TapCountEnglishCopy.hint
        default: return ActivityCatalog.hintTraditionalChinese(for: kind)
        }
    }

    /// Performance facts of the question actually dealt (item, slots, gen, level, tags).
    private func dealFacts(kind: ActivityKind, seed: String, findSame: FindSameQuestion,
                           count: CountQuestion, lineMatch: LineMatchQuestion,
                           shapeTrace: ShapeTraceBoard? = nil, tapCount: TapCountBoard? = nil,
                           orientedLine: OrientedLineBoard? = nil, catBalance: CatBalanceBoard? = nil) -> PerfDealFacts {
        switch kind {
        case .findTheSame: return PerfChoiceCatalog.facts(findSame: findSame, seed: seed)
        case .countVehicles: return PerfChoiceCatalog.facts(count: count, seed: seed)
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:
            return PerfChoiceCatalog.facts(lineMatch: lineMatch, settings: lineMatchSettings)
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree:
            let board = shapeTrace ?? ShapeTraceBoard(question: ShapeTraceGenerator.reference(kind: kind))
            return PerfChoiceCatalog.facts(shapeTrace: board.question, settings: shapeTraceSettings,
                                           tolerance: board.tolerance)
        case .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish:
            let question = tapCount?.question ?? TapCountGenerator.reference(kind: kind)
            return PerfChoiceCatalog.facts(tapCount: question, settings: tapCountSettings,
                                           tolerance: tapCountTolerance, recentTargets: tapCountRecentTargets)
        case .tapLetterAll, .tapLetterWrite:
            return tapLetterFacts(currentTapLetterBoard)
        case .tapHanziAll, .tapHanziWrite:
            return tapHanziFacts(currentTapHanziBoard)
        case .oddOneOut:
            return oddOneOutFacts()
        case .traceOrientedLines:
            // The dealt question carries the round's own snapshot (線形, 方向, 畫線提示, 寬容度).
            return PerfChoiceCatalog.facts(orientedLines: orientedLine?.question ?? OrientedLineGenerator.reference)
        case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
             .catBalanceAddEnglish:
            // The dealt round, 天平設定 as dealt, and the family's last 3 targets before it.
            return PerfChoiceCatalog.facts(catBalance: catBalance?.question ?? CatBalanceGenerator.reference(kind: kind),
                                           settings: catBalanceSettings, recentTargets: catBalanceRecentTargets)
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery:
            // The lane's dealt round: car game, route, bank, mirror, theme and 英文數數.
            return gardenMazeFacts(currentGardenMazeBoard, kind: kind)
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge:
            // The lane's dealt round: card, scene, variant, pieces, the cut and the 貼紙設定 snapshot.
            return stickerPuzzleFacts(currentStickerPuzzleBoard, kind: kind)
        default: return PerfChoiceCatalog.facts(kind: kind, seed: seed)
        }
    }

    func speakEntryPrompt() {
        guard session.mode == .lock, taskRoundOpen, let kind = activeActivityKind else { return }
        dispatchSpokenPrompt(kind: kind, playtest: false)
    }

    private func dispatchSpokenPrompt(kind: ActivityKind, playtest: Bool) {
        switch kind {
        case .twoPictureChoose:
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: twoPictureQuestion.promptTraditionalChinese,
                               en: twoPictureQuestion.promptEnglish)
        case .findTheSame:
            let q = playtest ? playtestFindSameQuestion : findSameQuestion
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: q.promptTraditionalChinese, en: q.promptEnglish)
        case .countVehicles:
            let q = playtest ? playtestCountQuestion : countQuestion
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: q.promptTraditionalChinese, en: q.promptEnglish)
        case .sequenceShortToLong:
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: sequenceQuestion.promptTraditionalChinese,
                               en: sequenceQuestion.promptEnglish)
        case .halfMatch:
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: halfMatchQuestion.promptTraditionalChinese,
                               en: halfMatchQuestion.promptEnglish)
        case .shapeCousin:
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: shapeCousinQuestion.promptTraditionalChinese,
                               en: shapeCousinQuestion.promptEnglish)
        case .capacityCompare:
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: capacityCompareQuestion.promptTraditionalChinese,
                               en: capacityCompareQuestion.promptEnglish)
        case .moreFewer:
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: moreFewerQuestion.promptTraditionalChinese,
                               en: moreFewerQuestion.promptEnglish)
        case .shadowMatch:
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: shadowMatchQuestion.promptTraditionalChinese,
                               en: shadowMatchQuestion.promptEnglish)
        case .emptyBay:
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: emptyBayQuestion.promptTraditionalChinese,
                               en: emptyBayQuestion.promptEnglish)
        case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:
            let q = playtest ? playtestLineMatchBoard.question : lineMatchBoard.question
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: q.promptTraditionalChinese, en: q.promptEnglish)
        case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree:
            let q = playtest ? (playtestShapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)) : (shapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind))
            speakGenericPrompt(kind: kind, playtest: playtest,
                               zh: q.promptTraditionalChinese, en: q.promptEnglish)
        case .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish:
            speakTapCountPrompt()
            return
        case .tapLetterAll, .tapLetterWrite:
            speakTapLetterPrompt()
            return
        case .tapHanziAll, .tapHanziWrite:
            // Shown as text; spoken only with 廣東話語音 on (ON by default since Carter's 2026-11-13 override of D4).
            speakTapHanziPrompt()
            return
        case .oddOneOut:
            // The queued path with stable keys, only with 分類設定's 廣東話語音 on (design §5.4).
            speakOddOneOutPrompt()
            return
        case .patternNext, .patternMake, .sortGarages:
            // No board yet (P2, P5, P4): never dealt.
            return
        case .traceOrientedLines:
            // The header line, then the current line's demo lines or start words.
            speakOrientedLinePrompt(playtest: playtest)
            return
        case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
             .catBalanceAddEnglish:
            // The round's opening line (it names the numeral or the sum), from the lane's own board and language.
            speakCatBalancePrompt(playtest: playtest)
            return
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery:
            // The round's line (where 椰子糖 drives to), from the lane's own board.
            speakGardenMazePrompt(playtest: playtest)
            return
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge:
            // The card's line (put the stickers back by their numbers), from the lane's own board.
            speakStickerPuzzlePrompt(playtest: playtest)
            return
        }
    }

    private func speakGenericPrompt(kind: ActivityKind, playtest: Bool, zh: String, en: String) {
        // Interim zh-HK system voice (ADR 0007). Recorded clips wait on D9 / UX Phase 5.
        guideVoice.speak(SpokenPrompt(
            key: playtest ? "playtest.\(kind.rawValue)" : "activity.\(kind.rawValue)",
            traditionalChinese: zh,
            english: en
        ))
    }

    func selectEntryOption(id: String) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .twoPictureChoose else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: twoPictureQuestion,
            selectedOptionID: id,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: id)
    }

    func selectFindSameOption(id: String) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .findTheSame else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: findSameQuestion,
            selectedOptionID: id,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: id)
    }

    func selectCountChoice(_ count: Int) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .countVehicles else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: countQuestion,
            selectedCount: count,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: "count-\(count)")
    }

    func selectSequenceAsset(id assetID: String) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .sequenceShortToLong else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        guard !sequenceTappedAssetIDs.contains(assetID) else { return }
        let expected = activityEvaluator.nextExpectedAssetID(
            question: sequenceQuestion,
            tappedSoFar: sequenceTappedAssetIDs
        )
        if expected != assetID {
            pendingSequenceContext = (sequenceTappedAssetIDs.count + 1, expected, sequenceTappedAssetIDs)
            sequenceTappedAssetIDs = []
            handleEvaluation(.incorrect, selectionLabel: assetID)
            pendingSequenceContext = nil
            return
        }
        let tappedBefore = sequenceTappedAssetIDs
        sequenceTappedAssetIDs.append(assetID)
        if sequenceTappedAssetIDs.count < sequenceQuestion.orderedAssetIDs.count {
            perf.roundAnswer(choice: assetID, correct: true, pendingBefore: pendingAwardMinutes,
                             pendingAfter: pendingAwardMinutes, hintOn: entryHintUsed,
                             sequence: (tappedBefore.count + 1, expected, tappedBefore))
        } else {
            pendingSequenceContext = (tappedBefore.count + 1, expected, tappedBefore)
        }
        if sequenceTappedAssetIDs.count == sequenceQuestion.orderedAssetIDs.count {
            let evaluation = activityEvaluator.evaluate(
                question: sequenceQuestion,
                orderedSelectionIDs: sequenceTappedAssetIDs,
                hintUsed: entryHintUsed
            )
            handleEvaluation(evaluation, selectionLabel: "seq-complete")
            pendingSequenceContext = nil
        } else {
            entryRetryMessage = "好！下一架～ / Good! Next one~"
            VisaGamesLog.append("sequence progress — 車隊進度 count=\(sequenceTappedAssetIDs.count)")
        }
    }

    func selectHalfMatchOption(id: String) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .halfMatch else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: halfMatchQuestion,
            selectedOptionID: id,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: id)
    }

    func selectShapeCousinOption(id: String) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .shapeCousin else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: shapeCousinQuestion,
            selectedOptionID: id,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: id)
    }

    func selectCapacityOption(id: String) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .capacityCompare else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: capacityCompareQuestion,
            selectedOptionID: id,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: id)
    }

    func selectMoreFewerSide(_ side: ParkingLotSide) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .moreFewer else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: moreFewerQuestion,
            selectedSide: side,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: "lot-\(side.rawValue)")
    }

    func selectShadowMatchOption(id: String) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .shadowMatch else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: shadowMatchQuestion,
            selectedOptionID: id,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: id)
    }

    func selectEmptyBay(id: String) {
        guard session.mode == .lock, taskRoundOpen, activeActivityKind == .emptyBay else { return }
        guard !choicesLocked else { perf.roundMashTap(); return }
        let evaluation = activityEvaluator.evaluate(
            question: emptyBayQuestion,
            selectedBayID: id,
            hintUsed: entryHintUsed
        )
        handleEvaluation(evaluation, selectionLabel: id)
    }

    private func handleEvaluation(_ evaluation: ActivityEvaluation, selectionLabel: String) {
        guard WrongAnswerPolicy.shouldAcceptChoiceInput(choicesLocked: choicesLocked) else {
            VisaGamesLog.append("activity input ignored — Think Pause mash selection=\(selectionLabel)")
            return
        }
        switch evaluation {
        case .incorrect:
            // Order: feedback → halve pending → 10s Think Pause → (0 after pause) Depot else unlock (+ hint).
            entryMissCount += 1
            lastIncorrectChoiceID = selectionLabel
            lastCorrectChoiceID = nil
            entryRetryMessage = nil
            let before = pendingAwardMinutes
            pendingAwardMinutes = WrongAnswerPolicy.halvedPendingMinutes(pendingAwardMinutes)
            fuelFeedbackMessage = WrongAnswerCopy.fuelHalvedTraditionalChinese
            perf.roundAnswer(choice: selectionLabel, correct: false, pendingBefore: before,
                             pendingAfter: pendingAwardMinutes, hintOn: entryHintUsed,
                             sequence: pendingSequenceContext, record: pendingAnswerRecord)
            VisaGamesLog.append(
                "activity incorrect — 答錯 selection=\(selectionLabel) kind=\(activeActivityKind?.rawValue ?? "nil") misses=\(entryMissCount) pending \(before)→\(pendingAwardMinutes) hintUsed=\(entryHintUsed)"
            )
            let flashed = selectionLabel
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                if self?.lastIncorrectChoiceID == flashed {
                    self?.lastIncorrectChoiceID = nil
                }
            }
            beginThinkPause(now: Date())
        case .correct(let assisted):
            let answeredChoice = selectionLabel == "seq-complete"
                ? (sequenceTappedAssetIDs.last ?? selectionLabel) : selectionLabel
            perf.roundAnswer(choice: answeredChoice, correct: true, pendingBefore: pendingAwardMinutes,
                             pendingAfter: pendingAwardMinutes, hintOn: entryHintUsed,
                             sequence: pendingSequenceContext, record: pendingAnswerRecord)
            guard pendingAwardMinutes > 0 else {
                // Should not reach stamp with 0 fuel; send to Depot safely.
                VisaGamesLog.append("activity correct blocked — pending=0 → depot")
                returnToDepotOutOfFuel()
                return
            }
            lastCorrectChoiceID = selectionLabel
            lastIncorrectChoiceID = nil
            activityJustCompleted = true
            VisaGamesLog.append(
                "activity correct — 答對 selection=\(selectionLabel) kind=\(activeActivityKind?.rawValue ?? "nil") assisted=\(assisted) earnedMin=\(pendingAwardMinutes)"
            )
            applyEntrySuccess(assisted: assisted)
        }
    }

    private func applyEntrySuccess(assisted: Bool) {
        let now = Date()
        let calendar = budgetCalendar
        guard taskRoundOpen, session.mode == .lock,
              let stars = selectedStars, ChildDifficulty(rawValue: stars) != nil,
              let completionID = roundCompletionID else { return }
        let earnedMinutes = pendingAwardMinutes
        let awardSeconds = WrongAnswerPolicy.awardSeconds(fromPendingMinutes: earnedMinutes)
        guard earnedMinutes > 0, awardSeconds > 0 else {
            returnToDepotOutOfFuel()
            return
        }
        let kind: SuccessKind = assisted ? .assisted : .unassisted
        update { session in
            var ledger: RewardLedger
            if let state = session.snapshot.reward {
                ledger = RewardLedger(state: state)
                ledger.normalizeAfterLoad(now: now, calendar: calendar)
            } else {
                ledger = RewardLedger(policy: RewardPolicy(
                    initialAllowanceSeconds: 60,
                    rewardCapSeconds: 1_200
                ))
            }
            _ = ledger.completeEntryActivity(now: now, calendar: calendar)
            // Bank earned pending (may be reduced by wrongs); D7 kind still assisted/unassisted.
            _ = ledger.applyCompletion(
                id: completionID,
                rewardSeconds: awardSeconds,
                kind: kind,
                now: now,
                calendar: calendar
            )
            session.replaceRewardState(ledger.exportState())
            session.startPlayVisa(seconds: awardSeconds, now: now)
        }
        guard session.mode == .play else { return }
        perf.roundFinished(outcome: .solved, earnedMinutes: earnedMinutes, assisted: assisted)
        perf.visaStarted(id: completionID, source: .earned, seconds: awardSeconds,
                         endsAt: session.snapshot.endsAt, stars: stars)
        taskRoundOpen = false
        entryRetryMessage = nil
        fuelFeedbackMessage = nil
        clearThinkPause()
        earnedAwardMinutes = earnedMinutes
        playVisaTotalSeconds = awardSeconds
        almostHomeSpoken = false
        // Dock is chosen when the gate opens, before the stamp view's first frame.
        departureDockSeed = UUID().uuidString
        awaitingDeparture = true
        showTimesUp = false
        triggerSuccessFeedback()
        if activeActivityKind?.isTapLetterFamily != true { guideSpeakStamped() }
        VisaGamesLog.append(
            "applyEntrySuccess — 入口成功 assisted=\(assisted) earnedMin=\(earnedMinutes) entryCompleted=\(isEntryActivityCompleted) viewing=\(remainingViewingBudget(at: Date())) mode=\(session.mode) stampGate=true"
        )
        logShellBranch(context: "applyEntrySuccess")
        // v0.11.0 / v0.15.0: no pre-selected video. Stamp 「出發！」 → Resume Choice (if incomplete)
        // or VideoPickerView. `nextShuffledAllowlistedVideoID` stays for the legacy shell.
        activePlayVideoID = nil
        playbackMessage = nil
    }

    /// Board 3 Go button — reveal watch / empty-allowlist presentation.
    func confirmDeparture() {
        clearProviderBlockedVisaState()
        guard session.mode == .play, awaitingDeparture else { return }
        awaitingDeparture = false
        guideVoice.speak(.departGo)
        // 「出發！」 enters the picker only when there is no Resume Choice and the bay is not empty.
        mintVideoPickerOrderIfRouteIsPicker(entry: "go")
        VisaGamesLog.append("confirmDeparture — 出發 watchUI allowlistCount=\(allowlist.videos.count)")
        logShellBranch(context: "confirmDeparture")
    }

    func dismissTimesUp() {
        showTimesUp = false
        clearProviderBlockedVisaState()
        timesUpTicket = nil
        guideVoice.stop()
        VisaGamesLog.append("dismissTimesUp — 再揀車票 → depot")
    }

    func returnFromEmptyAllowlist() {
        guard session.mode == .play else { return }
        guideVoice.stop()
        activePlayVideoID = nil
        awaitingDeparture = false
        suppressNextTimesUp = true
        // End the active visa (child left play); skip park-and-sleep and return to depot.
        pendingVisaEndReason = "empty_allowlist_return"
        update { $0.endPlayVisa(now: Date()) }
        pendingVisaEndReason = nil
        VisaGamesLog.append("returnFromEmptyAllowlist — 返回車廠")
    }

    // MARK: - Wrong-answer Think Pause (pending shrink)

    private func clearThinkPause() {
        thinkPauseEndsAt = nil
        thinkPauseRemainingSeconds = 0
    }

    private func beginThinkPause(now: Date) {
        // A line being drawn when the pause starts springs back (design §1.2).
        lineMatchBoard.cancelDrag()
        thinkPauseEndsAt = now.addingTimeInterval(TimeInterval(WrongAnswerPolicy.thinkPauseSeconds))
        thinkPauseRemainingSeconds = WrongAnswerPolicy.thinkPauseSeconds
        perf.roundPauseStarted()
        VisaGamesLog.append(
            "think-pause start — 停一停 pendingMin=\(pendingAwardMinutes) secs=\(WrongAnswerPolicy.thinkPauseSeconds)"
        )
        changed?()
    }

    private func advanceThinkPauseIfNeeded(now: Date) {
        guard let ends = thinkPauseEndsAt else { return }
        let remaining = max(0, Int(ceil(ends.timeIntervalSince(now))))
        if remaining != thinkPauseRemainingSeconds {
            thinkPauseRemainingSeconds = remaining
        }
        if remaining == 0 {
            thinkPauseEndsAt = nil
            finishThinkPause()
        }
    }

    private func finishThinkPause() {
        thinkPauseRemainingSeconds = 0
        perf.roundPauseEnded()
        fuelFeedbackMessage = nil
        if WrongAnswerPolicy.shouldReturnToDepot(pendingMinutes: pendingAwardMinutes) {
            VisaGamesLog.append("think-pause end — pending=0 → depot")
            returnToDepotOutOfFuel()
            return
        }
        VisaGamesLog.append(
            "think-pause end — unlock pendingMin=\(pendingAwardMinutes) misses=\(entryMissCount)"
        )
        if activeActivityKind?.isLineMatchFamily == true {
            lineMatchBoard.noteUnlocked(now: now.timeIntervalSinceReferenceDate)
        }
        if activeActivityKind?.isTapCountFamily == true {
            // ★★★: after the 2nd miss the rescue is the demo count (rings the first N); it replaces
            // the text hint and makes the success assisted.
            tapCountAfterThinkPause(playtest: false)
            changed?()
            return
        }
        if activeActivityKind?.isTapLetterFamily == true {
            tapLetterAfterPause()
            changed?()
            return
        }
        if activeActivityKind?.isTapHanziFamily == true {
            tapHanziAfterPause()
            changed?()
            return
        }
        if activeActivityKind?.usesBoardAfterPause == true {
            // patterns-sorting (design §5.7): the board's own after-pause step, threshold fixed at deal; the generic
            // two-miss rule below never runs for these cards.
            oddOneOutAfterPause(playtest: false)
            changed?()
            return
        }
        // Existing assisted/hint rescue still helps when fuel remains.
        if ActivityHintPolicy.shouldAutoHint(afterMissCount: entryMissCount), !entryHintUsed {
            useEntryHint()
            speakEntryPrompt()
            perf.roundHint(afterMisses: entryMissCount)
            VisaGamesLog.append("auto-hint — 自動提示 after pause misses=\(entryMissCount) → assisted")
        }
        changed?()
    }

    private func returnToDepotOutOfFuel() {
        if activeActivityKind?.isTapLetterFamily == true, let board = tapLetterBoard, !board.isComplete {
            var fields = tapLetterResultFields(board)
            let boxes = tapLetterSaveRound(board)
            fields["box_before"] = .string(boxes.before)
            fields["box_after"] = .string(boxes.after)
            perf.roundResultExtra(fields)
        }
        if activeActivityKind?.isTapHanziFamily == true, let board = tapHanziBoard, !board.isComplete {
            var fields = tapHanziResultFields(board)
            let boxes = tapHanziSaveRound(board, playtest: false)
            fields["box_before"] = .string(boxes.before)
            fields["box_after"] = .string(boxes.after)
            perf.roundResultExtra(fields)
        }
        if activeActivityKind == .oddOneOut, let board = oddOneOutBoard, !board.isComplete {
            perf.roundResultExtra(PatternSortFacts.resultFields(oddOneOut: board, guidance: sortSettings.guidance))
            recordOddOneOutLadder(board, outcome: .fuelOut)
        }
        if activeActivityKind?.isTapLetterFamily == true {
            guideVoice.speak(SpokenPrompt.englishOnly(key: "en.tapLetter.outOfFuel",
                                                      WrongAnswerCopy.returnDepotEnglish))
        } else if activeActivityKind?.isTapHanziFamily == true {
            tapHanziSpeak("outOfFuel", WrongAnswerCopy.returnDepotTraditionalChinese)
        } else if activeActivityKind?.isSortFamily == true {
            if sortSettings.audioEnabled { guideVoice.speak(.outOfFuelDepot) }
        } else { guideVoice.speak(.outOfFuelDepot) }
        VisaGamesLog.append("returnToDepotOutOfFuel — 油用晒 返車廠")
        perf.roundFinished(outcome: .zeroed, earnedMinutes: 0, assisted: false)
        resetTaskRound()
        changed?()
    }

    var selectedMissionTicket: MissionTicket? {
        guard let stars = selectedStars,
              let difficulty = ChildDifficulty(rawValue: stars) else { return nil }
        return MissionTicket.all.first { $0.difficulty == difficulty }
    }

    /// Always a ticket for canvas play boards (easy fallback when stars were lost).
    var resolvedPlayTicket: MissionTicket {
        PlayPresentation.ticket(selectedStars: selectedStars)
    }

    var sequenceHintAssetID: String? {
        activityEvaluator.nextExpectedAssetID(
            question: sequenceQuestion,
            tappedSoFar: sequenceTappedAssetIDs
        )
    }

    var roadTimerProgress: RoadTimerProgress {
        let total = playVisaTotalSeconds > 0 ? playVisaTotalSeconds : (ChildDifficulty(rawValue: selectedStars ?? 1)?.seconds ?? ChildDifficulty.easy.seconds)
        guard let endsAt = session.snapshot.endsAt else {
            return RoadTimerProgress(elapsed: total, total: total, remaining: 0)
        }
        return RoadTimerProgress.from(endsAt: endsAt, totalSeconds: total, now: now)
    }


    func addAllowlistedVideo() {
        guard session.mode == .parent else { return }
        guard !isFetchingAllowlistMetadata else { return }
        guard let id = YouTubeEmbedURL.extractVideoID(from: parentVideoIDDraft) else {
            playbackMessage = "影片編號無效。 / Invalid video ID."
            return
        }
        // v0.27.1 (08): the owner blocks embedding → it would never play for the child.
        if parentDraftStatus.videoID == id, parentDraftEmbedCheck == .blocked {
            playbackMessage = "擁有者唔准喺其他地方播，加咗小朋友都播唔到。 / Owner blocks embedding; it would never play."
            return
        }
        let durationText = parentVideoDurationDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let durationParsed = TimeInterval(durationText) ?? 0
        // v0.27.0: the browser read the real length from the page → use it unless the parent typed one.
        let pageSeconds = parentDraftPageDuration.flatMap { $0.videoID == id ? $0.seconds : nil }
        let durationSeconds: TimeInterval
        if let pageSeconds, durationText == "120" || durationText.isEmpty {
            durationSeconds = pageSeconds
        } else {
            durationSeconds = durationParsed > 0 ? durationParsed : 120
        }
        let titleOverride = parentVideoTitleDraft
        let overrideFields = Self.parentTitleFields(from: titleOverride)

        isFetchingAllowlistMetadata = true
        playbackMessage = "正在取得片名… / Fetching title…"

        Task { @MainActor in
            defer { self.isFetchingAllowlistMetadata = false }

            var titleEnglish = overrideFields.0
            var titleCantonese = overrideFields.1
            let hasOverride = titleEnglish != nil || titleCantonese != nil

            if !hasOverride {
                // Reuse the paste-preview title when we already have it; else fetch now.
                // oEmbed failure still allows add with id + optional override + thumb from id.
                var fetched = self.oEmbedTitleCache[id]
                if fetched == nil {
                    fetched = await Self.fetchOEmbedTitle(videoID: id)
                    if let fetched { self.oEmbedTitleCache[id] = fetched }
                }
                if let fetched {
                    let fields = Self.parentTitleFields(from: fetched)
                    titleEnglish = fields.0
                    titleCantonese = fields.1
                }
            }

            var next = self.allowlist
            let ok = next.upsert(ApprovedVideo(
                id: id,
                titleEnglish: titleEnglish,
                titleCantonese: titleCantonese,
                durationSeconds: durationSeconds,
                playerDurationSeconds: next.video(id: id)?.playerDurationSeconds ?? pageSeconds,
                addedAt: next.video(id: id).map { $0.addedAt } ?? Date()
            ))
            guard ok else {
                self.playbackMessage = "影片編號無效。 / Invalid video ID."
                return
            }
            let existed = self.allowlist.video(id: id) != nil
            self.allowlist = next
            self.allowlistStore.save(next)
            self.perf.allowlistChanged(op: existed ? "update" : "add", video: id)
            // D4: an add from the finder's confirm card keeps the finder open with a toast.
            self.parentFinder.didAdd(videoID: id, allowlistCount: next.videos.count, now: Date())
            self.parentVideoIDDraft = ""
            self.parentDraftPageDuration = nil
            self.parentDraftDurationBaseline = "120"
            self.parentDraftTrialVideoID = nil
            self.parentVideoTitleDraft = ""
            self.parentVideoDurationDraft = "120"
            self.showAllowlistAdvanced = false
            if hasOverride {
                self.playbackMessage = "已加入准許清單（使用進階標題）。 / Added to allowlist (Advanced title)."
            } else if titleEnglish != nil || titleCantonese != nil {
                self.playbackMessage = "已加入准許清單（已取得片名）。 / Added to allowlist (title fetched)."
            } else {
                self.playbackMessage = "已加入准許清單（未能取得片名，可於進階手動填）。 / Added (title unavailable — optional Advanced edit)."
            }
        }
    }

    // MARK: - Parent in-app YouTube finder (v0.27.0, ADR 0016)

    /// Yellow 「喺 YouTube 搵片」. Stops any inline 試播 so two players never sound at once.
    func openParentBrowser() {
        guard session.mode == .parent, !parentFinder.isOpen else { return }
        if activePlayVideoID != nil { stopParentPreview() }
        parentDraftTrialVideoID = nil
        parentFinder.open()
        noteParentBrowserActivity()
        VisaGamesLog.append("parent browser open — 喺 YouTube 搵片")
    }

    /// 完成，返去清單. The view pauses page media before calling this. Flashes the last card
    /// added this visit (D13).
    func closeParentBrowser(reason: String = "close") {
        guard parentFinder.isOpen else { return }
        if parentFinder.confirmVideoID != nil { cancelFinderConfirm() }
        let flash = parentFinder.close()
        if let flash { requestCardFlash(videoID: flash) }
        VisaGamesLog.append("parent browser close — 返去清單 reason=\(reason)")
    }

    /// 睇吓張卡: leave the finder, scroll to that card and flash it.
    func showCardFromFinder(videoID: String) {
        guard parentFinder.isOpen else { return }
        if parentFinder.confirmVideoID != nil { cancelFinderConfirm() }
        requestCardFlash(videoID: parentFinder.showCard(videoID: videoID))
        VisaGamesLog.append("parent browser show card id=\(videoID)")
    }

    private func requestCardFlash(videoID: String) {
        guard allowlist.contains(id: videoID) else { return }
        parentFlashVideoID = videoID
        parentFlashUntil = Date().addingTimeInterval(2.5)
        parentFlashRequest += 1
    }

    /// Flash is on for this card right now (time-based; no animation in the parent view).
    func isCardFlashing(_ id: String) -> Bool {
        guard parentFlashVideoID == id, let until = parentFlashUntil else { return false }
        return now < until
    }

    /// D5 top-bar countdown. Nil outside parent mode.
    var parentAutoLockRemaining: TimeInterval? {
        guard session.mode == .parent, let parentDeadline else { return nil }
        return max(0, parentDeadline.timeIntervalSince(now))
    }

    /// Browsing counts as parent activity (same 10-minute window as 試播).
    func noteParentBrowserActivity() {
        guard session.mode == .parent else { return }
        parentDeadline = Date().addingTimeInterval(parentAccessSeconds)
    }

    func noteParentBrowserSearch(_ query: String) {
        guard session.mode == .parent else { return }
        let next = ParentYouTubeBrowser.recentSearches(adding: query, to: parentRecentSearches)
        noteParentBrowserActivity()
        guard next != parentRecentSearches else { return }
        parentRecentSearches = next
        UserDefaults.standard.set(next, forKey: ParentYouTubeBrowser.recentSearchesKey)
    }

    func clearParentRecentSearches() {
        guard session.mode == .parent else { return }
        parentRecentSearches = []
        UserDefaults.standard.removeObject(forKey: ParentYouTubeBrowser.recentSearchesKey)
    }

    /// 「＋ 加入呢條片」 (or 更新片名／片長, or a pasted link): the existing preview card opens over
    /// the finder (08). Nothing is saved until 加入. The page length fills 「片長秒數」.
    func beginFinderConfirm(videoID: String, pageDurationSeconds: TimeInterval?) {
        guard session.mode == .parent, parentFinder.isOpen, YouTubeEmbedURL.isValidVideoID(videoID) else { return }
        parentDraftTrialVideoID = nil
        parentVideoTitleDraft = ""
        if let existing = allowlist.video(id: videoID) {
            parentDraftPageDuration = pageDurationSeconds.map { (videoID: videoID, seconds: $0) }
            parentVideoDurationDraft = String(Int(existing.durationSeconds.rounded()))
        } else if let seconds = pageDurationSeconds {
            parentDraftPageDuration = (videoID: videoID, seconds: seconds)
            parentVideoDurationDraft = String(Int(seconds.rounded()))
        } else {
            parentDraftPageDuration = nil
            parentVideoDurationDraft = "120"
        }
        parentDraftDurationBaseline = parentVideoDurationDraft
        parentVideoIDDraft = "https://www.youtube.com/watch?v=\(videoID)"
        parentFinder.beginConfirm(videoID: videoID)
        noteParentBrowserActivity()
        VisaGamesLog.append("parent browser confirm — 加入呢條片 id=\(videoID) length=\(pageDurationSeconds.map { String(Int($0)) } ?? "?")")
    }

    /// 取消 / Esc on the confirm card: back to the finder, nothing saved.
    func cancelFinderConfirm() {
        parentFinder.cancelConfirm()
        parentDraftTrialVideoID = nil
        parentVideoIDDraft = ""
        parentVideoTitleDraft = ""
        parentVideoDurationDraft = "120"
        parentDraftDurationBaseline = "120"
        parentDraftPageDuration = nil
    }

    /// 加入 / Return on the confirm card. On success the finder stays open (D4).
    func confirmFinderAdd() {
        guard parentFinder.confirmVideoID != nil else { return }
        noteParentBrowserActivity()
        addAllowlistedVideo()
    }

    /// 復原 while the toast shows.
    func undoFinderAdd() {
        guard let id = parentFinder.undo(now: Date()) else { return }
        removeAllowlistedVideo(id: id)
        playbackMessage = "已復原，冇加到。 / Undone, not added."
        VisaGamesLog.append("parent browser undo id=\(id)")
    }

    /// Confirm card: 加入 / 更新 enabled?
    var finderConfirmCanAdd: Bool {
        guard !isFetchingAllowlistMetadata, parentDraftEmbedCheck.allowsAdd else { return false }
        switch parentDraftStatus {
        case .ready: return true
        case .alreadyAllowlisted:
            let titleTyped = !parentVideoTitleDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let durationEdited = parentVideoDurationDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                != parentDraftDurationBaseline
            return titleTyped || durationEdited
        case .empty, .invalid: return false
        }
    }

    func noteFinderDataCleared() {
        guard session.mode == .parent else { return }
        playbackMessage = "已清除搵片器資料（小朋友播放器唔受影響）。 / Finder data cleared (child player untouched)."
        VisaGamesLog.append("parent finder data cleared")
    }

    /// Length shown on the add card: page length from the browser or the 試播 player.
    var parentDraftLengthLabel: String? {
        guard let known = parentDraftPageDuration, known.videoID == parentDraftStatus.videoID else { return nil }
        return ApprovedVideo.clockLabel(seconds: known.seconds)
    }

    /// 試播 on the add card plays the draft id in the child's scoped player (parent only).
    func startDraftTrial() {
        guard session.mode == .parent, let id = parentDraftStatus.videoID else { return }
        if activePlayVideoID != nil { stopParentPreview() }
        parentDraftTrialVideoID = id
        noteParentBrowserActivity()
        VisaGamesLog.append("draft trial — 試播 id=\(id)")
    }

    func stopDraftTrial() {
        parentDraftTrialVideoID = nil
    }

    func noteDraftTrialDuration(videoID: String, seconds: TimeInterval) {
        guard seconds.isFinite, seconds > 0, videoID == parentDraftStatus.videoID else { return }
        parentDraftPageDuration = (videoID: videoID, seconds: seconds.rounded())
    }

    func handleDraftTrialBlocked(videoID: String) {
        guard session.mode == .parent else { return }
        playbackMessage = "YouTube 要求驗證，試播唔到；照樣可以撳「加入」。 / YouTube bot check — preview failed, you can still Add."
        VisaGamesLog.append("draft trial blocked — 試播被擋 id=\(videoID)")
    }

    /// Public oEmbed title for an id (no API key). Nil on any failure.
    private static func fetchOEmbedTitle(videoID: String) async -> String? {
        await fetchOEmbed(videoID: videoID).title
    }

    /// Title plus the HTTP status (embeddability, 08). Nil status = network failure.
    private static func fetchOEmbed(videoID: String) async -> (title: String?, status: Int?) {
        guard let url = YouTubeOEmbed.requestURL(videoID: videoID) else { return (nil, nil) }
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let status = (response as? HTTPURLResponse)?.statusCode else { return (nil, nil) }
            guard (200..<300).contains(status) else { return (nil, status) }
            return (YouTubeOEmbed.parse(data)?.title, status)
        } catch {
            return (nil, nil)
        }
    }

    /// Paste field changed: recompute status and fetch the title for a new valid id
    /// (debounced) so the parent sees thumbnail + title before pressing Add.
    private func refreshParentDraftPreview() {
        let previousID = parentDraftStatus.videoID
        let status = ParentAllowlistDraft.evaluate(parentVideoIDDraft, allowlist: allowlist)
        parentDraftStatus = status
        if parentDraftTrialVideoID != nil, parentDraftTrialVideoID != status.videoID { parentDraftTrialVideoID = nil }
        guard let id = status.videoID else {
            draftTitleTask?.cancel()
            draftTitleTask = nil
            parentDraftTitle = nil
            isFetchingDraftTitle = false
            parentDraftEmbedCheck = .unknown
            return
        }
        guard id != previousID else { return }
        draftTitleTask?.cancel()
        draftTitleTask = nil
        if let known = allowlist.video(id: id), known.hasParentTitle {
            parentDraftTitle = known.parentLabel
            isFetchingDraftTitle = false
            parentDraftEmbedCheck = embedCheckCache[id] ?? .unknown
            return
        }
        if let cached = oEmbedTitleCache[id] {
            parentDraftTitle = cached
            isFetchingDraftTitle = false
            parentDraftEmbedCheck = embedCheckCache[id] ?? .embeddable
            return
        }
        parentDraftTitle = nil
        isFetchingDraftTitle = true
        parentDraftEmbedCheck = embedCheckCache[id] ?? .checking
        draftTitleTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            let result = await Self.fetchOEmbed(videoID: id)
            let title = result.title
            guard let self, !Task.isCancelled, self.parentDraftStatus.videoID == id else { return }
            self.isFetchingDraftTitle = false
            let check = ParentEmbedCheck.from(httpStatus: result.status)
            if check != .unknown { self.embedCheckCache[id] = check }
            self.parentDraftEmbedCheck = check
            if let title {
                self.oEmbedTitleCache[id] = title
                self.parentDraftTitle = title
            }
            VisaGamesLog.append("allowlist preview — 預覽 id=\(id) title=\(title == nil ? "unavailable" : "ok")")
        }
    }

    /// One parent-facing title draft → existing ApprovedVideo title fields.
    /// CJK → titleCantonese; otherwise titleEnglish; empty → both nil.
    private static func parentTitleFields(from draft: String) -> (String?, String?) {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return (nil, nil) }
        if trimmed.unicodeScalars.contains(where: Self.containsCJKScalar) {
            return (nil, trimmed)
        }
        return (trimmed, nil)
    }

    private static func containsCJKScalar(_ scalar: UnicodeScalar) -> Bool {
        let value = scalar.value
        switch value {
        case 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF,
             0x3000...0x303F, 0xFF00...0xFFEF:
            return true
        default:
            return false
        }
    }

    func removeAllowlistedVideo(id: String) {
        guard session.mode == .parent else { return }
        var next = allowlist
        next.remove(id: id)
        allowlist = next
        allowlistStore.save(next)
        perf.allowlistChanged(op: "remove", video: id)
        if activePlayVideoID == id {
            pendingVideoStopReason = .allowlistRemoved
            activePlayVideoID = nil
            pendingVideoStopReason = nil
            activePlayStartSeconds = nil
            lastKnownPlaybackSeconds = nil
        }
        if session.snapshot.lastIncomplete?.videoID == id {
            clearLastIncomplete(reason: "allowlistRemove")
        }
        refreshParentDraftPreview()
        VisaGamesLog.append("allowlist remove — 移除 id=\(id) count=\(next.videos.count)")
    }

    /// Parent-only scaffold: ensure a small viewing budget exists for play-stub demos.
    /// Grants via applyCompletion only — never marks entryActivityCompleted (child UAT needs the game).
    func seedTestViewingBudget() {
        guard session.mode == .parent, !storageFailed else { return }
        let now = Date()
        let calendar = budgetCalendar
        update { session in
            var ledger: RewardLedger
            if let state = session.snapshot.reward {
                ledger = RewardLedger(state: state)
                ledger.normalizeAfterLoad(now: now, calendar: calendar)
            } else {
                ledger = RewardLedger(policy: RewardPolicy(
                    initialAllowanceSeconds: 60,
                    rewardCapSeconds: 1_200
                ))
            }
            // Parent preview / Test viewing budget must leave entryActivityCompleted == false
            // Round UI is independent of this durable D1 flag.
            if ledger.availableViewingSeconds(now: now, calendar: calendar) <= 0 {
                _ = ledger.applyCompletion(
                    id: "parent-test-budget",
                    rewardSeconds: 60,
                    kind: .unassisted,
                    now: now,
                    calendar: calendar
                )
            }
            session.replaceRewardState(ledger.exportState())
        }
        playbackMessage = "測試觀看時間已準備。 / Test viewing budget ready."
        VisaGamesLog.append(
            "seedTestViewingBudget — 測試觀看時間 entryCompleted=\(isEntryActivityCompleted) viewing=\(remainingViewingBudget(at: Date())) rewardNil=\(session.snapshot.reward == nil)"
        )
        logShellBranch(context: "seedTestViewingBudget")
    }

    /// Parent-only UAT: clear entryActivityCompleted so the child two-picture game returns.
    /// Keeps remaining viewing budget and awards when a ledger already exists.
    /// If reward state is nil, creates an empty ledger with entryActivityCompleted=false and persists it.
    func resetEntryActivityForChildUAT() {
        guard session.mode == .parent else {
            VisaGamesLog.append("resetEntryActivity blocked — 非家長模式 mode=\(session.mode)")
            return
        }
        guard !storageFailed else {
            VisaGamesLog.append("resetEntryActivity blocked — 儲存失敗 storageFailed=true")
            return
        }
        let beforeCompleted = isEntryActivityCompleted
        let beforeNil = session.snapshot.reward == nil
        VisaGamesLog.append(
            "resetEntryActivity before — 重設前 entryCompleted=\(beforeCompleted) rewardNil=\(beforeNil) mode=\(session.mode)"
        )
        update { session in
            var ledger: RewardLedger
            if let state = session.snapshot.reward {
                ledger = RewardLedger(state: state)
                ledger.resetEntryActivityForParentUAT()
            } else {
                // Nil reward must still show EntryActivityView; persist empty incomplete ledger
                // so subsequent reads are consistent after Reset + Return.
                ledger = RewardLedger(policy: RewardPolicy(
                    initialAllowanceSeconds: 60,
                    rewardCapSeconds: 1_200
                ))
                // Fresh ledger already has entryActivityCompleted == false.
            }
            session.replaceRewardState(ledger.exportState())
        }
        perf.abandonRound(reason: "reset_entry_uat")
        resetTaskRound()
        // Force ObservableObject subscribers to refresh derived entry UI even if other fields look similar.
        objectWillChange.send()
        playbackMessage = "入口活動已重設（兒童 UAT）。 / Entry activity reset (child UAT)."
        VisaGamesLog.append(
            "resetEntryActivity after — 重設後 entryCompleted=\(isEntryActivityCompleted) rewardNil=\(session.snapshot.reward == nil) createdFromNil=\(beforeNil)"
        )
        logShellBranch(context: "resetEntryActivity")
    }

    /// Log which ShellView branch the child/parent UI should take (Traditional Chinese + English).
    func logShellBranch(context: String) {
        let branch: String
        switch session.mode {
        case .setup:
            branch = "setup"
        case .parent:
            branch = "parent"
        case .lock:
            branch = taskRoundOpen ? "lock-task" : "lock-cards"
        case .play:
            if showTimesUp {
                branch = "play-timesUp"
            } else {
                switch PlayStageRoute.route(
                    awaitingDeparture: awaitingDeparture,
                    allowlistCount: allowlist.videos.count,
                    activeVideoID: activePlayVideoID,
                    hasResumeCandidate: resumeCandidate != nil
                ) {
                case .stamp: branch = "play-stamp"
                case .emptyAllowlist: branch = "play-emptyAllowlist"
                case .resumeChoice: branch = "play-resumeChoice"
                case .videoPicker: branch = "play-videoPicker"
                case .watch: branch = "play-watch"
                }
            }
        }
        let starsLabel = selectedStars.map(String.init) ?? "nil"
        VisaGamesLog.append(
            "shell branch=\(branch) — 介面分支 mode=\(session.mode) stars=\(starsLabel) entryCompleted=\(isEntryActivityCompleted) rewardNil=\(session.snapshot.reward == nil) storageFailed=\(storageFailed) ctx=\(context)"
        )
    }

    /// Child path: next allowlisted id in shuffled order (reshuffle when exhausted; no immediate repeat if count > 1).
    func nextShuffledAllowlistedVideoID() -> String? {
        var rng = SystemRandomNumberGenerator()
        let ids = allowlist.videos.map(\.id)
        let picked = playbackShuffle.nextVideoID(from: ids, using: &rng)
        shuffleStore.save(playbackShuffle)
        if let picked {
            VisaGamesLog.append("shuffle pick — 隨機選片 id=\(picked) remaining=\(playbackShuffle.remainingIDs.count)")
        }
        return picked
    }

    @discardableResult
    func playAllowlisted(id: String) -> PlaybackDecision {
        // Not a policy verdict (storage / wrong mode): no stop reason, so callers never route it.
        let refused = PlaybackDecision(allowed: false, stopReason: nil)
        guard session.mode == .parent || session.mode == .play else { return refused }
        let now = Date()
        let isParentPreview = session.mode == .parent
        if isParentPreview {
            if remainingViewingBudget(at: now) <= 0 {
                seedTestViewingBudget()
            }
            if session.snapshot.endsAt.map({ $0 <= now }) ?? true {
                update { $0.extendVisaKeepingParent(seconds: 600, now: now) }
            }
        }
        let decision = PlaybackPolicy().evaluateStart(
            videoID: id,
            allowlist: allowlist,
            remainingViewingBudgetSeconds: remainingViewingBudget(at: now),
            sessionEndsAt: session.snapshot.endsAt,
            now: now
        )
        guard decision.allowed else {
            activePlayVideoID = nil
            activePlayStartSeconds = nil
            switch decision.stopReason {
            case .notAllowlisted: playbackMessage = "不在准許清單。 / Not allowlisted."
            case .invalidVideoID: playbackMessage = "影片編號無效。 / Invalid video ID."
            case .budgetExhausted: playbackMessage = "觀看時間用完。 / Viewing budget empty."
            case .sessionExpired: playbackMessage = "簽證已到期。 / Visa expired."
            case .navigationRejected: playbackMessage = "禁止導向。 / Navigation blocked."
            case .providerBlocked: playbackMessage = "YouTube 暫時睇唔到。 / YouTube blocked."
            case .none: playbackMessage = "未能播放。 / Cannot play."
            }
            return decision
        }
        activePlayVideoID = id
        playbackMessage = nil
        showProviderBlocked = false
        // Keep a prior VPN hint until real progress; starting a new try is fine.
        if session.mode == .play { providerBlockedLoadStartedAt = Date() }
        if isParentPreview {
            // Parent preview never resumes and never writes the incomplete cursor.
            activePlayStartSeconds = nil
            lastKnownPlaybackSeconds = nil
            parentDeadline = Date().addingTimeInterval(parentAccessSeconds)
        }
        perfVideoStarted(id: id, source: pendingVideoStartSource ?? (isParentPreview ? "parent_preview" : "legacy"))
        return decision
    }

    // MARK: - D10 performance records (v0.20.0)

    private func perfVideoStarted(id: String, source: String) {
        let now = Date()
        perf.videoStarted(
            video: id,
            source: source,
            startSeconds: activePlayStartSeconds,
            durationSeconds: allowlist.video(id: id)?.playerDurationSeconds,
            visaLeft: session.remaining(at: now),
            budgetLeft: remainingViewingBudget(at: now)
        )
    }

    /// `activePlayVideoID` left `oldID`: close the open play with the pending reason.
    private func perfActivePlayCleared(_ oldID: String) {
        guard perf.openPlayVideoID == oldID else { return }
        let reason = pendingVideoStopReason ?? (session.mode == .parent ? .previewStopped : .unknown)
        let timeUp = reason == .visaExpired || reason == .budgetExhausted
        let saved = timeUp && session.snapshot.lastIncomplete?.videoID == oldID
        perf.endPlay(reason: reason, resumeSaved: saved)
    }

    /// Parent 🧪 家長測試中 switch (60-minute auto-off).
    var perfUATOn: Bool { perf.uat.isOn(at: now) }
    var perfUATMinutesLeft: Int { perf.uat.minutesLeft(at: now) }

    func perfToggleUAT() {
        guard session.mode == .parent else { return }
        perf.setUAT(on: !perf.uat.isOn(at: Date()))
        objectWillChange.send()
    }

    var perfRecentSessions: [PerfSessionSummary] { perf.recentSessions }

    func perfToggleSessionExcluded(_ id: String) {
        guard session.mode == .parent else { return }
        perf.setSessionExcluded(id, excluded: !perf.excludedSessions.contains(id))
        objectWillChange.send()
    }

    func perfExport() {
        guard session.mode == .parent else { return }
        var titles: [String: String] = [:]
        for video in allowlist.videos { titles[video.id] = video.parentLabel }
        perfStatusMessage = "匯出緊…"
        perf.export(titles: titles, order: allowlist.videos.map(\.id)) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let url):
                NSWorkspace.shared.activateFileViewerSelecting([url])
                self.perfStatusMessage = "已匯出，資料夾已開啟。 / Exported."
            case .failure:
                self.perfStatusMessage = "未能匯出表現紀錄。 / Export failed."
            }
        }
    }

    /// 表現: (re)build the report off-main. Called when the segment opens, on 更新, on a window
    /// change and after 唔計呢段 / 計返 — never from a view body.
    func perfRefreshReview() {
        guard session.mode == .parent else { return }
        weeklyReport.refreshWeeks()
        perfReviewGeneration += 1
        let generation = perfReviewGeneration
        perfReview = .computing(previous: perfReview.report)
        var titles: [String: String] = [:]
        for video in allowlist.videos { titles[video.id] = video.parentLabel }
        perf.buildReport(window: perfReviewWindow, videoIDs: allowlist.videos.map(\.id), titles: titles,
                         hanziPack: hanziPack) { [weak self] report in
            guard let self, generation == self.perfReviewGeneration else { return }
            self.perfReview = .ready(report)
        }
    }

    func perfSetReviewWindow(_ window: PerfReportWindow) {
        guard session.mode == .parent, window != perfReviewWindow else { return }
        perfReviewWindow = window
        perfRefreshReview()
    }

    /// 最近玩過 → 唔計呢段 / 計返 from the 表現 segment (state read back from the log).
    func perfReviewSetSessionExcluded(_ id: String, excluded: Bool) {
        guard session.mode == .parent else { return }
        perf.setSessionExcluded(id, excluded: excluded)
        invalidateParentLetterResources(reason: excluded ? "sessionExcluded" : "sessionIncluded")
        VisaGamesLog.append("parent review — session \(excluded ? "exclude" : "include")")
        perfRefreshReview()
    }

    /// W5 表現 → 每週報告 → 製作 PDF. Parent mode only, and never while a video plays (design §9.3).
    func weeklyMake(weekStart: String) {
        guard session.mode == .parent, activePlayVideoID == nil else { return }
        var titles: [String: String] = [:]
        for video in allowlist.videos { titles[video.id] = video.parentLabel }
        weeklyReport.make(weekStart: weekStart, videoTitles: titles)
    }

    /// W5 喺 Finder 顯示: the weekly PDF made in this parent visit.
    func weeklyShowInFinder() {
        guard session.mode == .parent else { return }
        weeklyReport.reveal()
    }

    func perfClear() {
        guard session.mode == .parent else { return }
        // W5: no weekly file may be written after the folder is cleared.
        weeklyReport.reset()
        perf.clearAll { [weak self] ok in
            guard let self else { return }
            // After the queue cleared the stats folder: the old 90-day history is gone.
            self.invalidateParentLetterResources(reason: ok ? "recordsCleared" : "recordsClearFailed")
            if ok { self.perfWriteFailed = false }
            self.perfReviewGeneration += 1
            self.perfReview = .idle
            self.perfStatusMessage = ok
                ? "已清除表現紀錄。 / Performance records cleared."
                : "未能清除表現紀錄。 / Could not clear."
        }
    }


    /// v0.21.1: YouTube bot-check / player error / ready-never-playing.
    func handleProviderBlocked(videoID: String, via: String) {
        guard activePlayVideoID == videoID else { return }
        let now = Date()
        let elapsed = providerBlockedLoadStartedAt.map { now.timeIntervalSince($0) } ?? ProviderBlockedPolicy.watchdogSeconds
        let outcome = ProviderBlockedPolicy.applyBlocked(videoID: videoID, elapsed: elapsed, state: providerBlockedState)
        switch outcome {
        case .returnToPicker(let credit, let state):
            providerBlockedState = state
            providerBlockedUnavailableIDs = state.unavailableIDs
            if credit > 0 { update { $0.creditVisaSeconds(credit, now: now) } }
            VisaGamesLog.append(
                "provider blocked — 片睇唔到 id=\(videoID) via=\(via) credit=\(Int(credit))s strikes=\(state.strikes) → board"
            )
            providerBlockedParentHint = "YouTube 要求驗證（可能係 Mac mini 嘅 NordVPN／網絡）。試關 VPN 或換伺服器。 / YouTube verification (Mac mini NordVPN/network?). Try VPN off or another server."
            providerBlockedLoadStartedAt = nil
            if session.mode == .play {
                pendingVideoStopReason = .blocked
                activePlayVideoID = nil
                activePlayStartSeconds = nil
                lastKnownPlaybackSeconds = nil
                pendingVideoStopReason = nil
                showProviderBlocked = true
            } else {
                // Parent 試播: keep the inline player so the parent can see the embed /
                // retry; only surface a dismissible banner (v0.21.3).
                pendingVideoStopReason = .previewStopped
                pendingVideoStopReason = nil
                playbackMessage = nil
                VisaGamesLog.append("provider blocked — parent preview kept playing id=\(videoID)")
            }
        case .timesUp(let credit, let bank, let state):
            providerBlockedState = state
            providerBlockedUnavailableIDs = state.unavailableIDs
            if credit > 0 { update { $0.creditVisaSeconds(credit, now: now) } }
            let leftover = TimeInterval(max(0, session.remaining(at: now)))
            if bank, session.mode == .play, leftover > 0 {
                let calendar = budgetCalendar
                var granted: TimeInterval = 0
                update { session in
                    var ledger: RewardLedger
                    if let state = session.snapshot.reward {
                        ledger = RewardLedger(state: state)
                        ledger.normalizeAfterLoad(now: now, calendar: calendar)
                    } else {
                        ledger = RewardLedger(policy: RewardPolicy(initialAllowanceSeconds: 60, rewardCapSeconds: 1_200))
                    }
                    granted = ledger.creditViewingSeconds(leftover, now: now, calendar: calendar)
                    session.replaceRewardState(ledger.exportState())
                }
                VisaGamesLog.append("provider blocked — banked leftover visa \(Int(granted))s into viewing")
            }
            VisaGamesLog.append(
                "provider blocked — 片睇唔到 id=\(videoID) via=\(via) credit=\(Int(credit))s strikes=\(state.strikes) → timesUp"
            )
            showProviderBlocked = false
            pendingVideoStopReason = .blocked
            finishPlayVisaToTimesUp(reason: "provider-blocked-2strikes")
            pendingVideoStopReason = nil
            providerBlockedParentHint = "YouTube 要求驗證（可能係 Mac mini 嘅 NordVPN／網絡）。試過兩條片都唔得。 / YouTube verification (Mac mini NordVPN/network?). Two videos blocked."
            playbackMessage = providerBlockedParentHint
            clearProviderBlockedVisaState()
        }
    }

    func dismissProviderBlockedParentHint() {
        providerBlockedParentHint = nil
        if playbackMessage?.contains("YouTube") == true {
            playbackMessage = nil
        }
    }

    /// Successful playback progress clears a stale VPN / bot-check banner.
    func noteProviderPlaybackProgress() {
        guard providerBlockedParentHint != nil || (playbackMessage?.contains("YouTube") == true) else { return }
        providerBlockedParentHint = nil
        if playbackMessage?.contains("YouTube") == true { playbackMessage = nil }
        VisaGamesLog.append("provider blocked hint cleared — 有播到")
    }

    func dismissProviderBlocked() {
        guard showProviderBlocked else { return }
        showProviderBlocked = false
        mintVideoPickerOrderSeed(entry: "provider_blocked")
        VisaGamesLog.append("provider blocked dismiss — 返揀片 unavailable=\(providerBlockedUnavailableIDs.count)")
        logShellBranch(context: "providerBlockedDismiss")
    }

    private func clearProviderBlockedVisaState() {
        providerBlockedState = ProviderBlockedPolicy.CreditState()
        providerBlockedUnavailableIDs = []
        showProviderBlocked = false
        providerBlockedLoadStartedAt = nil
    }

    /// Policy (tick) or D8 navigation stop. v0.12.0: in child play, no time left → Time's up
    /// (was: clear id → picker with a dead budget while the road kept ticking).
    func stopScopedPlayback(reason: PlaybackStopReason) {
        let stoppedID = activePlayVideoID
        let isChild = session.mode == .play
        switch reason {
        case .budgetExhausted: pendingVideoStopReason = isChild ? .budgetExhausted : .previewStopped
        case .sessionExpired: pendingVideoStopReason = isChild ? .visaExpired : .previewStopped
        case .navigationRejected: pendingVideoStopReason = isChild ? .navGuard : .previewStopped
        case .providerBlocked: pendingVideoStopReason = isChild ? .blocked : .previewStopped
        case .notAllowlisted, .invalidVideoID: pendingVideoStopReason = .unknown
        }
        let route = VideoEndRouting.afterPlaybackStopped(reason: reason, isChildPlay: isChild)
        if isChild,
           let id = stoppedID,
           IncompletePlaybackPolicy.shouldSaveOnStop(
            isChildPlay: true,
            reason: reason,
            positionSeconds: lastKnownPlaybackSeconds
           ),
           let position = lastKnownPlaybackSeconds {
            persistLastIncomplete(videoID: id, positionSeconds: position, reason: reason.rawValue)
        }
        activePlayVideoID = nil
        pendingVideoStopReason = nil
        activePlayStartSeconds = nil
        lastKnownPlaybackSeconds = nil
        switch reason {
        case .budgetExhausted: playbackMessage = "觀看時間用完，已停止。 / Stopped: budget empty."
        case .sessionExpired: playbackMessage = "簽證到期，已停止。 / Stopped: visa expired."
        case .navigationRejected: playbackMessage = "已阻擋連結。 / Link blocked (D8)."
        case .providerBlocked: playbackMessage = "YouTube 暫時睇唔到（網絡／VPN？）。 / YouTube blocked (network/VPN?)."
        default: playbackMessage = "已停止播放。 / Playback stopped."
        }
        VisaGamesLog.append(
            "playback stop — 停止播放 id=\(stoppedID ?? "nil") reason=\(reason.rawValue) route=\(route) mode=\(session.mode)"
        )
        if route == .timesUp {
            finishPlayVisaToTimesUp(reason: "stop-\(reason.rawValue)")
        } else if route == .videoPicker {
            mintVideoPickerOrderSeed(entry: "stop_return")
        }
    }

    /// ScopedPlayer reported YouTube ended (state 0) for the current allowlisted video.
    /// Time left → same visa back to `VideoPickerView`; no time left → Time's up board.
    func handleScopedPlaybackEnded(videoID: String) {
        let now = Date()
        let budget = remainingViewingBudget(at: now)
        let route = VideoEndRouting.afterVideoEnded(
            isChildPlay: session.mode == .play,
            hasActiveVideo: activePlayVideoID == videoID,
            remainingViewingBudgetSeconds: budget,
            sessionEndsAt: session.snapshot.endsAt,
            now: now
        )
        VisaGamesLog.append(
            "video ended — 片播完 id=\(videoID) route=\(route) mode=\(session.mode) viewing=\(Int(budget)) visaLeft=\(session.remaining(at: now))s"
        )
        if route != .ignore { pendingVideoStopReason = .ended }
        defer { pendingVideoStopReason = nil }
        switch route {
        case .videoPicker:
            clearLastIncomplete(reason: "ended")
            activePlayVideoID = nil
            activePlayStartSeconds = nil
            lastKnownPlaybackSeconds = nil
            playbackMessage = nil
            // Clip ended with time left: a new visit, a new deck. Refused picks do not come through here.
            mintVideoPickerOrderSeed(entry: "ended_time_left")
            VisaGamesLog.append("video ended → picker — 返揀片 visaLeft=\(session.remaining(at: now))s")
            logShellBranch(context: "videoEnded")
        case .timesUp:
            // Natural end with no time left: clear cursor (video finished).
            clearLastIncomplete(reason: "ended")
            activePlayStartSeconds = nil
            lastKnownPlaybackSeconds = nil
            finishPlayVisaToTimesUp(reason: "videoEnded")
        case .stopPreview:
            activePlayVideoID = nil
            activePlayStartSeconds = nil
            lastKnownPlaybackSeconds = nil
            playbackMessage = "影片播完。 / Video finished."
        case .ignore:
            break
        }
    }

    /// No viewing time left during child play: end the play visa so the existing visa-ended
    /// seam in `update` shows Time's up (park and sleep). Never used for parent preview.
    private func finishPlayVisaToTimesUp(reason: String) {
        activePlayVideoID = nil
        activePlayStartSeconds = nil
        lastKnownPlaybackSeconds = nil
        guard session.mode == .play else { return }
        let now = Date()
        VisaGamesLog.append(
            "visa end → timesUp — 冇時間喇 reason=\(reason) viewing=\(Int(remainingViewingBudget(at: now))) visaLeft=\(session.remaining(at: now))s"
        )
        guideVoice.stop()
        pendingVisaEndReason = "no_time_left"
        update { $0.endPlayVisa(now: now) }
        pendingVisaEndReason = nil
        logShellBranch(context: "timesUp-\(reason)")
    }

    /// Real length from the player → parent card chip only (D4 `durationSeconds` unchanged).
    func recordPlayerDuration(videoID: String, seconds: TimeInterval) {
        perf.playDuration(video: videoID, seconds: seconds)
        var next = allowlist
        guard next.recordPlayerDuration(id: videoID, seconds: seconds) else { return }
        allowlist = next
        allowlistStore.save(next)
        VisaGamesLog.append("allowlist duration — 片長 id=\(videoID) seconds=\(Int(seconds.rounded()))")
    }

    /// Parent card: stop the inline preview player.
    func stopParentPreview() {
        guard session.mode == .parent else { return }
        pendingVideoStopReason = .previewStopped
        activePlayVideoID = nil
        pendingVideoStopReason = nil
        playbackMessage = nil
    }

    /// Parent-only: reveal the active ScopedPlayer log directory in Finder.
    func openScopedPlayerLogsFolder() {
        guard session.mode == .parent else { return }
        VisaGamesLog.openActiveDirectory()
        let path = VisaGamesLog.activeLogDirectory.path
        playbackMessage = "日誌資料夾已開啟。 / Logs folder opened.\n" + path
        VisaGamesLog.append("openLogsFolder — 開啟日誌 path=\(path)")
    }

    // MARK: - 連一連 / Line Match (v0.23.0, ADR 0012)

    /// The 連一連 board on screen: the playtest copy while a parent is reviewing it.
    var currentLineMatchBoard: LineMatchBoard {
        lineMatchUsesPlaytest ? playtestLineMatchBoard : lineMatchBoard
    }

    private var lineMatchUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isLineMatchFamily == true }

    /// Runs one board change when input is open (round on 連一連, not in a Think Pause), then
    /// refreshes the round's `round_result` extras. Nil = input ignored.
    private func changeLineMatchBoard<T>(_ change: (inout LineMatchBoard) -> T) -> T? {
        // Guided rounds have no free lines, 擦晒 or 完成.
        guard currentLineMatchGuidedBoard == nil else { return nil }
        if lineMatchUsesPlaytest {
            guard !playtestChoicesLocked else { return nil }
            var board = playtestLineMatchBoard
            let result = change(&board)
            playtestLineMatchBoard = board
            perf.playtestResultExtra(board.resultFields)
            return result
        }
        guard session.mode == .lock, taskRoundOpen, activeActivityKind?.isLineMatchFamily == true else { return nil }
        guard !choicesLocked else {
            perf.roundMashTap()
            return nil
        }
        var board = lineMatchBoard
        let result = change(&board)
        lineMatchBoard = board
        perf.roundResultExtra(board.resultFields)
        return result
    }

    private func showLineMatchNotice(_ prompt: SpokenPrompt) {
        lineMatchNotice = prompt
        guideVoice.speak(prompt)
    }

    /// Pen down at a stage point (1280 × 720 units). Returns the row the truck draws from.
    func lineMatchBeginDrag(x: Double, y: Double) -> Int? {
        let start = changeLineMatchBoard { $0.beginDrag(at: LineMatchPoint(x: x, y: y)) }
        switch start {
        case .started(let row)?:
            lineMatchNotice = nil
            return row
        case .wrongDirection?:
            // Motor slip, never a miss (design §6 step 6; counted as `wrong_direction`).
            showLineMatchNotice(SpokenPrompt(key: "lineMatch.startGreen",
                                             traditionalChinese: LineMatchCopy.startGreenTraditionalChinese,
                                             english: LineMatchCopy.startGreenEnglish))
            VisaGamesLog.append("lineMatch wrong direction — 由綠點開始 (no miss)")
            return nil
        default:
            return nil
        }
    }

    /// Pen up. Joins the line or lets it spring back; never judged here (D3).
    func lineMatchEndDrag(x: Double, y: Double) {
        guard let outcome = changeLineMatchBoard({ $0.endDrag(at: LineMatchPoint(x: x, y: y)) }) else { return }
        let board = currentLineMatchBoard
        switch outcome {
        case .joined(_, let slot, _), .unchanged(_, let slot):
            // Read the card that was joined, never whether it is right (design §6 step 4–5).
            if let pair = board.question.rightPair(atSlot: slot) {
                guideVoice.speak(SpokenPrompt(key: "lineMatch.word.\(pair.key)",
                                              traditionalChinese: pair.labelTraditionalChinese,
                                              english: pair.labelEnglish))
            }
        case .retracted:
            VisaGamesLog.append("lineMatch line retracted — 彈返 (incomplete_stroke, no miss)")
        case .ignored:
            break
        }
    }

    /// Gesture lost (window change, system cancel): the live line is dropped.
    func lineMatchCancelDrag() {
        if lineMatchUsesPlaytest {
            playtestLineMatchBoard.cancelDrag()
        } else {
            lineMatchBoard.cancelDrag()
        }
    }

    /// 擦晒: clears unjudged lines only. 3 s cooldown, 4th use nudges 完成, 6th hides it.
    func lineMatchErase() {
        let clock = Date().timeIntervalSinceReferenceDate
        guard let outcome = changeLineMatchBoard({ $0.erase(now: clock) }) else { return }
        guard case .cleared(let lines, let nudge, let hidden) = outcome else { return }
        if nudge {
            showLineMatchNotice(SpokenPrompt(key: "lineMatch.tryDone",
                                             traditionalChinese: LineMatchCopy.tryDoneTraditionalChinese,
                                             english: LineMatchCopy.tryDoneEnglish))
        } else {
            lineMatchNotice = nil
        }
        VisaGamesLog.append(
            "lineMatch erase — 擦晒 lines=\(lines) uses=\(currentLineMatchBoard.eraserUses) nudge=\(nudge) hidden=\(hidden)"
        )
    }

    /// 完成: judged once. Any wrong line = one miss (existing wrong-answer policy); right lines
    /// stay green, wrong ones clear. All right = the existing success flow.
    func lineMatchSubmit() {
        guard let outcome = changeLineMatchBoard({ $0.submit() }) else { return }
        let board = currentLineMatchBoard
        switch outcome {
        case .notReady(let missing):
            showLineMatchNotice(SpokenPrompt(key: "lineMatch.notReady",
                                             traditionalChinese: LineMatchCopy.notReadyTraditionalChinese,
                                             english: LineMatchCopy.notReadyEnglish))
            VisaGamesLog.append("lineMatch done not ready — 仲有未連 missing=\(missing) (no miss)")
        case .judged(let judgement):
            lineMatchNotice = nil
            pendingAnswerRecord = board.submitRecord(judgement)
            VisaGamesLog.append(
                "lineMatch done — 完成 submit=\(board.submits) right=\(judgement.correct.count) wrong=\(judgement.wrong.count) item=\(board.question.itemID)"
            )
            if lineMatchUsesPlaytest {
                let evaluation: ActivityEvaluation = judgement.solved ? .correct(assisted: playtestHintUsed) : .incorrect
                playtestHandle(evaluation, selectionLabel: LineMatchSubmit.choice)
            } else {
                let evaluation: ActivityEvaluation = judgement.solved ? .correct(assisted: entryHintUsed) : .incorrect
                handleEvaluation(evaluation, selectionLabel: LineMatchSubmit.choice)
            }
            pendingAnswerRecord = nil
        case .ignored:
            break
        }
    }

    // MARK: 連一連 guided roads (v0.24.0, ADR 0013)

    /// The guided board on screen (playtest copy while a parent reviews it). Nil = free match.
    var currentLineMatchGuidedBoard: LineMatchGuidedBoard? {
        lineMatchUsesPlaytest ? playtestLineMatchGuidedBoard : lineMatchGuidedBoard
    }

    /// Guided input is open: the round (or playtest) is on 連一連 and not finished.
    private var guidedInputOpen: Bool {
        if lineMatchUsesPlaytest { return !playtestCompleted && playtestLineMatchGuidedBoard != nil }
        return session.mode == .lock && taskRoundOpen && activeActivityKind?.isLineMatchFamily == true
            && !activityJustCompleted && lineMatchGuidedBoard != nil
    }

    /// The view drives the truck locally and hands the board over on pen-up and when a road is
    /// done. Only a board that grew from the current one is taken (never a stale copy). A newly
    /// finished road reads its word (Cantonese, then English); the last one ends the round.
    func lineMatchGuidedCommit(_ next: LineMatchGuidedBoard) {
        guard guidedInputOpen, let current = currentLineMatchGuidedBoard else { return }
        guard next.isMonotonicSuccessor(of: current) else {
            VisaGamesLog.append("lineMatch guided commit refused — 舊版本 item=\(next.question.itemID)")
            return
        }
        guard next != current else { return }
        if lineMatchUsesPlaytest {
            playtestLineMatchGuidedBoard = next
            perf.playtestResultExtra(next.resultFields)
        } else {
            lineMatchGuidedBoard = next
            perf.roundResultExtra(next.resultFields)
        }
        if lineMatchNotice != nil, next.progress != current.progress { lineMatchNotice = nil }
        let finished = next.doneRows.dropFirst(current.doneRows.count)
        guard let row = finished.last, next.question.pairs.indices.contains(row) else { return }
        let pair = next.question.pairs[row]
        guideVoice.speakWordCue(LineMatchGuidedCopy.cue(pair))
        VisaGamesLog.append(
            "lineMatch guided road — 送到 row=\(row) word=\(pair.key) done=\(next.doneRows.count)/\(next.roads.count) offPath=\(next.offPathCount) (no miss)"
        )
        guard next.isComplete, !current.isComplete else { return }
        // Let the word be heard, then the existing success flow (no 完成 in guided mode).
        let token = lineMatchUsesPlaytest ? playtestChoiceDealSeed : choiceDealSeed
        let playtest = lineMatchUsesPlaytest
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.finishGuidedRound(token: token, playtest: playtest)
        }
    }

    /// Every road is driven. Practice only: no `answer_attempt`, no miss, no Think Pause —
    /// the child round goes straight to the usual stamp / visa (not assisted).
    private func finishGuidedRound(token: String, playtest: Bool) {
        if playtest {
            guard isParentPlaytest, playtestKind?.isLineMatchFamily == true, playtestChoiceDealSeed == token,
                  !playtestCompleted, playtestLineMatchGuidedBoard?.isComplete == true else { return }
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)
            playtestLastCorrectID = LineMatchMode.guided.rawValue
            playtestCompleted = true
            playtestFuelMessage = nil
            VisaGamesLog.append("playtest guided done — 試玩引導完成 local no visa")
            return
        }
        guard session.mode == .lock, taskRoundOpen, activeActivityKind?.isLineMatchFamily == true, choiceDealSeed == token,
              !activityJustCompleted, lineMatchGuidedBoard?.isComplete == true else { return }
        guard pendingAwardMinutes > 0 else {
            VisaGamesLog.append("lineMatch guided done blocked — pending=0 → depot")
            returnToDepotOutOfFuel()
            return
        }
        lastCorrectChoiceID = LineMatchMode.guided.rawValue
        lastIncorrectChoiceID = nil
        activityJustCompleted = true
        VisaGamesLog.append(
            "lineMatch guided done — 全部送到 item=\(lineMatchBoard.question.itemID) earnedMin=\(pendingAwardMinutes) (practice, no mastery)"
        )
        applyEntrySuccess(assisted: false)
    }

    /// Pen down on a red dot / picture: 「由綠點開始啊！」. Never a miss.
    func lineMatchGuidedWrongStart() {
        guard guidedInputOpen else { return }
        showLineMatchNotice(LineMatchGuidedCopy.wrongStartPrompt)
        VisaGamesLog.append("lineMatch guided wrong start — 由綠點開始 (no miss)")
    }

    /// The off-road hint just appeared: Stampy says it at most once per road.
    func lineMatchGuidedHintShown(row: Int) {
        guard guidedInputOpen else { return }
        guard guidedHintSpokenRows.insert(row).inserted else { return }
        guideVoice.speak(LineMatchGuidedCopy.offRoadPrompt)
        VisaGamesLog.append("lineMatch guided hint — 架車等緊你 row=\(row) (no miss)")
    }

    // MARK: 連一連 parent settings (shared by 沿路送 / 沿路過橋 / 自己配)


    func setLineMatchTolerance(_ tolerance: LineMatchTolerance) {
        guard session.mode == .parent, tolerance != lineMatchSettings.tolerance else { return }
        saveLineMatchSettings(lineMatchSettings.withTolerance(tolerance), what: "tolerance",
                              value: tolerance.rawValue)
    }

    func adjustLineMatchWeight(_ category: LineMatchCategory, steps: Int) {
        guard session.mode == .parent else { return }
        guard let next = lineMatchSettings.adjusting(category, steps: steps) else {
            lineMatchSettingsBanner = "最少要留一個類別 / Keep at least one category"
            return
        }
        saveLineMatchSettings(next, what: "category_weight", value: "\(category.rawValue):\(next.weight(category))")
    }

    func resetLineMatchMix() {
        guard session.mode == .parent else { return }
        saveLineMatchSettings(lineMatchSettings.withDefaultMix(), what: "category_mix", value: "default")
    }

    private func saveLineMatchSettings(_ next: LineMatchSettings, what: String, value: String) {
        lineMatchSettings = next
        lineMatchSettingsStore.save(next)
        lineMatchSettingsBanner = nil
        perf.lineMatchSettingChanged(what: what, value: value, mix: next.mixDescription)
        VisaGamesLog.append("lineMatch settings — 連一連設定 \(what)=\(value) mix=\(next.mixDescription) tolerance=\(next.tolerance.rawValue)")
    }

    // MARK: - 畫線畫形 / Lines & Shapes (v0.25.0, ADR 0014)

    private func makeShapeTraceBoard(seed: String, kind: ActivityKind, avoidingItem: String?) -> ShapeTraceBoard {
        let question = ShapeTraceGenerator.make(seed: seed, kind: kind, settings: shapeTraceSettings,
                                                avoidingItem: avoidingItem)
        return ShapeTraceBoard(question: question,
                               tolerance: shapeTraceSettings.effectiveTolerance(lineMatch: lineMatchSettings.tolerance),
                               directionHint: shapeTraceSettings.directionHint)
    }

    private var shapeTraceUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isShapeTraceFamily == true }

    /// The shape-trace board on screen (playtest copy while a parent reviews it).
    var currentShapeTraceBoard: ShapeTraceBoard? {
        shapeTraceUsesPlaytest ? playtestShapeTraceBoard : shapeTraceBoard
    }

    private var shapeTraceInputOpen: Bool {
        if shapeTraceUsesPlaytest { return !playtestCompleted && playtestShapeTraceBoard != nil }
        return session.mode == .lock && taskRoundOpen && activeActivityKind?.isShapeTraceFamily == true
            && !activityJustCompleted && shapeTraceBoard != nil
    }

    /// The view drives the vehicle on a local copy and hands the board over on pen-up and at
    /// every milestone (corner, stroke, shape). Only a board that grew from the current one is
    /// taken. Corners and stroke ends say 「停！」 (corner stop on); a finished shape says its
    /// name, Cantonese then English (「三角形、triangle」); the last one ends the round.
    func shapeTraceCommit(_ next: ShapeTraceBoard) {
        guard shapeTraceInputOpen, let current = currentShapeTraceBoard else { return }
        guard next.isMonotonicSuccessor(of: current) else {
            VisaGamesLog.append("shapeTrace commit refused — 舊版本 item=\(next.question.itemID)")
            return
        }
        guard next != current else { return }
        if shapeTraceUsesPlaytest {
            playtestShapeTraceBoard = next
            perf.playtestResultExtra(next.resultFields)
        } else {
            shapeTraceBoard = next
            perf.roundResultExtra(next.resultFields)
        }
        if shapeTraceNotice != nil, next.strokesDone != current.strokesDone || next.progress > current.progress + 20 {
            shapeTraceNotice = nil
        }
        let coaching = shapeTraceSettings.cornerStop
        if next.erases > current.erases {
            // ★★★ 擦晒: the current shape only (finished shapes never change). Never a miss.
            if next.erasesThisShape == ShapeTraceBoard.eraserNudgeAt { showShapeTraceNotice(ShapeTraceCopy.eraserNudgePrompt) }
            VisaGamesLog.append(
                "shapeTrace 擦晒 shape=\(next.shapeIndex) presses=\(next.erasesThisShape) hidden=\(next.eraserHidden) (no miss)"
            )
        }
        if next.shapeIndex > current.shapeIndex, next.shapes.indices.contains(current.shapeIndex) {
            let shape = next.shapes[current.shapeIndex]
            // Lines: the next line's start words follow the cue (「打直，向落！」). Shapes: the first
            // of its group this round adds the link (「正方形好似「口」字！」); a built car says 嘟嘟.
            let follow: SpokenPrompt?
            if next.isComplete, next.question.scene == .garage {
                follow = ShapeTraceCopy.buildDonePrompt
            } else if let index = next.currentShape, next.shapes[index].kind.isLine {
                follow = ShapeTraceCopy.start(next.shapes[index].kind)
            } else if !shape.kind.isLine,
                      !next.shapes.prefix(current.shapeIndex).contains(where: { $0.kind.mixGroup == shape.kind.mixGroup }) {
                follow = ShapeTraceCopy.link(shape.kind)
            } else {
                follow = nil
            }
            guideVoice.speakWordCue(ShapeTraceCopy.cue(shape.kind), then: follow)
            VisaGamesLog.append(
                "shapeTrace shape done — 畫好 slot=\(shape.slot) kind=\(shape.kind.rawValue) done=\(next.shapeIndex)/\(next.shapes.count) offPath=\(next.offPathCount) lifts=\(next.lifts) (practice, no miss)"
            )
        } else if next.strokesDone > current.strokesDone {
            if coaching { guideVoice.speak(ShapeTraceCopy.stopPrompt) }
            VisaGamesLog.append("shapeTrace stroke done — 停 shape=\(current.shapeIndex) stroke=\(current.strokeIndex)")
        } else if next.cornersReached.count > current.cornersReached.count {
            if coaching { guideVoice.speak(ShapeTraceCopy.cornerPrompt) }
            VisaGamesLog.append("shapeTrace corner — 停！轉彎！ shape=\(next.shapeIndex) stroke=\(next.strokeIndex)")
        } else if next.cornerOvershoots > current.cornerOvershoots {
            if coaching { showShapeTraceNotice(ShapeTraceCopy.cornerPrompt) }
            VisaGamesLog.append("shapeTrace corner overshoot — 衝過角位 (tag only, no miss)")
        }
        guard next.isComplete, !current.isComplete else { return }
        let token = shapeTraceUsesPlaytest ? playtestChoiceDealSeed : choiceDealSeed
        let playtest = shapeTraceUsesPlaytest
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            self?.finishShapeTraceRound(token: token, playtest: playtest)
        }
    }

    /// Everything is drawn. Practice only: no `answer_attempt`, no miss — the child round goes
    /// straight to the usual stamp / visa (not assisted). A finished 試玩 unlocks the stars (D11).
    private func finishShapeTraceRound(token: String, playtest: Bool) {
        if playtest {
            guard isParentPlaytest, let kind = playtestKind, kind.isShapeTraceFamily, playtestChoiceDealSeed == token,
                  !playtestCompleted, playtestShapeTraceBoard?.isComplete == true else { return }
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)
            playtestLastCorrectID = "shape_trace"
            playtestCompleted = true
            playtestFuelMessage = nil
            if parentPlaytestLog.playtestedOn(kind) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }
            }
            VisaGamesLog.append("playtest shapeTrace done — 試玩畫線畫形完成 kind=\(kind.rawValue) stars unlocked, no visa")
            return
        }
        guard session.mode == .lock, taskRoundOpen, activeActivityKind?.isShapeTraceFamily == true,
              choiceDealSeed == token, !activityJustCompleted, shapeTraceBoard?.isComplete == true else { return }
        guard pendingAwardMinutes > 0 else {
            VisaGamesLog.append("shapeTrace done blocked — pending=0 → depot")
            returnToDepotOutOfFuel()
            return
        }
        lastCorrectChoiceID = "shape_trace"
        lastIncorrectChoiceID = nil
        activityJustCompleted = true
        VisaGamesLog.append(
            "shapeTrace done — 全部畫好 item=\(shapeTraceBoard?.question.itemID ?? "") earnedMin=\(pendingAwardMinutes) (practice, no mastery)"
        )
        applyEntrySuccess(assisted: false)
    }

    private func showShapeTraceNotice(_ prompt: SpokenPrompt) {
        shapeTraceNotice = prompt
        guideVoice.speak(prompt)
    }

    /// Pen down on another stroke's marker: 「由綠色箭嘴開始啊！」. Never a miss.
    func shapeTraceWrongStart() {
        guard shapeTraceInputOpen else { return }
        showShapeTraceNotice(ShapeTraceCopy.wrongStartPrompt)
        VisaGamesLog.append("shapeTrace wrong start — 由綠色箭嘴開始 (no miss)")
    }

    /// Pen down on the red end with the direction hint on: 「跟住箭嘴方向畫啊！」. Never a miss.
    func shapeTraceReverse() {
        guard shapeTraceInputOpen else { return }
        showShapeTraceNotice(ShapeTraceCopy.reversePrompt)
        VisaGamesLog.append("shapeTrace reverse start — 跟住箭嘴方向 (no miss)")
    }

    /// The off-path hint just appeared: said at most once per stroke.
    func shapeTraceHintShown(key: String) {
        guard shapeTraceInputOpen else { return }
        guard shapeTraceHintSpoken.insert(key).inserted else { return }
        guideVoice.speak(ShapeTraceCopy.offPathPrompt)
        VisaGamesLog.append("shapeTrace hint — 架車等緊你 stroke=\(key) (no miss)")
    }

    // MARK: 畫形狀設定 (shared by the shape-trace cards)

    func adjustShapeTraceWeight(_ shape: ShapeTraceMixShape, steps: Int) {
        guard session.mode == .parent else { return }
        guard let next = shapeTraceSettings.adjusting(shape, steps: steps) else {
            shapeTraceSettingsBanner = "最少要留一款形狀 / Keep at least one shape"
            return
        }
        saveShapeTraceSettings(next, what: "shape_weight", value: "\(shape.rawValue):\(next.weight(shape))")
    }

    func resetShapeTraceMix() {
        guard session.mode == .parent else { return }
        saveShapeTraceSettings(shapeTraceSettings.withDefaultMix(), what: "shape_mix", value: "default")
    }

    func setShapeTraceTolerance(_ tolerance: LineMatchTolerance?) {
        guard session.mode == .parent, tolerance != shapeTraceSettings.tolerance else { return }
        var next = shapeTraceSettings
        next.tolerance = tolerance
        saveShapeTraceSettings(next, what: "tolerance", value: tolerance?.rawValue ?? "follow_lineMatch")
    }

    func setShapeTraceDirectionHint(_ on: Bool) {
        guard session.mode == .parent, on != shapeTraceSettings.directionHint else { return }
        var next = shapeTraceSettings
        next.directionHint = on
        saveShapeTraceSettings(next, what: "direction_hint", value: on ? "on" : "off")
    }

    func setShapeTraceCornerStop(_ on: Bool) {
        guard session.mode == .parent, on != shapeTraceSettings.cornerStop else { return }
        var next = shapeTraceSettings
        next.cornerStop = on
        saveShapeTraceSettings(next, what: "corner_stop", value: on ? "on" : "off")
    }

    func setShapeTraceSlantLines(_ on: Bool) {
        guard session.mode == .parent, on != shapeTraceSettings.slantLines else { return }
        var next = shapeTraceSettings
        next.slantLines = on
        saveShapeTraceSettings(next, what: "slant_lines", value: on ? "on" : "off")
    }

    func setShapeTraceDotStyle(_ style: ShapeTraceDotStyle) {
        guard session.mode == .parent, style != shapeTraceSettings.dotStyle else { return }
        var next = shapeTraceSettings
        next.dotStyle = style
        saveShapeTraceSettings(next, what: "dot_style", value: style.rawValue)
    }

    private func saveShapeTraceSettings(_ next: ShapeTraceSettings, what: String, value: String) {
        shapeTraceSettings = next
        shapeTraceSettingsStore.save(next)
        shapeTraceSettingsBanner = nil
        perf.shapeTraceSettingChanged(what: what, value: value, mix: next.mixDescription)
        VisaGamesLog.append("shapeTrace settings — 畫形狀設定 \(what)=\(value) mix=\(next.mixDescription)")
    }

    // MARK: - Parent game catalog + playtest (no visa)

    func toggleMissionStar(kind: ActivityKind, star: ChildDifficulty) {
        guard session.mode == .parent else { return }
        // Only a saved (or corrupt) v2 selection scopes 搵完寫; before the first Save the
        // child keeps the v1 generator, which chooses its own write targets (build 78).
        if kind == .tapLetterWrite && !gameAssignment.isEnabled(kind, star: star)
            && (letterSelectionLoad.activeSelection != nil || letterSelectionLoad == .corruptV2) {
            guard let selection = letterSelectionLoad.activeSelection,
                  let bank = try? LetterWordBankCache.bundled.load(),
                  !selection.focus(for: .tapLetterWrite,
                    availability: LetterAvailability.resolve(bank: bank, decks: tapLetterDecks)).isEmpty else {
                gameAssignmentBanner = "呢組暫時玩唔到『搵完寫』。請先揀可寫嘅字母。 / Find & write can't play with these letters yet. Choose a letter that can be written first."
                return
            }
        }
        // D11: a shape-trace card gets its first star only after one full 試玩 (turning off is fine).
        if !gameAssignment.isEnabled(kind, star: star), !parentPlaytestLog.allowsStars(for: kind) {
            gameAssignmentBanner = ParentPlaytestLog.needsPlaytestBanner
            VisaGamesLog.append("game assignment refused — 試玩一次先開 kind=\(kind.rawValue) star=\(star.rawValue)")
            return
        }
        switch gameAssignment.toggling(kind, star: star) {
        case .updated(let next):
            gameAssignment = next
            recoverLetterTicket(.assignmentChanged)
            gameAssignmentStore.save(next)
            gameAssignmentBanner = nil
            perf.assignmentChanged(kind: kind, star: star.rawValue, on: next.isEnabled(kind, star: star))
            VisaGamesLog.append(
                "game assignment — 星級 kind=\(kind.rawValue) star=\(star.rawValue) on=\(next.isEnabled(kind, star: star))"
            )
        case .rejectedLastStar:
            gameAssignmentBanner = MissionGameAssignment.emptyTierBanner
            VisaGamesLog.append("game assignment rejected — 最後一個星級 star=\(star.rawValue)")
        }
    }

    /// Cover on parent settings. Does not call selectDifficulty, grant, or the ledger.
    func startPlaytest(kind: ActivityKind) {
        guard session.mode == .parent else { return }
        guard ActivityCatalog.playableKinds.contains(kind) else { return }
        stopParentPreview()
        discardPlaytestCover(reason: "restart")
        playtestHighlightedKind = nil
        playtestKind = kind
        playtestHintUsed = false
        playtestMissCount = 0
        playtestLastIncorrectID = nil
        playtestLastCorrectID = nil
        playtestCompleted = false
        playtestPendingMinutes = 5
        playtestStartingMinutes = 5
        playtestFuelMessage = nil
        playtestSequenceTaps = []
        playtestChoiceDealSeed = UUID().uuidString
        let level = playtestNextLevel[kind] ?? .l1
        playtestNextLevel[kind] = level.cycled
        playtestLevel = level
        playtestFindSameQuestion = ActivityCatalog.findSameQuestion(seed: playtestChoiceDealSeed, level: level)
        playtestCountQuestion = ActivityCatalog.countQuestion(seed: playtestChoiceDealSeed, level: level)
        let playtestLineMatchQuestion: LineMatchQuestion
        if let deal = kind.lineMatchDeal(missionLevel: level) {
            // Guided kinds pin geometry (straight = L1, bridge = L2); free match cycles L1→L2→L3.
            playtestLineMatchQuestion = ActivityCatalog.lineMatchQuestion(
                seed: playtestChoiceDealSeed, level: deal.level, settings: lineMatchSettings, mode: deal.mode)
        } else {
            playtestLineMatchQuestion = ActivityCatalog.lineMatchQuestion()
        }
        playtestLineMatchBoard = LineMatchBoard(question: playtestLineMatchQuestion,
                                                tolerance: lineMatchSettings.tolerance)
        playtestLineMatchGuidedBoard = playtestLineMatchQuestion.isGuided
            ? LineMatchGuidedBoard(question: playtestLineMatchQuestion, tolerance: lineMatchSettings.tolerance) : nil
        guidedHintSpokenRows = []
        lineMatchNotice = nil
        playtestShapeTraceBoard = kind.isShapeTraceFamily
            ? makeShapeTraceBoard(seed: playtestChoiceDealSeed, kind: kind, avoidingItem: nil) : nil
        shapeTraceHintSpoken = []
        shapeTraceNotice = nil
        // 畫直線・四方: its own 試玩 round (it reads the child's 識咗 and never writes it; it never uses the hold).
        playtestOrientedLineBoard = kind == .traceOrientedLines
            ? makeOrientedLineBoard(seed: playtestChoiceDealSeed, avoidingItem: nil) : nil
        playtestOrientedLineGuide = playtestOrientedLineBoard.map { OrientedLineGuideTally(question: $0.question) }
        resetOrientedLineTransient(lane: .playtest)
        if kind == .traceOrientedLines { orientedLineStartLine(playtest: true, lead: Self.orientedLineFirstLineLead) }
        playtestTapCountBoard = kind.isTapCountFamily
            ? makeTapCountBoard(seed: playtestChoiceDealSeed, kind: kind, avoidingItem: nil) : nil
        // 貓貓天平: its own 試玩 round (the same deal rules; it never uses the hold).
        playtestCatBalanceBoard = kind.isCatBalanceFamily
            ? makeCatBalanceBoard(seed: playtestChoiceDealSeed, kind: kind, avoidingItem: nil) : nil
        // 椰子糖車車迷宮: its own 試玩 round of the card's car game, walking the banks ★ → ★★ → ★★★ like every generated
        // card; it never uses the hold.
        playtestGardenMazeBoard = kind.isGardenMazeFamily
            ? makeGardenMazeBoard(seed: playtestChoiceDealSeed, kind: kind, level: level, avoidingItem: nil) : nil
        // 椰子糖貼紙拼圖: its own 試玩 round at the 試玩's walking tier (★ → ★★ → ★★★), from the bag the child's rounds
        // share (so a 試玩 never shows the outline just dealt); it never uses the hold.
        playtestStickerPuzzleBoard = kind.isStickerPuzzleFamily
            ? makeStickerPuzzleBoard(seed: playtestChoiceDealSeed, kind: kind, level: level, avoidingItem: nil) : nil
        playtestTapLetterBoard = kind.isTapLetterFamily ? makeTapLetterBoard(seed: playtestChoiceDealSeed, kind: kind, playtest: true) : nil
        tapLetterWriteRound = kind == .tapLetterWrite ? playtestTapLetterBoard.map { TapLetterWriteRound(deal: $0.deal) } : nil
        tapLetterGuideRun = nil
        tapLetterGuideSpeechGeneration += 1
        tapLetterCuspSpoken = false
        tapLetterBubble = nil
        tapLetterCelebrating = false
        tapLetterStrokeReveal = nil
        tapLetterPlaqueNudge = false
        tapLetterLastActionAt = Date().timeIntervalSinceReferenceDate
        tapLetterRoundStart = tapLetterLastActionAt
        tapLetterIdleSpoken = false
        tapLetterPenaltyPending = false
        playtestTapHanziBoard = kind.isTapHanziFamily ? makeTapHanziBoard(seed: playtestChoiceDealSeed, kind: kind, playtest: true) : nil
        playtestTapHanziWriteRound = nil
        resetTapHanziTransient()
        // patterns-sorting P1: a 邊個唔同類 試玩 reads the child's ladder step and never writes it; its reveal is its own.
        playtestOddOneOutBoard = kind == .oddOneOut
            ? makeOddOneOutBoard(seed: playtestChoiceDealSeed, level: level, playtest: true) : nil
        playtestReveal.reset()
        resetOddOneOutTransient(lane: .playtest)
        resetTapCountTransient()
        clearPlaytestThinkPause()
        let facts = dealFacts(kind: kind, seed: playtestChoiceDealSeed,
                              findSame: playtestFindSameQuestion, count: playtestCountQuestion,
                              lineMatch: playtestLineMatchBoard.question, shapeTrace: playtestShapeTraceBoard,
                              tapCount: playtestTapCountBoard, orientedLine: playtestOrientedLineBoard,
                              catBalance: playtestCatBalanceBoard)
        noteTapCountDealt(playtestTapCountBoard)
        noteCatBalanceDealt(playtestCatBalanceBoard)
        noteGardenMazeDealt(playtestGardenMazeBoard)
        noteStickerPuzzleDealt(playtestStickerPuzzleBoard)
        perf.playtestStarted(round: playtestChoiceDealSeed, kind: kind, pendingStart: playtestStartingMinutes,
                             facts: facts)
        VisaGamesLog.append("playtest start — 試玩 kind=\(kind.rawValue) level=\(level.code) item=\(facts.item) mode=parent visa=false")
    }

    /// 返回家長. Mode stays `.parent` until the settings bar Return / auto-lock says otherwise.
    func endPlaytestToParent() {
        guard session.mode == .parent, let kind = playtestKind else { return }
        discardPlaytestCover(reason: "backToParent")
        playtestHighlightedKind = kind
    }

    func speakPlaytestPrompt() {
        guard isParentPlaytest, let kind = playtestKind else { return }
        dispatchSpokenPrompt(kind: kind, playtest: true)
    }

    func playtestSelectEntry(id: String) {
        guard isParentPlaytest, playtestKind == .twoPictureChoose, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: twoPictureQuestion,
            selectedOptionID: id,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: id)
    }

    func playtestSelectFindSame(id: String) {
        guard isParentPlaytest, playtestKind == .findTheSame, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: playtestFindSameQuestion,
            selectedOptionID: id,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: id)
    }

    func playtestSelectCount(_ count: Int) {
        guard isParentPlaytest, playtestKind == .countVehicles, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: playtestCountQuestion,
            selectedCount: count,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: "count-\(count)")
    }

    func playtestSelectSequence(id assetID: String) {
        guard isParentPlaytest, playtestKind == .sequenceShortToLong else { return }
        guard playtestThinkEndsAt == nil, !playtestCompleted else { return }
        guard !playtestSequenceTaps.contains(assetID) else { return }
        let expected = activityEvaluator.nextExpectedAssetID(
            question: sequenceQuestion,
            tappedSoFar: playtestSequenceTaps
        )
        if expected != assetID {
            pendingSequenceContext = (playtestSequenceTaps.count + 1, expected, playtestSequenceTaps)
            playtestSequenceTaps = []
            playtestHandle(.incorrect, selectionLabel: assetID)
            pendingSequenceContext = nil
            return
        }
        let tappedBefore = playtestSequenceTaps
        playtestSequenceTaps.append(assetID)
        if playtestSequenceTaps.count < sequenceQuestion.orderedAssetIDs.count {
            perf.playtestAnswer(choice: assetID, correct: true, pendingBefore: playtestPendingMinutes,
                                pendingAfter: playtestPendingMinutes, hintOn: playtestHintUsed,
                                sequence: (tappedBefore.count + 1, expected, tappedBefore))
        } else {
            pendingSequenceContext = (tappedBefore.count + 1, expected, tappedBefore)
        }
        if playtestSequenceTaps.count == sequenceQuestion.orderedAssetIDs.count {
            let evaluation = activityEvaluator.evaluate(
                question: sequenceQuestion,
                orderedSelectionIDs: playtestSequenceTaps,
                hintUsed: playtestHintUsed
            )
            playtestHandle(evaluation, selectionLabel: "seq-complete")
            pendingSequenceContext = nil
        } else {
            VisaGamesLog.append("playtest sequence — 試玩車隊 local count=\(playtestSequenceTaps.count)")
        }
    }

    func playtestSelectHalfMatch(id: String) {
        guard isParentPlaytest, playtestKind == .halfMatch, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: halfMatchQuestion,
            selectedOptionID: id,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: id)
    }

    func playtestSelectShapeCousin(id: String) {
        guard isParentPlaytest, playtestKind == .shapeCousin, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: shapeCousinQuestion,
            selectedOptionID: id,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: id)
    }

    func playtestSelectCapacity(id: String) {
        guard isParentPlaytest, playtestKind == .capacityCompare, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: capacityCompareQuestion,
            selectedOptionID: id,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: id)
    }

    func playtestSelectMoreFewer(_ side: ParkingLotSide) {
        guard isParentPlaytest, playtestKind == .moreFewer, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: moreFewerQuestion,
            selectedSide: side,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: "lot-\(side.rawValue)")
    }

    func playtestSelectShadow(id: String) {
        guard isParentPlaytest, playtestKind == .shadowMatch, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: shadowMatchQuestion,
            selectedOptionID: id,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: id)
    }

    func playtestSelectEmptyBay(id: String) {
        guard isParentPlaytest, playtestKind == .emptyBay, !playtestChoicesLocked else { return }
        let evaluation = activityEvaluator.evaluate(
            question: emptyBayQuestion,
            selectedBayID: id,
            hintUsed: playtestHintUsed
        )
        playtestHandle(evaluation, selectionLabel: id)
    }

    /// Local miss / hint / fuel only. Never `applyEntrySuccess`, visa extend, or depot speech.
    private func playtestHandle(_ evaluation: ActivityEvaluation, selectionLabel: String) {
        guard WrongAnswerPolicy.shouldAcceptChoiceInput(choicesLocked: playtestThinkEndsAt != nil) else {
            return
        }
        guard !playtestCompleted else { return }
        switch evaluation {
        case .incorrect:
            playtestMissCount += 1
            playtestLastIncorrectID = selectionLabel
            playtestLastCorrectID = nil
            let before = playtestPendingMinutes
            playtestPendingMinutes = WrongAnswerPolicy.halvedPendingMinutes(playtestPendingMinutes)
            playtestFuelMessage = WrongAnswerCopy.fuelHalvedTraditionalChinese
            perf.playtestAnswer(choice: selectionLabel, correct: false, pendingBefore: before,
                                pendingAfter: playtestPendingMinutes, hintOn: playtestHintUsed,
                                sequence: pendingSequenceContext, record: pendingAnswerRecord)
            VisaGamesLog.append(
                "playtest incorrect — 試玩答錯 local selection=\(selectionLabel) pending \(before)→\(playtestPendingMinutes) misses=\(playtestMissCount)"
            )
            let flashed = selectionLabel
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                if self?.playtestLastIncorrectID == flashed {
                    self?.playtestLastIncorrectID = nil
                }
            }
            beginPlaytestThinkPause(now: Date())
        case .correct(let assisted):
            let answeredChoice = selectionLabel == "seq-complete"
                ? (playtestSequenceTaps.last ?? selectionLabel) : selectionLabel
            perf.playtestAnswer(choice: answeredChoice, correct: true, pendingBefore: playtestPendingMinutes,
                                pendingAfter: playtestPendingMinutes, hintOn: playtestHintUsed,
                                sequence: pendingSequenceContext, record: pendingAnswerRecord)
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: assisted)
            playtestLastCorrectID = selectionLabel
            playtestLastIncorrectID = nil
            playtestCompleted = true
            playtestFuelMessage = nil
            clearPlaytestThinkPause()
            guideVoice.stop()
            VisaGamesLog.append("playtest correct — 試玩完成 local no visa selection=\(selectionLabel)")
        }
    }

    private func beginPlaytestThinkPause(now: Date) {
        playtestLineMatchBoard.cancelDrag()
        playtestThinkEndsAt = now.addingTimeInterval(TimeInterval(WrongAnswerPolicy.thinkPauseSeconds))
        playtestThinkRemaining = WrongAnswerPolicy.thinkPauseSeconds
    }

    private func advancePlaytestThinkPauseIfNeeded(now: Date) {
        guard let ends = playtestThinkEndsAt else { return }
        guard playtestKind != nil, session.mode == .parent else {
            clearPlaytestThinkPause()
            return
        }
        let remaining = max(0, Int(ceil(ends.timeIntervalSince(now))))
        if remaining != playtestThinkRemaining {
            playtestThinkRemaining = remaining
        }
        if remaining == 0 {
            playtestThinkEndsAt = nil
            finishPlaytestThinkPause()
        }
    }

    private func finishPlaytestThinkPause() {
        playtestThinkRemaining = 0
        playtestFuelMessage = nil
        guard playtestKind != nil, !playtestCompleted else { return }
        perf.playtestPauseEnded()
        if playtestKind?.isLineMatchFamily == true {
            playtestLineMatchBoard.noteUnlocked(now: Date().timeIntervalSinceReferenceDate)
        }
        if playtestKind?.isTapCountFamily == true {
            tapCountAfterThinkPause(playtest: true)
            return
        }
        if playtestKind?.isTapLetterFamily == true {
            tapLetterAfterPause()
            return
        }
        if playtestKind?.isTapHanziFamily == true {
            tapHanziAfterPause()
            return
        }
        if playtestKind?.usesBoardAfterPause == true {
            oddOneOutAfterPause(playtest: true)
            return
        }
        // Fuel may hit 0. Stay on the cover — do not speak the depot line or end the visa.
        if ActivityHintPolicy.shouldAutoHint(afterMissCount: playtestMissCount), !playtestHintUsed {
            playtestHintUsed = true
            speakPlaytestPrompt()
            perf.playtestHint(afterMisses: playtestMissCount)
            VisaGamesLog.append("playtest auto-hint — 試玩提示 local misses=\(playtestMissCount)")
        }
    }

    private func clearPlaytestThinkPause() {
        playtestThinkEndsAt = nil
        playtestThinkRemaining = 0
    }

    /// Drops local playtest state. Does not write the ledger or change `session.mode`.
    private func discardPlaytestCover(reason: String) {
        guard playtestKind != nil || playtestThinkEndsAt != nil else { return }
        perf.abandonPlaytest(reason: "playtest_\(reason)")
        guideVoice.stop()
        playtestKind = nil
        playtestHintUsed = false
        playtestMissCount = 0
        playtestLastIncorrectID = nil
        playtestLastCorrectID = nil
        playtestCompleted = false
        playtestPendingMinutes = 5
        playtestStartingMinutes = 5
        playtestFuelMessage = nil
        playtestSequenceTaps = []
        playtestChoiceDealSeed = ""
        playtestShapeTraceBoard = nil
        shapeTraceNotice = nil
        playtestOrientedLineBoard = nil
        playtestOrientedLineGuide = nil
        orientedLineCaption = nil
        playtestTapCountBoard = nil
        playtestCatBalanceBoard = nil
        catBalanceCheckGeneration += 1
        playtestGardenMazeBoard = nil
        playtestStickerPuzzleBoard = nil
        playtestTapLetterBoard = nil
        tapLetterWriteRound = nil
        playtestTapHanziBoard = nil
        playtestTapHanziWriteRound = nil
        tapHanziBubble = nil
        playtestOddOneOutBoard = nil
        playtestReveal.reset()
        tapCountNotice = nil
        // Astra R2: only the 試玩's waiting miss goes (a child's own stays), with its bubble line and light.
        oddOneOutPendingMiss.drop(lane: .playtest)
        clearOddOneOutDisplay()
        clearPlaytestThinkPause()
        VisaGamesLog.append("playtest discard — 試玩收起 reason=\(reason)")
    }

    func resetStorage() {
        guard session.mode == .parent else { return }
        // Visa / ledger only. Mission-game star assignment stays in UserDefaults.
        do {
            let fresh = Snapshot(configured: true)
            let clearedResume = session.snapshot.lastIncomplete
            try store.save(fresh)
            storageFailed = false
            message = nil
            perf.abandonRound(reason: "reset_storage")
            resetTaskRound()
            pendingVideoStopReason = .storageReset
            activePlayVideoID = nil
            pendingVideoStopReason = nil
            // 清除簽證及重設儲存 never touches stats/ (Carter 3A): that is 「清除表現紀錄」.
            perf.visaEnded(reason: "reset")
            if let clearedResume {
                perf.resumeCleared(video: clearedResume.videoID, position: clearedResume.positionSeconds,
                                   reason: "storage_reset")
            }
            perf.marker("reset_storage")
            activePlayStartSeconds = nil
            lastKnownPlaybackSeconds = nil
            session = Session(snapshot: fresh, now: Date())
            changed?()
            VisaGamesLog.append("resetStorage — 重設儲存 (cleared resume cursor, game assignment kept)")
        } catch { message = "仍未能儲存。 / Storage is still unavailable." }
    }

    /// Parent 「離開程式」. Terminate on the next main-loop turn so the SwiftUI button action
    /// returns before `AppDelegate.prepareForTerminate` drops the hosting view (quit crash IPS
    /// 2026-10-01: layout re-entered ShellView.body during teardown).
    func quitFromParent() {
        guard session.mode == .parent else { return }
        VisaGamesLog.append("quit requested — 家長離開程式 activeVideo=\(activePlayVideoID ?? "nil")")
        pendingVideoStopReason = .appTerminate
        activePlayVideoID = nil
        pendingVideoStopReason = nil
        DispatchQueue.main.async {
            NSApp.terminate(nil)
        }
    }

    /// Tear down play/voice before NSHostingView/WKWebView die on quit (crash on terminate).
    func prepareForTerminate() {
        discardPlaytestCover(reason: "terminate")
        clearLetterPreview()
        weeklyReport.cancel()
        changed = nil
        draftTitleTask?.cancel()
        draftTitleTask = nil
        guideVoice.stop()
        pendingVideoStopReason = .appTerminate
        activePlayVideoID = nil
        pendingVideoStopReason = nil
        perf.endPlay(reason: .appTerminate, resumeSaved: false)
        perf.abandonRound(reason: "terminate")
        perf.terminate(reason: "quit")
        playbackMessage = nil
        authentication?.invalidate()
        authentication = nil
        authenticating = false
        parentDeadline = nil
        VisaGamesLog.append("prepareForTerminate — 離開前清播放／語音")
    }
}

final class KioskWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func makeFirstResponder(_ responder: NSResponder?) -> Bool {
        let tracing = ParentScrollDiagnostics.isActive
        if tracing {
            ParentScrollDiagnostics.record("FOCUS_REQUEST from=\(ParentScrollDiagnostics.responder(firstResponder)) requested=\(ParentScrollDiagnostics.responder(responder))")
        }
        let accepted = super.makeFirstResponder(responder)
        if tracing {
            ParentScrollDiagnostics.record("FOCUS_RESULT accepted=\(accepted) actual=\(ParentScrollDiagnostics.responder(firstResponder))")
        }
        return accepted
    }
}

/// Debug soak (ADR 0011). Off unless the process was launched with VISAGAMES_SOAK=1.
/// No shipped launch path (Info.plist, scripts, Desktop alias) sets it.
enum KioskSoak {
    static var isEnabled: Bool {
        ProcessInfo.processInfo.environment["VISAGAMES_SOAK"] == "1"
    }

    /// Parent → child round trips before the soak stops. Default 50.
    static var cycles: Int {
        guard let raw = ProcessInfo.processInfo.environment["VISAGAMES_SOAK_CYCLES"],
              let value = Int(raw), value > 0 else { return 50 }
        return value
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let model = AppModel()
    private let penSpark = PenSparkModel()
    private var window: KioskWindow!
    private var timer: Timer?
    private var keyMonitor: Any?
    private var pointerMonitor: Any?
    private var didPrepareTerminate = false
    private var screenRefitPending = false
    private var soakTimer: Timer?
    private var soakCycle = 0

    /// v0.21.5 (ADR 0011): set once at launch, never toggled on parent enter / exit.
    private static let kioskPresentationOptions: NSApplication.PresentationOptions = [
        .hideDock, .hideMenuBar, .disableAppleMenu, .disableProcessSwitching,
        .disableForceQuit, .disableSessionTermination, .disableHideApplication
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {
        VisaGamesLog.append("fonts — 字型 canvas=\(CanvasFont.isAvailable)")
        window = KioskWindow(contentRect: NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1280, height: 720),
                             styleMask: [.borderless], backing: .buffered, defer: false)
        window.title = "Visa Games / 簽證遊戲"
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.fullScreenDisallowsTiling]
        window.acceptsMouseMovedEvents = true
        // Constant kiosk presentation (ADR 0011): borderless, full screen, above the menu bar,
        // for setup, child and parent alike. Parent settings render inside this same window.
        // macOS 27: toggling these on parent exit, inside the model mutation, crashed in the
        // Swift runtime executor check (ShellView.body / MenuBarClientCore).
        window.level = .mainMenu + 1
        window.contentView = NSHostingView(rootView: ShellView(model: model, penSpark: penSpark))
        NSApp.presentationOptions = Self.kioskPresentationOptions
        fitWindowToScreen()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if self.model.session.blocksKey(isEscape: event.keyCode == 53,
                                            hasCommand: event.modifierFlags.contains(.command)) { return nil }
            // v0.27.0: the kiosk window has no Edit menu (ADR 0011), so ⌘V / ⌘C / ⌘X / ⌘A / ⌘Z
            // go to the first responder here. Parent mode only; child keys are blocked above.
            if let action = Self.editingAction(for: event, allowsExit: self.model.session.allowsExit),
               NSApp.sendAction(action, to: nil, from: nil) { return nil }
            return event
        }
        // Observe-only: feeds the pen glow and always passes the event on unchanged.
        pointerMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.mouseMoved, .leftMouseDown, .leftMouseDragged, .leftMouseUp, .tabletProximity]
        ) { [weak self] event in
            self?.penSpark.handle(event)
            return event
        }
        // v0.22.2: restore the Task hop. The 0.22.1 selector Timer coincided with a depot
        // hang (idle main thread); keep ticks on MainActor the same way as before ADR 0010.
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.model.tick()
                self?.penSpark.tick(now: Date())
            }
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(willSleep),
            name: NSWorkspace.willSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(didWake),
            name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        startSoakIfRequested()
    }

    private static func editingAction(for event: NSEvent, allowsExit: Bool) -> Selector? {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let shortcut = ParentEditingShortcut.shortcut(
            characters: event.charactersIgnoringModifiers,
            command: flags.contains(.command),
            otherModifiers: !flags.intersection([.control, .option, .shift]).isEmpty,
            allowsExit: allowsExit
        )
        switch shortcut {
        case .paste: return #selector(NSText.paste(_:))
        case .copy: return #selector(NSText.copy(_:))
        case .cut: return #selector(NSText.cut(_:))
        case .selectAll: return #selector(NSText.selectAll(_:))
        case .undo: return Selector(("undo:"))
        case nil: return nil
        }
    }

    @objc private func willSleep() { model.returnToChild(reason: "sleep") }
    @objc private func didWake() { model.tick() }
    /// Coalesced and deferred: never resize inside AppKit's screen-change callout.
    @objc private func screenChanged() {
        guard !screenRefitPending else { return }
        screenRefitPending = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.screenRefitPending = false
            self.fitWindowToScreen()
        }
    }

    /// Full-screen frame in every mode. Launch and the deferred screen-change refit only.
    private func fitWindowToScreen() {
        guard !didPrepareTerminate, let window = self.window,
              let screen = window.screen ?? NSScreen.main else { return }
        guard window.frame != screen.frame else { return }
        if model.session.mode == .parent {
            ParentScrollDiagnostics.record("WINDOW refit from=\(NSStringFromRect(window.frame)) to=\(NSStringFromRect(screen.frame))")
        }
        window.setFrame(screen.frame, display: true)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard model.session.allowsExit else { return .terminateCancel }
        prepareForTerminate()
        return .terminateNow
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool { false }
    func applicationWillTerminate(_ notification: Notification) {
        prepareForTerminate()
        NSApp.presentationOptions = []
    }

    /// Stop timers/monitors and drop hosting view before further SwiftUI layout on quit.
    /// IPS VisaGames-2026-10-01-084331 (v0.11.6/33): EXC_BAD_ACCESS in ShellView.body MainActor check
    /// during NSHostingView.layout while quitting from parent with live ScopedPlayer.
    private func prepareForTerminate() {
        guard !didPrepareTerminate else { return }
        didPrepareTerminate = true
        VisaGamesLog.append("terminate — 準備離開 teardown timer/monitors/hosting")
        timer?.invalidate()
        timer = nil
        soakTimer?.invalidate()
        soakTimer = nil
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        if let pointerMonitor {
            NSEvent.removeMonitor(pointerMonitor)
            self.pointerMonitor = nil
        }
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        model.prepareForTerminate()
        // Dismantle SwiftUI + WKWebView before AppKit continues terminate layout.
        window?.contentView = nil
        window?.delegate = nil
    }

    // MARK: Debug soak (ADR 0011)

    /// Alternates parent ↔ child every 1.5 s on an AppKit timer to reproduce the macOS 27
    /// executor crash. Only when launched with VISAGAMES_SOAK=1; stays running when done.
    private func startSoakIfRequested() {
        guard KioskSoak.isEnabled else { return }
        VisaGamesLog.append("soak start cycles=\(KioskSoak.cycles)")
        soakTimer = Timer.scheduledTimer(timeInterval: 1.5, target: self, selector: #selector(soakStep),
                                         userInfo: nil, repeats: true)
    }

    @objc private func soakStep() {
        guard KioskSoak.isEnabled, !didPrepareTerminate else { return }
        if model.session.mode == .parent {
            model.returnToChild(reason: "soak")
            if soakCycle >= KioskSoak.cycles {
                soakTimer?.invalidate()
                soakTimer = nil
                VisaGamesLog.append("soak done")
            }
        } else {
            soakCycle += 1
            VisaGamesLog.append("soak cycle \(soakCycle)")
            model.soakEnterParent()
        }
    }
}

struct ShellView: View {
    @ObservedObject var model: AppModel
    /// Not observed here, so only `PenSparkOverlay` re-renders while the pen moves.
    let penSpark: PenSparkModel

    /// Child content needs room for large task targets and the scoped player.
    private var usesCompactShell: Bool {
        model.session.mode == .lock || model.session.mode == .play
    }

    private var isChildMode: Bool {
        model.session.mode == .lock || model.session.mode == .play
    }

    private var playRoute: PlayStageRoute {
        PlayStageRoute.route(
            awaitingDeparture: model.awaitingDeparture,
            allowlistCount: model.allowlist.videos.count,
            activeVideoID: model.activePlayVideoID,
            hasResumeCandidate: model.resumeCandidate != nil
        )
    }

    /// True when `childOrLegacy` shows `WatchPlaybackView`.
    private var isWatching: Bool {
        !model.showTimesUp && model.session.mode == .play && playRoute == .watch
    }

    /// Clock chip C1: the screen `childOrLegacy` shows, from the same inputs in the same branch order (VisaCore
    /// `StatusRoute`), as a chip plan. Nil under parent controls and on the LM family until C4; on Watch the chip sits
    /// in the strip above the player (C5).
    private var statusChipPlan: StatusChipPlan? {
        StatusChipPlan(
            route: StatusRoute(mode: model.session.mode, providerBlocked: model.showProviderBlocked,
                               timesUp: model.showTimesUp, taskRoundOpen: model.taskRoundOpen,
                               letterTicketUnavailable: model.unavailableLetterTicket,
                               boardKind: model.activeActivityKind, playRoute: playRoute),
            activeKind: model.activeActivityKind,
            thinkPauseRemaining: model.thinkPauseRemainingSeconds
        )
    }

    /// v0.22.2: build the ZStack in place (no precomputed `content`). Skip ParentCornerLayer
    /// on the depot — DepotHomeView already embeds ParentCornerEntry; a second full-screen
    /// CanvasStage/GeometryReader overlay can steal ticket taps (hang sample: idle main thread).
    /// Actions stay explicit closures (ADR 0010).
    var body: some View {
        let childMode = isChildMode
        let watching = isWatching
        // Depot has its own parent corner; Watch uses the garage glyph (ADR 0007 §5).
        let onDepot = model.session.mode == .lock && !model.taskRoundOpen && !model.unavailableLetterTicket
        let showsParentCorner = childMode && !watching && !onDepot
        let statusChip = statusChipPlan
        return ZStack {
            childOrLegacy
            // Clock chip C1 (design §2.1 order: content, chip, parent corner, pen spark). Never hit-testable.
            if let statusChip {
                StatusClockLayer(plan: statusChip, launchUptime: model.launchUptime)
                    .equatable()
                    .ignoresSafeArea()
            }
            if showsParentCorner {
                ParentCornerLayer(onUnlock: { model.unlock() })
                    .ignoresSafeArea()
            }
            if childMode {
                PenSparkOverlay(model: penSpark)
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            model.logShellBranch(context: "shellAppear")
        }
    }

    @ViewBuilder
    private var childOrLegacy: some View {
        if model.session.mode == .parent {
            // v0.12.0: parent controls win over a pending Time's up board (shown again on Return).
            ParentSettingsView(model: model)
        } else if model.showProviderBlocked {
            ProviderBlockedView(onContinue: { model.dismissProviderBlocked() })
                .ignoresSafeArea()
        } else if model.showTimesUp {
            TimesUpView(
                ticket: model.timesUpTicket ?? model.resolvedPlayTicket,
                dockLeadingX: CGFloat(BayDock.chosen(seed: model.timesUpDockSeed).leadingX),
                onNewMission: { model.dismissTimesUp() },
                onSpeak: { model.guideSpeakTimesUp() }
            )
            .ignoresSafeArea()
        } else if model.session.mode == .lock && !model.taskRoundOpen && model.unavailableLetterTicket {
            LetterUnavailableTicketView(kinds: model.unavailableTicketKinds)
                .ignoresSafeArea()
        } else if model.session.mode == .lock && !model.taskRoundOpen {
            DepotHomeView(
                onSelect: { model.selectDifficulty(stars: $0.rawValue) },
                onSpeakPrompt: { model.speakDepotPrompt() },
                onParentUnlock: { model.unlock() }
            )
            .ignoresSafeArea()
            parentNotice
        } else if model.session.mode == .lock && model.taskRoundOpen {
            CanvasActivityHost(model: model)
                .ignoresSafeArea()
        } else if model.session.mode == .play {
            // Active visa never uses ADR 0006 legacyShell (cold start / grant without stars).
            playCanvasBoard(ticket: model.resolvedPlayTicket)
        } else {
            legacyShell
        }
    }

    @ViewBuilder
    private func playCanvasBoard(ticket: MissionTicket) -> some View {
        switch playRoute {
        case .stamp:
            StampSuccessView(
                ticket: ticket,
                earnedMinutes: model.earnedAwardMinutes > 0
                    ? model.earnedAwardMinutes
                    : (model.targetVisaMinutes ?? ticket.difficulty.minutes),
                dockLeadingX: CGFloat(BayDock.chosen(seed: model.departureDockSeed).leadingX),
                onGo: { model.confirmDeparture() },
                onSpeak: { model.guideSpeakStamped() },
                englishOnly: model.activeActivityKind?.isTapLetterFamily == true
            )
            .ignoresSafeArea()
        case .emptyAllowlist:
            EmptyAllowlistView(
                onReturn: { model.returnFromEmptyAllowlist() },
                onSpeak: { model.guideSpeakEmptyAllowlist() }
            )
            .ignoresSafeArea()
        case .resumeChoice:
            if let incomplete = model.resumeCandidate {
                ResumeChoiceView(
                    ticket: ticket,
                    incomplete: incomplete,
                    onContinue: { model.continueIncompleteVideo() },
                    onPickOther: { model.pickOtherFromResumeChoice() },
                    onSpeak: { model.guideSpeakResumeChoice() },
                    onSpeakOrPick: { model.guideSpeakResumeChoiceOrPick() },
                    onAppearLog: { model.resumeChoiceOpened() }
                )
                .ignoresSafeArea()
            } else {
                // Candidate vanished (allowlist remove) — fall through to picker.
                VideoPickerView(
                    ticket: ticket,
                    videos: model.pickerVideosInVisitOrder,
                    resumeCandidate: nil,
                    message: model.playbackMessage,
                    onPick: { model.pickVideo(id: $0) },
                    onContinue: nil,
                    onSpeak: { model.guideSpeakPickVideo() },
                    onAppearLog: { model.videoPickerOpened() },
                    onPageShown: { model.videoPickerPageShown(page: $0, via: $1) }
                )
                .ignoresSafeArea()
            }
        case .videoPicker:
            // Continue banner is fallback only: primary incomplete path is Resume Choice.
            // After Right 「揀片睇」the cursor is already cleared, so banner stays hidden.
            VideoPickerView(
                ticket: ticket,
                videos: model.pickerVideosInVisitOrder,
                resumeCandidate: model.resumeCandidate,
                message: model.playbackMessage,
                onPick: { model.pickVideo(id: $0) },
                onContinue: model.resumeCandidate == nil ? nil : { model.continueIncompleteVideo() },
                onSpeak: { model.guideSpeakPickVideo() },
                onAppearLog: { model.videoPickerOpened() },
                onPageShown: { model.videoPickerPageShown(page: $0, via: $1) }
            )
            .ignoresSafeArea()
        case .watch:
            WatchPlaybackView(
                ticket: ticket,
                videoID: model.activePlayVideoID,
                startSeconds: model.activePlayStartSeconds,
                progress: model.roadTimerProgress,
                onNavigationRejected: { model.stopScopedPlayback(reason: .navigationRejected) },
                onPlaybackEnded: { model.handleScopedPlaybackEnded(videoID: $0) },
                onDurationKnown: { model.recordPlayerDuration(videoID: $0, seconds: $1) },
                onCurrentTime: { model.notePlaybackCurrentTime(videoID: $0, seconds: $1) },
                onProviderBlocked: { model.handleProviderBlocked(videoID: $0, via: $1) },
                onParentUnlock: { model.unlock() }
            )
            .ignoresSafeArea()
        }
    }

    /// Parent-facing notice on the depot (storage or authentication messages).
    @ViewBuilder
    private var parentNotice: some View {
        if let message = model.message {
            VStack(spacing: 10) {
                Text(message)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                if model.needsParentAttention {
                    Button("家長 / Parent", action: { model.unlock() })
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(model.authenticating)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.9)))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 40)
        }
    }

    /// Setup + parent only. Child lock/play must never reach here (ADR 0007 canvas).
    @ViewBuilder
    private var legacyShell: some View {
        let theme = ThemePack.forID(model.themePaletteID)
        let accent = Color(rgb: theme.accent)
        let yellow = Color(rgb: theme.yellow)
        let sand = Color(rgb: theme.sand)
        ZStack {
            StorybookWorldBackground(theme: theme)
            SoftSunRoadAccent(yellow: yellow, accent: accent)
            if model.session.mode == .lock || model.session.mode == .play {
                VehicleParade(color: Color(rgb: theme.watermark), yellow: yellow)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 8)
                    .allowsHitTesting(false)
            }
            VStack(spacing: usesCompactShell ? 14 : 28) {
                if model.session.mode == .lock || model.session.mode == .play {
                    WoodenStationSign(
                        title: "簽證車廠 / Visa Depot",
                        subtitle: "先做再玩 / Do first, then play",
                        foreground: Color(rgb: theme.foreground),
                        yellow: yellow,
                        sand: sand
                    )
                } else {
                    Text("Visa Games / 簽證遊戲")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                    Text("先做再玩 / Do first, then play")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                }
                if !usesCompactShell {
                    Spacer(minLength: 8)
                }
                modeContent(theme: theme, accent: accent, yellow: yellow, sand: sand)
                    .layoutPriority(1)
                if let message = model.message {
                    Text(message).foregroundStyle(accent)
                        .font(.system(size: 22, design: .rounded))
                }
                if !usesCompactShell {
                    Spacer(minLength: 8)
                }
                // Child screens use the 3-second parent corner; setup and storage failures keep a visible button.
                if model.session.mode == .setup || (model.session.mode != .parent && model.needsParentAttention) {
                    Button("家長 / Parent", action: { model.unlock() })
                        .disabled(model.authenticating)
                        .tint(accent)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(usesCompactShell ? 24 : 48)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(Color(rgb: theme.foreground))
            // Legacy celebration only — canvas stamp (board 3) replaces this on the play path.
            if let id = model.successFeedbackID,
               model.session.mode == .lock,
               !model.awaitingDeparture {
                SuccessParkAnimation(color: accent, yellow: yellow)
                    .id(id)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 24)
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private func modeContent(theme: ThemePack, accent: Color, yellow: Color, sand: Color) -> some View {
        switch model.session.mode {
        case .setup:
            Text("請家長設定 / Parent setup required")
                .font(.system(size: 34, weight: .semibold, design: .rounded))
        case .lock:
            // Without an open round the canvas depot (DepotHomeView) is shown instead of this shell.
            if model.taskRoundOpen {
                entryGateContent(theme: theme, accent: accent, yellow: yellow, sand: sand)
            }
        case .play:
            VStack(spacing: 12) {
                Text("簽證時間 / Visa time: \(model.session.remaining(at: model.now)) 秒 / seconds")
                    .font(.system(size: 28, weight: .bold, design: .rounded)).monospacedDigit()
                    .foregroundStyle(yellow)
                if let videoID = model.activePlayVideoID {
                    ScopedPlayerView(
                        videoID: videoID,
                        onNavigationRejected: { model.stopScopedPlayback(reason: .navigationRejected) },
                        onPlaybackEnded: { model.handleScopedPlaybackEnded(videoID: $0) }
                    )
                    .frame(minHeight: 360, maxHeight: 900)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                } else if !model.allowlist.videos.isEmpty {
                    Button("播放准許影片 / Play allowlisted") {
                        if let id = model.nextShuffledAllowlistedVideoID() {
                            model.playAllowlisted(id: id)
                        }
                    }
                    .tint(yellow)
                } else {
                    Text("簽證已開始，請家長加入准許影片。 / Visa running. Ask a parent to add a video.")
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
                        .multilineTextAlignment(.center)
                }
                if let message = model.playbackMessage {
                    Text(message).font(.system(size: 22, design: .rounded))
                }
            }
        case .parent:
            // v0.12.0: `ParentSettingsView` (routed directly from `childOrLegacy`).
            EmptyView()
        }
    }

    /// Direct activity gate (v0.4.1 proven layout). Do not wrap in unbounded-height ScrollView
    /// inside the parent VStack — that collapses to ~0 height and hides the targets (v0.4.2 regression).
    @ViewBuilder
    private func entryGateContent(theme: ThemePack, accent: Color, yellow: Color, sand: Color) -> some View {
        Group {
            switch model.activeActivityKind {
            case .findTheSame:
                FindSameActivityView(
                    question: model.currentFindSameQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelect: { model.selectFindSameOption(id: $0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .countVehicles:
                CountActivityView(
                    question: model.currentCountQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelectCount: { model.selectCountChoice($0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .sequenceShortToLong:
                SequenceActivityView(
                    question: model.currentSequenceQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    tappedAssetIDs: model.sequenceTappedAssetIDs,
                    onTapAsset: { model.selectSequenceAsset(id: $0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .halfMatch:
                HalfMatchActivityView(
                    question: model.currentHalfMatchQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelect: { model.selectHalfMatchOption(id: $0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .shapeCousin:
                ShapeCousinActivityView(
                    question: model.currentShapeCousinQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelect: { model.selectShapeCousinOption(id: $0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .capacityCompare:
                CapacityCompareActivityView(
                    question: model.currentCapacityCompareQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelect: { model.selectCapacityOption(id: $0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .moreFewer:
                MoreFewerActivityView(
                    question: model.currentMoreFewerQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelectSide: { model.selectMoreFewerSide($0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .shadowMatch:
                ShadowMatchActivityView(
                    question: model.currentShadowMatchQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelect: { model.selectShadowMatchOption(id: $0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .emptyBay:
                EmptyBayActivityView(
                    question: model.currentEmptyBayQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelectBay: { model.selectEmptyBay(id: $0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            case .twoPictureChoose, .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge, .traceLines, .traceShapesArrows, .traceShapesFree,
                 .traceShapesDotted, .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish, .tapLetterAll, .tapLetterWrite,
                 .tapHanziAll, .tapHanziWrite, .patternNext, .patternMake, .oddOneOut, .sortGarages, .traceOrientedLines,
                 .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
                 .catBalanceAddEnglish, .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery,
                 .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge, .none:
                // Legacy shell is setup / parent only; 連一連 is canvas-only (CanvasActivityHost).
                EntryActivityView(
                    question: model.currentTwoPictureQuestion,
                    dealSeed: model.choiceDealSeed,
                    accent: accent,
                    yellow: yellow,
                    foreground: Color(rgb: theme.foreground),
                    sand: sand,
                    retryMessage: model.entryRetryMessage,
                    hintUsed: model.entryHintUsed,
                    onSelect: { model.selectEntryOption(id: $0) },
                    onHint: { model.useEntryHint() },
                    onSpeakPrompt: { model.speakEntryPrompt() }
                )
            }
        }
        .frame(maxWidth: .infinity, minHeight: 480, alignment: .top)
        .layoutPriority(1)
    }
}

// MARK: - Letters ABC / Find & flip

extension AppModel {
    private var tapLetterUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isTapLetterFamily == true }
    private var currentTapLetterKind: ActivityKind? { tapLetterUsesPlaytest ? playtestKind : activeActivityKind }

    var currentTapLetterBoard: TapLetterBoard? {
        tapLetterUsesPlaytest ? playtestTapLetterBoard : tapLetterBoard
    }

    private func clearLetterPreview() {
        previewLetterSchedule = nil; previewLetterProgress = nil; previewLetterDecks = nil
        previewLetterRoundIndex = nil; previewLetterWriteProgress = nil; previewStrokeOrderProgress = nil
    }

    /// Build 78: only a parent-saved v2 selection drives the child (ADR 0026). Missing,
    /// legacy and unreadable-v1 states keep the v1 generator (abcde, review every 4).
    private var activeLetterSelection: LetterSelectionSettings? { letterSelectionLoad.activeSelection }

    var letterParentLoad: LetterSelectionLoad { letterSelectionLoad }

    /// Every route that can change ticket eligibility (or leaves parent) gives the child the depot back.
    func recoverLetterTicket(_ route: LetterTicketDesk.Recovery) {
        guard letterTicketDesk.recover(route) else { return }
        VisaGamesLog.append("letter ticket unavailable cleared — \(route.rawValue)")
    }

    private func resetParentLetterResources() {
        parentLetterResources.reset()
    }

    /// Performance records changed (clear, 唔計呢段, 計返): the 90-day history may differ.
    /// Drops the cached snapshot and any in-flight load; pending waiters get a fresh load,
    /// and an open editor reloads (`letterResourcesRevision`). The recorder queue is serial,
    /// so a reload queued after the change reads the changed records.
    private func invalidateParentLetterResources(reason: String) {
        if let token = parentLetterResources.invalidate() { loadParentLetterResources(token: token) }
        letterResourcesRevision &+= 1
        VisaGamesLog.append("parent letters — history snapshot invalidated (\(reason))")
    }

    /// Bank + 90-day history for the parent letter editor. Built once per parent visit on the
    /// performance queue (after queued writes); never parses JSON or reads events on main.
    /// A cached value is delivered synchronously.
    func withLetterPickerResources(_ completion: @escaping @MainActor (LetterPickerResources) -> Void) {
        switch parentLetterResources.request(completion) {
        case .cached(let resources): completion(resources)
        case .queued: break
        case .startLoad(let token): loadParentLetterResources(token: token)
        }
    }

    private func loadParentLetterResources(token: Int) {
        perf.letterPickerResources(decks: tapLetterDecks, bankCache: .bundled) { [weak self] resources in
            guard let self, let waiters = self.parentLetterResources.deliver(resources, token: token) else { return }
            for waiter in waiters { waiter(resources) }
        }
    }

    private func eligibleLetterTicketPool(_ pool: [ActivityKind]) -> [ActivityKind] {
        guard let settings = activeLetterSelection else {
            return letterSelectionLoad == .corruptV2 ? pool.filter { !$0.isTapLetterFamily } : pool
        }
        guard let bank = try? LetterWordBankCache.bundled.load() else { return pool.filter { !$0.isTapLetterFamily } }
        return LetterTicketEligibility.eligible(pool, settings: settings, bank: bank,
            decks: tapLetterDecks, progress: tapLetterProgress)
    }

    /// The P3 host calls this authenticated boundary after its draft is reviewed. It validates
    /// against the same visit resources the Save check used (no disk read on main).
    @discardableResult func saveLetterSelection(_ draft: LetterSelectionSettings,
                                                resources: LetterPickerResources,
                                                repairCorruptV2: Bool = false) throws -> LetterSelectionSettings {
        guard session.mode == .parent else { throw LetterSelectionSettingsStore.StoreError.notParent }
        let before = letterSelectionLoad
        guard resources.bankAvailable else { throw LetterSelectionSettingsStore.StoreError.writeFailed }
        let writingAssigned = !gameAssignment.isHiddenFromMissions(.tapLetterWrite)
        let store = LetterSelectionSettingsStore()
        let saved = try store.save(draft, availability: resources.capabilities,
            writingAssigned: writingAssigned, allowedReview: Set(resources.history), at: Date(),
            repairCorruptV2: repairCorruptV2)
        ParentScrollDiagnostics.record("DRAFT save stored key=\(LetterSelectionSettingsStore.key) v2KeyPresent=\(store.defaults.object(forKey: LetterSelectionSettingsStore.key) != nil) readback=\(store.load() == .saved(saved)) revision=\(saved.revision) firstSave=\(before.activeSelection == nil)")
        letterSelectionLoad = .saved(saved)
        recoverLetterTicket(.lettersSaved)
        if before.effective != saved {
            let old = before.effective
            let firstSave: Bool
            if case .saved = before { firstSave = false } else { firstSave = true }
            let values: [(String, String, String?)] = [
                ("focus_letters", saved.focusLetters.joined(separator: " "), old?.focusLetters.joined(separator: " ")),
                ("review_letters", saved.reviewLetters.joined(separator: " "), old?.reviewLetters.joined(separator: " ")),
                ("review_every", String(saved.reviewEvery), old.map { String($0.reviewEvery) }),
                ("mirror_guard", saved.mirrorGuard ? "on" : "off", old.map { $0.mirrorGuard ? "on" : "off" })
            ]
            for (what, value, previous) in values where firstSave || previous != value {
                perf.tapLetterSettingChanged(what: what, value: value, revision: saved.revision)
            }
        }
        return saved
    }

    private func makeTapLetterBoard(seed: String, kind: ActivityKind, playtest: Bool) -> TapLetterBoard? {
        guard let bank = try? LetterWordBankCache.bundled.load() else { return nil }
        if let selection = activeLetterSelection {
            if playtest && previewLetterSchedule == nil {
                previewLetterSchedule = letterSelectionSchedule
                previewLetterProgress = tapLetterProgress
                previewLetterDecks = tapLetterDecks
                previewLetterRoundIndex = tapLetterRoundIndex
                previewLetterWriteProgress = letterWriteProgress
                previewStrokeOrderProgress = strokeOrderProgress
            }
            var schedule = playtest ? (previewLetterSchedule ?? letterSelectionSchedule) : letterSelectionSchedule
            let progress = playtest ? (previewLetterProgress ?? tapLetterProgress) : tapLetterProgress
            let decks = playtest ? (previewLetterDecks ?? tapLetterDecks) : tapLetterDecks
            let n = (playtest ? (previewLetterRoundIndex ?? tapLetterRoundIndex) : tapLetterRoundIndex) + 1
            let result = TapLetterGenerator.makeScoped(seed: seed, kind: kind, n: n,
                settings: selection, schedule: &schedule, progress: progress, decks: decks, bank: bank, now: Date())
            guard case .deal(let deal) = result else { return nil }
            if playtest { previewLetterSchedule = schedule }
            else { letterSelectionSchedule = schedule; LetterSelectionScheduleStore().save(schedule) }
            return TapLetterBoard(deal: deal)
        }
        guard letterSelectionLoad != .corruptV2 else { return nil }
        let n = tapLetterRoundIndex + 1
        guard let deal = TapLetterGenerator.make(seed: seed, n: n, settings: tapLetterSettings,
                                                 progress: tapLetterProgress, decks: tapLetterDecks,
                                                 bank: bank, now: Date()) else { return nil }
        return TapLetterBoard(deal: deal)
    }

    private func tapLetterFacts(_ board: TapLetterBoard?) -> PerfDealFacts {
        guard let board else { return PerfChoiceCatalog.facts(kind: currentTapLetterKind ?? .tapLetterAll, seed: "reference") }
        let deal = board.deal
        let rows = deal.board.rows.map { $0.joined() }
        let item = "tapLetter.\(currentTapLetterKind == .tapLetterWrite ? "write" : "all").\(deal.target).\(deal.board.letters.joined()).\(rows.joined(separator: "-"))"
        var extras: [String: PerfValue] = [
            "target": .string(deal.target), "board_set": .string(deal.board.letters.joined()),
            "rows": .strings(rows), "targets": .int(2), "path": .string(deal.legacySettings?.path.rawValue ?? deal.selection?.legacyPath.rawValue ?? tapLetterSettings.path.rawValue),
            "this_week": .strings(deal.legacySettings?.validWeek ?? deal.selection?.focusLetters ?? tapLetterSettings.validWeek), "lane": .string(deal.lane.rawValue),
            "guard": .string((deal.legacySettings?.mirrorGuard ?? deal.selection?.mirrorGuard ?? tapLetterSettings.mirrorGuard) ? "on" : "off"),
            "glyph_scale": .double(deal.glyphScale), "match_mode": .string("test")
        ]
        if let selection = deal.selection, let bank = try? LetterWordBankCache.bundled.load() {
            let readiness = LetterAvailability.resolve(bank: bank, decks: deal.decks)
            let kind = currentTapLetterKind ?? .tapLetterAll
            extras["focus_letters"] = .string(selection.focusLetters.sorted().joined(separator: " "))
            extras["eligible_focus_letters"] = .string(selection.focus(for: kind, availability: readiness).sorted().joined(separator: " "))
            extras["review_letters"] = .string(selection.reviewLetters.sorted().joined(separator: " "))
            extras["eligible_review_letters"] = .string(selection.review(for: kind, availability: readiness).sorted().joined(separator: " "))
            extras["review_every"] = .int(selection.reviewEvery)
            extras["selection_revision"] = .int(selection.revision)
            extras["selection_source"] = .string(selection.source)
        }
        if currentTapLetterKind == .tapLetterWrite {
            extras["letter_glyph"] = .string("latin:\(deal.target)")
            extras["formation"] = .string("lwt")
            extras["strokes"] = .int(LatinGlyphs.strokes(deal.target.first ?? "a").count)
            extras["trace_scaffold"] = .string("dots")
            extras["tolerance"] = .string("standard")
            extras["guidance"] = .string("standard")
        }
        return PerfDealFacts(item: item, gen: deal.selection == nil ? "letters_v1" : "letters_v2", level: currentTapLetterKind == .tapLetterWrite ? .l2 : .l1, chance: 1.0 / 45,
                             slots: (0..<10).map { "card-\($0)" }, correctChoice: nil,
                             tagsByChoice: [:], assetByChoice: [:], extraDealtFields: extras
        )
    }

    private func tapLetterSpeak(_ key: String, _ line: String, queued: Bool = true) {
        let prompt = SpokenPrompt.englishOnly(key: "en.tapLetter.\(key)", line)
        if queued { guideVoice.speakQueued(prompt) } else { guideVoice.speak(prompt) }
    }

    private func tapLetterShowBubble(_ line: String, seconds: Double = 1.2) {
        tapLetterBubbleGeneration += 1
        let generation = tapLetterBubbleGeneration
        tapLetterBubble = line
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard self?.tapLetterBubbleGeneration == generation else { return }
            self?.tapLetterBubble = nil
        }
    }

    func speakTapLetterPrompt() {
        guard let board = currentTapLetterBoard else { return }
        if currentTapLetterKind == .tapLetterWrite, tapLetterWriteRound?.phase == .writing {
            tapLetterSpeak("write.reprompt", TapLetterCopy.writeReprompt(board.deal.target))
            return
        }
        guard !board.isComplete, !tapLetterPenaltyPending,
              (tapLetterUsesPlaytest ? !playtestChoicesLocked : (taskRoundOpen && !choicesLocked)) else { return }
        tapLetterSpeak("prompt", TapLetterCopy.prompt(board.deal.target))
    }

    func tapLetterTap(card: Int) {
        let playtest = tapLetterUsesPlaytest
        guard let current = currentTapLetterBoard, !current.isComplete, !tapLetterPenaltyPending,
              (playtest ? !playtestChoicesLocked : (session.mode == .lock && taskRoundOpen &&
                activeActivityKind?.isTapLetterFamily == true && !choicesLocked && !activityJustCompleted)) else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        var board = current
        let outcome = board.tap(card, at: clock)
        if playtest { playtestTapLetterBoard = board } else { tapLetterBoard = board }
        if outcome == .allFound, var write = tapLetterWriteRound {
            write.acceptFoundBoard(board)
            tapLetterWriteRound = write
        }
        guard outcome != .ignored && outcome != .doubleTapIgnored else { return }
        tapLetterLastActionAt = clock
        tapLetterIdleSpoken = false
        let letter = board.deal.board.rows[card / 5][card % 5]
        let choice = "card-\(card)"
        let attempt = (tags: tapLetterTags(target: board.deal.target, chosen: letter),
                       fields: ["card": PerfValue.int(card), "letter": .string(letter)])
        switch outcome {
        case .found, .allFound, .foundRetap:
            let slot = board.deal.board.targetCards.firstIndex(of: card) ?? 0
            let word = board.deal.words[slot]
            tapLetterShowBubble(word.word)
            tapLetterSpeak(word.voiceKey, "\(word.word)!" )
            if outcome == .found || outcome == .allFound {
                let before = playtest ? playtestPendingMinutes : pendingAwardMinutes
                if playtest {
                    perf.playtestAnswer(choice: choice, correct: true, pendingBefore: before, pendingAfter: before,
                                        hintOn: board.assisted, record: attempt)
                } else {
                    perf.roundAnswer(choice: choice, correct: true, pendingBefore: before, pendingAfter: before,
                                     hintOn: board.assisted, record: attempt)
                }
            }
            if outcome == .allFound {
                let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                    guard let self, self.currentTapLetterBoard?.isComplete == true else { return }
                    self.tapLetterCelebrating = true
                    let line = TapLetterCopy.allFound(board.deal.target, board.deal.words[0].word,
                                                      board.deal.words[1].word)
                    self.tapLetterShowBubble(line, seconds: 4)
                    self.tapLetterSpeak("allFound", line)
                    let delay = self.startTapLetterStrokeReveal(letter: board.deal.target)
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                        self?.finishTapLetterFind(token: token, playtest: playtest)
                    }
                }
            }
        case .miss, .knownWrongRetap:
            let line = TapLetterCopy.wrong(letter)
            tapLetterShowBubble(line)
            tapLetterSpeak("thats.\(letter)", line)
            if outcome == .miss {
                tapLetterPenaltyPending = true
                tapLetterFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes
                let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                    guard let self, (playtest ? self.playtestChoiceDealSeed : self.choiceDealSeed) == token else { return }
                    self.pendingAnswerRecord = attempt
                    if playtest { self.playtestHandle(.incorrect, selectionLabel: choice) }
                    else { self.handleEvaluation(.incorrect, selectionLabel: choice) }
                    self.pendingAnswerRecord = nil
                    self.tapLetterPenaltyPending = false
                }
            }
        default: break
        }
    }

    private func startTapLetterStrokeReveal(letter: String) -> Double {
        let learned = (tapLetterUsesPlaytest && currentTapLetterBoard?.deal.selection != nil
            ? previewLetterWriteProgress ?? letterWriteProgress : letterWriteProgress).isLearned(letter)
        guard let character = letter.first,
              let dosage = StrokeOrderPlan.star1(setting: tapCountSettings.strokeOrder, learned: learned),
              let glyph = StrokeGlyph.latin(character) else { return 2.4 }
        let timeline = StrokeOrderTimeline(glyph: glyph, dosage: dosage)
        let clock = Date().timeIntervalSinceReferenceDate
        tapLetterStrokeReveal = StrokeOrderReveal(dosage: dosage, duration: timeline.duration,
                                                  startAt: clock + Self.strokeRevealLead)
        return tapLetterStrokeReveal?.finishDelay(now: clock, minimum: 2.4, flash: Self.strokeRevealFlash) ?? 2.4
    }

    private func finishTapLetterFind(token: String, playtest: Bool) {
        guard (playtest ? playtestChoiceDealSeed : choiceDealSeed) == token,
              currentTapLetterBoard?.isComplete == true else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        if let reveal = tapLetterStrokeReveal {
            let wait = reveal.finishDelay(now: clock, minimum: 0, flash: Self.strokeRevealFlash)
            if wait > 0.05 {
                DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
                    self?.finishTapLetterFind(token: token, playtest: playtest)
                }
                return
            }
        }
        tapLetterStrokeReveal = nil
        if currentTapLetterKind == .tapLetterWrite { beginTapLetterWriting(token: token) }
        else { finishTapLetterRound(token: token, playtest: playtest) }
    }

    private func beginTapLetterWriting(token: String) {
        guard currentTapLetterKind == .tapLetterWrite, let board = currentTapLetterBoard,
              board.isComplete, var write = tapLetterWriteRound,
              (tapLetterUsesPlaytest ? playtestChoiceDealSeed : choiceDealSeed) == token else { return }
        let letter = board.deal.target
        let learned = (tapLetterUsesPlaytest && board.deal.selection != nil
            ? previewLetterWriteProgress ?? letterWriteProgress : letterWriteProgress).isLearned(letter)
        let clock = Date().timeIntervalSinceReferenceDate
        let key = "latin:\(letter)"
        let plan = TapCountGuidePlan(level: tapCountSettings.guidance, learned: learned)
        let reason = StrokeOrderPlan.star2Glance(setting: tapCountSettings.strokeOrder,
            guidance: tapCountSettings.guidance, learned: learned, carDemo: plan.demo,
            progress: tapLetterUsesPlaytest && board.deal.selection != nil
                ? (previewStrokeOrderProgress ?? strokeOrderProgress) : strokeOrderProgress,
            key: key, today: StrokeOrderProgress.day(clock: clock))
        tapLetterGlanceReason = reason
        let glyphGuide = letter.first.flatMap { NumeralGuide(letter: $0) }
        let glanceGlyph = letter.first.flatMap { StrokeGlyph.latin($0) }
        let glanceDuration = reason != nil && !plan.demo && tapCountSettings.strokeOrder != .off
            ? glanceGlyph.map { StrokeOrderTimeline(glyph: $0, dosage: .glance).duration } ?? 0 : 0
        let timeline = glyphGuide.map { TapCountDemoTimeline(guide: $0) }
        tapLetterGuideRun = glyphGuide.map { _ in
            TapCountGuideRun(plan: plan, demoDuration: timeline?.duration ?? 0, now: clock,
                             demoLead: Self.tapCountGuideDemoLead, glanceDuration: glanceDuration)
        }
        tapLetterWriteGuide = tapLetterGuideRun?.isGlance == true ? "glance" : (plan.demo && glyphGuide != nil ? "car" : "none")
        tapLetterWriteDemoStartedAt = clock + Self.tapCountGuideDemoLead
        tapLetterCuspSpoken = false
        tapLetterGuideSpeechGeneration += 1
        write.beginWriting(demo: tapLetterWriteGuide != "none")
        tapLetterWriteRound = write
        tapLetterCelebrating = false
        if tapLetterWriteGuide == "car" {
            tapLetterSpeak("guide.\(letter).watchFirst", letterGuideLine(LetterGuideData.copy.watchFirst.en, letter: letter))
            scheduleLetterGuideSpeech(letter: letter, start: tapLetterWriteDemoStartedAt)
        } else {
            tapLetterSpeak("write.prompt.\(letter)", TapLetterCopy.writePrompt(letter))
        }
        if let run = tapLetterGuideRun, let start = run.demoStartedAt {
            let duration = run.demoDuration + start - clock
            DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
                guard let self, (self.tapLetterUsesPlaytest ? self.playtestChoiceDealSeed : self.choiceDealSeed) == token,
                      var current = self.tapLetterWriteRound, current.phase == .writing, current.demoActive else { return }
                current.finishDemo()
                self.tapLetterWriteRound = current
                if self.tapLetterWriteGuide == "car" { self.tapLetterSpeak("guide.\(letter).yourTurn", self.letterGuideLine(LetterGuideData.copy.yourTurn.en, letter: letter)) }
            }
        }
    }

    private func spokenLetterName(_ letter: String) -> String {
        ["a": "ay", "b": "bee", "c": "see", "d": "dee", "e": "ee", "g": "jee",
         "k": "kay", "o": "oh", "u": "you"][letter] ?? letter
    }

    private func letterGuideLine(_ line: String, letter: String) -> String {
        line.replacingOccurrences(of: "{L}", with: spokenLetterName(letter))
    }

    private func scheduleLetterGuideSpeech(letter: String, start: Double) {
        guard let character = letter.first, let glyphGuide = NumeralGuide(letter: character) else { return }
        let timeline = TapCountDemoTimeline(guide: glyphGuide)
        tapLetterGuideSpeechGeneration += 1
        let generation = tapLetterGuideSpeechGeneration
        let token = tapLetterUsesPlaytest ? playtestChoiceDealSeed : choiceDealSeed
        let events = timeline.beatStarts.enumerated().map { ($0.element, "beat\($0.offset + 1)", glyphGuide.spec.beats[$0.offset].line.en) }
            + [(timeline.mergeStart, "merge", glyphGuide.spec.merge.en)]
        for (offset, key, line) in events {
            DispatchQueue.main.asyncAfter(deadline: .now() + max(0, start + offset - Date().timeIntervalSinceReferenceDate)) { [weak self] in
                guard let self, self.tapLetterGuideSpeechGeneration == generation,
                      (self.tapLetterUsesPlaytest ? self.playtestChoiceDealSeed : self.choiceDealSeed) == token,
                      self.tapLetterWriteRound?.demoActive == true else { return }
                self.tapLetterSpeak("guide.\(letter).\(key)", line)
            }
        }
    }

    /// The first touch during a demo or glance only dismisses it.
    func tapLetterWritePenDown(_ point: LineMatchPoint) -> Bool {
        guard currentTapLetterKind == .tapLetterWrite, var round = tapLetterWriteRound,
              round.phase == .writing else { return false }
        if round.endDemoNoPaint() {
            tapLetterWriteRound = round
            var run = tapLetterGuideRun
            _ = run?.skipDemo(now: Date().timeIntervalSinceReferenceDate)
            tapLetterGuideRun = run
            tapLetterGuideSpeechGeneration += 1
            if tapLetterWriteGuide == "car" { tapLetterSpeak("guide.\(round.board.deal.target).yourTurn", letterGuideLine(LetterGuideData.copy.yourTurn.en, letter: round.board.deal.target)) }
            return false
        }
        var trace = round.trace
        _ = trace.penDown(at: point, now: Date().timeIntervalSinceReferenceDate)
        if trace.wrongStarts > round.trace.wrongStarts {
            noteLetterGuideHelp(key: "wrong_start.\(trace.wrongStarts)", kind: "wrong_start")
        }
        round.acceptTrace(trace)
        tapLetterWriteRound = round
        return true
    }

    func tapLetterWritePenMove(_ point: LineMatchPoint) {
        guard var round = tapLetterWriteRound, round.phase == .writing, !round.demoActive else { return }
        var trace = round.trace
        _ = trace.penMove(to: point, now: Date().timeIntervalSinceReferenceDate)
        if trace.wrongStarts > round.trace.wrongStarts || trace.reverseDirections > round.trace.reverseDirections {
            noteLetterGuideHelp(key: "direction.\(trace.wrongStarts).\(trace.reverseDirections)", kind: "direction")
        }
        round.acceptTrace(trace)
        tapLetterWriteRound = round
        tapLetterGuideTick(now: Date().timeIntervalSinceReferenceDate)
        if round.canStamp {
            let letter = round.board.deal.target
            let line = TapLetterCopy.writeDone(letter)
            tapLetterShowBubble(line, seconds: 2)
            tapLetterSpeak("write.done.\(letter)", line)
            let token = tapLetterUsesPlaytest ? playtestChoiceDealSeed : choiceDealSeed
            let playtest = tapLetterUsesPlaytest
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                self?.finishTapLetterRound(token: token, playtest: playtest)
            }
        }
    }

    func tapLetterWritePenUp() {
        guard var round = tapLetterWriteRound, round.phase == .writing else { return }
        var trace = round.trace
        trace.penUp()
        round.acceptTrace(trace)
        tapLetterWriteRound = round
    }

    private func tapLetterAfterPause() {
        guard var board = currentTapLetterBoard else { return }
        let playtest = tapLetterUsesPlaytest
        if board.misses >= 2 && !board.assisted {
            board.showHint()
            if playtest { playtestTapLetterBoard = board; perf.playtestHint(afterMisses: board.misses) }
            else { tapLetterBoard = board; perf.roundHint(afterMisses: board.misses) }
            tapLetterSpeak("hint", TapLetterCopy.hint(board.deal.target))
        } else {
            tapLetterSpeak("findAgain", TapLetterCopy.findAgain(board.deal.target))
        }
    }

    private func tapLetterTags(target: String, chosen: String) -> [String] {
        if (target == "b" && chosen == "d") || (target == "d" && chosen == "b") { return ["mirror_lr"] }
        if target == "c" && chosen == "b" { return ["has_stick"] }
        return []
    }

    private func noteLetterGuideHelp(key: String, kind: String) {
        guard var run = tapLetterGuideRun else { return }
        let wasClean = run.clean
        guard run.noteHelp(key: key, kind: kind) else { return }
        tapLetterGuideRun = run
        if wasClean, let letter = tapLetterWriteRound?.board.deal.target {
            if tapLetterUsesPlaytest && tapLetterWriteRound?.board.deal.selection != nil {
                var writing = previewLetterWriteProgress ?? letterWriteProgress
                writing.record(letter, clean: false)
                previewLetterWriteProgress = writing
                var strokes = previewStrokeOrderProgress ?? strokeOrderProgress
                strokes.reset("latin:\(letter)")
                previewStrokeOrderProgress = strokes
            } else {
                letterWriteProgress.record(letter, clean: false)
                LetterWriteProgressStore().save(letterWriteProgress)
                var strokes = strokeOrderProgress
                strokes.reset("latin:\(letter)")
                saveStrokeOrderProgress(strokes)
            }
        }
        if kind == "redemo", run.redemos <= Self.tapCountGuideMaxRedemos,
           let round = tapLetterWriteRound, let letter = round.board.deal.target.first {
            run.restartDemo(now: Date().timeIntervalSinceReferenceDate, lead: Self.tapCountGuideDemoLead)
            tapLetterGuideRun = run
            tapLetterWriteGuide = "car"
            var replay = round
            replay.restartDemo()
            tapLetterWriteRound = replay
            tapLetterWriteDemoStartedAt = run.demoStartedAt ?? 0
            let generation = tapLetterGuideSpeechGeneration + 1
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.tapCountGuideDemoLead + run.demoDuration) { [weak self] in
                guard let self, self.tapLetterGuideSpeechGeneration == generation,
                      var current = self.tapLetterWriteRound, current.demoActive else { return }
                current.finishDemo()
                self.tapLetterWriteRound = current
            }
            tapLetterSpeak("guide.redemo", LetterGuideData.copy.redemo.en)
            scheduleLetterGuideSpeech(letter: String(letter), start: tapLetterWriteDemoStartedAt)
        } else if (kind == "stall" || kind == "ghost_to_end"), run.plan.cueWords,
                  let round = tapLetterWriteRound,
                  let letter = round.board.deal.target.first, let guide = NumeralGuide(letter: letter) {
            if let index = guide.beats.firstIndex(where: { $0.stroke == round.trace.strokeIndex && $0.end > round.trace.progress + 10 }) {
                let line = guide.spec.beats[index].line.en
                tapLetterSpeak("guide.\(letter).beat\(index + 1)", line, queued: false)
                tapLetterShowBubble(line, seconds: 3)
            }
        }
    }

    private func tapLetterGuideTick(now clock: Double) {
        guard let round = tapLetterWriteRound, round.phase == .writing, !round.demoActive,
              let character = round.board.deal.target.first,
              let guide = NumeralGuide(letter: character), let run = tapLetterGuideRun else { return }
        let help = TapCountGuideCoach.help(plan: run.plan, guide: guide, trace: round.trace, readyAt: run.readyAt, now: clock)
        if let key = help.key { noteLetterGuideHelp(key: key, kind: help.kind) }
        if run.plan.cueWords, let cue = TapCountGuideCoach.activeCue(guide: guide, trace: round.trace),
           !run.cuesSaid.contains(cue.index) {
            var next = tapLetterGuideRun ?? run
            _ = next.noteCue(cue.index)
            tapLetterGuideRun = next
            let line = guide.spec.cues[cue.index].line.en
            tapLetterSpeak("guide.\(character).cue\(cue.index + 1)", line, queued: false)
            tapLetterShowBubble(line, seconds: 3)
        }
    }

    private func tapLetterIdleCheck(now clock: Double) {
        tapLetterGuideTick(now: clock)
        guard let board = currentTapLetterBoard, !board.isComplete, !tapLetterIdleSpoken,
              clock - tapLetterLastActionAt >= 10,
              (tapLetterUsesPlaytest ? !playtestChoicesLocked : (activeActivityKind?.isTapLetterFamily == true &&
                taskRoundOpen && !choicesLocked)) else { return }
        tapLetterIdleSpoken = true
        tapLetterPlaqueNudge = true
        tapLetterSpeak("idle", TapLetterCopy.idle(board.deal.target))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            self?.tapLetterPlaqueNudge = false
        }
    }

    private func finishTapLetterRound(token: String, playtest: Bool) {
        if currentTapLetterKind == .tapLetterWrite, tapLetterWriteRound?.canStamp != true { return }
        guard let board = currentTapLetterBoard, board.isComplete,
              (playtest ? playtestChoiceDealSeed : choiceDealSeed) == token else { return }
        if playtest { guard !playtestCompleted else { return } }
        else { guard taskRoundOpen, !activityJustCompleted else { return } }
        var fields = tapLetterResultFields(board)
        if currentTapLetterKind == .tapLetterWrite, let write = tapLetterWriteRound {
            let trace = write.trace
            fields["lifts"] = .int(trace.lifts)
            fields["off_path"] = .int(trace.offPathCount)
            fields["cusp_overshoot"] = .int(trace.cornerOvershoots)
            fields["reverse"] = .int(trace.reverseDirections)
            fields["guide_demo"] = .string(tapLetterWriteGuide)
            let clean = (tapLetterGuideRun?.clean ?? true) && trace.wrongStarts == 0 && trace.reverseDirections == 0 && trace.offPathCount == 0
            let key = "latin:\(board.deal.target)"
            if playtest && board.deal.selection != nil {
                var writing = previewLetterWriteProgress ?? letterWriteProgress
                writing.record(board.deal.target, clean: clean)
                previewLetterWriteProgress = writing
                var strokes = previewStrokeOrderProgress ?? strokeOrderProgress
                if let reason = tapLetterGlanceReason { strokes.consume(key, reason: reason) }
                strokes.noteTraced(key, today: StrokeOrderProgress.day(clock: Date().timeIntervalSinceReferenceDate))
                previewStrokeOrderProgress = strokes
            } else {
                letterWriteProgress.record(board.deal.target, clean: clean)
                LetterWriteProgressStore().save(letterWriteProgress)
                var strokes = strokeOrderProgress
                if let reason = tapLetterGlanceReason { strokes.consume(key, reason: reason) }
                strokes.noteTraced(key, today: StrokeOrderProgress.day(clock: Date().timeIntervalSinceReferenceDate))
                saveStrokeOrderProgress(strokes)
            }
        }
        let boxes = tapLetterSaveRound(board)
        fields["box_before"] = .string(boxes.before)
        fields["box_after"] = .string(boxes.after)
        if playtest {
            if board.deal.selection != nil {
                previewLetterSchedule?.completedChildRound()
            }
            perf.playtestResultExtra(fields)
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: board.assisted)
            playtestCompleted = true
            playtestLastCorrectID = "tap_letter"
            if let kind = currentTapLetterKind, parentPlaytestLog.playtestedOn(kind) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
            }
            return
        }
        perf.roundResultExtra(fields)
        guard pendingAwardMinutes > 0 else { returnToDepotOutOfFuel(); return }
        if board.deal.selection != nil {
            letterSelectionSchedule.completedChildRound()
            LetterSelectionScheduleStore().save(letterSelectionSchedule)
        }
        lastCorrectChoiceID = "tap_letter"
        activityJustCompleted = true
        applyEntrySuccess(assisted: board.assisted)
    }

    private func tapLetterResultFields(_ board: TapLetterBoard) -> [String: PerfValue] {
        [
            "first_try": .bool(board.misses == 0), "misses": .int(board.misses),
            "hint_used": .bool(board.assisted), "assisted": .bool(board.assisted),
            "duration_ms": .int(Int((Date().timeIntervalSinceReferenceDate - tapLetterRoundStart) * 1_000)),
            "flip_words": .strings(board.deal.words.map(\.word)),
            "scan_order": .string(board.tapOrder == board.tapOrder.sorted() ? "reading" : "other"),
            "deck_pos": .int(board.deal.decks.letters[board.deal.target]?.seenIDs.count ?? 0)
        ]
    }

    private func tapLetterSaveRound(_ board: TapLetterBoard) -> (before: String, after: String) {
        if tapLetterUsesPlaytest && board.deal.selection != nil {
            var progress = previewLetterProgress ?? tapLetterProgress
            let before = progress.state(for: board.deal.target).box.rawValue
            let n = (previewLetterRoundIndex ?? tapLetterRoundIndex) + 1
            progress.record(board.deal.target, clean: board.misses == 0 && !board.assisted,
                            round: n, at: Date(), lane: board.deal.lane)
            previewLetterProgress = progress
            previewLetterRoundIndex = n
            previewLetterDecks = board.deal.decks
            return (before, progress.state(for: board.deal.target).box.rawValue)
        }
        let before = tapLetterProgress.state(for: board.deal.target).box.rawValue
        tapLetterProgress.record(board.deal.target, clean: board.misses == 0 && !board.assisted,
                                 round: tapLetterRoundIndex + 1, at: Date(), lane: board.deal.lane)
        if let dealSelection = board.deal.selection, let current = activeLetterSelection,
           dealSelection.revision != current.revision,
           !current.focusLetters.contains(board.deal.target) && !current.reviewLetters.contains(board.deal.target) {
            tapLetterProgress.retryQueue.removeAll { $0.letter == board.deal.target }
        }
        tapLetterRoundIndex += 1
        LetterRoundIndexStore().save(tapLetterRoundIndex)
        tapLetterDecks = board.deal.decks
        LetterProgressStore().save(tapLetterProgress)
        LetterWordDecksStore().save(tapLetterDecks)
        return (before, tapLetterProgress.state(for: board.deal.target).box.rawValue)
    }
}

// MARK: - 中文字 · 翻字卡 / Find & flip (Hanzi H2, 0.38.0 / 83)

/// The fallible board a find ticket deals before any round state changes (`LetterTicketDesk`).
private enum TicketBoard {
    case letter(TapLetterBoard)
    case hanzi(TapHanziBoard)

    var letter: TapLetterBoard? { if case .letter(let board) = self { return board } else { return nil } }
    var hanzi: TapHanziBoard? { if case .hanzi(let board) = self { return board } else { return nil } }
}

extension AppModel {
    private var tapHanziUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isTapHanziFamily == true }
    private var currentTapHanziKind: ActivityKind? { tapHanziUsesPlaytest ? playtestKind : activeActivityKind }

    var currentTapHanziBoard: TapHanziBoard? { tapHanziUsesPlaytest ? playtestTapHanziBoard : tapHanziBoard }
    var tapHanziPack: HanziPack? { hanziPack }
    var tapHanziCopy: HanziFindCopy? { hanziCopy }
    /// The boards' speaker mark: ON only while 廣東話語音 is on (ON by default since Carter's 2026-11-13 override of D4;
    /// the parent's 中文字設定 turns it off or on, H4) and a zh-HK / yue-HK voice is installed, so the mark never
    /// claims a voice the Mac cannot speak.
    var tapHanziAudioOn: Bool { hanziSettings.audioEnabled && guideVoice.isAvailable }
    /// 中文字設定 (H4): the saved settings a parent draft starts from.
    var tapHanziSettings: HanziTapSettings { hanziSettings }

    /// 粵拼 under the target's flipped card (find board and the write board's picture cards): nil while the parent has
    /// not turned it on (D4), so nothing is drawn.
    var tapHanziJyutping: String? {
        guard let pack = hanziPack, let board = currentTapHanziBoard else { return nil }
        return HanziJyutping.line(board.target, pack: pack, settings: hanziSettings)
    }

    /// The parent's 儲存 in 中文字設定 (H4): stores the draft, then reads it back, so the next deal, write, voice line and
    /// jyutping use exactly what was stored. Parent controls only. Each field the read-back value changed is recorded
    /// for the weekly report's ⚙ (fix1), as 數字設定 and 字母設定 are.
    @discardableResult func saveHanziSettings(_ value: HanziTapSettings) -> HanziTapSettings {
        guard session.mode == .parent else { return hanziSettings }
        let before = hanziSettings
        let store = HanziTapSettingsStore()
        store.save(value)
        hanziSettings = store.load()
        VisaGamesLog.append("hanzi settings saved — 中文字設定 week=\(hanziSettings.week.joined()) review=\(hanziSettings.reviewEvery) guard=\(hanziSettings.confusableGuard) guide=\(hanziSettings.guidance.rawValue) grid=\(hanziSettings.grid.rawValue) audio=\(hanziSettings.audioEnabled) jyutping=\(hanziSettings.jyutpingEnabled)")
        for change in HanziSettingChange.changes(from: before, to: hanziSettings, pack: hanziPack) {
            perf.tapHanziSettingChanged(what: change.what, value: change.value)
        }
        return hanziSettings
    }

    private func clearHanziPreview() {
        previewHanziProgress = nil; previewHanziDecks = nil; previewHanziRoundIndex = nil; previewHanziWriteProgress = nil
    }

    /// Without the bundled pack or its find copy no Hanzi kind is dealt (fail closed).
    private func eligibleHanziTicketPool(_ pool: [ActivityKind]) -> [ActivityKind] {
        hanziPack != nil && hanziCopy != nil ? pool : pool.filter { !$0.isTapHanziFamily }
    }

    /// The scheduler's next target on the H1 deal, as a board every state can draw; nil → no deal. A playtest deals
    /// from the preview copies once a parent has played one, else from the child's state, which it never saves.
    private func makeTapHanziBoard(seed: String, kind: ActivityKind, playtest: Bool) -> TapHanziBoard? {
        guard let pack = hanziPack, hanziCopy != nil else { return nil }
        let progress = playtest ? (previewHanziProgress ?? hanziProgress) : hanziProgress
        let decks = playtest ? (previewHanziDecks ?? hanziDecks) : hanziDecks
        let n = (playtest ? (previewHanziRoundIndex ?? hanziRoundIndex) : hanziRoundIndex) + 1
        guard let deal = TapHanziGenerator.make(seed: seed, kind: kind, n: n, settings: hanziSettings, progress: progress,
                                                decks: decks, pack: pack, now: Date()).deal else { return nil }
        return TapHanziBoard(deal: deal, pack: pack)
    }

    private func resetTapHanziTransient() {
        tapHanziBubbleGeneration += 1
        tapHanziBubble = nil
        tapHanziCelebrating = false
        tapHanziStrokeReveal = nil
        tapHanziPlaqueNudge = false
        tapHanziLastActionAt = Date().timeIntervalSinceReferenceDate
        tapHanziRoundStart = tapHanziLastActionAt
        tapHanziIdleSpoken = false
        tapHanziPenaltyPending = false
        tapHanziWriteBubbleGeneration += 1
        tapHanziWriteBubble = nil
        tapHanziGuideSpeechGeneration += 1
    }

    private func tapHanziFacts(_ board: TapHanziBoard?) -> PerfDealFacts {
        guard let board else { return PerfChoiceCatalog.facts(kind: currentTapHanziKind ?? .tapHanziAll, seed: "reference") }
        let deal = board.deal
        let kind = currentTapHanziKind ?? deal.kind
        let rows = deal.board.rows.map { $0.joined() }
        let item = "tapHanzi.\(kind == .tapHanziWrite ? "write" : "all").\(board.target).\(deal.board.glyphs.joined()).\(rows.joined(separator: "-"))"
        let extras: [String: PerfValue] = [
            "target": .string(board.target), "glyph": .string(HanziProgress.key(board.target)),
            "board_set": .string(deal.board.glyphs.joined()), "rows": .strings(rows), "targets": .int(2),
            "this_week": .strings(deal.choice.week), "lane": .string(deal.choice.lane.rawValue), "cycle": .int(deal.choice.cycle),
            "guard": .string(hanziSettings.confusableGuard ? "on" : "off"), "guarded": .strings(deal.board.guarded),
            "cues": .strings(deal.cues), "audio": .string(hanziSettings.audioEnabled ? "on" : "off"), "match_mode": .string("test")
        ]
        return PerfDealFacts(item: item, gen: "hanzi_v1", level: kind == .tapHanziWrite ? .l2 : .l1, chance: 1.0 / 45,
                             slots: (0..<10).map { "card-\($0)" }, correctChoice: nil,
                             tagsByChoice: [:], assetByChoice: [:], extraDealtFields: extras)
    }

    /// The only Hanzi voice path. Silent unless 廣東話語音 is on (ON by default since Carter's 2026-11-13 override of
    /// D4); then the existing HK Cantonese path speaks the zhHK line (a reviewed clip, else an installed zh-HK / yue-HK
    /// voice, else silence; never romanisation, never Mandarin). Every line is also shown on the board, so silence
    /// loses no instruction.
    private func tapHanziSpeak(_ key: String, _ line: String, queued: Bool = true) {
        guard hanziSettings.audioEnabled else { return }
        let prompt = SpokenPrompt(key: "hanzi.\(key)", traditionalChinese: line, english: "")
        if queued { guideVoice.speakQueued(prompt) } else { guideVoice.speak(prompt) }
    }

    private func tapHanziShowBubble(_ line: String, seconds: Double = 2) {
        tapHanziBubbleGeneration += 1
        let generation = tapHanziBubbleGeneration
        tapHanziBubble = line
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard self?.tapHanziBubbleGeneration == generation else { return }
            self?.tapHanziBubble = nil
        }
    }

    /// The robot or plaque: the find line again, as text (and voice only with audio on); while writing, the write line.
    func speakTapHanziPrompt() {
        if let round = currentTapHanziWriteRound, round.phase == .writing, let writeCopy = hanziWriteCopy {
            tapHanziShowWriteBubble(HanziWriteLine(writeCopy.reprompt(round.glyph)), seconds: 3)
            tapHanziSpeak("write.reprompt.\(round.glyph)", writeCopy.reprompt(round.glyph))
            return
        }
        guard let board = currentTapHanziBoard, let copy = hanziCopy, !board.isComplete, !tapHanziPenaltyPending,
              (tapHanziUsesPlaytest ? !playtestChoicesLocked : (taskRoundOpen && !choicesLocked)) else { return }
        let line = copy.prompt(board.target)
        tapHanziShowBubble(line, seconds: 3)
        tapHanziSpeak("prompt.\(board.target)", line)
    }

    /// `tapLetterTap` for Hanzi: a flip shows 「『上』，上面！」; the first tap on a wrong card shows 「嗰個係『X』。」 and
    /// costs one penalty (half the fuel, the 10-second Think Pause); a known-wrong card again only shows the line, and a
    /// double tap or a tap while the penalty is pending does nothing.
    func tapHanziTap(card: Int) {
        let playtest = tapHanziUsesPlaytest
        guard let current = currentTapHanziBoard, let pack = hanziPack, let copy = hanziCopy,
              !current.isComplete, !tapHanziPenaltyPending,
              (playtest ? !playtestChoicesLocked : (session.mode == .lock && taskRoundOpen &&
                activeActivityKind?.isTapHanziFamily == true && !choicesLocked && !activityJustCompleted)) else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        var board = current
        let outcome = board.tap(card, at: clock)
        if playtest { playtestTapHanziBoard = board } else { tapHanziBoard = board }
        guard outcome != .ignored && outcome != .doubleTapIgnored else { return }
        tapHanziLastActionAt = clock
        tapHanziIdleSpoken = false
        let target = board.target
        let assisted = board.assisted
        let glyph = board.glyph(at: card) ?? ""
        let choice = "card-\(card)"
        let attempt = (tags: [String](), fields: ["card": PerfValue.int(card), "glyph": .string(glyph)])
        switch outcome {
        case .found, .allFound, .foundRetap:
            let line = copy.foundPair(target, pack: pack)
            tapHanziShowBubble(line)
            tapHanziSpeak("foundPair.\(target)", line)
            if outcome == .found || outcome == .allFound {
                let before = playtest ? playtestPendingMinutes : pendingAwardMinutes
                if playtest {
                    perf.playtestAnswer(choice: choice, correct: true, pendingBefore: before, pendingAfter: before,
                                        hintOn: assisted, record: attempt)
                } else {
                    perf.roundAnswer(choice: choice, correct: true, pendingBefore: before, pendingAfter: before,
                                     hintOn: assisted, record: attempt)
                }
            }
            if outcome == .allFound {
                let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                    guard let self, (playtest ? self.playtestChoiceDealSeed : self.choiceDealSeed) == token,
                          (playtest ? self.playtestTapHanziBoard : self.tapHanziBoard)?.isComplete == true else { return }
                    self.tapHanziCelebrating = true
                    self.tapHanziShowBubble(copy.allFound, seconds: 4)
                    self.tapHanziSpeak("allFound", copy.allFound)
                    let delay = self.startTapHanziStrokeReveal(glyph: target)
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                        self?.finishTapHanziFind(token: token, playtest: playtest)
                    }
                }
            }
        case .miss, .knownWrongRetap:
            let line = copy.wrong(glyph)
            // A first miss keeps its line up through the Think Pause, so it reads with the voice off (D4).
            tapHanziShowBubble(line, seconds: outcome == .miss ? Double(WrongAnswerPolicy.thinkPauseSeconds) + 0.6 : 2)
            tapHanziSpeak("wrong.\(glyph)", line)
            if outcome == .miss {
                tapHanziPenaltyPending = true
                tapHanziFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes
                let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                    guard let self, (playtest ? self.playtestChoiceDealSeed : self.choiceDealSeed) == token else { return }
                    self.pendingAnswerRecord = attempt
                    if playtest { self.playtestHandle(.incorrect, selectionLabel: choice) }
                    else { self.handleEvaluation(.incorrect, selectionLabel: choice) }
                    self.pendingAnswerRecord = nil
                    self.tapHanziPenaltyPending = false
                }
            }
        default: break
        }
    }

    /// Both found: the plaque writes the target from its MOE strokes (筆順動畫 follows the existing setting).
    private func startTapHanziStrokeReveal(glyph: String) -> Double {
        guard let pack = hanziPack,
              let dosage = StrokeOrderPlan.star1(setting: tapCountSettings.strokeOrder,
                                                 learned: hanziWriteProgress.isLearned(glyph)),
              let strokes = StrokeGlyph.hanzi(glyph, in: pack) else { return 2.4 }
        let timeline = StrokeOrderTimeline(glyph: strokes, dosage: dosage)
        let clock = Date().timeIntervalSinceReferenceDate
        tapHanziStrokeReveal = StrokeOrderReveal(dosage: dosage, duration: timeline.duration,
                                                 startAt: clock + Self.strokeRevealLead)
        return tapHanziStrokeReveal?.finishDelay(now: clock, minimum: 2.4, flash: Self.strokeRevealFlash) ?? 2.4
    }

    /// Reads the lane's own board, as `finishTapHanziRound` does: during a parent's Hanzi 試玩 `currentTapHanziBoard`
    /// is the playtest's, and the child's finish must still find its own round.
    private func finishTapHanziFind(token: String, playtest: Bool) {
        guard (playtest ? playtestChoiceDealSeed : choiceDealSeed) == token,
              let board = playtest ? playtestTapHanziBoard : tapHanziBoard, board.isComplete else { return }
        // Parent controls opened during the reveal. The stamp needs the child lock (`applyEntrySuccess`), so finishing
        // here would save the round and complete it with no visa: the open round is held for Return
        // (`finishHeldTapHanziFind`).
        if !playtest, taskRoundOpen, !tapHanziFinishHold.finishesNow(token, mode: session.mode) {
            VisaGamesLog.append("hanzi find done under parent controls — held for return target=\(board.target)")
            return
        }
        let clock = Date().timeIntervalSinceReferenceDate
        if let reveal = tapHanziStrokeReveal {
            let wait = reveal.finishDelay(now: clock, minimum: 0, flash: Self.strokeRevealFlash)
            if wait > 0.05 {
                DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
                    self?.finishTapHanziFind(token: token, playtest: playtest)
                }
                return
            }
        }
        tapHanziStrokeReveal = nil
        switch board.finish {
        case .stamp:
            finishTapHanziRound(token: token, playtest: playtest)
        case .awaitWriteRound:
            // 搵完寫 (H3): the find opens the 田字格 write round, and a drawn write round comes back here to stamp, so a
            // finish that comes due under parent controls is held above in both cases.
            if (playtest ? playtestTapHanziWriteRound : tapHanziWriteRound)?.canStamp == true {
                finishTapHanziRound(token: token, playtest: playtest)
            } else {
                beginTapHanziWriting(token: token, playtest: playtest)
            }
        }
    }

    /// `returnToChild`, in the child lock: a find held under parent controls finishes now, once, if its round is
    /// still the open one. A reset or new round has dropped it; `finishTapHanziFind` checks the round and board again.
    private func finishHeldTapHanziFind() {
        guard let round = tapHanziFinishHold.release(openRound: taskRoundOpen ? choiceDealSeed : nil,
                                                     mode: session.mode) else { return }
        VisaGamesLog.append("hanzi find held under parent controls — finishing on return")
        finishTapHanziFind(token: round, playtest: false)
    }

    private func finishTapHanziRound(token: String, playtest: Bool) {
        guard let board = playtest ? playtestTapHanziBoard : tapHanziBoard, board.isComplete,
              (playtest ? playtestChoiceDealSeed : choiceDealSeed) == token else { return }
        // 翻字卡 stamps after the find; 搵完寫 only once its write round is drawn.
        let write = playtest ? playtestTapHanziWriteRound : tapHanziWriteRound
        guard board.finish == .stamp || write?.canStamp == true else { return }
        if playtest { guard !playtestCompleted else { return } }
        else { guard taskRoundOpen, !activityJustCompleted else { return } }
        var fields = tapHanziResultFields(board)
        if board.finish == .awaitWriteRound, let write {
            fields.merge(write.resultFields) { _, writing in writing }
            tapHanziRecordWrite(write.glyph, clean: write.clean, playtest: playtest)
        }
        let boxes = tapHanziSaveRound(board, playtest: playtest)
        fields["box_before"] = .string(boxes.before)
        fields["box_after"] = .string(boxes.after)
        if playtest {
            perf.playtestResultExtra(fields)
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: board.assisted)
            playtestCompleted = true
            playtestLastCorrectID = "tap_hanzi"
            // D6: this card's own full playtest unlocks its stars.
            if let kind = currentTapHanziKind, parentPlaytestLog.playtestedOn(kind) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
            }
            return
        }
        perf.roundResultExtra(fields)
        guard pendingAwardMinutes > 0 else { returnToDepotOutOfFuel(); return }
        lastCorrectChoiceID = "tap_hanzi"
        activityJustCompleted = true
        applyEntrySuccess(assisted: board.assisted)
    }

    private func tapHanziResultFields(_ board: TapHanziBoard) -> [String: PerfValue] {
        [
            "first_try": .bool(board.misses == 0), "misses": .int(board.misses),
            "hint_used": .bool(board.assisted), "assisted": .bool(board.assisted),
            "duration_ms": .int(Int((Date().timeIntervalSinceReferenceDate - tapHanziRoundStart) * 1_000)),
            "glyph": .string(HanziProgress.key(board.target)), "flip_cues": .strings(board.deal.cues),
            "scan_order": .string(board.tapOrder == board.tapOrder.sorted() ? "reading" : "other")
        ]
    }

    /// Records a finished (or out-of-fuel) round in the child's Hanzi stores: clean = found first try with no hint.
    /// A parent's 試玩 records only into the preview copies, which `clearHanziPreview` drops on leaving parent.
    private func tapHanziSaveRound(_ board: TapHanziBoard, playtest: Bool) -> (before: String, after: String) {
        let target = board.target
        if playtest {
            var progress = previewHanziProgress ?? hanziProgress
            let n = (previewHanziRoundIndex ?? hanziRoundIndex) + 1
            let before = progress.state(for: target).box.rawValue
            progress.record(board.deal.choice, clean: board.isClean, round: n, at: Date())
            previewHanziProgress = progress
            previewHanziRoundIndex = n
            previewHanziDecks = board.deal.decks
            return (before, progress.state(for: target).box.rawValue)
        }
        let before = hanziProgress.state(for: target).box.rawValue
        hanziProgress.record(board.deal.choice, clean: board.isClean, round: hanziRoundIndex + 1, at: Date())
        hanziRoundIndex += 1
        hanziDecks = board.deal.decks
        HanziProgressStore().save(hanziProgress)
        HanziRoundIndexStore().save(hanziRoundIndex)
        HanziCueDecksStore().save(hanziDecks)
        return (before, hanziProgress.state(for: target).box.rawValue)
    }

    /// After a Think Pause: the hint ring and 「呢張係『上』！」 after a second miss, else 「再搵『上』！」.
    private func tapHanziAfterPause() {
        guard var board = currentTapHanziBoard, let copy = hanziCopy else { return }
        let playtest = tapHanziUsesPlaytest
        // The idle nudge counts from the end of the pause, not from the wrong tap.
        tapHanziLastActionAt = Date().timeIntervalSinceReferenceDate
        let line: (key: String, text: String)
        if board.misses >= 2 && !board.assisted {
            board.showHint()
            if playtest { playtestTapHanziBoard = board; perf.playtestHint(afterMisses: board.misses) }
            else { tapHanziBoard = board; perf.roundHint(afterMisses: board.misses) }
            line = ("hint.\(board.target)", copy.hint(board.target))
        } else {
            line = ("findAgain.\(board.target)", copy.findAgain(board.target))
        }
        tapHanziShowBubble(line.text, seconds: 3)
        tapHanziSpeak(line.key, line.text)
    }

    private func tapHanziIdleCheck(now clock: Double) {
        guard let board = currentTapHanziBoard, let copy = hanziCopy, !board.isComplete, !tapHanziIdleSpoken,
              !tapHanziPenaltyPending, clock - tapHanziLastActionAt >= 10,
              (tapHanziUsesPlaytest ? !playtestChoicesLocked : (activeActivityKind?.isTapHanziFamily == true &&
                taskRoundOpen && !choicesLocked)) else { return }
        tapHanziIdleSpoken = true
        tapHanziPlaqueNudge = true
        let line = copy.idle(board.target)
        tapHanziShowBubble(line, seconds: 3)
        tapHanziSpeak("idle.\(board.target)", line)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            self?.tapHanziPlaqueNudge = false
        }
    }
}

// MARK: - 中文字 · 搵完寫 / Find & write (Hanzi H3, 0.38.0 / 84)

extension AppModel {
    /// The lane's write round: a parent's Hanzi 試玩 writes on its own round, never on the child's.
    var currentTapHanziWriteRound: TapHanziWriteRound? { tapHanziUsesPlaytest ? playtestTapHanziWriteRound : tapHanziWriteRound }
    var tapHanziWriteCopy: HanziWriteCopy? { hanziWriteCopy }

    private func setTapHanziWriteRound(_ round: TapHanziWriteRound, playtest: Bool) {
        if playtest { playtestTapHanziWriteRound = round } else { tapHanziWriteRound = round }
    }

    /// The pen reaches only the open round of the lane on screen: the child's in the lock, or a parent's 試玩.
    private var tapHanziWriteInputOpen: Bool {
        tapHanziUsesPlaytest ? !playtestCompleted
            : session.mode == .lock && taskRoundOpen && activeActivityKind == .tapHanziWrite && !activityJustCompleted
    }

    private func tapHanziShowWriteBubble(_ line: HanziWriteLine, seconds: Double) {
        tapHanziWriteBubbleGeneration += 1
        let generation = tapHanziWriteBubbleGeneration
        tapHanziWriteBubble = line
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard self?.tapHanziWriteBubbleGeneration == generation else { return }
            self?.tapHanziWriteBubble = nil
        }
    }

    /// After the find and its stroke reveal: the 田字格 round with the shared coach at Hanzi's own 描字提示 level
    /// (`hanziSettings.guidance`, H4; the letter / number level and the stroke-order reveal are separate settings and
    /// neither is migrated). The car demo plays first at 多啲 always and at 標準 until the glyph is learned (two clean
    /// writes); 少啲 starts with the pen and keeps only the 8 s ghost.
    private func beginTapHanziWriting(token: String, playtest: Bool) {
        guard (playtest ? playtestChoiceDealSeed : choiceDealSeed) == token, let pack = hanziPack, let copy = hanziWriteCopy,
              let board = playtest ? playtestTapHanziBoard : tapHanziBoard,
              (playtest ? playtestTapHanziWriteRound : tapHanziWriteRound) == nil,
              var round = TapHanziWriteRound(found: board, pack: pack) else { return }
        let glyph = round.glyph
        let clock = Date().timeIntervalSinceReferenceDate
        let learned = (playtest ? previewHanziWriteProgress ?? hanziWriteProgress : hanziWriteProgress).isLearned(glyph)
        round.begin(plan: TapCountGuidePlan(level: hanziSettings.guidance, learned: learned), now: clock,
                    demoLead: Self.tapCountGuideDemoLead)
        setTapHanziWriteRound(round, playtest: playtest)
        tapHanziBubble = nil
        if round.demoPending(now: clock) {
            tapHanziShowWriteBubble(HanziWriteLine(copy.watch(glyph)), seconds: Self.tapCountGuideDemoLead)
            tapHanziSpeak("write.watch.\(glyph)", copy.watch(glyph))
            scheduleTapHanziDemoSpeech(round, start: clock + Self.tapCountGuideDemoLead, playtest: playtest)
        } else {
            tapHanziShowWriteBubble(HanziWriteLine(copy.turn(glyph)), seconds: 3)
            tapHanziSpeak("write.turn.\(glyph)", copy.turn(glyph))
        }
        VisaGamesLog.append("hanzi write start — 搵完寫 target=\(glyph) demo=\(round.demoPending(now: clock)) guide=\(hanziSettings.guidance.rawValue) playtest=\(playtest)")
    }

    /// Says each beat line as the demo car starts it, then 「到你喇！」 (audio on only; the bubble shows them from the
    /// demo clock). A touch that ends the demo, a re-demo, a new round or leaving the lane (parent controls) drops the
    /// rest, and a line is said only while its own lane is on screen with its pen open.
    private func scheduleTapHanziDemoSpeech(_ round: TapHanziWriteRound, start: Double, playtest: Bool) {
        tapHanziGuideSpeechGeneration += 1
        let generation = tapHanziGuideSpeechGeneration
        let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
        let spec = round.guide.spec
        let lines = round.timeline.beatStarts.enumerated().map { ($0.element, "beat\($0.offset + 1)", spec.beats[$0.offset].line.zh) }
            + [(round.timeline.mergeStart, "merge", spec.merge.zh)]
        for (offset, key, line) in lines {
            DispatchQueue.main.asyncAfter(deadline: .now() + max(0, start + offset - Date().timeIntervalSinceReferenceDate)) { [weak self] in
                guard let self, self.tapHanziGuideSpeechGeneration == generation,
                      self.tapHanziUsesPlaytest == playtest, self.tapHanziWriteInputOpen,
                      (playtest ? self.playtestChoiceDealSeed : self.choiceDealSeed) == token,
                      (playtest ? self.playtestTapHanziWriteRound : self.tapHanziWriteRound)?
                        .demoPending(now: Date().timeIntervalSinceReferenceDate) == true else { return }
                self.tapHanziSpeak("guide.\(round.glyph).\(key)", line)
            }
        }
    }

    /// The first touch while the car demo is on screen only ends it (nothing is painted); after that the pen drives the
    /// car. A wrong start is coached, never a miss. False = the view drops the rest of this touch.
    func tapHanziWritePenDown(_ point: LineMatchPoint) -> Bool {
        let playtest = tapHanziUsesPlaytest
        guard tapHanziWriteInputOpen, var round = currentTapHanziWriteRound, round.phase == .writing,
              let copy = hanziWriteCopy else { return false }
        let wasClean = round.clean
        let result = round.penDown(at: point, now: Date().timeIntervalSinceReferenceDate)
        setTapHanziWriteRound(round, playtest: playtest)
        switch result {
        case .demoDismissed:
            tapHanziGuideSpeechGeneration += 1
            tapHanziShowWriteBubble(HanziWriteLine(copy.turn(round.glyph)), seconds: 3)
            tapHanziSpeak("write.turn.\(round.glyph)", copy.turn(round.glyph), queued: false)
            VisaGamesLog.append("hanzi write demo dismissed — 落筆，示範停 (nothing painted, no miss)")
            return false
        case .trace(let down):
            if down == .wrongStart || down == .reverse { tapHanziWriteReprompt(round, copy: copy) }
            tapHanziNoteWriteHelp(wasClean: wasClean, round: round, playtest: playtest)
            return true
        case .ignored:
            return false
        }
    }

    /// A slide onto the car that a pen-down there would make a wrong start or reversal is coached as that pen-down (D10).
    func tapHanziWritePenMove(_ point: LineMatchPoint) {
        let playtest = tapHanziUsesPlaytest
        guard tapHanziWriteInputOpen, var round = currentTapHanziWriteRound, round.phase == .writing,
              let copy = hanziWriteCopy else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        let wasClean = round.clean
        let wrongStarts = round.trace.wrongStarts
        let move = round.penMove(to: point, now: clock)
        let coached = round.coachTick(now: clock, demoLead: Self.tapCountGuideDemoLead)
        setTapHanziWriteRound(round, playtest: playtest)
        tapHanziNoteWriteHelp(wasClean: wasClean, round: round, playtest: playtest)
        tapHanziWriteCoached(coached, round: round, playtest: playtest)
        if round.trace.wrongStarts > wrongStarts { tapHanziWriteReprompt(round, copy: copy) }
        switch move {
        case .strokeDone:
            if let plan = round.coach?.plan, plan.hops, plan.cueWords, let hop = round.guide.spec.hop?.zh {
                tapHanziShowWriteBubble(HanziWriteLine(hop), seconds: 3)
                tapHanziSpeak("write.hop", hop, queued: false)
            }
        case .allDone:
            let line = copy.done(round.glyph)
            tapHanziShowWriteBubble(HanziWriteLine(line), seconds: 2)
            tapHanziSpeak("write.done.\(round.glyph)", line, queued: false)
            VisaGamesLog.append("hanzi write done — 寫好 \(round.glyph) clean=\(round.clean) offPath=\(round.trace.offPathCount) lifts=\(round.trace.lifts) (practice, no miss)")
            let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
            // Back through the find's finish, so a stamp that comes due under parent controls is held for Return.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                self?.finishTapHanziFind(token: token, playtest: playtest)
            }
        default:
            break
        }
    }

    func tapHanziWritePenUp() {
        let playtest = tapHanziUsesPlaytest
        guard var round = currentTapHanziWriteRound, round.phase == .writing else { return }
        round.penUp()
        setTapHanziWriteRound(round, playtest: playtest)
    }

    /// A wrong start or a start at the red end, by a pen-down or a slide: 「喺綠色箭嘴開始，寫『右』！」 (never a miss).
    private func tapHanziWriteReprompt(_ round: TapHanziWriteRound, copy: HanziWriteCopy) {
        tapHanziShowWriteBubble(HanziWriteLine(copy.reprompt(round.glyph)), seconds: 3)
        tapHanziSpeak("write.reprompt.\(round.glyph)", copy.reprompt(round.glyph), queued: false)
    }

    /// Each clock tick: the coach's 2 / 8 / 20 s help on the lane on screen (the child's only in the lock).
    private func tapHanziWriteTick(now clock: Double) {
        let playtest = tapHanziUsesPlaytest
        guard tapHanziWriteInputOpen, var round = currentTapHanziWriteRound, round.phase == .writing else { return }
        let wasClean = round.clean
        let coached = round.coachTick(now: clock, demoLead: Self.tapCountGuideDemoLead)
        guard !coached.isEmpty else { return }
        setTapHanziWriteRound(round, playtest: playtest)
        tapHanziNoteWriteHelp(wasClean: wasClean, round: round, playtest: playtest)
        tapHanziWriteCoached(coached, round: round, playtest: playtest)
    }

    /// What the coach started, as text (spoken with audio on only): with cue words on, a stall or ghost shows the line
    /// of the bit ahead; the re-demo says 「再睇車仔行一次！」 and plays the car again; a sign shows its line (右's
    /// corner with 「轉彎唔提筆。」). Never a miss, never fuel.
    private func tapHanziWriteCoached(_ coached: [TapHanziWriteCoach], round: TapHanziWriteRound, playtest: Bool) {
        guard let copy = hanziWriteCopy, let plan = round.coach?.plan else { return }
        for event in coached {
            switch event {
            case .help(let help):
                VisaGamesLog.append("hanzi write help — \(help.kind) (no miss)")
                guard plan.cueWords, let index = round.helpBeat else { continue }
                let line = round.guide.spec.beats[index].line.zh
                tapHanziShowWriteBubble(HanziWriteLine(line), seconds: 3)
                tapHanziSpeak("guide.\(round.glyph).beat\(index + 1)", line, queued: false)
            case .redemo:
                tapHanziShowWriteBubble(HanziWriteLine(copy.redemo), seconds: Self.tapCountGuideDemoLead)
                tapHanziSpeak("write.redemo", copy.redemo, queued: false)
                let start = round.coach?.demoStartedAt ?? Date().timeIntervalSinceReferenceDate + Self.tapCountGuideDemoLead
                scheduleTapHanziDemoSpeech(round, start: start, playtest: playtest)
                VisaGamesLog.append("hanzi write redemo — 再睇車仔 (no miss)")
            case .cue(let cue):
                let text = round.guide.spec.cues[cue.index].line.zh
                let line = cue.sign == .stop ? copy.stopCue(text) : HanziWriteLine(text)
                tapHanziShowWriteBubble(line, seconds: 3)
                tapHanziSpeak("guide.\(round.glyph).cue\(cue.index + 1)", line.text + (line.sub ?? ""), queued: false)
            }
        }
    }

    /// The first help of a write (coach help, wrong start, reversal, off path) puts the glyph back to learning at once,
    /// as for letters; the finished write records its own result in `finishTapHanziRound`.
    private func tapHanziNoteWriteHelp(wasClean: Bool, round: TapHanziWriteRound, playtest: Bool) {
        guard wasClean, !round.clean else { return }
        tapHanziRecordWrite(round.glyph, clean: false, playtest: playtest)
    }

    /// Writing progress (`HanziWriteProgress`, two clean writes in a row): the child's store, or the preview copy a
    /// parent's 試玩 writes into (`clearHanziPreview` drops it). Never the recognition record: writing help is practice,
    /// not a finding miss.
    private func tapHanziRecordWrite(_ glyph: String, clean: Bool, playtest: Bool) {
        guard let pack = hanziPack else { return }
        if playtest {
            var progress = previewHanziWriteProgress ?? hanziWriteProgress
            progress.record(glyph, clean: clean, pack: pack)
            previewHanziWriteProgress = progress
            return
        }
        hanziWriteProgress.record(glyph, clean: clean, pack: pack)
        HanziWriteProgressStore().save(hanziWriteProgress)
    }
}

// MARK: - 一架一架數 / Tap & Count (v0.28.0, ADR 0017)

extension AppModel {
    private var tapCountTolerance: LineMatchTolerance {
        tapCountSettings.effectiveTolerance(shapeTrace: shapeTraceSettings, lineMatch: lineMatchSettings.tolerance)
    }

    private func makeTapCountBoard(seed: String, kind: ActivityKind, avoidingItem: String?) -> TapCountBoard {
        let question = TapCountGenerator.make(seed: seed, kind: kind, settings: tapCountSettings,
                                              recentTargets: tapCountRecentTargets, avoidingItem: avoidingItem,
                                              avoidingScene: tapCountLastScene)
        return TapCountBoard(question: question)
    }

    /// After the deal facts are written: remember the numeral (last 3 avoided) and the scene.
    private func noteTapCountDealt(_ board: TapCountBoard?) {
        guard let board else { return }
        tapCountRecentTargets = Array((tapCountRecentTargets + [board.target]).suffix(3))
        tapCountLastScene = board.question.scene
    }

    private func resetTapCountTransient() {
        tapCountNotice = nil
        tapCountTraceHintSpoken = []
        tapCountGuideBubble = nil
        tapCountGuideSpeechGeneration += 1
        tapCountFuelBefore = 0
        tapCountRoundStart = Date().timeIntervalSinceReferenceDate
    }

    private var tapCountUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isTapCountFamily == true }

    /// The tap-count board on screen (playtest copy while a parent reviews it).
    var currentTapCountBoard: TapCountBoard? {
        tapCountUsesPlaytest ? playtestTapCountBoard : tapCountBoard
    }

    /// Input is open: the round (or playtest) is on a tap-count card, not finished, not paused.
    var tapCountInputOpen: Bool {
        if tapCountUsesPlaytest {
            return !playtestCompleted && playtestTapCountBoard != nil && !playtestChoicesLocked
        }
        return session.mode == .lock && taskRoundOpen && activeActivityKind?.isTapCountFamily == true
            && !activityJustCompleted && tapCountBoard != nil && !choicesLocked
    }

    private var tapCountToken: String { tapCountUsesPlaytest ? playtestChoiceDealSeed : choiceDealSeed }

    /// Applies `body` to the board on screen and records the result fields. Nil when input is closed.
    @discardableResult
    private func changeTapCountBoard<T>(force: Bool = false, _ body: (inout TapCountBoard) -> T) -> T? {
        guard force || tapCountInputOpen else { return nil }
        if tapCountUsesPlaytest {
            guard var board = playtestTapCountBoard else { return nil }
            let result = body(&board)
            playtestTapCountBoard = board
            perf.playtestResultExtra(board.resultFields)
            return result
        }
        guard var board = tapCountBoard else { return nil }
        let result = body(&board)
        tapCountBoard = board
        perf.roundResultExtra(board.resultFields)
        return result
    }

    /// The words of the card on screen (Cantonese or English; the game logic is the same).
    private var tapCountLines: TapCountLines {
        TapCountLines(currentTapCountBoard?.question.language ?? .cantonese)
    }

    private func showTapCountNotice(_ prompt: SpokenPrompt) {
        tapCountNotice = prompt
        guideVoice.speak(prompt)
    }

    /// Stampy / the header: says the line that fits the stage (count, pick, or trace).
    private func speakTapCountPrompt() {
        guard let board = currentTapCountBoard else { return }
        let prompt: SpokenPrompt
        switch board.stage {
        case .tapping:
            prompt = board.isPick ? tapCountLines.pickPrompt(board.target) : board.question.prompt
        case .counted, .tracing:
            let clock = Date().timeIntervalSinceReferenceDate
            if board.question.tracesNumeral, board.stage == .tracing, board.guide?.isGlance != true,
               board.guideDemoPending(now: clock) {
                prompt = tapCountLines.guideWatchFirst(board.target)
            } else {
                prompt = board.question.tracesNumeral ? tapCountLines.tracePrompt(board.target)
                                                      : tapCountLines.total(board.target, scene: board.question.scene)
            }
        case .done:
            return
        }
        guideVoice.speak(prompt)
    }

    // MARK: Taps

    /// One tap on the vehicle in `bay` (the view's per-vehicle tap target). ★ / ★★: count
    /// (「一、二、三」, the last one reveals the numeral). ★★★: pick / unpick. Never a miss.
    func tapCountTap(bay tappedBay: Int) {
        let clock = Date().timeIntervalSinceReferenceDate
        guard currentTapCountBoard != nil else { return }
        let bay: Int? = tappedBay
        guard let outcome = changeTapCountBoard({ $0.tap(bay: bay, now: clock) }) else { return }
        guard let board = currentTapCountBoard else { return }
        let speakCount = tapCountSettings.countVoice
        switch outcome {
        case .counted(let k), .selected(let k):
            tapCountNotice = nil
            if speakCount { guideVoice.speakQueued(tapCountLines.number(k)) }
            VisaGamesLog.append("tapCount tap — 點 bay=\(bay ?? -1) k=\(k) pick=\(board.isPick)")
        case .unselected(let k):
            tapCountNotice = nil
            VisaGamesLog.append("tapCount unpick — 唔要 bay=\(bay ?? -1) k=\(k) (no miss)")
        case .completed(let k):
            tapCountNotice = nil
            if speakCount { guideVoice.speakQueued(tapCountLines.number(k)) }
            guideVoice.speakQueued(tapCountLines.total(k, scene: board.question.scene),
                                   english: tapCountSettings.english ? TapCountNumber.en(k) : nil)
            VisaGamesLog.append("tapCount counted — 點晒 \(k) item=\(board.question.itemID) taps=\(board.taps)")
            scheduleTapCountAfterCount(delay: startTapCountStrokeReveal(board: board, now: clock))
        case .recount(let again):
            VisaGamesLog.append("tapCount recount — 已點 bay=\(again) (badge flashes, not counted again)")
        case .doubleTapIgnored, .empty, .locked:
            break
        }
    }

    /// After the reveal: ★ finishes; ★★ / ★★★ park the set and open the numeral trace.
    private func scheduleTapCountAfterCount(delay: Double) {
        let token = tapCountToken
        let playtest = tapCountUsesPlaytest
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, self.tapCountToken == token, self.tapCountUsesPlaytest == playtest,
                  let board = self.currentTapCountBoard, board.stage == .counted else { return }
            if board.question.tracesNumeral {
                let tolerance = self.tapCountTolerance
                let colour = TapCountDrawing.traceColorIndex(board.question.scene)
                let plan = self.tapCountGuidePlan(for: board)
                let clock = Date().timeIntervalSinceReferenceDate
                let glance = self.strokeGlance(for: board, plan: plan, now: clock)
                self.changeTapCountBoard(force: true) {
                    $0.startTracing(tolerance: tolerance, colorIndex: colour, guidance: plan, now: clock,
                                    demoLead: Self.tapCountGuideDemoLead, glanceDuration: glance?.duration ?? 0)
                }
                self.tapCountTraceHintSpoken = []
                self.tapCountGuideBubble = nil
                self.noteStrokeGlance(board: board, reason: glance?.reason, now: clock)
                if let started = self.currentTapCountBoard, started.guide?.isGlance == true {
                    // The glance is silent (D8): only the usual trace prompt.
                    self.guideVoice.speakQueued(self.tapCountLines.tracePrompt(board.target))
                } else if let started = self.currentTapCountBoard, started.guideDemoPending(now: clock) {
                    self.guideVoice.speakQueued(self.tapCountLines.guideWatchFirst(board.target))
                    self.scheduleTapCountGuideDemoSpeech(target: board.target, at: clock + Self.tapCountGuideDemoLead)
                } else {
                    self.guideVoice.speakQueued(self.tapCountLines.tracePrompt(board.target))
                }
                VisaGamesLog.append(
                    "tapCount trace start — 畫 \(board.target) tolerance=\(tolerance.rawValue) guide=\(plan.level.rawValue) learned=\(plan.learned) demo=\(plan.demo)"
                )
            } else {
                let clock = Date().timeIntervalSinceReferenceDate
                // 筆順動畫: a replay (tap on the plate) moves the end; wait for the pen, then the flash.
                if let reveal = board.strokeReveal {
                    let wait = reveal.endsAt(now: clock) + Self.strokeRevealFlash - clock
                    if wait > 0.05 {
                        self.scheduleTapCountAfterCount(delay: wait)
                        return
                    }
                }
                self.changeTapCountBoard(force: true) { $0.finishWithoutTrace(now: clock) }
                self.finishTapCountRound(token: token, playtest: playtest)
            }
        }
    }

    // MARK: ★★★ OK and 擦晒

    /// OK: judged once. Stampy recounts the picks first (「一、二、三、四。四架。」). Right = the trace;
    /// wrong (more or fewer) = one miss with the existing policy (half the fuel + Think Pause).
    func tapCountSubmit() {
        let clock = Date().timeIntervalSinceReferenceDate
        guard let outcome = changeTapCountBoard({ $0.submit(now: clock) }) else { return }
        guard let board = currentTapCountBoard else { return }
        switch outcome {
        case .needsSelection:
            showTapCountNotice(tapCountLines.noneYet)
            VisaGamesLog.append("tapCount OK empty — 未揀車 (no miss)")
        case .judged(let correct, let k):
            tapCountNotice = nil
            pendingAnswerRecord = (board.submitTags(now: clock), board.resultFields)
            guideVoice.speakQueued(tapCountLines.recount(k), interrupt: true)
            VisaGamesLog.append(
                "tapCount OK — 撳 OK picked=\(k) target=\(board.target) correct=\(correct) submits=\(board.submits) item=\(board.question.itemID)"
            )
            if correct {
                recordTapCountCorrect()
                pendingAnswerRecord = nil
                scheduleTapCountAfterCount(delay: 0.9 * Double(k) + 1.2)
            } else {
                let playtest = tapCountUsesPlaytest
                tapCountFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes
                if playtest {
                    playtestHandle(.incorrect, selectionLabel: TapCountSubmitChoice.choice)
                } else {
                    handleEvaluation(.incorrect, selectionLabel: TapCountSubmitChoice.choice)
                }
                pendingAnswerRecord = nil
                guideVoice.speakQueued(tapCountLines.need(board.target))
            }
        case .locked:
            break
        }
    }

    /// A right OK is recorded now (mastery evidence); the visa waits for the trace.
    private func recordTapCountCorrect() {
        if tapCountUsesPlaytest {
            perf.playtestAnswer(choice: TapCountSubmitChoice.choice, correct: true, pendingBefore: playtestPendingMinutes,
                                pendingAfter: playtestPendingMinutes, hintOn: playtestHintUsed,
                                sequence: nil, record: pendingAnswerRecord)
        } else {
            perf.roundAnswer(choice: TapCountSubmitChoice.choice, correct: true, pendingBefore: pendingAwardMinutes,
                             pendingAfter: pendingAwardMinutes, hintOn: entryHintUsed,
                             sequence: nil, record: pendingAnswerRecord)
        }
    }

    /// 擦晒: clears every pick (never a miss). 3 s cooldown; the 4th press nudges OK; the 6th hides it.
    func tapCountErase() {
        let clock = Date().timeIntervalSinceReferenceDate
        guard let outcome = changeTapCountBoard({ $0.erase(now: clock) }) else { return }
        switch outcome {
        case .clearedNudge:
            showTapCountNotice(tapCountLines.eraserNudge)
        case .cleared, .clearedAndHidden:
            tapCountNotice = nil
        case .coolingDown, .unavailable:
            return
        }
        VisaGamesLog.append("tapCount 擦晒 — outcome=\(outcome) erases=\(currentTapCountBoard?.erases ?? 0) (no miss)")
    }

    /// After a ★★★ Think Pause: from the 2nd miss the demo count rings the first N vehicles
    /// (「一、二、三。三架。」); the success then counts as assisted.
    private func tapCountAfterThinkPause(playtest: Bool) {
        guard let board = currentTapCountBoard, board.isPick, board.stage == .tapping else { return }
        tapCountRoundStart = Date().timeIntervalSinceReferenceDate
        if board.misses >= TapCountBoard.demoAfterMisses, board.demoBays.isEmpty {
            changeTapCountBoard(force: true) { $0.startDemo() }
            guideVoice.speakQueued(tapCountLines.demo(board.target), interrupt: true)
            if playtest {
                playtestHintUsed = true
                perf.playtestHint(afterMisses: playtestMissCount)
            } else {
                entryHintUsed = true
                perf.roundHint(afterMisses: entryMissCount)
            }
            VisaGamesLog.append("tapCount demo — 示範數 \(board.target) after misses=\(board.misses) → assisted")
        } else {
            guideVoice.speak(tapCountLines.pickPrompt(board.target))
        }
    }

    // MARK: Trace

    /// The view drives the paint car on a local copy and hands the trace over at milestones and
    /// pen-up. Only a trace that grew from the current one is taken.
    func tapCountTraceCommit(_ next: ShapeTraceBoard) {
        guard tapCountInputOpen, let board = currentTapCountBoard, board.stage == .tracing,
              let current = board.trace else { return }
        guard next.isMonotonicSuccessor(of: current), next != current else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        changeTapCountBoard { $0.updateTrace(next, now: clock) }
        if tapCountNotice != nil, next.strokesDone != current.strokesDone || next.progress > current.progress + 20 {
            tapCountNotice = nil
        }
        if next.isComplete, !current.isComplete {
            guideVoice.speakWordCue(tapCountLines.cuePrompt(board.target), then: nil)
            tapCountGuideBubble = nil
            noteTapCountGuideTraceDone(board: board)
            VisaGamesLog.append(
                "tapCount trace done — 畫好 \(board.target) offPath=\(next.offPathCount) lifts=\(next.lifts) (practice, no miss)"
            )
            let token = tapCountToken
            let playtest = tapCountUsesPlaytest
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
                self?.finishTapCountRound(token: token, playtest: playtest)
            }
        } else if next.strokesDone > current.strokesDone {
            if let plan = board.guide?.plan, plan.hops, plan.cueWords, let hop = tapCountLines.guideHop(board.target) {
                // Guidance: the car hops to the next stroke 「返上去，戴帽！」 (mockup 03).
                guideVoice.speak(hop)
                showTapCountGuideBubble(hop, seconds: 3)
            } else {
                guideVoice.speak(tapCountLines.traceNext)
            }
            VisaGamesLog.append("tapCount stroke done — 第 \(next.strokesDone) 筆")
        } else if next.cornersReached.count > current.cornersReached.count, shapeTraceSettings.cornerStop {
            // A guidance cue line was already said just before this corner: no second voice.
            let cueSaid = board.guide.map { $0.plan.cueWords && !$0.cuesSaid.isEmpty } ?? false
            if !cueSaid { guideVoice.speak(tapCountLines.cornerPrompt) }
        }
    }

    func tapCountTraceWrongStart() {
        guard tapCountInputOpen else { return }
        noteTapCountGuideHelp(key: "wrong_start.\(currentTapCountBoard?.trace?.wrongStarts ?? 0)", kind: "wrong_start")
        showTapCountNotice(tapCountLines.wrongStartPrompt)
        VisaGamesLog.append("tapCount wrong start — 由綠色箭嘴開始 (no miss)")
    }

    func tapCountTraceReverse() {
        guard tapCountInputOpen else { return }
        noteTapCountGuideHelp(key: "reverse.\(currentTapCountBoard?.trace?.reverseDirections ?? 0)", kind: "reverse")
        showTapCountNotice(tapCountLines.reversePrompt)
        VisaGamesLog.append("tapCount reverse start — 跟住箭嘴方向 (no miss)")
    }

    func tapCountTraceHintShown(key: String) {
        guard tapCountInputOpen, tapCountTraceHintSpoken.insert(key).inserted else { return }
        noteTapCountGuideHelp(key: "off_path.\(key)", kind: "off_path")
        // With a stall help (標準 / 多啲) the guidance line speaks instead of 「架車等緊你」.
        if currentTapCountBoard?.guide?.plan.stallSeconds != nil { return }
        guideVoice.speak(tapCountLines.offPathPrompt)
        VisaGamesLog.append("tapCount hint — 架車等緊你 stroke=\(key) (no miss)")
    }

    // MARK: Guidance (v0.30.0; Opus spec approved by Carter 2026-10-18)

    /// The watch-first line plays before the demo car sets off.
    static let tapCountGuideDemoLead: Double = 1.4
    /// The 20 s re-demo plays at most this often per round.
    static let tapCountGuideMaxRedemos = 2

    /// Level from 數字設定; 識咗 from the clean-trace streak (both card languages share it).
    private func tapCountGuidePlan(for board: TapCountBoard) -> TapCountGuidePlan {
        TapCountGuidePlan(level: tapCountSettings.guidance,
                          learned: tapCountGuideProgress.isLearned(board.target, language: board.question.language))
    }

    /// Says each rhyme line as the ghost car starts its beat, then 「到你喇！」. A touch that ends the
    /// demo (or a new round) bumps the generation and the rest is dropped.
    private func scheduleTapCountGuideDemoSpeech(target n: Int, at start: Double) {
        guard let guide = NumeralGuide(n) else { return }
        tapCountGuideSpeechGeneration += 1
        let generation = tapCountGuideSpeechGeneration
        let token = tapCountToken
        let timeline = TapCountDemoTimeline(guide: guide)
        let lines = tapCountLines
        let beats = lines.guideBeats(n)
        var cues: [(Double, SpokenPrompt)] = zip(timeline.beatStarts, beats).map { ($0, $1) }
        if let merge = lines.guideMerge(n) { cues.append((timeline.mergeStart, merge)) }
        let clock = Date().timeIntervalSinceReferenceDate
        for (offset, prompt) in cues {
            DispatchQueue.main.asyncAfter(deadline: .now() + max(0, start + offset - clock)) { [weak self] in
                guard let self, self.tapCountGuideSpeechGeneration == generation, self.tapCountToken == token,
                      let board = self.currentTapCountBoard, board.stage == .tracing else { return }
                self.guideVoice.speakQueued(prompt)
            }
        }
    }

    private func showTapCountGuideBubble(_ prompt: SpokenPrompt, seconds: Double) {
        tapCountGuideBubble = TapCountGuideBubble(prompt: prompt, until: Date().timeIntervalSinceReferenceDate + seconds)
    }

    /// A touch during the demo: it ends at once (input is never locked); the remaining lines are dropped.
    func tapCountGuideSkipDemo() {
        let clock = Date().timeIntervalSinceReferenceDate
        let glance = currentTapCountBoard?.guide?.isGlance == true
        guard changeTapCountBoard({ $0.skipGuideDemo(now: clock) }) == true, let board = currentTapCountBoard else { return }
        tapCountGuideSpeechGeneration += 1
        if glance {
            // 筆順動畫 glance: silent (D8); the touch just ends it, nothing is painted.
            VisaGamesLog.append("tapCount stroke glance skipped — 落筆 (no miss)")
            return
        }
        guideVoice.speak(tapCountLines.guideYourTurn(board.target))
        VisaGamesLog.append("tapCount guide demo skipped — 落筆，示範停 (no miss)")
    }

    /// The board shows a help (stall ring + ghost, ghost to the end, or the 20 s re-demo). Noted once;
    /// any help means this trace is not clean, so the numeral is back to learning (識咗 needs 2 clean).
    func tapCountGuideHelp(key: String, kind: String) {
        guard tapCountInputOpen, let board = currentTapCountBoard, let guide = board.guide else { return }
        if kind == "redemo" {
            guard guide.redemos < Self.tapCountGuideMaxRedemos else { return }
        }
        guard noteTapCountGuideHelp(key: key, kind: kind) else { return }
        let lines = tapCountLines
        switch kind {
        case "stall", "ghost_to_end":
            guard guide.plan.cueWords, let trace = board.trace, let numeral = NumeralGuide(board.target) else { break }
            // The rhyme line of the bit ahead.
            let beats = lines.guideBeats(board.target)
            if let index = numeral.beats.firstIndex(where: { $0.stroke == trace.strokeIndex && $0.end > trace.progress + 10 }),
               beats.indices.contains(index) {
                guideVoice.speak(beats[index])
                showTapCountGuideBubble(beats[index], seconds: 3)
            }
        case "redemo":
            let clock = Date().timeIntervalSinceReferenceDate
            changeTapCountBoard { $0.restartGuideDemo(now: clock, lead: Self.tapCountGuideDemoLead) }
            tapCountGuideBubble = nil
            guideVoice.speak(lines.guideRedemo(board.target))
            scheduleTapCountGuideDemoSpeech(target: board.target, at: clock + Self.tapCountGuideDemoLead)
        default:
            break
        }
        VisaGamesLog.append("tapCount guide help — \(kind) key=\(key) (no miss)")
    }

    /// Just before a crossing / turn: the cue line, once per round (標準 until 識咗, 多啲).
    func tapCountGuideCue(index: Int) {
        guard tapCountInputOpen, let board = currentTapCountBoard, let plan = board.guide?.plan else { return }
        guard changeTapCountBoard({ $0.noteGuideCue(index) }) == true, plan.cueWords else { return }
        let cues = tapCountLines.guideCues(board.target)
        guard cues.indices.contains(index) else { return }
        guideVoice.speak(cues[index])
        showTapCountGuideBubble(cues[index], seconds: 3)
        VisaGamesLog.append("tapCount guide cue — \(board.target) cue=\(index + 1)")
    }

    /// Notes a help on the board; the first help of a child round puts the numeral back to learning.
    @discardableResult
    private func noteTapCountGuideHelp(key: String, kind: String) -> Bool {
        guard let board = currentTapCountBoard, board.guide != nil else { return false }
        let wasClean = board.guide?.clean ?? true
        guard changeTapCountBoard({ $0.noteGuideHelp(key: key, kind: kind) }) == true else { return false }
        if wasClean, !tapCountUsesPlaytest {
            var progress = tapCountGuideProgress
            progress.recordStall(board.target, language: board.question.language)
            saveTapCountGuideProgress(progress)
            // Back to learning: the 3 glances come back for when it is learned again.
            var strokes = strokeOrderProgress
            strokes.reset(TapCountGuideProgress.key(board.target, language: board.question.language))
            saveStrokeOrderProgress(strokes)
        }
        return true
    }

    /// Trace finished: a clean one adds to the streak (2 in a row = 識咗). Playtests never count.
    private func noteTapCountGuideTraceDone(board: TapCountBoard) {
        guard let guide = currentTapCountBoard?.guide ?? board.guide, !tapCountUsesPlaytest else { return }
        guard guide.clean else { return }
        var progress = tapCountGuideProgress
        progress.recordClean(board.target, language: board.question.language)
        saveTapCountGuideProgress(progress)
        VisaGamesLog.append(
            "tapCount guide clean — \(board.target) streak=\(progress.streak(board.target, language: board.question.language))"
        )
    }

    /// UserDefaults only; a failed write never reaches the child (the in-memory record still applies).
    private func saveTapCountGuideProgress(_ next: TapCountGuideProgress) {
        tapCountGuideProgress = next
        tapCountGuideProgressStore.save(next)
    }

    // MARK: 筆順動畫 (v0.31.0; stroke-order design D2–D4, digits only)

    /// ★ after the pen is done: the plate glows this long before the round finishes.
    static let strokeRevealFlash: Double = 0.8
    /// ★ the pen starts this long after 「八架！」 begins (D2).
    static let strokeRevealLead: Double = 0.2

    /// ★: the pen writes the lit numeral (提 / 一閃 once learned / 教). Returns the finish delay
    /// (2.4 s as in v0.30 when the pen is off or the numeral has no data).
    private func startTapCountStrokeReveal(board: TapCountBoard, now clock: Double) -> Double {
        guard !board.question.tracesNumeral, !board.isPick else { return 2.4 }
        let learned = tapCountGuideProgress.isLearned(board.target, language: board.question.language)
        guard let dosage = StrokeOrderPlan.star1(setting: tapCountSettings.strokeOrder, learned: learned),
              let timeline = StrokeOrderTimeline.digit(board.target, dosage: dosage) else {
            VisaGamesLog.append("tapCount stroke reveal — off or no data n=\(board.target)")
            return 2.4
        }
        changeTapCountBoard(force: true) {
            $0.startStrokeReveal(dosage: dosage, duration: timeline.duration, startAt: clock + Self.strokeRevealLead)
        }
        VisaGamesLog.append("tapCount stroke reveal — 筆仔寫 \(board.target) dose=\(dosage.rawValue) s=\(timeline.duration)")
        return max(2.4, Self.strokeRevealLead + timeline.duration + Self.strokeRevealFlash)
    }

    /// ★: a tap on the numeral plate (writing → finish now; written → replay, at most 2). Never a miss.
    func tapCountStrokeRevealTap() {
        let clock = Date().timeIntervalSinceReferenceDate
        guard let result = changeTapCountBoard({ $0.tapStrokeReveal(now: clock) }), result != .ignored else { return }
        VisaGamesLog.append("tapCount stroke reveal tap — \(result == .finished ? "寫完" : "再寫") (no miss)")
    }

    /// ★★ / ★★★: a silent pen glance instead of nothing, for a learned numeral at 標準 (D3).
    private func strokeGlance(for board: TapCountBoard, plan: TapCountGuidePlan,
                              now clock: Double) -> (duration: Double, reason: StrokeOrderProgress.GlanceReason)? {
        let key = TapCountGuideProgress.key(board.target, language: board.question.language)
        guard let reason = StrokeOrderPlan.star2Glance(
                setting: tapCountSettings.strokeOrder, guidance: plan.level, learned: plan.learned, carDemo: plan.demo,
                progress: strokeOrderProgress, key: key, today: StrokeOrderProgress.day(clock: clock)),
              let timeline = StrokeOrderTimeline.digit(board.target, dosage: .glance) else { return nil }
        return (timeline.duration, reason)
    }

    /// Glance budget and the 7-day day stamp (child rounds only; playtests never change it).
    private func noteStrokeGlance(board: TapCountBoard, reason: StrokeOrderProgress.GlanceReason?, now clock: Double) {
        guard !tapCountUsesPlaytest else { return }
        let key = TapCountGuideProgress.key(board.target, language: board.question.language)
        var next = strokeOrderProgress
        if let reason, currentTapCountBoard?.guide?.isGlance == true {
            next.consume(key, reason: reason)
            VisaGamesLog.append("tapCount stroke glance — \(board.target) reason=\(reason.rawValue) left=\(next.remaining(key))")
        }
        next.noteTraced(key, today: StrokeOrderProgress.day(clock: clock))
        saveStrokeOrderProgress(next)
    }

    /// UserDefaults only; a failed write never reaches the child.
    private func saveStrokeOrderProgress(_ next: StrokeOrderProgress) {
        strokeOrderProgress = next
        strokeOrderProgressStore.save(next)
    }

    /// Done (★ after the reveal; ★★ / ★★★ after the trace). The child round goes to the usual
    /// stamp; a finished 試玩 unlocks the stars (D11). Saving the playtest log never blocks.
    private func finishTapCountRound(token: String, playtest: Bool) {
        if playtest {
            guard isParentPlaytest, let kind = playtestKind, kind.isTapCountFamily, playtestChoiceDealSeed == token,
                  !playtestCompleted, let board = playtestTapCountBoard, board.isComplete else { return }
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: board.assisted || playtestHintUsed)
            playtestLastCorrectID = "tap_count"
            playtestCompleted = true
            playtestFuelMessage = nil
            clearPlaytestThinkPause()
            if parentPlaytestLog.playtestedOn(kind) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }
            }
            VisaGamesLog.append("playtest tapCount done — 試玩一架一架數完成 kind=\(kind.rawValue) stars unlocked, no visa")
            return
        }
        guard session.mode == .lock, taskRoundOpen, activeActivityKind?.isTapCountFamily == true,
              choiceDealSeed == token, !activityJustCompleted, let board = tapCountBoard, board.isComplete else { return }
        guard pendingAwardMinutes > 0 else {
            VisaGamesLog.append("tapCount done blocked — pending=0 → depot")
            returnToDepotOutOfFuel()
            return
        }
        let assisted = board.assisted || (board.isPick && entryHintUsed)
        lastCorrectChoiceID = "tap_count"
        lastIncorrectChoiceID = nil
        activityJustCompleted = true
        VisaGamesLog.append(
            "tapCount done — 完成 item=\(board.question.itemID) target=\(board.target) misses=\(board.misses) earnedMin=\(pendingAwardMinutes) assisted=\(assisted)"
        )
        applyEntrySuccess(assisted: assisted)
    }

    // MARK: Idle (model clock)

    /// ★ / ★★: after 8 s with nothing tapped the next vehicle blinks (twice at most).
    /// ★★★: after 10 s the prompt is read again. Never a miss.
    private func tapCountIdleCheck(now clock: Double) {
        guard tapCountInputOpen, let board = currentTapCountBoard, board.stage == .tapping else { return }
        let idle = board.idleFor(now: clock, since: tapCountRoundStart)
        if board.isPick {
            guard idle >= TapCountBoard.pickRepromptSeconds, board.idleReprompts < TapCountBoard.maxNudges else { return }
            changeTapCountBoard { $0.reprompt(now: clock) }
            guideVoice.speak(tapCountLines.pickPrompt(board.target))
            VisaGamesLog.append("tapCount idle reprompt — 再讀題 (no miss)")
        } else {
            guard idle >= TapCountBoard.nudgeAfterSeconds, board.idleNudges < TapCountBoard.maxNudges else { return }
            if changeTapCountBoard({ $0.nudge(now: clock) }) == true {
                guideVoice.speak(board.question.prompt)
                VisaGamesLog.append("tapCount idle nudge — 閃下一架 (no miss)")
            }
        }
    }

    // MARK: 數字設定 (parent; shared by the 3 cards)

    func setTapCountRange(_ range: TapCountRange) {
        guard session.mode == .parent, range != tapCountSettings.range else { return }
        var next = tapCountSettings
        next.range = range
        saveTapCountSettings(next, what: "range", value: range.label)
    }

    func setTapCountCountVoice(_ on: Bool) {
        guard session.mode == .parent, on != tapCountSettings.countVoice else { return }
        var next = tapCountSettings
        next.countVoice = on
        saveTapCountSettings(next, what: "count_voice", value: on ? "on" : "off")
    }

    func setTapCountEnglish(_ on: Bool) {
        guard session.mode == .parent, on != tapCountSettings.english else { return }
        var next = tapCountSettings
        next.english = on
        saveTapCountSettings(next, what: "english", value: on ? "on" : "off")
    }

    func setTapCountBadgeStyle(_ style: TapCountBadgeStyle) {
        guard session.mode == .parent, style != tapCountSettings.badgeStyle else { return }
        var next = tapCountSettings
        next.badgeStyle = style
        saveTapCountSettings(next, what: "badge_style", value: style.rawValue)
    }

    func setTapCountTraceScaffold(_ scaffold: TapCountTraceScaffold) {
        guard session.mode == .parent, scaffold != tapCountSettings.traceScaffold else { return }
        var next = tapCountSettings
        next.traceScaffold = scaffold
        saveTapCountSettings(next, what: "trace_scaffold", value: scaffold.code)
    }

    /// 描數字提示: 多啲 / 標準 / 少啲 (both card languages; the next trace uses it).
    func setTapCountGuidance(_ level: TapCountGuidanceLevel) {
        guard session.mode == .parent, level != tapCountSettings.guidance else { return }
        var next = tapCountSettings
        next.guidance = level
        saveTapCountSettings(next, what: "guidance", value: level.rawValue)
    }

    /// 筆順動畫 for digits: 教 / 提 / 關 (★ reveal and the ★★ glance; both card languages).
    func setTapCountStrokeOrder(_ setting: StrokeOrderSetting) {
        guard session.mode == .parent, setting != tapCountSettings.strokeOrder else { return }
        var next = tapCountSettings
        next.strokeOrder = setting
        saveTapCountSettings(next, what: "stroke_order", value: setting.rawValue)
    }

    /// nil = follow 畫形狀's tolerance.
    func setTapCountTolerance(_ tolerance: LineMatchTolerance?) {
        guard session.mode == .parent, tolerance != tapCountSettings.tolerance else { return }
        var next = tapCountSettings
        next.tolerance = tolerance
        saveTapCountSettings(next, what: "tolerance", value: tolerance?.rawValue ?? "follow_shape_trace")
    }

    /// UserDefaults only; a failed write never reaches the child (the in-memory setting still applies).
    private func saveTapCountSettings(_ next: TapCountSettings, what: String, value: String) {
        tapCountSettings = next
        tapCountSettingsStore.save(next)
        perf.tapCountSettingChanged(what: what, value: value)
        VisaGamesLog.append("tapCount settings — 數字設定 \(what)=\(value)")
    }
}

// MARK: - 椰子糖貼紙拼圖 / Coconut Candy's Sticker Puzzles (sticker puzzle design, Slice 1)

extension AppModel {
    /// The board's clock: the reference-date seconds the view drops and peeks with.
    private var stickerPuzzleClock: Double { Date().timeIntervalSinceReferenceDate }

    private var stickerPuzzleUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isStickerPuzzleFamily == true }

    /// The scenes, loaded once for the app (a missing or broken `scenes.json` gives the built-in scenes, logged).
    private var stickerSceneCatalog: StickerSceneCatalog { StickerPuzzleScenes.catalog }

    /// The lane's board: a parent's 試玩 plays its own round, never the child's.
    var currentStickerPuzzleBoard: StickerPuzzleBoard? {
        stickerPuzzleUsesPlaytest ? playtestStickerPuzzleBoard : stickerPuzzleBoard
    }

    /// Input reaches only the open round of the lane on screen: the child's in the lock, or a parent's 試玩. No Think Pause
    /// ever closes it (practice only).
    var stickerPuzzleInputOpen: Bool {
        if stickerPuzzleUsesPlaytest { return !playtestCompleted && playtestStickerPuzzleBoard != nil }
        return session.mode == .lock && taskRoundOpen && activeActivityKind?.isStickerPuzzleFamily == true
            && !activityJustCompleted && stickerPuzzleBoard != nil
    }

    /// A round of the card at the ticket's tier (a 試玩 walks ★ → ★★ → ★★★): the next scene of the bag the three cards
    /// share, a variant not shown last time for it and a fresh cut, rerolled off the avoided item. The board keeps the
    /// 貼紙設定 snapshot; the open round never reads it again. A scene that had to stand in for the bag's pick is logged.
    private func makeStickerPuzzleBoard(seed: String, kind: ActivityKind, level: ActivityLevel,
                                        avoidingItem: String?) -> StickerPuzzleBoard {
        let question = StickerPuzzleGenerator.make(seed: seed, card: kind.stickerPuzzleCard ?? .bigPieces, level: level,
                                                   catalog: stickerSceneCatalog, history: stickerPuzzleHistory,
                                                   settings: stickerPuzzleSettings, avoidingItem: avoidingItem)
        if let picked = question.standInFor {
            VisaGamesLog.append("stickerPuzzle stand-in — 換咗場景 picked=\(picked) dealt=\(question.sceneID) item=\(question.itemID)")
        }
        return StickerPuzzleBoard(question: question)
    }

    /// After the deal facts are written: the scene leaves the bag, its variant and cut are remembered (saved at once; a
    /// failed save keeps them in memory), the coach's quiet time starts and the last round's lines are forgotten.
    private func noteStickerPuzzleDealt(_ board: StickerPuzzleBoard?) {
        guard let board else { return }
        stickerPuzzleHistory.note(board.question, catalog: stickerSceneCatalog)
        stickerPuzzleHistoryStore.save(stickerPuzzleHistory)
        stickerPuzzleRoundStart = stickerPuzzleClock
        stickerPuzzleLinesSaid = [:]
    }

    /// The deal facts: the lane's round (the card's reference round when there is none).
    private func stickerPuzzleFacts(_ board: StickerPuzzleBoard?, kind: ActivityKind) -> PerfDealFacts {
        PerfChoiceCatalog.facts(stickerPuzzle: board?.question
            ?? StickerPuzzleGenerator.reference(kind.stickerPuzzleCard ?? .bigPieces, catalog: stickerSceneCatalog))
    }

    /// The header (Stampy), the board appearing and the 20 s re-prompt: the card's line from the lane's own board. Queued
    /// with an interrupt, so a recorded `stickerPuzzle.*` clip wins over the system voice once there is one.
    func speakStickerPuzzlePrompt(playtest: Bool) {
        guard let board = playtest ? playtestStickerPuzzleBoard : stickerPuzzleBoard else { return }
        guideVoice.speakQueued(StickerPuzzleCopy.intro(board.question), interrupt: true)
    }

    /// Says `line` unless the same line was said within `StickerPuzzleCoach.lineCooldownSeconds` (a child bouncing a
    /// sticker or tapping one space again is not talked at); `interrupt` false queues it after what is playing.
    private func stickerPuzzleSay(_ line: SpokenPrompt, english: String? = nil, interrupt: Bool = true) {
        let clock = stickerPuzzleClock
        guard StickerPuzzleCoach.maySay(line.key, lastSaid: stickerPuzzleLinesSaid, now: clock) else { return }
        stickerPuzzleLinesSaid[line.key] = clock
        guideVoice.speakQueued(line, english: english, interrupt: interrupt)
    }

    /// The dealt round's scene (its cheer): the catalog's, or the built-in one a deal fell back to.
    private func stickerPuzzleScene(_ question: StickerPuzzleQuestion) -> StickerScene {
        stickerSceneCatalog.contains(question.sceneID) ? stickerSceneCatalog.scene(question.sceneID)
            : StickerSceneCatalog.builtIn.scene(question.sceneID)
    }

    /// The view runs drops and peeks on a local copy and hands the board over at once. Only a board that grew from the
    /// lane's own is taken, so the round finishes once. Drag only: a press that never moved is a peek (its number said),
    /// never a placement. Practice only: a wrong space only wobbles the sticker home, nothing here is a miss and nothing
    /// touches the minutes; the celebration plays, then the stamp.
    func stickerPuzzleCommit(_ next: StickerPuzzleBoard) {
        guard stickerPuzzleInputOpen, let current = currentStickerPuzzleBoard else { return }
        guard next.isSuccessor(of: current) else {
            VisaGamesLog.append("stickerPuzzle commit refused — 舊版本 item=\(next.question.itemID)")
            return
        }
        guard next != current else { return }
        let playtest = stickerPuzzleUsesPlaytest
        if playtest { playtestStickerPuzzleBoard = next } else { stickerPuzzleBoard = next }
        let q = next.question
        // 英文數字: each number's English word after the Cantonese line.
        let english: (Int) -> String? = { q.englishNumbers ? TapCountNumber.en($0) : nil }
        // A tray sticker pressed without a drag says its number; an empty space tapped says its own (cooled down).
        for peek in next.peeks.dropFirst(current.peeks.count) where q.numbers.indices.contains(peek.piece) {
            let n = q.numbers[peek.piece]
            stickerPuzzleSay(peek.isSlot ? StickerPuzzleCopy.slot(n) : StickerPuzzleCopy.pick(n), english: english(n))
        }
        for drop in next.drops.dropFirst(current.drops.count) {
            switch drop.outcome {
            case .placed(let piece):
                // Each number queued, so a quick child never cuts one off; then 「仲有兩塊！」 / 「最後一塊喇！」.
                let n = q.numbers[piece]
                guideVoice.speakQueued(StickerPuzzleCopy.placed(n), english: english(n))
                let left = q.pieceCount - next.placed.count
                if left == 2 || left == 1 { stickerPuzzleSay(StickerPuzzleCopy.left(left), interrupt: false) }
            case .wrongSlot(let piece, let slot):
                // Both numbers, never a scolding; the same sticker's second wrong drop also says where to look (the
                // board draws the dotted way).
                let shown = q.numbers[slot], wanted = q.numbers[piece]
                stickerPuzzleSay(StickerPuzzleCopy.wrong(shown: shown, wanted: wanted))
                if StickerPuzzleCoach.helpDue(next, piece: piece) {
                    stickerPuzzleSay(StickerPuzzleCopy.hint(wanted), interrupt: false)
                }
                VisaGamesLog.append(
                    "stickerPuzzle wrong space — 貼錯 shown=\(shown) wanted=\(wanted) item=\(q.itemID) (practice, no miss)")
            case .returned, .ignored:
                break
            }
        }
        if playtest { perf.playtestResultExtra(next.resultFields) } else { perf.roundResultExtra(next.resultFields) }
        guard next.isComplete, !current.isComplete else { return }
        stickerPuzzleSay(StickerPuzzleCopy.done(stickerPuzzleScene(q)), interrupt: false)
        stickerPuzzleSay(StickerPuzzleCopy.doneCar, interrupt: false)
        VisaGamesLog.append(
            "stickerPuzzle done — 砌好 item=\(q.itemID) drops=\(next.drops.count) firstTry=\(next.firstTryPieces)/\(q.pieceCount) (practice)")
        let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
        DispatchQueue.main.asyncAfter(deadline: .now() + StickerPuzzleCoach.celebrationSeconds) { [weak self] in
            self?.finishStickerPuzzleRound(token: token, playtest: playtest)
        }
    }

    /// The celebration is over: the child's round goes to the usual stamp / visa with the minutes left, never assisted (a
    /// practice round: no `answer_attempt`, no miss). Under parent controls the child's finish is held for its deal and
    /// stamps once on Return. A finished 試玩 unlocks this card's stars (only this card's: each sticker card has its own).
    private func finishStickerPuzzleRound(token: String, playtest: Bool) {
        if playtest {
            guard isParentPlaytest, let kind = playtestKind, kind.isStickerPuzzleFamily, playtestChoiceDealSeed == token,
                  !playtestCompleted, playtestStickerPuzzleBoard?.isComplete == true else { return }
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)
            playtestLastCorrectID = StickerPuzzleFacts.practice
            playtestCompleted = true
            playtestFuelMessage = nil
            if parentPlaytestLog.playtestedOn(kind) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }
            }
            VisaGamesLog.append("stickerPuzzle playtest \(kind.rawValue) done — 試玩\(kind.parentCardTitle)砌好 stars unlocked, no visa")
            return
        }
        guard taskRoundOpen, activeActivityKind?.isStickerPuzzleFamily == true, choiceDealSeed == token,
              !activityJustCompleted, stickerPuzzleBoard?.isComplete == true else { return }
        // Parent controls opened during the celebration: the stamp needs the child lock, so the round is held for Return.
        guard stickerPuzzleFinishHold.finishesNow(token, mode: session.mode) else {
            VisaGamesLog.append(
                "stickerPuzzle done under parent controls — held for return item=\(stickerPuzzleBoard?.question.itemID ?? "")")
            return
        }
        guard pendingAwardMinutes > 0 else {
            VisaGamesLog.append("stickerPuzzle done blocked — pending=0 → depot")
            returnToDepotOutOfFuel()
            return
        }
        lastCorrectChoiceID = StickerPuzzleFacts.practice
        lastIncorrectChoiceID = nil
        activityJustCompleted = true
        VisaGamesLog.append(
            "stickerPuzzle done — 砌好晒 item=\(stickerPuzzleBoard?.question.itemID ?? "") earnedMin=\(pendingAwardMinutes) (practice, no mastery)")
        applyEntrySuccess(assisted: false)
    }

    /// `returnToChild`, in the child lock: a round held under parent controls stamps now, once, if its deal is still the
    /// open one. A reset or a new deal has dropped it; `finishStickerPuzzleRound` checks the round and board again.
    private func finishHeldStickerPuzzleRound() {
        guard let round = stickerPuzzleFinishHold.release(openRound: taskRoundOpen ? choiceDealSeed : nil,
                                                          mode: session.mode) else { return }
        VisaGamesLog.append("stickerPuzzle held under parent controls — finishing on return")
        finishStickerPuzzleRound(token: round, playtest: false)
    }

    // MARK: 貼紙設定 (parent; saved at once, read at the next deal)

    /// 英文數字: each number said in English after the Cantonese (default off).
    func setStickerPuzzleEnglishNumbers(_ on: Bool) {
        guard session.mode == .parent, on != stickerPuzzleSettings.englishNumbers else { return }
        var next = stickerPuzzleSettings
        next.englishNumbers = on
        saveStickerPuzzleSettings(next, what: "english", value: on ? "on" : "off")
    }

    /// 點空格讀號碼: a tap on an empty space says its number (Carter: on by default). Placing stays drag only either way.
    func setStickerPuzzleSlotTapReadsNumber(_ on: Bool) {
        guard session.mode == .parent, on != stickerPuzzleSettings.tapEmptyReadsNumber else { return }
        var next = stickerPuzzleSettings
        next.tapEmptyReadsNumber = on
        saveStickerPuzzleSettings(next, what: "slotTap", value: on ? "on" : "off")
    }

    /// 砌好後保留白色切線: the finished picture keeps faint white facet lines (Carter: on by default, like a sticker book).
    func setStickerPuzzleFacetLines(_ on: Bool) {
        guard session.mode == .parent, on != stickerPuzzleSettings.retainFacetLines else { return }
        var next = stickerPuzzleSettings
        next.retainFacetLines = on
        saveStickerPuzzleSettings(next, what: "facetLines", value: on ? "on" : "off")
    }

    /// Saved at once in its own UserDefaults key (a failed save leaves it in memory; the child path never waits on it),
    /// with its own `config_change`; a round on screen keeps its snapshot.
    private func saveStickerPuzzleSettings(_ next: StickerPuzzleSettings, what: String, value: String) {
        stickerPuzzleSettings = next
        stickerPuzzleSettingsStore.save(next)
        perf.stickerPuzzleSettingChanged(what: what, value: value)
        VisaGamesLog.append("stickerPuzzle settings — 貼紙設定 \(what)=\(value) (from the next round)")
    }
}

// MARK: - 椰子糖車車迷宮 / Coconut Candy's Car Maze (ADR 0027; three cards since UAT round 1)

extension AppModel {
    /// The board's clock: the reference-date seconds the view drives the walker with.
    private var gardenMazeClock: Double { Date().timeIntervalSinceReferenceDate }

    private var gardenMazeUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isGardenMazeFamily == true }

    /// The lane's board: a parent's 試玩 plays its own round, never the child's.
    var currentGardenMazeBoard: GardenMazeBoard? { gardenMazeUsesPlaytest ? playtestGardenMazeBoard : gardenMazeBoard }

    /// Input reaches only the open round of the lane on screen: the child's in the lock, or a parent's 試玩. No Think Pause
    /// ever closes it (practice only).
    var gardenMazeInputOpen: Bool {
        if gardenMazeUsesPlaytest { return !playtestCompleted && playtestGardenMazeBoard != nil }
        return session.mode == .lock && taskRoundOpen && activeActivityKind?.isGardenMazeFamily == true
            && !activityJustCompleted && gardenMazeBoard != nil
    }

    /// A round of the card's car game from the bank of the ticket's stars (a 試玩 walks ★ → ★★ → ★★★): a route not dealt
    /// yet in this round of its deck and never the game's last, in a theme not shown yet and never the last one,
    /// rerolled off the avoided item. The board keeps the 迷宮設定 snapshot; the open round never reads it again.
    private func makeGardenMazeBoard(seed: String, kind: ActivityKind, level: ActivityLevel,
                                     avoidingItem: String?) -> GardenMazeBoard {
        GardenMazeBoard(question: GardenMazeGenerator.make(seed: seed, submode: kind.gardenMazeSubmode ?? .carWalk,
                                                           level: level, settings: gardenMazeSettings,
                                                           history: gardenMazeHistory, avoidingItem: avoidingItem))
    }

    /// After the deal facts are written: the route leaves its deck and the theme its round (saved at once; a failed save
    /// keeps them in memory), the coach's quiet time starts and the last round's lines are forgotten.
    private func noteGardenMazeDealt(_ board: GardenMazeBoard?) {
        guard let board else { return }
        gardenMazeHistory.note(board.question)
        gardenMazeHistoryStore.save(gardenMazeHistory)
        gardenMazeRoundStart = gardenMazeClock
        gardenMazeLinesSaid = [:]
    }

    /// The deal facts: the lane's round (the card's reference round when there is none).
    private func gardenMazeFacts(_ board: GardenMazeBoard?, kind: ActivityKind) -> PerfDealFacts {
        PerfChoiceCatalog.facts(gardenMaze: board?.question ?? GardenMazeGenerator.reference(kind.gardenMazeSubmode ?? .carWalk))
    }

    /// The header (Stampy), the board appearing and the 20 s re-prompt: the round's line from the lane's own board. Queued
    /// with an interrupt, so a recorded `gardenMaze.*` clip wins over the system voice once there is one.
    func speakGardenMazePrompt(playtest: Bool) {
        guard let board = playtest ? playtestGardenMazeBoard : gardenMazeBoard else { return }
        guideVoice.speakQueued(GardenMazeCopy.intro(board), interrupt: true)
    }

    /// Says `line` unless the same line was said within `GardenMazeCoach.lineCooldownSeconds` (a child pushing at a hedge or
    /// a dead end is not talked at); `interrupt` false queues it after what is playing (the counting road's numbers).
    private func gardenMazeSay(_ line: SpokenPrompt, interrupt: Bool = true) {
        let clock = gardenMazeClock
        if let said = gardenMazeLinesSaid[line.key], clock < said + GardenMazeCoach.lineCooldownSeconds { return }
        gardenMazeLinesSaid[line.key] = clock
        guideVoice.speakQueued(line, interrupt: interrupt)
    }

    /// The view drives the board on a local copy and hands it over on pen-up and when a line is due (a start on the goal,
    /// a dead end found, a tile tried, a stone bloomed, a gift delivered, a fork reached, a wrong lane, the arrival). Only a
    /// board that grew from the lane's own is taken, so the round finishes once. Practice only: nothing here is a miss (a
    /// wrong tile only bounces back, a wrong lane is a soft bump) and nothing touches the minutes; the celebration plays,
    /// then the stamp.
    func gardenMazeCommit(_ next: GardenMazeBoard) {
        guard gardenMazeInputOpen, let current = currentGardenMazeBoard else { return }
        guard next.isSuccessor(of: current) else {
            VisaGamesLog.append("gardenMaze commit refused — 舊版本 item=\(next.question.itemID)")
            return
        }
        guard next != current else { return }
        let playtest = gardenMazeUsesPlaytest
        if playtest { playtestGardenMazeBoard = next } else { gardenMazeBoard = next }
        let before = current.walker, after = next.walker
        if after.wrongStarts > before.wrongStarts { gardenMazeSay(GardenMazeCopy.wrongStart) }
        let found = after.deadEndsFound.subtracting(before.deadEndsFound)
        // 數住兜風's dead ends are its wrong lanes: the wrong-number line below says what to do there.
        if !found.isEmpty, next.countRoute == nil {
            // 補條馬路's broken edge has its own line (the tray glows); a hedge dead end or a fenced road the usual one.
            let broken = found.contains { after.graph.nodes[$0].role == .socket }
            gardenMazeSay(broken ? GardenMazeCopy.fixBroken : GardenMazeCopy.deadEnd)
            VisaGamesLog.append(
                "gardenMaze dead end — 冇路 found=\(after.deadEndsFound.count)/\(after.graph.deadEnds.count) item=\(next.question.itemID) (practice, no miss)")
        }
        if next.tileTries.count > current.tileTries.count {
            let fixed = next.placedTile != nil && current.placedTile == nil
            gardenMazeSay(fixed ? GardenMazeCopy.fixFixed : GardenMazeCopy.fixNotYet)
            VisaGamesLog.append(
                "gardenMaze tile — \(fixed ? "駁好" : "未駁通") tries=\(next.tileTries.count) item=\(next.question.itemID) (practice, no miss)")
        }
        // 數住兜風: each stone's number as it blooms, queued so a fast car never cuts one off (the English word after it
        // with 英文數數); a gift's thank-you; at a fork "what comes after …?"; at a wrong lane's number, back to the fork.
        for number in next.bloomed.dropFirst(current.bloomed.count) {
            guideVoice.speakQueued(GardenMazeCopy.stone(number),
                                   english: next.question.englishCounting ? GardenMazeCopy.stoneEnglish(number) : nil)
        }
        if let road = next.countRoute {
            for index in next.delivered.dropFirst(current.delivered.count) where road.mailboxes.indices.contains(index) {
                gardenMazeSay(GardenMazeCopy.delivered(road.mailboxes[index].friend), interrupt: false)
            }
            for fork in next.forksReached.dropFirst(current.forksReached.count) where road.nextNumbers.indices.contains(fork) {
                gardenMazeSay(GardenMazeCopy.fork(next: road.nextNumbers[fork]), interrupt: false)
            }
            for turn in next.wrongTurns.dropFirst(current.wrongTurns.count) where road.forks.indices.contains(turn.fork)
                && road.forks[turn.fork].indices.contains(turn.lane) {
                let shown = road.forks[turn.fork][turn.lane].number, wanted = road.nextNumbers[turn.fork]
                gardenMazeSay(GardenMazeCopy.wrongTurn(shown: shown, wanted: wanted))
                VisaGamesLog.append(
                    "gardenMaze wrong lane — 行錯路口 shown=\(shown) wanted=\(wanted) item=\(next.question.itemID) (practice, no miss)")
            }
        }
        if playtest { perf.playtestResultExtra(next.resultFields) } else { perf.roundResultExtra(next.resultFields) }
        guard next.isComplete, !current.isComplete else { return }
        // The counting road's last numbers finish first; elsewhere the arrival cuts in.
        gardenMazeSay(GardenMazeCopy.arrive(next), interrupt: next.question.submode != .countDelivery)
        VisaGamesLog.append(
            "gardenMaze arrived — 到咗 item=\(next.question.itemID) theme=\(next.question.theme.rawValue) distance=\(Int(after.distance.rounded())) bumps=\(after.wallBumps) deadEnds=\(after.deadEndEntries) (practice)")
        let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
        DispatchQueue.main.asyncAfter(deadline: .now() + GardenMazeCoach.celebrationSeconds) { [weak self] in
            self?.finishGardenMazeRound(token: token, playtest: playtest)
        }
    }

    /// The pen has been away from the car for 2 s on the board the child is drawing on (the view's current copy, passed
    /// with it, because the committed board can be a stroke behind): 「椰子糖等緊你」, at most once in the cooldown.
    func gardenMazeWaitHint(on snapshot: GardenMazeBoard) {
        guard gardenMazeInputOpen, let current = currentGardenMazeBoard, !snapshot.isComplete,
              snapshot == current || snapshot.isSuccessor(of: current) else { return }
        gardenMazeSay(GardenMazeCopy.wait)
        VisaGamesLog.append("gardenMaze wait — 等緊你 item=\(snapshot.question.itemID) (no miss)")
    }

    /// The celebration is over: the child's round goes to the usual stamp / visa with the minutes left, never assisted (a
    /// practice round: no `answer_attempt`, no miss). Under parent controls the child's finish is held for its deal and
    /// stamps once on Return. A finished 試玩 unlocks this card's stars (only this card's: each car game has its own).
    private func finishGardenMazeRound(token: String, playtest: Bool) {
        if playtest {
            guard isParentPlaytest, let kind = playtestKind, kind.isGardenMazeFamily, playtestChoiceDealSeed == token,
                  !playtestCompleted, playtestGardenMazeBoard?.isComplete == true else { return }
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)
            playtestLastCorrectID = GardenMazeFacts.practice
            playtestCompleted = true
            playtestFuelMessage = nil
            if parentPlaytestLog.playtestedOn(kind) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }
            }
            VisaGamesLog.append("playtest \(kind.rawValue) done — 試玩\(kind.parentCardTitle)完成 stars unlocked, no visa")
            return
        }
        guard taskRoundOpen, activeActivityKind?.isGardenMazeFamily == true, choiceDealSeed == token, !activityJustCompleted,
              gardenMazeBoard?.isComplete == true else { return }
        // Parent controls opened during the celebration: the stamp needs the child lock, so the round is held for Return.
        guard gardenMazeFinishHold.finishesNow(token, mode: session.mode) else {
            VisaGamesLog.append("gardenMaze done under parent controls — held for return item=\(gardenMazeBoard?.question.itemID ?? "")")
            return
        }
        guard pendingAwardMinutes > 0 else {
            VisaGamesLog.append("gardenMaze done blocked — pending=0 → depot")
            returnToDepotOutOfFuel()
            return
        }
        lastCorrectChoiceID = GardenMazeFacts.practice
        lastIncorrectChoiceID = nil
        activityJustCompleted = true
        VisaGamesLog.append(
            "gardenMaze done — 到咗 item=\(gardenMazeBoard?.question.itemID ?? "") earnedMin=\(pendingAwardMinutes) (practice, no mastery)")
        applyEntrySuccess(assisted: false)
    }

    /// `returnToChild`, in the child lock: a round held under parent controls stamps now, once, if its deal is still the
    /// open one. A reset or a new deal has dropped it; `finishGardenMazeRound` checks the round and board again.
    private func finishHeldGardenMazeRound() {
        guard let round = gardenMazeFinishHold.release(openRound: taskRoundOpen ? choiceDealSeed : nil,
                                                       mode: session.mode) else { return }
        VisaGamesLog.append("gardenMaze held under parent controls — finishing on return")
        finishGardenMazeRound(token: round, playtest: false)
    }

    // MARK: 迷宮設定 (parent; saved at once, read at the next deal)

    /// 英文數數 (數住兜風). Each card turns on and off with its own stars, so the panel has no car game switches any more.
    func setGardenMazeEnglishCounting(_ on: Bool) {
        guard session.mode == .parent, on != gardenMazeSettings.englishCounting else { return }
        var next = gardenMazeSettings
        next.englishCounting = on
        saveGardenMazeSettings(next, what: "english", value: on ? "on" : "off")
    }

    /// Saved at once in its own UserDefaults key (a failed save leaves it in memory; the child path never waits on it),
    /// with its own `config_change`; a round on screen keeps its snapshot.
    private func saveGardenMazeSettings(_ next: GardenMazeSettings, what: String, value: String) {
        gardenMazeSettings = next
        gardenMazeSettingsStore.save(next)
        perf.gardenMazeSettingChanged(what: what, value: value)
        VisaGamesLog.append("gardenMaze settings — 迷宮設定 \(what)=\(value) (from the next round)")
    }
}

// MARK: - 貓貓天平 / Cat Balance (0.43.0 / 93; CAT-BALANCE-DESIGN, DECISIONS-20261203)

extension AppModel {
    /// The board's clock: the reference-date seconds the view draws with.
    private var catBalanceClock: Double { Date().timeIntervalSinceReferenceDate }

    private var catBalanceUsesPlaytest: Bool { isParentPlaytest && playtestKind?.isCatBalanceFamily == true }

    /// The lane's board: a parent's 試玩 plays its own round, never the child's.
    var currentCatBalanceBoard: CatBalanceBoard? { catBalanceUsesPlaytest ? playtestCatBalanceBoard : catBalanceBoard }

    /// Input reaches only the open round of the lane on screen: the child's in the lock, or a parent's 試玩; never during
    /// that lane's Think Pause after a wrong 確認.
    var catBalanceInputOpen: Bool {
        if catBalanceUsesPlaytest { return !playtestChoicesLocked && playtestCatBalanceBoard != nil }
        return session.mode == .lock && taskRoundOpen && activeActivityKind?.isCatBalanceFamily == true
            && !activityJustCompleted && !choicesLocked && catBalanceBoard != nil
    }

    /// A round dealt from 天平設定 and the family's last 3 targets (an English twin deals the very same round). The
    /// board keeps it; the open round never reads the settings again except 讀數 / 加英文 for what is said and shown.
    private func makeCatBalanceBoard(seed: String, kind: ActivityKind, avoidingItem: String?) -> CatBalanceBoard {
        let question = CatBalanceGenerator.make(seed: seed, kind: kind, settings: catBalanceSettings,
                                                recentTargets: catBalanceRecentTargets, avoidingItem: avoidingItem)
        return CatBalanceBoard(question: question, now: catBalanceClock,
                               reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }

    /// After the deal facts are written: remember the target (the family's last 3 are not dealt again) and start the
    /// board's clock.
    private func noteCatBalanceDealt(_ board: CatBalanceBoard?) {
        guard let board else { return }
        catBalanceRecentTargets = Array((catBalanceRecentTargets + [board.question.target])
            .suffix(CatBalanceGenerator.recentWindow))
        scheduleCatBalanceCheck()
    }

    /// The header (Stampy): the round's opening line from the lane's own board, in its card's language.
    func speakCatBalancePrompt(playtest: Bool) {
        guard let board = playtest ? playtestCatBalanceBoard : catBalanceBoard else { return }
        guideVoice.speak(CatBalanceLines(kind: board.question.kind).intro(board.question))
    }

    /// Applies `body` to the lane's board and records its result fields. Nil when input is closed (`force`: a held cat is
    /// still let go, so a drag cut off by parent controls never leaves a cat on the stylus).
    @discardableResult
    private func changeCatBalanceBoard<T>(force: Bool = false, _ body: (inout CatBalanceBoard) -> T) -> T? {
        guard force || catBalanceInputOpen else { return nil }
        let playtest = catBalanceUsesPlaytest
        guard var board = playtest ? playtestCatBalanceBoard : catBalanceBoard else { return nil }
        let result = body(&board)
        if playtest {
            playtestCatBalanceBoard = board
            perf.playtestResultExtra(board.resultFields)
        } else {
            catBalanceBoard = board
            perf.roundResultExtra(board.resultFields)
        }
        scheduleCatBalanceCheck()
        return result
    }

    // MARK: Taps and drags (design §4.5: tap first, drag second; never a miss)

    func catBalanceTap(at point: LineMatchPoint) {
        let clock = catBalanceClock
        guard let outcome = changeCatBalanceBoard({ $0.tap(at: point, now: clock) }),
              let board = currentCatBalanceBoard else { return }
        let lines = CatBalanceLines(kind: board.question.kind)
        // 加英文: the English word after a numeral or a count's total (Cantonese cards; the English cards are all English).
        let english = board.question.language == .cantonese && catBalanceSettings.english
        switch outcome {
        case .countedGiven(let k, let total):
            // 貓對貓: counting the given cats, like 一架一架數 · 點一點 (they stay put): each count aloud with 讀數, then
            // the total, always.
            if catBalanceSettings.countVoice { guideVoice.speakQueued(lines.count(k)) }
            if k == total { guideVoice.speakQueued(lines.total(total), english: english ? TapCountNumber.en(total) : nil) }
        case .numeral(_, let value):
            guideVoice.speakQueued(lines.numeral(value), english: english ? TapCountNumber.en(value) : nil, interrupt: true)
        case .launched, .returning, .givenAlreadyCounted, .empty, .tooSoon, .locked:
            break
        }
        VisaGamesLog.append("catBalance tap — \(outcome) item=\(board.question.itemID) (practice, no miss)")
    }

    /// A press on a counter cat or a pan cat moved 12u: the cat goes on the stylus (it weighs nothing there).
    @discardableResult
    func catBalanceBeginDrag(at point: LineMatchPoint) -> Bool {
        let clock = catBalanceClock
        return (changeCatBalanceBoard({ $0.beginDrag(at: point, now: clock) }) ?? nil) != nil
    }

    func catBalanceEndDrag(at point: LineMatchPoint) {
        let clock = catBalanceClock
        guard let drop = changeCatBalanceBoard(force: true, { $0.endDrag(at: point, now: clock) }),
              let board = currentCatBalanceBoard else { return }
        if case .otherSide(true) = drop {
            guideVoice.speakQueued(CatBalanceLines(kind: board.question.kind).otherSide, interrupt: true)
        }
        VisaGamesLog.append("catBalance drop — \(drop) item=\(board.question.itemID) (practice, no miss)")
    }

    /// The board went away mid-drag (parent controls, a new screen): the held cat floats back.
    func catBalanceCancelDrag() {
        let clock = catBalanceClock
        changeCatBalanceBoard(force: true) { $0.cancelDrag(now: clock) }
    }

    // MARK: 確認 (Carter, 2026-12-06: only it judges, as 連一連's 完成 and 一架一架數's OK do)

    /// Right: the answer is recorded and the existing finish follows once the beam is still (`.completed` in
    /// `catBalanceAdvance`). Wrong: one miss through the lane's existing wrong-answer handler (fuel halved, the 10 s
    /// Think Pause, the depot once it is empty), with the minutes before it kept for the Think Pause card. An empty pan
    /// hears the opening line again and a moving cat is ignored: neither is judged, neither is a miss.
    func catBalanceConfirm() {
        let clock = catBalanceClock
        let playtest = catBalanceUsesPlaytest
        guard let outcome = changeCatBalanceBoard({ $0.confirm(now: clock) }),
              let board = currentCatBalanceBoard else { return }
        switch outcome {
        case .right(let count):
            pendingAnswerRecord = board.confirmRecord(count: count)
            if playtest {
                perf.playtestAnswer(choice: CatBalanceFacts.confirmChoice, correct: true, pendingBefore: playtestPendingMinutes,
                                    pendingAfter: playtestPendingMinutes, hintOn: playtestHintUsed,
                                    sequence: nil, record: pendingAnswerRecord)
            } else {
                perf.roundAnswer(choice: CatBalanceFacts.confirmChoice, correct: true, pendingBefore: pendingAwardMinutes,
                                 pendingAfter: pendingAwardMinutes, hintOn: entryHintUsed,
                                 sequence: nil, record: pendingAnswerRecord)
            }
            pendingAnswerRecord = nil
            VisaGamesLog.append(
                "catBalance 確認 — 啱 count=\(count) confirms=\(board.confirms) item=\(board.question.itemID) (finish once still)")
        case .wrong(let count):
            pendingAnswerRecord = board.confirmRecord(count: count)
            catBalanceFuelBefore = playtest ? playtestPendingMinutes : pendingAwardMinutes
            VisaGamesLog.append(
                "catBalance 確認 — 唔啱 count=\(count) target=\(board.question.target) confirms=\(board.confirms) item=\(board.question.itemID)")
            if playtest {
                playtestHandle(.incorrect, selectionLabel: CatBalanceFacts.confirmChoice)
            } else {
                handleEvaluation(.incorrect, selectionLabel: CatBalanceFacts.confirmChoice)
            }
            pendingAnswerRecord = nil
        case .empty:
            speakCatBalancePrompt(playtest: playtest)
            VisaGamesLog.append("catBalance 確認 — 未擺貓 item=\(board.question.itemID) (no miss)")
        case .moving, .locked:
            break
        }
    }

    // MARK: Clock (landings, the finish, idle hints)

    /// One check at the board's next due time (a landing or the end of the hold); a newer deal or a reset drops it. The
    /// half-second tick is the safety net.
    private func scheduleCatBalanceCheck() {
        guard let due = currentCatBalanceBoard?.nextCheckAt else { return }
        catBalanceCheckGeneration += 1
        let generation = catBalanceCheckGeneration
        let delay = max(0, due - catBalanceClock) + 0.01
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, self.catBalanceCheckGeneration == generation else { return }
            self.catBalanceAdvance()
        }
    }

    private func catBalanceTick(now clock: Double) {
        guard catBalanceInputOpen else { return }
        catBalanceAdvance()
        guard let board = currentCatBalanceBoard else { return }
        var next = board
        guard let hint = next.idleHint(now: clock) else { return }
        changeCatBalanceBoard { $0 = next }
        guideVoice.speakQueued(CatBalanceLines(kind: next.question.kind).hint(hint, question: next.question), interrupt: true)
        VisaGamesLog.append("catBalance hint — level \(hint.level) \(hint.rawValue) item=\(next.question.itemID) (no miss)")
    }

    /// Lands what is due, then says each landing's count (讀數), the first 「呢邊重咗！」 and, after a right 確認 once the
    /// beam is still, the success line; the usual finish follows (`CatBalanceFinishTiming`, `finishCatBalanceRound`).
    private func catBalanceAdvance() {
        let clock = catBalanceClock
        let playtest = catBalanceUsesPlaytest
        guard let current = currentCatBalanceBoard, current.nextCheckAt.map({ $0 <= clock }) == true,
              let events = changeCatBalanceBoard({ $0.advance(now: clock) }),
              let board = currentCatBalanceBoard else { return }
        let lines = CatBalanceLines(kind: board.question.kind)
        for event in events {
            switch event {
            case .landed(let count):
                if catBalanceSettings.countVoice { guideVoice.speakQueued(lines.count(count)) }
            case .firstHeavy:
                guideVoice.speakQueued(lines.heavy)
            case .completed:
                // 加埋 only, once, after the beam is level and still: first addend from 1, second
                // addend from 1, then the whole total from 1, then the done line. Landing counts
                // and the count bubble are unchanged.
                for part in lines.additionRecap(board.question) {
                    guideVoice.speakQueued(part)
                }
                guideVoice.speakQueued(lines.done(board.question))
                VisaGamesLog.append(
                    "catBalance level — 天平平咗 item=\(board.question.itemID) adds=\(board.adds) removes=\(board.removes) help=\(board.helpLevel) (practice)")
                let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
                let finishDelay = CatBalanceFinishTiming.delay(given: board.question.given)
                DispatchQueue.main.asyncAfter(deadline: .now() + finishDelay) { [weak self] in
                    self?.finishCatBalanceRound(token: token, playtest: playtest)
                }
            }
        }
    }

    /// After a right 確認 (its `answer_attempt` already written; any wrong ones already halved the fuel): the child's round
    /// goes to the usual stamp / visa with the minutes left, not assisted. Under parent controls the child's finish is
    /// held for its deal and stamps once on Return. A finished 試玩 unlocks this card's stars (its own record; a twin's
    /// does not count).
    private func finishCatBalanceRound(token: String, playtest: Bool) {
        if playtest {
            guard isParentPlaytest, let kind = playtestKind, kind.isCatBalanceFamily, playtestChoiceDealSeed == token,
                  !playtestCompleted, playtestCatBalanceBoard?.isComplete == true else { return }
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)
            playtestLastCorrectID = CatBalanceFacts.practice
            playtestCompleted = true
            playtestFuelMessage = nil
            if parentPlaytestLog.playtestedOn(kind) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(kind, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }
            }
            VisaGamesLog.append("playtest catBalance done — 試玩貓貓天平完成 kind=\(kind.rawValue) stars unlocked, no visa")
            return
        }
        guard taskRoundOpen, activeActivityKind?.isCatBalanceFamily == true, choiceDealSeed == token, !activityJustCompleted,
              catBalanceBoard?.isComplete == true else { return }
        // Parent controls opened within the 2.4 s: the stamp needs the child lock, so the round is held for Return.
        guard catBalanceFinishHold.finishesNow(token, mode: session.mode) else {
            VisaGamesLog.append("catBalance done under parent controls — held for return item=\(catBalanceBoard?.question.itemID ?? "")")
            return
        }
        guard pendingAwardMinutes > 0 else {
            VisaGamesLog.append("catBalance done blocked — pending=0 → depot")
            returnToDepotOutOfFuel()
            return
        }
        lastCorrectChoiceID = CatBalanceFacts.practice
        lastIncorrectChoiceID = nil
        activityJustCompleted = true
        VisaGamesLog.append(
            "catBalance done — 天平平咗 item=\(catBalanceBoard?.question.itemID ?? "") earnedMin=\(pendingAwardMinutes) (practice, no mastery)")
        applyEntrySuccess(assisted: false)
    }

    /// `returnToChild`, in the child lock: a round held under parent controls stamps now, once, if its deal is still the
    /// open one. A reset or a new deal has dropped it; `finishCatBalanceRound` checks the round and board again.
    private func finishHeldCatBalanceRound() {
        guard let round = catBalanceFinishHold.release(openRound: taskRoundOpen ? choiceDealSeed : nil,
                                                       mode: session.mode) else { return }
        VisaGamesLog.append("catBalance held under parent controls — finishing on return")
        finishCatBalanceRound(token: round, playtest: false)
    }

    // MARK: 天平設定 (parent; shared by the six cards; saved at once, read at the next deal)

    func setCatBalanceRange(_ range: CatBalanceRange) {
        guard session.mode == .parent, range != catBalanceSettings.range else { return }
        var next = catBalanceSettings
        next.range = range
        saveCatBalanceSettings(next, what: "range", value: "\(range.rawValue)")
    }

    func setCatBalanceCountVoice(_ on: Bool) {
        guard session.mode == .parent, on != catBalanceSettings.countVoice else { return }
        var next = catBalanceSettings
        next.countVoice = on
        saveCatBalanceSettings(next, what: "count_voice", value: on ? "on" : "off")
    }

    func setCatBalanceEnglish(_ on: Bool) {
        guard session.mode == .parent, on != catBalanceSettings.english else { return }
        var next = catBalanceSettings
        next.english = on
        saveCatBalanceSettings(next, what: "english", value: on ? "on" : "off")
    }

    func setCatBalanceRandomSides(_ on: Bool) {
        guard session.mode == .parent, on != catBalanceSettings.randomSides else { return }
        var next = catBalanceSettings
        next.randomSides = on
        saveCatBalanceSettings(next, what: "random_sides", value: on ? "on" : "off")
    }

    /// Saved at once in its own UserDefaults key (a failed save leaves it in memory; the child path never waits on it),
    /// with its own `config_change`.
    private func saveCatBalanceSettings(_ next: CatBalanceSettings, what: String, value: String) {
        catBalanceSettings = next
        catBalanceSettingsStore.save(next)
        perf.catBalanceSettingChanged(what: what, value: value)
        VisaGamesLog.append("catBalance settings — 天平設定 \(what)=\(value) (from the next round)")
    }
}

// MARK: - 畫直線・四方 (four-direction design; 0.42.0 / 92)

extension AppModel {
    /// The demo car starts after 「睇住架車先！」 (PROVISIONAL, R4).
    static let orientedLineDemoLead: Double = 1.4
    /// The first line's demo waits for the round's header line too (PROVISIONAL, R4).
    static let orientedLineFirstLineLead: Double = 4.0

    private var orientedLineUsesPlaytest: Bool { isParentPlaytest && playtestKind == .traceOrientedLines }

    /// The lane's board: a parent's 試玩 plays its own round, never the child's.
    var currentOrientedLineBoard: OrientedLineBoard? {
        orientedLineUsesPlaytest ? playtestOrientedLineBoard : orientedLineBoard
    }

    /// The lane's guidance record (its dealt 畫線提示 and the current line's run).
    var currentOrientedLineGuide: OrientedLineGuideTally? {
        orientedLineUsesPlaytest ? playtestOrientedLineGuide : orientedLineGuide
    }

    /// Input reaches only the open round of the lane on screen: the child's in the lock, or a parent's 試玩.
    private var orientedLineInputOpen: Bool {
        if orientedLineUsesPlaytest { return !playtestCompleted && playtestOrientedLineBoard != nil }
        return session.mode == .lock && taskRoundOpen && activeActivityKind == .traceOrientedLines
            && !activityJustCompleted && orientedLineBoard != nil
    }

    /// A round dealt from this card's own settings: the question keeps them as its snapshot (線形, 方向, 畫線提示,
    /// 畫線寬容度). The open round never reads `orientedLineSettings` again; 畫形狀設定 is never read.
    private func makeOrientedLineBoard(seed: String, avoidingItem: String?) -> OrientedLineBoard {
        OrientedLineBoard(question: OrientedLineGenerator.make(seed: seed, settings: orientedLineSettings,
                                                               avoidingItem: avoidingItem))
    }

    /// A new round on `lane`: the caption on screen goes, and that lane's said lines start again; the other lane's
    /// record stays (a 試玩 never clears or fills the child's, design §6.4).
    private func resetOrientedLineTransient(lane: OrientedLineLane) {
        orientedLineCaption = nil
        orientedLineSpoken.newLine(lane)
    }

    /// A line becomes current: its plan from the dealt 畫線提示 and the variant's 識咗 now (the child's record; a 試玩
    /// reads it and never writes it).
    private func orientedLineStartLine(playtest: Bool, lead: Double) {
        guard let board = playtest ? playtestOrientedLineBoard : orientedLineBoard, let line = board.currentLine else {
            return
        }
        var guide = (playtest ? playtestOrientedLineGuide : orientedLineGuide) ?? OrientedLineGuideTally(question: board.question)
        guide.startLine(learned: orientedLineProgress.isLearned(line.variant), now: Date().timeIntervalSinceReferenceDate,
                        demoLead: lead)
        if playtest { playtestOrientedLineGuide = guide } else { orientedLineGuide = guide }
        orientedLineSpoken.newLine(playtest ? .playtest : .child)
    }

    /// Says `lines` and shows them as they are said, on the board they belong to (Q8, design §6.4): one state drives both
    /// the voice and the text, and the board hides the text once F moves (§6.2). `interrupt` cuts what is playing (a
    /// refusal, a help line, an arrival); otherwise the lines queue after it. A cue (「打橫、across」) adds its English word.
    private func orientedLineSay(_ lines: [SpokenPrompt], on board: OrientedLineBoard, interrupt: Bool) {
        guard !lines.isEmpty else { return }
        orientedLineCaption = OrientedLineCaption(lines, on: board)
        for (index, line) in lines.enumerated() {
            let english = line.key.hasPrefix("trace.cue.") ? line.english : nil
            guideVoice.speakQueued(line, english: english, interrupt: interrupt && index == 0)
        }
    }

    /// The round's line (shown in the header), then the current line's demo lines or start words, shown as they are said
    /// (the round appears; the 20 s re-prompt).
    func speakOrientedLinePrompt(playtest: Bool) {
        guard let board = playtest ? playtestOrientedLineBoard : orientedLineBoard else { return }
        guideVoice.speak(board.question.prompt)
        guard let line = board.currentLine, board.frontier < OrientedLineBoard.liftMinimum else { return }
        let guide = playtest ? playtestOrientedLineGuide : orientedLineGuide
        let demo = guide?.run?.demoPending(now: Date().timeIntervalSinceReferenceDate) == true
        orientedLineSay(OrientedLineCopy.lineStart(line.variant, demo: demo), on: board, interrupt: false)
    }

    /// The view drives the board on a local copy and hands it over on pen-up and when a line finishes. Only a board that
    /// grew from the current one is taken, so each line finishes once. Refused red-end touches are coached with the
    /// actual green end; a finished line says 「到終點喇！」 and its cue, records the dealt variant's 識咗 (the child's
    /// lane only), then the next line's demo or start words — all shown as they are said; the last line ends the round
    /// after 2.4 s.
    func orientedLineCommit(_ next: OrientedLineBoard) {
        guard orientedLineInputOpen, let current = currentOrientedLineBoard else { return }
        guard next.isMonotonicSuccessor(of: current) else {
            VisaGamesLog.append("orientedLine commit refused — 舊版本 item=\(next.question.itemID)")
            return
        }
        guard next != current else { return }
        let playtest = orientedLineUsesPlaytest
        if playtest { playtestOrientedLineBoard = next } else { orientedLineBoard = next }
        if next.reverseDirections > current.reverseDirections, let line = current.currentLine {
            let early = next.earlyFinishTaps > current.earlyFinishTaps
            if playtest { playtestOrientedLineGuide?.noteRefusal(next.reverseDirections) }
            else { orientedLineGuide?.noteRefusal(next.reverseDirections) }
            orientedLineSay([early ? OrientedLineCopy.earlyFinish(line.variant) : OrientedLineCopy.reverse(line.variant)],
                            on: next, interrupt: true)
            VisaGamesLog.append(
                "orientedLine refused — \(early ? "early finish" : "reverse") variant=\(line.variant.rawValue) (no miss)")
        }
        if next.lineIndex > current.lineIndex {
            for index in current.lineIndex..<min(next.lineIndex, next.lines.count) {
                // 識咗 of the dealt line's variant, judged by its own guidance record; a 試玩 changes nothing.
                let variant = next.lines[index].variant
                let clean = (playtest ? playtestOrientedLineGuide : orientedLineGuide)?.currentClean ?? false
                if let learned = OrientedLineLearning.lineDone(orientedLineProgress, variant: variant, clean: clean,
                                                              lane: playtest ? .playtest : .child) {
                    orientedLineProgress = learned
                    orientedLineProgressStore.save(learned)
                }
                VisaGamesLog.append(
                    "orientedLine line done — 到終點 variant=\(variant.rawValue) done=\(index + 1)/\(next.lines.count) clean=\(clean) offPath=\(next.offPathCount) (practice, no miss)")
            }
            let finished = next.lines[next.lineIndex - 1].variant
            var said = [OrientedLineCopy.arrive, OrientedLineCopy.cue(finished)]
            if let line = next.currentLine {
                orientedLineStartLine(playtest: playtest, lead: Self.orientedLineDemoLead)
                let demo = (playtest ? playtestOrientedLineGuide : orientedLineGuide)?.run?.plan.demo == true
                said += OrientedLineCopy.lineStart(line.variant, demo: demo)
            } else {
                said.append(ShapeTraceCopy.donePrompt)
            }
            orientedLineSay(said, on: next, interrupt: true)
        }
        let fields = OrientedLineRecord.resultFields(board: next, guide: playtest ? playtestOrientedLineGuide : orientedLineGuide,
                                                     playtest: playtest)
        if playtest { perf.playtestResultExtra(fields) } else { perf.roundResultExtra(fields) }
        guard next.isComplete, !current.isComplete else { return }
        let token = playtest ? playtestChoiceDealSeed : choiceDealSeed
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            self?.finishOrientedLineRound(token: token, playtest: playtest)
        }
    }

    /// Everything is drawn. Practice only: no `answer_attempt`, no miss; the child's round goes to the usual stamp /
    /// visa (not assisted). Under parent controls the child's finish is held for its deal and stamps once on Return
    /// (C6: this card only; 畫直線 · 熱身 keeps `finishShapeTraceRound`). A finished 試玩 unlocks this card's stars.
    private func finishOrientedLineRound(token: String, playtest: Bool) {
        if playtest {
            guard isParentPlaytest, playtestKind == .traceOrientedLines, playtestChoiceDealSeed == token,
                  !playtestCompleted, playtestOrientedLineBoard?.isComplete == true else { return }
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: false)
            playtestLastCorrectID = "shape_trace"
            playtestCompleted = true
            playtestFuelMessage = nil
            if parentPlaytestLog.playtestedOn(.traceOrientedLines) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(.traceOrientedLines, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
                if gameAssignmentBanner == ParentPlaytestLog.needsPlaytestBanner { gameAssignmentBanner = nil }
            }
            orientedLineAdvisory = false
            VisaGamesLog.append("playtest orientedLine done — 試玩畫直線・四方完成 stars unlocked, no visa")
            return
        }
        guard taskRoundOpen, activeActivityKind == .traceOrientedLines, choiceDealSeed == token, !activityJustCompleted,
              orientedLineBoard?.isComplete == true else { return }
        // Parent controls opened within the 2.4 s: the stamp needs the child lock, so the round is held for Return.
        guard orientedLineFinishHold.finishesNow(token, mode: session.mode) else {
            VisaGamesLog.append(
                "orientedLine done under parent controls — held for return item=\(orientedLineBoard?.question.itemID ?? "")")
            return
        }
        guard pendingAwardMinutes > 0 else {
            VisaGamesLog.append("orientedLine done blocked — pending=0 → depot")
            returnToDepotOutOfFuel()
            return
        }
        lastCorrectChoiceID = "shape_trace"
        lastIncorrectChoiceID = nil
        activityJustCompleted = true
        VisaGamesLog.append(
            "orientedLine done — 全部畫好 item=\(orientedLineBoard?.question.itemID ?? "") earnedMin=\(pendingAwardMinutes) (practice, no mastery)")
        applyEntrySuccess(assisted: false)
    }

    /// `returnToChild`, in the child lock: a round held under parent controls stamps now, once, if its deal is still the
    /// open one. A reset or a new deal has dropped it; `finishOrientedLineRound` checks the round and board again.
    private func finishHeldOrientedLineRound() {
        guard let round = orientedLineFinishHold.release(openRound: taskRoundOpen ? choiceDealSeed : nil,
                                                         mode: session.mode) else { return }
        VisaGamesLog.append("orientedLine held under parent controls — finishing on return")
        finishOrientedLineRound(token: round, playtest: false)
    }

    /// A help episode just appeared on the board the child is drawing on — the view's current copy, passed with it,
    /// because the committed board can be a stroke behind (a pen still down, F already moved). Noted once, so the line is
    /// not clean; its line said and shown at most once a line, chosen from that board. Never a miss.
    func orientedLineHelpShown(_ help: OrientedLineHelp, on snapshot: OrientedLineBoard) {
        guard orientedLineInputOpen, let current = currentOrientedLineBoard,
              snapshot == current || snapshot.isMonotonicSuccessor(of: current),
              let line = snapshot.currentLine else { return }
        let playtest = orientedLineUsesPlaytest
        guard var guide = playtest ? playtestOrientedLineGuide : orientedLineGuide else { return }
        guard guide.note(help) else { return }
        if case .redemo = help { guide.redemo(now: Date().timeIntervalSinceReferenceDate, lead: Self.orientedLineDemoLead) }
        if playtest { playtestOrientedLineGuide = guide } else { orientedLineGuide = guide }
        if let prompt = OrientedLineCopy.helpLine(help, board: snapshot),
           orientedLineSpoken.firstTime(prompt.key, lane: playtest ? .playtest : .child) {
            var said = [prompt]
            if case .redemo = help { said += OrientedLineCopy.lineStart(line.variant, demo: true) }
            orientedLineSay(said, on: snapshot, interrupt: true)
        }
        VisaGamesLog.append("orientedLine help — \(help.kind) variant=\(line.variant.rawValue) (no miss)")
    }

    /// A touch while the demo plays ends it; the view swallows that touch (it never paints or moves the car).
    func orientedLineDemoTouch() {
        guard orientedLineInputOpen else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        if orientedLineUsesPlaytest { _ = playtestOrientedLineGuide?.touch(now: clock) }
        else { _ = orientedLineGuide?.touch(now: clock) }
    }

    /// The header (Stampy): the round's line again with the demo, on demand. It counts as help (design §6.1).
    func orientedLineDemoAgain() {
        guard orientedLineInputOpen, let board = currentOrientedLineBoard, let line = board.currentLine else { return }
        let clock = Date().timeIntervalSinceReferenceDate
        if orientedLineUsesPlaytest { playtestOrientedLineGuide?.demoOnDemand(now: clock, lead: Self.orientedLineDemoLead) }
        else { orientedLineGuide?.demoOnDemand(now: clock, lead: Self.orientedLineDemoLead) }
        guideVoice.speak(board.question.prompt)
        orientedLineSay(OrientedLineCopy.lineStart(line.variant, demo: true), on: board, interrupt: false)
        VisaGamesLog.append("orientedLine demo again — header variant=\(line.variant.rawValue) (help)")
    }

    // MARK: 畫直線・四方設定 (this card only; saved at once, used from the next deal)

    func setOrientedLineShape(_ shape: OrientedLineShapeSetting) {
        guard session.mode == .parent, shape != orientedLineSettings.lineShape else { return }
        var next = orientedLineSettings
        next.lineShape = shape
        saveOrientedLineSettings(next, what: "line_shape", value: shape.rawValue, lineSetChanged: true)
    }

    func setOrientedLineDirection(_ direction: OrientedLineDirectionSetting) {
        guard session.mode == .parent, direction != orientedLineSettings.lineDirection else { return }
        var next = orientedLineSettings
        next.lineDirection = direction
        saveOrientedLineSettings(next, what: "line_direction", value: direction.rawValue, lineSetChanged: true)
    }

    func setOrientedLineHelp(_ level: TapCountGuidanceLevel) {
        guard session.mode == .parent, level != orientedLineSettings.lineHelp else { return }
        var next = orientedLineSettings
        next.lineHelp = level
        saveOrientedLineSettings(next, what: "line_help", value: level.rawValue, lineSetChanged: false)
    }

    func setOrientedLineTolerance(_ tolerance: LineMatchTolerance) {
        guard session.mode == .parent, tolerance != orientedLineSettings.tolerance else { return }
        var next = orientedLineSettings
        next.tolerance = tolerance
        saveOrientedLineSettings(next, what: "tolerance", value: tolerance.rawValue, lineSetChanged: false)
    }

    /// Saved at once in the card's own store with its own `config_change`; a round on screen keeps its snapshot.
    private func saveOrientedLineSettings(_ next: OrientedLineSettings, what: String, value: String, lineSetChanged: Bool) {
        orientedLineSettings = next
        orientedLineSettingsStore.save(next)
        if lineSetChanged { orientedLineAdvisory = true }
        perf.orientedLineSettingChanged(what: what, value: value)
        VisaGamesLog.append("orientedLine settings — 畫直線・四方設定 \(what)=\(value) (from the next round)")
    }
}

// MARK: - 分類 · 邊個唔同類 (patterns-sorting P1, 0.41.0 / 91)

extension AppModel {
    private var oddOneOutUsesPlaytest: Bool { isParentPlaytest && playtestKind == .oddOneOut }

    /// The lane's board: a parent's 試玩 plays its own round, never the child's.
    var currentOddOneOutBoard: OddOneOutBoard? { oddOneOutUsesPlaytest ? playtestOddOneOutBoard : oddOneOutBoard }

    /// The lane on screen is revealing (or holding) a solved round: its cards take no taps.
    var oddOneOutRevealing: Bool { (oddOneOutUsesPlaytest ? playtestReveal : childReveal).activeDeal != nil }

    /// The bubble: the latest line (a wrong card's name, the hint, the explain line), else the round's prompt.
    var oddOneOutBubble: PatternSortLine {
        if let line = oddOneOutTransientLine { return line }
        guard let board = currentOddOneOutBoard else { return OddOneOutCopy.generic }
        return OddOneOutCopy.prompt(board.question, guidance: sortSettings.guidance)
    }

    /// Input reaches only the open round of the lane on screen: the child's in the lock, or a parent's 試玩.
    private var oddOneOutInputOpen: Bool {
        oddOneOutUsesPlaytest ? !playtestChoicesLocked
            : session.mode == .lock && taskRoundOpen && activeActivityKind == .oddOneOut && !choicesLocked && !activityJustCompleted
    }

    /// Deals on the ladder's live step for the tier (the child's 14-day warm-up first; a playtest reads the child's step
    /// and never writes it). An empty pool, unreachable for saved settings, deals the tier's 形狀 step. The read-through
    /// this round gets is fixed here (`read_through`).
    private func makeOddOneOutBoard(seed: String, level: ActivityLevel, playtest: Bool) -> OddOneOutBoard {
        let methods = sortSettings.methods
        if !playtest, patternSortProgress.warmUp(.oddOneOut, level, methods: methods, now: Date()) {
            PatternSortProgressStore().save(patternSortProgress)
        }
        var dealMethods = methods
        let step: PatternSortStep
        if let live = patternSortProgress.liveStep(.oddOneOut, level, methods: methods) {
            step = live
        } else {
            step = PatternSortLadder.shapeFallback(.oddOneOut, level)
            dealMethods = [.shape]
            VisaGamesLog.append("odd one out config_fallback — 分類方法冇得出題 level=\(level.code) step=\(step.code)")
        }
        let question = OddOneOutGenerator.make(seed: seed, step: step, methods: dealMethods,
                                               avoidingItem: playtest ? nil : lastDealtItem[.oddOneOut])
        let readThrough = patternSortProgress.readThrough(.oddOneOut, question.step, guidance: sortSettings.guidance)
        if playtest { playtestOddOneOutReadThrough = readThrough } else { oddOneOutReadThrough = readThrough }
        return OddOneOutBoard(question: question, deal: seed, guidance: sortSettings.guidance, methods: methods)
    }

    /// A new deal in `lane`: that lane's waiting miss goes (astra R2: never the other lane's), then the shared display.
    private func resetOddOneOutTransient(lane: RoundRevealLane) {
        oddOneOutPendingMiss.drop(lane: lane)
        clearOddOneOutDisplay()
    }

    /// The bubble line, the light and the idle clock of the lane on screen (the speech generation moves on).
    private func clearOddOneOutDisplay() {
        patternSortSpeechGeneration += 1
        oddOneOutCursor.reset()
        oddOneOutBubbleGeneration += 1
        oddOneOutTransientLine = nil
        oddOneOutLastActionAt = Date().timeIntervalSinceReferenceDate
        oddOneOutIdleSpoken = false
    }

    /// The lane on screen: a parent's 試玩 or the child's round.
    private var oddOneOutLane: RoundRevealLane { oddOneOutUsesPlaytest ? .playtest : .child }

    /// The board on screen waits for its own new wrong card's miss (its lane and deal only).
    private var oddOneOutMissPending: Bool {
        guard let board = currentOddOneOutBoard else { return false }
        return oddOneOutPendingMiss.isPending(lane: oddOneOutLane, deal: board.deal)
    }

    /// The dealt question's facts with the condition fields (`ladder_step`, `methods`, `voice`, `read_through`).
    private func oddOneOutFacts() -> PerfDealFacts {
        let playtest = oddOneOutUsesPlaytest
        guard let board = playtest ? playtestOddOneOutBoard : oddOneOutBoard else {
            return PerfChoiceCatalog.facts(kind: .oddOneOut, seed: "reference")
        }
        return PatternSortFacts.facts(oddOneOut: board.question, methods: sortSettings.methodsCode,
                                      voice: sortSettings.audioEnabled,
                                      readThrough: playtest ? playtestOddOneOutReadThrough : oddOneOutReadThrough)
    }

    private func showOddOneOutLine(_ line: PatternSortLine, seconds: Double) {
        oddOneOutBubbleGeneration += 1
        let generation = oddOneOutBubbleGeneration
        oddOneOutTransientLine = line
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard self?.oddOneOutBubbleGeneration == generation else { return }
            self?.oddOneOutTransientLine = nil
        }
    }

    /// A choice tap, a miss, the hint, a replay and leaving the board stop speech and clear the light: only the speech
    /// generation changes, never the deal seed (design §5.4).
    private func cancelOddOneOutSpeech() {
        patternSortSpeechGeneration += 1
        guideVoice.stop()
    }

    /// One line on the queued path with its stable key (a clip wins, else the zh-HK / yue-HK voice, else silence), only
    /// with 分類設定's 廣東話語音 on. Every line is also on the bubble, so silence loses nothing.
    private func speakOddOneOutLine(_ line: PatternSortLine) {
        cancelOddOneOutSpeech()
        guard sortSettings.audioEnabled else { return }
        guideVoice.speakQueued(line.prompt, interrupt: true)
    }

    /// The board's first appearance and the bubble's replay: the read-through (the rule line with the emblem or sign
    /// lit, then the prompt) when this deal got it, else the prompt alone. A replay restarts from item 1.
    func speakOddOneOutPrompt() {
        let playtest = oddOneOutUsesPlaytest
        guard let board = currentOddOneOutBoard, !board.isComplete, !oddOneOutMissPending, oddOneOutInputOpen,
              !board.pause.pausePending, !oddOneOutRevealing else { return }
        let readThrough = playtest ? playtestOddOneOutReadThrough : oddOneOutReadThrough
        let units = readThrough ? OddOneOutCopy.readThrough(board.question, guidance: sortSettings.guidance)
            : [OddOneOutCopy.prompt(board.question, guidance: sortSettings.guidance).unit()]
        oddOneOutTransientLine = nil
        startOddOneOutSequence(units, deal: board.deal, playtest: playtest, reveal: false)
    }

    /// One spoken sequence on a fresh speech generation (`speakSequence`: one engine, events tagged with the deal and
    /// the generation), with its deadline at silent length + 4 s. A reveal's deadline is keyed by its deal only.
    private func startOddOneOutSequence(_ units: [ReadThroughUnit], deal: String, playtest: Bool, reveal: Bool) {
        patternSortSpeechGeneration += 1
        let generation = patternSortSpeechGeneration
        let engine = guideVoice.speakSequence(units, deal: deal, generation: generation,
                                              voiceOn: sortSettings.audioEnabled) { [weak self] event in
            self?.oddOneOutSpeechEvent(event, playtest: playtest, reveal: reveal)
        }
        oddOneOutCursor.start(units: units, deal: deal, generation: generation, engine: engine)
        DispatchQueue.main.asyncAfter(deadline: .now() + ReadThroughTiming.deadline(units)) { [weak self] in
            guard let self else { return }
            // Astra R2: an overlong sequence stops at its own deadline first (only while it is still the speaker's
            // current one for this deal and generation), then the light and the reveal end.
            self.guideVoice.stopSequence(deal: deal, generation: generation)
            self.oddOneOutCursor.deadline(deal: deal, generation: generation)
            if reveal { self.oddOneOutRevealDeadline(deal: deal, playtest: playtest) }
        }
    }

    /// Each engine's events: a start lights its unit; an end ends the sequence (and may end the reveal); a cancel only
    /// clears the light and never reaches an end.
    private func oddOneOutSpeechEvent(_ event: SpeechSequenceEvent, playtest: Bool, reveal: Bool) {
        switch event {
        case .unitStarted(let index, let deal, let generation):
            oddOneOutCursor.unitStarted(index, deal: deal, generation: generation)
        case .finished(let deal, let generation):
            oddOneOutCursor.finished(deal: deal, generation: generation)
            if reveal { oddOneOutRevealEnded(deal: deal, generation: generation, playtest: playtest) }
        case .cancelled(let deal, let generation):
            oddOneOutCursor.cancelled(deal: deal, generation: generation)
        }
    }

    /// A tap on card `card` (design §5.7, the letter board's wiring): a new wrong card is one miss (half the fuel and the
    /// Think Pause, through `handleEvaluation` / `playtestHandle`); a known-wrong card only wiggles and names itself; the
    /// right card starts the reveal, and the stamp follows it.
    func oddOneOutTap(card: Int) {
        let playtest = oddOneOutUsesPlaytest
        guard var board = currentOddOneOutBoard, !board.isComplete, !oddOneOutMissPending,
              (playtest ? playtestReveal : childReveal).activeDeal == nil else { return }
        guard oddOneOutInputOpen else {
            if !playtest, choicesLocked { perf.roundMashTap() }
            return
        }
        let clock = Date().timeIntervalSinceReferenceDate
        let outcome = board.tap(card, at: clock)
        if playtest { playtestOddOneOutBoard = board } else { oddOneOutBoard = board }
        guard outcome != .ignored && outcome != .doubleTapIgnored else { return }
        oddOneOutLastActionAt = clock
        oddOneOutIdleSpoken = false
        let question = board.question
        let choice = "card-\(card)"
        let fields: [String: PerfValue] = ["card": .int(card), "look": .string(question.cards[card].code)]
        switch outcome {
        case .correct:
            cancelOddOneOutSpeech()
            let pending = playtest ? playtestPendingMinutes : pendingAwardMinutes
            if playtest {
                perf.playtestAnswer(choice: choice, correct: true, pendingBefore: pending, pendingAfter: pending,
                                    hintOn: board.assisted, record: (tags: [], fields: fields))
                playtestLastCorrectID = choice
                playtestLastIncorrectID = nil
            } else {
                perf.roundAnswer(choice: choice, correct: true, pendingBefore: pending, pendingAfter: pending,
                                 hintOn: board.assisted, record: (tags: [], fields: fields))
                lastCorrectChoiceID = choice
                lastIncorrectChoiceID = nil
            }
            beginOddOneOutReveal(board, playtest: playtest)
        case .miss:
            let line = OddOneOutCopy.wrong(question, card: card)
            // A first miss keeps its line up through the Think Pause, so it reads with the voice off.
            showOddOneOutLine(line, seconds: Double(WrongAnswerPolicy.thinkPauseSeconds) + 0.6)
            speakOddOneOutLine(line)
            // Astra R2: the wait is this lane's and this deal's; the callback settles its own ticket against the lane's
            // open deal first, so a discarded 試玩, a reset or a new deal leaves nothing pending and nothing applied.
            let ticket = oddOneOutPendingMiss.begin(lane: playtest ? .playtest : .child, deal: board.deal)
            let record = (tags: PatternSortFacts.oddOneOutTags(question, card: card), fields: fields)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                guard let self,
                      self.oddOneOutPendingMiss.settle(ticket, openDeal: playtest ? self.playtestChoiceDealSeed : self.choiceDealSeed)
                else { return }
                self.pendingAnswerRecord = record
                if playtest { self.playtestHandle(.incorrect, selectionLabel: choice) }
                else { self.handleEvaluation(.incorrect, selectionLabel: choice) }
                self.pendingAnswerRecord = nil
            }
        case .knownWrongRetap:
            // Never a miss again (design §5.1): the wiggle and the name line only; `handleEvaluation` is not called.
            let line = OddOneOutCopy.wrong(question, card: card)
            showOddOneOutLine(line, seconds: 2)
            speakOddOneOutLine(line)
            flashOddOneOutKnownWrong(choice, playtest: playtest)
        case .ignored, .doubleTapIgnored:
            break
        }
    }

    private func flashOddOneOutKnownWrong(_ choice: String, playtest: Bool) {
        if playtest { playtestLastIncorrectID = choice } else { lastIncorrectChoiceID = choice }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            guard let self else { return }
            if playtest, self.playtestLastIncorrectID == choice { self.playtestLastIncorrectID = nil }
            if !playtest, self.lastIncorrectChoiceID == choice { self.lastIncorrectChoiceID = nil }
        }
    }

    /// Design §5.7 steps 1–2: the board is complete, so fuel and misses are frozen; the reveal plays as one sequence on
    /// the round's deal and a fresh speech generation (`odd.correct`, then `odd.done`). Nothing is credited yet.
    private func beginOddOneOutReveal(_ board: OddOneOutBoard, playtest: Bool) {
        let generation = patternSortSpeechGeneration + 1
        if playtest {
            guard playtestReveal.begin(deal: board.deal, generation: generation) else { return }
        } else {
            guard childReveal.begin(deal: board.deal, generation: generation) else { return }
        }
        showOddOneOutLine(OddOneOutCopy.correct(board.question), seconds: 12)
        startOddOneOutSequence(OddOneOutCopy.reveal(board.question), deal: board.deal, playtest: playtest, reveal: true)
    }

    /// The reveal's sequence end (system voice `didFinish`, the last clip's end, the last beat): only for its deal and
    /// its current speech generation.
    private func oddOneOutRevealEnded(deal: String, generation: Int, playtest: Bool) {
        let outcome = playtest
            ? playtestReveal.sequenceEnded(deal: deal, generation: generation, currentGeneration: patternSortSpeechGeneration,
                                           mode: session.mode)
            : childReveal.sequenceEnded(deal: deal, generation: generation, currentGeneration: patternSortSpeechGeneration,
                                        mode: session.mode)
        oddOneOutRevealOutcome(outcome, playtest: playtest)
    }

    /// The reveal's deadline, keyed by its deal only (a stray cancel cannot orphan it).
    private func oddOneOutRevealDeadline(deal: String, playtest: Bool) {
        let outcome = playtest ? playtestReveal.deadline(deal: deal, mode: session.mode)
            : childReveal.deadline(deal: deal, mode: session.mode)
        oddOneOutRevealOutcome(outcome, playtest: playtest)
    }

    private func oddOneOutRevealOutcome(_ outcome: RoundRevealOutcome, playtest: Bool) {
        switch outcome {
        case .stamp(let deal), .finishLocally(let deal):
            finishOddOneOutRound(token: deal, playtest: playtest)
        case .held:
            VisaGamesLog.append("odd one out reveal done under parent controls — held for return")
        case .ignored:
            break
        }
    }

    /// `returnToChild`, last, in the child lock: a reveal held at parent entry stamps now, once, if its deal is still
    /// the open one (「蓋印！」, no readback). Another deal or none drops it; Return into a running visa keeps it.
    private func finishHeldOddOneOutReveal() {
        let outcome = childReveal.returnToChild(openDeal: taskRoundOpen ? choiceDealSeed : nil, mode: session.mode)
        guard case .stamp(let deal) = outcome else { return }
        VisaGamesLog.append("odd one out reveal held under parent controls — stamping on return")
        finishOddOneOutRound(token: deal, playtest: false)
    }

    /// Design §5.7 step 4, exactly once. The child's stamp needs its lane's deal, a complete board, the open round and
    /// the lock (`applyEntrySuccess`); the playtest finishes locally with no visa and unlocks this card's stars (D11).
    private func finishOddOneOutRound(token: String, playtest: Bool) {
        guard let board = playtest ? playtestOddOneOutBoard : oddOneOutBoard, board.isComplete,
              (playtest ? playtestChoiceDealSeed : choiceDealSeed) == token else { return }
        let fields = PatternSortFacts.resultFields(oddOneOut: board, guidance: sortSettings.guidance)
        if playtest {
            guard !playtestCompleted else { return }
            perf.playtestResultExtra(fields)
            perf.playtestSolved(earnedMinutes: playtestPendingMinutes, assisted: board.assisted)
            playtestCompleted = true
            playtestFuelMessage = nil
            clearPlaytestThinkPause()
            if parentPlaytestLog.playtestedOn(.oddOneOut) == nil {
                parentPlaytestLog = parentPlaytestLog.recording(.oddOneOut, on: Date())
                parentPlaytestLogStore.save(parentPlaytestLog)
            }
            VisaGamesLog.append("playtest correct — 試玩完成 local no visa kind=oddOneOut")
            return
        }
        guard taskRoundOpen, !activityJustCompleted, session.mode == .lock else { return }
        perf.roundResultExtra(fields)
        recordOddOneOutLadder(board, outcome: PatternSortFacts.outcome(misses: board.misses, assisted: board.assisted))
        guard pendingAwardMinutes > 0 else { returnToDepotOutOfFuel(); return }
        activityJustCompleted = true
        applyEntrySuccess(assisted: board.assisted)
    }

    /// The child's ladder (design §5.3): a finished round moves the step it was dealt at, under the 分類方法 it was dealt
    /// with (a 分類設定 change during the round applies from the next deal); a playtest never calls this.
    private func recordOddOneOutLadder(_ board: OddOneOutBoard, outcome: PatternSortRoundOutcome) {
        patternSortProgress.record(.oddOneOut, board.question.step, outcome: outcome, methods: board.methods, now: Date())
        PatternSortProgressStore().save(patternSortProgress)
    }

    /// The end of a Think Pause on this card, in both lanes: the board's own step for the miss that started it (the hint
    /// after the 1st miss at 多啲, the 2nd at 標準 / 少啲). A child pause that ends under parent controls still takes its
    /// step, silently; its lit hint waits for Return.
    private func oddOneOutAfterPause(playtest: Bool) {
        guard var board = playtest ? playtestOddOneOutBoard : oddOneOutBoard else { return }
        let step = board.afterPause(miss: board.misses, currentDeal: playtest ? playtestChoiceDealSeed : choiceDealSeed)
        if playtest { playtestOddOneOutBoard = board } else { oddOneOutBoard = board }
        oddOneOutLastActionAt = Date().timeIntervalSinceReferenceDate
        oddOneOutIdleSpoken = false
        let quiet = !playtest && session.mode != .lock
        switch step {
        case .hint:
            // The lane's hint flag follows the board's hint, so a later new wrong card records hint_on (astra R1).
            if playtest {
                playtestHintUsed = true
                perf.playtestHint(afterMisses: board.misses)
            } else {
                entryHintUsed = true
                perf.roundHint(afterMisses: board.misses)
            }
            guard !quiet else { return }
            let line = OddOneOutCopy.hint(board.question.target)
            showOddOneOutLine(line, seconds: 3)
            speakOddOneOutLine(line)
        case .tryAgain:
            guard !quiet else { return }
            let line = OddOneOutCopy.prompt(board.question, guidance: sortSettings.guidance)
            showOddOneOutLine(line, seconds: 3)
            speakOddOneOutLine(line)
        case .ignored:
            break
        }
    }

    /// 「試吓揀一個！」 with no light on the answer: 8 s at 多啲, 15 s at 標準, never at 少啲 (design §5.2).
    private func oddOneOutIdleCheck(now clock: Double) {
        guard let seconds = PatternSortHelp.idleNudgeSeconds(sortSettings.guidance), let board = currentOddOneOutBoard,
              !board.isComplete, !oddOneOutIdleSpoken, !oddOneOutMissPending, !board.pause.pausePending,
              !oddOneOutRevealing, oddOneOutInputOpen, clock - oddOneOutLastActionAt >= seconds else { return }
        oddOneOutIdleSpoken = true
        showOddOneOutLine(OddOneOutCopy.idle, seconds: 3)
        speakOddOneOutLine(OddOneOutCopy.idle)
    }

    // MARK: 分類設定 (parent mode only; applies at once)

    /// A 分類方法 switch: on → off unless it is the last of 顏色・大細・形狀 (the panel then says so).
    func toggleSortMethod(_ method: PatternSortMethod) {
        guard session.mode == .parent else { return }
        switch sortSettings.toggling(method) {
        case .updated(let next):
            sortSettingsNotice = nil
            saveSortSettings(next)
        case .refusedLastPerceptual:
            sortSettingsNotice = "\(PatternSortParentCopy.lastPerceptual) / \(PatternSortParentCopy.lastPerceptualEnglish)"
        }
    }

    func setSortGuidance(_ level: TapCountGuidanceLevel) {
        guard session.mode == .parent else { return }
        var next = sortSettings
        next.guidance = level
        saveSortSettings(next)
    }

    func setSortAudio(_ on: Bool) {
        guard session.mode == .parent else { return }
        var next = sortSettings
        next.audioEnabled = on
        saveSortSettings(next)
    }

    /// Stores, reads back (normalised), and records each changed field as `config_change` `sort_*` for the weekly ⚙.
    /// The help level's hint threshold applies from the next deal.
    private func saveSortSettings(_ next: SortSettings) {
        let before = sortSettings
        let store = SortSettingsStore()
        store.save(next)
        sortSettings = store.load()
        VisaGamesLog.append("sort settings saved — 分類設定 methods=\(sortSettings.methodsCode) guide=\(sortSettings.guidance.rawValue) audio=\(sortSettings.audioEnabled)")
        for change in PatternSortSettingChange.changes(from: before, to: sortSettings) {
            perf.sortSettingChanged(what: change.what, value: change.value)
        }
    }
}
