import Foundation

// 椰子糖車車迷宮 copy (ADR 0027): HK Traditional Chinese + English only. Stampy reads the lines (the header's yellow
// vehicle-card, as on 貓貓天平); 椰子糖 acts them. Keys `gardenMaze.*` name future recorded clips. Numbers are words in
// the Cantonese lines (`number.N.yue`, shared with 一架一架數), so the system voice reads them right.

public enum GardenMazeCopy {
    /// The family's name (迷宮設定's title, the header capsule's line when no theme applies).
    public static let familyTitle = "椰子糖車車迷宮"
    public static let familyEnglish = "Coconut Candy's Car Maze"

    /// Each card's title (UAT round 1: one card per car game).
    public static func cardTitle(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "椰子糖車車搵路"
        case .fixRoad: return "椰子糖補條馬路"
        case .countDelivery: return "椰子糖數住兜風"
        }
    }

    public static func cardEnglish(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "Coconut Candy · Find the way"
        case .fixRoad: return "Coconut Candy · Fix the road"
        case .countDelivery: return "Coconut Candy · Count and deliver"
        }
    }

    /// The card well's corner pill.
    public static func shortLabel(_ submode: GardenMazeSubmode) -> String { title(submode) }

    /// The card's help tip (the child's task, not the title).
    public static func help(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "幫椰子糖揸車車，由綠色箭嘴去紅色箭嘴！"
        case .fixRoad: return "揀啱一塊路補返條馬路，再幫椰子糖揸車過去！"
        case .countDelivery: return "跟住一、二、三揀啱條路，順手派禮物俾朋友！"
        }
    }

    public static func helpEnglish(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "Help Coconut Candy drive from the green arrow to the red arrow!"
        case .fixRoad: return "Pick the road piece that fixes the road, then drive Coconut Candy across!"
        case .countDelivery: return "Follow 1, 2, 3 to pick the right roads, and deliver gifts to friends on the way!"
        }
    }

    public static func hint(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk:
            return "提示：由綠色箭嘴開始，跟住條路慢慢揸。 / Hint: start at the green arrow and drive slowly along the road."
        case .fixRoad:
            return "提示：睇吓邊條路冇圍欄，揀塊路接駁佢。 / Hint: find the road without a fence and pick the piece that joins it."
        case .countDelivery:
            return "提示：每個路口睇吓下一個係幾號。 / Hint: at each fork, look for the next number."
        }
    }

    /// The car game's own name (the board's header capsule and the card well's pill).
    public static func title(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "車車搵路"
        case .fixRoad: return "補條馬路"
        case .countDelivery: return "數住兜風"
        }
    }

    public static func english(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "Find the way"
        case .fixRoad: return "Fix the road"
        case .countDelivery: return "Count and deliver"
        }
    }

    /// What each star deals on a card (迷宮設定 lists them): the ticket's stars pick the bank.
    public static func ladder(_ submode: GardenMazeSubmode, _ level: ActivityLevel) -> String {
        switch (submode, level) {
        case (.carWalk, .l1): return "★ 闊路迷宮，轉三四次彎"
        case (.carWalk, .l2): return "★★ 大啲嘅迷宮，兩條掘頭路"
        case (.carWalk, .l3): return "★★★ 長迷宮，彎多啲、掘頭路深啲"
        case (.fixRoad, .l1): return "★ 兩塊錯嘅路一睇就知駁唔到"
        case (.fixRoad, .l2): return "★★ 一塊錯嘅路都駁到車，要睇圍欄"
        case (.fixRoad, .l3): return "★★★ 三塊路都駁到車，要搵冇圍欄嗰條"
        case (.countDelivery, .l1): return "★ 數到五，兩個路口"
        case (.countDelivery, .l2): return "★★ 數到六或者七，三個路口"
        case (.countDelivery, .l3): return "★★★ 數到八或者十，四個路口，有三岔路"
        }
    }

    public static func ladderEnglish(_ submode: GardenMazeSubmode, _ level: ActivityLevel) -> String {
        switch (submode, level) {
        case (.carWalk, .l1): return "★ wide maze, 3–4 turns"
        case (.carWalk, .l2): return "★★ bigger maze, two dead ends"
        case (.carWalk, .l3): return "★★★ long maze, more turns, deeper dead ends"
        case (.fixRoad, .l1): return "★ both wrong pieces clearly miss the car's road"
        case (.fixRoad, .l2): return "★★ one wrong piece meets the car's road: check the fences"
        case (.fixRoad, .l3): return "★★★ all three pieces meet the car's road: find the one without a fence"
        case (.countDelivery, .l1): return "★ count to 5, two forks"
        case (.countDelivery, .l2): return "★★ count to 6 or 7, three forks"
        case (.countDelivery, .l3): return "★★★ count to 8 or 10, four forks, some three-way"
        }
    }

    public static func goalName(_ goal: GardenMazeGoalProp) -> String {
        switch goal {
        case .garage: return "花園車房"
        case .fishTreat: return "魚仔小食"
        case .iceCream: return "雪糕車"
        case .picnic: return "野餐墊"
        }
    }

    public static func goalEnglish(_ goal: GardenMazeGoalProp) -> String {
        switch goal {
        case .garage: return "the garden garage"
        case .fishTreat: return "the fish treats"
        case .iceCream: return "the ice-cream van"
        case .picnic: return "the picnic blanket"
        }
    }

    public static func destinationName(_ destination: GardenMazeDestination) -> String {
        switch destination {
        case .carWash: return "泡泡洗車屋"
        case .fishStand: return "魚仔小食檔"
        case .parkBench: return "花園長凳"
        }
    }

    public static func destinationEnglish(_ destination: GardenMazeDestination) -> String {
        switch destination {
        case .carWash: return "the bubble car wash"
        case .fishStand: return "the fish-treat stand"
        case .parkBench: return "the park bench"
        }
    }

    public static func friendName(_ friend: GardenMazeFriend) -> String {
        switch friend {
        case .bunny: return "兔仔"
        case .duckling: return "鴨仔"
        case .squirrel: return "松鼠"
        }
    }

    private static func line(_ key: String, _ zh: String, _ en: String) -> SpokenPrompt {
        SpokenPrompt(key: "gardenMaze.\(key)", traditionalChinese: zh, english: en)
    }

    // MARK: Spoken: 車車搵路

    /// The round's line (the header; Stampy says it again on a tap).
    public static func walkIntro(_ goal: GardenMazeGoalProp) -> SpokenPrompt {
        line("walk.intro.\(goal.rawValue)", "幫椰子糖揸車車，由綠色箭嘴去\(goalName(goal))！",
             "Help Coconut Candy drive from the green arrow to \(goalEnglish(goal))!")
    }

    public static func walkArrive(_ goal: GardenMazeGoalProp) -> SpokenPrompt {
        line("walk.arrive.\(goal.rawValue)", "到咗\(goalName(goal))喇！椰子糖好開心！",
             "We made it to \(goalEnglish(goal))! Coconut Candy is so happy!")
    }

    /// The pen away from the car for 2 s.
    public static let wait = line("wait", "椰子糖等緊你，返嚟架車度啦！", "Coconut Candy is waiting. Come back to the car!")
    /// The car reached a dead end (said for the first visit of each one).
    public static let deadEnd = line("deadEnd", "呢度冇路喇，返轉頭試吓！", "No way through here. Turn back and try again!")
    /// The pen came down on the goal instead of the car.
    public static let wrongStart = line("wrongStart", "要由椰子糖架車度開始揸呀！", "Start from Coconut Candy's car!")

    // MARK: Spoken: 補條馬路

    public static let fixIntro = line("fix.intro", "條路斷咗！揀一塊路，幫椰子糖駁返好！", "The road is broken! Pick a piece to fix it!")
    public static let fixBroken = line("fix.broken", "呢度斷咗，要搵塊路補返！", "It's broken here. Find a piece to fix it!")
    public static let fixNotYet = line("fix.notYet", "條路仲未駁得通，試吓第二塊？", "The road still doesn't join up. Try another piece?")
    public static let fixFixed = line("fix.fixed", "駁好喇！而家揸車沿住條路行！", "Fixed! Now drive along the road!")

    public static func fixArrive(_ destination: GardenMazeDestination) -> SpokenPrompt {
        line("fix.arrive.\(destination.rawValue)", "椰子糖去到\(destinationName(destination))喇！",
             "Coconut Candy made it to \(destinationEnglish(destination))!")
    }

    // MARK: Spoken: 數住兜風 (forks since UAT round 1)

    public static let countIntro = line("count.intro", "同椰子糖兜風！跟住一、二、三揀啱條路，仲要派禮物俾朋友！",
                                        "Drive with Coconut Candy! Follow 1, 2, 3 to pick the right roads, and deliver the gifts!")

    /// The car stops at a fork for the first time: which number comes next?
    public static func fork(next number: Int) -> SpokenPrompt {
        line("count.fork.\(number)", "\(TapCountNumber.zh(number - 1))之後係幾號呀？揀啱條路！",
             "What comes after \(TapCountNumber.en(number - 1))? Pick the right road!")
    }

    /// The car reached a wrong lane's number: a soft bump, never a miss; drive back to the fork.
    public static func wrongTurn(shown: Int, wanted: Int) -> SpokenPrompt {
        line("count.wrong.\(shown).\(wanted)",
             "呢個係\(TapCountNumber.zh(shown))號，我哋搵緊\(TapCountNumber.zh(wanted))號呀！揸返去路口睇吓！",
             "This is number \(TapCountNumber.en(shown)). We're looking for \(TapCountNumber.en(wanted))! "
                + "Drive back to the fork and look!")
    }

    public static func delivered(_ friend: GardenMazeFriend) -> SpokenPrompt {
        line("count.delivered.\(friend.rawValue)", "派咗禮物俾\(friendName(friend))喇！", "A gift for the \(friend.rawValue)!")
    }

    public static func countArrive(_ count: Int) -> SpokenPrompt {
        line("count.arrive.\(count)", "數到\(TapCountNumber.zh(count))喇！穿過花拱門，好叻呀！",
             "We counted to \(TapCountNumber.en(count))! Through the flower arch. Well done!")
    }

    /// A stone's number, in Cantonese (`number.N.yue`, shared with 一架一架數); the English word follows with 英文數數.
    public static func stone(_ number: Int) -> SpokenPrompt { TapCountCopy.number(number) }
    public static func stoneEnglish(_ number: Int) -> String { TapCountNumber.en(number) }

    /// The round's line for any car game.
    public static func intro(_ board: GardenMazeBoard) -> SpokenPrompt {
        switch board.question.submode {
        case .carWalk: return walkIntro(board.goalProp ?? .garage)
        case .fixRoad: return fixIntro
        case .countDelivery: return countIntro
        }
    }

    /// The arrival line for any car game (where the car got to).
    public static func arrive(_ board: GardenMazeBoard) -> SpokenPrompt {
        switch board.question.submode {
        case .carWalk: return walkArrive(board.goalProp ?? .garage)
        case .fixRoad:
            let destination = board.fixRoadPuzzle.flatMap { puzzle in puzzle.intactBranch.map { puzzle.branches[$0].destination } }
            return fixArrive(destination ?? .carWash)
        case .countDelivery: return countArrive(board.countRoute?.stoneCount ?? 5)
        }
    }

    // MARK: Screen

    /// The header capsule: the theme's name over the car game's.
    public static func capsuleTop(_ theme: GardenMazeTheme) -> String { theme.name }
    public static let minutesWord = "分鐘"

    public static func hearAgain(_ prompt: SpokenPrompt) -> String {
        "再聽一次：\(prompt.traditionalChinese) / Hear it again: \(prompt.english)"
    }

    public static func minutesLeft(_ minutes: Int) -> String { "剩餘 \(minutes) 分鐘 / \(minutes) minutes left" }

    // MARK: Parent cards and 迷宮設定

    /// Each card: the ticket's stars pick its bank (a suggestion, not a rule).
    public static func recommendedStar(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "星數揀難度：★ 入門 / Stars pick the maze: ★ to start"
        case .fixRoad: return "星數揀難度：建議 ★★ / Stars pick the puzzle: ★★ suggested"
        case .countDelivery: return "星數揀難度：四歲建議 ★ / Stars pick the count: ★ for a 4-year-old"
        }
    }
    public static let parentDefaultOff = "預設關閉：每張卡試玩一次，再揀邊個星級出佢。"
    public static let parentDefaultOffEnglish = "Off to start: play each card once in 試玩, then choose which tickets may deal it."
    public static let settingsTitle = "迷宮設定"
    public static let settingsSubtitle = "Maze settings · shared by the three car game cards"
    /// How each card is turned on and off (UAT round 1: on its own card, no switch here).
    public static let cardsNote = "三款車車遊戲各有自己嘅卡：喺卡上面揀星就開，全部星關咗就唔會出現。"
    public static let cardsNoteEnglish = "Each car game has its own card: tick its stars to turn it on; with every star off it is hidden."
    public static let laddersTitle = "每個星級玩乜"
    public static let laddersEnglish = "What each star deals"
    public static let themesNote = "每局轉換風景（陽光花園、繡球草地、海邊公園、秋日楓葉徑、櫻花小路、黃昏燈籠園），路線唔會連續重複。"
    public static let themesNoteEnglish = "Every round changes the scenery (six garden themes) and never repeats the last route."
    public static let englishTitle = "英文數數"
    public static let englishEnglish = "Count and deliver: say each number in English too (after the Cantonese)"
    public static let practiceNote = "練習：撞牆、行錯路都唔扣分鐘。 / Practice: bumps and wrong turns never cost minutes."
    public static let on = ParentToggleCopy.on
    public static let off = ParentToggleCopy.off
    public static let appliesNext = "改咗由下一局開始。 / Changes apply from the next round."

    /// Every Traditional line of this family (the Simplified check).
    public static var allTraditionalLines: [String] {
        var lines = [familyTitle, wait.traditionalChinese, deadEnd.traditionalChinese, wrongStart.traditionalChinese,
                     fixIntro.traditionalChinese, fixBroken.traditionalChinese, fixNotYet.traditionalChinese,
                     fixFixed.traditionalChinese, countIntro.traditionalChinese, minutesWord, parentDefaultOff,
                     parentDefaultOffEnglish, settingsTitle, cardsNote, laddersTitle, themesNote, englishTitle,
                     englishEnglish, practiceNote, on, off, appliesNext, minutesLeft(5)]
        for submode in GardenMazeSubmode.allCases {
            lines += [cardTitle(submode), title(submode), help(submode), hint(submode).components(separatedBy: " / ")[0],
                      recommendedStar(submode)]
            lines += ActivityLevel.allCases.map { ladder(submode, $0) }
        }
        for theme in GardenMazeTheme.allCases { lines.append(capsuleTop(theme)) }
        for goal in GardenMazeGoalProp.allCases {
            lines += [goalName(goal), walkIntro(goal).traditionalChinese, walkArrive(goal).traditionalChinese,
                      hearAgain(walkIntro(goal))]
        }
        for destination in GardenMazeDestination.allCases {
            lines += [destinationName(destination), fixArrive(destination).traditionalChinese]
        }
        for friend in GardenMazeFriend.allCases { lines += [friendName(friend), delivered(friend).traditionalChinese] }
        for count in [5, 6, 7, 8, 10] { lines.append(countArrive(count).traditionalChinese) }
        for n in 1...10 { lines.append(stone(n).traditionalChinese) }
        for n in 2...10 {
            lines.append(fork(next: n).traditionalChinese)
            lines.append(wrongTurn(shown: n == 10 ? 9 : n + 1, wanted: n).traditionalChinese)
        }
        return lines
    }
}
