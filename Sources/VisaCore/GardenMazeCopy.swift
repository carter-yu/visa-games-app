import Foundation

// 椰子糖車車迷宮 copy (ADR 0027): HK Traditional Chinese + English only. Stampy reads the lines (the header's yellow
// vehicle-card, as on 貓貓天平); 椰子糖 acts them. Keys `gardenMaze.*` name future recorded clips. Numbers are words in
// the Cantonese lines (`number.N.yue`, shared with 一架一架數), so the system voice reads them right.

public enum GardenMazeCopy {
    public static let familyTitle = "椰子糖車車迷宮"
    public static let familyEnglish = "Coconut Candy's Car Maze"
    public static let shortLabel = "車車迷宮"
    public static let helpTraditionalChinese = "幫椰子糖揸車車，由綠色箭嘴去紅色箭嘴！"
    public static let helpEnglish = "Help Coconut Candy drive from the green arrow to the red arrow!"
    public static let hint = "提示：由綠色箭嘴開始，跟住條路慢慢揸。 / Hint: start at the green arrow and drive slowly along the road."

    public static func title(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "車車搵路"
        case .fixRoad: return "補條馬路"
        case .countDelivery: return "數住兜風＋派禮物"
        }
    }

    public static func english(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "Find the way"
        case .fixRoad: return "Fix the road"
        case .countDelivery: return "Count and deliver"
        }
    }

    /// ★ 入門 / ★★ 進階 / ★★★ 挑戰: the sub-mode's place on the ladder.
    public static func ladder(_ submode: GardenMazeSubmode) -> String {
        let stars = String(repeating: "★", count: submode.stars)
        switch submode {
        case .carWalk: return "\(stars) 入門"
        case .fixRoad: return "\(stars) 進階"
        case .countDelivery: return "\(stars) 挑戰"
        }
    }

    public static func ladderEnglish(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "Starter"
        case .fixRoad: return "Next step"
        case .countDelivery: return "Challenge"
        }
    }

    public static func goalName(_ goal: GardenMazeGoalProp) -> String {
        switch goal {
        case .garage: return "花園車房"
        case .fishTreat: return "魚仔小食"
        }
    }

    public static func goalEnglish(_ goal: GardenMazeGoalProp) -> String {
        switch goal {
        case .garage: return "the garden garage"
        case .fishTreat: return "the fish treats"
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

    // MARK: Spoken: 補條馬路 (Batch 2 board)

    public static let fixIntro = line("fix.intro", "條路斷咗！揀一塊路，幫椰子糖駁返好！", "The road is broken! Pick a piece to fix it!")
    public static let fixBroken = line("fix.broken", "呢度斷咗，要搵塊路補返！", "It's broken here. Find a piece to fix it!")
    public static let fixNotYet = line("fix.notYet", "條路仲未駁得通，試吓第二塊？", "The road still doesn't join up. Try another piece?")
    public static let fixFixed = line("fix.fixed", "駁好喇！而家揸車沿住條路行！", "Fixed! Now drive along the road!")

    public static func fixArrive(_ destination: GardenMazeDestination) -> SpokenPrompt {
        line("fix.arrive.\(destination.rawValue)", "椰子糖去到\(destinationName(destination))喇！",
             "Coconut Candy made it to \(destinationEnglish(destination))!")
    }

    // MARK: Spoken: 數住兜風＋派禮物 (Batch 2 board)

    public static let countIntro = line("count.intro", "同椰子糖兜風！經過一朵花就數一個，仲要派禮物俾朋友！",
                                        "Drive with Coconut Candy! Count each flower and deliver the gifts!")

    public static func delivered(_ friend: GardenMazeFriend) -> SpokenPrompt {
        line("count.delivered.\(friend.rawValue)", "派咗禮物俾\(friendName(friend))喇！", "A gift for the \(friend.rawValue)!")
    }

    public static func countArrive(_ range: GardenMazeCountRange) -> SpokenPrompt {
        line("count.arrive.\(range.rawValue)", "數到\(TapCountNumber.zh(range.rawValue))喇！穿過花拱門，好叻呀！",
             "We counted to \(TapCountNumber.en(range.rawValue))! Through the flower arch. Well done!")
    }

    /// A stone's number, in Cantonese (`number.N.yue`, shared with 一架一架數); the English word follows with 英文數數.
    public static func stone(_ number: Int) -> SpokenPrompt { TapCountCopy.number(number) }
    public static func stoneEnglish(_ number: Int) -> String { TapCountNumber.en(number) }

    /// The round's line for any sub-mode.
    public static func intro(_ board: GardenMazeBoard) -> SpokenPrompt {
        switch board.question.submode {
        case .carWalk: return walkIntro(board.goalProp ?? .garage)
        case .fixRoad: return fixIntro
        case .countDelivery: return countIntro
        }
    }

    /// The arrival line for any sub-mode (where the car got to).
    public static func arrive(_ board: GardenMazeBoard) -> SpokenPrompt {
        switch board.question.submode {
        case .carWalk: return walkArrive(board.goalProp ?? .garage)
        case .fixRoad:
            let destination = board.fixRoadPuzzle.flatMap { puzzle in puzzle.intactBranch.map { puzzle.branches[$0].destination } }
            return fixArrive(destination ?? .carWash)
        case .countDelivery: return countArrive(board.question.countRange)
        }
    }

    // MARK: Screen

    /// The header capsule's top line, over the sub-mode's name.
    public static let capsuleTop = "椰子糖車車迷宮"
    public static let minutesWord = "分鐘"

    public static func hearAgain(_ prompt: SpokenPrompt) -> String {
        "再聽一次：\(prompt.traditionalChinese) / Hear it again: \(prompt.english)"
    }

    public static func minutesLeft(_ minutes: Int) -> String { "剩餘 \(minutes) 分鐘 / \(minutes) minutes left" }

    // MARK: Parent card and 迷宮設定

    public static let recommendedStar = "任何星都得 / Any star"
    public static let parentDefaultOff = "預設關閉：試玩一次，再揀邊個星級出佢。"
    public static let parentDefaultOffEnglish = "Off to start: play it once in 試玩, then choose which tickets may deal it."
    public static let settingsTitle = "迷宮設定"
    public static let settingsSubtitle = "Maze settings · one card, three car games"
    public static let submodesTitle = "玩法"
    public static let submodesEnglish = "Car games"
    public static let comingSoon = "即將推出（Batch 2）"
    public static let comingSoonEnglish = "Coming soon (Batch 2)"
    public static let atLeastOne = "最少要開一款玩法。"
    public static let atLeastOneEnglish = "At least one car game stays on."
    public static let countRangeTitle = "數數範圍"
    public static let countRangeEnglish = "Counting range"
    public static let countRangeDetail = "數住兜風＋派禮物用；四歲建議 1–5。 / For Count and deliver; 1–5 suits a 4-year-old."
    public static let englishTitle = "英文數數"
    public static let englishEnglish = "Say each number in English too (after the Cantonese)"
    /// 迷宮設定's 試玩 button on each car game's row.
    public static func playtest(_ submode: GardenMazeSubmode) -> String { "試玩 \(title(submode))" }
    public static func playtestEnglish(_ submode: GardenMazeSubmode) -> String { "Playtest \(english(submode))" }
    /// 迷宮設定's line under each car game.
    public static func submodeDetail(_ submode: GardenMazeSubmode) -> String {
        switch submode {
        case .carWalk: return "闊闊嘅綠籬迷宮，揸車車去花園車房或者魚仔小食。 / A wide hedge maze: drive to the garage or the fish treats."
        case .fixRoad: return "揀啱一塊路補返條馬路，再揸車過去。 / Pick the one road piece that fixes the road, then drive on."
        case .countDelivery: return "沿住花花路數石仔，順手派禮物俾朋友。 / Count the flower stones and deliver gifts on the way."
        }
    }
    public static let practiceNote = "練習：撞牆、行錯路都唔扣分鐘。 / Practice: bumps and wrong turns never cost minutes."
    public static let on = ParentToggleCopy.on
    public static let off = ParentToggleCopy.off
    public static let appliesNext = "改咗由下一局開始。 / Changes apply from the next round."

    /// Every Traditional line of this family (the Simplified check).
    public static var allTraditionalLines: [String] {
        var lines = [familyTitle, shortLabel, helpTraditionalChinese, hint.components(separatedBy: " / ").first ?? "",
                     wait.traditionalChinese, deadEnd.traditionalChinese, wrongStart.traditionalChinese,
                     fixIntro.traditionalChinese, fixBroken.traditionalChinese, fixNotYet.traditionalChinese,
                     fixFixed.traditionalChinese, countIntro.traditionalChinese, capsuleTop, minutesWord,
                     recommendedStar, parentDefaultOff, parentDefaultOffEnglish, settingsTitle, submodesTitle, comingSoon,
                     atLeastOne, countRangeTitle, countRangeDetail, englishTitle, practiceNote, on, off,
                     appliesNext, minutesLeft(5)]
        for submode in GardenMazeSubmode.allCases {
            lines += [title(submode), ladder(submode), submodeDetail(submode), playtest(submode)]
        }
        for goal in GardenMazeGoalProp.allCases {
            lines += [goalName(goal), walkIntro(goal).traditionalChinese, walkArrive(goal).traditionalChinese,
                      hearAgain(walkIntro(goal))]
        }
        for destination in GardenMazeDestination.allCases {
            lines += [destinationName(destination), fixArrive(destination).traditionalChinese]
        }
        for friend in GardenMazeFriend.allCases { lines += [friendName(friend), delivered(friend).traditionalChinese] }
        for range in GardenMazeCountRange.allCases { lines.append(countArrive(range).traditionalChinese) }
        for n in 1...10 { lines.append(stone(n).traditionalChinese) }
        return lines
    }
}
