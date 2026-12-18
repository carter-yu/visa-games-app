import Foundation
import VisaCore

/// Parent Settings layout, 0.43.9 / 102 (Carter's TV photos of v0.43.8): on 家長 → 遊戲 every 貓貓天平 card and
/// 中文字 · 翻字卡 drew its preview well as an empty label pill, the two 英文字母 ABC wells were only as wide as their art,
/// and 字母設定 had tall blank gaps around its second preset row (近 90 日練過, 睇吓練習建議 and three empty slots).
/// Now each well and allowlist thumbnail takes its size from the card's width alone (16:9, its height fixed from that
/// width) with its content drawn over it, and every empty preset slot has the buttons' fixed height, so neither depends
/// on its content or on how the page's stacks share out height. Source guards: the app target (SwiftUI) is not built
/// on this box.
final class ParentLayoutTests {
    private let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

    private func source(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// The text from `start` up to (not including) the first `end` after it; empty when either is missing.
    private func segment(from start: String, to end: String, in text: String) -> String {
        guard let lower = text.range(of: start),
              let upper = text.range(of: end, range: lower.upperBound..<text.endIndex) else { return "" }
        return String(text[lower.lowerBound..<upper.lowerBound])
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

    /// Trimmed code lines: no blank lines, no comments.
    private func codeLines(_ text: String) -> [String] {
        text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("//") }
    }

    /// The first index of `line` in `lines` (`lines.count` when it is missing).
    private func index(of line: String, in lines: [String]) -> Int { lines.firstIndex(of: line) ?? lines.count }

    /// `run` appears in `lines` as consecutive lines starting at `start`.
    private func hasRun(_ run: [String], at start: Int, in lines: [String]) -> Bool {
        start >= 0 && start + run.count <= lines.count && Array(lines[start..<start + run.count]) == run
    }

    /// An in-memory negative control (nothing is written): each anchor occurs once in `part`, is replaced, and the edited
    /// part goes back into `file`; the contract must then fail at least one of its checks.
    private func expectRejected(_ name: String, file: String, part: String, edits: [(String, String)],
                                contract: (String) -> [(String, Bool)]) {
        expectFalse(part.isEmpty, "\(name): the part is found")
        expectEqual(count(part, in: file), 1, "\(name): the part occurs once")
        var copy = part
        for (anchor, replacement) in edits {
            expectEqual(count(anchor, in: copy), 1, "\(name): its anchor occurs once")
            copy = copy.replacingOccurrences(of: anchor, with: replacement)
        }
        expectFalse(copy == part, "\(name): the edit changes the text")
        expectFalse(contract(file.replacingOccurrences(of: part, with: copy)).allSatisfy { $0.1 },
                    "\(name): the contract rejects the edit")
    }

    // MARK: 家長 → 遊戲: the game card's preview well

    /// The well's size: the sky fill at 16:9 of the width the card proposes, filling that width, its height fixed from it.
    private static let wellBase = ["Color(hex: DesignTokens.Palette.sky).opacity(0.45)",
                                   ".aspectRatio(16 / 9, contentMode: .fit)", ".frame(maxWidth: .infinity)",
                                   ".fixedSize(horizontal: false, vertical: true)"]
    /// Each family's art in the well, unchanged by 0.43.9 (also shows that the art builder was found).
    private static let wellArt = ["HalfVehicleClip(assetID: asset, side: .left, mood: .happy)",
                                  "ActivityAssetView(assetID: asset, mood: .calm, asShadow: true)",
                                  "LatinLetterGlyph(letter: \"d\", ink: .ink, lineWidth: 20)",
                                  "VectorArtView(artwork: HanziCueArt.robot)", "TapCountIconView(kind: kind)",
                                  "CatBalanceIconView(kind: kind)", "ForEach(OrientedLineVariant.allCases, id: \\.self)",
                                  "ShapeTraceArt.fireEngine", "VectorArtView(artwork: LineMatchArt.eye)",
                                  "ActivityAssetView(assetID: \"silhouette.hkTaxi\", mood: .happy)",
                                  "ForEach(Array(kind.parentHeroAssetIDs.enumerated()), id: \\.offset)"]

    private func wellBody(_ card: String) -> String {
        body(of: "    var body: some View {",
             in: segment(from: "private struct ParentGameArtWell: View {", to: "    private var art: some View {", in: card))
    }

    /// Named checks over `ParentGameCard.swift` (all hold on the real file; each control below breaks one).
    private func wellContract(_ card: String) -> [(String, Bool)] {
        let body = wellBody(card)
        let lines = codeLines(body)
        let pill = index(of: ".overlay(alignment: .topLeading) {", in: lines)
        let glyph = index(of: "if hovering {", in: lines)
        let clip = index(of: ".clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))", in: lines)
        let tap = index(of: ".onTapGesture { onPlay() }", in: lines)
        let semantics = [".onHover { hovering = $0 }", ".accessibilityElement()", ".accessibilityAddTraits(.isButton)",
                         ".accessibilityLabel(\"試玩 \\(kind.parentCardTitle) / Playtest\")", ".accessibilityAction { onPlay() }"]
        var checks: [(String, Bool)] = []
        checks.append(("the card opens with the well", card.contains(
            "VStack(alignment: .leading, spacing: 10) {\n            ParentGameArtWell(kind: kind, onPlay: onPlaytest)")))
        checks.append(("the sky fill is the well's size", hasRun(Self.wellBase, at: 1, in: lines)))
        checks.append(("one 16:9 ratio, on the sky fill", count(".aspectRatio(", in: body) == 1))
        checks.append(("the art is drawn over that size, once", hasRun([".overlay {", "art", ".padding(8)"], at: 5, in: lines)
                           && lines.filter { $0 == "art" }.count == 1))
        checks.append(("the label pill is drawn over it, top-leading",
                       hasRun([".overlay(alignment: .topLeading) {", "Text(kind.parentShortLabel)"], at: pill, in: lines)))
        checks.append(("the play glyph is drawn over it while hovering",
                       hasRun([".overlay {", "if hovering {", "Image(systemName: \"play.circle.fill\")"], at: glyph - 1, in: lines)))
        checks.append(("clipped and outlined over everything", pill < glyph && glyph < clip && clip < tap
                           && body.contains(".strokeBorder(Color.ink, lineWidth: 2)")))
        checks.append(("no button lays the well out", !body.contains("Button(") && !body.contains(".buttonStyle(")))
        checks.append(("the well takes the tap", hasRun([".contentShape(Rectangle())", ".onTapGesture { onPlay() }"], at: tap - 1, in: lines)))
        checks.append(("hover and button semantics", semantics.allSatisfy { lines.contains($0) }))
        checks.append(("every family's art is unchanged", Self.wellArt.allSatisfy { card.contains($0) }))
        return checks
    }

    /// Every card's well is the card's width at 16:9, whatever its art: Canvas art (貓貓天平, 中文字, 一架一架數) has no size of
    /// its own and the ABC art has a fixed one, so the well must never be sized by, or squeezed down to, its content.
    func testGameCardWellIsSizedFromTheCardWidth() throws {
        let card = try source("Sources/VisaGames/ParentGameCard.swift")
        for (name, holds) in wellContract(card) { expectTrue(holds, name) }
        let body = wellBody(card)
        let controls: [(String, [(String, String)])] = [
            ("the 0.43.8 well back", [(body, Self.wellAt0438)]),
            ("no width fill", [("\n            .frame(maxWidth: .infinity)\n", "\n")]),
            ("a narrow width", [(".frame(maxWidth: .infinity)", ".frame(maxWidth: 120)")]),
            ("no 16:9", [("\n            .aspectRatio(16 / 9, contentMode: .fit)\n", "\n")]),
            ("a height the card can squeeze", [("\n            .fixedSize(horizontal: false, vertical: true)\n", "\n")]),
            ("the ratio taken over the art", [("\n            .aspectRatio(16 / 9, contentMode: .fit)\n", "\n"),
                                              ("            .overlay(alignment: .topLeading) {",
                                               "            .aspectRatio(16 / 9, contentMode: .fit)\n            .overlay(alignment: .topLeading) {")]),
            ("the art as the base", [("        Color(hex: DesignTokens.Palette.sky).opacity(0.45)\n", "        art\n"),
                                     ("                art\n", "                Color(hex: DesignTokens.Palette.sky).opacity(0.45)\n")]),
            ("inside a plain button again", [("    var body: some View {\n", "    var body: some View {\n        Button(action: onPlay) {\n"),
                                             ("            .accessibilityAction { onPlay() }\n    }",
                                              "            .accessibilityAction { onPlay() }\n        }\n        .buttonStyle(.plain)\n    }")]),
            ("the pill not top-leading", [(".overlay(alignment: .topLeading) {", ".overlay {")]),
            ("not clipped", [("\n            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))\n", "\n")]),
            ("no tap", [("\n            .onTapGesture { onPlay() }\n", "\n")]),
            ("not a button to VoiceOver", [("\n            .accessibilityAddTraits(.isButton)\n", "\n")]),
            ("no VoiceOver action", [("\n            .accessibilityAction { onPlay() }", "")])
        ]
        for (name, edits) in controls {
            expectRejected(name, file: card, part: body, edits: edits, contract: wellContract)
        }
        print("  parent layout: game card well — the sky fill is 16:9 of the card's width with its height fixed from it; art, label pill and hover play glyph drawn over it, then clipped and outlined; it takes the tap with button semantics (no plain Button); \(controls.count) in-memory controls rejected (the 0.43.8 well included)")
    }

    // MARK: 家長 → 影片: the allowlist card's thumbnail

    /// The thumbnail's box: a clear 16:9 box of the card's width, its height fixed from it, with the thumbnail over it,
    /// clipped and outlined at that box (YouTube's 480 × 360 thumbnail fills it and the 4:3 overflow is cut off).
    private static let thumbnailBase = ["Color.clear", ".aspectRatio(16 / 9, contentMode: .fit)", ".frame(maxWidth: .infinity)",
                                        ".fixedSize(horizontal: false, vertical: true)",
                                        ".overlay { AllowlistThumbnail(videoID: video.id) }",
                                        ".clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))",
                                        ".overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.ink, lineWidth: 2))"]
    private static let cardStack = "        VStack(alignment: .leading, spacing: 10) {\n"

    /// `AllowlistVideoCard` from its stack to its title.
    private func thumbnailBox(_ settings: String) -> String {
        segment(from: Self.cardStack, to: "            Text(video.parentListTitle)",
                in: segment(from: "private struct AllowlistVideoCard: View {", to: "struct AllowlistThumbnail: View {", in: settings))
    }

    /// Named checks over `ParentSettingsView.swift` (all hold on the real file; each control below breaks one).
    private func thumbnailContract(_ settings: String) -> [(String, Bool)] {
        let box = thumbnailBox(settings)
        let lines = codeLines(box)
        let glyph = index(of: "Image(systemName: isPlaying ? \"speaker.wave.2.fill\" : \"play.circle.fill\")", in: lines)
        let chip = index(of: ".overlay(alignment: .bottomTrailing) {", in: lines)
        let tap = index(of: ".onTapGesture { onPlay() }", in: lines)
        let semantics = [".accessibilityElement()", ".accessibilityAddTraits(.isButton)",
                         ".accessibilityLabel(\"試播 \\(video.parentListTitle) / Preview\")", ".accessibilityAction { onPlay() }"]
        var checks: [(String, Bool)] = []
        checks.append(("the clear 16:9 box is the thumbnail's size", hasRun(Self.thumbnailBase, at: 1, in: lines)))
        checks.append(("one 16:9 ratio, one thumbnail", count(".aspectRatio(", in: box) == 1 && count("AllowlistThumbnail(", in: box) == 1))
        checks.append(("the play glyph and the length chip are drawn over it",
                       hasRun([".overlay("], at: glyph - 1, in: lines) && glyph < chip
                           && hasRun([".overlay(alignment: .bottomTrailing) {", "Text(video.parentDurationLabel)"], at: chip, in: lines)))
        checks.append(("no button lays the box out", !box.contains("Button(") && !box.contains(".buttonStyle(")))
        checks.append(("the box takes the tap", chip < tap
                           && hasRun([".contentShape(Rectangle())", ".onTapGesture { onPlay() }"], at: tap - 1, in: lines)))
        checks.append(("button semantics", semantics.allSatisfy { lines.contains($0) }))
        return checks
    }

    /// Same risk on the 影片 tab: the 16:9 box was `.aspectRatio` on the thumbnail inside a plain Button, so it followed
    /// the thumbnail's own size (the loading spinner, the failure icon, the 4:3 YouTube image) and could be squeezed.
    func testAllowlistThumbnailIsSizedFromTheCardWidth() throws {
        let settings = try source("Sources/VisaGames/ParentSettingsView.swift")
        for (name, holds) in thumbnailContract(settings) { expectTrue(holds, name) }
        let box = thumbnailBox(settings)
        let controls: [(String, [(String, String)])] = [
            ("the 0.43.8 thumbnail back", [(box, Self.cardStack + Self.thumbnailAt0438 + "\n\n")]),
            ("no width fill", [("\n                .frame(maxWidth: .infinity)\n", "\n")]),
            ("no 16:9", [("\n                .aspectRatio(16 / 9, contentMode: .fit)\n", "\n")]),
            ("a height the card can squeeze", [("\n                .fixedSize(horizontal: false, vertical: true)\n", "\n")]),
            ("the thumbnail as the box", [("            Color.clear\n", ""),
                                          ("                .overlay { AllowlistThumbnail(videoID: video.id) }\n", ""),
                                          ("                .aspectRatio(16 / 9, contentMode: .fit)\n",
                                           "            AllowlistThumbnail(videoID: video.id)\n                .aspectRatio(16 / 9, contentMode: .fit)\n")]),
            ("a 4:3 thumbnail left to spill out", [("\n                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))\n", "\n")]),
            ("inside a plain button again", [("            Color.clear\n", "            Button(action: onPlay) {\n            Color.clear\n"),
                                             ("                .accessibilityAction { onPlay() }\n",
                                              "                .accessibilityAction { onPlay() }\n            }\n            .buttonStyle(.plain)\n")]),
            ("no tap", [("\n                .onTapGesture { onPlay() }\n", "\n")]),
            ("not a button to VoiceOver", [("\n                .accessibilityAddTraits(.isButton)\n", "\n")])
        ]
        for (name, edits) in controls {
            expectRejected(name, file: settings, part: box, edits: edits, contract: thumbnailContract)
        }
        print("  parent layout: allowlist thumbnail — a clear 16:9 box of the card's width with its height fixed from it; the thumbnail clipped and outlined at it; play glyph and length chip over it; it takes the tap with button semantics; \(controls.count) in-memory controls rejected (the 0.43.8 card included)")
    }

    // MARK: 家長 → 遊戲 → 字母設定: empty preset slots

    /// An empty slot: as wide as a preset button and exactly as tall.
    private static let fixedSlot = "Color.clear.frame(maxWidth: .infinity).frame(height: ParentPickerMetrics.presetHeight)"

    private func loadedRow(_ picker: String) -> String { body(of: "    private func presetRow(", in: picker) }

    private func loadingRows(_ picker: String) -> String {
        segment(from: "struct ParentPracticeItemPickerPlaceholder: View {",
                to: "Color.clear.frame(height: ParentPickerMetrics.disclosureHeight)", in: picker)
    }

    /// Named checks over `ParentPracticeItemPicker.swift` (all hold on the real file; each control below breaks one).
    private func slotContract(_ picker: String) -> [(String, Bool)] {
        var checks: [(String, Bool)] = []
        checks.append(("a loaded row's empty slot has the buttons' fixed height", loadedRow(picker).contains(
            "ForEach(0..<max(0, slots - used), id: \\.self) { _ in\n                \(Self.fixedSlot)\n            }")))
        checks.append(("a loading row's empty slot has the same height", loadingRows(picker).contains(
            "} else {\n                                \(Self.fixedSlot)\n                            }")))
        checks.append(("every clear block in the picker has a fixed height",
                       picker.components(separatedBy: "\n").filter { $0.contains("Color.clear") }
                           .allSatisfy { $0.contains(".frame(height: ParentPickerMetrics.") }))
        checks.append(("no open-ended height in the picker", !picker.contains("minHeight") && !picker.contains("maxHeight: .infinity")))
        checks.append(("buttons, loading stand-ins and both slots share one height",
                       count(".frame(height: ParentPickerMetrics.presetHeight)", in: picker) == 4))
        return checks
    }

    /// The letters page's second preset row (近 90 日練過, 睇吓練習建議, three empty slots) and its loading stand-in keep the
    /// preset buttons' height in any layout pass (build 80: every picker block has a fixed height).
    func testEmptyPresetSlotsKeepTheButtonsHeight() throws {
        let picker = try source("Sources/VisaGames/ParentPracticeItemPicker.swift")
        for (name, holds) in slotContract(picker) { expectTrue(holds, name) }
        let loaded = loadedRow(picker)
        let loading = loadingRows(picker)
        let controls: [(String, String, String)] = [
            ("the 0.43.8 slot back in a loaded row", loaded, "Color.clear.frame(maxWidth: .infinity, minHeight: 1)"),
            ("the 0.43.8 slot back in a loading row", loading, "Color.clear.frame(maxWidth: .infinity, minHeight: 1)"),
            ("a loaded slot that grows with the row", loaded, "Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity)"),
            ("a loaded slot with a minimum height only", loaded,
             "Color.clear.frame(maxWidth: .infinity, minHeight: ParentPickerMetrics.presetHeight)"),
            ("a loading slot capped, not fixed", loading,
             "Color.clear.frame(maxWidth: .infinity, maxHeight: ParentPickerMetrics.presetHeight)"),
            ("a loaded slot shorter than the buttons", loaded, "Color.clear.frame(maxWidth: .infinity).frame(height: 1)"),
            ("a loading slot as a spacer", loading, "Spacer()")
        ]
        for (name, part, slot) in controls {
            expectRejected(name, file: picker, part: part, edits: [(Self.fixedSlot, slot)], contract: slotContract)
        }
        print("  parent layout: 字母設定 empty preset slots — loaded and loading rows at the buttons' fixed height, no open-ended height in the picker; \(controls.count) in-memory controls rejected (both 0.43.8 slots included)")
    }

    // MARK: The 0.43.8 code, verbatim (for the controls above)

    private static let wellAt0438 = #"""
        var body: some View {
            Button(action: onPlay) {
                ZStack(alignment: .topLeading) {
                    Color(hex: DesignTokens.Palette.sky).opacity(0.45)
                    art
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    Text(kind.parentShortLabel)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.ink)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color(hex: DesignTokens.Palette.paper)))
                        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 1.5))
                        .padding(8)
                    if hovering {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 36, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.92))
                            .shadow(color: .black.opacity(0.35), radius: 3)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .aspectRatio(16 / 9, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.ink, lineWidth: 2)
                )
            }
            .buttonStyle(.plain)
            .onHover { hovering = $0 }
            .accessibilityLabel("試玩 \(kind.parentCardTitle) / Playtest")
        }
    """#

    private static let thumbnailAt0438 = #"""
                Button(action: onPlay) {
                    ZStack(alignment: .bottomTrailing) {
                        AllowlistThumbnail(videoID: video.id)
                            .aspectRatio(16 / 9, contentMode: .fit)
                            .contentShape(Rectangle())
                            .overlay(
                                Image(systemName: isPlaying ? "speaker.wave.2.fill" : "play.circle.fill")
                                    .font(.system(size: 38, weight: .bold))
                                    .foregroundStyle(Color.white.opacity(0.92))
                                    .shadow(color: .black.opacity(0.4), radius: 4)
                            )
                        Text(video.parentDurationLabel)
                            .font(.system(size: 12, weight: .heavy, design: .rounded).monospacedDigit())
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.black.opacity(0.75)))
                            .padding(8)
                            .help(video.hasPlayerDuration
                                  ? "片長 / Length"
                                  : "未知真實片長（觀看預算 \(Int(video.durationSeconds)) 秒） / Real length unknown (budget \(Int(video.durationSeconds)) s)")
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("試播 \(video.parentListTitle) / Preview")
    """#
}
