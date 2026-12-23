import Foundation
import VisaCore

/// A1 (VGA-3, approved by Carter 2026-11-25): `ActivityKind`'s seven presentation values — the six parent-card getters,
/// `ActivityCatalog.hintTraditionalChinese(for:)` and the one record they forward to, `ActivityKind.card` — each held to
/// an independent literal oracle: the 32 × 7 legacy values below (and since 0.43.0 the six 貓貓天平 rows), keyed by raw ID. They were transcribed from the
/// coordinator's runtime snapshot of the original seven getters at 827f920 (session
/// `a1-metadata-implementation-20261125/legacy-32x7.json`, taken before any edit) and checked against the original
/// switches before those changed. Never generate them from the code under test, and never compare a getter with `card`
/// (they share one switch, so that check always passes). A deliberate copy change edits its row here in the same
/// change; a new kind adds its row, in enum order, and its place in the orders.
final class ActivityCardTests {
    /// One kind's seven values as plain data, read the same way from every API surface; `var` so a negative control
    /// can edit a copy in memory.
    private struct CardRow {
        var rawID: String
        var title: String
        var english: String
        var shortLabel: String
        var helpTraditionalChinese: String
        var helpEnglish: String
        var heroAssetIDs: [String]
        var hint: String

        init(_ rawID: String, title: String, english: String, shortLabel: String, helpTraditionalChinese: String,
             helpEnglish: String, heroAssetIDs: [String], hint: String) {
            self.rawID = rawID
            self.title = title
            self.english = english
            self.shortLabel = shortLabel
            self.helpTraditionalChinese = helpTraditionalChinese
            self.helpEnglish = helpEnglish
            self.heroAssetIDs = heroAssetIDs
            self.hint = hint
        }

        static let fields = ["title", "english", "shortLabel", "helpTraditionalChinese", "helpEnglish", "heroAssetIDs", "hint"]

        func value(_ field: String) -> [String] {
            switch field {
            case "title": return [title]
            case "english": return [english]
            case "shortLabel": return [shortLabel]
            case "helpTraditionalChinese": return [helpTraditionalChinese]
            case "helpEnglish": return [helpEnglish]
            case "heroAssetIDs": return heroAssetIDs
            case "hint": return [hint]
            default: preconditionFailure("unknown field \(field)")
            }
        }

        mutating func set(_ field: String, _ values: [String]) {
            precondition(field == "heroAssetIDs" || values.count == 1, "\(field) holds one string")
            switch field {
            case "title": title = values[0]
            case "english": english = values[0]
            case "shortLabel": shortLabel = values[0]
            case "helpTraditionalChinese": helpTraditionalChinese = values[0]
            case "helpEnglish": helpEnglish = values[0]
            case "heroAssetIDs": heroAssetIDs = values
            case "hint": hint = values[0]
            default: preconditionFailure("unknown field \(field)")
            }
        }
    }

    /// The frozen legacy values: 44 kinds × 7 fields, in enum order, keyed by raw ID. Literal, never derived: values the
    /// legacy switches took from shared copy (TapCountEnglishCopy, OrientedLineCopy, LineMatchGuidedCopy, ShapeTraceCopy,
    /// TapCountCopy) are written out as they were returned. Middle dots and the em dash are escaped so the separator is
    /// visible: U+00B7 ` · `, U+30FB `・` (the C1 title), U+2014 `—`.
    private static let legacy: [CardRow] = [
        CardRow("twoPictureChoose", title: "邊架消防車", english: "Which fire truck", shortLabel: "兩圖",
                helpTraditionalChinese: "邊架係消防車呀？", helpEnglish: "Which one is the fire truck?",
                heroAssetIDs: ["silhouette.fireEngine", "silhouette.hkTaxi"],
                hint: "提示：消防車有長梯。 / Hint: the fire truck has a long ladder."),
        CardRow("findTheSame", title: "搵同一個", english: "Find the same", shortLabel: "搵相同",
                helpTraditionalChinese: "搵同一個！邊架同上面一樣？", helpEnglish: "Which one matches the one above?",
                heroAssetIDs: ["silhouette.hkTaxi"],
                hint: "提示：搵紅色的士。 / Hint: look for the red taxi."),
        CardRow("countVehicles", title: "數車仔", english: "Count the vehicles", shortLabel: "數數",
                helpTraditionalChinese: "數一數有幾多架車呀？", helpEnglish: "How many vehicles?",
                heroAssetIDs: ["silhouette.fireEngine", "silhouette.fireEngine", "silhouette.fireEngine"],
                hint: "提示：一架一架數消防車。 / Hint: count one fire truck at a time."),
        CardRow("sequenceShortToLong", title: "短到長車隊", english: "Short-to-long convoy", shortLabel: "車隊",
                helpTraditionalChinese: "由短到長排車隊。", helpEnglish: "Line the convoy up from short to long.",
                heroAssetIDs: ["silhouette.hkTaxi", "silhouette.fireEngine", "silhouette.crane", "silhouette.metroTrain"],
                hint: "提示：最短嗰架的士先。 / Hint: tap the shortest taxi first."),
        CardRow("halfMatch", title: "搵另一半", english: "Find the other half", shortLabel: "另一半",
                helpTraditionalChinese: "搵另一半！", helpEnglish: "Find the other half!",
                heroAssetIDs: ["silhouette.fireEngine"],
                hint: "提示：睇梯同車頭顏色。 / Hint: match the ladder and cab color."),
        CardRow("shapeCousin", title: "圓圓嘅", english: "Round like the sun", shortLabel: "圓形",
                helpTraditionalChinese: "太陽圓圓嘅，邊樣都係圓圓嘅？",
                helpEnglish: "The sun is round \u{2014} which one is also round?",
                heroAssetIDs: ["prop.sun", "silhouette.tanker"],
                hint: "提示：油罐車個罐好圓。 / Hint: the tanker tank is round."),
        CardRow("capacityCompare", title: "邊架載多啲人", english: "Who carries more", shortLabel: "載人",
                helpTraditionalChinese: "巴士同的士，邊架載多啲人？",
                helpEnglish: "Bus or taxi \u{2014} which carries more people?",
                heroAssetIDs: ["silhouette.articulatedBus", "silhouette.hkTaxi"],
                hint: "提示：巴士好長，載好多人。 / Hint: the long bus carries many people."),
        CardRow("moreFewer", title: "邊邊車多啲", english: "Which lot has more", shortLabel: "多定少",
                helpTraditionalChinese: "邊邊停車場嘅車多啲？", helpEnglish: "Which parking lot has more vehicles?",
                heroAssetIDs: ["silhouette.hkTaxi", "silhouette.nyTaxi", "silhouette.fireEngine", "silhouette.articulatedBus"],
                hint: "提示：數一數兩邊有幾架。 / Hint: count the vehicles on each side."),
        CardRow("shadowMatch", title: "邊個影子", english: "Match the shadow", shortLabel: "影子",
                helpTraditionalChinese: "邊架啱呢個影子？", helpEnglish: "Which vehicle matches this shadow?",
                heroAssetIDs: ["silhouette.metroTrain"],
                hint: "提示：影子好長，似地鐵。 / Hint: the long shadow looks like the metro."),
        CardRow("emptyBay", title: "空車位", english: "Empty parking bay", shortLabel: "空位",
                helpTraditionalChinese: "邊個車位係空嘅？", helpEnglish: "Which parking bay is empty?",
                heroAssetIDs: ["silhouette.hkTaxi", "silhouette.fireEngine"],
                hint: "提示：邊格冇車停。 / Hint: find the bay with no vehicle."),
        CardRow("lineMatch", title: "連一連 \u{00B7} 自己配", english: "Line Match \u{00B7} Free match", shortLabel: "自己配",
                helpTraditionalChinese: "幫小貨車將圖仔連去啱嘅字！", helpEnglish: "Help the truck join each picture to its word!",
                heroAssetIDs: ["lineMatch.eye", "lineMatch.rabbit"],
                hint: "提示：由綠點拉去閃緊嘅字卡。 / Hint: draw from the green dot to the shining word."),
        CardRow("lineMatchGuidedStraight", title: "連一連 \u{00B7} 沿路送", english: "Line Match \u{00B7} Straight road",
                shortLabel: "沿路送", helpTraditionalChinese: "沿住條路揸，將字送去啱嘅圖！",
                helpEnglish: "Drive along the road to take each word to its picture!",
                heroAssetIDs: ["lineMatch.eye", "lineMatch.hand"],
                hint: "提示：由綠點開始，跟住條路揸。 / Hint: start at the green dot and follow the road."),
        CardRow("lineMatchGuidedBridge", title: "連一連 \u{00B7} 沿路過橋", english: "Line Match \u{00B7} Bridge road",
                shortLabel: "過橋", helpTraditionalChinese: "沿住條路過橋，將字送去啱嘅圖！",
                helpEnglish: "Drive over the bridge to take each word to its picture!",
                heroAssetIDs: ["lineMatch.cat", "lineMatch.rabbit"],
                hint: "提示：由綠點開始，跟住條路揸。 / Hint: start at the green dot and follow the road."),
        CardRow("traceLines", title: "畫直線 \u{00B7} 熱身", english: "Lines \u{00B7} Warm-up", shortLabel: "直線",
                helpTraditionalChinese: "由綠色箭嘴畫去紅色箭嘴！", helpEnglish: "Draw from the green arrow to the red arrow!",
                heroAssetIDs: ["shapeTrace.lines"],
                hint: "提示：由綠色箭嘴開始，跟住條線畫。 / Hint: start at the green arrow and follow the line."),
        CardRow("traceShapesDotted", title: "畫形狀 \u{00B7} 跟虛線", english: "Shapes \u{00B7} Follow the dots", shortLabel: "虛線",
                helpTraditionalChinese: "跟住虛線，畫圓形、正方形同尖頂！",
                helpEnglish: "Follow the dots to draw circles, squares and roofs!",
                heroAssetIDs: ["shapeTrace.dotted"],
                hint: "提示：由綠色箭嘴開始，跟住條線畫。 / Hint: start at the green arrow and follow the line."),
        CardRow("traceShapesArrows", title: "畫形狀 \u{00B7} 跟箭嘴", english: "Shapes \u{00B7} Follow the arrows", shortLabel: "箭嘴",
                helpTraditionalChinese: "由綠色箭嘴開始，跟住箭嘴畫形狀！",
                helpEnglish: "Start at the green arrow and follow the arrows!",
                heroAssetIDs: ["shapeTrace.arrows"],
                hint: "提示：由綠色箭嘴開始，跟住條線畫。 / Hint: start at the green arrow and follow the line."),
        CardRow("traceShapesFree", title: "畫形狀 \u{00B7} 自己畫", english: "Shapes \u{00B7} Draw it yourself", shortLabel: "自己畫",
                helpTraditionalChinese: "照住範本，自己畫形狀！", helpEnglish: "Copy the model and draw the shape yourself!",
                heroAssetIDs: ["shapeTrace.free"],
                hint: "提示：由綠色箭嘴開始，跟住條線畫。 / Hint: start at the green arrow and follow the line."),
        CardRow("tapCountAll", title: "一架一架數 \u{00B7} 點一點", english: "Tap & Count \u{00B7} Tap each one", shortLabel: "點一點",
                helpTraditionalChinese: "點一點每架車，數吓有幾多架！", helpEnglish: "Tap every vehicle and count them!",
                heroAssetIDs: ["tapCount.icon.all"],
                hint: "提示：一架一架數，數夠就撳 OK。 / Hint: count one by one and stop when you have enough."),
        CardRow("tapCountTrace", title: "一架一架數 \u{00B7} 數完畫", english: "Tap & Count \u{00B7} Count, then trace",
                shortLabel: "數完畫", helpTraditionalChinese: "點晒啲車，再跟住箭嘴畫個數字！",
                helpEnglish: "Tap them all, then trace the number!",
                heroAssetIDs: ["tapCount.icon.trace"],
                hint: "提示：一架一架數，數夠就撳 OK。 / Hint: count one by one and stop when you have enough."),
        CardRow("tapCountPick", title: "一架一架數 \u{00B7} 揀啱數", english: "Tap & Count \u{00B7} Pick just enough",
                shortLabel: "揀啱數", helpTraditionalChinese: "數啱幾架就撳 OK，再畫個數字！",
                helpEnglish: "Tap just the right number, press OK, then trace it!",
                heroAssetIDs: ["tapCount.icon.pick"],
                hint: "提示：一架一架數，數夠就撳 OK。 / Hint: count one by one and stop when you have enough."),
        CardRow("tapCountAllEnglish", title: "一架一架數（英文）\u{00B7} 點一點",
                english: "Tap & Count in English \u{00B7} Tap each one", shortLabel: "點一點（英文）",
                helpTraditionalChinese: "同「一架一架數」一模一樣嘅玩法，但小朋友見到同聽到嘅全部係英文（英式英語語音）。",
                helpEnglish: "The same game as its Cantonese card, but everything your child sees and hears is in English (British voice).",
                heroAssetIDs: ["tapCount.icon.all"],
                hint: "Hint: count one by one. Stop when you have enough."),
        CardRow("tapCountTraceEnglish", title: "一架一架數（英文）\u{00B7} 數完畫",
                english: "Tap & Count in English \u{00B7} Count & draw", shortLabel: "數完畫（英文）",
                helpTraditionalChinese: "同「一架一架數」一模一樣嘅玩法，但小朋友見到同聽到嘅全部係英文（英式英語語音）。",
                helpEnglish: "The same game as its Cantonese card, but everything your child sees and hears is in English (British voice).",
                heroAssetIDs: ["tapCount.icon.trace"],
                hint: "Hint: count one by one. Stop when you have enough."),
        CardRow("tapCountPickEnglish", title: "一架一架數（英文）\u{00B7} 揀啱數",
                english: "Tap & Count in English \u{00B7} Just right", shortLabel: "揀啱數（英文）",
                helpTraditionalChinese: "同「一架一架數」一模一樣嘅玩法，但小朋友見到同聽到嘅全部係英文（英式英語語音）。",
                helpEnglish: "The same game as its Cantonese card, but everything your child sees and hears is in English (British voice).",
                heroAssetIDs: ["tapCount.icon.pick"],
                hint: "Hint: count one by one. Stop when you have enough."),
        CardRow("tapLetterAll", title: "英文字母 ABC \u{00B7} 翻字卡", english: "Letters ABC \u{00B7} Find & flip", shortLabel: "翻字卡",
                helpTraditionalChinese: "搵晒嗰個英文字母，點啱一張就翻出一張字卡（圖 + 字 + 讀音）！",
                helpEnglish: "Find every copy of the letter; each one flips into a word card!",
                heroAssetIDs: ["tapLetter.icon.all"],
                hint: "提示：搵一樣嘅字母。 / Hint: look for the same letter."),
        CardRow("tapLetterWrite", title: "英文字母 ABC \u{00B7} 搵完寫", english: "Letters ABC \u{00B7} Find & write", shortLabel: "搵完寫",
                helpTraditionalChinese: "搵晒個英文字母（一樣翻出字卡），再跟住箭嘴寫一次！",
                helpEnglish: "Find every copy, then write the letter along the arrows!",
                heroAssetIDs: ["tapLetter.icon.write"],
                hint: "提示：搵一樣嘅字母。 / Hint: look for the same letter."),
        CardRow("tapHanziAll", title: "中文字 \u{00B7} 翻字卡", english: "Chinese characters \u{00B7} Find & flip", shortLabel: "翻字卡",
                helpTraditionalChinese: "搵晒嗰個中文字，點啱一張就翻出一張字卡（圖 + 字 + 意思）！",
                helpEnglish: "Find every copy of the character; each one flips into a picture card!",
                heroAssetIDs: ["tapHanzi.icon.all"],
                hint: "提示：搵一樣嘅中文字。 / Hint: look for the same character."),
        CardRow("tapHanziWrite", title: "中文字 \u{00B7} 搵完寫", english: "Chinese characters \u{00B7} Find & write", shortLabel: "搵完寫",
                helpTraditionalChinese: "搵晒個中文字（一樣翻出字卡），再跟住箭嘴寫一次！",
                helpEnglish: "Find every copy, then write the character along the arrows!",
                heroAssetIDs: ["tapHanzi.icon.write"],
                hint: "提示：搵一樣嘅中文字。 / Hint: look for the same character."),
        CardRow("patternNext", title: "跟住排 \u{00B7} 接落去", english: "Patterns \u{00B7} What comes next", shortLabel: "接落去",
                helpTraditionalChinese: "睇吓啲車點樣排，揀跟住嗰個！", helpEnglish: "See how they repeat and pick the next one!",
                heroAssetIDs: ["tapCount.bus", "tapCount.digger"],
                hint: "提示：一齊讀一次，再揀跟住嗰個。 / Hint: read the row together, then pick the next one."),
        CardRow("patternMake", title: "跟住排 \u{00B7} 自己排", english: "Patterns \u{00B7} Make your own", shortLabel: "自己排",
                helpTraditionalChinese: "揀幾款，自己排一條車隊！", helpEnglish: "Make your own line!",
                heroAssetIDs: ["tapCount.mixer", "tapCount.bus"],
                hint: "提示：揀一個，排落條路度。 / Hint: pick one for the road."),
        CardRow("oddOneOut", title: "分類 \u{00B7} 邊個唔同類", english: "Sorting \u{00B7} Odd one out", shortLabel: "唔同類",
                helpTraditionalChinese: "邊個同其他唔一樣？撳佢！", helpEnglish: "Which one is different? Tap it!",
                heroAssetIDs: ["tapCount.mixer", "tapCount.dumper", "prop.trafficCone"],
                hint: "提示：搵同其他唔一樣嗰個。 / Hint: find the one that is not like the others."),
        CardRow("sortGarages", title: "分類 \u{00B7} 分車房", english: "Sorting \u{00B7} Two garages", shortLabel: "分車房",
                helpTraditionalChinese: "每架車應該泊入邊間車房？", helpEnglish: "Which garage does each vehicle park in?",
                heroAssetIDs: ["prop.garageDoor", "tapCount.craneTruck"],
                hint: "提示：睇吓車房個牌。 / Hint: look at the garage signs."),
        CardRow("traceOrientedLines", title: "畫直線\u{30FB}四方", english: "Straight lines \u{00B7} Four ways", shortLabel: "四方",
                helpTraditionalChinese: "由綠色起點，跟住箭嘴畫去紅色終點！",
                helpEnglish: "Start at green and follow the arrows to the red finish!",
                heroAssetIDs: ["shapeTrace.orientedLines"],
                hint: "提示：由綠色起點開始，跟住條線畫去紅色終點。 / Hint: start at the green start and follow the line to the red finish."),
        // 貓貓天平 (0.43.0): design §6.1's names and blurbs; the English twins named like 一架一架數（英文）.
        CardRow("catBalanceCats", title: "貓貓天平 \u{00B7} 貓對貓", english: "Cat Balance \u{00B7} Cats and cats",
                shortLabel: "貓對貓", helpTraditionalChinese: "擺貓貓上天平，等兩邊一樣重！",
                helpEnglish: "Put cats on the balance so both sides weigh the same!",
                heroAssetIDs: ["catBalance.icon.cats"],
                hint: "提示：一隻一隻擺，睇吓天平邊邊低。 / Hint: add one cat at a time and watch which side goes down."),
        CardRow("catBalanceNumber", title: "貓貓天平 \u{00B7} 數字對貓", english: "Cat Balance \u{00B7} Number and cats",
                shortLabel: "數字對貓", helpTraditionalChinese: "睇吓個數字，擺返一樣咁多隻貓！",
                helpEnglish: "Look at the number and put on that many cats!",
                heroAssetIDs: ["catBalance.icon.number"],
                hint: "提示：一隻一隻擺，睇吓天平邊邊低。 / Hint: add one cat at a time and watch which side goes down."),
        CardRow("catBalanceAdd", title: "貓貓天平 \u{00B7} 加埋", english: "Cat Balance \u{00B7} Add them up",
                shortLabel: "加埋", helpTraditionalChinese: "兩個數字加埋，擺返一樣咁多隻貓！",
                helpEnglish: "Add the two numbers and put on that many cats!",
                heroAssetIDs: ["catBalance.icon.add"],
                hint: "提示：一隻一隻擺，睇吓天平邊邊低。 / Hint: add one cat at a time and watch which side goes down."),
        CardRow("catBalanceCatsEnglish", title: "貓貓天平（英文）\u{00B7} 貓對貓",
                english: "Cat Balance in English \u{00B7} Cats and cats", shortLabel: "貓對貓（英文）",
                helpTraditionalChinese: "同廣東話卡一樣嘅玩法，小朋友見到同聽到嘅全部係英文。",
                helpEnglish: "The same game as its Cantonese card; everything your child sees and hears is in English.",
                heroAssetIDs: ["catBalance.icon.cats"],
                hint: "Hint: add one cat at a time and watch which side goes down."),
        CardRow("catBalanceNumberEnglish", title: "貓貓天平（英文）\u{00B7} 數字對貓",
                english: "Cat Balance in English \u{00B7} Number and cats", shortLabel: "數字對貓（英文）",
                helpTraditionalChinese: "同廣東話卡一樣嘅玩法，小朋友見到同聽到嘅全部係英文。",
                helpEnglish: "The same game as its Cantonese card; everything your child sees and hears is in English.",
                heroAssetIDs: ["catBalance.icon.number"],
                hint: "Hint: add one cat at a time and watch which side goes down."),
        CardRow("catBalanceAddEnglish", title: "貓貓天平（英文）\u{00B7} 加埋",
                english: "Cat Balance in English \u{00B7} Add them up", shortLabel: "加埋（英文）",
                helpTraditionalChinese: "同廣東話卡一樣嘅玩法，小朋友見到同聽到嘅全部係英文。",
                helpEnglish: "The same game as its Cantonese card; everything your child sees and hears is in English.",
                heroAssetIDs: ["catBalance.icon.add"],
                hint: "Hint: add one cat at a time and watch which side goes down."),
        // 椰子糖車車迷宮 (ADR 0027): one card per car game since UAT round 1 (0.44.1); the one card of 0.43.9–0.44.0
        // ("gardenMaze") is no kind any more (`GardenMazeLegacy`).
        CardRow("gardenMazeCarWalk", title: "椰子糖車車搵路", english: "Coconut Candy \u{00B7} Find the way",
                shortLabel: "車車搵路", helpTraditionalChinese: "幫椰子糖揸車車，由綠色箭嘴去紅色箭嘴！",
                helpEnglish: "Help Coconut Candy drive from the green arrow to the red arrow!",
                heroAssetIDs: ["gardenMaze.icon.carWalk"],
                hint: "提示：由綠色箭嘴開始，跟住條路慢慢揸。 / Hint: start at the green arrow and drive slowly along the road."),
        CardRow("gardenMazeFixRoad", title: "椰子糖補條馬路", english: "Coconut Candy \u{00B7} Fix the road",
                shortLabel: "補條馬路", helpTraditionalChinese: "揀啱一塊路補返條馬路，再幫椰子糖揸車過去！",
                helpEnglish: "Pick the road piece that fixes the road, then drive Coconut Candy across!",
                heroAssetIDs: ["gardenMaze.icon.fixRoad"],
                hint: "提示：睇吓邊條路冇圍欄，揀塊路接駁佢。 / Hint: find the road without a fence and pick the piece that joins it."),
        CardRow("gardenMazeCountDelivery", title: "椰子糖數住兜風", english: "Coconut Candy \u{00B7} Count and deliver",
                shortLabel: "數住兜風", helpTraditionalChinese: "跟住一、二、三揀啱條路，順手派禮物俾朋友！",
                helpEnglish: "Follow 1, 2, 3 to pick the right roads, and deliver gifts to friends on the way!",
                heroAssetIDs: ["gardenMaze.icon.countDelivery"],
                hint: "提示：每個路口睇吓下一個係幾號。 / Hint: at each fork, look for the next number."),
        // 椰子糖貼紙拼圖 (Slice 1): one card per difficulty; the three share the family's help and hint.
        CardRow("stickerPuzzleBigPieces", title: "椰子糖貼貼紙 \u{00B7} 大塊塊", english: "Coconut Candy Stickers \u{00B7} Big pieces",
                shortLabel: "大塊塊", helpTraditionalChinese: "睇吓號碼，將每塊貼紙貼返同一個號碼嗰格，砌返幅圖！",
                helpEnglish: "Look at the numbers and stick each sticker on the space with the same number to finish the picture!",
                heroAssetIDs: ["stickerPuzzle.icon.bigPieces"],
                hint: "提示：貼紙上面嘅紅色號碼，同格仔入面嘅號碼一樣。 / Hint: the red number on a sticker is the same as the number in its space."),
        CardRow("stickerPuzzleMatchNumbers", title: "椰子糖貼貼紙 \u{00B7} 對號碼", english: "Coconut Candy Stickers \u{00B7} Match the numbers",
                shortLabel: "對號碼", helpTraditionalChinese: "睇吓號碼，將每塊貼紙貼返同一個號碼嗰格，砌返幅圖！",
                helpEnglish: "Look at the numbers and stick each sticker on the space with the same number to finish the picture!",
                heroAssetIDs: ["stickerPuzzle.icon.matchNumbers"],
                hint: "提示：貼紙上面嘅紅色號碼，同格仔入面嘅號碼一樣。 / Hint: the red number on a sticker is the same as the number in its space."),
        CardRow("stickerPuzzleChallenge", title: "椰子糖貼貼紙 \u{00B7} 挑戰版", english: "Coconut Candy Stickers \u{00B7} Challenge",
                shortLabel: "挑戰版", helpTraditionalChinese: "睇吓號碼，將每塊貼紙貼返同一個號碼嗰格，砌返幅圖！",
                helpEnglish: "Look at the numbers and stick each sticker on the space with the same number to finish the picture!",
                heroAssetIDs: ["stickerPuzzle.icon.challenge"],
                hint: "提示：貼紙上面嘅紅色號碼，同格仔入面嘅號碼一樣。 / Hint: the red number on a sticker is the same as the number in its space.")
    ]

    /// `ActivityKind.allCases`, `ActivityCatalog.playableKinds` and `defaultOffKinds` as frozen (raw IDs, in order). The
    /// catalogue orders are behaviour (a deal hashes into the pool by index), so they are never rebuilt from `allCases`.
    private static let allCasesOrder = [
        "twoPictureChoose", "findTheSame", "countVehicles", "sequenceShortToLong", "halfMatch", "shapeCousin",
        "capacityCompare", "moreFewer", "shadowMatch", "emptyBay", "lineMatch", "lineMatchGuidedStraight",
        "lineMatchGuidedBridge", "traceLines", "traceShapesDotted", "traceShapesArrows", "traceShapesFree", "tapCountAll",
        "tapCountTrace", "tapCountPick", "tapCountAllEnglish", "tapCountTraceEnglish", "tapCountPickEnglish", "tapLetterAll",
        "tapLetterWrite", "tapHanziAll", "tapHanziWrite", "patternNext", "patternMake", "oddOneOut", "sortGarages",
        "traceOrientedLines", "catBalanceCats", "catBalanceNumber", "catBalanceAdd", "catBalanceCatsEnglish",
        "catBalanceNumberEnglish", "catBalanceAddEnglish", "gardenMazeCarWalk", "gardenMazeFixRoad",
        "gardenMazeCountDelivery", "stickerPuzzleBigPieces", "stickerPuzzleMatchNumbers", "stickerPuzzleChallenge"]
    private static let playableOrder = [
        "twoPictureChoose", "findTheSame", "countVehicles", "sequenceShortToLong", "halfMatch", "shapeCousin",
        "capacityCompare", "moreFewer", "shadowMatch", "emptyBay", "lineMatchGuidedStraight", "lineMatchGuidedBridge",
        "lineMatch", "traceLines", "traceOrientedLines", "traceShapesDotted", "traceShapesArrows", "traceShapesFree",
        "tapCountAll", "tapCountTrace", "tapCountPick", "tapCountAllEnglish", "tapCountTraceEnglish", "tapCountPickEnglish",
        "catBalanceCats", "catBalanceNumber", "catBalanceAdd", "catBalanceCatsEnglish", "catBalanceNumberEnglish",
        "catBalanceAddEnglish", "gardenMazeCarWalk", "gardenMazeFixRoad", "gardenMazeCountDelivery",
        "stickerPuzzleBigPieces", "stickerPuzzleMatchNumbers", "stickerPuzzleChallenge", "tapLetterAll",
        "tapLetterWrite", "tapHanziAll", "tapHanziWrite", "oddOneOut"]
    private static let defaultOffOrder = [
        "lineMatchGuidedStraight", "lineMatchGuidedBridge", "lineMatch", "traceLines", "traceShapesDotted",
        "traceShapesArrows", "traceShapesFree", "tapCountAll", "tapCountTrace", "tapCountPick", "tapCountAllEnglish",
        "tapCountTraceEnglish", "tapCountPickEnglish", "tapLetterAll", "tapLetterWrite", "tapHanziAll", "tapHanziWrite",
        "patternNext", "patternMake", "oddOneOut", "sortGarages", "traceOrientedLines", "catBalanceCats",
        "catBalanceNumber", "catBalanceAdd", "catBalanceCatsEnglish", "catBalanceNumberEnglish", "catBalanceAddEnglish",
        "gardenMazeCarWalk", "gardenMazeFixRoad", "gardenMazeCountDelivery", "stickerPuzzleBigPieces",
        "stickerPuzzleMatchNumbers", "stickerPuzzleChallenge"]

    /// Values the legacy switches deliberately share between kinds (grouped arms, shared copy constants and repeated
    /// literals). Each kind's row pins its own copy. They are not negative controls: exchanging equal values changes
    /// nothing.
    private static let sharedValues: [(String, [String])] = [
        ("shortLabel", ["tapLetterAll", "tapHanziAll"]), ("shortLabel", ["tapLetterWrite", "tapHanziWrite"]),
        ("helpTraditionalChinese", ["tapCountAllEnglish", "tapCountTraceEnglish", "tapCountPickEnglish"]),
        ("helpEnglish", ["tapCountAllEnglish", "tapCountTraceEnglish", "tapCountPickEnglish"]),
        ("heroAssetIDs", ["tapCountAll", "tapCountAllEnglish"]), ("heroAssetIDs", ["tapCountTrace", "tapCountTraceEnglish"]),
        ("heroAssetIDs", ["tapCountPick", "tapCountPickEnglish"]),
        ("hint", ["lineMatchGuidedStraight", "lineMatchGuidedBridge"]),
        ("hint", ["traceLines", "traceShapesDotted", "traceShapesArrows", "traceShapesFree"]),
        ("hint", ["tapCountAll", "tapCountTrace", "tapCountPick"]),
        ("hint", ["tapCountAllEnglish", "tapCountTraceEnglish", "tapCountPickEnglish"]),
        ("hint", ["tapLetterAll", "tapLetterWrite"]), ("hint", ["tapHanziAll", "tapHanziWrite"]),
        // 貓貓天平 (0.43.0): the English twins share their blurb, each twin its Cantonese card's hero, each language one hint.
        ("helpTraditionalChinese", ["catBalanceCatsEnglish", "catBalanceNumberEnglish", "catBalanceAddEnglish"]),
        ("helpEnglish", ["catBalanceCatsEnglish", "catBalanceNumberEnglish", "catBalanceAddEnglish"]),
        ("heroAssetIDs", ["catBalanceCats", "catBalanceCatsEnglish"]),
        ("heroAssetIDs", ["catBalanceNumber", "catBalanceNumberEnglish"]),
        ("heroAssetIDs", ["catBalanceAdd", "catBalanceAddEnglish"]),
        ("hint", ["catBalanceCats", "catBalanceNumber", "catBalanceAdd"]),
        ("hint", ["catBalanceCatsEnglish", "catBalanceNumberEnglish", "catBalanceAddEnglish"]),
        // 椰子糖貼紙拼圖 (Slice 1): the three cards share the family's help and hint.
        ("helpTraditionalChinese", ["stickerPuzzleBigPieces", "stickerPuzzleMatchNumbers", "stickerPuzzleChallenge"]),
        ("helpEnglish", ["stickerPuzzleBigPieces", "stickerPuzzleMatchNumbers", "stickerPuzzleChallenge"]),
        ("hint", ["stickerPuzzleBigPieces", "stickerPuzzleMatchNumbers", "stickerPuzzleChallenge"])]

    /// The raw-ID lists the domain contract reads; `Equatable` so a control can show that its edit changed something.
    private struct DomainInput: Equatable {
        var rows: [String]
        var allCases: [String]
        var playable: [String]
        var defaultOff: [String]
    }

    /// One value negative control: the cell `rawID.field` of an in-memory copy goes from `from` (its frozen value, which
    /// must be there, so no control edits a stale or absent value) to `to`.
    private struct ValueEdit {
        let name: String
        let rawID: String
        let field: String
        let from: [String]
        let to: [String]
        /// The label claims the edit keeps the same set of hero IDs (only the order or the repeats change).
        let sameSet: Bool
        /// The label claims Swift's `==` calls the two spellings equal (canonical equivalence), so only bytes tell them apart.
        let canonicallyEqual: Bool

        init(_ name: String, _ rawID: String, _ field: String, from: [String], to: [String], sameSet: Bool = false,
             canonicallyEqual: Bool = false) {
            self.name = name
            self.rawID = rawID
            self.field = field
            self.from = from
            self.to = to
            self.sameSet = sameSet
            self.canonicallyEqual = canonicallyEqual
        }
    }

    // MARK: Checks

    /// The fixture covers exactly the 44 kinds, once each, in enum order; the enum and both catalogue lists keep their
    /// frozen orders; `Codable` stays the raw ID. Each domain control edits one list in memory and must break the
    /// assertion it names.
    func testFixtureDomainAndFrozenOrders() throws {
        let input = DomainInput(rows: Self.legacy.map(\.rawID), allCases: ActivityKind.allCases.map(\.rawValue),
                                playable: ActivityCatalog.playableKinds.map(\.rawValue),
                                defaultOff: ActivityCatalog.defaultOffKinds.map(\.rawValue))
        for (name, holds) in Self.domainContract(input) { expectTrue(holds, "domain: \(name)") }
        let encoded = String(decoding: try JSONEncoder().encode(ActivityKind.allCases), as: UTF8.self)
        expectEqual(encoded, "[" + Self.allCasesOrder.map { "\"\($0)\"" }.joined(separator: ",") + "]")
        expectEqual(try JSONDecoder().decode([ActivityKind].self, from: Data(encoded.utf8)), ActivityKind.allCases)

        let lines = Self.index("traceLines"), oriented = Self.index("traceOrientedLines")
        let controls: [(String, String, (inout DomainInput) -> Void)] = [
            ("a fixture row dropped", "44 fixture rows, each raw ID once", { _ = $0.rows.removeLast() }),
            ("traceLines listed twice, traceOrientedLines missing", "44 fixture rows, each raw ID once",
             { $0.rows[oriented] = $0.rows[lines] }),
            ("a raw ID misspelled", "every fixture raw ID decodes to its own kind",
             { $0.rows[oriented] = "traceOrientedLine" }),
            ("two fixture rows swapped", "fixture rows in the frozen enum order", { $0.rows.swapAt(lines, oriented) }),
            ("two kinds swapped in allCases", "ActivityKind.allCases in the frozen enum order", { $0.allCases.swapAt(10, 11) }),
            ("playableKinds rebuilt from allCases", "playableKinds in its frozen order",
             { input in let kinds = input.playable; input.playable = input.allCases.filter { kinds.contains($0) } }),
            ("defaultOffKinds rebuilt from allCases", "defaultOffKinds in its frozen order",
             { input in let kinds = input.defaultOff; input.defaultOff = input.allCases.filter { kinds.contains($0) } }),
            ("playableKinds sorted by raw ID", "playableKinds in its frozen order", { $0.playable.sort() }),
            ("a playable kind listed twice", "playable and default-off kinds are fixture rows, each once",
             { $0.playable.append("oddOneOut") })]
        for (name, assertion, edit) in controls {
            var copy = input
            edit(&copy)
            expectFalse(copy == input, "\(name): the edit changes the lists")
            expectEqual(Self.domainContract(copy).first { $0.0 == assertion }?.1, false, "\(name): \(assertion) rejects it")
        }
        print("  activity card A1: fixture domain — \(Self.legacy.count) raw IDs once each in enum order, Codable by raw ID; allCases, playableKinds (\(Self.playableOrder.count)) and defaultOffKinds (\(Self.defaultOffOrder.count)) in their frozen orders; \(controls.count) in-memory domain / order controls rejected")
    }

    /// The six getters and `hintTraditionalChinese(for:)` against the literal oracle — never against `card`.
    func testLegacyGettersMatchTheFrozenValues() {
        let rows = Self.getterRows()
        expectEqual(Self.differences(rows), [])
        expectTrue(Self.invariantsHold(rows))
        print("  activity card A1: the six parent getters and ActivityCatalog.hintTraditionalChinese(for:) equal the frozen \(rows.count) × \(CardRow.fields.count) legacy values byte for byte — \(rows.count * CardRow.fields.count) cells, heroes in order with their repeats")
    }

    /// `ActivityKind.card` against the same literal oracle. The cells the legacy switches took from shared copy still
    /// come from that copy (aliases kept, so the parent card and the child's lines cannot drift apart), and `==` tells
    /// the 44 records apart.
    func testCardMatchesTheFrozenValues() {
        let rows = Self.cardRows()
        expectEqual(Self.differences(rows), [])
        expectTrue(Self.invariantsHold(rows))
        let cards = ActivityKind.allCases.map(\.card)
        for (index, card) in cards.enumerated() {
            expectEqual(card, ActivityKind.allCases[index].card)
            for other in cards[(index + 1)...] { expectTrue(card != other, "two kinds share one record") }
        }
        func requireSendable<T: Sendable>(_: T.Type) {}
        requireSendable(ActivityCard.self)

        let oriented = ActivityKind.traceOrientedLines.card
        var aliases: [(String, String, String)] = [
            ("traceOrientedLines.helpTraditionalChinese", oriented.helpTraditionalChinese,
             OrientedLineCopy.mixedPromptTraditionalChinese),
            ("traceOrientedLines.helpEnglish", oriented.helpEnglish, OrientedLineCopy.mixedPromptEnglish),
            ("traceOrientedLines.hint", oriented.hint, OrientedLineCopy.hint)]
        for kind in [ActivityKind.lineMatchGuidedStraight, .lineMatchGuidedBridge] {
            aliases.append(("\(kind.rawValue).hint", kind.card.hint, LineMatchGuidedCopy.hint))
        }
        for kind in [ActivityKind.traceLines, .traceShapesDotted, .traceShapesArrows, .traceShapesFree] {
            aliases.append(("\(kind.rawValue).hint", kind.card.hint, ShapeTraceCopy.hint))
        }
        for kind in [ActivityKind.tapCountAll, .tapCountTrace, .tapCountPick] {
            aliases.append(("\(kind.rawValue).hint", kind.card.hint, TapCountCopy.hint))
        }
        for kind in [ActivityKind.tapCountAllEnglish, .tapCountTraceEnglish, .tapCountPickEnglish] {
            let card = kind.card
            aliases += [("\(kind.rawValue).title", card.title, TapCountEnglishCopy.parentCardTitle(kind)),
                        ("\(kind.rawValue).english", card.english, TapCountEnglishCopy.parentCardEnglish(kind)),
                        ("\(kind.rawValue).shortLabel", card.shortLabel, TapCountEnglishCopy.parentShortLabel(kind)),
                        ("\(kind.rawValue).helpTraditionalChinese", card.helpTraditionalChinese,
                         TapCountEnglishCopy.parentHelpTraditionalChinese(kind)),
                        ("\(kind.rawValue).helpEnglish", card.helpEnglish, TapCountEnglishCopy.parentHelpEnglish(kind)),
                        ("\(kind.rawValue).hint", card.hint, TapCountEnglishCopy.hint)]
        }
        // 貓貓天平 (0.43.0): the cards read the family's copy, like 一架一架數's English twins.
        for kind in [ActivityKind.catBalanceCats, .catBalanceNumber, .catBalanceAdd] {
            aliases.append(("\(kind.rawValue).hint", kind.card.hint, CatBalanceCopy.hint))
        }
        for kind in [ActivityKind.catBalanceCatsEnglish, .catBalanceNumberEnglish, .catBalanceAddEnglish] {
            let card = kind.card
            aliases += [("\(kind.rawValue).title", card.title, CatBalanceEnglishCopy.parentCardTitle(kind)),
                        ("\(kind.rawValue).english", card.english, CatBalanceEnglishCopy.parentCardEnglish(kind)),
                        ("\(kind.rawValue).shortLabel", card.shortLabel, CatBalanceEnglishCopy.parentShortLabel(kind)),
                        ("\(kind.rawValue).helpTraditionalChinese", card.helpTraditionalChinese,
                         CatBalanceEnglishCopy.parentHelpTraditionalChinese),
                        ("\(kind.rawValue).helpEnglish", card.helpEnglish, CatBalanceEnglishCopy.parentHelpEnglish),
                        ("\(kind.rawValue).hint", card.hint, CatBalanceEnglishCopy.hint)]
        }
        for (cell, value, shared) in aliases { expectEqual(Self.bytes([value]), Self.bytes([shared]), "alias \(cell)") }
        expectEqual(aliases.count, 51)
        print("  activity card A1: ActivityKind.card equals the frozen \(rows.count) × \(CardRow.fields.count) legacy values byte for byte — \(rows.count * CardRow.fields.count) cells; \(aliases.count) cells still read their shared copy; \(cards.count) distinct Equatable, Sendable records")
    }

    /// Value negative controls, on in-memory copies of `card`'s rows only (no source is mutated). Each cell edit keeps
    /// every general invariant, so only the literal oracle can reject it, and it must reject exactly that cell. Labels
    /// are checked: a "same set" edit keeps the hero set, a "canonically equal" spelling is `==` to the original under
    /// Swift.
    func testValueNegativeControlsAreRejected() {
        let rows = Self.cardRows()
        expectEqual(Self.differences(rows), [])
        func frozen(_ rawID: String, _ field: String) -> [String] { Self.row(rawID).value(field) }
        let edits: [ValueEdit] = [
            ValueEdit("title: its own English subtitle (non-empty English)", "findTheSame", "title",
                      from: ["搵同一個"], to: ["Find the same"]),
            ValueEdit("title: another Traditional title (non-empty)", "findTheSame", "title", from: ["搵同一個"], to: ["搵相同"]),
            ValueEdit("title: U+30FB → U+00B7 (the C1 separator)", "traceOrientedLines", "title",
                      from: ["畫直線\u{30FB}四方"], to: ["畫直線\u{00B7}四方"]),
            ValueEdit("title: a space before the English twin's U+00B7", "tapCountAllEnglish", "title",
                      from: ["一架一架數（英文）\u{00B7} 點一點"], to: ["一架一架數（英文） \u{00B7} 點一點"]),
            ValueEdit("title: 車 as U+F902 (canonically equal)", "countVehicles", "title",
                      from: ["數車仔"], to: ["數\u{F902}仔"], canonicallyEqual: true),
            ValueEdit("title: traceLines' title on traceOrientedLines", "traceOrientedLines", "title",
                      from: ["畫直線\u{30FB}四方"], to: frozen("traceLines", "title")),

            ValueEdit("english: another English subtitle (non-empty)", "emptyBay", "english",
                      from: ["Empty parking bay"], to: ["Empty parking space"]),
            ValueEdit("english: U+00B7 → U+2022", "lineMatch", "english",
                      from: ["Line Match \u{00B7} Free match"], to: ["Line Match \u{2022} Free match"]),
            ValueEdit("english: ASCII hyphen → U+2011", "sequenceShortToLong", "english",
                      from: ["Short-to-long convoy"], to: ["Short\u{2011}to-long convoy"]),
            ValueEdit("english: tapHanziAll's subtitle on tapLetterAll", "tapLetterAll", "english",
                      from: ["Letters ABC \u{00B7} Find & flip"], to: frozen("tapHanziAll", "english")),

            ValueEdit("shortLabel: English words (non-empty English)", "traceOrientedLines", "shortLabel",
                      from: ["四方"], to: ["Four ways"]),
            ValueEdit("shortLabel: another Traditional label (non-empty)", "traceOrientedLines", "shortLabel",
                      from: ["四方"], to: ["四向"]),
            ValueEdit("shortLabel: full-width brackets → ASCII", "tapCountAllEnglish", "shortLabel",
                      from: ["點一點\u{FF08}英文\u{FF09}"], to: ["點一點(英文)"]),
            ValueEdit("shortLabel: traceShapesFree's label on lineMatch", "lineMatch", "shortLabel",
                      from: ["自己配"], to: frozen("traceShapesFree", "shortLabel")),

            ValueEdit("helpTraditionalChinese: its own English help (non-empty English)", "shadowMatch",
                      "helpTraditionalChinese", from: ["邊架啱呢個影子？"], to: ["Which vehicle matches this shadow?"]),
            ValueEdit("helpTraditionalChinese: another Traditional line (non-empty)", "shadowMatch",
                      "helpTraditionalChinese", from: ["邊架啱呢個影子？"], to: ["邊架車啱呢個影子？"]),
            ValueEdit("helpTraditionalChinese: U+FF0C → ASCII comma", "shapeCousin", "helpTraditionalChinese",
                      from: ["太陽圓圓嘅\u{FF0C}邊樣都係圓圓嘅？"], to: ["太陽圓圓嘅,邊樣都係圓圓嘅？"]),
            ValueEdit("helpTraditionalChinese: lineMatchGuidedStraight's help on lineMatchGuidedBridge",
                      "lineMatchGuidedBridge", "helpTraditionalChinese",
                      from: ["沿住條路過橋，將字送去啱嘅圖！"], to: frozen("lineMatchGuidedStraight", "helpTraditionalChinese")),

            ValueEdit("helpEnglish: another English line (non-empty)", "countVehicles", "helpEnglish",
                      from: ["How many vehicles?"], to: ["How many trucks?"]),
            ValueEdit("helpEnglish: U+2014 → U+2013", "shapeCousin", "helpEnglish",
                      from: ["The sun is round \u{2014} which one is also round?"],
                      to: ["The sun is round \u{2013} which one is also round?"]),
            ValueEdit("helpEnglish: traceLines' help on traceOrientedLines", "traceOrientedLines", "helpEnglish",
                      from: ["Start at green and follow the arrows to the red finish!"], to: frozen("traceLines", "helpEnglish")),

            ValueEdit("heroAssetIDs: another asset (non-empty)", "findTheSame", "heroAssetIDs",
                      from: ["silhouette.hkTaxi"], to: ["silhouette.nyTaxi"]),
            ValueEdit("heroAssetIDs: '.' → U+2024", "traceOrientedLines", "heroAssetIDs",
                      from: ["shapeTrace.orientedLines"], to: ["shapeTrace\u{2024}orientedLines"]),
            ValueEdit("heroAssetIDs: traceLines' heroes on traceOrientedLines", "traceOrientedLines", "heroAssetIDs",
                      from: ["shapeTrace.orientedLines"], to: frozen("traceLines", "heroAssetIDs")),
            ValueEdit("heroAssetIDs: order reversed (same set)", "twoPictureChoose", "heroAssetIDs",
                      from: ["silhouette.fireEngine", "silhouette.hkTaxi"], to: ["silhouette.hkTaxi", "silhouette.fireEngine"],
                      sameSet: true),
            ValueEdit("heroAssetIDs: crane and metro swapped (same set)", "sequenceShortToLong", "heroAssetIDs",
                      from: ["silhouette.hkTaxi", "silhouette.fireEngine", "silhouette.crane", "silhouette.metroTrain"],
                      to: ["silhouette.hkTaxi", "silhouette.fireEngine", "silhouette.metroTrain", "silhouette.crane"],
                      sameSet: true),
            ValueEdit("heroAssetIDs: repeats dropped as a Set would (same set)", "countVehicles", "heroAssetIDs",
                      from: ["silhouette.fireEngine", "silhouette.fireEngine", "silhouette.fireEngine"],
                      to: ["silhouette.fireEngine"], sameSet: true),
            ValueEdit("heroAssetIDs: one repeat dropped (same set)", "countVehicles", "heroAssetIDs",
                      from: ["silhouette.fireEngine", "silhouette.fireEngine", "silhouette.fireEngine"],
                      to: ["silhouette.fireEngine", "silhouette.fireEngine"], sameSet: true),
            ValueEdit("heroAssetIDs: a repeat added (same set)", "halfMatch", "heroAssetIDs",
                      from: ["silhouette.fireEngine"], to: ["silhouette.fireEngine", "silhouette.fireEngine"], sameSet: true),

            ValueEdit("hint: the English half replaced (non-empty English)", "patternMake", "hint",
                      from: ["提示：揀一個，排落條路度。 / Hint: pick one for the road."],
                      to: ["提示：揀一個，排落條路度。 / Hint: pick one for the row."]),
            ValueEdit("hint: the Traditional half replaced (non-empty)", "patternMake", "hint",
                      from: ["提示：揀一個，排落條路度。 / Hint: pick one for the road."],
                      to: ["提示：揀一架，排落條路度。 / Hint: pick one for the road."]),
            ValueEdit("hint: ' / ' → ' U+FF0F '", "twoPictureChoose", "hint",
                      from: ["提示：消防車有長梯。 / Hint: the fire truck has a long ladder."],
                      to: ["提示：消防車有長梯。 \u{FF0F} Hint: the fire truck has a long ladder."]),
            ValueEdit("hint: U+FF1A → ASCII colon", "oddOneOut", "hint",
                      from: ["提示\u{FF1A}搵同其他唔一樣嗰個。 / Hint: find the one that is not like the others."],
                      to: ["提示:搵同其他唔一樣嗰個。 / Hint: find the one that is not like the others."]),
            ValueEdit("hint: traceLines' hint on traceOrientedLines", "traceOrientedLines", "hint",
                      from: ["提示：由綠色起點開始，跟住條線畫去紅色終點。 / Hint: start at the green start and follow the line to the red finish."],
                      to: frozen("traceLines", "hint")),
            ValueEdit("hint: tapCountAll's bilingual hint on its English twin", "tapCountAllEnglish", "hint",
                      from: ["Hint: count one by one. Stop when you have enough."], to: frozen("tapCountAll", "hint"))]
        for edit in edits {
            var copy = rows
            let index = Self.index(edit.rawID)
            expectEqual(Self.bytes(copy[index].value(edit.field)), Self.bytes(edit.from), "\(edit.name): from is the frozen value")
            expectTrue(Self.bytes(edit.from) != Self.bytes(edit.to), "\(edit.name): the edit changes the bytes")
            if edit.sameSet { expectEqual(Set(edit.to), Set(edit.from), "\(edit.name): the same set of hero IDs") }
            if edit.canonicallyEqual { expectEqual(edit.to, edit.from, "\(edit.name): Swift's == calls them equal") }
            copy[index].set(edit.field, edit.to)
            expectTrue(Self.invariantsHold(copy), "\(edit.name): the general invariants accept it")
            expectEqual(Self.differences(copy), ["\(edit.rawID).\(edit.field)"], edit.name)
        }
        for field in CardRow.fields {
            expectTrue(edits.contains { $0.field == field }, "a value control for \(field)")
        }

        // A forwarder reading the wrong field of the record: the whole column changes, and every row must be rejected.
        let columns: [(String, String, String)] = [
            ("parentCardEnglish reading the title", "english", "title"),
            ("parentShortLabel reading the title", "shortLabel", "title"),
            ("parentHelpEnglish reading the Traditional help", "helpEnglish", "helpTraditionalChinese"),
            ("hintTraditionalChinese(for:) reading the Traditional help", "hint", "helpTraditionalChinese")]
        for (name, field, source) in columns {
            var copy = rows
            for index in copy.indices { copy[index].set(field, copy[index].value(source)) }
            expectTrue(Self.invariantsHold(copy), "\(name): the general invariants accept it")
            expectEqual(Self.differences(copy), rows.map { "\($0.rawID).\(field)" }, name)
        }

        // Another kind's whole record (a wrong arm), and the right records keyed under each other's raw IDs.
        let lines = Self.index("traceLines"), oriented = Self.index("traceOrientedLines")
        var exchanged = rows
        exchanged[lines] = rows[oriented]
        exchanged[lines].rawID = rows[lines].rawID
        exchanged[oriented] = rows[lines]
        exchanged[oriented].rawID = rows[oriented].rawID
        expectTrue(Self.invariantsHold(exchanged), "exchanged records: the general invariants accept it")
        expectEqual(Self.differences(exchanged),
                    CardRow.fields.map { "traceLines.\($0)" } + CardRow.fields.map { "traceOrientedLines.\($0)" })
        var rekeyed = rows
        rekeyed[lines].rawID = rows[oriented].rawID
        rekeyed[oriented].rawID = rows[lines].rawID
        expectTrue(Self.invariantsHold(rekeyed), "exchanged raw IDs: the general invariants accept it")
        expectEqual(Self.differences(rekeyed), ["rawIDs"])

        // Shared values are equal in the fixture, so exchanging them is not a control.
        for (field, kinds) in Self.sharedValues {
            for rawID in kinds.dropFirst() {
                expectEqual(Self.bytes(frozen(rawID, field)), Self.bytes(frozen(kinds[0], field)), "shared \(field): \(rawID)")
            }
            var copy = rows
            let first = Self.index(kinds[0]), second = Self.index(kinds[1])
            copy[first].set(field, rows[second].value(field))
            copy[second].set(field, rows[first].value(field))
            expectEqual(Self.differences(copy), [], "shared \(field): \(kinds[0]) ↔ \(kinds[1]) changes nothing")
        }
        let perField = CardRow.fields.map { field in "\(edits.filter { $0.field == field }.count)" }.joined(separator: " / ")
        print("  activity card A1: value negative controls on in-memory copies — title / english / shortLabel / helpTraditionalChinese / helpEnglish / heroAssetIDs / hint \(perField) cell edits, \(columns.count) wrong-field columns, a wrong-kind record and swapped raw IDs rejected, each passing the general invariants; \(Self.sharedValues.count) shared values are not controls")
    }

    // MARK: Oracle and helpers

    /// The oracle: the cells ("<rawID>.<field>") where `rows` differ from the fixture, plus "rawIDs" when the rows are not
    /// the fixture's raw IDs in its order. A string matches only with the same UTF-8 bytes (Swift's `==` accepts a
    /// canonically equivalent spelling); hero IDs match in order, repeats included.
    private static func differences(_ rows: [CardRow]) -> [String] {
        var cells: [String] = []
        if bytes(rows.map(\.rawID)) != bytes(legacy.map(\.rawID)) { cells.append("rawIDs") }
        for (row, frozen) in zip(rows, legacy) {
            for field in CardRow.fields where bytes(row.value(field)) != bytes(frozen.value(field)) {
                cells.append("\(frozen.rawID).\(field)")
            }
        }
        return cells
    }

    private static func bytes(_ strings: [String]) -> [[UInt8]] { strings.map { Array($0.utf8) } }

    /// Supplementary general invariants, never a substitute for the oracle: every value non-empty, at least one hero,
    /// and distinct records. Every value negative control keeps them.
    private static func invariantsHold(_ rows: [CardRow]) -> Bool {
        let filled = rows.allSatisfy { row in
            CardRow.fields.allSatisfy { field in
                let values = row.value(field)
                return !values.isEmpty && values.allSatisfy { !$0.isEmpty }
            }
        }
        let records = Set(rows.map { row in CardRow.fields.map { row.value($0) } })
        return filled && records.count == rows.count
    }

    /// The fixture's domain and the frozen orders, as named assertions.
    private static func domainContract(_ input: DomainInput) -> [(String, Bool)] {
        let listed = input.playable + input.defaultOff
        return [
            ("44 fixture rows, each raw ID once", input.rows.count == 44 && Set(input.rows).count == 44),
            ("fixture rows in the frozen enum order", bytes(input.rows) == bytes(allCasesOrder)),
            ("every fixture raw ID decodes to its own kind", input.rows.allSatisfy { ActivityKind(rawValue: $0)?.rawValue == $0 }),
            ("ActivityKind.allCases in the frozen enum order", bytes(input.allCases) == bytes(allCasesOrder)),
            ("playableKinds in its frozen order", bytes(input.playable) == bytes(playableOrder)),
            ("defaultOffKinds in its frozen order", bytes(input.defaultOff) == bytes(defaultOffOrder)),
            ("playable and default-off kinds are fixture rows, each once",
             listed.allSatisfy { input.rows.contains($0) } && Set(input.playable).count == input.playable.count
                && Set(input.defaultOff).count == input.defaultOff.count)]
    }

    /// The legacy API surface, one row per fixture raw ID (the kind is decoded from the raw ID, not taken by position).
    private static func getterRows() -> [CardRow] {
        legacy.map { frozen in
            let kind = Self.kind(frozen.rawID)
            return CardRow(kind.rawValue, title: kind.parentCardTitle, english: kind.parentCardEnglish,
                           shortLabel: kind.parentShortLabel, helpTraditionalChinese: kind.parentHelpTraditionalChinese,
                           helpEnglish: kind.parentHelpEnglish, heroAssetIDs: kind.parentHeroAssetIDs,
                           hint: ActivityCatalog.hintTraditionalChinese(for: kind))
        }
    }

    /// `ActivityKind.card`, one row per fixture raw ID (decoded the same way).
    private static func cardRows() -> [CardRow] {
        legacy.map { frozen in
            let kind = Self.kind(frozen.rawID)
            let card = kind.card
            return CardRow(kind.rawValue, title: card.title, english: card.english, shortLabel: card.shortLabel,
                           helpTraditionalChinese: card.helpTraditionalChinese, helpEnglish: card.helpEnglish,
                           heroAssetIDs: card.heroAssetIDs, hint: card.hint)
        }
    }

    private static func kind(_ rawID: String) -> ActivityKind {
        guard let kind = ActivityKind(rawValue: rawID) else { preconditionFailure("no kind for raw ID \(rawID)") }
        return kind
    }

    private static func index(_ rawID: String) -> Int {
        guard let index = legacy.firstIndex(where: { $0.rawID == rawID }) else { preconditionFailure("no fixture row \(rawID)") }
        return index
    }

    private static func row(_ rawID: String) -> CardRow { legacy[index(rawID)] }
}
