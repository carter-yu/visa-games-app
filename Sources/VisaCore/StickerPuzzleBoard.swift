import Foundation

// 椰子糖貼紙拼圖 (design §5.1, §5.2): one dealt round on the model clock. Drag only (Carter's lock): a press that never
// moves only peeks (the sticker bobs and Stampy says its number), only a drop can place. A sticker let go near its own
// space snaps in; over another empty space it moves onto it, wobbles and floats home by 1.2 s (practice: never a miss);
// anywhere else it floats home silently. A tap on an empty space says its number when 貼紙設定 allows it. The view runs
// drops and peeks on a local copy and hands it to the model, which keeps only a board that grew from its own
// (`isSuccessor`), so the round finishes once. Nothing here touches the minutes.

/// What letting a sticker go did.
public enum StickerDropOutcome: Sendable, Equatable {
    /// It snapped into its own space (placed is final).
    case placed(piece: Int)
    /// Its middle was over another empty space: it moves onto it, wobbles and floats home (never a miss).
    case wrongSlot(piece: Int, slot: Int)
    /// Anywhere else (outside the outline, on a placed sticker, in the tray, off the board): it floats home silently.
    case returned(piece: Int)
    /// Not a sticker in view, or the round is complete.
    case ignored
}

public struct StickerDropRecord: Sendable, Equatable {
    public let piece: Int
    public let outcome: StickerDropOutcome
    public let at: Double

    public init(piece: Int, outcome: StickerDropOutcome, at: Double) {
        self.piece = piece
        self.outcome = outcome
        self.at = at
    }
}

/// A press that never moved: on a tray sticker (it bobs and says its number) or on an empty space (it says its number).
public struct StickerPeek: Sendable, Equatable {
    public let piece: Int
    public let isSlot: Bool
    public let at: Double

    public init(piece: Int, isSlot: Bool, at: Double) {
        self.piece = piece
        self.isSlot = isSlot
        self.at = at
    }
}

public struct StickerPuzzleBoard: Sendable, Equatable {
    public static let wrongSeconds = StickerPuzzleLayout.wrongSeconds
    public static let returnSeconds = StickerPuzzleLayout.returnSeconds
    public static let snapSeconds = StickerPuzzleLayout.snapSeconds

    public let question: StickerPuzzleQuestion
    /// Placed pieces in order, and when each snapped (the board's clock).
    public private(set) var placed: [Int] = []
    public private(set) var placedTimes: [Double] = []
    /// The visible cells and the waiting stack.
    public private(set) var tray: StickerTray
    /// Every real drop (placed, wrong space, returned) and every peek, in order.
    public private(set) var drops: [StickerDropRecord] = []
    public private(set) var peeks: [StickerPeek] = []

    public init(question: StickerPuzzleQuestion) {
        self.question = question
        tray = StickerTray(order: question.trayOrder, numbers: question.numbers)
    }

    public var isComplete: Bool { question.pieceCount > 0 && placed.count == question.pieceCount }

    /// When the last sticker snapped in (the celebration's clock starts here).
    public var completedAt: Double? { isComplete ? placedTimes.last : nil }

    public var piecesLeft: Int { question.pieceCount - placed.count }

    public func isPlaced(_ piece: Int) -> Bool { placed.contains(piece) }

    /// The latest drop or peek (the coach's quiet time runs from here).
    public var lastActivityAt: Double? {
        [drops.last?.at, peeks.last?.at].compactMap { $0 }.max()
    }

    /// The empty space under a stage point, other than `piece`'s own.
    public func emptySlot(at point: LineMatchPoint, excluding piece: Int) -> Int? {
        guard let slot = question.slot(at: point), slot != piece, !isPlaced(slot) else { return nil }
        return slot
    }

    /// Lets go of tray sticker `piece` with its centroid at `point` (stage). Only a sticker in view can be dropped.
    @discardableResult
    public mutating func drop(piece: Int, centroidAt point: LineMatchPoint, now: Double) -> StickerDropOutcome {
        guard !isComplete, question.partition.pieces.indices.contains(piece), !isPlaced(piece),
              tray.cell(of: piece) != nil else { return .ignored }
        let outcome: StickerDropOutcome
        if StickerPuzzleLayout.snaps(centroid: point, piece: piece, question: question) {
            placed.append(piece)
            placedTimes.append(now)
            tray.take(piece)
            outcome = .placed(piece: piece)
        } else if let slot = emptySlot(at: point, excluding: piece) {
            outcome = .wrongSlot(piece: piece, slot: slot)
        } else {
            outcome = .returned(piece: piece)
        }
        drops.append(StickerDropRecord(piece: piece, outcome: outcome, at: now))
        return outcome
    }

    /// Drag only: a press on a tray sticker that never moved peeks (it bobs, Stampy says its number). It never places.
    @discardableResult
    public mutating func peek(piece: Int, now: Double) -> Bool {
        guard !isComplete, tray.cell(of: piece) != nil else { return false }
        peeks.append(StickerPeek(piece: piece, isSlot: false, at: now))
        return true
    }

    /// A tap on an empty space: it pulses and Stampy says its number, when 貼紙設定 allows it (on by default).
    @discardableResult
    public mutating func peekSlot(_ piece: Int, now: Double) -> Bool {
        guard question.slotTapReadsNumber, !isComplete, question.partition.pieces.indices.contains(piece),
              !isPlaced(piece) else { return false }
        peeks.append(StickerPeek(piece: piece, isSlot: true, at: now))
        return true
    }

    /// How many times `piece` was let go over a wrong space.
    public func wrongDrops(of piece: Int) -> Int {
        drops.filter { if case .wrongSlot(piece, _) = $0.outcome { return true } else { return false } }.count
    }

    /// The latest wrong drop while it still wobbles home (`wrongSeconds`), if any.
    public func wobbling(now: Double) -> StickerDropRecord? {
        guard let last = drops.last(where: { if case .wrongSlot = $0.outcome { return true } else { return false } }),
              now >= last.at, now < last.at + Self.wrongSeconds else { return nil }
        return last
    }

    /// `piece` is still flying home after its last drop (it cannot be taken mid-air).
    public func inFlight(_ piece: Int, now: Double) -> Bool {
        guard let last = drops.last(where: { $0.piece == piece }), now >= last.at else { return false }
        switch last.outcome {
        case .wrongSlot: return now < last.at + Self.wrongSeconds
        case .returned: return now < last.at + Self.returnSeconds
        case .placed, .ignored: return false
        }
    }

    // MARK: Successor rule and records

    /// Only a board that grew from `older` on the same round: placed, drops and peeks only ever grow.
    public func isSuccessor(of older: StickerPuzzleBoard) -> Bool {
        question == older.question && placed.starts(with: older.placed) && placedTimes.starts(with: older.placedTimes)
            && drops.starts(with: older.drops) && peeks.starts(with: older.peeks)
    }

    /// Pieces placed on their very first drop.
    public var firstTryPieces: Int {
        placed.filter { piece in drops.first { $0.piece == piece }?.outcome == .placed(piece: piece) }.count
    }

    /// `round_result` extras: practice exposure (never mastery evidence), no field like a miss.
    public var resultFields: [String: PerfValue] {
        let wrong = drops.filter { if case .wrongSlot = $0.outcome { return true } else { return false } }.count
        let returned = drops.filter { if case .returned = $0.outcome { return true } else { return false } }.count
        let helped = question.partition.pieces.indices.filter { wrongDrops(of: $0) >= StickerPuzzleCoach.helpAfterWrongDrops }
        return [
            "practice": .string(StickerPuzzleFacts.practice),
            "card": .string(question.card.code),
            "scene": .string(question.sceneID),
            "variant": .string(question.variantID),
            "pieces": .int(question.pieceCount),
            "placed": .int(placed.count),
            "drops": .int(drops.count),
            "wrong_drops": .int(wrong),
            "returned_drops": .int(returned),
            "first_try_pieces": .int(firstTryPieces),
            "peeks": .int(peeks.filter { !$0.isSlot }.count),
            "slot_taps": .int(peeks.filter(\.isSlot).count),
            "help_lines": .int(helped.count),
            "english": .bool(question.englishNumbers)
        ]
    }
}
