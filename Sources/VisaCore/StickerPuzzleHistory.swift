import Foundation

// 椰子糖貼紙拼圖 (design §2.3, §2.4): 「輪廓要每次唔同」. One shuffle bag shared by the three sticker cards (the freshness
// is the child's, across cards): every scene of the catalog is dealt once before any comes back, never the same scene
// twice in a row (also across a bag's end, a relaunch and a 試玩); each scene's variant is never the one shown last time;
// a returning scene must be cut differently. Picking uniformly among the scenes not dealt yet in this round of the bag is
// a shuffle bag drawn without replacement that survives catalog edits (a scene added or removed between versions simply
// joins or leaves the bag), and keeps every deal a pure function of (seed, history, catalog). Saved in UserDefaults
// (`StickerPuzzleHistoryStore`), never the reward snapshot.

public struct StickerPuzzleHistory: Sendable, Equatable {
    /// A returning scene's cut is fresh when its centroids moved this far on average (stage units), or its count changed.
    public static let freshDistance = 45.0

    /// Scenes dealt in the current round of the bag, oldest first (a finished round is emptied).
    public private(set) var cycle: [String]
    /// The last scene dealt: never dealt twice in a row.
    public private(set) var lastScene: String?
    /// Per scene, the variant shown last time (never twice in a row for that scene).
    public private(set) var lastVariant: [String: String]
    /// Per scene, the last cut (a returning scene must be cut differently).
    public private(set) var lastCut: [String: StickerCutDigest]

    public init(cycle: [String] = [], lastScene: String? = nil, lastVariant: [String: String] = [:],
                lastCut: [String: StickerCutDigest] = [:]) {
        self.cycle = cycle
        self.lastScene = lastScene
        self.lastVariant = lastVariant
        self.lastCut = lastCut
    }

    /// Scenes not yet dealt in this round of the bag (all of them once every one has been), never the last one while
    /// another is left. Never empty for a non-empty catalog; ids no longer in the catalog are ignored.
    public func sceneCandidates(in catalog: StickerSceneCatalog) -> [String] {
        let all = catalog.sceneIDs
        var left = all.filter { !cycle.contains($0) }
        if left.isEmpty { left = all }
        if left.count > 1, let last = lastScene { left.removeAll { $0 == last } }
        return left.isEmpty ? all : left
    }

    /// The scene's variants without the one shown last time (all of them when it has only one).
    public func variantCandidates(for scene: StickerScene) -> [String] {
        let all = scene.variantIDs
        guard all.count > 1, let last = lastVariant[scene.id] else { return all }
        let left = all.filter { $0 != last }
        return left.isEmpty ? all : left
    }

    /// True when `digest` differs enough from the scene's last cut: another piece count, or a mean distance of at least
    /// `freshDistance` stage units from each new centroid to the nearest old one.
    public func isFresh(_ digest: StickerCutDigest, scene: String, boardScale: Double) -> Bool {
        guard let last = lastCut[scene], last.pieceCount == digest.pieceCount, boardScale > 0 else { return true }
        return digest.meanNearestDistance(to: last) >= Self.freshDistance / boardScale
    }

    /// A round was dealt: its scene leaves the bag (a finished round starts again), its variant and cut are remembered.
    public mutating func note(_ question: StickerPuzzleQuestion, catalog: StickerSceneCatalog) {
        let all = catalog.sceneIDs
        var round = cycle.filter { $0 != question.sceneID && all.contains($0) }
        round.append(question.sceneID)
        cycle = Set(round).isSuperset(of: all) ? [] : round
        lastScene = question.sceneID
        lastVariant[question.sceneID] = question.variantID
        lastCut[question.sceneID] = question.digest
    }
}

/// `VisaGames.stickerPuzzleHistory.v1` in UserDefaults: missing or corrupt data gives an empty history, field by field;
/// ids no longer in the catalog are dropped at deal time. A failed save never blocks the child (the history stays in
/// memory).
public struct StickerPuzzleHistoryStore {
    public static let key = "VisaGames.stickerPuzzleHistory.v1"
    public let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> StickerPuzzleHistory {
        guard let data = defaults.data(forKey: Self.key) else { return StickerPuzzleHistory() }
        return Self.decode(data)
    }

    public func save(_ history: StickerPuzzleHistory) {
        defaults.set(Self.encode(history), forKey: Self.key)
    }

    /// JSON numbers come back as NSNumber on both platforms (read through it, never `as? Double`).
    private static func number(_ value: Any?) -> Double? {
        guard let double = (value as? NSNumber)?.doubleValue, double.isFinite else { return nil }
        return double
    }

    public static func decode(_ data: Data) -> StickerPuzzleHistory {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return StickerPuzzleHistory()
        }
        let cycle = ((object["cycle"] as? [Any]) ?? []).compactMap { $0 as? String }
        let lastScene = object["lastScene"] as? String
        var lastVariant: [String: String] = [:]
        for (scene, value) in (object["lastVariant"] as? [String: Any]) ?? [:] {
            if let variant = value as? String { lastVariant[scene] = variant }
        }
        var lastCut: [String: StickerCutDigest] = [:]
        for (scene, value) in (object["lastCut"] as? [String: Any]) ?? [:] {
            guard let cut = value as? [String: Any], let pieces = number(cut["pieces"]), pieces >= 1, pieces <= 64,
                  let pairs = cut["centroids"] as? [Any] else { continue }
            let centroids = pairs.compactMap { pair -> StickerPoint? in
                guard let values = pair as? [Any], values.count == 2, let x = number(values[0]), let y = number(values[1])
                else { return nil }
                return StickerPoint(x: x, y: y)
            }
            guard centroids.count == pairs.count, centroids.count == Int(pieces) else { continue }
            lastCut[scene] = StickerCutDigest(pieceCount: Int(pieces), centroids: centroids)
        }
        return StickerPuzzleHistory(cycle: cycle, lastScene: lastScene, lastVariant: lastVariant, lastCut: lastCut)
    }

    public static func encode(_ history: StickerPuzzleHistory) -> Data {
        var cuts: [String: Any] = [:]
        for (scene, digest) in history.lastCut {
            cuts[scene] = ["pieces": digest.pieceCount, "centroids": digest.centroids.map { [$0.x, $0.y] }] as [String: Any]
        }
        var object: [String: Any] = ["cycle": history.cycle, "lastVariant": history.lastVariant, "lastCut": cuts]
        if let scene = history.lastScene { object["lastScene"] = scene }
        return (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])) ?? Data()
    }
}
