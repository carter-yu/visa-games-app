import Foundation
import VisaCore

/// 貓貓天平 layout contracts on the 1280 × 720 canvas (style 1 「繡球花園繪本」, samples/source/生成畫面.py) and copy
/// (design §5.3, §5.4, §6, appendix A; D5 as locked: no plus on a pan, the equation off the balance above the given pan,
/// the fulcrum turns mint without 「＝」).
final class CatBalanceLayoutTests {
    /// Every question a card can deal (all values, both sides).
    private static var everyQuestion: [CatBalanceQuestion] {
        CatBalanceCoreTests.cantonese.flatMap { CatBalanceGenerator.allQuestions(kind: $0) }
    }

    /// Every target tilt a round can show: the child's pan holds 0…10 cats.
    private static func tilts(_ question: CatBalanceQuestion) -> [Double] {
        (0...10).map { tilt(question, child: $0) }
    }

    private static func tilt(_ question: CatBalanceQuestion, child: Int) -> Double {
        question.givenSide == .left ? CatBalanceScale.tilt(left: question.target, right: child)
                                    : CatBalanceScale.tilt(left: child, right: question.target)
    }

    private func inCanvas(_ rect: LineMatchRect) -> Bool {
        rect.x >= 0 && rect.y >= 0 && rect.maxX <= 1280 && rect.maxY <= 720
    }

    // MARK: Canvas, parent corner, header band

    func testEveryStateStaysOnTheCanvasAndOutOfTheParentCorner() {
        let corner = CatBalanceLayout.parentZone
        expectEqual(corner, LineMatchRect(x: 1060, y: 560, width: 220, height: 160))
        expectEqual(CatBalanceLayout.canvas, LineMatchRect(x: 0, y: 0, width: 1280, height: 720))
        var fixed: [(String, LineMatchRect)] = [
            ("header prompt", CatBalanceLayout.headerPrompt), ("stampy", CatBalanceLayout.stampy),
            ("capsule", CatBalanceLayout.capsule), ("ticket", CatBalanceLayout.ticket), ("confirm", CatBalanceLayout.confirm),
            ("tray", CatBalanceLayout.tray), ("mascot", CatBalanceLayout.mascotImage),
            ("stage", CatBalanceLayout.mascotStage)]
        for side in CatBalanceSide.allCases {
            fixed += [("bubble \(side)", CatBalanceLayout.bubbleRect(childSide: side)),
                      ("column \(side)", CatBalanceLayout.childColumn(side))]
        }
        for slot in 0..<CatBalanceLayout.traySlotCount { fixed.append(("tray slot \(slot)", CatBalanceLayout.traySlotRect(slot))) }
        for (name, rect) in fixed {
            expectTrue(inCanvas(rect), "\(name) on the canvas")
            expectFalse(rect.intersects(corner), "\(name) out of the parent corner")
        }
        // Each state: the given content, the child's ten cells, the pans and the equation, at every tilt it can show
        // (the opening and every count on the child's pan): on the canvas, under the header band, above the tray, never
        // in the parent corner.
        var states = 0
        for question in Self.everyQuestion {
            for tilt in Self.tilts(question) {
                let g = CatBalanceLayout.geometry(tilt: tilt)
                var rects = CatBalanceLayout.givenContent(question, geometry: g)
                for cell in 0..<10 {
                    let x = CatBalanceLayout.cellCentreX(cell, panCentreX: g.panCentreX(question.childSide))
                    let bottom = CatBalanceLayout.cellBottomY(cell, surfaceY: g.surfaceY(question.childSide))
                    rects.append(CatBalanceLayout.lyingCatImageRect(centreX: x, bottomY: bottom, width: CatBalanceLayout.panCatWidth))
                }
                rects += [g.panRect(.left), g.panRect(.right)]
                if let frame = CatBalanceLayout.equationFrame(question, tilt: tilt) { rects.append(frame) }
                for rect in rects {
                    expectTrue(inCanvas(rect), "\(question.itemID) at \(tilt)°")
                    expectTrue(rect.y >= CatBalanceLayout.headerBottom, "under the header: \(question.itemID) at \(tilt)° \(rect)")
                    expectTrue(rect.maxY < CatBalanceLayout.tray.y, "above the tray: \(question.itemID)")
                    expectFalse(rect.intersects(corner), "parent corner: \(question.itemID)")
                }
                states += 1
            }
        }
        // The pen-board header hides the clock chip on this route, as on 一架一架數.
        expectNil(StatusSlot.rect(for: StatusRoute(board: .catBalanceAdd)))
        print("  cat balance layout: \(fixed.count) fixed rects and \(states) dealt states on the 1280 × 720 canvas, under the header, above the tray, none in the parent corner (x ≥ 1060, y ≥ 560)")
    }

    // MARK: D5: no plus on a pan, the equation off the balance

    func testNoPlusOnAPanAndTheEquationLivesOffTheBalance() {
        // 加埋: two numeral blocks with a 40u gap and nothing between them; no pan holds a plus (or anything but
        // numerals and lying cats).
        let blocks = CatBalanceLayout.numeralBlocks([1, 2], panCentreX: 290, surfaceY: 308)
        expectEqual(blocks.count, 2)
        expectEqual(blocks[1].bounds.x - blocks[0].bounds.maxX, CatBalanceLayout.numeralGap, accuracy: 1e-9)
        expectEqual(CatBalanceLayout.numeralGap, 40)
        expectEqual((blocks[0].bounds.x + blocks[1].bounds.maxX) / 2, 290, accuracy: 1e-9)
        for question in Self.everyQuestion {
            let content = CatBalanceLayout.givenContent(question, geometry: CatBalanceLayout.geometry(tilt: 0))
            switch question.given {
            case .cats(let n): expectEqual(content.count, n)
            case .numeral: expectEqual(content.count, 1)
            case .sum: expectEqual(content.count, 2)
            }
            // The equation, off the pan: 「n = ?」 → 「n = n」; 「a + b = ?」 → 「a + b = s」. A plus only in 加埋's.
            let open = CatBalanceLayout.equation(question, balanced: false)
            let done = CatBalanceLayout.equation(question, balanced: true)
            switch question.given {
            case .cats(let n), .numeral(let n):
                expectEqual(open.text, "\(n) = ?")
                expectEqual(done.text, "\(n) = \(n)")
                expectFalse(open.showsPlus)
            case .sum(let a, let b):
                expectEqual(open.text, "\(a) + \(b) = ?")
                expectEqual(done.text, "\(a) + \(b) = \(a + b)")
                expectTrue(open.showsPlus)
            }
            expectEqual(open.tokens.last, .unknown)
            expectEqual(done.tokens.last, .answer(question.target))
        }
        // The accepted screens: 「7 = ?」 over the left pan while it is down (8.5°), 「1 + 2 = 3」 when level.
        let seven = CatBalanceGenerator.reference(kind: .catBalanceNumber)
        guard let sevenFrame = CatBalanceLayout.equationFrame(seven, tilt: 8.5),
              let sumFrame = CatBalanceLayout.equationFrame(CatBalanceGenerator.reference(kind: .catBalanceAdd), tilt: 0) else {
            preconditionFailure("the accepted screens show the equation")
        }
        expectEqual(sevenFrame.midX, 290, accuracy: 1e-9)
        expectEqual(sevenFrame.y, 126)
        expectEqual(sevenFrame.height, 56)
        expectEqual(sevenFrame.width, 139.64, accuracy: 0.01)
        expectEqual(sumFrame.midX, 290, accuracy: 1e-9)
        expectEqual(sumFrame.width, 200.76, accuracy: 0.01)
        // Every state: the equation never touches the given pan's content (it slides aside when a tall numeral rises
        // into it), the mascot's head, the header, the bubble or either pan; above the given pan's side of the stage.
        // It is always there while the child's pan is not the heavier one (opening, level, the answer).
        var slid = 0, waiting = 0
        for question in Self.everyQuestion {
            for child in 0...10 {
                let tilt = Self.tilt(question, child: child)
                let g = CatBalanceLayout.geometry(tilt: tilt)
                guard let frame = CatBalanceLayout.equationFrame(question, tilt: tilt) else {
                    expectTrue(child > question.target, "\(question.itemID) with \(child) cats keeps its equation")
                    waiting += 1
                    continue
                }
                let shadowed = LineMatchRect(x: frame.x, y: frame.y, width: frame.width,
                                             height: frame.height + CatBalanceLayout.hardShadow)
                for rect in CatBalanceLayout.givenContent(question, geometry: g) {
                    expectTrue(shadowed.gap(to: rect) >= CatBalanceLayout.equationClearance,
                               "\(question.itemID) at \(tilt)°: \(frame) vs \(rect)")
                }
                expectFalse(shadowed.intersects(CatBalanceLayout.mascotHeadKeepOut), "\(question.itemID) mascot")
                expectFalse(shadowed.intersects(CatBalanceLayout.bubbleRect(childSide: question.childSide)))
                expectFalse(shadowed.intersects(g.panRect(.left)) || shadowed.intersects(g.panRect(.right)))
                expectTrue(frame.y >= CatBalanceLayout.headerBottom)
                expectTrue(question.givenSide == .left ? frame.midX < 640 : frame.midX > 640)
                if abs(frame.midX - CatBalanceLayout.equationRestCentreX(question.givenSide)) > 1e-9 { slid += 1 }
            }
        }
        expectTrue(slid > 0, "tall numerals do push the equation aside")
        print("  cat balance layout: no plus on any pan (加埋 = two blocks, 40u apart); off-pan 「n = ?」 / 「a + b = ?」 → answer; accepted positions kept; \(slid) tall-numeral states slide it clear, \(waiting) overweight states wait for the beam")
    }

    // MARK: Numerals, ten-frame, tray, stickers, fulcrum

    func testNumeralBlocksTenFrameTrayAndStickers() {
        // H(n) = 52 + 9(n − 1) (glyph height), T(n) = 6 + ⌈n / 2⌉, 5u ink stroke; widths from Baloo 2 ExtraBold.
        expectEqual((1...10).map { CatBalanceLayout.numeralHeight($0) }, [52, 61, 70, 79, 88, 97, 106, 115, 124, 133])
        expectEqual((1...10).map { CatBalanceLayout.numeralThickness($0) }, [7, 7, 8, 8, 9, 9, 10, 10, 11, 11])
        expectEqual(CatBalanceLayout.numeralStroke, 5)
        var previousArea = 0.0
        for n in 1...10 {
            let width = CatBalanceLayout.numeralWidth(n), height = CatBalanceLayout.numeralHeight(n)
            expectEqual(width, height * CatBalanceLayout.numeralAspect(n), accuracy: 1e-9)
            expectTrue(width * height > previousArea, "bigger number, bigger block")
            previousArea = width * height
            let block = CatBalanceLayout.numeralBlocks([n], panCentreX: 290, surfaceY: 308)[0]
            expectEqual(block.bounds.maxY, 308, accuracy: 1e-9)  // it stands on the pan
            expectEqual(block.glyph.height, height)
            expectEqual(block.bounds.height, height + CatBalanceLayout.numeralThickness(n) + 10, accuracy: 1e-9)
            expectTrue(block.bounds.width <= CatBalanceLayout.panWidth)
        }
        expectTrue(CatBalanceLayout.numeralWidth(10) * 133 > 10 * CatBalanceLayout.numeralWidth(1) * 52, "10 looks over ten times 1")
        // Fixed colours per number from the canvas palette (1 tomato, 2 metro, 7 sunny as on the accepted screens).
        let faces = (1...10).map { CatBalanceLayout.numeralColours($0).face }
        expectEqual(Set(faces).count, 10)
        expectEqual([faces[0], faces[1], faces[6]], [DesignTokens.Palette.tomato, DesignTokens.Palette.metro,
                                                     DesignTokens.Palette.sunny])
        let palette: Set<UInt32> = [DesignTokens.Palette.tomato, DesignTokens.Palette.metro, DesignTokens.Palette.grass,
                                    DesignTokens.Palette.mint, DesignTokens.Palette.blush, DesignTokens.Palette.woodDark,
                                    DesignTokens.Palette.sunny, DesignTokens.Palette.passportBlue, DesignTokens.Palette.road,
                                    DesignTokens.Palette.stampRed]
        expectEqual(Set(faces), palette)
        // 加埋's widest pair still fits on the pan.
        for a in 1...9 {
            for b in 1...(10 - a) {
                let pair = CatBalanceLayout.numeralBlocks([a, b], panCentreX: 290, surfaceY: 308)
                expectTrue(pair[1].bounds.maxX - pair[0].bounds.x <= CatBalanceLayout.panWidth - 18)
            }
        }
        // Ten-frame on a pan: 70 × 48 cells, columns 72 apart, 9u to spare each side; lying cats 66u, tray cats 100u.
        expectEqual(CatBalanceLayout.cellWidth, 70)
        expectEqual(CatBalanceLayout.cellHeight, 48)
        expectEqual(CatBalanceLayout.panCatWidth, 66)
        expectEqual(CatBalanceLayout.trayCatWidth, 100)
        expectEqual(CatBalanceLayout.backRowLift, 26)
        let first = CatBalanceLayout.cellCentreX(0, panCentreX: 990) - 33, last = CatBalanceLayout.cellCentreX(4, panCentreX: 990) + 33
        expectEqual(first, 990 - 186 + 9, accuracy: 1e-9)
        expectEqual(last, 990 + 186 - 9, accuracy: 1e-9)
        // The counter: 10 cells 112 × 62 from (360, 576), two rows of five, inside the 620 × 138 counter at (330, 568).
        for slot in 0..<10 {
            let rect = CatBalanceLayout.traySlotRect(slot)
            expectEqual(rect, LineMatchRect(x: 360 + 112 * Double(slot % 5), y: 576 + 62 * Double(slot / 5), width: 112, height: 62))
            expectTrue(rect.x >= CatBalanceLayout.tray.x && rect.maxX <= CatBalanceLayout.tray.maxX)
            expectEqual(CatBalanceLayout.trayCatBottomCentre(slot), LineMatchPoint(x: rect.x + 56, y: rect.y + 58))
        }
        // Clean stickers placed as the generator places them (cat frame 1000 px wide at (48, 48), outline bottom 554).
        let pan = CatBalanceLayout.lyingCatImageRect(centreX: 846, bottomY: 308, width: 66)
        expectEqual(pan.x, 846 - 33 - 48 * 0.066, accuracy: 1e-9)
        expectEqual(pan.y, 308 + 1 - 602 * 0.066, accuracy: 1e-9)
        expectEqual(pan.width, 1096 * 0.066, accuracy: 1e-9)
        expectEqual(pan.height, 637 * 0.066, accuracy: 1e-9)
        let mascot = CatBalanceLayout.mascotImage
        let s = 372.0 / 1100
        expectEqual(mascot.x, 640 - 363.25 * s - 36 * s, accuracy: 1e-9)
        expectEqual(mascot.y, 164 - 36 * s, accuracy: 1e-9)
        expectEqual(mascot.width, 745 * s, accuracy: 1e-9)
        expectEqual(mascot.height, 1172 * s, accuracy: 1e-9)
        expectEqual(CatBalanceLayout.stickerNames, ["cat-centre-butterfly-clean-sticker", "cat-weight-lying-clean-sticker",
                                                   "cat-weight-lying-clean-sticker-flip"])
        // Header pieces as on 一架一架數 and the accepted screens; the fulcrum: paper, mint once balanced, no 「＝」.
        expectEqual(CatBalanceLayout.headerPrompt, LineMatchRect(x: 40, y: 18, width: 800, height: 92))
        expectEqual(CatBalanceLayout.stampy, LineMatchRect(x: 54, y: 23, width: 82, height: 82))
        expectEqual(CatBalanceLayout.capsule, LineMatchRect(x: 850, y: 30, width: 160, height: 68))
        expectEqual(CatBalanceLayout.ticket, LineMatchRect(x: 1026, y: 27, width: 220, height: 74))
        // 確認 (Carter, 2026-12-06) where the 「冇得錯，唔會扣油」 sign stood: level with the counter, outside the touch area,
        // ≥ 80u from every counter cell (連一連's rule for its buttons), left of the Think Pause tray card (x 248).
        let confirm = CatBalanceLayout.confirm
        expectEqual(confirm, LineMatchRect(x: 40, y: 562, width: 200, height: 150))
        expectEqual(confirm.midY, CatBalanceLayout.tray.midY, accuracy: 1e-9)
        for area in CatBalanceLayout.touchAreas { expectFalse(area.intersects(confirm), "\(area)") }
        for slot in 0..<CatBalanceLayout.traySlotCount {
            expectTrue(confirm.gap(to: CatBalanceLayout.traySlotRect(slot)) >= 80, "counter cell \(slot)")
        }
        expectTrue(confirm.maxX < 248, "left of the Think Pause tray card")
        expectEqual(CatBalanceLayout.knobRadius, 22)
        expectEqual(CatBalanceLayout.knobFill(balanced: false), DesignTokens.Palette.paper)
        expectEqual(CatBalanceLayout.knobFill(balanced: true), DesignTokens.Palette.mint)
        expectNil(CatBalanceLayout.knobLabel(balanced: true))
        expectNil(CatBalanceLayout.knobLabel(balanced: false))
        print("  cat balance layout: H(n) 52…133 step 9, T(n) 7…11, 5u stroke, palette colours; ten-frame 72u columns; counter 2 × 5; clean stickers; mint fulcrum without 「＝」; 確認 bottom left, clear of the touch area and the counter")
    }

    // MARK: Copy (§5.3, §5.4, §6, appendix A)

    func testCopyTraditionalNamesTwoAndLiangAndEnglishPlusEquals() throws {
        let fixture = URL(fileURLWithPath: "Tests/VisaCoreTests/Fixtures/traditional-check/simplified-only.txt")
        let simplified = Set(try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }.joined().filter { !$0.isWhitespace })
        expectTrue(simplified.count > 2000)
        expectTrue(simplified.contains("\u{732B}"), "the fixture lists the Simplified form of 貓")
        let traditional = CatBalanceCopy.allTraditionalLines
        expectTrue(traditional.count > 200)
        for line in traditional {
            expectFalse(line.isEmpty)
            expectFalse(line.contains { simplified.contains($0) }, "Simplified character in \(line)")
            expectTrue(isTraditionalChineseOnly(line), line)
        }
        // The English cards carry no Chinese at all; their prompts are English-only and keyed en.catBalance.* (the
        // per-cat count shares 一架一架數's recorded number keys).
        let english = CatBalanceLines(.english)
        for line in english.allChildFacingLines {
            expectFalse(line.isEmpty)
            expectTrue(line.unicodeScalars.allSatisfy { $0.value < 0x2E80 }, "Chinese on an English card: \(line)")
        }
        var keys = Set<String>()
        for prompt in english.allSpokenPrompts {
            expectEqual(prompt.language, .english)
            expectTrue(prompt.key.hasPrefix("en.catBalance.") || prompt.key.hasPrefix("en.tapCount.number."), prompt.key)
            keys.insert(prompt.key)
        }
        var cantoneseKeys = Set<String>()
        for prompt in CatBalanceLines(.cantonese).allSpokenPrompts {
            expectEqual(prompt.language, .cantonese)
            expectTrue(prompt.key.hasPrefix("catBalance.") || prompt.key.hasPrefix("number."), prompt.key)
            expectFalse(prompt.traditionalChinese.isEmpty, prompt.key)
            // The per-cat count is 一架一架數's Cantonese-only number word (`number.N.yue`, no subtitle by design);
            // every other line carries its English subtitle.
            expectTrue(prompt.key.hasSuffix(".yue") ? prompt == TapCountCopy.number(Int(prompt.key.split(separator: ".")[1]) ?? 0)
                                                    : !prompt.english.isEmpty, prompt.key)
            cantoneseKeys.insert(prompt.key)
        }
        expectTrue(keys.count > 100 && cantoneseKeys.count > 100)
        // Card names (design §6.1) and the English twins named like 一架一架數（英文）.
        expectEqual(CatBalanceCoreTests.all.map(\.parentCardTitle),
                    ["貓貓天平 · 貓對貓", "貓貓天平 · 數字對貓", "貓貓天平 · 加埋",
                     "貓貓天平（英文）· 貓對貓", "貓貓天平（英文）· 數字對貓", "貓貓天平（英文）· 加埋"])
        expectEqual(CatBalanceCoreTests.all.map(\.parentShortLabel),
                    ["貓對貓", "數字對貓", "加埋", "貓對貓（英文）", "數字對貓（英文）", "加埋（英文）"])
        expectEqual(CatBalanceCoreTests.all.map(\.parentCardEnglish),
                    ["Cat Balance · Cats and cats", "Cat Balance · Number and cats", "Cat Balance · Add them up",
                     "Cat Balance in English · Cats and cats", "Cat Balance in English · Number and cats",
                     "Cat Balance in English · Add them up"])
        expectEqual(CatBalanceCoreTests.cantonese.map(\.parentHelpTraditionalChinese),
                    ["擺貓貓上天平，等兩邊一樣重！", "睇吓個數字，擺返一樣咁多隻貓！", "兩個數字加埋，擺返一樣咁多隻貓！"])
        expectEqual(ActivityKind.catBalanceAdd.card.hint, "提示：一隻一隻擺，睇吓天平邊邊低。 / Hint: add one cat at a time and watch which side goes down.")
        expectEqual(ActivityKind.catBalanceAddEnglish.card.hint, "Hint: add one cat at a time and watch which side goes down.")
        // 天平設定 (one panel, six cards).
        expectEqual(CatBalanceCopy.settingsTitle, "天平設定")
        expectEqual([CatBalanceCopy.rangeTitle, CatBalanceCopy.rangeEnglish], ["數字範圍", "Numbers"])
        expectEqual([CatBalanceCopy.countVoiceTitle, CatBalanceCopy.englishTitle, CatBalanceCopy.randomSidesTitle],
                    ["讀數", "加英文", "左右隨機"])
        expectTrue(CatBalanceCopy.countVoiceEnglish.hasPrefix("Count aloud"))
        expectTrue(CatBalanceCopy.englishEnglish.hasPrefix("English word"))
        expectEqual(CatBalanceCopy.randomSidesEnglish, "Random sides")
        expectEqual([CatBalanceCopy.on, CatBalanceCopy.off], [ParentToggleCopy.on, ParentToggleCopy.off])
        expectFalse(traditional.contains { $0.contains("熄") }, "開／關 in parent copy")
        // The accepted screens' lines.
        let seven = CatBalanceQuestion(kind: .catBalanceNumber, given: .numeral(7), givenSide: .left)
        let sum = CatBalanceQuestion(kind: .catBalanceAdd, given: .sum(1, 2), givenSide: .left)
        let cantonese = CatBalanceLines(.cantonese)
        expectEqual(cantonese.intro(seven).traditionalChinese, "呢個係七。擺貓貓上去，等兩邊一樣重！")
        expectEqual(cantonese.intro(sum).traditionalChinese, "一同二加埋。擺貓貓上去，等兩邊一樣重！")
        expectEqual(cantonese.intro(CatBalanceQuestion(kind: .catBalanceCats, given: .cats(3), givenSide: .left)).traditionalChinese,
                    "擺貓貓上去，等兩邊一樣重！")
        expectEqual([seven, sum].map { cantonese.intro($0).key }, ["catBalance.m2.intro.7", "catBalance.m3.intro.1.2"])
        expectEqual(cantonese.familyTitle, "貓貓天平")
        expectEqual(cantonese.capsuleTop, "· 貓貓天平 ·")
        expectEqual([cantonese.modeTitle(.cats), cantonese.modeTitle(.number), cantonese.modeTitle(.add)], ["貓對貓", "數字對貓", "加埋"])
        // 確認 (Carter, 2026-12-06): 「確認」 (U+78BA U+8A8D) over "Confirm" on the Cantonese cards, as 連一連's 完成 over
        // Done; "Confirm" alone on the English ones. The 「冇得錯，唔會扣油」 sign is gone: a wrong 確認 now costs fuel.
        expectEqual(CatBalanceCopy.confirm.unicodeScalars.map(\.value), [0x78BA, 0x8A8D])
        expectEqual(cantonese.confirmButton.title, "確認")
        expectEqual(cantonese.confirmButton.subtitle, "Confirm")
        expectEqual(english.confirmButton.title, "Confirm")
        expectNil(english.confirmButton.subtitle)
        expectEqual([cantonese.confirmLabel, english.confirmLabel], ["確認 / Confirm", "Confirm"])
        expectFalse(cantonese.allChildFacingLines.contains { $0.contains("冇得錯") || $0.contains("扣油") })
        expectFalse(english.allChildFacingLines.contains { $0.contains("Nothing to get wrong") })
        expectTrue(cantonese.allChildFacingLines.contains("確認") && english.allChildFacingLines.contains("Confirm"))
        // The Think Pause card after a wrong 確認: 一架一架數's tray card words, in the card's language.
        expectEqual(cantonese.pauseCard, TapCountLines(.cantonese))
        expectEqual(english.pauseCard, TapCountLines(.english))
        expectTrue(english.allChildFacingLines.contains(english.pauseCard.fuelHalved))
        expectEqual(cantonese.bubble(4, addEnglish: true).digit, "4")
        expectEqual(cantonese.bubble(4, addEnglish: true).word, "four")
        expectNil(cantonese.bubble(4, addEnglish: false).word)
        expectEqual(english.bubble(4, addEnglish: false).word, "four", "the English cards are always English")
        // 兩 before a classifier, 二 when counting or in an equation (appendix A).
        let two = CatBalanceQuestion(kind: .catBalanceNumber, given: .numeral(2), givenSide: .left)
        let twoCats = CatBalanceQuestion(kind: .catBalanceCats, given: .cats(2), givenSide: .left)
        let onePlusOne = CatBalanceQuestion(kind: .catBalanceAdd, given: .sum(1, 1), givenSide: .left)
        let twoPlusOne = CatBalanceQuestion(kind: .catBalanceAdd, given: .sum(2, 1), givenSide: .left)
        expectEqual(cantonese.intro(two).traditionalChinese, "呢個係二。擺貓貓上去，等兩邊一樣重！")
        expectEqual(cantonese.done(two).traditionalChinese, "二，同兩隻貓一樣重！天平平咗喇！")
        expectEqual(cantonese.done(twoCats).traditionalChinese, "兩隻同兩隻，一樣重！天平平咗喇！")
        expectEqual(cantonese.done(onePlusOne).traditionalChinese, "一加一等於二！同兩隻貓一樣重！")
        expectEqual(cantonese.done(sum).traditionalChinese, "一加二等於三！同三隻貓一樣重！")
        expectEqual(cantonese.total(2).traditionalChinese, "兩隻！")
        expectEqual(cantonese.demo(two).traditionalChinese, "二，即係兩個貓掌印：一、二。")
        expectEqual(cantonese.demo(twoPlusOne).traditionalChinese, "兩個貓掌印，加一個貓掌印：一、二、三。")
        expectEqual(cantonese.demo(twoCats).traditionalChinese, "我哋一齊數吓呢邊啲貓：一、二。")
        expectEqual(cantonese.intro(twoPlusOne).traditionalChinese, "二同一加埋。擺貓貓上去，等兩邊一樣重！")
        expectEqual(cantonese.count(2), TapCountCopy.number(2), "the shared recorded count key")
        expectEqual(cantonese.count(2).traditionalChinese, "二")
        expectEqual(cantonese.heavy.traditionalChinese, "呢邊重咗！")
        expectEqual(cantonese.lighter.traditionalChinese, "呢邊高咗，即係輕啲。再擺多隻貓啦！")
        expectEqual(cantonese.heavier.traditionalChinese, "呢邊低咗，即係重咗。攞走一隻貓啦！")
        expectEqual(cantonese.otherSide.traditionalChinese, "呢邊唔使擺，擺去另一邊啦！")
        // English completion lines say plus / equals, as the equation shows + and =.
        expectEqual(english.done(sum).english, "One plus two equals three! The same as three cats!")
        expectEqual(cantonese.done(sum).english, "One plus two equals three! The same as three cats!")
        expectEqual(english.done(seven).english, "Seven equals seven cats! It's balanced!")
        expectEqual(english.done(twoCats).english, "Two equals two! It's balanced!")
        expectEqual(english.intro(seven).english, "This is seven. Put cats on to make both sides the same!")
        expectEqual(english.count(3), TapCountEnglishCopy.number(3), "the shared recorded English count key")
        for question in [seven, sum, two, twoCats, onePlusOne] {
            expectTrue(english.done(question).english.contains("equals"), question.itemID)
            expectFalse(english.done(question).english.contains(" make "), question.itemID)
        }
        print("  cat balance copy: \(traditional.count) Traditional lines (OpenCC fixture), English cards without Chinese; card names, 天平設定, 兩 / 二, plus / equals")
    }
}
