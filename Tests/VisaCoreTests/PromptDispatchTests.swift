import Foundation
import VisaCore

/// Prompt-dispatch design §7.3: source contracts only. These checks do not compile or run AppModel,
/// exercise speech, or establish native entry/replay behavior. The literal oracle was transcribed from
/// both original entry switches before their extraction; keep its facts when adapting the source reader.
final class PromptDispatchTests {
    private enum Route {
        case generic(String, String)
        case special(String)
        case silent

        var path: String {
            switch self {
            case .generic: return "generic"
            case .special: return "special"
            case .silent: return "silent"
            }
        }

        var fingerprint: [String] {
            switch self {
            case let .generic(source, key): return [path, source.filter { !$0.isWhitespace }, key]
            case let .special(call): return [path, call.filter { !$0.isWhitespace }]
            case .silent: return [path]
            }
        }
    }

    private struct Expected {
        let kind: String
        let child: Route
        let playtest: Route

        init(_ kind: String, _ child: Route, _ playtest: Route) {
            self.kind = kind
            self.child = child
            self.playtest = playtest
        }
    }

    /// Independent 32 × 2 oracle, read from BOTH original switches, not derived from either lane or
    /// the merged helper, plus the two cells of each later kind (0.43.0: the six 貓貓天平 cards, one
    /// lane-aware special route; 椰子糖車車迷宮's three cards, one more; 椰子糖貼紙拼圖's three cards, one more). Each lane now has 17
    /// generic, 24 special and 3 silent kinds. A future
    /// kind adds its two cells here; the domain and totals below are checked from these explicit rows.
    private static let legacy: [Expected] = [
        Expected("twoPictureChoose", .generic("twoPictureQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("twoPictureQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("findTheSame", .generic("findSameQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("playtestFindSameQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("countVehicles", .generic("countQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("playtestCountQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("sequenceShortToLong", .generic("sequenceQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("sequenceQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("halfMatch", .generic("halfMatchQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("halfMatchQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("shapeCousin", .generic("shapeCousinQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("shapeCousinQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("capacityCompare", .generic("capacityCompareQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("capacityCompareQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("moreFewer", .generic("moreFewerQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("moreFewerQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("shadowMatch", .generic("shadowMatchQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("shadowMatchQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("emptyBay", .generic("emptyBayQuestion", #"activity.\(kind.rawValue)"#),
                 .generic("emptyBayQuestion", #"playtest.\(kind.rawValue)"#)),
        Expected("lineMatch", .generic("lineMatchBoard.question", #"activity.\(kind.rawValue)"#),
                 .generic("playtestLineMatchBoard.question", #"playtest.\(kind.rawValue)"#)),
        Expected("lineMatchGuidedStraight", .generic("lineMatchBoard.question", #"activity.\(kind.rawValue)"#),
                 .generic("playtestLineMatchBoard.question", #"playtest.\(kind.rawValue)"#)),
        Expected("lineMatchGuidedBridge", .generic("lineMatchBoard.question", #"activity.\(kind.rawValue)"#),
                 .generic("playtestLineMatchBoard.question", #"playtest.\(kind.rawValue)"#)),
        Expected("traceLines", .generic("shapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)", #"activity.\(kind.rawValue)"#),
                 .generic("playtestShapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)", #"playtest.\(kind.rawValue)"#)),
        Expected("traceShapesDotted", .generic("shapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)", #"activity.\(kind.rawValue)"#),
                 .generic("playtestShapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)", #"playtest.\(kind.rawValue)"#)),
        Expected("traceShapesArrows", .generic("shapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)", #"activity.\(kind.rawValue)"#),
                 .generic("playtestShapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)", #"playtest.\(kind.rawValue)"#)),
        Expected("traceShapesFree", .generic("shapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)", #"activity.\(kind.rawValue)"#),
                 .generic("playtestShapeTraceBoard?.question ?? ShapeTraceGenerator.reference(kind: kind)", #"playtest.\(kind.rawValue)"#)),
        Expected("tapCountAll", .special("speakTapCountPrompt()"), .special("speakTapCountPrompt()")),
        Expected("tapCountTrace", .special("speakTapCountPrompt()"), .special("speakTapCountPrompt()")),
        Expected("tapCountPick", .special("speakTapCountPrompt()"), .special("speakTapCountPrompt()")),
        Expected("tapCountAllEnglish", .special("speakTapCountPrompt()"), .special("speakTapCountPrompt()")),
        Expected("tapCountTraceEnglish", .special("speakTapCountPrompt()"), .special("speakTapCountPrompt()")),
        Expected("tapCountPickEnglish", .special("speakTapCountPrompt()"), .special("speakTapCountPrompt()")),
        Expected("tapLetterAll", .special("speakTapLetterPrompt()"), .special("speakTapLetterPrompt()")),
        Expected("tapLetterWrite", .special("speakTapLetterPrompt()"), .special("speakTapLetterPrompt()")),
        Expected("tapHanziAll", .special("speakTapHanziPrompt()"), .special("speakTapHanziPrompt()")),
        Expected("tapHanziWrite", .special("speakTapHanziPrompt()"), .special("speakTapHanziPrompt()")),
        Expected("patternNext", .silent, .silent),
        Expected("patternMake", .silent, .silent),
        Expected("oddOneOut", .special("speakOddOneOutPrompt()"), .special("speakOddOneOutPrompt()")),
        Expected("sortGarages", .silent, .silent),
        Expected("traceOrientedLines", .special("speakOrientedLinePrompt(playtest: false)"),
                 .special("speakOrientedLinePrompt(playtest: true)")),
        Expected("catBalanceCats", .special("speakCatBalancePrompt(playtest: false)"),
                 .special("speakCatBalancePrompt(playtest: true)")),
        Expected("catBalanceNumber", .special("speakCatBalancePrompt(playtest: false)"),
                 .special("speakCatBalancePrompt(playtest: true)")),
        Expected("catBalanceAdd", .special("speakCatBalancePrompt(playtest: false)"),
                 .special("speakCatBalancePrompt(playtest: true)")),
        Expected("catBalanceCatsEnglish", .special("speakCatBalancePrompt(playtest: false)"),
                 .special("speakCatBalancePrompt(playtest: true)")),
        Expected("catBalanceNumberEnglish", .special("speakCatBalancePrompt(playtest: false)"),
                 .special("speakCatBalancePrompt(playtest: true)")),
        Expected("catBalanceAddEnglish", .special("speakCatBalancePrompt(playtest: false)"),
                 .special("speakCatBalancePrompt(playtest: true)")),
        // 椰子糖車車迷宮 (ADR 0027): one lane-aware special route, shared by its three cards (UAT round 1).
        Expected("gardenMazeCarWalk", .special("speakGardenMazePrompt(playtest: false)"),
                 .special("speakGardenMazePrompt(playtest: true)")),
        Expected("gardenMazeFixRoad", .special("speakGardenMazePrompt(playtest: false)"),
                 .special("speakGardenMazePrompt(playtest: true)")),
        Expected("gardenMazeCountDelivery", .special("speakGardenMazePrompt(playtest: false)"),
                 .special("speakGardenMazePrompt(playtest: true)")),
        // 椰子糖貼紙拼圖 (Slice 1): one lane-aware special route, shared by its three cards.
        Expected("stickerPuzzleBigPieces", .special("speakStickerPuzzlePrompt(playtest: false)"),
                 .special("speakStickerPuzzlePrompt(playtest: true)")),
        Expected("stickerPuzzleMatchNumbers", .special("speakStickerPuzzlePrompt(playtest: false)"),
                 .special("speakStickerPuzzlePrompt(playtest: true)")),
        Expected("stickerPuzzleChallenge", .special("speakStickerPuzzlePrompt(playtest: false)"),
                 .special("speakStickerPuzzlePrompt(playtest: true)"))
    ]

    func testFrozenRoutingMatrix() throws {
        let model = try source()
        let kinds = Self.legacy.map(\.kind)
        expectEqual(Set(kinds).count, kinds.count, "the oracle has no duplicate kind")
        expectEqual(kinds, ActivityKind.allCases.map(\.rawValue), "the frozen oracle covers the enum in order")
        for playtest in [false, true] {
            let routes = mergedRoutes(model, playtest: playtest)
            expectEqual(routes?.keys.sorted(), kinds.sorted(), "one source route per kind")
            for row in Self.legacy {
                let expected = playtest ? row.playtest : row.child
                expectEqual(routes?[row.kind]?.fingerprint, expected.fingerprint,
                            "\(row.kind), playtest=\(playtest): source, delegate/silence and key")
            }
            for path in ["generic", "special", "silent"] {
                let expected = Self.legacy.filter { (playtest ? $0.playtest : $0.child).path == path }.count
                expectEqual(routes?.values.filter { $0.path == path }.count, expected, "\(path) path total")
            }
        }
        let totals = ["generic", "special", "silent"].map { path in
            "\(Self.legacy.filter { $0.child.path == path }.count) \(path)"
        }.joined(separator: " / ")
        print("  Prompt dispatch: frozen \(kinds.count) × 2 source/action/key cells; \(totals) in each lane (source text, not runtime)")
    }

    func testGuardedWrappersAndOnlyTwoCallers() throws {
        let model = try source()
        let child = body(of: "func speakEntryPrompt()", in: model)
        let playtest = body(of: "func speakPlaytestPrompt()", in: model)
        let childControls: [Control] = [
            ("child mode guard removed", [("session.mode == .lock, ", "")]),
            ("child round guard removed", [("taskRoundOpen, ", "")]),
            ("child gets playtest kind", [("activeActivityKind", "playtestKind")]),
            ("child forwards true", [("playtest: false", "playtest: true")]),
            ("child retains a kind switch", [("dispatchSpokenPrompt(kind: kind, playtest: false)",
                "switch kind { default: dispatchSpokenPrompt(kind: kind, playtest: false) }")]),
            ("unguarded call before child guard", [("guard session.mode",
                "dispatchSpokenPrompt(kind: .twoPictureChoose, playtest: false)\n        guard session.mode")])]
        checkControls("child wrapper", child, childControls) { self.wrapperLane($0, entryPlaytest: false) == false }
        let playtestControls: [Control] = [
            ("playtest mode guard removed", [("isParentPlaytest, ", "")]),
            ("playtest gets child kind", [("playtestKind", "activeActivityKind")]),
            ("playtest forwards false", [("playtest: true", "playtest: false")])]
        checkControls("playtest wrapper", playtest, playtestControls) { self.wrapperLane($0, entryPlaytest: true) == true }
        let thirdCall = "\nextension AppModel {\n    private func extraPromptCaller() {\n"
            + "        dispatchSpokenPrompt(kind: .twoPictureChoose, playtest: false)\n    }\n}\n"
        let callerControls: [Control] = [
            ("wrapper lane literals swapped", [(child, child.replacingOccurrences(of: "playtest: false", with: "playtest: true")),
                (playtest, playtest.replacingOccurrences(of: "playtest: true", with: "playtest: false"))]),
            ("third caller in feature MARK region", [(featureMarker, featureMarker + thirdCall)])]
        checkControls("guarded helper callers", model, callerControls, by: callersContract)
    }

    func testGenericKeysAndForwarding() throws {
        let model = try source()
        let generic = compact(body(of: genericSignature, in: model))
        let ternary = #"playtest?"playtest.\(kind.rawValue)":"activity.\(kind.rawValue)""#
        let keyControls: [Control] = [
            ("generic key ternary inverted", [(ternary, #"playtest?"activity.\(kind.rawValue)":"playtest.\(kind.rawValue)""#)]),
            ("child key in both lanes", [(ternary, #"playtest?"activity.\(kind.rawValue)":"activity.\(kind.rawValue)""#)]),
            ("playtest key in both lanes", [(ternary, #"playtest?"playtest.\(kind.rawValue)":"playtest.\(kind.rawValue)""#)]),
            ("generic locale fields swapped", [("traditionalChinese:zh,english:en", "traditionalChinese:en,english:zh")]),
            ("generic voice emitted twice", [("guideVoice.speak(", "guideVoice.speak(SpokenPrompt(key: \"extra\", traditionalChinese: zh, english: en)); guideVoice.speak(")])]
        checkControls("generic keys and fields", generic, keyControls, by: keysContract)
        let dispatch = body(of: dispatchSignature, in: model)
        let oriented = "speakOrientedLinePrompt(playtest: playtest)"
        let forwardControls: [Control] = [
            ("oriented lane fixed to child", [(oriented, "speakOrientedLinePrompt(playtest: false)")]),
            ("oriented lane fixed to playtest", [(oriented, "speakOrientedLinePrompt(playtest: true)")]),
            ("oriented lane read from live state", [(oriented, "speakOrientedLinePrompt(playtest: orientedLineUsesPlaytest)")])]
        checkControls("oriented forwarding", dispatch, forwardControls) {
            self.matrixHolds(model.replacingOccurrences(of: dispatch, with: $0))
        }
        let genericArm = dispatchArms(dispatch)!.first { compact($0.text).contains("speakGenericPrompt(") }!
        let forwardingControls: [Control] = [
            ("generic kind replaced", [("kind: kind", "kind: .countVehicles")]),
            ("generic lane fixed to child", [("playtest: playtest", "playtest: false")]),
            ("generic lane fixed to playtest", [("playtest: playtest", "playtest: true")])]
        checkControls("generic arm forwarding", genericArm.text, forwardingControls) {
            self.matrixHolds(model.replacingOccurrences(of: dispatch,
                with: dispatch.replacingOccurrences(of: genericArm.text, with: $0)))
        }
    }

    func testLaneSourcesAndSharedQuestionQuirks() throws {
        let model = try source()
        let dispatch = body(of: dispatchSignature, in: model)
        expectTrue(laneSourcesContract(dispatch), "distinct lane ternaries and shared properties")
        var controls: [Control] = []
        for arm in dispatchArms(dispatch)! {
            guard let parsed = genericArm(arm.text),
                  let row = Self.legacy.first(where: { $0.kind == arm.kinds[0] }),
                  case let .generic(child, _) = row.child,
                  case let .generic(playtest, _) = row.playtest else { continue }
            if child == playtest {
                // The preserved shared-property arms must not start selecting a different playtest question.
                let changed = genericArmText(expression: "playtest ? playtestFindSameQuestion : findSameQuestion", usesQ: true)
                controls.append(("\(arm.kinds[0]) grows lane selection", [(arm.text, changed)]))
                // A separate structural control isolates the no-ternary rule even when both values agree.
                let redundant = genericArmText(expression: "playtest ? \(child) : \(child)", usesQ: true)
                controls.append(("\(arm.kinds[0]) grows a redundant ternary (structural)", [(arm.text, redundant)]))
            } else {
                let branches = ternaryBranches(parsed.expression)!
                for (name, expression) in [
                    ("lanes swapped", "playtest ? \(branches.child) : \(branches.playtest)"),
                    ("child in both lanes", "playtest ? \(branches.child) : \(branches.child)"),
                    ("playtest in both lanes", "playtest ? \(branches.playtest) : \(branches.playtest)"),
                    ("live lane selector", "orientedLineUsesPlaytest ? \(branches.playtest) : \(branches.child)")] {
                    controls.append(("\(arm.kinds[0]): \(name)", [(arm.text, genericArmText(expression: expression, usesQ: true))]))
                }
                if parsed.expression.contains("ShapeTraceGenerator.reference") {
                    // Each lane retains its own optional-board fallback, including the forwarded kind.
                    let fallback = "??ShapeTraceGenerator.reference(kind:kind)"
                    for (name, expression) in [
                        ("child fallback removed", "playtest ? \(branches.playtest) : \(branches.child.replacingOccurrences(of: fallback, with: ""))"),
                        ("playtest fallback removed", "playtest ? \(branches.playtest.replacingOccurrences(of: fallback, with: "")) : \(branches.child)"),
                        ("fallback uses another kind", parsed.expression.replacingOccurrences(of: "reference(kind:kind)", with: "reference(kind:.traceLines)"))] {
                        controls.append((name, [(arm.text, genericArmText(expression: expression, usesQ: true))]))
                    }
                }
            }
        }
        checkControls("lane sources and shared quirks", dispatch, controls, by: laneSourcesContract)
    }

    func testGenericSpecialAndSilentEmissions() throws {
        let model = try source()
        let dispatch = body(of: dispatchSignature, in: model)
        let cases = dispatchArms(dispatch)!
        var controls: [Control] = []
        var noOpControls = 0
        for arm in cases {
            let row = Self.legacy.first { $0.kind == arm.kinds[0] }!
            switch row.child {
            case .generic:
                controls.append(("\(arm.kinds[0]) loses generic speech", [(arm.text, "\n            return\n")]))
            case .special:
                controls.append(("\(arm.kinds[0]) emits generic speech", [(arm.text,
                    arm.text.replacingOccurrences(of: "return", with: "") + genericArmText(expression: "twoPictureQuestion", usesQ: false))]))
                controls.append(("\(arm.kinds[0]) calls a different delegate", [(arm.text, "\n            speakWrongPrompt()\n            return\n")]))
                // In a per-arm switch, deleting this return is behaviorally inert. The route contract accepts it.
                let noReturn = edited(arm.text, [("return", "")], name: "redundant special return")
                expectTrue(matrixHolds(model.replacingOccurrences(of: dispatch,
                    with: dispatch.replacingOccurrences(of: arm.text, with: noReturn))), "redundant return deletion is accepted")
                noOpControls += 1
            case .silent:
                controls.append(("\(arm.kinds.joined(separator: ",")) speaks", [(arm.text, "\n            speakTapCountPrompt()\n            return\n")]))
            }
        }
        let firstGeneric = cases.first { genericArm($0.text) != nil }!
        let firstSpecial = cases.first { compact($0.text).hasPrefix("speakTapCountPrompt()") }!
        controls.append(("generic speaks twice", [(firstGeneric.text, firstGeneric.text + firstGeneric.text)]))
        controls.append(("generic locale field changed", [(firstGeneric.text,
            firstGeneric.text.replacingOccurrences(of: ".promptEnglish", with: ".promptTraditionalChinese"))]))
        controls.append(("special speaks twice", [(firstSpecial.text,
            "\n            speakTapCountPrompt()\n            speakTapCountPrompt()\n            return\n")]))
        controls.append(("generic epilogue after switch", [(dispatch, String(dispatch.dropLast()) + "\n        speakTapCountPrompt()\n    }")]))
        checkControls("generic/special/silent emissions", dispatch, controls) {
            self.matrixHolds(model.replacingOccurrences(of: dispatch, with: $0))
        }
        print("  Prompt dispatch: \(noOpControls) positive controls accept redundant special-return deletion")
    }

    func testExhaustiveGroupedDispatch() throws {
        let dispatch = body(of: dispatchSignature, in: try source())
        let group = "case .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:"
        let controls: [Control] = [
            ("kind omitted", [(group, "case .lineMatch, .lineMatchGuidedBridge:")]),
            ("kind duplicated", [(group, "case .lineMatch, .lineMatch, .lineMatchGuidedStraight, .lineMatchGuidedBridge:")]),
            ("unknown kind", [(group, "case .lineMatch, .lineMatchGuidedStraight, .unknownPromptKind:")]),
            ("default hides a missing kind", [(group, "default:")]),
            ("family split into another arm", [(group, "case .lineMatch: return\n        case .lineMatchGuidedStraight, .lineMatchGuidedBridge:")])]
        checkControls("exhaustive grouped dispatch", dispatch, controls, by: groupedContract)
    }

    func testHelpersRemainAdjacentInsideAppModel() throws {
        let model = try source()
        let entry = body(of: "func speakEntryPrompt()", in: model)
        let dispatch = body(of: dispatchSignature, in: model)
        let generic = body(of: genericSignature, in: model)
        let select = body(of: "func selectEntryOption(id: String)", in: model)
        let controls: [Control] = [
            ("dispatch after generic helper", [(dispatch, ""), (generic, generic + "\n" + dispatch)]),
            ("generic helper before entry", [(generic, ""), (entry, generic + "\n" + entry)]),
            ("dispatch after selectEntryOption", [(dispatch, ""), (select, select + "\n" + dispatch)]),
            ("helpers in feature extension", [(dispatch, ""), (generic, ""),
                (featureMarker, featureMarker + "\nextension AppModel {\n" + dispatch + "\n" + generic + "\n}\n")]),
            ("intervening declaration", [(entry, entry + "\n    private func betweenPromptHelpers() {}\n")]),
            ("dispatch loses private", [(dispatchSignature, dispatchSignature.replacingOccurrences(of: "private ", with: ""))])]
        checkControls("same-class adjacent placement", model, controls, by: placementContract)
    }

    private func source() throws -> String {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        return try String(contentsOf: root.appendingPathComponent("Sources/VisaGames/AppDelegate.swift"), encoding: .utf8)
    }

    private func compact(_ text: String) -> String {
        text.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.components(separatedBy: "//")[0] }.joined(separator: "\n").filter { !$0.isWhitespace }
    }

    /// Focused brace reader, following the existing wiring-test precedent; not a Swift parser.
    private func body(of signature: String, in text: String) -> String {
        guard let start = text.range(of: signature) else { return "" }
        var depth = 0
        var opened = false
        var index = start.lowerBound
        while index < text.endIndex {
            if text[index] == "{" { depth += 1; opened = true }
            if text[index] == "}" {
                depth -= 1
                if opened, depth == 0 { return String(text[start.lowerBound...index]) }
            }
            index = text.index(after: index)
        }
        return ""
    }

    private struct Arm {
        let kinds: [String]
        let text: String
    }

    /// Read case labels and their complete bodies, including grouped families. Reject duplicate cases,
    /// default arms and unexpected text outside the switch rather than accepting a partial match.
    private func arms(in switchBody: String) -> [Arm]? {
        guard switchBody.hasPrefix("switch kind {"), switchBody.hasSuffix("}"),
              !compact(switchBody).contains("default:") else { return nil }
        let inner = String(switchBody.dropFirst("switch kind {".count).dropLast())
        let regex = try! NSRegularExpression(pattern: #"(?m)^[ \t]*case\s+([^:]+):"#)
        let matches = regex.matches(in: inner, range: NSRange(inner.startIndex..., in: inner))
        guard let first = matches.first, let firstRange = Range(first.range, in: inner),
              compact(String(inner[..<firstRange.lowerBound])).isEmpty else { return nil }
        var result: [Arm] = []
        var seen: Set<String> = []
        for (index, match) in matches.enumerated() {
            guard let label = Range(match.range(at: 1), in: inner), let whole = Range(match.range, in: inner) else { return nil }
            let kinds = inner[label].split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard kinds.allSatisfy({ $0.hasPrefix(".") }) else { return nil }
            let names = kinds.map { String($0.dropFirst()) }
            guard names.allSatisfy({ seen.insert($0).inserted }) else { return nil }
            let end = index + 1 < matches.count ? Range(matches[index + 1].range, in: inner)!.lowerBound : inner.endIndex
            result.append(Arm(kinds: names, text: String(inner[whole.upperBound..<end])))
        }
        return result
    }

    private let dispatchSignature = "private func dispatchSpokenPrompt(kind: ActivityKind, playtest: Bool)"
    private let genericSignature = "private func speakGenericPrompt(kind: ActivityKind, playtest: Bool, zh: String, en: String)"
    private let featureMarker = "// MARK: - 分類 · 邊個唔同類 (patterns-sorting P1, 0.41.0 / 91)"
    private typealias Control = (String, [(String, String)])

    /// Each edit is confined to an in-memory copy. Unique anchors make a missing or no-op edit fail.
    private func edited(_ text: String, _ edits: [(String, String)], name: String) -> String {
        var copy = text
        for (anchor, replacement) in edits {
            expectEqual(anchor.isEmpty ? 0 : count(anchor, in: copy), 1, "\(name): unique edit anchor")
            copy = copy.replacingOccurrences(of: anchor, with: replacement)
        }
        expectFalse(copy == text, "\(name): an effective edit")
        return copy
    }

    private func checkControls(_ name: String, _ text: String, _ controls: [Control], by contract: (String) -> Bool) {
        expectTrue(contract(text), "\(name): original source satisfies the contract")
        expectFalse(controls.isEmpty, "\(name): controls run")
        for (label, edits) in controls {
            expectFalse(contract(edited(text, edits, name: label)), "\(name): rejects \(label)")
        }
        print("  Prompt dispatch: \(name); \(controls.count) in-memory negative controls rejected")
    }

    private func count(_ needle: String, in text: String) -> Int {
        text.components(separatedBy: needle).count - 1
    }

    private func captures(_ pattern: String, in text: String) -> [String]? {
        let regex = try! NSRegularExpression(pattern: pattern)
        guard let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (1..<match.numberOfRanges).map { String(text[Range(match.range(at: $0), in: text)!]) }
    }

    /// Read the actual Bool at the guarded call, not the lane the caller of this test hopes to see.
    /// Exact bodies also forbid switches, keys, calls before guards, or any other executable statement.
    private func wrapperLane(_ function: String, entryPlaytest: Bool) -> Bool? {
        let signature = entryPlaytest ? "func speakPlaytestPrompt()" : "func speakEntryPrompt()"
        let entryGuard = entryPlaytest ? "guard isParentPlaytest, let kind = playtestKind else { return }"
            : "guard session.mode == .lock, taskRoundOpen, let kind = activeActivityKind else { return }"
        for forwarded in [false, true] {
            let expected = signature + " { " + entryGuard
                + " dispatchSpokenPrompt(kind: kind, playtest: \(forwarded)) }"
            if compact(function) == compact(expected) { return forwarded }
        }
        return nil
    }

    private func callersContract(_ model: String) -> Bool {
        let text = compact(model)
        return wrapperLane(body(of: "func speakEntryPrompt()", in: model), entryPlaytest: false) == false
            && wrapperLane(body(of: "func speakPlaytestPrompt()", in: model), entryPlaytest: true) == true
            && count("dispatchSpokenPrompt(", in: text) == 3 // One definition plus exactly two guarded callers.
            && count(compact(dispatchSignature), in: text) == 1
    }

    /// The optional tiny helper has exactly one emission, with the existing locale fields. Extract both
    /// literal ternary branches independently; swapping the branches must change the observed matrix.
    private func genericKeys(_ function: String) -> (child: String, playtest: String)? {
        let text = compact(function)
        let prefix = compact(genericSignature) + "{guideVoice.speak(SpokenPrompt(key:"
        let suffix = ",traditionalChinese:zh,english:en))}"
        guard text.hasPrefix(prefix), text.hasSuffix(suffix) else { return nil }
        let expression = String(text.dropFirst(prefix.count).dropLast(suffix.count))
        guard let branches = captures(#"^playtest\?"([^"]+)":"([^"]+)"$"#, in: expression) else { return nil }
        return (branches[1], branches[0])
    }

    private func keysContract(_ generic: String) -> Bool {
        guard let keys = genericKeys(generic) else { return false }
        return Self.legacy.allSatisfy { row in
            guard case let .generic(_, child) = row.child, case let .generic(_, playtest) = row.playtest else { return true }
            return keys.child == child && keys.playtest == playtest
        }
    }

    private func dispatchArms(_ dispatch: String) -> [Arm]? {
        let block = body(of: "switch kind {", in: dispatch)
        guard compact(dispatch) == compact(dispatchSignature + " { " + block + " }") else { return nil }
        return arms(in: block)
    }

    private struct GenericArm {
        let expression: String
        let usesQ: Bool
    }

    /// Read one generic arm's complete statements, binding q only when its assignment is present.
    /// Exact call arguments reject lost forwarding, mismatched locale sources and duplicate speech.
    private func genericArm(_ arm: String) -> GenericArm? {
        let text = compact(arm)
        guard let call = text.range(of: "speakGenericPrompt(") else { return nil }
        let prefix = String(text[..<call.lowerBound])
        guard let fields = captures(#"^speakGenericPrompt\(kind:kind,playtest:playtest,zh:(.+)\.promptTraditionalChinese,en:(.+)\.promptEnglish\)$"#,
                                    in: String(text[call.lowerBound...])), fields[0] == fields[1] else { return nil }
        if prefix.isEmpty {
            guard fields[0] != "q" else { return nil }
            return GenericArm(expression: fields[0], usesQ: false)
        }
        guard prefix.hasPrefix("letq="), fields[0] == "q" else { return nil }
        return GenericArm(expression: String(prefix.dropFirst("letq=".count)), usesQ: true)
    }

    /// These are source expressions, not evaluated Swift. Split the top-level ternary colon while
    /// retaining parentheses around each optional shape-board fallback (whose call has its own colon).
    private func ternaryBranches(_ expression: String) -> (child: String, playtest: String)? {
        let text = compact(expression)
        guard text.hasPrefix("playtest?") else { return nil }
        let rest = text.dropFirst("playtest?".count)
        var depth = 0
        for index in rest.indices {
            if rest[index] == "(" { depth += 1 }
            if rest[index] == ")" { depth -= 1 }
            if rest[index] == ":", depth == 0 {
                let first = String(rest[..<index])
                let second = String(rest[rest.index(after: index)...])
                guard !first.isEmpty, !second.isEmpty else { return nil }
                return (second, first)
            }
        }
        return nil
    }

    private func unparenthesized(_ expression: String) -> String {
        expression.hasPrefix("(") && expression.hasSuffix(")") ? String(expression.dropFirst().dropLast()) : expression
    }

    private func genericArmText(expression: String, usesQ: Bool) -> String {
        let source = usesQ ? "q" : expression
        let assignment = usesQ ? "\n            let q = \(expression)" : ""
        return assignment + "\n            speakGenericPrompt(kind: kind, playtest: playtest,"
            + " zh: \(source).promptTraditionalChinese, en: \(source).promptEnglish)\n"
    }

    /// Phase 2 reader: compose the actual wrapper Bool, selected source, generic key and delegate lane.
    /// The pre-edit literal oracle is unchanged. No expected kind-to-route mapping is used in this reader.
    private func mergedRoutes(_ model: String, playtest: Bool) -> [String: Route]? {
        let signature = playtest ? "func speakPlaytestPrompt()" : "func speakEntryPrompt()"
        guard let forwarded = wrapperLane(body(of: signature, in: model), entryPlaytest: playtest),
              let cases = dispatchArms(body(of: dispatchSignature, in: model)),
              let keys = genericKeys(body(of: genericSignature, in: model)) else { return nil }
        var result: [String: Route] = [:]
        for arm in cases {
            var text = compact(arm.text)
            let route: Route
            if text == "return" {
                route = .silent
            } else if let generic = genericArm(arm.text) {
                let source: String
                if generic.usesQ {
                    guard let branches = ternaryBranches(generic.expression) else { return nil }
                    source = unparenthesized(forwarded ? branches.playtest : branches.child)
                } else {
                    source = generic.expression
                }
                route = .generic(source, forwarded ? keys.playtest : keys.child)
            } else {
                // Swift switch arms do not fall through. A final special-path return is optional here.
                if text.hasSuffix("return") { text = String(text.dropLast("return".count)) }
                if text.hasSuffix(";") { text.removeLast() }
                guard captures(#"^(speak[A-Za-z0-9_]+\((?:playtest:[A-Za-z0-9_]+)?\))$"#, in: text) != nil else { return nil }
                route = .special(text.replacingOccurrences(of: "(playtest:playtest)", with: "(playtest:\(forwarded))"))
            }
            for kind in arm.kinds { result[kind] = route }
        }
        return result
    }

    private func matrixHolds(_ model: String) -> Bool {
        for playtest in [false, true] {
            guard let routes = mergedRoutes(model, playtest: playtest),
                  routes.keys.sorted() == Self.legacy.map(\.kind).sorted() else { return false }
            for row in Self.legacy {
                if routes[row.kind]?.fingerprint != (playtest ? row.playtest : row.child).fingerprint { return false }
            }
        }
        return true
    }

    /// Shared-source cells require direct properties; differing cells require q with correctly ordered
    /// lane branches. These expectations come from the one frozen oracle, not another per-kind list.
    private func laneSourcesContract(_ dispatch: String) -> Bool {
        guard let cases = dispatchArms(dispatch), groupedContract(dispatch) else { return false }
        for arm in cases {
            guard let row = Self.legacy.first(where: { $0.kind == arm.kinds[0] }) else { return false }
            guard case let .generic(child, _) = row.child,
                  case let .generic(playtest, _) = row.playtest else { continue }
            guard let generic = genericArm(arm.text) else { return false }
            if child == playtest {
                if generic.usesQ || generic.expression != compact(child) { return false }
            } else {
                guard generic.usesQ, let branches = ternaryBranches(generic.expression),
                      unparenthesized(branches.child) == compact(child),
                      unparenthesized(branches.playtest) == compact(playtest) else { return false }
            }
        }
        return true
    }

    /// Equal child/playtest cells describe the existing grouped family arms. Deriving their membership
    /// from the frozen rows avoids a second literal catalogue that a future kind would have to update.
    private func groupedContract(_ dispatch: String) -> Bool {
        guard let cases = dispatchArms(dispatch) else { return false }
        let expected = Dictionary(grouping: Self.legacy) { $0.child.fingerprint + $0.playtest.fingerprint }
            .values.map { $0.map(\.kind).sorted().joined(separator: ",") }.sorted()
        let actual = cases.map { $0.kinds.sorted().joined(separator: ",") }.sorted()
        return actual == expected
    }

    /// A positive adjacency and scope pin: entry, dispatcher and generic helper are consecutive direct
    /// members of the original AppModel class, followed by selectEntryOption. Marker ordering alone
    /// would allow a helper in another extension or an unrelated region and would not prove adjacency.
    private func placementContract(_ model: String) -> Bool {
        let entry = body(of: "func speakEntryPrompt()", in: model)
        let dispatch = body(of: dispatchSignature, in: model)
        let generic = body(of: genericSignature, in: model)
        let select = body(of: "func selectEntryOption(id: String)", in: model)
        let scope = body(of: "final class AppModel: ObservableObject {", in: model)
        guard ![entry, dispatch, generic, select, scope].contains(""),
              count(dispatchSignature, in: model) == 1, count(genericSignature, in: model) == 1,
              let start = scope.range(of: entry), let end = scope.range(of: select), start.lowerBound < end.lowerBound,
              let beforeFeature = model.range(of: featureMarker), let dispatcher = model.range(of: dispatch),
              dispatcher.lowerBound < beforeFeature.lowerBound else { return false }
        let prefix = String(scope[..<start.lowerBound])
        let depth = count("{", in: prefix) - count("}", in: prefix)
        return depth == 1 && compact(String(scope[start.lowerBound..<end.lowerBound])) == compact(entry + dispatch + generic)
    }
}
