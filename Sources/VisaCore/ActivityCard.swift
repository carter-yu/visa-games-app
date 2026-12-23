import Foundation

/// A kind's parent-catalogue presentation: the seven constant values `Activity.swift` used to keep in seven separate
/// switches (A1, VGA-3). Values only — no seed, state or dealt question. The six parent-card getters and
/// `ActivityCatalog.hintTraditionalChinese(for:)` forward here; `ActivityCardTests` holds every value to the frozen
/// 32 × 7 legacy oracle.
public struct ActivityCard: Sendable, Equatable {
    /// Parent catalog card title (HK Traditional). Not the child prompt.
    public let title: String
    /// Short English subtitle on the parent card (not the spoken prompt).
    public let english: String
    /// Corner pill on the art well.
    public let shortLabel: String
    /// Help tip — the child prompt in HK Traditional, not the card title.
    public let helpTraditionalChinese: String
    public let helpEnglish: String
    /// Static hero asset ids for the parent card (not a live round), in order; repeats are deliberate.
    public let heroAssetIDs: [String]
    /// The hint line (bilingual; English only on the English tap-count cards). Not parent-only: the child's hint and the
    /// generators' fallback read it too.
    public let hint: String
}

extension ActivityKind {
    /// This kind's record: one arm per kind, no `default`, so a new kind does not compile without its seven values.
    public var card: ActivityCard {
        switch self {
        case .twoPictureChoose:
            return ActivityCard(
                title: "邊架消防車", english: "Which fire truck", shortLabel: "兩圖",
                helpTraditionalChinese: "邊架係消防車呀？", helpEnglish: "Which one is the fire truck?",
                heroAssetIDs: ["silhouette.fireEngine", "silhouette.hkTaxi"],
                hint: "提示：消防車有長梯。 / Hint: the fire truck has a long ladder.")
        case .findTheSame:
            return ActivityCard(
                title: "搵同一個", english: "Find the same", shortLabel: "搵相同",
                helpTraditionalChinese: "搵同一個！邊架同上面一樣？", helpEnglish: "Which one matches the one above?",
                heroAssetIDs: ["silhouette.hkTaxi"],
                hint: "提示：搵紅色的士。 / Hint: look for the red taxi.")
        case .countVehicles:
            return ActivityCard(
                title: "數車仔", english: "Count the vehicles", shortLabel: "數數",
                helpTraditionalChinese: "數一數有幾多架車呀？", helpEnglish: "How many vehicles?",
                heroAssetIDs: ["silhouette.fireEngine", "silhouette.fireEngine", "silhouette.fireEngine"],
                hint: "提示：一架一架數消防車。 / Hint: count one fire truck at a time.")
        case .sequenceShortToLong:
            return ActivityCard(
                title: "短到長車隊", english: "Short-to-long convoy", shortLabel: "車隊",
                helpTraditionalChinese: "由短到長排車隊。", helpEnglish: "Line the convoy up from short to long.",
                heroAssetIDs: ["silhouette.hkTaxi", "silhouette.fireEngine", "silhouette.crane", "silhouette.metroTrain"],
                hint: "提示：最短嗰架的士先。 / Hint: tap the shortest taxi first.")
        case .halfMatch:
            return ActivityCard(
                title: "搵另一半", english: "Find the other half", shortLabel: "另一半",
                helpTraditionalChinese: "搵另一半！", helpEnglish: "Find the other half!",
                heroAssetIDs: ["silhouette.fireEngine"],
                hint: "提示：睇梯同車頭顏色。 / Hint: match the ladder and cab color.")
        case .shapeCousin:
            return ActivityCard(
                title: "圓圓嘅", english: "Round like the sun", shortLabel: "圓形",
                helpTraditionalChinese: "太陽圓圓嘅，邊樣都係圓圓嘅？", helpEnglish: "The sun is round — which one is also round?",
                heroAssetIDs: ["prop.sun", "silhouette.tanker"],
                hint: "提示：油罐車個罐好圓。 / Hint: the tanker tank is round.")
        case .capacityCompare:
            return ActivityCard(
                title: "邊架載多啲人", english: "Who carries more", shortLabel: "載人",
                helpTraditionalChinese: "巴士同的士，邊架載多啲人？", helpEnglish: "Bus or taxi — which carries more people?",
                heroAssetIDs: ["silhouette.articulatedBus", "silhouette.hkTaxi"],
                hint: "提示：巴士好長，載好多人。 / Hint: the long bus carries many people.")
        case .moreFewer:
            return ActivityCard(
                title: "邊邊車多啲", english: "Which lot has more", shortLabel: "多定少",
                helpTraditionalChinese: "邊邊停車場嘅車多啲？", helpEnglish: "Which parking lot has more vehicles?",
                heroAssetIDs: ["silhouette.hkTaxi", "silhouette.nyTaxi", "silhouette.fireEngine", "silhouette.articulatedBus"],
                hint: "提示：數一數兩邊有幾架。 / Hint: count the vehicles on each side.")
        case .shadowMatch:
            return ActivityCard(
                title: "邊個影子", english: "Match the shadow", shortLabel: "影子",
                helpTraditionalChinese: "邊架啱呢個影子？", helpEnglish: "Which vehicle matches this shadow?",
                heroAssetIDs: ["silhouette.metroTrain"],
                hint: "提示：影子好長，似地鐵。 / Hint: the long shadow looks like the metro.")
        case .emptyBay:
            return ActivityCard(
                title: "空車位", english: "Empty parking bay", shortLabel: "空位",
                helpTraditionalChinese: "邊個車位係空嘅？", helpEnglish: "Which parking bay is empty?",
                heroAssetIDs: ["silhouette.hkTaxi", "silhouette.fireEngine"],
                hint: "提示：邊格冇車停。 / Hint: find the bay with no vehicle.")
        case .lineMatch:
            return ActivityCard(
                title: "連一連 · 自己配", english: "Line Match · Free match", shortLabel: "自己配",
                helpTraditionalChinese: "幫小貨車將圖仔連去啱嘅字！", helpEnglish: "Help the truck join each picture to its word!",
                heroAssetIDs: ["lineMatch.eye", "lineMatch.rabbit"],
                hint: "提示：由綠點拉去閃緊嘅字卡。 / Hint: draw from the green dot to the shining word.")
        case .lineMatchGuidedStraight:
            return ActivityCard(
                title: "連一連 · 沿路送", english: "Line Match · Straight road", shortLabel: "沿路送",
                helpTraditionalChinese: "沿住條路揸，將字送去啱嘅圖！",
                helpEnglish: "Drive along the road to take each word to its picture!",
                heroAssetIDs: ["lineMatch.eye", "lineMatch.hand"],
                hint: LineMatchGuidedCopy.hint)
        case .lineMatchGuidedBridge:
            return ActivityCard(
                title: "連一連 · 沿路過橋", english: "Line Match · Bridge road", shortLabel: "過橋",
                helpTraditionalChinese: "沿住條路過橋，將字送去啱嘅圖！",
                helpEnglish: "Drive over the bridge to take each word to its picture!",
                heroAssetIDs: ["lineMatch.cat", "lineMatch.rabbit"],
                hint: LineMatchGuidedCopy.hint)
        case .traceLines:
            return ActivityCard(
                title: "畫直線 · 熱身", english: "Lines · Warm-up", shortLabel: "直線",
                helpTraditionalChinese: "由綠色箭嘴畫去紅色箭嘴！", helpEnglish: "Draw from the green arrow to the red arrow!",
                heroAssetIDs: ["shapeTrace.lines"],
                hint: ShapeTraceCopy.hint)
        case .traceShapesDotted:
            return ActivityCard(
                title: "畫形狀 · 跟虛線", english: "Shapes · Follow the dots", shortLabel: "虛線",
                helpTraditionalChinese: "跟住虛線，畫圓形、正方形同尖頂！",
                helpEnglish: "Follow the dots to draw circles, squares and roofs!",
                heroAssetIDs: ["shapeTrace.dotted"],
                hint: ShapeTraceCopy.hint)
        case .traceShapesArrows:
            return ActivityCard(
                title: "畫形狀 · 跟箭嘴", english: "Shapes · Follow the arrows", shortLabel: "箭嘴",
                helpTraditionalChinese: "由綠色箭嘴開始，跟住箭嘴畫形狀！",
                helpEnglish: "Start at the green arrow and follow the arrows!",
                heroAssetIDs: ["shapeTrace.arrows"],
                hint: ShapeTraceCopy.hint)
        case .traceShapesFree:
            return ActivityCard(
                title: "畫形狀 · 自己畫", english: "Shapes · Draw it yourself", shortLabel: "自己畫",
                helpTraditionalChinese: "照住範本，自己畫形狀！", helpEnglish: "Copy the model and draw the shape yourself!",
                heroAssetIDs: ["shapeTrace.free"],
                hint: ShapeTraceCopy.hint)
        case .tapCountAll:
            return ActivityCard(
                title: "一架一架數 · 點一點", english: "Tap & Count · Tap each one", shortLabel: "點一點",
                helpTraditionalChinese: "點一點每架車，數吓有幾多架！", helpEnglish: "Tap every vehicle and count them!",
                heroAssetIDs: ["tapCount.icon.all"],
                hint: TapCountCopy.hint)
        case .tapCountTrace:
            return ActivityCard(
                title: "一架一架數 · 數完畫", english: "Tap & Count · Count, then trace", shortLabel: "數完畫",
                helpTraditionalChinese: "點晒啲車，再跟住箭嘴畫個數字！", helpEnglish: "Tap them all, then trace the number!",
                heroAssetIDs: ["tapCount.icon.trace"],
                hint: TapCountCopy.hint)
        case .tapCountPick:
            return ActivityCard(
                title: "一架一架數 · 揀啱數", english: "Tap & Count · Pick just enough", shortLabel: "揀啱數",
                helpTraditionalChinese: "數啱幾架就撳 OK，再畫個數字！",
                helpEnglish: "Tap just the right number, press OK, then trace it!",
                heroAssetIDs: ["tapCount.icon.pick"],
                hint: TapCountCopy.hint)
        case .tapCountAllEnglish:
            return ActivityCard(
                title: TapCountEnglishCopy.parentCardTitle(self), english: TapCountEnglishCopy.parentCardEnglish(self),
                shortLabel: TapCountEnglishCopy.parentShortLabel(self),
                helpTraditionalChinese: TapCountEnglishCopy.parentHelpTraditionalChinese(self),
                helpEnglish: TapCountEnglishCopy.parentHelpEnglish(self),
                heroAssetIDs: ["tapCount.icon.all"],
                hint: TapCountEnglishCopy.hint)
        case .tapCountTraceEnglish:
            return ActivityCard(
                title: TapCountEnglishCopy.parentCardTitle(self), english: TapCountEnglishCopy.parentCardEnglish(self),
                shortLabel: TapCountEnglishCopy.parentShortLabel(self),
                helpTraditionalChinese: TapCountEnglishCopy.parentHelpTraditionalChinese(self),
                helpEnglish: TapCountEnglishCopy.parentHelpEnglish(self),
                heroAssetIDs: ["tapCount.icon.trace"],
                hint: TapCountEnglishCopy.hint)
        case .tapCountPickEnglish:
            return ActivityCard(
                title: TapCountEnglishCopy.parentCardTitle(self), english: TapCountEnglishCopy.parentCardEnglish(self),
                shortLabel: TapCountEnglishCopy.parentShortLabel(self),
                helpTraditionalChinese: TapCountEnglishCopy.parentHelpTraditionalChinese(self),
                helpEnglish: TapCountEnglishCopy.parentHelpEnglish(self),
                heroAssetIDs: ["tapCount.icon.pick"],
                hint: TapCountEnglishCopy.hint)
        case .tapLetterAll:
            return ActivityCard(
                title: "英文字母 ABC · 翻字卡", english: "Letters ABC · Find & flip", shortLabel: "翻字卡",
                helpTraditionalChinese: "搵晒嗰個英文字母，點啱一張就翻出一張字卡（圖 + 字 + 讀音）！",
                helpEnglish: "Find every copy of the letter; each one flips into a word card!",
                heroAssetIDs: ["tapLetter.icon.all"],
                hint: "提示：搵一樣嘅字母。 / Hint: look for the same letter.")
        case .tapLetterWrite:
            return ActivityCard(
                title: "英文字母 ABC · 搵完寫", english: "Letters ABC · Find & write", shortLabel: "搵完寫",
                helpTraditionalChinese: "搵晒個英文字母（一樣翻出字卡），再跟住箭嘴寫一次！",
                helpEnglish: "Find every copy, then write the letter along the arrows!",
                heroAssetIDs: ["tapLetter.icon.write"],
                hint: "提示：搵一樣嘅字母。 / Hint: look for the same letter.")
        case .tapHanziAll:
            return ActivityCard(
                title: "中文字 · 翻字卡", english: "Chinese characters · Find & flip", shortLabel: "翻字卡",
                helpTraditionalChinese: "搵晒嗰個中文字，點啱一張就翻出一張字卡（圖 + 字 + 意思）！",
                helpEnglish: "Find every copy of the character; each one flips into a picture card!",
                heroAssetIDs: ["tapHanzi.icon.all"],
                hint: "提示：搵一樣嘅中文字。 / Hint: look for the same character.")
        case .tapHanziWrite:
            return ActivityCard(
                title: "中文字 · 搵完寫", english: "Chinese characters · Find & write", shortLabel: "搵完寫",
                helpTraditionalChinese: "搵晒個中文字（一樣翻出字卡），再跟住箭嘴寫一次！",
                helpEnglish: "Find every copy, then write the character along the arrows!",
                heroAssetIDs: ["tapHanzi.icon.write"],
                hint: "提示：搵一樣嘅中文字。 / Hint: look for the same character.")
        // Design D7 (heroes of the four patterns-sorting cards): tap-count vector vehicles and the prop PNGs, no hero PNGs.
        case .patternNext:
            return ActivityCard(
                title: "跟住排 · 接落去", english: "Patterns · What comes next", shortLabel: "接落去",
                helpTraditionalChinese: "睇吓啲車點樣排，揀跟住嗰個！", helpEnglish: "See how they repeat and pick the next one!",
                heroAssetIDs: ["tapCount.bus", "tapCount.digger"],
                hint: "提示：一齊讀一次，再揀跟住嗰個。 / Hint: read the row together, then pick the next one.")
        case .patternMake:
            return ActivityCard(
                title: "跟住排 · 自己排", english: "Patterns · Make your own", shortLabel: "自己排",
                helpTraditionalChinese: "揀幾款，自己排一條車隊！", helpEnglish: "Make your own line!",
                heroAssetIDs: ["tapCount.mixer", "tapCount.bus"],
                hint: "提示：揀一個，排落條路度。 / Hint: pick one for the road.")
        case .oddOneOut:
            return ActivityCard(
                title: "分類 · 邊個唔同類", english: "Sorting · Odd one out", shortLabel: "唔同類",
                helpTraditionalChinese: "邊個同其他唔一樣？撳佢！", helpEnglish: "Which one is different? Tap it!",
                heroAssetIDs: ["tapCount.mixer", "tapCount.dumper", "prop.trafficCone"],
                hint: "提示：搵同其他唔一樣嗰個。 / Hint: find the one that is not like the others.")
        case .sortGarages:
            return ActivityCard(
                title: "分類 · 分車房", english: "Sorting · Two garages", shortLabel: "分車房",
                helpTraditionalChinese: "每架車應該泊入邊間車房？", helpEnglish: "Which garage does each vehicle park in?",
                heroAssetIDs: ["prop.garageDoor", "tapCount.craneTruck"],
                hint: "提示：睇吓車房個牌。 / Hint: look at the garage signs.")
        case .traceOrientedLines:
            return ActivityCard(
                // Carter t372s2028 (C1): the exact title, separator U+30FB.
                title: "畫直線・四方",
                // Implementer technical default (t373s2037), not Carter's wording.
                english: "Straight lines · Four ways",
                shortLabel: "四方",
                helpTraditionalChinese: OrientedLineCopy.mixedPromptTraditionalChinese,
                helpEnglish: OrientedLineCopy.mixedPromptEnglish,
                // The parent card draws its own → ← ↗ ↙ tile (ParentGameCard); this id names it.
                heroAssetIDs: ["shapeTrace.orientedLines"],
                hint: OrientedLineCopy.hint)
        // 貓貓天平 (0.43.0): design §6.1's names and blurbs; the parent card draws its own little balance (ParentGameCard).
        case .catBalanceCats:
            return ActivityCard(
                title: "貓貓天平 · 貓對貓", english: "Cat Balance · Cats and cats", shortLabel: "貓對貓",
                helpTraditionalChinese: "擺貓貓上天平，等兩邊一樣重！",
                helpEnglish: "Put cats on the balance so both sides weigh the same!",
                heroAssetIDs: ["catBalance.icon.cats"],
                hint: CatBalanceCopy.hint)
        case .catBalanceNumber:
            return ActivityCard(
                title: "貓貓天平 · 數字對貓", english: "Cat Balance · Number and cats", shortLabel: "數字對貓",
                helpTraditionalChinese: "睇吓個數字，擺返一樣咁多隻貓！",
                helpEnglish: "Look at the number and put on that many cats!",
                heroAssetIDs: ["catBalance.icon.number"],
                hint: CatBalanceCopy.hint)
        case .catBalanceAdd:
            return ActivityCard(
                title: "貓貓天平 · 加埋", english: "Cat Balance · Add them up", shortLabel: "加埋",
                helpTraditionalChinese: "兩個數字加埋，擺返一樣咁多隻貓！",
                helpEnglish: "Add the two numbers and put on that many cats!",
                heroAssetIDs: ["catBalance.icon.add"],
                hint: CatBalanceCopy.hint)
        // The English twins (D1), named like 一架一架數（英文）.
        case .catBalanceCatsEnglish:
            return ActivityCard(
                title: CatBalanceEnglishCopy.parentCardTitle(self), english: CatBalanceEnglishCopy.parentCardEnglish(self),
                shortLabel: CatBalanceEnglishCopy.parentShortLabel(self),
                helpTraditionalChinese: CatBalanceEnglishCopy.parentHelpTraditionalChinese,
                helpEnglish: CatBalanceEnglishCopy.parentHelpEnglish,
                heroAssetIDs: ["catBalance.icon.cats"],
                hint: CatBalanceEnglishCopy.hint)
        case .catBalanceNumberEnglish:
            return ActivityCard(
                title: CatBalanceEnglishCopy.parentCardTitle(self), english: CatBalanceEnglishCopy.parentCardEnglish(self),
                shortLabel: CatBalanceEnglishCopy.parentShortLabel(self),
                helpTraditionalChinese: CatBalanceEnglishCopy.parentHelpTraditionalChinese,
                helpEnglish: CatBalanceEnglishCopy.parentHelpEnglish,
                heroAssetIDs: ["catBalance.icon.number"],
                hint: CatBalanceEnglishCopy.hint)
        case .catBalanceAddEnglish:
            return ActivityCard(
                title: CatBalanceEnglishCopy.parentCardTitle(self), english: CatBalanceEnglishCopy.parentCardEnglish(self),
                shortLabel: CatBalanceEnglishCopy.parentShortLabel(self),
                helpTraditionalChinese: CatBalanceEnglishCopy.parentHelpTraditionalChinese,
                helpEnglish: CatBalanceEnglishCopy.parentHelpEnglish,
                heroAssetIDs: ["catBalance.icon.add"],
                hint: CatBalanceEnglishCopy.hint)
        // 椰子糖車車迷宮 (ADR 0027, UAT round 1): one card per car game; each parent card draws its own little scene.
        case .gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery:
            let submode = gardenMazeSubmode ?? .carWalk
            return ActivityCard(
                title: GardenMazeCopy.cardTitle(submode), english: GardenMazeCopy.cardEnglish(submode),
                shortLabel: GardenMazeCopy.shortLabel(submode),
                helpTraditionalChinese: GardenMazeCopy.help(submode), helpEnglish: GardenMazeCopy.helpEnglish(submode),
                heroAssetIDs: ["gardenMaze.icon.\(submode.rawValue)"],
                hint: GardenMazeCopy.hint(submode))
        // 椰子糖貼紙拼圖: one card per difficulty; each parent card draws its own little sticker board.
        case .stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge:
            let card = stickerPuzzleCard ?? .bigPieces
            return ActivityCard(
                title: StickerPuzzleCopy.cardTitle(card), english: StickerPuzzleCopy.cardEnglish(card),
                shortLabel: StickerPuzzleCopy.shortLabel(card),
                helpTraditionalChinese: StickerPuzzleCopy.help(card), helpEnglish: StickerPuzzleCopy.helpEnglish(card),
                heroAssetIDs: ["stickerPuzzle.icon.\(card.rawValue)"],
                hint: StickerPuzzleCopy.hint(card))
        }
    }
}
