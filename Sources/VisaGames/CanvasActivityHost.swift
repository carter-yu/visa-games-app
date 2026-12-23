import SwiftUI
import VisaCore

/// Routes all 11 activity kinds into the board-2 shell with text-free choice cards
/// (連一連 uses its own drag boards, `LineMatchBoardView` and `LineMatchGuidedBoardView`).
struct CanvasActivityHost: View {
    @ObservedObject var model: AppModel

    /// Parent playtest reuses this board but never the `.lock` selectors.
    private var usingPlaytest: Bool { model.isParentPlaytest }

    private var shownKind: ActivityKind? {
        usingPlaytest ? model.playtestKind : model.activeActivityKind
    }
    private var hintUsed: Bool { usingPlaytest ? model.playtestHintUsed : model.entryHintUsed }
    private var lastCorrectID: String? { usingPlaytest ? model.playtestLastCorrectID : model.lastCorrectChoiceID }
    private var lastIncorrectID: String? { usingPlaytest ? model.playtestLastIncorrectID : model.lastIncorrectChoiceID }
    private var justCompleted: Bool { usingPlaytest ? model.playtestCompleted : model.activityJustCompleted }
    private var pendingMinutes: Int { usingPlaytest ? model.playtestPendingMinutes : model.pendingAwardMinutes }
    private var startingMinutes: Int { usingPlaytest ? model.playtestStartingMinutes : model.roundStartingMinutes }
    private var thinkRemaining: Int { usingPlaytest ? model.playtestThinkRemaining : model.thinkPauseRemainingSeconds }
    private var fuelFeedback: String? { usingPlaytest ? model.playtestFuelMessage : model.fuelFeedbackMessage }
    private var choicesAreLocked: Bool { usingPlaytest ? model.playtestChoicesLocked : model.choicesLocked }
    private var sequenceTaps: [String] { usingPlaytest ? model.playtestSequenceTaps : model.sequenceTappedAssetIDs }
    /// Stored on the model for this deal. The slot order is a pure function of the seed.
    private var choiceDealSeed: String {
        usingPlaytest ? model.playtestChoiceDealSeed : model.choiceDealSeed
    }
    /// Generated questions: the playtest has its own copies (never the child round's).
    private var findSameQuestion: FindSameQuestion {
        usingPlaytest ? model.currentPlaytestFindSameQuestion : model.currentFindSameQuestion
    }
    private var countQuestion: CountQuestion {
        usingPlaytest ? model.currentPlaytestCountQuestion : model.currentCountQuestion
    }
    private var sequenceHint: String? {
        usingPlaytest ? model.playtestSequenceHintAssetID : model.sequenceHintAssetID
    }

    private func speakPrompt() {
        if usingPlaytest { model.speakPlaytestPrompt() } else { model.speakEntryPrompt() }
    }
    private func selectTwoPicture(_ id: String) {
        if usingPlaytest { model.playtestSelectEntry(id: id) } else { model.selectEntryOption(id: id) }
    }
    private func selectFindSame(_ id: String) {
        if usingPlaytest { model.playtestSelectFindSame(id: id) } else { model.selectFindSameOption(id: id) }
    }
    private func selectCount(_ count: Int) {
        if usingPlaytest { model.playtestSelectCount(count) } else { model.selectCountChoice(count) }
    }
    private func selectSequence(_ id: String) {
        if usingPlaytest { model.playtestSelectSequence(id: id) } else { model.selectSequenceAsset(id: id) }
    }
    private func selectHalf(_ id: String) {
        if usingPlaytest { model.playtestSelectHalfMatch(id: id) } else { model.selectHalfMatchOption(id: id) }
    }
    private func selectShape(_ id: String) {
        if usingPlaytest { model.playtestSelectShapeCousin(id: id) } else { model.selectShapeCousinOption(id: id) }
    }
    private func selectCapacity(_ id: String) {
        if usingPlaytest { model.playtestSelectCapacity(id: id) } else { model.selectCapacityOption(id: id) }
    }
    private func selectMoreFewer(_ side: ParkingLotSide) {
        if usingPlaytest { model.playtestSelectMoreFewer(side) } else { model.selectMoreFewerSide(side) }
    }
    private func selectShadow(_ id: String) {
        if usingPlaytest { model.playtestSelectShadow(id: id) } else { model.selectShadowMatchOption(id: id) }
    }
    private func selectBay(_ id: String) {
        if usingPlaytest { model.playtestSelectEmptyBay(id: id) } else { model.selectEmptyBay(id: id) }
    }

    var body: some View {
        Group {
            switch shownKind {
            case .twoPictureChoose:
                twoPicture
            case .findTheSame:
                findSame
            case .countVehicles:
                countVehicles
            case .sequenceShortToLong:
                sequence
            case .halfMatch:
                halfMatch
            case .shapeCousin:
                shapeCousin
            case .capacityCompare:
                capacity
            case .moreFewer:
                moreFewer
            case .shadowMatch:
                shadowMatch
            case .emptyBay:
                emptyBay
            case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:
                lineMatch
            case .traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree:
                shapeTrace
            case .tapCountAll, .tapCountTrace, .tapCountPick, .tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish:
                tapCount
            case .tapLetterAll, .tapLetterWrite:
                tapLetter
            case .tapHanziAll, .tapHanziWrite:
                tapHanzi
            case .oddOneOut:
                oddOneOut
            // patterns-sorting: no board yet (P2, P5, P4); never dealt, never playtested (not playable).
            case .patternNext, .patternMake, .sortGarages:
                EmptyView()
            case .traceOrientedLines:
                orientedLines
            case .catBalanceCats, .catBalanceNumber, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
                 .catBalanceAddEnglish:
                catBalance
            case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery:
                gardenMaze
            case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge:
                stickerPuzzle
            case .none:
                EmptyView()
            }
        }
    }

    // MARK: - Kind screens

    private var twoPicture: some View {
        let q = model.currentTwoPictureQuestion
        let options = q.presentedOptions(seed: choiceDealSeed)
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: q.correctOptionID, choiceCount: options.count) {
            StimulusPanel {
                CanvasText("邊架？", size: 36, weight: 900)
            }
        } choices: {
            choiceRow(ids: options.map(\.id), hintID: q.correctOptionID) { id in
                if let opt = q.options.first(where: { $0.id == id }) {
                    ActivityAssetView(assetID: opt.assetID, mood: .happy)
                        .accessibilityLabel("\(opt.labelTraditionalChinese), \(opt.labelEnglish)")
                }
            } onSelect: { selectTwoPicture($0) }
        }
    }

    private var findSame: some View {
        let q = findSameQuestion
        let options = q.presentedOptions(seed: choiceDealSeed)
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: q.correctOptionID, choiceCount: options.count) {
            StimulusPanel {
                ActivityAssetView(assetID: q.targetAssetID, mood: .calm)
            }
        } choices: {
            choiceRow(ids: options.map(\.id), hintID: q.correctOptionID) { id in
                if let opt = q.options.first(where: { $0.id == id }) {
                    ActivityAssetView(assetID: opt.assetID, mood: .happy)
                        .accessibilityLabel("\(opt.labelTraditionalChinese), \(opt.labelEnglish)")
                }
            } onSelect: { selectFindSame($0) }
        }
    }

    private var countVehicles: some View {
        let q = countQuestion
        let counts = q.presentedChoiceCounts(seed: choiceDealSeed)
        let hintID = "count-\(q.correctCount)"
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: hintID, choiceCount: counts.count,
                     stimulusSize: q.variant == nil ? ActivityBoardLayout.standardStimulus
                                                    : ActivityBoardLayout.countStimulus) {
            StimulusPanel {
                CountStimulusView(question: q)
            }
        } choices: {
            // Discrete numeral buttons, not a 1–5 number line, so the slots shuffle.
            choiceRow(ids: counts.map { "count-\($0)" }, hintID: hintID) { id in
                let n = Int(id.replacingOccurrences(of: "count-", with: "")) ?? 0
                CanvasText("\(n)", size: 64, weight: 900)
                    .accessibilityLabel("\(n)")
            } onSelect: { id in
                if let n = Int(id.replacingOccurrences(of: "count-", with: "")) {
                    selectCount(n)
                }
            }
        }
    }

    private var sequence: some View {
        let q = model.currentSequenceQuestion
        let nextID = sequenceHint
        // Dealt once from the round seed. Wrong taps clear progress but not this order.
        // Every vehicle stays on its slot (tapped ones dim) so the next correct picture
        // is never hidden, and the row is not already short→long.
        let display = q.presentedAssetIDs(seed: choiceDealSeed)
        let cardWidth = display.count > DesignTokens.maxChoices ? 240.0 : DesignTokens.choiceCardWidth
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: nextID ?? "", choiceCount: display.count) {
            StimulusPanel {
                if sequenceTaps.isEmpty {
                    HStack(alignment: .bottom, spacing: 16) {
                        ForEach([28, 48, 72], id: \.self) { height in
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color(hex: DesignTokens.Palette.metro))
                                .frame(width: 34, height: CGFloat(height))
                        }
                    }
                    .accessibilityLabel("短到長 / Short to long")
                } else {
                    HStack(spacing: 10) {
                        ForEach(sequenceTaps, id: \.self) { assetID in
                            ActivityAssetView(assetID: assetID, mood: .happy)
                        }
                    }
                }
            }
        } choices: {
            choiceRow(ids: display, hintID: nextID ?? "", cardWidth: cardWidth) { assetID in
                ActivityAssetView(assetID: assetID, mood: .happy)
                    .opacity(sequenceTaps.contains(assetID) ? 0.35 : 1)
                    .accessibilityLabel(assetID)
            } onSelect: { selectSequence($0) }
        }
    }

    private var halfMatch: some View {
        let q = model.currentHalfMatchQuestion
        let options = q.presentedOptions(seed: choiceDealSeed)
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: q.correctOptionID, choiceCount: options.count) {
            StimulusPanel {
                HalfVehicleClip(assetID: q.targetAssetID, side: .left, mood: .calm)
            }
        } choices: {
            choiceRow(ids: options.map(\.id), hintID: q.correctOptionID) { id in
                if let opt = q.options.first(where: { $0.id == id }) {
                    HalfVehicleClip(assetID: opt.assetID, side: .right, mood: .happy)
                        .accessibilityLabel("\(opt.labelTraditionalChinese), \(opt.labelEnglish)")
                }
            } onSelect: { selectHalf($0) }
        }
    }

    private var shapeCousin: some View {
        let q = model.currentShapeCousinQuestion
        let options = q.presentedOptions(seed: choiceDealSeed)
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: q.correctOptionID, choiceCount: options.count) {
            StimulusPanel {
                ActivityAssetView(assetID: q.targetAssetID, mood: .calm)
            }
        } choices: {
            choiceRow(ids: options.map(\.id), hintID: q.correctOptionID) { id in
                if let opt = q.options.first(where: { $0.id == id }) {
                    ActivityAssetView(assetID: opt.assetID, mood: .happy)
                        .accessibilityLabel("\(opt.labelTraditionalChinese), \(opt.labelEnglish)")
                }
            } onSelect: { selectShape($0) }
        }
    }

    private var capacity: some View {
        let q = model.currentCapacityCompareQuestion
        let options = q.presentedOptions(seed: choiceDealSeed)
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: q.correctOptionID, choiceCount: options.count) {
            StimulusPanel {
                HStack(spacing: 20) {
                    ForEach(options, id: \.id) { opt in
                        ActivityAssetView(assetID: opt.assetID, mood: .calm)
                    }
                }
            }
        } choices: {
            choiceRow(ids: options.map(\.id), hintID: q.correctOptionID) { id in
                if let opt = q.options.first(where: { $0.id == id }) {
                    ActivityAssetView(assetID: opt.assetID, mood: .happy)
                        .accessibilityLabel("\(opt.labelTraditionalChinese), \(opt.labelEnglish)")
                }
            } onSelect: { selectCapacity($0) }
        }
    }

    private var moreFewer: some View {
        let q = model.currentMoreFewerQuestion
        let hintID = q.correctSide == .left ? "lot-left" : "lot-right"
        let ids = q.presentedSides(seed: choiceDealSeed).map { $0 == .left ? "lot-left" : "lot-right" }
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: hintID, choiceCount: ids.count) {
            StimulusPanel {
                CanvasText("🅿️", size: 48, weight: 800)
            }
        } choices: {
            choiceRow(ids: ids, hintID: hintID) { id in
                let assets = id == "lot-left" ? q.leftLotAssetIDs : q.rightLotAssetIDs
                HStack(spacing: 4) {
                    ForEach(Array(assets.enumerated()), id: \.offset) { _, assetID in
                        ActivityAssetView(assetID: assetID, mood: .happy)
                    }
                }
                .accessibilityLabel("停車場 / Parking lot")
            } onSelect: { id in
                selectMoreFewer(id == "lot-left" ? .left : .right)
            }
        }
    }

    private var shadowMatch: some View {
        let q = model.currentShadowMatchQuestion
        let options = q.presentedOptions(seed: choiceDealSeed)
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: q.correctOptionID, choiceCount: options.count) {
            StimulusPanel {
                ActivityAssetView(assetID: q.targetAssetID, mood: .calm, asShadow: true)
            }
        } choices: {
            choiceRow(ids: options.map(\.id), hintID: q.correctOptionID) { id in
                if let opt = q.options.first(where: { $0.id == id }) {
                    ActivityAssetView(assetID: opt.assetID, mood: .happy)
                        .accessibilityLabel("\(opt.labelTraditionalChinese), \(opt.labelEnglish)")
                }
            } onSelect: { selectShadow($0) }
        }
    }

    private var emptyBay: some View {
        let q = model.currentEmptyBayQuestion
        let bays = q.presentedBays(seed: choiceDealSeed)
        return board(promptZH: q.promptTraditionalChinese, promptEN: q.promptEnglish,
                     hintID: q.correctBayID, choiceCount: bays.count) {
            StimulusPanel {
                HStack(spacing: 12) {
                    ForEach(bays, id: \.id) { bay in
                        ZStack {
                            RoundedRectangle(cornerRadius: 16).stroke(Color.ink, lineWidth: 3)
                            if let asset = bay.vehicleAssetID {
                                ActivityAssetView(assetID: asset, mood: .calm)
                                    .padding(6)
                            }
                        }
                        .frame(width: 90, height: 90)
                    }
                }
            }
        } choices: {
            choiceRow(ids: bays.map(\.id), hintID: q.correctBayID) { id in
                if let bay = q.bays.first(where: { $0.id == id }) {
                    ZStack {
                        if let asset = bay.vehicleAssetID {
                            ActivityAssetView(assetID: asset, mood: .happy)
                        } else {
                            CanvasText("空", size: 40, weight: 900)
                        }
                    }
                    .accessibilityLabel(bay.vehicleAssetID == nil ? "空車位 / Empty bay" : "有車 / Occupied")
                }
            } onSelect: { selectBay($0) }
        }
    }

    /// v0.23.0 / v0.24.1 連一連 family: free drag (自己配) or guided roads (沿路送 / 沿路過橋).
    /// round and the parent playtest each have their own board on the model.
    /// Guided kinds show `LineMatchGuidedBoard`; free match shows the drag board.
    @ViewBuilder
    private var lineMatch: some View {
        if let guided = model.currentLineMatchGuidedBoard {
            LineMatchGuidedBoardView(
                board: guided,
                ticketStars: usingPlaytest ? model.playtestLevel.rawValue : (model.selectedStars ?? 1),
                pendingMinutes: pendingMinutes,
                locked: justCompleted || guided.isComplete,
                notice: model.lineMatchNotice,
                now: model.now.timeIntervalSinceReferenceDate,
                onSpeak: { speakPrompt() },
                onCommit: { next in model.lineMatchGuidedCommit(next) },
                onWrongStart: { model.lineMatchGuidedWrongStart() },
                onHint: { row in model.lineMatchGuidedHintShown(row: row) }
            )
        } else {
            freeLineMatch
        }
    }

    /// 畫線畫形 (v0.25.0): its own pen board, `ShapeTraceBoardView`.
    @ViewBuilder
    private var shapeTrace: some View {
        if let board = model.currentShapeTraceBoard {
            ShapeTraceBoardView(
                board: board,
                settings: model.shapeTraceSettings,
                ticketStars: usingPlaytest ? 1 : (model.selectedStars ?? 1),
                pendingMinutes: pendingMinutes,
                locked: justCompleted || board.isComplete,
                notice: model.shapeTraceNotice,
                now: model.now.timeIntervalSinceReferenceDate,
                onSpeak: { speakPrompt() },
                onCommit: { next in model.shapeTraceCommit(next) },
                onWrongStart: { model.shapeTraceWrongStart() },
                onReverse: { model.shapeTraceReverse() },
                onHint: { key in model.shapeTraceHintShown(key: key) }
            )
        }
    }

    /// 畫直線・四方 (0.42.0): its own pen board, `OrientedLineBoardView`; 畫直線 · 熱身 keeps `ShapeTraceBoardView`.
    @ViewBuilder
    private var orientedLines: some View {
        if let board = model.currentOrientedLineBoard {
            OrientedLineBoardView(
                board: board,
                guide: model.currentOrientedLineGuide,
                ticketStars: usingPlaytest ? 1 : (model.selectedStars ?? 1),
                pendingMinutes: pendingMinutes,
                locked: justCompleted || board.isComplete,
                caption: model.orientedLineCaption,
                now: model.now.timeIntervalSinceReferenceDate,
                onSpeak: { speakPrompt() },
                onDemoAgain: { model.orientedLineDemoAgain() },
                onCommit: { next in model.orientedLineCommit(next) },
                onDemoTouch: { model.orientedLineDemoTouch() },
                onHelp: { help, board in model.orientedLineHelpShown(help, on: board) }
            )
        }
    }

    /// 貓貓天平 (0.43.0): its own board, `CatBalanceBoardView`. The model keeps both lanes' boards and their clock; the
    /// view draws the lane's board and sends taps, drags and 確認. No hint button; a wrong 確認 (0.43.1) brings the
    /// lane's Think Pause.
    @ViewBuilder
    private var catBalance: some View {
        if let board = model.currentCatBalanceBoard {
            CatBalanceBoardView(
                board: board,
                settings: model.catBalanceSettings,
                ticketStars: usingPlaytest ? 1 : (model.selectedStars ?? 1),
                pendingMinutes: pendingMinutes,
                thinkPauseRemaining: thinkRemaining,
                fuelBefore: model.catBalanceFuelBefore,
                locked: justCompleted || board.isComplete || !model.catBalanceInputOpen,
                onSpeak: { speakPrompt() },
                onTap: { model.catBalanceTap(at: $0) },
                onBeginDrag: { model.catBalanceBeginDrag(at: $0) },
                onEndDrag: { model.catBalanceEndDrag(at: $0) },
                onCancelDrag: { model.catBalanceCancelDrag() },
                onConfirm: { model.catBalanceConfirm() }
            )
        }
    }

    /// 椰子糖車車迷宮 (ADR 0027): the three cards' one board, `GardenMazeBoardView`. The view drives the lane's board
    /// on a local copy and hands it over; the model says the lines and finishes the round. No hint button, no Think Pause
    /// (practice only).
    @ViewBuilder
    private var gardenMaze: some View {
        if let board = model.currentGardenMazeBoard {
            GardenMazeBoardView(
                board: board,
                ticketStars: usingPlaytest ? 1 : (model.selectedStars ?? 1),
                pendingMinutes: pendingMinutes,
                roundStart: model.gardenMazeRoundStart,
                locked: justCompleted || board.isComplete || !model.gardenMazeInputOpen,
                now: model.now.timeIntervalSinceReferenceDate,
                onSpeak: { speakPrompt() },
                onCommit: { model.gardenMazeCommit($0) },
                onWait: { model.gardenMazeWaitHint(on: $0) }
            )
        }
    }

    /// 椰子糖貼紙拼圖: the three cards' one board, `StickerPuzzleBoardView`. The view runs drags, drops and peeks on a
    /// local copy and hands the board over; the model says the lines and finishes the round. Drag only; no hint button,
    /// no Think Pause (practice only).
    @ViewBuilder
    private var stickerPuzzle: some View {
        if let board = model.currentStickerPuzzleBoard {
            StickerPuzzleBoardView(
                board: board,
                ticketStars: usingPlaytest ? 1 : (model.selectedStars ?? 1),
                pendingMinutes: pendingMinutes,
                roundStart: model.stickerPuzzleRoundStart,
                locked: justCompleted || board.isComplete || !model.stickerPuzzleInputOpen,
                now: model.now.timeIntervalSinceReferenceDate,
                onSpeak: { speakPrompt() },
                onCommit: { model.stickerPuzzleCommit($0) }
            )
        }
    }

    /// 一架一架數 (v0.28.0): tap & count, then (★★ / ★★★) trace the numeral. `TapCountBoardView`.
    @ViewBuilder
    private var tapCount: some View {
        if let board = model.currentTapCountBoard {
            TapCountBoardView(
                board: board,
                settings: model.tapCountSettings,
                ticketStars: usingPlaytest ? model.playtestLevel.rawValue : (model.selectedStars ?? 1),
                pendingMinutes: pendingMinutes,
                thinkPauseRemaining: thinkRemaining,
                fuelBefore: model.tapCountFuelBefore,
                locked: justCompleted || board.isComplete || thinkRemaining > 0 || !model.tapCountInputOpen,
                notice: model.tapCountNotice,
                now: model.now.timeIntervalSinceReferenceDate,
                onSpeak: { speakPrompt() },
                onTap: { bay in model.tapCountTap(bay: bay) },
                onSubmit: { model.tapCountSubmit() },
                onErase: { model.tapCountErase() },
                onTraceCommit: { next in model.tapCountTraceCommit(next) },
                onTraceWrongStart: { model.tapCountTraceWrongStart() },
                onTraceReverse: { model.tapCountTraceReverse() },
                onTraceHint: { key in model.tapCountTraceHintShown(key: key) },
                // v0.30.0 guidance: the demo never locks input (a touch ends it), so it is not in `locked`.
                guideBubble: model.tapCountGuideBubble,
                onGuideSkip: { model.tapCountGuideSkipDemo() },
                onGuideHelp: { key, kind in model.tapCountGuideHelp(key: key, kind: kind) },
                onGuideCue: { index in model.tapCountGuideCue(index: index) },
                onStrokeRevealTap: { model.tapCountStrokeRevealTap() }
            )
        }
    }

    @ViewBuilder
    private var tapLetter: some View {
        if let board = model.currentTapLetterBoard {
            if shownKind == .tapLetterWrite, let round = model.tapLetterWriteRound,
               round.phase == .writing || round.phase == .done {
                TapLetterWriteBoardView(round: round, guide: model.tapLetterWriteGuide,
                    demoStartedAt: model.tapLetterWriteDemoStartedAt,
                    guideRun: model.tapLetterGuideRun,
                    now: model.now.timeIntervalSinceReferenceDate,
                    bubble: model.tapLetterBubble,
                    onDown: { model.tapLetterWritePenDown($0) },
                    onMove: { model.tapLetterWritePenMove($0) },
                    onUp: { model.tapLetterWritePenUp() },
                    onReprompt: { model.speakTapLetterPrompt() })
            } else {
            TapLetterBoardView(board: board, isWrite: shownKind == .tapLetterWrite,
                               pendingMinutes: pendingMinutes,
                               fuelBefore: model.tapLetterFuelBefore,
                               thinkPauseRemaining: thinkRemaining,
                               bubble: model.tapLetterBubble,
                               celebrating: model.tapLetterCelebrating,
                               strokeReveal: model.tapLetterStrokeReveal,
                               plaqueNudge: model.tapLetterPlaqueNudge,
                               onTap: { model.tapLetterTap(card: $0) },
                               onReprompt: { model.speakTapLetterPrompt() })
            }
        }
    }

    /// 中文字 · 翻字卡 (Hanzi H2): the 2 × 5 find board. 搵完寫 shows the same find phase, then (H3) its write round on
    /// the saved 寫字格 (田字格 / 米字格, H4.1) once both are found and the stroke reveal is done.
    @ViewBuilder
    private var tapHanzi: some View {
        if let board = model.currentTapHanziBoard, let pack = model.tapHanziPack, let copy = model.tapHanziCopy {
            if shownKind == .tapHanziWrite, let round = model.currentTapHanziWriteRound, let writeCopy = model.tapHanziWriteCopy,
               round.phase == .writing || round.phase == .done {
                TapHanziWriteBoardView(round: round, pack: pack, copy: writeCopy, audioOn: model.tapHanziAudioOn,
                                       grid: model.tapHanziSettings.grid,
                                       now: model.now.timeIntervalSinceReferenceDate, bubble: model.tapHanziWriteBubble,
                                       onDown: { model.tapHanziWritePenDown($0) },
                                       onMove: { model.tapHanziWritePenMove($0) },
                                       onUp: { model.tapHanziWritePenUp() },
                                       onReprompt: { model.speakTapHanziPrompt() },
                                       jyutping: model.tapHanziJyutping)
            } else {
            TapHanziBoardView(board: board, pack: pack, copy: copy, isWrite: shownKind == .tapHanziWrite,
                              audioOn: model.tapHanziAudioOn,
                              pendingMinutes: pendingMinutes,
                              fuelBefore: model.tapHanziFuelBefore,
                              thinkPauseRemaining: thinkRemaining,
                              bubble: model.tapHanziBubble,
                              celebrating: model.tapHanziCelebrating,
                              strokeReveal: model.tapHanziStrokeReveal,
                              plaqueNudge: model.tapHanziPlaqueNudge,
                              onTap: { model.tapHanziTap(card: $0) },
                              onReprompt: { model.speakTapHanziPrompt() },
                              jyutping: model.tapHanziJyutping)
            }
        }
    }

    /// 分類 · 邊個唔同類 (patterns-sorting P1): 3 cards at ★, 4 at ★★ / ★★★, centred (design §5.6); the emblem or the
    /// category sign above (lit by the read-through); the lane's own board, hint and reveal.
    @ViewBuilder
    private var oddOneOut: some View {
        if let round = model.currentOddOneOutBoard {
            let q = round.question
            let count = q.cards.count
            board(promptZH: model.oddOneOutBubble.zh, promptEN: model.oddOneOutBubble.en,
                  hintID: round.hintCard.map { "card-\($0)" } ?? "", choiceCount: count,
                  hintOverride: round.hintOn, lockedOverride: choicesAreLocked || model.oddOneOutRevealing,
                  choicesX: PatternSortLayout.rowX(count)) {
                StimulusPanel {
                    OddOneOutStimulusView(question: q, lit: model.oddOneOutCursor.light == OddOneOutCopy.panelLight)
                }
            } choices: {
                choiceRow(ids: q.slots, hintID: round.hintCard.map { "card-\($0)" } ?? "",
                          cardWidth: PatternSortLayout.cardWidth(count), hintOverride: round.hintOn,
                          lockedOverride: choicesAreLocked || model.oddOneOutRevealing, canvasGap: true) { id in
                    if let index = q.slots.firstIndex(of: id) {
                        PatternSortLookView(look: q.cards[index])
                    }
                } onSelect: { id in
                    if let index = q.slots.firstIndex(of: id) { model.oddOneOutTap(card: index) }
                }
            }
        }
    }

    private var freeLineMatch: some View {
        LineMatchBoardView(
            board: model.currentLineMatchBoard,
            ticketStars: usingPlaytest ? model.playtestLevel.rawValue : (model.selectedStars ?? 1),
            pendingMinutes: pendingMinutes,
            startingMinutes: startingMinutes,
            thinkPauseRemaining: thinkRemaining,
            fuelFeedback: fuelFeedback,
            locked: choicesAreLocked,
            hintOn: hintUsed,
            notice: model.lineMatchNotice,
            now: model.now.timeIntervalSinceReferenceDate,
            onSpeak: { speakPrompt() },
            onBeginDrag: { x, y in model.lineMatchBeginDrag(x: x, y: y) },
            onEndDrag: { x, y in model.lineMatchEndDrag(x: x, y: y) },
            onCancelDrag: { model.lineMatchCancelDrag() },
            onErase: { model.lineMatchErase() },
            onSubmit: { model.lineMatchSubmit() }
        )
    }

    // MARK: - Shared builders

    private func board<S: View, C: View>(
        promptZH: String,
        promptEN: String,
        hintID: String,
        choiceCount: Int,
        stimulusSize: CGSize = ActivityBoardLayout.standardStimulus,
        hintOverride: Bool? = nil,
        lockedOverride: Bool? = nil,
        choicesX: CGFloat = 110,
        @ViewBuilder stimulus: @escaping () -> S,
        @ViewBuilder choices: @escaping () -> C
    ) -> some View {
        let prompt = SpokenPrompt(key: "activity.\(shownKind?.rawValue ?? "x")",
                                  traditionalChinese: promptZH, english: promptEN)
        let hintToward: CGFloat = ((hintOverride ?? hintUsed) && !hintID.isEmpty) ? 36 : 0
        return ActivityBoardView(
            prompt: prompt,
            coneTotal: 1,
            coneCompleted: justCompleted ? 1 : 0,
            stampyOffsetTowardHint: hintToward,
            pendingMinutes: pendingMinutes,
            startingMinutes: startingMinutes,
            thinkPauseRemaining: thinkRemaining,
            fuelFeedback: fuelFeedback,
            choicesLocked: lockedOverride ?? choicesAreLocked,
            onSpeak: speakPrompt,
            stimulusSize: stimulusSize,
            choicesX: choicesX,
            stimulus: stimulus,
            choices: choices
        )
    }

    @ViewBuilder
    private func choiceRow<Content: View>(
        ids: [String],
        hintID: String,
        cardWidth: Double = DesignTokens.choiceCardWidth,
        hintOverride: Bool? = nil,
        lockedOverride: Bool? = nil,
        canvasGap: Bool = false,
        @ViewBuilder content: @escaping (String) -> Content,
        onSelect: @escaping (String) -> Void
    ) -> some View {
        let hintOn = hintOverride ?? hintUsed
        let cards = ForEach(ids, id: \.self) { id in
            let feedback: ChoiceFeedback = {
                if lastCorrectID == id { return .correct }
                if lastIncorrectID == id { return .incorrect }
                if hintOn && id == hintID { return .hint }
                return .idle
            }()
            ChoiceCardChrome(
                feedback: feedback,
                isHintTarget: hintOn && id == hintID,
                isInteractionEnabled: !(lockedOverride ?? choicesAreLocked),
                cardWidth: cardWidth,
                action: { onSelect(id) }
            ) {
                content(id)
            }
        }
        if canvasGap {
            CanvasGapRow { cards }
        } else {
            HStack(spacing: 24) { cards }
        }
    }
}

/// patterns-sorting (astra R2): a choice row whose gap is in canvas units. It reads `canvasMetrics` inside the stage,
/// so the gap scales like the cards and the row's left edge (`PatternSortLayout.rowGapPoints`) and the row stays
/// centred at 640 u at every stage scale. Older boards keep their 24-point `HStack`.
private struct CanvasGapRow<Content: View>: View {
    @Environment(\.canvasMetrics) private var metrics
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: CGFloat(PatternSortLayout.rowGapPoints(scale: Double(metrics.scale)))) { content() }
    }
}
