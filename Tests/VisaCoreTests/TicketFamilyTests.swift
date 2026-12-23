import Foundation
import VisaCore

/// 「唔好連住同一款」 (0.43.2 / 95; Carter, 2026-12-09): a child ticket never deals the game family of the ticket dealt just
/// before it while another family is eligible. A family is a parent-card family (`isCatBalanceFamily`, …: the six
/// 貓貓天平 cards are one); every other kind is its own. `LetterTicketDesk.prepare` hashes the same seed over the pool
/// without that family, or over the whole pool when only that family is left. Parent 試玩 never goes through the desk.
final class TicketFamilyTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    private static let catBalance: [ActivityKind] = [.catBalanceCats, .catBalanceNumber, .catBalanceAdd,
                                                     .catBalanceCatsEnglish, .catBalanceNumberEnglish, .catBalanceAddEnglish]

    /// A star's pool after a parent turned `on` on and `off` off, in the assignment's own order (as a ticket gets it).
    private static func pool(_ star: ChildDifficulty, on: [ActivityKind], off: [ActivityKind] = []) -> [ActivityKind] {
        var assignment = MissionGameAssignment.defaults
        for kind in on + off {
            guard case .updated(let next) = assignment.toggling(kind, star: star) else {
                preconditionFailure("toggle \(kind.rawValue)")
            }
            assignment = next
        }
        return assignment.pool(for: star)
    }

    /// One child ticket through a fresh desk; a letter or Hanzi kind deals `board`. Nil when nothing was dealt.
    private static func deal(_ pool: [ActivityKind], avoiding family: String?, seed: String,
                             board: String? = "board") -> ActivityKind? {
        var desk = LetterTicketDesk()
        let outcome: LetterTicketDesk.Outcome<String> = desk.prepare(pool: pool, avoidingFamily: family, seed: seed) { _ in
            board
        }
        guard case .ready(_, let kind, _) = outcome else { return nil }
        return kind
    }

    /// The caller's contract (`AppModel.selectDifficulty`): the remembered family goes to the desk and only `.ready`
    /// remembers the dealt kind's family. One memory for all three stars.
    private struct Sitting {
        var desk = LetterTicketDesk()
        var lastFamily: String?
        var dealt: [ActivityKind] = []

        mutating func ticket(_ pool: [ActivityKind], seed: String, board: String? = "board") -> ActivityKind? {
            let outcome: LetterTicketDesk.Outcome<String> = desk.prepare(pool: pool, avoidingFamily: lastFamily,
                                                                         seed: seed) { _ in board }
            guard case .ready(_, let kind, _) = outcome else { return nil }
            lastFamily = kind.ticketGameFamily
            dealt.append(kind)
            return kind
        }
    }

    private static func repeats(_ kinds: [ActivityKind]) -> Int {
        zip(kinds, kinds.dropFirst()).filter { $0.ticketGameFamily == $1.ticketGameFamily }.count
    }

    // MARK: The family

    func testFamiliesAreTheParentCardFamiliesAndEveryOtherKindAlone() {
        let families: [(id: String, member: (ActivityKind) -> Bool)] = [
            ("lineMatchFamily", { $0.isLineMatchFamily }), ("shapeTraceFamily", { $0.isShapeTraceFamily }),
            ("tapCountFamily", { $0.isTapCountFamily }), ("catBalanceFamily", { $0.isCatBalanceFamily }),
            ("tapLetterFamily", { $0.isTapLetterFamily }), ("tapHanziFamily", { $0.isTapHanziFamily }),
            ("patternFamily", { $0.isPatternFamily }), ("sortFamily", { $0.isSortFamily }),
            // 椰子糖車車迷宮: its three cards (UAT round 1) are one family, as the six 貓貓天平 cards are.
            ("garden-maze", { $0.isGardenMazeFamily }),
            // 椰子糖貼紙拼圖: its three cards (Slice 1) are one family of their own, not the maze's.
            ("sticker-puzzle", { $0.isStickerPuzzleFamily })
        ]
        for kind in ActivityKind.allCases {
            let homes = families.filter { $0.member(kind) }
            expectTrue(homes.count <= 1, "\(kind.rawValue) is in one parent-card family at most")
            expectEqual(kind.ticketGameFamily, homes.first?.id ?? kind.rawValue, kind.rawValue)
        }
        // Two kinds share a family exactly when they are one kind or one parent-card family: no id is reused.
        for a in ActivityKind.allCases {
            for b in ActivityKind.allCases {
                let together = a == b || families.contains { $0.member(a) && $0.member(b) }
                expectEqual(a.ticketGameFamily == b.ticketGameFamily, together, "\(a.rawValue) / \(b.rawValue)")
            }
        }
        expectEqual(Set(ActivityKind.allCases.map(\.ticketGameFamily)).count, 21, "10 parent-card families + 11 single kinds")
        expectEqual(Set([ActivityKind.gardenMazeCarWalk, .gardenMazeFixRoad, .gardenMazeCountDelivery].map(\.ticketGameFamily)),
                    ["garden-maze"])
        expectEqual(Set([ActivityKind.stickerPuzzleBigPieces, .stickerPuzzleMatchNumbers, .stickerPuzzleChallenge]
                        .map(\.ticketGameFamily)), ["sticker-puzzle"])
        // The six 貓貓天平 cards, English twins included, are one family; so are the six 一架一架數 cards, which the weekly
        // charts split (`WeeklyPracticeFamily` is for the charts only).
        expectEqual(Set(Self.catBalance.map(\.ticketGameFamily)), ["catBalanceFamily"])
        expectEqual(ActivityKind.tapCountPickEnglish.ticketGameFamily, ActivityKind.tapCountAll.ticketGameFamily)
        expectTrue(WeeklyPracticeFamily.of(kind: "tapCountPick") != WeeklyPracticeFamily.of(kind: "tapCountAll"))
        // 畫直線・四方 is its own family, not 畫線畫形's; so is each default-on kind.
        expectEqual(ActivityKind.traceOrientedLines.ticketGameFamily, "traceOrientedLines")
        expectTrue(ActivityKind.traceOrientedLines.ticketGameFamily != ActivityKind.traceLines.ticketGameFamily)
        expectEqual(Set(ActivityCatalog.defaultOnKinds.map(\.ticketGameFamily)).count, ActivityCatalog.defaultOnKinds.count)
        print("  ticket family: 10 parent-card families (6 貓貓天平 cards = 1, 3 椰子糖車車迷宮 cards = 1, 3 椰子糖貼紙拼圖 cards = 1) + 11 single kinds, \(ActivityKind.allCases.count) × \(ActivityKind.allCases.count) pairs; not the weekly families")
    }

    // MARK: The deal

    func testTheLastFamilyIsSkippedWhileAnotherIsEligible() {
        let cats: [ActivityKind] = [.catBalanceCats, .catBalanceNumber, .catBalanceCatsEnglish, .catBalanceNumberEnglish]
        let star = Self.pool(.easy, on: cats)
        expectEqual(star.count, 14, "VGA-7: four 貓貓天平 cards among 14")
        let others = star.filter { !$0.isCatBalanceFamily }
        expectEqual(others, ActivityCatalog.defaultOnKinds)
        // Seeds that hash to a 貓貓天平 card on the whole pool (an English twin too) deal from the other cards: the same
        // hash over what is left.
        for (seed, catCard, dealt) in [("ticket-7", ActivityKind.catBalanceCats, ActivityKind.halfMatch),
                                       ("ticket-19", .catBalanceNumberEnglish, .shapeCousin)] {
            expectEqual(ActivityCatalog.kind(forRoundSeed: seed, pool: star), catCard, "\(seed) hashes to a cat card")
            expectEqual(Self.deal(star, avoiding: nil, seed: seed), catCard, seed)
            expectEqual(Self.deal(star, avoiding: "catBalanceFamily", seed: seed), dealt, seed)
            expectEqual(ActivityCatalog.kind(forRoundSeed: seed, pool: others), dealt, seed)
        }
        var wouldRepeat = 0
        for i in 0..<300 {
            let seed = "ticket-\(i)"
            if ActivityCatalog.kind(forRoundSeed: seed, pool: star).isCatBalanceFamily { wouldRepeat += 1 }
            let kind = Self.deal(star, avoiding: "catBalanceFamily", seed: seed)
            expectEqual(kind, ActivityCatalog.kind(forRoundSeed: seed, pool: others), seed)
            expectFalse(kind?.isCatBalanceFamily ?? true, seed)
        }
        expectTrue(wouldRepeat > 50, "the whole pool hashes to a cat card \(wouldRepeat) times in 300")
        // A single kind is skipped the same way; every other card, cats included, stays eligible.
        var afterFindTheSame = Set<ActivityKind>()
        for i in 0..<300 {
            let kind = Self.deal(star, avoiding: ActivityKind.findTheSame.ticketGameFamily, seed: "ticket-\(i)")
            expectTrue(kind != nil && kind != .findTheSame, "ticket-\(i)")
            if let kind { afterFindTheSame.insert(kind) }
        }
        expectEqual(afterFindTheSame, Set(star).subtracting([.findTheSame]))
        print("  ticket family: after a 貓貓天平 card the next ticket is never one (\(wouldRepeat) / 300 seeds would have been), same hash over the rest")
    }

    func testOnlyTheLastFamilyLeftStillDeals() {
        // ★★★ with only the six 貓貓天平 cards on: the family dealt last is dealt again, by the unchanged hash.
        let catsOnly = Self.pool(.challenge, on: Self.catBalance, off: ActivityCatalog.defaultOnKinds)
        expectEqual(catsOnly, Self.catBalance)
        for i in 0..<100 {
            let seed = "ticket-\(i)"
            var desk = LetterTicketDesk()
            let outcome: LetterTicketDesk.Outcome<String> = desk.prepare(pool: catsOnly, avoidingFamily: "catBalanceFamily",
                                                                         seed: seed) { _ in nil }
            guard case .ready(let dealtSeed, let kind, let board) = outcome else {
                expectTrue(false, "\(seed): never unavailable because of the rule")
                continue
            }
            expectEqual(dealtSeed, seed)
            expectEqual(kind, ActivityCatalog.kind(forRoundSeed: seed, pool: catsOnly), seed)
            expectTrue(board == nil)
            expectFalse(desk.unavailable)
            expectEqual(desk.unavailableKinds, [])
        }
        // One card left, or one family of three cards.
        expectEqual(Self.deal([.findTheSame], avoiding: "findTheSame", seed: "ticket-0"), .findTheSame)
        let roads: [ActivityKind] = [.lineMatchGuidedStraight, .lineMatchGuidedBridge, .lineMatch]
        for i in 0..<30 {
            expectEqual(Self.deal(roads, avoiding: "lineMatchFamily", seed: "ticket-\(i)"),
                        ActivityCatalog.kind(forRoundSeed: "ticket-\(i)", pool: roads))
        }
        // A letter card left alone still deals its board.
        var desk = LetterTicketDesk()
        let letter: LetterTicketDesk.Outcome<String> = desk.prepare(pool: [.tapLetterAll], avoidingFamily: "tapLetterFamily",
                                                                    seed: "ticket-1") { _ in "abc" }
        guard case .ready(_, let kind, let board) = letter else { expectTrue(false, "the letter ticket deals"); return }
        expectEqual(kind, .tapLetterAll)
        expectEqual(board, "abc")
        expectFalse(desk.unavailable)
        // A whole sitting on that star: every ticket is dealt.
        var sitting = Sitting()
        for i in 0..<40 { expectTrue(sitting.ticket(catsOnly, seed: "evening-\(i)") != nil, "evening-\(i)") }
        expectEqual(sitting.dealt.count, 40)
        expectTrue(sitting.dealt.allSatisfy(\.isCatBalanceFamily))
        print("  ticket family: only the last family left → dealt anyway (never empty, never unavailable by this rule)")
    }

    func testFamiliesOutsideThePoolChangeNothing() {
        let pool = ActivityCatalog.defaultOnKinds
        let absent = Set(ActivityKind.allCases.filter { !pool.contains($0) }.map(\.ticketGameFamily))
        // 椰子糖貼紙拼圖 (Slice 1) is one more family no default ticket holds.
        expectEqual(absent.count, 11, "8 parent-card families + 畫直線・四方 + 椰子糖車車迷宮 + 椰子糖貼紙拼圖")
        for i in 0..<200 {
            let seed = "ticket-\(i)"
            let today = ActivityCatalog.kind(forRoundSeed: seed, pool: pool)
            expectEqual(Self.deal(pool, avoiding: nil, seed: seed), today, seed)
            for family in absent.sorted() + ["noSuchFamily"] {
                expectEqual(Self.deal(pool, avoiding: family, seed: seed), today, "\(seed) / \(family)")
            }
        }
        // A star holding 貓貓天平 after a ticket from a family it does not hold (一架一架數).
        let star = Self.pool(.medium, on: [.catBalanceAdd, .catBalanceAddEnglish])
        for i in 0..<200 {
            let seed = "ticket-\(i)"
            expectEqual(Self.deal(star, avoiding: "tapCountFamily", seed: seed),
                        ActivityCatalog.kind(forRoundSeed: seed, pool: star), seed)
        }
        print("  ticket family: a family the pool does not hold (or none) deals exactly as before, 200 seeds × 12 families")
    }

    func testSameSeedPoolAndFamilyDealTheSameKind() {
        let star = Self.pool(.easy, on: [.catBalanceCats, .catBalanceNumber, .catBalanceCatsEnglish, .catBalanceNumberEnglish])
        let families: [String?] = [nil] + Set(star.map(\.ticketGameFamily)).sorted().map(Optional.some)
        // A desk that already failed a deal has no say in the pick.
        var used = LetterTicketDesk()
        let failed: LetterTicketDesk.Outcome<String> = used.prepare(pool: [.tapLetterAll], seed: "failed") { _ in nil }
        guard case .unavailable = failed else { expectTrue(false, "the letter deal fails"); return }
        for i in 0..<100 {
            let seed = "ticket-\(i)"
            for family in families {
                let first = Self.deal(star, avoiding: family, seed: seed)
                expectTrue(first != nil, seed)
                expectEqual(Self.deal(star, avoiding: family, seed: seed), first, seed)
                let again: LetterTicketDesk.Outcome<String> = used.prepare(pool: star, avoidingFamily: family,
                                                                           seed: seed) { _ in "board" }
                guard case .ready(_, let kind, _) = again else { expectTrue(false, seed); continue }
                expectEqual(kind, first, seed)
            }
        }
        print("  ticket family: same seed, pool and last family → same kind (fresh or used desk), 100 seeds × \(families.count) families")
    }

    // MARK: A board that fails

    /// Lock 3 with the fallible boards: when the card picked without the last family needs a letter or Hanzi board and
    /// that board fails, the desk deals the whole pool's pick (the ticket before 0.43.2). The rule never makes a ticket
    /// unavailable that the whole pool would have dealt.
    func testABrokenBoardAfterTheSkipGivesWayToTheWholePoolsPick() {
        struct Dealt: Equatable { var kind: ActivityKind?; var tried: [ActivityKind]; var unavailable: [ActivityKind] }
        func ticket(_ pool: [ActivityKind], avoiding family: String?, seed: String,
                    board: @escaping (ActivityKind) -> String?) -> Dealt {
            var desk = LetterTicketDesk()
            var tried: [ActivityKind] = []
            let outcome: LetterTicketDesk.Outcome<String> = desk.prepare(pool: pool, avoidingFamily: family, seed: seed) { kind in
                tried.append(kind)
                return board(kind)
            }
            guard case .ready(_, let kind, _) = outcome else { return Dealt(kind: nil, tried: tried, unavailable: desk.unavailableKinds) }
            return Dealt(kind: kind, tried: tried, unavailable: [])
        }
        let broken: (ActivityKind) -> String? = { _ in nil }
        // 搵相同 and a letter card whose board fails: "ticket-1" picks 搵相同 from the whole pool, "ticket-0" the letter card.
        let pair: [ActivityKind] = [.findTheSame, .tapLetterAll]
        expectEqual(ActivityCatalog.kind(forRoundSeed: "ticket-1", pool: pair), .findTheSame)
        expectEqual(ActivityCatalog.kind(forRoundSeed: "ticket-0", pool: pair), .tapLetterAll)
        expectEqual(ticket(pair, avoiding: "findTheSame", seed: "ticket-1", board: broken),
                    Dealt(kind: .findTheSame, tried: [.tapLetterAll], unavailable: []), "搵相同 again, not unavailable")
        expectEqual(ticket(pair, avoiding: "findTheSame", seed: "ticket-0", board: broken),
                    Dealt(kind: nil, tried: [.tapLetterAll], unavailable: [.tapLetterAll]), "unavailable as before, one try")
        expectEqual(ticket(pair, avoiding: "findTheSame", seed: "ticket-1", board: { _ in "abc" }),
                    Dealt(kind: .tapLetterAll, tried: [.tapLetterAll], unavailable: []), "a working board is dealt")
        // Four 貓貓天平 cards and a 中文字 card whose board fails: after a cat card, every seed deals exactly today's ticket.
        let star = Self.pool(.easy, on: [.catBalanceCats, .catBalanceNumber, .catBalanceCatsEnglish, .catBalanceNumberEnglish,
                                         .tapHanziAll], off: ActivityCatalog.defaultOnKinds)
        expectEqual(star.count, 5)
        var cats = 0
        for i in 0..<300 {
            let seed = "ticket-\(i)"
            let today = ticket(star, avoiding: nil, seed: seed, board: broken)
            let ruled = ticket(star, avoiding: "catBalanceFamily", seed: seed, board: broken)
            expectEqual(ruled.kind, today.kind, seed)
            expectEqual(ruled.unavailable, today.unavailable, seed)
            if ruled.kind?.isCatBalanceFamily == true { cats += 1 }
            expectEqual(ticket(star, avoiding: "catBalanceFamily", seed: seed, board: { _ in "board" }).kind, .tapHanziAll, seed)
        }
        expectTrue(cats > 150, "\(cats) / 300 tickets still deal a cat card")
        // Any family skipped, any boards broken: unavailable only where the whole pool's pick is unavailable too, and
        // with working boards never the skipped family.
        let mixed: [ActivityKind] = [.findTheSame, .countVehicles, .catBalanceCats, .catBalanceNumberEnglish, .tapLetterAll,
                                     .tapLetterWrite, .tapHanziAll, .tapHanziWrite]
        let boards: [(String, (ActivityKind) -> String?)] = [
            ("letters broken", { $0.isTapLetterFamily ? nil : "board" }), ("Hanzi broken", { $0.isTapHanziFamily ? nil : "board" }),
            ("all broken", broken), ("all working", { _ in "board" })]
        for i in 0..<120 {
            let seed = "ticket-\(i)"
            for family in Set(mixed.map(\.ticketGameFamily)).sorted() {
                for (name, board) in boards {
                    let today = ticket(mixed, avoiding: nil, seed: seed, board: board)
                    let ruled = ticket(mixed, avoiding: family, seed: seed, board: board)
                    expectTrue(ruled.kind != nil || today.kind == nil, "\(seed) / \(family) / \(name)")
                    expectTrue(ruled.tried.count <= 2, "\(seed) / \(family) / \(name): at most one more board")
                    if name == "all working" { expectTrue(ruled.kind?.ticketGameFamily != family, "\(seed) / \(family)") }
                }
            }
        }
        print("  ticket family: a broken letter / Hanzi board after the skip gives way to the whole pool's pick (\(cats) / 300 cat tickets); never unavailable where today's ticket deals")
    }

    // MARK: A sitting

    func testASittingNeverDealsOneFamilyTwiceInARow() {
        let stars = [Self.pool(.easy, on: [.catBalanceCats, .catBalanceNumber, .catBalanceCatsEnglish, .catBalanceNumberEnglish]),
                     Self.pool(.medium, on: [.catBalanceNumber, .catBalanceAdd, .catBalanceNumberEnglish, .catBalanceAddEnglish]),
                     Self.pool(.challenge, on: [.catBalanceCats, .catBalanceAdd, .catBalanceCatsEnglish, .catBalanceAddEnglish])]
        var sitting = Sitting()
        var before: [ActivityKind] = []
        for i in 0..<300 {
            let seed = "evening-\(i)"
            expectTrue(sitting.ticket(stars[i % 3], seed: seed) != nil, seed)
            before.append(ActivityCatalog.kind(forRoundSeed: seed, pool: stars[i % 3]))
        }
        expectTrue(Self.repeats(before) > 0, "the same tickets before 0.43.2 deal one family twice in a row")
        expectEqual(Self.repeats(sitting.dealt), 0)
        expectEqual(Set(sitting.dealt.map(\.ticketGameFamily)), Set(stars.joined().map(\.ticketGameFamily)), "every family still comes up")
        // A failed letter deal remembers nothing: the next ticket still skips the family dealt before it.
        let pool: [ActivityKind] = [.findTheSame, .tapLetterAll]
        var letters = Sitting()
        expectEqual(letters.ticket(pool, seed: "ticket-1"), .findTheSame)
        expectEqual(letters.ticket(pool, seed: "ticket-0", board: nil), nil)
        expectTrue(letters.desk.unavailable)
        expectEqual(letters.lastFamily, "findTheSame")
        expectTrue(letters.desk.recover(.parentEntered))
        expectEqual(ActivityCatalog.kind(forRoundSeed: "ticket-3", pool: pool), .findTheSame)
        expectEqual(letters.ticket(pool, seed: "ticket-3"), .tapLetterAll)
        expectEqual(letters.ticket(pool, seed: "ticket-0"), .findTheSame)
        print("  ticket family: 300 tickets over ★ / ★★ / ★★★ → no family twice in a row (\(Self.repeats(before)) before); a failed deal keeps the memory")
    }

    // MARK: The app wiring (source guards: SwiftUI / AppKit are not built on this box)

    private func source(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// The declaration that starts with `signature`, up to its matching brace.
    private func body(of signature: String, in text: String) -> String {
        guard let start = text.range(of: signature) else { return "" }
        var depth = 0
        var seenBrace = false
        var index = start.lowerBound
        while index < text.endIndex {
            let character = text[index]
            if character == "{" { depth += 1; seenBrace = true }
            if character == "}" {
                depth -= 1
                if seenBrace, depth == 0 { return String(text[start.lowerBound...index]) }
            }
            index = text.index(after: index)
        }
        return ""
    }

    private func count(_ needle: String, in text: String) -> Int { text.components(separatedBy: needle).count - 1 }

    private static let declaration = "    private var lastDealtTicketFamily: String?\n"
    private static let call = "desk.prepare(pool: pool, filtered: assigned.filter { !pool.contains($0) }, "
        + "avoidingFamily: lastDealtTicketFamily, seed: ticketSeed)"
    private static let ready = "guard case .ready(let seed, let kind, let preparedLetterBoard) = outcome else {"
    private static let remember = "        lastDealtTicketFamily = kind.ticketGameFamily\n"

    /// `AppModel`: one family in memory; the child ticket hands it to the desk and remembers the dealt kind's family
    /// only on `.ready`. Nothing else (the round reset, 試玩, a failed deal) reads or writes it.
    private func memoryContract(_ model: String) -> [(String, Bool)] {
        let select = body(of: "func selectDifficulty(stars: Int)", in: model)
        let parts = select.components(separatedBy: Self.ready)
        let afterReady = parts.count == 2 ? parts[1] : ""
        let elseEnd = afterReady.range(of: "\n        }\n")
        let unavailable = elseEnd.map { String(afterReady[..<$0.lowerBound]) } ?? ""
        let readyPath = elseEnd.map { String(afterReady[$0.upperBound...]) } ?? ""
        return [("declared once, in memory", count(Self.declaration, in: model) == 1),
                ("the child ticket hands it to the desk", count(Self.call, in: parts.first ?? "") == 1),
                ("remembered on `.ready`, from the dealt kind", count(Self.remember, in: readyPath) == 1),
                ("a failed deal leaves it", !unavailable.isEmpty && !unavailable.contains("lastDealtTicketFamily")),
                ("the round reset keeps it", !body(of: "private func resetTaskRound()", in: model).contains("lastDealtTicketFamily")),
                ("試玩 never reads or writes it",
                 !body(of: "func startPlaytest(kind: ActivityKind)", in: model).contains("lastDealtTicketFamily")),
                ("declared, handed over, remembered: nothing else", count("lastDealtTicketFamily", in: model) == 3)]
    }

    func testAppRemembersTheFamilyOnlyForAChildTicket() throws {
        let model = try source("Sources/VisaGames/AppDelegate.swift")
        for (name, holds) in memoryContract(model) { expectTrue(holds, name) }
        // 試玩 picks its kind itself and never goes through the desk.
        expectFalse(body(of: "func startPlaytest(kind: ActivityKind)", in: model).contains("desk.prepare("))
        expectEqual(count("desk.prepare(", in: model), 1)
        let select = body(of: "func selectDifficulty(stars: Int)", in: model)
        let reset = body(of: "private func resetTaskRound()", in: model)
        let playtest = body(of: "func startPlaytest(kind: ActivityKind)", in: model)
        let controls: [(String, String, [(String, String)])] = [
            ("the desk is not told", select, [(", avoidingFamily: lastDealtTicketFamily", "")]),
            ("the desk is told nothing", select, [("avoidingFamily: lastDealtTicketFamily,", "avoidingFamily: nil,")]),
            ("remembered before the deal", select,
             [(Self.remember, ""), ("        var desk = letterTicketDesk\n",
                                    "        lastDealtTicketFamily = pool.first?.ticketGameFamily\n        var desk = letterTicketDesk\n")]),
            ("remembered as the kind", select, [("lastDealtTicketFamily = kind.ticketGameFamily", "lastDealtTicketFamily = kind.rawValue")]),
            ("cleared by a failed deal", select,
             [("            return\n        }\n        guideVoice.stop()",
               "            lastDealtTicketFamily = nil\n            return\n        }\n        guideVoice.stop()")]),
            ("cleared by the round reset", reset,
             [("        taskRoundOpen = false\n", "        taskRoundOpen = false\n        lastDealtTicketFamily = nil\n")]),
            ("written by 試玩", playtest,
             [("        playtestChoiceDealSeed = UUID().uuidString\n",
               "        playtestChoiceDealSeed = UUID().uuidString\n        lastDealtTicketFamily = kind.ticketGameFamily\n")]),
            ("published", model, [(Self.declaration, "    @Published private(set) var lastDealtTicketFamily: String?\n")])
        ]
        for (name, text, edits) in controls {
            expectFalse(text.isEmpty, name)
            var copy = text
            for (anchor, replacement) in edits {
                expectEqual(count(anchor, in: copy), 1, "\(name): its anchor occurs once")
                copy = copy.replacingOccurrences(of: anchor, with: replacement)
            }
            let edited = model.replacingOccurrences(of: text, with: copy)
            expectFalse(copy == text || memoryContract(edited).allSatisfy { $0.1 }, "\(name): the contract rejects the edit")
        }
        print("  ticket family: AppModel hands the last family to the desk, remembers it on `.ready` only; reset, 試玩 and a failed deal leave it; \(controls.count) in-memory controls rejected")
    }
}
