# Progress

## 2026-12-24 — v0.45.0 / 106 (unchanged) — 椰子糖貼紙拼圖 Slice 3: celebration polish, the release catalog gate, draft outlines for scenes 3–10 (their pictures not made)

- Written by Claude Code (`claude-opus-5-5`) on `feat/yeyetong-sticker-slice23` on top of the Slice 2 commit `83b5f92`; committed locally, not pushed; no PR, merge or Mac mini install.
- Art not made: this session had no image pipeline that can match the six approved painterly pictures (the box has PIL, NumPy, contourpy and ffmpeg, no image model), so none of the 24 pictures of scenes 3–10 (8 scenes × day / sunset / night) exists and no placeholder, solid-colour or mismatched picture ships. No background plate (0 of 30 variants) and no effect clip (0 of 5) ships. The six approved pictures are unchanged. `Resources/StickerPuzzle/scenes.json` and `StickerSceneCatalog.builtIn` stay the two first-look scenes and stay identical (tested).
- Draft outlines (never bundled): `Tests/VisaCoreTests/Fixtures/sticker-puzzle/scenes-awaiting-art.json`, schema v1, `redTaxi` 香港紅的士 (119 points, 36.7% of the board), `doubleDecker` 雙層巴士 (88, 44.4%), `towTruck` 拖車救援 (129, 36.8%), `iceCreamVan` 雪糕車 (121, 44.2%), `excavator` 鉤機開工 (144, 37.9%), `policeCar` 警車巡邏 (112, 32.9%), `camperVan` 露營車 (116, 40.2%), `recyclingTruck` 環保回收車 (123, 45.9%): composed from rounded rectangles, discs and bars to the design's §2.1 signatures, opened with a 38-unit disc, traced with contourpy, Douglas–Peucker 0.8 units; 椰子糖's face disc, safe box, headlights, `driveOff`, fallback seeds for 5–10 authored with the engine; each names three pictures that do not exist and its credits say so. Session tools: `visa-games-sessions/sticker-puzzle-slice23-20261224/work/` (`make_draft_outlines.py`, `author/main.swift`, `author/fits.swift`, `format_fixture.py`).
- Measured on the box with those tools (debug VisaCore objects): the ten outlines validate as one catalog, worst aligned IoU 0.809 (iceCreamVan / camperVan; the first police car was 0.845 against the fire engine and was reshaped); 576 cuts (8 drafts × 9 recipes × 8 seeds): 0 without a cut, 0 invalid, 530 (92.0%) within 8 attempts, 4 from fallback seeds; 6,624 tray stickers (12 deals per draft, card and star): 0 fallback fits. Finding: before two drafts were reshaped (a chunkier police-car light bar, a taller ice-cream van), 3 of 6,624 stickers needed `StickerTrayLayout.fit`'s fallback (its badge parked in the cell's corner), each the wide 「10」 badge on a wide 挑戰版 piece; that edge case is in the tray fit, not the drafts, and could reach any outline (the shipped scenes' sampled tests show none); the engine was not changed.
- Celebration polish. VisaCore `StickerPuzzleCoach` (still 12 sticker files under the no-libm guard; polynomials only): `hornDelays` (0.1 / 0.4 s after the ta-da, so 0.7 / 1.0 s from the last snap, only when the scene's `celebration.horn` is true and a horn clip ships), `headlightGlow` (two pulses over 0.6–2.2 s), `subjectPose` (with a plate a 40u drive along `driveOff` that springs back 8% past its place; without one a 3% squash, a hop of 3% of the outline's height and a landing squash, the width against the height), `mascotPose` (椰子糖 hops into the tray from 200u toward the board in 0.35 s, then two hops and a wave), `particles` (12 petals by day and at sunset during 0.6–2.2 s; 12 little stars at twilight and night until the stamp, still with Reduce Motion). App: `StickerPuzzleDrawing` draws the finished subject (the picture cut to the outline once, after the last snap) under the lines with the coach's transform, over the cream page or the plate, the facet lines and headlights moving with it, then the petals or stars and 椰子糖 from the coach; `StickerPuzzleRenderer` cuts that subject once per finished round (released at the next round) and decodes the variant's plate at board resolution (a missing plate is logged and the subject hops); `StickerPuzzleSound.celebrate(horn:)` takes the scene's horn flag from the board view. With no plate and no clip shipping, what plays is the squash-hop, Hero for the ta-da, no horn and a silent wobble; the drive and horn paths are wired and unit-tested but unused until those files exist.
- Release catalog tests (sticker-catalog 5 → 7): `testBundledCatalogLoadsAndValidates` (Slice 1's bundled-file test renamed to the design's name and extended: Traditional-only titles and cheers, cheers spoken 椰子倘, no plate, the README names the 24 missing pictures, the plates and the five clips); `testReleaseCatalogHasEightToTenDistinctScenes` (the release file's pictures all present and its pairs ≤ 0.82; every draft's three pictures absent; release + drafts = the design's ten scenes in order, one valid catalog, all 45 pairs ≤ 0.82; with drafts present it prints the gate as PENDING — 2 of the 8–10 release scenes have pictures — and with none the release file alone must hold 8–10); `testScenesAwaitingArtCutValidlyAtEveryCardAndStar` (72 authored fallback cuts, 72 deals with no stand-in scene, the face whole in 24 face-keeping deals, 552 tray stickers without the fallback fit).
- Other tests: sticker-board 10 → 12 (`testCelebrationGlowHornAndMascot`, `testFinishedSubjectDrivesOverAPlateOrSquashHops`); sticker-wiring's board contract gains 4 checks (subject motion from the coach with the lines moving along, glow / particles / 椰子糖 from the coach, the horn gated on the scene and a clip, the plate loader and the subject cut once finished) and 5 in-memory controls (the horn on every scene, a drive without a plate, facet lines left behind, a horn without a clip, a missing plate never logged); sticker-core's Simplified check also reads the drafts fixture (30 files) and the checklist test names squash-hop and petals.
- Docs: `Resources/StickerPuzzle/README.md` (a "Not made yet" section: the 24 pictures by scene, plates 0 of 30, clips 0 of 5 and their built-in fallbacks, the art rules, how a scene moves into `scenes.json`); ADR 0028 (status, the finished picture, the Slice 3 row, consequences); kiosk row 「貼紙拼圖: variety, seams and voice」 (one 3% squash-hop with no plate, headlights moving with it, petals or stars, 椰子糖 hopping in from the picture's side, Reduce Motion). `scripts/bundle.sh` unchanged (it already copies `scenes.json`, `*.jpg` — plates included — and `*.m4a`).
- Box evidence beyond `scripts/test.sh` (session folder `visa-games-sessions/sticker-puzzle-slice23-20261224/typecheck/`, kept): the four changed app files and the unchanged `ParentStickerPuzzleSettingsView.swift` type-check verbatim in Swift 6 mode against the built VisaCore and stand-in CoreGraphics / ImageIO / AVFoundation / AppKit / SwiftUI modules, exit 0 (one warning: the known stand-in `Button(action:)` Sendable noise on an unchanged line); 5 of 5 mutants rejected (a wrong label, a wrong type, two missing arguments, a wrong member).
- Linux (`env PATH=/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:/usr/bin:/bin LD_LIBRARY_PATH=/home/box/.local/swiftlibs bash scripts/test.sh`): a first run of this tree (01:14:47–01:15:59 HKT) stopped at the drafts test (iceCreamVan 挑戰版 ★★ piece 5 needed the fallback fit), which led to the reshape above; 01:21:08–01:23:36 exit 0, 78 groups / 722 checks; final tree 01:25:16–01:27:45 HKT (149.0 s by `/proc/uptime`), exit 0, 78 groups / 722 checks. `swiftc -parse`: 237 files under `Sources/` and 80 under `Tests/`, 0 failed. Simplified-only characters (repo fixture) in every added line, the new fixture and the commit messages: 0. `git diff --check` clean.
- Not done: the 24 pictures of scenes 3–10 (so the release gate stays pending and the ten-scene rotation is not live), any background plate, any effect clip; no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build or run, no screenshots, no TV / Wacom pass, no UAT; no version bump.

## 2026-12-24 — v0.45.0 / 106 (unchanged) — 椰子糖貼紙拼圖 Slice 2: ADR 0028 and the kiosk checklist rows

- Written by Claude Code (`claude-opus-5-5`) on `feat/yeyetong-sticker-slice23` at `3075903` (merge of PR #61; worktree `/workspace/visa-games-app-sticker-slice23`); committed locally, not pushed; no PR, merge or Mac mini install. Design: `visa-games-sessions/sticker-puzzle-design-20261222/CLAUDE-ARCHITECTURE-DESIGN.md` §1.7, §6.5, §6.6.
- Slice 1 behaviour checked in code and by the baseline suite, not redone: the three cards (44 kinds, default-off, own 試玩 and stars, family `sticker-puzzle`), six stickers in view with the waiting stack (`usesWaitingStack`, `StickerPuzzleDrawing.waitingStack`), 貼紙設定's three switches, `stickerPuzzle.*` spoken 椰子倘, and `raceCar` / `fireEngine` with day, sunset and night pictures (six 3200 × 1800 JPEGs, unchanged).
- `docs/decisions/0028-sticker-puzzle.md` (new, the 0027 format): status (Slice 0 + 1 on `main` via PR #61, 0.45.0 / 106 bump `103dbc5`), Carter's six decisions of 2026-12-23, the three cards (大塊塊 / 對號碼 / 挑戰版, 5 / 6 / 6, 7 / 8 / 8, 9 / 10 / 10, 22 / 15 / 10%), drag-only placement with a press that peeks and a tapped empty space that says its number, six stickers in view plus the waiting stack, faint white facet lines on the finished picture, three background variants of one subject geometry, storybook 椰子糖 in the scenes and the photo sticker in the celebration, 椰子糖 spoken 椰子倘 (tong2) on `stickerPuzzle.*`, default-off cards with their own 試玩 and stars, practice only, sounds under 0.8 × 旁白音量, records, the geometry engine, art / IP rules, phased delivery and consequences (no new OS escape path).
- `docs/phase-0-kiosk-checklist.md`: four rows after the 0.44.2 pronunciation row (table rows 94–97), version placeholder v0.45.0, each Pending Mac mini UAT: 「椰子糖貼貼紙 · 大塊塊」 (§6.5 items 1–10 and 12–14 on card A), 「椰子糖貼貼紙 · 對號碼」 (item 11 and its 36u / 15%), 「椰子糖貼貼紙 · 挑戰版」 (32u / 10%, "10", 6 and 9), 「貼紙拼圖: variety, seams and voice」 (items 15–22; it says no horn clip ships and that 0.45.0 has two scenes, so they alternate). The OS escape path section is unchanged.
- Tests: sticker-core gains `testKioskChecklistHasTheFourStickerRows` (the four rows in order right after the 0.44.2 row, one procedure column, Pending Mac mini UAT, 48 named UAT checks, no Simplified-only character, no sticker entry among the OS escape paths); its Simplified check now also reads ADR 0028, `Resources/StickerPuzzle/scenes.json` and its README (29 family files).
- Linux (`env PATH=/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:/usr/bin:/bin LD_LIBRARY_PATH=/home/box/.local/swiftlibs bash scripts/test.sh`): baseline at `3075903`, 2026-12-24 00:44:47–00:47:36 HKT (168.6 s by `/proc/uptime`), exit 0, 78 groups / 717 checks; this tree 00:51:38–00:53:50 HKT (132.9 s), exit 0, 78 groups / 718 checks. Simplified-only characters (repo fixture) in every added line, the new ADR and the commit message: 0. `git diff --check` clean.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build or run, no TV / Wacom pass, no UAT; no version bump.

## 2026-12-23 — v0.44.2 / 105 (unchanged) — 椰子糖貼紙拼圖 Slice 1: the three cards wired into the app

- Written by Claude Code (`claude-opus-5-5`) on `feat/yeyetong-sticker-puzzle` on top of the Slice 0 commit `1968d95`, in two sessions (the first stopped at its session limit after the VisaCore registration, the changed oracles, the 椰子倘 rule and `Resources/StickerPuzzle`; the resumed session reviewed that work and added the app side); left uncommitted for the supervisor; no push, PR, merge or Mac mini install. Carter's six decisions of 2026-12-23 hold: six stickers in view and a waiting stack for 7–10 pieces; faint white facet lines kept on the finished picture; three background variants per scene (`day`, `sunset`, `night`, one subject geometry); storybook 椰子糖 inside the cut pieces; a tap on an empty space says its number while placing stays drag only; the first look has `raceCar` and `fireEngine`.
- Registration (VisaCore): `stickerPuzzleBigPieces`, `stickerPuzzleMatchNumbers`, `stickerPuzzleChallenge` appended last (44 kinds), after the maze in `playableKinds`, all three in `defaultOffKinds`, their own 試玩 before a star, ticket family `sticker-puzzle`, generated, practice only (chance 1, slots `picture`, no right choice), weekly area 觀察・配對, the pen-board header; `ActivityCard` arms from `StickerPuzzleCopy`; `stickerPuzzle.*` keys speak 椰子糖 as 椰子倘 (screen text keeps 椰子糖).
- Resources: `Resources/StickerPuzzle/scenes.json` (the built-in scenes' geometry as shipped; credits name the pictures), its README (provenance; flags the fire engine's eyes in the windscreen for Carter's review) and six 3200 × 1800 baseline JPEGs; `scripts/bundle.sh` copies the folder and fails without `scenes.json`.
- App (`Sources/VisaGames`): the AppModel extension sits under its own MARK right before the maze's (both lanes, the shared scene bag saved after the facts, peeks / tapped spaces / placed / two left / wrong space / hint / cheer lines, practice-only finish after the 3.2 s celebration, held under parent controls and stamped once on Return, a 試玩 unlocking only its card, 貼紙設定's three switches); host route; `StickerPuzzleBoardView` (drag only: a press that never moves peeks, a tapped empty space says its number, a drag past 12u peels the sticker off and grows it about the pen tip, snap / wrong space with wobble / silent return, refill slide from the waiting stack, hover lift, 20 s re-prompt, Reduce Motion); `StickerPuzzleRenderer` (catalog loaded once, picture decoded once, stickers cut at board scale and screen resolution, pastel pieces when a picture is missing); `StickerPuzzleDrawing` (watermark 22 / 15 / 10%, placed pieces through one path, cut lines, numbers with a cream halo, die-cut stickers with red badges, the coach's nudge and dotted way, headlights, sparkles, the scene's cheer and 椰子糖's photo sticker in the empty tray, faint facet lines); `StickerPuzzleSound` (bundled clip or built-in sound at 0.8 × 旁白音量, no wrong-answer sound); `ParentStickerPuzzleSettingsView` (貼紙設定: 英文數字, 點空格讀號碼, 砌好後保留白色切線) and `StickerPuzzleIconView` (each card's 16:9 well); parent card suggested stars; `stickerPuzzle_` config changes.
- Tests: new group sticker-wiring (5; source guards with in-memory negative controls) registered after the sticker block; sticker-catalog gained the shipped-folder check and cantonese-pronunciation the `stickerPuzzle.*` check; oracles changed for 44 kinds, 21 ticket families (11 absent from the default pool), 26 pen-board headers, 24 special prompt routes per lane, and the narration level's readers (`StickerPuzzleSound` added).
- Box evidence beyond `scripts/test.sh` (scratch, deleted): the five new view files and the host / panel / card call sites type-check verbatim in Swift 6 mode against the built VisaCore and stand-in SwiftUI / AppKit / CoreGraphics / ImageIO / AVFoundation modules (three mutants rejected); the AppModel extension copied verbatim into a stand-in model and linked with VisaCore ran 39 of 39 checks (child lane with peeks, wrong drops, hint, every placement and one unassisted stamp; 挑戰版 ★★ 試玩 with 10 pieces and refills on the other scene; a finish held under parent controls and stamped once; 貼紙設定 parent-only, saved, read at the next deal).
- Linux (`env PATH=/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:/usr/bin:/bin LD_LIBRARY_PATH=/home/box/.local/swiftlibs bash scripts/test.sh`): the resumed session's first run (13:26:54 HKT) stopped at `PromptDispatchTests` as expected (no app arm yet); after the app side, a run (14:03:53) stopped at `TicketFamilyTests` (the families absent from the default pool, 10 → 11); final tree 14:12:33–14:14:43 HKT (131 s by `/proc/uptime`), exit 0, 78 groups / 717 checks (sticker-wiring's four contract tests: 12, 12, 16 and 8 named checks, 38 in-memory controls rejected). `swiftc -parse` on every Swift file in `Sources/` and `Tests/`: 317 files (237 + 80), 0 failures. Simplified-only characters (repo fixture) in the added lines of every modified file and in every new text file: 0.
- Not done: no Mac build or run, no screenshots, no TV / Wacom pass, no UAT; no version bump (Carter assigns; design proposes 0.45.0 / 106); ADR 0028 and the kiosk checklist rows (design §6.6: Slice 2); scenes 3–10, effect clips and background plates (the finished picture squash-hop / drive needs plates).

## 2026-12-23 — v0.44.2 / 105 (unchanged) — 椰子糖貼紙拼圖 Slice 0: the VisaCore sticker engine

- Written by Claude Code (`claude-opus-5-5`) on `feat/yeyetong-sticker-puzzle` at `9bf02cf` (worktree `/workspace/visa-games-app-sticker-puzzle`); left uncommitted for the session's verification script; no push, PR, merge or Mac mini install. Design: `visa-games-sessions/sticker-puzzle-design-20261222/CLAUDE-ARCHITECTURE-DESIGN.md` plus Carter's six decisions of 2026-12-23 (six visible stickers and a waiting stack for 7–10 pieces; faint white facet lines kept on the finished picture; up to three background variants per scene; storybook 椰子糖 in the scenes, the photo sticker in the celebration; a tap on an empty space says its number, on by default, placement drag only; Slice 1 = app wiring with `raceCar` and `fireEngine`).
- Twelve new VisaCore files, Foundation only, no libm trigonometry / powers / exponentials and no toolchain randomness (source-guarded): `StickerGeometry` (points, polygons, shoelace area with exactly cancelling edge terms, containment, signed distance, simplicity, the convex half-plane clip with canonical crossings, an exact concave clip, ear clipping, Hertel–Mehlhorn convex parts, hull, minimum rectangle, isoperimetric quotient, a raster opening with two 5-7-11 chamfer transforms, aligned raster IoU, the welded vertex pool, T-junction splitting, edge-cancelling merge), `StickerPolylabel` (polylabel, slot-number placement, the badge's clear-spot search), `StickerPartition` (dart seeds, pinned face seeds, Lloyd, convex part ∩ Voronoi cell fragments, weld / split / merge, island repair, exactness and ergonomics validator, cut digest, golden lattice digest), `StickerSceneCatalog` (`visagames.stickerPuzzle.scenes.v1` model, loaders, strict validator, built-in `raceCar` and `fireEngine`), `StickerPuzzleModels` (cards, ladders 5 / 6 / 6, 7 / 8 / 8, 9 / 10 / 10, watermarks 22 / 15 / 10%, recipes, stage layout, board transform, question, deal facts), `StickerPuzzleGenerator`, `StickerPuzzleHistory` (+ store `VisaGames.stickerPuzzleHistory.v1`), `StickerPuzzleSettings` (+ store `VisaGames.stickerPuzzleSettings.v1`), `StickerTrayLayout` (tray cells and waiting stack, hit test, joint scale + badge fit, 1 : 1 pick-up math), `StickerPuzzleBoard`, `StickerPuzzleCoach`, `StickerPuzzleCopy` (HK Traditional + English, keys `stickerPuzzle.*`).
- Built-in scenes: the prototype traces from `work/silhouettes.py`, normalized to 5 decimals: `raceCar` 76 points as traced; `fireEngine` 74 points, dropping the two places where the hand trace crossed itself (points 3–4 under the ladder's end knob, 22–25 at the mirror's notch). Both pass every catalog rule (simple, 40.1% / 50.8% of the board, opening loss 1.14% / 0.22% at 18u, aligned IoU 0.768). 椰子糖's face discs measured on the prototype pictures. Three variant slots each (`day`, `sunset`, `night`, 3200 × 1800 JPEG names; no picture ships in this slice). Fallback seeds for 5–10 pieces authored with the engine (the relaxed seeds of a valid cut, rounded to 4 decimals, re-validated as an authored cut under every recipe of that count). `Tests/VisaCoreTests/Fixtures/sticker-puzzle/prototype-silhouettes.json` is the same catalog as JSON (a test asserts equality).
- Changes from the design's starting values, each measured on the two real silhouettes: (1) a piece's `sliver` loss counts only what the cut adds — the outline's own thin features (vetted once by the catalog's 1.5% rule) are discounted (`StickerOutlineLoss`, rastered once per scene and radius); without it the race car's ~32u rear spoiler failed every 大塊塊 ★ / ★★ cut. (2) Lloyd rounds 3 for ★ / ★★ and 2 for ★★★ (design: 10 / 8 and 4): with full relaxation 44–97% of independent cut pairs per recipe were within 45u of each other (fire engine 大塊塊 ★: median 2.2u), so a returning scene looked the same inside. (3) Re-deals of a returning scene throw their darts at least 0.6 d from its last piece centres and keep the most different cut when none clears 45u. (4) The tray fit's floor is 70% of the scale that fills the cell's box (the design's 0.42 k floor cannot hold for 大塊塊 pieces). (5) Labels are computed after numbering (they depend on the glyph), so `StickerCut` has no labels; `StickerPartitioner.cut(scene:…)` returns nil only when even the fallback seeds fail, so the generator can stand in another scene; `StickerPuzzleHistory.note(_:catalog:)` takes the catalog to close the bag's round; lighting adds `twilight`; settings add `tapEmptyReadsNumber` and `retainFacetLines` (both default on), Codable and read field by field.
- Measured on the box (debug build): every recipe on both silhouettes valid within 24 attempts on 100 of 100 seeds, ≥ 96% within 8 attempts (worst 對號碼 ★★ race car 96/100), no fallback seeds needed; 342 / 342 consecutive deals of one scene cut afresh (smallest move 45.1u); 690 tray stickers, no fallback fit, fill ≥ 0.734, red badge ≥ 17u outside the die-cut; about 25 ms per deal.
- Tests: seven new groups first after the maze block in `TestRunner.main` — sticker-geometry (9), sticker-partition (10), sticker-label-tray (8), sticker-catalog (4), sticker-variety (6), sticker-board (10), sticker-core (4) — plus the shared `StickerTestSupport.swift`; three golden lattice digests are pinned from this box (the Mac mini must reproduce them).
- Linux (`env PATH=/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:/usr/bin:/bin LD_LIBRARY_PATH=/home/box/.local/swiftlibs bash scripts/test.sh`): baseline at `9bf02cf` before any edit, 2026-12-23 08:23:05–08:24:41 HKT, exit 0, 70 groups / 659 checks; a first full run of this tree (09:21:54–09:22:42) stopped at the strict freshness check (a returning fire engine moved 43.9u after 8 re-rolls), which led to changes (2) and (3); final tree 09:29:55–09:32:01 HKT (126 s by `/proc/uptime`), exit 0, 77 groups / 710 checks. A from-scratch build into a separate scratch path shows warnings only in `ProviderBlockedPolicy.swift` (the known `init(contentsOf:)` deprecation) and `CantonesePronunciationTests.swift` (`var prompts`), none in a sticker file. Simplified-only check (repo fixture) over every added line (`SessionTests.swift`, this entry) and the 21 new files: 0 hits.
- Not in this slice: `ActivityKind` registration and every changed oracle, `AppDelegate` / views / renderer / sounds, `Resources/StickerPuzzle` (scenes.json, pictures), the 椰子倘 pronunciation rule for `stickerPuzzle.*`, ADR 0028, kiosk checklist rows, a version bump. Slice 1 note: `NarrationVolumeTests.youTubeContract` lists the files that may name `NarrationVolumeStore`; `StickerPuzzleSound` will need adding there.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build or test run (the golden digests are unverified on macOS), no TV / Wacom pass, no UAT.

## 2026-12-21 — v0.44.2 / 105 — Cantonese pronunciation: 椰子糖 (tong2) and 揀片睇 / 未有片睇 (pin2)

- Written on `feat/yeyetong-car-maze` on top of the UAT round 1 commit `ffb9c72` (worktree `/workspace/visa-games-app-yeyetong-maze`); committed locally, not pushed; no PR, merge or Mac mini install. Carter's Mac mini UAT of 0.44.1 / 104: 「個game嘅logic OK，不過椰子糖嘅發音唔啱」 and 「揀片睇」嘅發音都唔啱. He listened to clip q01 (「揀覑睇！」) and said 「q01 啱」; for 椰子糖 he asked for 「糖」 as tone 2 tong2 (as 倘 / 躺 / 淌).
- `CantoneseSpeech.spoken(_:key:)` (the spoken string only; the screen, the keys and recorded clips keep 片 and 椰子糖): `片` → `覑` for the keys `play.pickVideo` (「揀片睇！」) and `play.emptyAllowlist` (「未有片睇，返車廠啦！」) only, so any other 片 keeps its reading; `椰子糖` → `椰子倘` for keys `gardenMaze.*` only. Mac mini Sinji recordings measured with Praat: Sinji read 片 as pin3 (level); 覑 rises and keeps the aspirated p; 「椰子倘」 dips and rises (tong2), and 倘 / 躺 / 淌 are the same sound in Sinji.
- Scope check: in `Sources/`, the only spoken strings with 片 are those two prompts (every other 片 is parent UI, screen text, accessibility labels, logs or comments); 椰子糖 is spoken only in `GardenMazeCopy` lines, all keyed `gardenMaze.*`.
- Version 0.44.2 / 105 (PATCH, pronunciation fix): `Info.plist`, `ParentSettingsView.versionLabel`, the version oracles (CatBalanceWiring, OrientedLineWiring, PerformanceRecord, WeeklyReportPDF) and the sample `app` version in GardenMazeWiring.
- Tests: new group cantonese-pronunciation (5 checks): the two video prompts spoken with 覑 while `traditionalChinese` / `mainText` keep 片; 11 other keys or senses of 片 unchanged; all 52 gardenMaze.* lines (15 say 椰子糖) spoken with 椰子倘 while displayed titles, help and every family line keep 椰子糖; keys outside `gardenMaze.*`, `en.gardenMaze.*` and English prompts unchanged; source guard that every Cantonese system-voice path passes the prompt key and the copy keeps 片 and 椰子糖.
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `ffb9c72`, 2026-12-21 10:36:20–10:37:58 HKT, exit 0, 69 groups / 654 checks; final tree 10:41:15–10:42:56 HKT, exit 0, 70 groups / 659 checks. `swift test` exits 1 on this Linux box because it also builds the macOS `VisaGames` target (`no such module 'AppKit'`), so the suite is `sh scripts/test.sh`. `swiftc -parse`: 220 files under `Sources/`, 0 failed; 71 under `Tests/`, 0 failed. Simplified-only check (repo fixture) over every added line: 0 hits. `git diff --check` clean.
- `docs/phase-0-kiosk-checklist.md`: one new row 「粵語發音: 椰子糖, 揀片睇 (v0.44.2)」, Pending Mac mini UAT (listening). The three v0.44.1 maze rows are unchanged and still Pending Mac mini UAT.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build of 0.44.2, no listening test of the built app, no UAT.


## 2026-12-20 — v0.44.1 / 104 — 椰子糖車車迷宮 UAT round 1: three cards, fresh routes and gardens, forks on 數住兜風

- Written by Claude Code (`claude-opus-5-5`) on `feat/yeyetong-car-maze` on top of the Batch 2 commit `56ed4ab` (worktree `/workspace/visa-games-app-yeyetong-maze`); committed locally, not pushed; no PR, merge or Mac mini install. Carter's Mac mini UAT of 0.44.0 / 103 with Cedric (4): 車車搵路 and 補條馬路 play well; every game needs more variety (no route twice in a row, changing scenery); 數住兜風＋派禮物 (one S-road) was too easy and too close to the line games; the one card could not give the car games their own stars or on/off. The work ran over three sittings (usage limits at 12:30 and 17:39 HKT; resumed after each reset with the uncommitted work kept).
- Three cards instead of one: `ActivityKind.gardenMazeCarWalk` 椰子糖車車搵路, `.gardenMazeFixRoad` 椰子糖補條馬路, `.gardenMazeCountDelivery` 椰子糖數住兜風 (raw values listed last; after 貓貓天平 in the grid; each default-off with its own stars, its own 試玩 before a star, its own well art: maze / broken road with tray / forked number road). The ticket's stars pick the card's ★ / ★★ / ★★★ bank (the 試玩 walks ★ → ★★ → ★★★); every star off hides the card. One ticket family `garden-maze` for the three (the 貓貓天平 idiom). 迷宮設定 keeps only 英文數數 and lists what each star deals; 數數範圍 and the car game switches are gone (the stars replaced them). Every switch over `ActivityKind` handles the three (VisaCore catalogue, cards, generator, performance catalogue, status slot, weekly area / words; app host, AppModel lanes, dispatch, facts, legacy shell, recorder, parent card, settings).
- The old card's saved data (`GardenMazeLegacy`): "gardenMaze" stars go to each car game the old 迷宮設定 had on (one turned off gets none; a card's own entry wins); its 試玩 date unlocks all three; 英文數數 is kept from the old 迷宮設定 payload; old records stay 手眼・畫線. `MissionGameAssignmentStore` and `ParentPlaytestLogStore` read the old key; AppModel's init rewrites both once (`GardenMazeLegacy.migrate`, logged) before loading them.
- Route banks (handcrafted, pre-checked with the session's Python design aid, checked again by the suite as written and mirrored): 車車搵路 15 mazes (5 per star; two U-turn mazes; new goal props 雪糕車 and 野餐墊), 補條馬路 12 maps (4 per star: ★ no wrong tile meets the car's road, ★★ one, ★★★ all three; entries from every side), 數住兜風 12 forked routes (4 per star). `GardenMazeHistory` (UserDefaults `VisaGames.gardenMazeHistory.v1`): a deck per card and star deals the whole bank before any route comes back, never a route twice in a row (also across a relaunch); six themes rotate the same way across the three cards. Item ids `gardenMaze.v2.…`.
- Six garden themes (`GardenMazeTheme`, drawn by the new `GardenMazeThemeArt.swift`): 陽光花園, 繡球草地 (0.44.0's look), 海邊公園, 秋日楓葉徑, 櫻花小路, 黃昏燈籠園; sky, hills, hedges, florets, flowerbed and roadside accents, the fix-road lawn and sand, the rainbow road and the car's trim and seat change; outlines, cream roads, arrows and 椰子糖 stay; the header capsule names the theme.
- 數住兜風 with forks: 2 / 3 / 4 forks (★★★ with three-way forks) and 1–5 / 1–6 or 1–7 / 1–8 or 1–10; the right way's first stone shows the next number, each wrong lane (a short dead end with a nook) another number; stones coloured by number. At a fork the car stops and Stampy asks 「…之後係幾號呀？揀啱條路！」; at a wrong lane's stone: a soft bump, the curious look, 「呢個係…號，我哋搵緊…號呀！揸返去路口睇吓！」, the stone shakes and dots glow back to the fork (never a miss, no reset). Records gain `forks_reached`, `forks_total`, `wrong_turns`, `theme`.
- Start arrow: on 補條馬路 and 數住兜風 the green arrow stands `GardenMazeLayout.startBadgeGap` (104u) behind the start along the road, clear of the waiting car's rear (0.44.0: 62u, under it); 補條馬路's starts moved to x 170.
- `SystemSpeechPrompt.swift:295`: the unused `index` binding is gone (`for unit in units`), speech unchanged.
- Version 0.44.1 / 104: `Info.plist`, `ParentSettingsView.versionLabel`, the version oracles (CatBalanceWiring, OrientedLineWiring, PerformanceRecord, WeeklyReportPDF).
- Tests: new group garden-maze-variety (7: deck rotation, theme rotation, theme legibility, the history store, the old card's data, a wrong lane's soft bump, forks scaling with the stars); garden-maze-pack rewritten (4: the three banks' rules per star as written and mirrored, fork geometry, full drives, every wrong lane bumping once, deals by star); garden-maze-core rewritten (4); garden-maze-wiring rewritten (5, with in-memory negative controls); walker, batch-2 and oracle updates for 41 kinds / 38 playable (ActivityCard 41 × 7 fixture, Activity, CatBalanceCore, HanziTap, HanziWrite, MissionGameAssignment, PatternSortCore, PromptDispatch 21 special routes, QuestionGenerator, StatusChipLayer, StatusClock, TicketFamily).
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `56ed4ab`, 2026-12-20 11:51:05–11:52:29 HKT, exit 0, 68 groups / 648 checks; final tree 22:05:13–22:06:52 HKT, exit 0, 69 groups / 654 checks. `swiftc -parse` on all 220 `.swift` files under `Sources/`: 0 failed. Simplified-only check (repo fixture) over every line added since `56ed4ab` and every new file: 0 hits across 56 paths. `git diff --check` clean.
- Beyond the suite (session folder, not the Mac build): the six maze view files plus the verbatim call sites (CanvasActivityHost's route, ParentSettingsView's 迷宮設定 call, ParentGameCard's well arm and star line) type-check under `-swift-version 6` against the built VisaCore and the stand-in SwiftUI / AppKit (extended with `Gradient` / `.linearGradient`, `foregroundStyle`, `lineLimit`, `minimumScaleFactor`, `font`): exit 0; two wrong-type mutants fail. The AppModel extension, copied verbatim into a stand-in model with VisaCore linked, passes 47 scenario checks (each card and star deals its own bank in a new garden and saves the history; a 數住兜風 round asks at the fork, names the wrong lane's number, never says the old dead-end line, counts 1–5 in order and stamps once, unassisted; a 補條馬路 試玩 unlocks only its own card; 英文數數 is parent-only with its config_change); a mutant without the wrong-lane line fails. The route banks were designed and pre-checked with a Python aid (`geom/`), then checked by the suite.
- A from-scratch `swift build --product VisaCoreChecks` (scratch path in /tmp) exits 0; its only warning is the existing `init(contentsOf:)` deprecation at `ProviderBlockedPolicy.swift:101` (19×), untouched here. The unused `index` in `SystemSpeechPrompt.swift` is in the app target, which does not build here: the edit is checked by `swiftc -parse` only.
- `docs/phase-0-kiosk-checklist.md`: the three v0.44.0 maze rows are replaced by three v0.44.1 rows (椰子糖車車搵路, 椰子糖補條馬路, 椰子糖數住兜風; the first also covers the upgrade from 0.44.0), each Pending Mac mini UAT. ADR 0027: the UAT round 1 amendment (three cards, the old card's data, banks and decks, six themes, forks, the start arrow) and its row in the delivery table.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no listening test (the fork and wrong-lane lines on the system voice), no UAT. The stand-in type-check is evidence about names and types, not about how the real SDK lays out or renders the themes; the themes were not rendered here.
- Evidence: `/workspace/visa-games-sessions/yeyetong-maze-uat1-20261220/`.


## 2026-12-20 — v0.44.0 / 103 — 椰子糖車車迷宮 Batch 2: 補條馬路 and 數住兜風＋派禮物 playable (all three car games)

- Written by Claude Code (`claude-opus-5-5`) on `feat/yeyetong-car-maze` on top of the Slice 1 commit `d15f02f` (worktree `/workspace/visa-games-app-yeyetong-maze`); committed locally, not pushed; no PR, merge or Mac mini install. Written 2026-12-19 evening; the session stopped at a usage limit at 20:52 HKT with it uncommitted; reviewed, finished and checked after 01:15 HKT on 2026-12-20. Version 0.44.0 / 103 (MINOR, new capability: Carter's batch plan bumps once both remaining car games are playable).
- The card stays one card: `GardenMazeSubmode.isImplementedInUI` is now true for all three, so 迷宮設定's enabled car games are all dealt (child tickets, the card's 試玩, and a 試玩 button on each car game's row in 迷宮設定); each car game turns off until the last one, which stays on. The guard stays for any future sub-mode and is still tested with a 車車搵路-only build.
- 補條馬路 (`GardenMazeFixRoadScene` in the new `GardenMazeRoadScenes.swift`, mockup 02): a lawn map with sandy roads, the dashed empty slot, three roads on to 泡泡洗車屋 / 魚仔小食檔 / 花園長凳 (two closed by a picket fence), the green arrow, and a wooden tray of three tiles shown as they would lie (no rotation). Tap first, drag second (12u / 0.6 s, `GardenMazeLayout.dragThreshold` / `tapSeconds`): a tap flies the tile in (0.35 s); a drag carries it on the pen at full size, lighting the slot and the roads it would join within 140u, snapping in within 90u, floating back otherwise (no try counted); a pen or pointer hovering over a tray tile (`onContinuousHover`, no press) lights those roads softly and never places anything. The right tile stays (the road lights up once, a coral flag appears on its place); a wrong one wobbles and floats back by 1.2 s (never a miss); placing the right tile ends any wobble at once. The car at the empty slot meets a socket dead end with its own line and the tray glows (also after 8 s still, `GardenMazeCoach.trayGlows`). The red convertible drives on across the tile.
- 數住兜風＋派禮物 (`GardenMazeCountScene`, mockup 03): a pastel rainbow road to a flower arch with the coral arrow under it; numbered stepping stones (1–5, or 1–10 from 迷宮設定) bloom with a pop and petals as the sky-blue convertible reaches each; paw prints behind the car; each friend's mailbox (兔仔, 鴨仔, 松鼠: roof colour and door sign) takes its envelope, flag up, when the car pulls up or on a tap near the car (`GardenMazeCountDeliveryPuzzle.mailbox(at:)`).
- Shell (`GardenMazeBoardView`): a press is routed to a tray tile, a friend's house or the car; tiles and gifts are applied on the local board copy and committed; the board commits on a bloom or a gift too, so numbers come as each stone is reached. AppModel (the one garden-maze extension): the broken edge says 「呢度斷咗，要搵塊路補返！」; a tile try says 「駁好喇！」 or 「條路仲未駁得通，試吓第二塊？」; each bloomed number is queued (`number.N.yue`, the English word after it with 英文數數); each gift's line is queued; on the counting road the arrival line is queued after the last number.
- VisaCore: `GardenMazeBoard` keeps `placedAt`, `bloomTimes`, `deliveryTimes` (the successor rule covers them) and `tapMailbox(_:now:)`; `GardenMazeLayout.trayTile(at:)`, `snaps`, `previews`, `carHeadroom`; `GardenMazeCopy.stoneEnglish`, `playtest(_:)`; 「最少要開一款玩法。」. Pack: three 補條馬路 approach roads (f01, f02, f04) and f05's north road moved from y 190 / 196 to 212, so 椰子糖's head (90u above the road at car scale 0.8) never hides under the header (116).
- Tests: new group garden-maze-batch2 (5: tray pick-up / snap / preview; all 10 broken-road faces played through wrong tiles then the right one, including a right tile during a wobble; blooms and gifts with their times; every drivable road of all 32 puzzle faces at y ≥ 206; the tray glow); garden-maze-core and garden-maze-pack updated for three live car games (300 mixed deals never repeat a sub-mode's recent puzzle); garden-maze-wiring updated (the shell's three scenes, press routing, tap / drag / snap, hover that never places, the queued numbers and gifts, a 試玩 per car game) with new in-memory controls. Version oracles: CatBalanceWiring, OrientedLineWiring, PerformanceRecord, WeeklyReportPDF.
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): 2026-12-20 01:22:21–01:23:44 HKT, exit 0, 68 groups / 648 checks. `swiftc -parse` on all 69 `Sources/VisaGames/*.swift`: 0 failed. Simplified-only check over every line added since `d15f02f` and every new file: 0 hits.
- Beyond the suite (session folder `typecheck/`, not the Mac build): the five garden-maze view files and the `CanvasActivityHost` / `ParentSettingsView` call sites type-check under `-swift-version 6` against the built VisaCore and the stand-in SwiftUI / AppKit module (extended with `onContinuousHover` / `HoverPhase`): exit 0. The verbatim AppModel extension with VisaCore linked passes 44 scenario checks, adding a 補條馬路 round (broken edge, a wrong tile, the right tile, the drive and stamp) and a 1–10 counting round with 英文數數 (ten numbers in order, queued, each with its English word; every gift's line; the arrival queued last; one stamp, never assisted). Approximate PIL renders of the two new screens (`geom/render-f01-*.png`, `geom/render-h01-*.png`) found the road-height problem above.
- `docs/phase-0-kiosk-checklist.md`: the 車車搵路 row now reads v0.44.0 (all three car games in 迷宮設定, each with 試玩); new 補條馬路 and 數住兜風＋派禮物 rows, Pending Mac mini UAT. ADR 0027: Batch 2 boards, hover preview, the wobble rule, the playability guard after Batch 2.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass (including whether the pen's hover reaches `onContinuousHover`), no listening test, no UAT.
- Evidence: `/workspace/visa-games-sessions/yeyetong-maze-batch1-20261219/`.

## 2026-12-19 — v0.43.9 / 102 (unchanged) — 椰子糖車車迷宮 Batch 1, Slice 1: the card, 車車搵路 playable, 迷宮設定

- Written by Claude Code (`claude-opus-5-5`) on `feat/yeyetong-car-maze` on top of the Slice 0 commit `9a4b7a3` (worktree `/workspace/visa-games-app-yeyetong-maze`); committed locally, not pushed; no PR, merge or Mac mini install. The session stopped at a usage limit at 16:01 HKT with this slice written but uncommitted; it was re-read, finished and checked after 20:15 HKT. Version stays 0.43.9 / 102 by Carter's batch plan (Batch 2 bumps to 0.44.0 / 103).
- The card: `ActivityKind.gardenMaze` (raw `gardenMaze`, listed last), 「椰子糖車車迷宮」 / "Coconut Candy's Car Maze", 「車車迷宮」; in `playableKinds` right after the six 貓貓天平 cards and in `defaultOffKinds`; 試玩 before a star (`requiresPlaytestBeforeStars`); its own ticket family `"garden-maze"`; practice only (`isPracticeOnly`, chance 1, no right choice, `match_mode: guided`); generated; `StatusRoute.lineMatchFamily`; weekly area `.pen` with no practice family (no golden changes); 迷宮 leaves 未做好.
- Batch 1 playability guard: the app's only deal call, `makeGardenMazeBoard`, goes through `GardenMazeGenerator.make` without naming a build, so only `GardenMazeSubmode.availableInCurrentBuild` (車車搵路) is ever dealt, for child tickets, the card's 試玩 and 迷宮設定's 試玩 alike; 補條馬路 and 數住兜風＋派禮物 keep their models, packs, settings and tests.
- App (`Sources/VisaGames`): `GardenMazeBoardView` (the shell: 貓貓天平's header with Stampy, the line and the visa ticket; the pen on a local copy of the board, committed on pen-up and whenever a line is due; the 20 s re-prompt and the waiting line; a sub-mode switch whose 補條馬路 / 數住兜風＋派禮物 arm is the Batch 2 hook) with 車車搵路's scene: `CatBalanceDrawing.pictureBook` behind a sand panel, cream corridors and gate roads, green hedges with a darker side, one `#3A2718` outline, leaves and lavender florets, a hydrangea in every flowerbed, the green start and coral goal arrows, the garage or fish treats beyond the coral arrow, the dotted trail, lilac buds on dead ends found, the junction shimmer, the ghost dots, the waiting ring, the car and 椰子糖, the finish drive and petals. `GardenMazeCarView` (the chunky convertible in car units, a paint per sub-mode: yellow / mint / pink door for 車車搵路, red and sky blue ready for Batch 2), `GardenMazeCharacterView` (the 貓貓天平 butterfly sticker read through `CatBalanceArt`, never copied, clipped at the cabin rim; a vector cat when the file is missing; poses per mood; the 「?」 and sparkles drawn unmirrored), `ParentGardenMazeSettingsView` (迷宮設定 beside 天平設定: the three car games with their ladder, 補條馬路 and 數住兜風＋派禮物 greyed 「即將推出（Batch 2）」, 數數範圍, 英文數數, 「試玩 車車搵路」) and `GardenMazeIconView` (the parent card's 16:9 well art, a Canvas with no size of its own). AppModel: one `// MARK: - 椰子糖車車迷宮` extension (lanes, deal, facts, the prompt, commits, the waiting line, the finish after a 2.2 s celebration through `applyEntrySuccess(assisted: false)`, the parent-controls hold, 迷宮設定 setters with `config_change` `gardenMaze_*`), plus one line each in `selectDifficulty`, `resetTaskRound`, `dealFacts`, `dispatchSpokenPrompt`, `startPlaytest`, `discardPlaytestCover`, `returnToChild` and the legacy shell; `CanvasActivityHost`, `ParentGameCard`, `ParentSettingsView`, `PerformanceRecorder`. Lines are queued with an interrupt (a recorded `gardenMaze.*` clip wins), at most once in 8 s each; nothing names `NarrationVolumeStore`.
- VisaCore additions: `GardenMazeCoach` (mood; trail; junction shimmer after 0.4 s; ghost dots after 8 s along the next 280u of the way to the goal; the 20 s re-prompt; the finish drive), `GardenMazeWalkPuzzle.goalPropRect` (in the layout footprint), `GardenMazeCopy.arrive` and per-sub-mode panel lines; the walker's and coach's timed spans compare against their deadline (`now < start + span`), because `now − start` drifts below the span in floating point.
- Tests: new groups garden-maze-coach (3) and garden-maze-wiring (5: registration; route, lanes, deal and the Batch 1 guard; practice-only finish held under parent controls; the board shell and Batch 2 hooks; the parent well and 迷宮設定), each source contract with in-memory negative controls (6 + 1, 5, 5, 3 + 1). Oracles updated for the 39th kind: ActivityCard (39 × 7 fixture), Activity, CatBalanceCore, HanziTap, HanziWrite, MissionGameAssignment, PatternSortCore, PerformanceRecord, PromptDispatch (19 special routes per lane), QuestionGenerator, StatusChipLayer (21 hidden-chip boards), StatusClock, TicketFamily (20 families).
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): 2026-12-19 20:26:07–20:27:28 HKT, exit 0, 67 groups / 643 checks. `swiftc -parse` on all 68 `Sources/VisaGames/*.swift`: 0 failed. Simplified-only check (repo fixture) over every line added since `9a4b7a3` and every new file: 0 hits.
- Beyond the suite (session folder `typecheck/`, not the Mac build): the four new app files, and the new `CanvasActivityHost` / `ParentSettingsView` call sites copied verbatim, type-check under `-swift-version 6` against the built VisaCore and a stand-in SwiftUI / AppKit module written for the calls they make (exit 0; 3 view mutants and 2 extension mutants fail as expected). The AppModel extension, copied verbatim into a stand-in model with VisaCore linked, runs 30 scenario checks (dead end and arrival lines, a stale commit refused, the stamp after the celebration and never assisted, a finish held under parent controls and stamped once on Return, the 試玩 unlocking the stars, 迷宮設定 rules and `config_change`, the line cooldown): all pass. Approximate PIL renders of two maze faces (`geom/render-*.png`) checked the layout against mockup 01; 0.8 is the largest car scale that keeps 椰子糖's head under the header from a row-1 start in the 6 × 4 frame.
- `docs/phase-0-kiosk-checklist.md`: one 「椰子糖車車迷宮 · 車車搵路」 row, Pending Mac mini UAT. ADR 0027 gains the hints and the finish drive.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no listening test (how Sinji reads 「椰子糖」), no UAT. The stand-in type-check is evidence about the code's names and types, not about how the real SDK lays out or renders it.
- Evidence: `/workspace/visa-games-sessions/yeyetong-maze-batch1-20261219/`.

## 2026-12-19 — v0.43.9 / 102 (unchanged) — 椰子糖車車迷宮 Batch 1, Slice 0: the VisaCore maze engine

- Written by Claude Code (`claude-opus-5-5`) on `feat/yeyetong-car-maze` from `origin/main` @ `0999120dbb9cd43735efe985fa0bc76fa6bc9242` (worktree `/workspace/visa-games-app-yeyetong-maze`); committed locally, not pushed; no PR, merge or Mac mini install. Carter (2026-12-19): one card 「椰子糖車車迷宮」 (`.gardenMaze`) with three car sub-modes, 車車搵路 / 補條馬路 / 數住兜風＋派禮物, instead of the design's four cards (`maze-design-20261219/DESIGN-YEYETONG-MAZE.md`, mockups `yeyetong-maze-0{1,2,3}-*.png`). The first attempt stopped at a session limit (11:03 HKT) with everything uncommitted; this commit is its draft, finished.
- ADR `docs/decisions/0027-garden-maze.md`: the one-card decision and why, green start / coral goal, practice only (no minute ever deducted), the anti-tunnelling walker, packs, 迷宮設定, the Batch 1 playability guard, the visual direction and the Batch 1 / Batch 2 split.
- New VisaCore files, Foundation only: `GardenMazeGraph` (corridor graph: nodes on centre lines, sampled edges with their own judged half-width, roles from the structure, Dijkstra routes, Bézier and rounded-corner roads), `GardenMazeWalker` (pen-follow reducer on the model clock: grab 90u, slide on within the 150u lead, at most 60u per event, 20u sub-steps, junction pause until 30u into a way, 24u backing-up dead-band, dead ends found once, soft 6% bump at most once per 0.6 s, pen lifts never move the car, a pen-down on the goal says start from the car and slides on, `wayToGoal` for an idle hint, `isSuccessor`, `resultFields`), `GardenMazeModels` (sub-modes with `isImplementedInUI`, layout keep-outs, the three puzzle models, `GardenMazeQuestion`), `GardenMazePack` (7 車車搵路 mazes, 5 補條馬路 maps, 4 數住兜風＋派禮物 roads; recent-3 per sub-mode; deterministic deals), `GardenMazeBoard` (one round: walker, tile in the slot, stones bloomed, gifts delivered; deal facts), `GardenMazeSettings` + `GardenMazeSettingsStore` (`VisaGames.gardenMazeSettings.v1`), `GardenMazeCopy`.
- Not in this commit: `ActivityKind.gardenMaze` and every app or oracle change (Slice 1, the next commit), so this tree's app target compiles as before.
- Tests: four new groups first in `TestRunner.main` — garden-maze-graph (5), garden-maze-walker (10), garden-maze-pack (4), garden-maze-core (5). The brute-force scan drives every walled neighbour pair of every maze, as written and mirrored (98 pairs over 14 maze faces, cross-checked per face against the hedges drawn; counted independently in Python, `geom/walled_pairs.py`), and 50 crossings over a whole flowerbed block, with the pen every 2u: the car never leaves its cell, every hedge gives a soft bump. Fixed on resume: the scan's coverage floor (`> 150` was a guess, the packs have 98 pairs) and `GardenMazeBoard.wobblingTile` (compared `now − at` against 1.2 s, which drifts below the span in floating point; it now compares against the deadline).
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `0999120`, 2026-12-19 10:18:29–10:20:19 HKT, exit 0, 61 groups / 611 checks; this commit's tree 15:24:42–15:26:04 HKT, exit 0, 65 groups / 635 checks. Simplified-only check (repo fixture) over added lines and the new files: 0 hits.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no UAT.
- Evidence: `/workspace/visa-games-sessions/yeyetong-maze-batch1-20261219/`.

## 2026-12-18 — v0.43.9 / 102 — Parent Settings layout: full-width game card wells, no blank gaps in 字母設定

- Written by Claude Code (`claude-opus-5-5`) on `feat/letters-uvwxyz` on top of the local G5 commit `15ba2ae9a6779d897957a6aff8f3bc2f780cabed` (worktree `/workspace/visa-games-app-letters-uvwxyz`); left uncommitted for Carter's review; no push, PR, merge or Mac mini install. Carter's TV photos of v0.43.8 (家長 → 遊戲): all six 貓貓天平 cards and 中文字 · 翻字卡 drew their preview well as a tiny label pill with no art, the two 英文字母 ABC wells were only as wide as their art, and 字母設定 had tall blank gaps above and below its second preset row.
- Cause (read from the photos and the code, not observed on a Mac): v0.43.8 is the first build with empty preset slots on the default 遊戲 page (G5's second row: 近 90 日練過, 睇吓練習建議 and three empty slots), each `Color.clear.frame(maxWidth: .infinity, minHeight: 1)` with no height limit. A row that tall needs a layout pass that offers those slots a definite height; in such a pass the stacks share height out by flexibility, and the 16:9 wells, which could shrink, can be squeezed. A squeezed well is drawn at its content's minimum. The photos show exactly that: for Canvas art, an empty capsule (about 14.5 × 5.5 pt in a 30.5 × 21 pt box, the pill's padding around a zero-size label) while the same 「翻字卡」 label is legible in the ABC wells, which are the size of their fixed art (about 132 × 92 pt). A `.plain` Button laying its label out at its ideal size (the audit's reading) would have left the label legible. The fixes hold under either reading.
- Wells (`ParentGameCard.ParentGameArtWell`): the sky fill is the well's size, `.aspectRatio(16 / 9, contentMode: .fit)`, `.frame(maxWidth: .infinity)` and `.fixedSize(horizontal: false, vertical: true)`: 16:9 of the card's width, with a height no stack can squeeze. The art, the short-label pill (top-leading) and the hover play glyph are overlays and cannot resize it; clip and border as before. The well takes the tap itself (`.contentShape(Rectangle())`, `.onTapGesture`) with button semantics (`.accessibilityAddTraits(.isButton)`, the same label, a default `.accessibilityAction`) instead of a `.plain` Button. Each kind draws the same art as before.
- Allowlist cards (`ParentSettingsView.AllowlistVideoCard`), the same pattern hardened the same way: the 16:9 box was `.aspectRatio` on the thumbnail inside a `.plain` Button, so it followed the thumbnail's own size (the loading spinner, the failure icon, and the 4:3 `hqdefault` image, which made the box 4:3). Now a clear 16:9 box of the card's width with a fixed height is the size, the thumbnail is clipped and outlined at it (the 4:3 image's top and bottom, YouTube's letterbox bars on 16:9 videos, are cut off), the play glyph and length chip are overlays, and the box takes the tap. `AllowlistThumbnail` and its fixed-frame uses are unchanged.
- 字母設定 (`ParentPracticeItemPicker`): an empty preset slot, in a loaded row and in the loading stand-in, is now `Color.clear.frame(maxWidth: .infinity).frame(height: ParentPickerMetrics.presetHeight)`, the buttons' fixed height (build 80: every picker block has a fixed height). Row-slot logic unchanged.
- Review of every `Sources/VisaGames/Parent*.swift`: no other open-ended height on the parent scroll page (every `Spacer` is in an `HStack`; every Canvas, vector and letter icon outside the well has a fixed frame; the inline preview player is 380 pt tall; the playtest cover and the corner entry are outside the scroll view). Not changed: `ParentEagerRows`, the scroll diagnostics, which art each kind draws.
- Version 0.43.9 / 102 (PATCH, layout fix): `Info.plist`, `ParentSettingsView.versionLabel`, the version oracles in `CatBalanceWiringTests`, `OrientedLineWiringTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`. `docs/phase-0-kiosk-checklist.md`: one 「家長 layout (v0.43.9)」 row, Pending Mac mini UAT.
- Tests first: new `ParentLayoutTests` group (3 checks, after parent-scroll): source guards over the well, the allowlist box and both empty slots, with 13 + 9 + 7 in-memory negative controls (the verbatim 0.43.8 code among them). Against the unchanged sources (2026-12-18 09:35:18–09:36:32 HKT): EXIT=132 at `ParentLayoutTests.swift:130`, 「the sky fill is the well's size」.
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `15ba2ae`, 2026-12-18 09:27:34–09:28:51 HKT, exit 0, 60 groups / 608 checks; final 09:40:41–09:41:58 HKT, exit 0, 61 groups / 611 checks. A from-scratch `swift build --product VisaCoreChecks` (scratch path in /tmp) exits 0 with only the pre-existing `init(contentsOf:)` deprecation at `ProviderBlockedPolicy.swift:101`. `swiftc -parse` on the three touched app files: exit 0, no diagnostics. `git diff --check` clean; no Simplified-only character in the added lines or the new test file.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV pass; Mac mini UAT pending. The cause above is inferred from the photos and the code, not observed on a Mac.
- Evidence: `/workspace/visa-games-sessions/parent-layout-fix-20261218/`.

## 2026-12-17 — v0.43.8 / 101 — Letters G5: u, v, w, x, y and z find and write (a–z complete)

- Written by Claude Code (`claude-opus-5-5`) on `feat/letters-uvwxyz`, on top of the local G4 commit `60ee2827b89c217d7daaa533950ea9d31d1aad47` (worktree `/workspace/visa-games-app-letters-uvwxyz`); committed locally, not pushed; no PR, merge or Mac mini install. Carter t474u (2026-12-17): finish the English letter games in the style of ★ 翻字卡 (`tapLetterAll`) and ★★ 搵完寫 (`tapLetterWrite`); batch 3 is u, v, w, x, y and z, following G4 (`60ee282`) and G3 (`4b69fa1`). With it all 26 letters a–z can be found and written. An earlier session on this batch only read the brief and hit the session limit with no change in the worktree; this one resumed after the reset.
- Glyphs (LWT, the same four-line box; u's line is unchanged): v `M40 130 L96 270 L152 130` with a corner at (96, 270); w `M26 130 L61 270 L96 130 L131 270 L166 130`, two v's as wide as m, with corners at (61, 270), (96, 130) and (131, 270); x two slides, `M44 130 L148 270` then `M148 130 L44 270`, crossing at (96, 200), the middle of both; y a little slide `M40 130 L96 270`, then a big slide `M152 130 L64 350` from the other side, through (96, 270) where the little one ends, to the descender line; z `M44 130 L148 130 L44 270 L148 270` with corners at (148, 130) and (44, 270). The corners are named so the car stops there (as k's); none is a turn-back. All five start on the middle line, are centred on x 96 and keep their 46-unit lane ink inside the 190 × 380 box; only y goes below the line. v and w mirror onto themselves, x's second slide mirrors its first, z is unchanged by a half turn. No ball-stick alternate, the design's one-stroke y included: the guide pack is LWT-only (guide §10, locked 2026-10-25), as G3 and G4 left h, m, n, p, q and r.
- Guide (`docs/letter-tap-guidance-spec.json`, guide §9's v–z plan): v "Slide down, stop!" (1.0 s) / "Then slide up!" (1.0 s) with a STOP under the corner ("Stop! Now slide up!", sign (96, 334), m's second STOP spot); w "Slide down, stop!" (0.9 s) / "Slide up..." (0.8 s) / "Down again, stop!" (0.9 s) / "Then up again!" (0.9 s), beats ending at its three corners, STOPs under the two bottom corners only ("Stop! Now slide up!" at (61, 334), "Stop! Now up again!" at (131, 334), 289 u apart); x "Slide down!" (1.1 s), hop "Now the other way!" bowing right, "Down to the middle..." (0.8 s) / "Then all the way down!" (0.8 s), with an ahead (Keep going) sign where the second slide crosses the first ("Keep going, cross over!", sign (16, 200)) and the tray "Last one: slide down!" · "jump up first"; y "Little slide down!" (1.0 s), hop "Now a big slide!" bowing right, "Big slide down..." (1.0 s) / "Then down low!" (0.7 s), with an ahead sign where the big slide meets the little one ("Keep going, down low!", sign (10, 310)) and the tray "Last one: big slide!" · "jump up first"; z "Across, stop!" (0.8 s) / "Slide down, stop!" (1.1 s) / "Then across!" (0.8 s) with a STOP at both corners ("Stop! Now slide down!" at a's sign spot (212, 126), "Stop! Now across!" at n's (−20, 262)). Every sign centre is at least 64 glyph units from every centre line and on the writing board; every cue sits on a beat end, so the demo never pauses (as on the other letters). `scripts/letter_guidance_spec_to_swift.py` writes `abcdefghijklmnopqrstuvwxyz`. HEAD's generator reproduces HEAD's `LetterGuideData.swift` byte for byte (SHA-256 `d65046e7…`); two runs on the new spec give `45131e4d…` and add only v, w, x, y and z (25 lines, none removed); run with `python3 -B`, no `__pycache__` left.
- Mnemonics (`TapLetterCopy.mnemonic`): u "Down and round… / Up, stop! / And down!" (design §8.4); v, w and z say their guide beats ("…" for "..."); x "Slide down! / Now the other way!" and y "Little slide down! / Big slide, down low!", one line per stroke as k and t. Each bank `rhyme_en` matches.
- Words (`Resources/LetterTap/starter-bank.json`, `updated` stays 2026-12-17): u–z go from `anchor_only` to `full` (anchor first; `candidates`, `anchor_gloss_zh` and x's `anchor_highlight` removed; `strokes`, `hint_en`, `rhyme_en` and a picture-gap note added), as k–t did, so no letter is `anchor_only` any more. Each has 5–7 words (design §7.1: 5–12, at least 2 core). HK Traditional glosses: u umbrella 雨遮, up 上面, under 下面, upside down 倒轉, uncle 叔叔 (extra); v van 客貨車, violin 小提琴, vase 花樽, vest 背心, vacuum 吸塵機 (extra); w window 窗, watch 手錶, worm 蚯蚓, watermelon 西瓜, wagon 手拉車, waffle 格仔餅, whale 鯨魚 (extra: wh); x box 盒, six 六, toolbox 工具箱, lunchbox 飯盒, postbox 郵筒 (extra); y yo-yo 搖搖, yogurt 乳酪, yolk 蛋黃, yawn 打喊露, yacht 遊艇 (extra), yak 犛牛 (extra); z zebra 斑馬, zip 拉鏈, zoo 動物園, zigzag 之字形 (extra), zebra crossing 斑馬線 (extra). Beyond the bank's candidates: upside down, uncle, vacuum, waffle, whale, six (design §7.2 rule 2), toolbox, lunchbox, postbox, yawn, zigzag and zebra crossing. Every x word ends in x, highlighted there. fox, ox and taxi stay the f, o and t words: the bank holds each image ID and voice key once (`testBankSchemaAndContent`), so x does not repeat them (x's note says so). Hyphens and spaces are dropped from IDs (`y.yoyo`, `word.upsidedown`).
- Pictures (`LetterWordArtCatalog`, emoji only where one shows the word, no text or digit in a picture (bank rule), no emoji reused): umbrella ☂️, upside down 🙃; van 🚐, violin 🎻, vest 🦺; window 🪟, watch ⌚️, worm 🪱, watermelon 🍉, waffle 🧇, whale 🐳; box 📦, toolbox 🧰, lunchbox 🍱, postbox 📮; yo-yo 🪀, yawn 🥱; zebra 🦓, zip 🤐. Recorded gaps, never dealt: up and under (an arrow reads as arrow, an a word; they need a scene card), uncle, vase (the amphora reads as a jug or a pot), vacuum, wagon (the railway car reads as a train), six (a keycap is a digit), yogurt, yolk (the fried egg reads as an egg, the e anchor), yacht (the motor boat reads as a boat, the b word), yak (the water buffalo is not a yak), zoo, zigzag and zebra crossing. Pictured core words: u 2, v 3, w 5, x 3, y 2, z 2, so every letter can find and write (two needed); every anchor is pictured; u, y and z have exactly two, so neither can be hidden (as q). For UAT: whether 🙃 reads as upside down, 🤐 as a zip and 🍱 as a lunchbox, and whether ⌚️'s face or 📮 shows digits or lettering.
- Word cards: both flipped cards (★ board and ★★ write board) drew the target glyph and then `word.dropFirst()`, so box would have read "x" + "ox". `LetterWord.cardText` now splits a word around its `highlight` (dog → "", "og"; box → "bo", ""; taxi → "ta", "i"), and both views draw the text before the glyph (if any), the glyph, then the text after (if any). Every a–t word keeps the glyph first and the same text after it.
- Board and hint: additive confusables from each letter's bank list, v:"uwy", w:"mv", x:"k", y:"vgj", z:"s" (both board builders; u:"nv" was already there). With the mirror guard a fresh u board leads u, v (n held back) and w leads w, v (m held back); after a clean round, or with the guard off, u leads u n v a b and w leads w m v a b. Now that z is legal a fresh s board leads s, z, c (G4's test updated). The find hint's article is unchanged: "Here's an x!", "Here's a u!", "Here's a v!", "Here's a w!", "Here's a y!", "Here's a z!".
- Parent picker: `LetterAvailability.pickerModel` presets `["abcde", "fghij", "klmno", "pqrst", "uvwxyz"]` (u v w x y z, "ABC group · 6 letters"). Seven primary slots in one row (five groups, 近 90 日練過, 睇吓練習建議) would need about 0.62–0.67 label scale (fontTools estimate for an 820–880 pt row), below the 0.7 floor, so `ParentPracticeItemPicker` takes `primaryRowSlots` and lays the primary presets out in rows of that many equal slots: the five ABC groups fill the first row, then 近 90 日練過, 睇吓練習建議 and three empty slots, so the second row's buttons are as wide as the first's. `ParentTapLetterSettingsView` passes `primaryPresetCount: 6` and `primaryRowSlots: 5`; the loading stand-in (`presetCount: 7, rowSlots: 5`) draws the same two rows (five dashed slots, then two dashed and three empty), so loading → loaded keeps one height. With five slots the tightest shipped label, 「呢個版本未有 · Not in this build」, fits at full size on an 820 pt row (137 of 140 pt); a partly ready u–z group's note would need about 0.93. `minimumScaleFactor(0.7)` is unchanged; one-row callers (`primaryRowSlots` nil) draw as before. Comments: no letter is left without paths; a–z words have image IDs.
- Version 0.43.8 / 101 (PATCH, as F2, G3 and G4): `Info.plist`, `ParentSettingsView.versionLabel`, the oracles in `CatBalanceWiringTests`, `OrientedLineWiringTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`. ADR 0019 gets a G5 addendum; `docs/phase-0-kiosk-checklist.md` one 「字母 u–z (v0.43.8)」 row, Pending Mac mini UAT. G3's entry below still held two placeholders (its session hit the limit before filling them); they now state its logged final run and mutation results.
- Tests (written in the same pass as the sources, not before them as in G4): `LatinGlyphTests` (v–z starts, all 26 supported, exact strokes, corners as joins and as the stroke-order turns, mirror and half-turn symmetry, x's crossing, y's meeting point and tail, centring, ink inside the box, no alternates; new `testUVWXYZFindAndWriteRounds`: a real round per letter from the bank, found and written with no miss, off-road or overshoot; then a pen that runs on 36 u past each corner of v, w and z is one corner overshoot that never moves the car on, and a pen past u's turn-back never moves it on), `LetterGuideTests` (new `testUVWXYZBeatsCuesAndSigns`: beats, cues, signs, hops and trays, beat ends on the corners, the crossing and the meeting point, sign clearance and board bounds, demo timing, a 2 s stall at every STOP corner and at x's and y's ahead signs; the unsupported-letter check now uses "A"), `LetterDealTests` (new `testG5WordsArtAndAvailability`: words, glosses, tiers, fields, highlights, no Simplified-only character in each u–z entry, pictures and gaps, no digit or keycap emoji, no emoji for two words, fox, ox and taxi not repeated, `cardText` for every bank word and both card views, dealt words, all 26 letters ready, u's, y's and z's two pictured words cannot be hidden, confusables, board leads and the n/u and m/w mirror guard; G3's and G4's legal-letter checks now a–z, s's board s z c), `TapLetterBoardTests` (u–z mnemonics, a rhyme for every letter, hint article), `LetterPickerTests` (all 26 ready, the uvwxyz preset with injected not-ready letters, the five presets are the whole ABC path, two-row source guards and the 0.7 floor, a not-ready focus is now v with its core words hidden, no letter without paths), version oracles. HEAD's sources with these tests (scratch copy, `logs/head-with-new-tests.log`, 22:42:13–22:42:59 HKT): the build fails (`LetterWord` has no `cardText`).
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): no baseline re-run (G4's committed tree: 60 groups / 606 checks, entry below). Run 1 (22:42:12–22:42:58 HKT) did not build (a duplicate `pickerView` binding in a new picker guard); run 2 (22:43:49–22:44:55 HKT) stopped with EXIT=132 at `LatinGlyphTests.swift:742`, where the new round test wanted `.cornerReached` at w's first corner, but the engine counts a car within 0.5 u of a corner as there, so it only waits (the expectation now checks the car waits within 0.5 u); run 3 (22:45:57–22:47:18 HKT) exit 0, 60 groups / 608 checks, no compiler warning in that incremental build; the committed tree (these docs included) exit 0, 60 groups / 608 checks (`logs/final.log`). `swiftc -parse` on the five touched app files: exit 0 (a broken copy exits 1). `git diff --check` clean. No Simplified-only character (repo fixture) on any added line.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no listening test, no UAT; no from-scratch build or mutation pass before this commit. How the new emoji, the two preset rows and the x cards draw on the Mac mini's macOS is not checked.
- Evidence: `/workspace/visa-games-sessions/letters-uvwxyz-20261217/`.

## 2026-12-17 — v0.43.7 / 100 — Letters G4: p, q, r, s and t find and write

- Written by Claude Code (`claude-opus-5-5`) on `feat/letters-pqrst`, on top of the local G3 commit `4b69fa1a2f779a73f1a42ddfccb4c17b526d4ca2` (worktree `/workspace/visa-games-app-letters-pqrst`); committed locally, not pushed; no PR, merge or Mac mini install. Carter t474u (2026-12-17): finish the English letter games in the style of ★ 翻字卡 (`tapLetterAll`) and ★★ 搵完寫 (`tapLetterWrite`); batch 2 is p, q, r, s and t, following G3 (`4b69fa1`), F1 (`ec7e84f`) and F2 (`21d14c3`). Batch 3 (u–z) is not started.
- Glyphs (LWT, the same four-line box): p is b's tummy on a stick from the middle line down to the descender line (`M44 130 L44 350 L44 186 …`, cusp (44, 350)); q is g's magic c and turn-back (cusp (148, 130)), then down to the descender line and a small hook the other way, ending at (166, 350) so its lane ink stays inside the box; r rises on n's hill curve from a stick at x 54 and stops just over the top (`M54 130 L54 270 L54 186 C64 150 86 130 114 130 C124 130 132 134 138 140`, cusp (54, 270)); s is one line, round like a c, a slide across and round the other way, unchanged by a half turn about (96, 200); t is `M96 50 L96 270`, then f's 92-unit crossbar `M50 130 L142 130` centred on the stick. r, s and t are centred on x 96; all five keep their 46-unit lane ink inside the 190 × 380 box. No ball-stick alternate.
- Guide (`docs/letter-tap-guidance-spec.json`, letter-tap design §8.4, guide §4 / §9): p "Down low, stop!" (1.2 s) / "Back up a bit..." (1.2 s) / "Round the tummy!" (1.7 s) with b's STOP at the descender turn-back ("Stop! Back up!", sign (−20, 342)); q "Round like a c..." (1.6 s) / "Up the side, stop!" (0.8 s) / "Down low, and flick!" (1.2 s), g's first two beats and STOP ("Stop! Now straight down!", sign (212, 126)); r "Down, stop!" (0.9 s) / "Back up a bit..." (0.7 s) / "Over a little hill!" (0.9 s), n's first two beats and STOP on r's stick (sign (−10, 262)); s "Round like a c..." (0.8 s) / "Slide across..." (0.8 s) / "Round the other way!" (0.9 s), beats ending at the top's leftmost point (52, 166) and the bottom's rightmost point (140, 234), no sign (guide §9: an ahead sign only if UAT shows stalls); t "Straight down!" (1.1 s), f's hop "Now cross it!" bowing left, "Across!" (0.8 s) and f's tray "Last one: across!". Each sign centre is 64 glyph units from every centre line. `scripts/letter_guidance_spec_to_swift.py` writes `abcdefghijklmnopqrstu`. HEAD's generator reproduces HEAD's `LetterGuideData.swift` byte for byte (SHA-256 `b7c4af02…`); two runs on the new spec give `d65046e7…` and add only p, q, r, s and t (24 lines, none removed).
- Mnemonics (`TapLetterCopy.mnemonic`): p "Dive down to the bottom… / Back up, stop! / Round the tummy!", s "Round like a c… / Slide across… / Round the other way!", t "Straight down! / Cross it!" (design §8.4); q "Round like a c… / Up, stop! / Down, and flick!" (g's rhyme with q's flick, guide §9) and r "Down… / Back up, stop! / Over a little hill!" (n's rhyme with r's little hill). Each bank `rhyme_en` matches (p's and s's "..." became "…").
- Words (`Resources/LetterTap/starter-bank.json`, `updated` stays 2026-12-17): q and r go from `anchor_only` to `full` (anchor first, `candidates` / `anchor_gloss_zh` removed, `strokes`, `hint_en`, `rhyme_en`, a picture-gap note), as k–o did in G3; p, s and t keep their twelve words each and get a picture-gap note, as n did. HK Traditional glosses: q queen 女王, quilt 棉被, question 問題, quail 鵪鶉 (extra), quad bike 沙灘車 (extra); r rabbit 兔仔, rocket 火箭, robot 機械人, rainbow 彩虹, ring 戒指, roller 壓路機 (extra, a road roller). question and quail are new q words (q had three candidates), so every letter has the design's 5–12 words.
- Pictures (`LetterWordArtCatalog`, emoji only where one shows the word; no emoji reused): pig 🐷, panda 🐼, penguin 🐧, pencil ✏️, pizza 🍕, pear 🍐, police car 🚓, potato 🥔, parrot 🦜; queen 👸, question ❓; rabbit 🐇, rocket 🚀, robot 🤖, rainbow 🌈, ring 💍; sun ☀️, sock 🧦, sofa 🛋️, seal 🦭, sandwich 🥪, soap 🧼, scooter 🛴, snail 🐌; taxi 🚕, teddy 🧸, tent ⛺️, tomato 🍅, turtle 🐢, train 🚆, tiger 🐯. Recorded gaps, never dealt: puppy (the dog face reads as a dog, the d anchor), pumpkin (only the carved lantern), plane (the aeroplane already pictures j's jet), quilt, quail, quad bike, roller, sausage (the hot dog reads as a hot dog), sailboat (the sailboat already pictures b's boat), seesaw, submarine, table, tap (the potable-water sign reads as drinking water), toes (the foot already pictures a's ankle), tow truck, tram (the tram car reads as a train as much as a tram). Pictured core words: p 8, q 2, r 5, s 6, t 5, so every letter can find and write (two needed); every anchor is pictured. q has no third pictured word: queen uses the crowned-woman emoji (Unicode names it princess, a p word, so UAT checks it reads as a queen), and question uses the red question mark because the label "question mark" measures 203 of the card's 206 units in Baloo 2 ExtraBold (198 inside its border; "question" is 129).
- Board and hint: additive confusables from each letter's bank list, p:"qbdg", q:"pgd", r:"n", s:"zc", t:"flij" (both board builders). With the mirror guard a fresh p board leads p, g (q, b and d held back) and q leads q, g; after a clean round, or with the guard off, p leads p q b d g and q leads q p g d. The find hint's article is unchanged ("Here's a p!", "Here's an r!", "Here's an s!", "Here's a u!").
- Parent picker: `LetterAvailability.pickerModel` presets `["abcde", "fghij", "klmno", "pqrst"]`. `ParentTapLetterSettingsView` shows five presets in the first row (`primaryPresetCount: 5`; the loading stand-in `presetCount: 6`), so 近 90 日練過 stays in the first row. With six slots the tightest label, 「呢個版本未有 · Not in this build」, needs about 0.82–0.89 scale (fontTools estimate for an 820–880 pt row), above the 0.7 floor. Comments: 5 letters without paths; a–t words have image IDs.
- Version 0.43.7 / 100 (PATCH, as F2 and G3): `Info.plist`, `ParentSettingsView.versionLabel`, the oracles in `CatBalanceWiringTests`, `OrientedLineWiringTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`. ADR 0019 gets a G4 addendum; `docs/phase-0-kiosk-checklist.md` one 「字母 p–t (v0.43.7)」 row, Pending Mac mini UAT.
- Tests first (written before any source change): `LatinGlyphTests` (p–t starts, exact strokes, cusps, p is b on a dive, q shares g's c and turn-back and hooks the other way, r rises on n's hill curve, s's half-turn symmetry, t's crossbar is f's on the middle line, centring, ink inside the box, descenders only on p and q, no alternates, turns; new `testPQRSTFindAndWriteRounds`: a real round per letter from the bank, found and written with no miss or off-road, and at p's, r's and q's turn-backs a slide along the descender line or baseline, or an overshoot above the middle line, never moves the car on), `LetterGuideTests` (new `testPQRSTBeatsCuesAndSigns`: beats, cues, sign clearance and board bounds, q and t share g's and f's lines, beat ends on the turn-backs and on s's turning points, demo timing, a 2 s stall at each turn-back), `LetterDealTests` (new `testG4WordsArtAndAvailability`: words, glosses, tiers, fields, no Simplified-only character in each p–t entry, pictures and gaps, no emoji for two words, dealt words, readiness, q's two pictured words cannot be hidden, confusables, board leads and the p/q mirror guard; G3's k–o confusables and legal-letter checks now allow for p–t), `TapLetterBoardTests` (p–t mnemonics, hint article), `LetterPickerTests` (p–t ready, pqrst preset with injected not-ready p–t and q/r, the four presets are the bank's first four ABC groups, first-row source guard, a not-ready focus is now v and the short decks hide e–t, `vwxyz` without paths), version oracles. Seen failing first: EXIT=132 at `OrientedLineWiringTests.swift:261` before the version bump (2026-12-17 17:42 HKT), then at `LatinGlyphTests.swift:19` ("stroke count for p") before the glyphs (17:43 HKT).
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `4b69fa1`, 2026-12-17 17:26:23–17:28:13 HKT, exit 0, 60 groups / 604 checks; first run with the changes 17:45:56–17:47:22 HKT, exit 0, 60 groups / 606 checks; the committed tree (these docs included) exit 0, 60 groups / 606 checks (`logs/final.log`). `swiftc -parse` on the three touched app files: exit 0 (a broken copy exits 1). `git diff --check` clean. No Simplified-only character (repo fixture) on any added line.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no listening test, no UAT; no from-scratch build or mutation pass before this commit. How the new emoji draw on the Mac mini's macOS is not checked (whether 👸 reads as a queen, whether 🚕's roof sign or 🚓 shows lettering).
- Evidence: `/workspace/visa-games-sessions/letters-pqrst-20261217/`.

## 2026-12-17 — v0.43.6 / 99 — Letters G3: k, l, m, n and o find and write

- Written by Claude Code (`claude-opus-5-5`) on `feat/letters-klmno` from `origin/main` @ `20038bbc2f098ebd36048d2149f6cd7f0c3c6cc1` (worktree `/workspace/visa-games-app-letters-klmno`); committed locally, not pushed; no PR, merge or Mac mini install. Carter t473u (2026-12-17): finish the remaining English letter games this week in the style of ★ 翻字卡 (`tapLetterAll`) and ★★ 搵完寫 (`tapLetterWrite`); batch 1 is k, l, m, n and o, following F1 (`ec7e84f`) and F2 (`21d14c3`).
- Glyphs (LWT, the same four-line box): l `M96 30 L96 270`; n is h's hill on a stick from the middle line (`M44 130 L44 270 L44 186 …`, cusp (44, 270)); m has two narrower hills on sticks at x 26, 96 and 166 (centred on 96, its 46-unit lane ink inside the 190-unit box), cusps (26, 270) and (96, 270). k and o keep their authored paths. No ball-stick alternate.
- Guide (`docs/letter-tap-guidance-spec.json`, letter-tap design §8.4, guide §4 / §9): l "Straight down from the top!" (1.2 s); n "Down, stop!" (0.9 s) / "Back up a bit..." (0.7 s) / "Over the hill and down!" (1.5 s) with h's STOP at the bottom ("Stop! Back up!", sign (−20, 262)); m "Down, stop!" (0.9 s) / "Back up, over the hill..." (1.9 s) / "Back up, over again!" (1.9 s) with a STOP at each bottom turn-back, signs (−38, 262) and (96, 334) (under the middle stick, where the car is heading). Each sign centre is 64 glyph units from every centre line, as on a, b, d, e, h and k. `scripts/letter_guidance_spec_to_swift.py` writes `abcdefghijklmnou`. HEAD's generator reproduces HEAD's `LetterGuideData.swift` byte for byte (SHA-256 `e584c205…`); two runs on the new spec give `b7c4af02…` and add only l, m and n. k and o guides are unchanged.
- Mnemonics (`TapLetterCopy.mnemonic`): k "Down from the top! / Kick in, kick out!", n "Down… / Back up, stop! / Over the hill and down!", o "Start at the top… / Round and close it!" (design §8.4); l and m are their guide lines with "…". Each bank `rhyme_en` matches (n's "Down..." became "Down…").
- Words (`Resources/LetterTap/starter-bank.json`, `updated` 2026-12-17): k, l, m and o go from `anchor_only` to `full` (anchor first, `candidates` / `anchor_gloss_zh` removed, `strokes`, `hint_en`, `rhyme_en`, a picture-gap note), as j did in F2; n keeps its eight words. HK Traditional glosses. k kite 風箏, key 鎖匙, kangaroo 袋鼠, koala 樹熊, kettle 水煲, kiwi 奇異果 (extra), kayak 獨木舟 (extra); l lion 獅子, lorry 貨車, leaf 樹葉, lemon 檸檬, lollipop 波板糖, lamp 枱燈, ladybird 瓢蟲 (extra); m moon 月亮, monkey 馬騮, mango 芒果, milk 牛奶, mouse 老鼠, motorbike 電單車, minibus 小巴; o octopus 八爪魚, orange 橙, otter 水獺, ox 牛 (extra), ostrich 鴕鳥 (extra), olive 橄欖 (extra). The k note keeps "No knife or knee".
- Pictures (`LetterWordArtCatalog`, emoji only where one shows the word; no emoji reused): kite 🪁, key 🔑, kangaroo 🦘, koala 🐨, kiwi 🥝; lion 🦁, lorry 🚛, leaf 🍁, lemon 🍋, lollipop 🍭, ladybird 🐞; moon 🌙, monkey 🐒, mango 🥭, milk 🥛, mouse 🐭, motorbike 🏍️; nest 🪺, nose 👃, nut 🌰, noodles 🍜, newspaper 📰; octopus 🐙, orange 🍊, otter 🦦, ox 🐂, olive 🫒. Recorded gaps, never dealt: kettle, kayak (the canoe emoji is a canoe), lamp, minibus (the minibus emoji reads as a van as much as a minibus, and van is the v anchor), net (the goal net reads as a goal), necklace (no emoji; the beads are prayer beads), nurse (the health worker reads as a doctor), ostrich. Pictured core words: k 4, l 5, m 6, n 4, o 3, so every letter can find and write (two needed).
- Board and hint: additive confusables from each letter's bank list, k:"hx", l:"it", m:"nw", o:"cae" (both board builders; n keeps "umhr"). The find hint's article now follows the bank / appendix A ("an" for a e f h i l m n o r s x): "Here's an l!", "Here's a u!"; before this slice only the vowels took "an", so f and h said "a" too.
- Parent picker: `LetterAvailability.pickerModel` presets `["abcde", "fghij", "klmno"]`. `ParentTapLetterSettingsView` shows four presets in the first row (`primaryPresetCount: 4`; the loading stand-in `presetCount: 5`), so 近 90 日練過 stays in the first row instead of moving under 按學校次序. Comments: 10 letters without paths; a–o words have image IDs.
- Version 0.43.6 / 99 (PATCH, as F2): `Info.plist`, `ParentSettingsView.versionLabel`, the oracles in `CatBalanceWiringTests`, `OrientedLineWiringTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`. ADR 0019 gets a G3 addendum; `docs/phase-0-kiosk-checklist.md` one 「字母 k–o (v0.43.6)」 row, Pending Mac mini UAT.
- Tests first (written before any source change): `LatinGlyphTests` (l / m / n starts, exact strokes, two cusps on m, m centred inside the box, no alternates; new `testKLMNOFindAndWriteRounds`: a real round per letter from the bank, found and written on the write board with no miss or off-road, and on n and m a pen sliding along the bottom from a turn-back never moves the car on), `LetterGuideTests` (new `testKLMNOBeatsCuesAndSigns`: beats, cues, sign clearance and board bounds, line rules, m's demo and stall ghosts; new `testGeneratedGuideMatchesTheSpec`: every supported letter's `LetterGuideData` equals the spec JSON and the generator lists exactly the supported letters), `LetterDealTests` (new `testG3WordsArtAndAvailability`: words, glosses, tiers, fields, no Simplified-only character in each k–o entry, pictures and gaps, dealt words, find and write readiness, confusables and board leads; the F2 confusables check no longer needs i/j to end the dictionary), `TapLetterBoardTests` (k–o mnemonics, hint article against every bank entry), `LetterPickerTests` (k–o ready, klmno preset with injected not-ready k–o and l–n, first-row source guard; a not-ready focus is now p and the short decks hide e–o), version oracles. Seen failing first: EXIT=132 at `OrientedLineWiringTests.swift:261` before the version bump (2026-12-17 12:52 HKT), then at `LatinGlyphTests.swift:17` ("stroke count for l") before the glyphs (12:53 HKT).
- Found while testing: the trace engine counts a turn-back as reached once the pen is within half the corridor (27 units) of its tip, so with the pen at the bottom the car can already be a little way back up the stick (as on h); the tests allow that and the engine is unchanged. Running the generator leaves `scripts/__pycache__/`, which `KioskPresentationTests` reads as a file (NSCocoaErrorDomain 256), as F2 noted; it was deleted and the generator re-run with `python3 -B`.
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `20038bb`, 2026-12-17 12:30:34–12:32:30 HKT, exit 0, 60 groups / 602 checks; the final tree (these docs included, before the commit) 2026-12-17 13:11:03–13:12:24 HKT, exit 0, 60 groups / 604 checks (`logs/final-A.log`; G4 re-ran the committed `4b69fa1` with the same count). A from-scratch `swift build --product VisaCoreChecks` (scratch path in /tmp) exits 0 with only the pre-existing `init(contentsOf:)` deprecation at `ProviderBlockedPolicy.swift:101`. `swiftc -parse` on the three touched app files: exit 0 (a broken file exits 1). `git diff --check` clean. No Simplified-only character (repo fixture) on any added line.
- Mutation (session `mutate.py`, after the final run; each mutant swapped in, rebuilt, run and restored): the unmutated control passes; M1 no klmno preset, M2 the first row back to three presets, M3 the loading row back to four slots, M4 kite without a picture, M5 necklace pictured with the prayer beads, M6 minibus pictured with the minibus emoji, M7 m with one cusp and M8 l starting on the middle line are all killed (M1–M8, `logs/mutants.log`). Filled in by G5 from the session logs; G3 committed with these two lines as placeholders.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no listening test, no UAT; how the new emoji draw on the Mac mini's macOS is not checked (🪺 needs macOS 12.3 or later).
- Evidence: `/workspace/visa-games-sessions/letters-klmno-20261217/`.

## 2026-12-17 — v0.43.5 / 98 — 旁白音量: a parent control for the narration level

- Written by Claude Code (`claude-opus-5-5`) on `feat/narration-volume`, on top of the local 0.43.4 commit `221a4ab5b12c1526aca46d264fee698690d120d6` (worktree `/workspace/visa-games-app-narration-volume`); committed locally, not pushed; no PR, merge or Mac mini install. Carter (t470u / t471u): a parent-only control for the narration volume: parent settings only, the minus / plus of the 連一連 weight steppers, default 0.6, kept on this Mac, the next narration at the new level, YouTube volume unchanged.
- Store: `VisaCore/NarrationVolumeStore` (new file), UserDefaults key `VisaGames.narrationVolume`, its own key (not the theme's, 連一連's or any other store's; not the reward snapshot). `load()` returns a Float: a missing key, a value that is not a number (text, "0.8" included; data; a list; a dictionary) or a number that is not finite reads as 0.6; any other number is clamped to 0…1 and rounded to the nearest tenth. `save(_:)` applies the same rule and writes the tenth as a Double (0.7, not 0.699999988). `stepped(_:by:)` counts whole tenths (0.1 a press, no Float drift), `canStep(_:by:)` is false for minus at 0 and plus at 1, `percentLabel(_:)` gives "60%". No cache: every `load()` reads the key.
- Speech: `SystemSpeechPrompt.narrationVolume` is now `private static var narrationVolume: Float { NarrationVolumeStore().load() }` (was `private static let narrationVolume: Float = 0.6`). The 11 `.volume = Self.narrationVolume` lines are unchanged, so the same 8 utterances (`speak`; `speakWordCue`: the Cantonese word, the English word, the follow line; `speakQueued`: the Cantonese word, the English word; `speakEnglish`; the system-voice branch of `speakSequence`) and 3 clip-player sites (`playClips`: the clip and its `.en` clip; `playClipSequence`: all of a sequence's clips) each read the stored level when they are levelled, just before `synthesizer.speak` / `play(atTime:)`. Nothing reads it at init or launch.
- Parent control: in `ParentSettingsView`, a new `ParentSection` 「旁白音量 / Narration volume」 right after 「測試同主題 / Test & theme」 and before the 影片 / 遊戲 / 表現 segment, so it shows on every tab and is not in 進階. Minus, the level in percent, plus, then 「讀出嚟嘅提示；預設 60%；YouTube 影片音量唔變 / Spoken prompts · default 60% · YouTube volume unchanged」. The steppers are a verbatim copy of `ParentLineMatchSettingsView.stepButton` (as `ParentShapeTraceSettingsView` has): SF Symbols `minus` / `plus`, `ChunkyButtonStyle` sunnyPale, corner radius 10, shadow depth 3, line width 2, opacity 0.4 when disabled. `@State narrationVolume` starts at 0.6 and is loaded from the store in `.onAppear`; a press (`stepNarrationVolume(by:)`, parent mode only) saves `stepped(…)`, shows what the store reads back and logs 「parent narration volume — 旁白音量 NN%」. No text input, slider or AppModel change.
- Not changed: YouTube playback, the embed, player volume and mute (`ScopedPlayerView`, `YouTubeEmbedURL`, the watch screen, the parent finder and its existing pause-and-mute script); the Mac's output volume; speech text, voices, rates, delays, sequence timing and which prompts are spoken; the `NSSound` Glass / Tink feedback; theme chips, allowlist, games, review and 進階.
- Version 0.43.5 / 98 (PATCH, UX): `Info.plist`, `ParentSettingsView.versionLabel`, the version oracles in `CatBalanceWiringTests`, `OrientedLineWiringTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`. `docs/phase-0-kiosk-checklist.md`: one 「旁白音量 parent control (v0.43.5)」 row, Pending Mac mini UAT; the v0.43.4 row's last sentence now points to the control instead of the constant.
- Tests first: `NarrationVolumeTests` goes from 1 to 7 checks. Store (4): missing → 0.6 under its own key, beside the theme and 連一連 keys; text, data, list, dictionary, NaN and ±infinity → 0.6, numbers clamped and rounded on load and on save; 60% → 100% → 0% in presses, each saved and read back by a new store, minus / plus stop at the ends, every tenth round-trips as its literal; every load reads the latest save. Speech guard (0.43.4's, now pinning the store read): 26 in-memory negative controls (the 17 earlier ones, plus the constant back, three read-once forms, a launch read behind the computed level, the store's default, another defaults suite, the speech writing the level, an utterance at the store's default). Parent guard: placement, not in 進階, the page parent-only, title, minus / percentage / plus order, no slider / stepper / toggle / text input, `stepButton` byte-identical to 連一連's, state / appear / press order, one save, no Simplified-only character; 16 in-memory controls. YouTube guard: only the store, the speech and parent settings name the level; no "volume" or "narration" in the five YouTube files, no "mute" in the scoped player or its embed URL, the two YouTube players in parent settings untouched, no output-volume API anywhere in `Sources`; 8 in-memory controls. Seen failing first: build EXIT=1 (`cannot find 'NarrationVolumeStore' in scope`, 2026-12-17 00:54 HKT); EXIT=132 at `OrientedLineWiringTests.swift:261` before the version bump (00:55); EXIT=132 at `NarrationVolumeTests.swift:285` ("one narration level, read from the store at every use") before the speech change (00:55); EXIT=132 at `NarrationVolumeTests.swift:413` ("right after 測試同主題, before the segment") before the parent control (00:56).
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `221a4ab`, 2026-12-17 00:39:57–00:41:12 HKT, exit 0, 60 groups / 596 checks; final 01:05:06–01:06:24 HKT, exit 0, 60 groups / 602 checks. A from-scratch `swift build --product VisaCoreChecks` (scratch path in /tmp) exits 0 with only the pre-existing `init(contentsOf:)` deprecation at `ProviderBlockedPolicy.swift:101`. `swiftc -parse` on the two touched app files: exit 0. `git diff --check` clean. No Simplified-only character (repo fixture) on any added line.
- Extra Linux evidence (session folder only): a runtime harness runs `SystemSpeechPrompt.swift`, copied verbatim, against a recording `AVFoundation` stand-in and the built VisaCore objects. One `SystemSpeechPrompt` serves the whole run. Every path (8 utterance sites; 3 clip-player sites, clips from empty `Voice/*.m4a` files) runs at 60% with nothing stored, then after parent-style presses at 30%, 90%, 100% and 0%: 36 / 36 checks, each sound at the level stored when it was handed over. HEAD's file (the 0.43.4 constant) and two read-once mutants (a static let; an instance let set at init) each fail 28 / 36 (right only at 60%). A SwiftUI stand-in type-check (`-swift-version 6`, built VisaCore) of the verbatim 旁白音量 members, `ParentLabel` and `ParentSection` exits 0, with one stand-in Sendable warning on `stepButton`'s action (the same text as 連一連's); three mutants (a Double state, a wrong argument label, a stepper without its action) each fail.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no listening test or loudness measurement, no UAT.
- Evidence: `/workspace/visa-games-sessions/narration-volume-ui-20261217/`.

## 2026-12-15 — v0.43.4 / 97 — 語音音量: narration at 0.6, closer to the YouTube videos

- Written by Claude Code (`claude-opus-5-5`) on `feat/narration-volume` from `origin/main` @ `952c806899c84f41eff7078a34d34e30393b7619` (worktree `/workspace/visa-games-app-narration-volume`); committed locally, not pushed; no PR, merge or Mac mini install. Carter: narration is often much louder than the YouTube video; he chose option 2, lower the narration volume so it is closer to the videos.
- `SystemSpeechPrompt`: one constant, `private static let narrationVolume: Float = 0.6`, set on every narration utterance before it is spoken (`speak`, which had `volume = 1.0`; `speakWordCue`: the Cantonese word, the English word, the follow line; `speakQueued`: the Cantonese word, the English word; `speakEnglish`; the system-voice branch of `speakSequence`) and on every recorded-clip player before it plays (`playClips`: the clip and its `.en` clip; `playClipSequence`: all of a sequence's clips). Before, all of them played at full volume (1.0, the default). `Resources/Voice` has no `.m4a` clip, so today only the system voice is heard lower. 0.6 is a starting level, not a measured match to any video.
- Not changed: YouTube playback, the embed, player volume and mute (`ScopedPlayerView`, `YouTubeEmbedURL`); speech text, voices, rates, delays, sequence timing and which prompts are spoken; the `NSSound` Glass / Tink feedback in `ChildFeedback`; output devices. No parent control or other UI.
- Version 0.43.4 / 97 (PATCH, UX): `Info.plist`, `ParentSettingsView.versionLabel`, the version oracles in `CatBalanceWiringTests`, `OrientedLineWiringTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`. `docs/phase-0-kiosk-checklist.md`: one 「語音音量 narration volume (v0.43.4)」 row, Pending Mac mini UAT.
- Tests first: `NarrationVolumeTests` (new group, 1 check, after voice), a source guard over `SystemSpeechPrompt.swift`: the level is declared once, at 0.6; each of the 8 utterances is named and gets `.volume = Self.narrationVolume` before its `synthesizer.speak`; each of the 3 clip-player creations gets the level before it plays; nothing in the file sets any other `.volume` or calls `setVolume`; per-path utterance and player counts keep it from passing vacuously. 17 in-memory negative controls (one utterance or clip left at the default or set to 1.0, the level set after speaking, a clip turned back up, an inline utterance, the level at 1.0, a second level) are each rejected. Seen failing first: EXIT=132 at `OrientedLineWiringTests.swift:261` before the version bump (2026-12-15 11:44 HKT), then EXIT=132 at `NarrationVolumeTests.swift:144` ("one narration level, 0.6") before the speech change (11:45 HKT).
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `952c806`, 2026-12-15 09:37:05–09:38:56 HKT, exit 0, 59 groups / 595 checks; final run logged 2026-12-15 19:18:05 – 2026-12-16 10:43:16 HKT (the box's monotonic clock shows it was paused for most of that span; the same suite took 1 min 41 s at 11:45:59–11:47:40 HKT), exit 0, 60 groups / 596 checks. A from-scratch `swift build --product VisaCoreChecks` (scratch path in /tmp) exits 0 with only the pre-existing `init(contentsOf:)` deprecation at `ProviderBlockedPolicy.swift:101`. `swiftc -parse` on the two touched app files: exit 0. `git diff --check` clean. No Simplified-only character (repo fixture) on any added line.
- Extra Linux evidence (session folder only): with a stand-in `AVFoundation` module (Apple's `Float` `volume` on `AVSpeechUtterance` and `AVAudioPlayer`) and the built VisaCore, `swiftc -typecheck -swift-version 6` passes on `SystemSpeechPrompt.swift` at HEAD and as edited (exit 0; one pre-existing unused-`index` warning in `speakSequence`); a `Double` level and an instance-property level each fail at all 11 uses.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no listening test or loudness measurement, no UAT.
- Evidence: `/workspace/visa-games-sessions/narration-volume-20261215/`.

## 2026-12-09 — v0.43.2 / 95 — 唔好連住同一款: no two child tickets in a row from one game family

- Written by Claude Code (`claude-opus-5-5`) on `feat/no-consecutive-game-family` from `origin/main` @ `1c3c206758c89fed0b144a5733f529a6c3bf8c46` (worktree `/workspace/visa-games-app-no-repeat`); committed locally, not pushed; no PR, merge or Mac mini install. Carter t458u (2026-12-09 ~00:07 HKT): 「ok, 依家開始用Claude code做」, on Visa監's locked defaults (follows VGA-7: 貓貓天平 streaks from consecutive draws).
- Rule: a child star ticket never deals the game family of the ticket dealt just before it (whatever its star) while another family is in the ticket's eligible pool; when only that family is left, it is dealt. Parent 試玩 (`startPlaytest(kind:)`) never uses the desk and is unchanged.
- Family: `ActivityKind.ticketGameFamily` (VisaCore, beside the family helpers): one id per parent-card family (`isLineMatchFamily`, `isShapeTraceFamily`, `isTapCountFamily`, `isCatBalanceFamily` — all six 貓貓天平 cards —, `isTapLetterFamily`, `isTapHanziFamily`, `isPatternFamily`, `isSortFamily`); every other kind, 畫直線・四方 included, is its own family (its raw value). 19 families for 38 kinds. Not `WeeklyPracticeFamily`.
- Deal: `LetterTicketDesk.prepare(pool:filtered:avoidingFamily:seed:dealLetterBoard:)` runs the unchanged `ActivityCatalog.kind(forRoundSeed:pool:)` hash over the pool without that family (the whole pool when nothing else is left). A choice the code forced (lock 3, never unavailable because of the rule): when the card picked that way needs a letter or Hanzi board and the board fails, the desk deals the whole pool's pick for that seed instead (the pre-0.43.2 ticket; one more board try at most). A ticket is now unavailable only where the old picker is too. Without this, four 貓貓天平 cards plus a 中文字 card whose board cannot be dealt would be unavailable on every ticket after a cat ticket.
- Memory: `AppModel.lastDealtTicketFamily`, in memory only (a relaunch forgets it; not in `state.json`). Set only after `.ready`; an unavailable deal, `resetTaskRound`, Return and 試玩 never read or clear it. Unchanged: `lastDealtItem`, star assignment and its weights, parent toggles, `MissionGameAssignment` defaults, resume A–D / `lastIncomplete`, the hash, the `game_dealt` record (its `pool` is still the eligible pool).
- Effect (session-folder simulation, 200,000 random UUID seeds through a Python copy of the hash): a ★ pool of the 10 default games plus four 貓貓天平 cards deals 貓貓天平 on 23.6% of tickets instead of 28.7%, never twice in a row (before: 8.3% of consecutive pairs).
- Version 0.43.2 / 95 (PATCH, picker UX): `Info.plist`, `ParentSettingsView.versionLabel`, the version oracles in `CatBalanceWiringTests`, `OrientedLineWiringTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`; `HanziParentTests` pins the new `desk.prepare(…, avoidingFamily: lastDealtTicketFamily, seed: ticketSeed)` call. `docs/phase-0-kiosk-checklist.md`: one 「唔好連住同一款 (v0.43.2)」 row, Pending Mac mini UAT.
- Tests first: `TicketFamilyTests` (new, 8 checks after mission-game-assignment): the family table over 38 × 38 pairs; fixed seeds that hash to a cat card on a 14-card ★ pool deal the hash over the rest ("ticket-7" 貓對貓 → halfMatch, "ticket-19" the English 數字對貓 → shapeCousin); only the last family left still deals; families outside the pool (or none) deal exactly as before; determinism; the board fallback; a 300-ticket sitting over ★ / ★★ / ★★★ (59 same-family pairs before, 0 after); AppModel source guards with 8 in-memory negative controls. Seen failing first: build EXIT=1 (2026-12-09 00:25:24 HKT), EXIT=132 at `TicketFamilyTests.swift:298` before the app wiring (00:26:16), EXIT=132 at `TicketFamilyTests.swift:238` before the board fallback (00:34:23).
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): baseline at `1c3c206`, 2026-12-09 00:09:29–00:11:03 HKT, exit 0, 58 groups / 584 checks; final 00:46:32–00:47:34 HKT, exit 0, 59 groups / 592 checks. A from-scratch `swift build --product VisaCoreChecks` (scratch path in /tmp) exits 0 with only the pre-existing `init(contentsOf:)` deprecation at `ProviderBlockedPolicy.swift:101`. `swiftc -parse` on the two touched app files: exit 0, no diagnostics. `git diff --check` clean. No Simplified-only character (repo fixture) on any added line.
- Extra Linux evidence (session folder only): 14 one-snippet mutants (8 pick / family, 3 board fallback, 3 app wiring) each killed by `TicketFamilyTests`, every file byte-restored and sha256-checked. A harness copies `TicketBoard`, the `lastDealtTicketFamily` declaration, `selectDifficulty` from its signature through `resetTaskRound()` and the remember line verbatim, type-checks them with `-swift-version 6` against the built VisaCore and runs them: 15 / 15 checks (600 ★ tickets on the app's own UUID seeds, none twice in a row, 貓貓天平 on 22.8%; ★ / ★★ / ★★★ in turn; only 貓貓天平 on: 100 / 100 dealt; a failing letter board keeps the memory and 搵相同 is still dealt on 50.5%). Its three mutants each fail (desk not told: 82 repeats; the kind remembered: 47; a wrong label: compile error).
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no UAT, N1–N9 not re-checked.
- Evidence: `/workspace/visa-games-sessions/no-consecutive-family-20261209/`.

## 2026-12-07 — v0.43.1 / 94 — 貓貓天平: only 「確認」 judges the count

- Written by Claude Code (`claude-opus-5-5`) on `feat/cat-balance-confirm` from `origin/main` @ `7f65021ca7c6df91d1804937c9d5534c6ea49d52` (worktree `/workspace/visa-games-app-confirm`); committed locally, not pushed; no PR, merge or Mac mini install. Carter's authorization (2026-12-06 ~23:44 HKT): the child taps 「確認」 before the count is judged, like 連一連's 完成, so a matching count (e.g. ten cats on, three off, 7 = 7) no longer passes by itself; a wrong 確認 takes the existing always-on wrong-answer policy. This replaces D2 (practice only) for 確認; moving cats is still never a miss.
- `VisaCore/CatBalanceBoard`: no auto-complete (`holdSeconds` 0.6 and `levelAt` removed). `confirm(now:)` → `CatBalanceConfirm`: `right(count:)` sets `isComplete` and `confirmedAt` (input closes) and `advance` emits `.completed` (`completedAt`) once the beam is still, with no hold; `wrong(count:)` is one miss (`wrongConfirms`), the cats and the round stay open, and the idle-hint wait restarts when the Think Pause ends (`WrongAnswerPolicy.thinkPauseSeconds`); `empty` and `moving` (a cat in the air or on the stylus) are never judged; `locked` after a right one. `canConfirm` (a cat lies on the pan, none moving) never depends on the count being right. `confirmRecord(count:)`: 一架一架數's OK tags `over_by_1` / `under_by_1` / `off_by_2plus`, fields `confirm`, `child_count`. `CatBalanceFacts.confirmChoice` = `submit`. Result field `seconds_to_level` → `seconds_to_confirm`. Unchanged: the level beam, the mint fulcrum and the answer in the equation still show balance before 確認 (`showsBalanced`); no idle hint while balanced.
- Copy and layout: 「確認」 (U+78BA U+8A8D) over "Confirm" on the Cantonese cards, "Confirm" alone on the English cards (`CatBalanceLines.confirmButton`, `confirmLabel`). `CatBalanceLayout.confirm` (40, 562, 200 × 150) replaces the bottom-left sign `sign` (40, 596, 260 × 94); its lines 「冇得錯，唔會扣油」 / 「跟住：蓋印！」 ("Nothing to get wrong" / "Next: your stamp!") are removed because a wrong 確認 now costs fuel. The Think Pause card uses 一架一架數's tray-card words in the card's language (`CatBalanceLines.pauseCard`).
- App: `AppModel.catBalanceConfirm()`. Right: `perf.roundAnswer` / `perf.playtestAnswer` (`submit`, correct), then the unchanged `.completed` arm (加埋 recap, done line, `CatBalanceFinishTiming`, `finishCatBalanceRound` → `applyEntrySuccess(assisted: false)`, the parent-controls hold). Wrong: `catBalanceFuelBefore` kept, then the lane's existing `handleEvaluation(.incorrect, …)` / `playtestHandle(.incorrect, …)`: pending halved (floor 0), 10 s Think Pause, the depot after the pause at 0, the generic auto-hint after two misses; a later stamp shows the minutes left. Empty pan: the opening line again (`speakCatBalancePrompt`), no miss. `catBalanceInputOpen` is closed during the lane's Think Pause. `CatBalanceBoardView`: the 確認 button on 連一連's `DoneFace` (compact; `DoneFace` is now internal with `title` / `subtitle` defaulting to 完成 / Done, so 連一連 is unchanged), the tray Think Pause card (`ThinkPauseOverlay(placement: .tray)`), the sign and its two colours removed, frames kept running only while a right 確認 waits for the beam. `CanvasActivityHost` passes `thinkPauseRemaining`, `fuelBefore`, `onConfirm`.
- Not changed: 貓貓天平 stays practice-only in the review and the weekly report (`isPracticeOnly`; deal facts chance 1, no correct choice); the spoken 重 → 緟 rewrite; style 1; the three unconfirmed interpretations; every other family.
- Version 0.43.1 / 94 (PATCH, a UX change on an existing game): `Info.plist`, `ParentSettingsView.versionLabel`, the version oracles in `CatBalanceWiringTests`, `OrientedLineWiringTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`. `docs/phase-0-kiosk-checklist.md`: one 「貓貓天平 確認 (v0.43.1)」 row, Pending Mac mini UAT. `AGENTS.md`: one commit-message line (mainly English, an optional short Traditional Chinese auxiliary, never Simplified).
- Tests first: the board tests were written before `confirm` existed (build failed, EXIT=1, 2026-12-07 00:08 HKT); the wiring and version oracles before the app edits (EXIT=132, first failure `OrientedLineWiringTests.swift:261`, 00:15 HKT). `CatBalanceBoardTests`: `testAMatchingCountAloneNeverCompletes` (ten on, three off = 7; an hour of model clock), `testARightConfirmCompletesOnceTheBeamIsStill`, `testAWrongConfirmIsOneMissAndNeverCompletes` replace `testCompletesOnceAfterTheHoldAndNeverWithACatInTheAir`. `CatBalanceWiringTests`: `testConfirmJudgesAndAWrongCountIsOneMiss` (new, 10 in-memory negative controls), `testFinishHeldOnceAfterARightConfirm` (renamed from `testPracticeFinishHeldOnceAndNeverTheWrongAnswerPack`, its 10 controls kept), route / input / view / version checks updated. Layout and copy tests cover 確認 and the removed sign.
- Linux (`sh scripts/test.sh`, `PATH=/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:…`, `LD_LIBRARY_PATH=/home/box/.local/swiftlibs`): baseline at `7f65021`, 2026-12-07 00:01:15 HKT, exit 0, 58 groups / 581 checks; final 00:32:43–00:33:54 HKT, exit 0, 58 groups / 584 checks. A from-scratch `swift build --product VisaCoreChecks` (scratch path in /tmp) exits 0 with only the pre-existing `init(contentsOf:)` deprecation at `ProviderBlockedPolicy.swift:101`. `swiftc -parse` on the five touched app files: exit 0, no diagnostics. `git diff --check` clean. No Simplified-only character (repo fixture) on any added line.
- Extra Linux evidence (session folder only): a runtime harness of 25 AppModel members copied verbatim from `AppDelegate.swift` (the family extension plus the shared `handleEvaluation` / `playtestHandle` / Think Pause functions; app-only pieces as recorders), built with `-swift-version 6` against the built VisaCore: 44 / 44 checks (ten on, three off never completes; a right 確認 records the answer, says the done line and stamps 15 minutes; wrong ones go 15 → 7 → 3 with the pause, closed input and the auto-hint, then a 3-minute stamp; 5 → 2 → 1 → 0 ends at the depot; the 試玩 lane; empty pan and moving cat). Three one-line mutants of the copied code each fail (13 / 3 / 4 checks). A SwiftUI stand-in type-check of the verbatim view code (`DoneFace`, the 確認 button, the overlay, `isAnimating`, the host route) over four files: exit 0; its three mutants (`DoneFace` private, a wrong subtitle type, host argument order) each fail.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build, no Mac or Mac mini build, no TV / Wacom pass, no UAT.
- Evidence: `/workspace/visa-games-sessions/cat-balance-confirm-20261206/`.

## 2026-12-04 — v0.43.0 / 93 — 貓貓天平 / Cat Balance (six cards)

- Written by Claude Code (`claude-opus-5-5`, max effort) on `feat/cat-balance` at `ca95af736897ad795e4d78e4f1889c8bc2910cdb`, left uncommitted (no commit, push, PR, Mac mini or native build). Sources: `CAT-BALANCE-DESIGN.md`, `DECISIONS-20261203.md`, the accepted style-1 screens and their generator (`PAN_LIFT_S1 = 64`), and the implementation brief's locks, which override the draft. Four sessions: the first three stopped at the official session limit (09:14, 11:15 and 16:30 HKT); the fourth finished after the 20:50 HKT reset.
- Six kinds, appended after `traceOrientedLines` (raw IDs `catBalanceCats`, `catBalanceNumber`, `catBalanceAdd` and their `…English` twins). The card fixes the game and its level (L1 / L2 / L3); the ticket's stars only set 5 / 10 / 15 minutes. In `playableKinds` after the six 一架一架數 cards; in `defaultOffKinds`; `requiresPlaytestBeforeStars`; practice only (`isPracticeOnly`, chance 1, no correct choice, never the wrong-answer pack, a Think Pause or fuel loss); `generatedKinds`; `StatusRoute.lineMatchFamily`; `WeeklyArea.numbers` with win object 「個天平」 / "the balance", and no practice family or 順利 rule.
- VisaCore (new): `CatBalanceCatalog` (settings + store `VisaGames.catBalanceSettings.v1`, question, generator), `CatBalanceLayout` (tilt 0 / 4 / 6.5 / 8.5 / 10° by the weight gap, the heavier side down; P (640, 372), arm 350u, pans level 64u above their bolts; ten-frame; numeral blocks H(n) = 52 + 9(n − 1), T(n) = 6 + ⌈n/2⌉; off-pan equation; mint fulcrum without a sign; parent corner empty), `CatBalanceBoard` (state, beam motion, complete once 0.6 s after level, settled and nothing in the air; hints; record fields), `CatBalanceCopy` (appendix A keys, 兩 / 二, plus / equals in English).
- VisaGames (new): `CatBalanceBoardView` (style 1 vector garden, `CanvasArt.stampy` header, tap first / drag second), `ParentCatBalanceSettingsView` (天平設定: 數字範圍 1–5 / 1–7 / 1–10, 讀數, 加英文, 左右隨機; card art). Changed: one `AppDelegate.swift` extension (child and 試玩 lanes, board clock, practice finish `applyEntrySuccess(assisted: false)` 2.4 s after level with `ChildFinishHold` under parent controls, settings setters with their own `config_change`) plus the existing deal, reset, playtest, dispatch and Return hooks; `CanvasActivityHost`, `ParentGameCard`, `ParentSettingsView`, `PerformanceRecorder`. One grouped `dispatchSpokenPrompt` arm → `speakCatBalancePrompt(playtest: playtest)`.
- Assets: three clean stickers in `Resources/CatBalance/` (byte-identical to the design folder's `samples/assets/`), bundled by `scripts/bundle.sh` like Vehicles / Props. No photos.
- Oracles updated: `ActivityCardTests` (38 × 7), `PromptDispatchTests` (six rows; 17 generic / 18 special / 3 silent per lane), and the kind-count, route and version oracles in `ActivityTests`, `HanziTapTests`, `HanziWriteTests`, `MissionGameAssignmentTests`, `PatternSortCoreTests`, `QuestionGeneratorTests`, `StatusChipLayerTests`, `StatusClockTests`, `PerformanceRecordTests`, `WeeklyReportPDFTests`, `OrientedLineWiringTests`. Version 0.43.0 / 93 in `Info.plist` and `ParentSettingsView.versionLabel`. `docs/phase-0-kiosk-checklist.md` gets one 「貓貓天平 balance (v0.43.0)」 row, Pending Mac mini UAT.
- Tests first: four new groups registered in `SessionTests.swift` (5 core, 8 board, 4 layout, 3 wiring). The wiring group holds source guards on the app target, with 10 in-memory negative controls. In session 4, two fixes found in review were each seen failing first: 讀數 now gates 貓對貓's given-cat count, and a press the system cancels is forgotten before the next one.
- Linux (`export PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"`, `export LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh`): 2026-12-04 21:21:24–21:22:33 HKT, exit 0, 58 groups / 579 checks (baseline at `ca95af7`: 54 / 559; every baseline group keeps its count). `git diff --check` clean. This builds `VisaCoreChecks` only. Besides it, `swiftc -parse` passes on the seven touched app files.
- Not run or claimed: no `VisaGames` / SwiftUI / AppKit build or type check (the app target builds in Swift 6 mode), no UAT, no Mac mini, no voice recordings (system voices), no mutation run. B1 / B2 not started.
- Evidence: `/workspace/visa-games-sessions/cat-balance-implement-20261204/` (`final-test.log`, `IMPLEMENTATION.md`, `iter/`).
- Follow-up (Carter t438u, 2026-12-04 22:27 HKT, 「兩樣都跟建議做」): Cantonese system-voice only, keys `catBalance.*`, rewrite spoken 重 to 緟 (tone 5 陽上). Screen text stays 重. English `en.catBalance.*` and other families are unchanged. 加埋 only, once the beam is level and still: queue three counts (first addend from 1, second addend from 1, whole total from 1) before the existing done line. Landing count and count bubble stay the running total. Not for 貓對貓 or 數字對貓. The recap is not gated on 讀數. 加埋 finish delay is `CatBalanceFinishTiming.delay` = max(2.4, 0.95 × 2(a+b) + 7) so the stamp line does not cut the recap; other modes stay 2.4 s.
- Mac mini install of that follow-up: 2026-12-04 22:55 HKT, `/Applications/Visa Games.app`, version string still 0.43.0 / 93. Installed binary sha256 `061271b862711acb5ff7fa9a2f3bfac21a6abb20e1b3747a37528e876c159aff`. Carter t440u (2026-12-04 23:32 HKT): 「試過ok, please merge」.
- Linux `scripts/test.sh` before commit: 2026-12-04 23:35:04–23:36:27 HKT, exit 0. VisaCoreChecks only.

## 2026-12-02 — v0.42.0 / 92 — Prompt-dispatch unification

- Carter's t413u implementation scope, on `feat/prompt-dispatch-unification` at `fb24eb157000e9fb9f43bbe1cd4949aa2f24e273`, left uncommitted. Official session model `gpt-6-astra`, effort `ultra`. Version unchanged.
- `AppDelegate.swift`: `speakEntryPrompt` and `speakPlaytestPrompt` retain their original guards and each call `dispatchSpokenPrompt(kind:playtest:)` once, with `false` / `true`. The private dispatcher and tiny generic speech helper sit immediately after the child entry and before `selectEntryOption`. One switch covers all 32 kinds without a default, preserving family groupings, eight shared-question arms, four lane-specific source families, generic keys, special delegates and three silent kinds. The oriented-line delegate receives `playtest: playtest`. Every byte outside the two authorized dispatch regions remains identical to HEAD; special methods and existing guard/hash tests were not changed.
- `PromptDispatchTests.swift` preserves the independent literal 32-kind × two-lane oracle transcribed from both original switches: 17 generic / 12 special / 3 silent routes per lane. Its declaration is byte-identical before and after extraction (SHA-256 `b35d37a212e843ba55da87b092586da7d8e110e2896dcbd2001c99764fba3cf0`). The phase-2 reader composes the actual wrapper Bool with the helper's sources, keys and delegates. Seven methods are registered in `SessionTests.swift`; 95 in-memory negative controls cover guards, callers, forwarding, keys, lane sources, emissions, grouped coverage and placement. Five positive controls accept deletion of redundant special-path returns. Controls are not counted as additional registered methods.
- Tests first: the initial Linux attempt exited 1 during manifest compilation because the workspace-write sandbox made `/home/box/.cache/clang/ModuleCache` read-only; no tests ran. The coordinator resolved the cache permissions and repeated the same command before any production edit: exit 0, 54 groups / 553 checks, all 64 oracle cells passing, 2026-12-02 00:45:43–00:47:15 HKT. AppDelegate still had its original SHA-256 `c3a4421d5d660384cd4635361ac599229885c6ae013acffddc5ffd2b24d268ef`. Phase-2 test edits were then written before the production edit.
- Linux command for both passing runs: export `PATH="/home/box/swift/swift-6.0.3-RELEASE-debian12/usr/bin:$PATH"` and `LD_LIBRARY_PATH="/home/box/.local/swiftlibs:${LD_LIBRARY_PATH:-}"`, then `sh scripts/test.sh` from the repo. Post-edit run: exit 0, 54 groups / 559 checks, 2026-12-02 00:57:27–00:58:32 HKT. The same 64 cells passed; all 95 negative controls were rejected and all five positive controls accepted. No `warning:` or `error:` lines in the post-edit log. This builds VisaCoreChecks only, not AppDelegate or VisaGames.
- Evidence directory: `/workspace/visa-games-sessions/architecture-review-20261123/prompt-dispatch-implementation-20261202/`. Full passing logs: `linux-pre-edit-oracle-writable.log` (SHA-256 `3a8976b95c1984593cf7c10ee33f2412f9d5b24ed07d78ec7fbd9f6cc409ff9d`) and `linux-post-edit.log`, each with its exit-code file. The original failed log and `pre-edit-oracle-source.log` are retained; `phase2-tests-first.log` records the pre-production hashes. `git diff --check` passed.
- READY baseline recount for pinned S1: AppDelegate shared units 22 → 21, strictly AppModel 21 → 20; all production R units 51 → 50 (mandatory R 50 → 49). G remains 3; mandatory T rises 21 → 22 because the one frozen oracle declaration is a recurring edit. The runner remains existing T15. Mandatory R + G + T is therefore 74 → 74, not 74 → 73. A new kind requires one dispatcher arm plus its two oracle cells; neither wrapper nor the generic helper needs a kind arm. No second production mapping, protocol or policy flags were added.

## 2026-11-26 — v0.42.0 / 92 — A1: one presentation record per activity kind (VisaCore + tests only)

- Written by Claude Code (claude-opus-5-5) on `test/a-plus-oriented-line-source-contracts` at `827f920`, left uncommitted (no commit, push, PR, Mac or native build). Scope: A1 only, as Carter approved for VGA-3 (2026-11-25). The plan's B1, B2 and A2 slices, its in-repo checklist doc (C), the prompt-dispatch candidate, the native harness and lifecycle / policy work are not part of it. Version unchanged: no family-visible change. A Claude session limit stopped the session at 2026-11-26 00:20 HKT; it resumed in the same session after the 04:50 HKT reset, keeping the work already done.
- `Sources/VisaCore/ActivityCard.swift` (new, 244 lines): `public struct ActivityCard: Sendable, Equatable` (`title`, `english`, `shortLabel`, `helpTraditionalChinese`, `helpEnglish`, `heroAssetIDs`, `hint`; internal memberwise init) and `ActivityKind.card`: one exhaustive switch, one arm per kind (32), no `default`. Values copied from the seven legacy switches; the cells those switches took from shared copy still read it (`TapCountEnglishCopy`, `OrientedLineCopy`, `LineMatchGuidedCopy`, `ShapeTraceCopy`, `TapCountCopy`).
- `Sources/VisaCore/Activity.swift` (+7 / −286): `parentCardTitle`, `parentCardEnglish`, `parentShortLabel`, `parentHelpTraditionalChinese`, `parentHelpEnglish`, `parentHeroAssetIDs` and `ActivityCatalog.hintTraditionalChinese(for:)` keep their public signatures and forward to `card`. Only those seven bodies changed (each from its opening brace to its closing brace); everything else is byte-identical to the pre-edit file. So the enum, raw IDs, `Codable`, `playableKinds` / `defaultOffKinds` and their order, and the family predicates are unchanged. No `Sources/VisaGames` file changed (`AppDelegate.swift` included).
- `Tests/VisaCoreTests/ActivityCardTests.swift` (new, 616 lines; 4 calls registered in `SessionTests.swift`, banner `+ 4 activity-card`): a literal 32 × 7 fixture keyed by raw ID, transcribed from the coordinator's runtime snapshot of the original getters (session `a1-metadata-implementation-20261125/legacy-32x7.json`, taken before any edit), and the frozen `allCases` / `playableKinds` / `defaultOffKinds` orders. Strings are compared by UTF-8 bytes (Swift's `==` accepts canonically equivalent spellings); hero arrays in order with their repeats. The getters and `card` are each checked against the fixture, never against each other. Also: 32 distinct `Equatable` records, `Sendable`, and 30 cells equal to the shared copy they read.
- Negative controls, on in-memory copies only: 35 cell edits (title 6, english 4, shortLabel 4, helpTraditionalChinese 4, helpEnglish 3, heroAssetIDs 8, hint 6), covering non-empty English or Traditional replacements, Unicode separator changes, another kind's value, hero order and repeats, and one canonically equal spelling. Also 4 wrong-field columns, a wrong-kind record and swapped raw IDs. Each edit keeps the general invariants, and the oracle rejects exactly the edited cells. 9 domain / order controls: a dropped, repeated or misspelled raw ID, swapped rows, swapped `allCases`, catalogue orders rebuilt from `allCases` or sorted, a repeated playable kind. 13 deliberately shared values are listed and not counted as controls.
- Verification (Linux box toolchain, `sh scripts/test.sh`), five runs in one uncommitted diff, each exit 0:
  1. Original switches untouched. The fixture equalled `legacy-32x7.json` (224 cells and the 3 orders, through a temporary check that read the file; removed before run 3) and the original getters. This run's banner lost one space (`+9 canvas`); fixed before run 2.
  2. `card` added beside the original switches: `card` equalled the fixture.
  3. The forwarders in place: 53 groups / 552 checks (baseline 52 / 548).
  4. After three of the new test's printed lines took their counts from the fixture instead of literals (same printed text): 53 groups / 552 checks.
  5. Final (resumed session), after removing two comments I had added to `Activity.swift` outside the seven bodies: 53 groups / 552 checks. `git diff --check` clean; no `warning:` line in runs 2–5's (incremental) build output.
- Not run or claimed: no `VisaGames` / SwiftUI build, no macOS or Swift 5.9 compile, no native or UI check, no mutation run. Native UI behaviour is not asserted equal. No time, effort or bug-rate saving is claimed.
- Next-game baseline (session folder, outside the repo: `NEXT-GAME-BASELINE.md` / `.json`), for one bounded scenario: a new independent pen card shaped like 畫直線・四方, counted from the PR51 diff. Shared production declarations go 57 → 51: A1 folded the seven presentation mappings into one record, six fewer. Counting tests, mandatory declarations go 75 → 74, because the frozen oracle adds 5 forced test declarations per new kind. `AppDelegate.swift`'s 22 shared declarations are unchanged. P2 gets no registration benefit from A1.

## 2026-11-24 — v0.42.0 / 92 — Four-direction lines: A+ completion-path source contracts (tests only)

- Written by Claude Code on `feat/four-direction-lines` at `6f05e7a`, left uncommitted for Carter (no commit, push, PR, Mac mini or native build). Scope: A+ only, as Carter chose (pt396u, 2026-11-24 00:45 HKT) after the architecture review (`visa-games-sessions/architecture-review-20261123/v2/DECISION-RFC-A-PLUS.md`); B0 and B1 not started. Version unchanged; no app source, store, key, schema, reward, weekly, speech or clock change.
- `Tests/VisaCoreTests/OrientedLineWiringTests.swift`, additive only (+204 lines, none changed or removed): the registered `testHeldFinishAndPlaytestLane` (T16) ends with one new call, and new private helpers follow the last test. Every earlier assertion (G01–G41) and helper is unchanged; the call moves the later lines down by one. Four named source contracts on the `AppDelegate.swift` text, each read only from the function it covers, never from a whole-file match (other cards' commits and finishes, e.g. `shapeTraceCommit` and `finishShapeTraceRound`, contain several of the same lines):
  - A1_CAPTURE (`orientedLineCommit`, 4 assertions): the lane Bool taken once from `orientedLineUsesPlaytest`; the token chosen from it (`playtest ? playtestChoiceDealSeed : choiceDealSeed`); the commit's only finish call, the delayed callback, gets that token and that lane.
  - A2_DELAY (`orientedLineCommit`, 4): one `DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in` that calls the finish through `self?`; the newly-complete guard, then the token, then the schedule; and (added after Astra's review, below) the guard, the token, the schedule and its callback, as exact text, end the commit's body line after line at its top level, so no branch can keep the guard to one lane.
  - A3_ELIGIBILITY (`finishOrientedLineRound`, 12): each lane's branch opens with its own guard. The playtest guard checks `isParentPlaytest`, its kind, its deal, `!playtestCompleted` and its complete board. The child guard checks `taskRoundOpen`, its kind, its deal, `!activityJustCompleted` and its complete board.
  - A4_HOLD_ORDER (11): in the child branch, the guard, then the hold, with only a comment between. The fuel check, the depot, `lastCorrectChoiceID`, `lastIncorrectChoiceID`, `activityJustCompleted = true` and `applyEntrySuccess(` come only after the hold, never before it or inside the held branch. In `returnToChild`, `leaveParent` happens once with nothing released before it, then the held release once.
  - 35 negative controls (6 / 9 / 12 / 8) run on in-memory copies of the function text; nothing is written to disk. Each of their 43 edit anchors must occur exactly once before it is edited, and the same contract must reject the edited copy. They cover:
    - a wrong token or callback lane;
    - a changed delay, queue, weak capture or transition order, or the transition guard wrapped in `if playtest { … }` or `if !playtest { … }` with the token and schedule outside;
    - each lane's guard conditions, removed or moved to the other branch;
    - the fuel check, depot, stamp or completed flag before the hold or inside the held branch;
    - validation after the hold;
    - a release before `leaveParent`.
- These are source-text predicates, not runtime tests: no AppModel runs and no timing is measured. A failure means the source has drifted from the contract and needs inspection, not necessarily that the product has a bug.
- Astra implementation review (2026-11-24 05:05 HKT, read-only): NOT READY, 0 blocker / 1 major / 0 minor / 0 nit. The major: A2 as first delivered (3 assertions, 7 controls; 30 / 33 in all) still passed with the newly-complete guard wrapped in `if playtest { … }` or `if !playtest { … }` and the token and schedule left outside, so one lane could schedule without the guard. `AppDelegate.swift:6304` itself has the unconditional guard; the gap was in the new test. Bounded correction (Carter approved, 2026-11-24 11:55 HKT): one A2 assertion and two A2 controls (the two wrapped guards) added; A2's earlier checks, A1, A3, A4 and every earlier assertion unchanged.
- Verification (Linux box, Swift 6.0.3):
  - `sh scripts/test.sh` exit 0 after the correction. The new output line: `A1_CAPTURE / A2_DELAY / A3_ELIGIBILITY / A4_HOLD_ORDER — 4 / 4 / 12 / 11 named assertions hold; 6 / 9 / 12 / 8 in-memory negative controls rejected` (31 / 35). As first delivered: exit 0 with `4 / 3 / 12 / 11` and `6 / 7 / 12 / 8`.
  - The PASS banner is static text and unchanged: 52 groups / 548 checks, the same as the coordinator's baseline run at `6f05e7a` (same script and toolchain, exit 0). The A+ checks run inside the already-registered T16 and are not counted in the banner.
  - `git diff --check` clean.
  - The suite builds only `VisaCoreChecks`. Not run: a `VisaGames` / SwiftUI / AppKit build, the type-check harness, a mutation run, anything on the Mac.
- Next: independent Astra recheck of the correction (pending).

## 2026-11-23 — v0.42.0 / 92 — 畫直線・四方: Astra recheck minors

- Written by Claude Code on `feat/four-direction-lines` (local commits only; no push, no PR, no Mac mini). Astra's recheck of `f8bfa9f` (2026-11-22 14:32 HKT): READY WITH MINORS, 0 blocker / 0 major / 3 minor / 1 nit, for the Linux code-review scope only. Version unchanged (unreleased branch).
- `b826a56`:
  - Recovery after the ghost (design §5.1, §6.2): the coach checks the pen-down ring (off the road, or not joined for 2 s) before the ghost to the finish. It offers the ghost only while its single run is on screen. An expired ghost no longer hides later guidance.
  - Said lines per lane (design §6.4): `OrientedLineSpokenLines` keeps the once-a-line record per lane, so a 試玩 never repeats or suppresses the child's lines and captions.
  - Presentation (design §6.1, §6.2): `OrientedLineCoach.demoFrame` fades the demo route over 1.5 s and its ghost over 0.6 s after the drive; a touch still removes the demo at once. With Reduce Motion no ghost is drawn: a ghost to the finish becomes the lit stretch [F, G] (`litStretch`) and the pause keeps its glow.
- Tests: three new engine tests:
  - the cited 少啲 touch ahead (ring at t 32.1), a 標準 pen off the road after the ghost's start, a ring due during the ghost's run, and a held pen getting its pause glow back;
  - demo fades, skip and Reduce Motion, and the lit stretch;
  - per-lane said lines.

  Also wiring guards for the lanes and the view's use of `demoFrame` / `litStretch`. The live-coaching test now asks for the ghost during its run. 12 reverse mutants that put back `f8bfa9f`'s behaviour each fail one of the new checks; each was restored from its original bytes (session `impl/mutants-recheck/`).
- Verification (Linux box): `scripts/test.sh` EXIT=0 on the clean tree at `b826a56`, 52 groups / 548 checks (2026-11-23 01:09 HKT). The AppModel type-check harness passes with no warning, and its 8 compile-fail controls fail. The scratch-build summary was regenerated from the unchanged log: 16 instances of the single pre-existing `ProviderBlockedPolicy.swift:101` deprecation and their 16 continuation lines, no other warning. No macOS build, UI test or pixel check.
- Next: an independent Astra recheck (not done).

## 2026-11-22 — v0.42.0 / 92 — 畫直線・四方: code-review fixes and the M1–M34 mutation campaign

- Written by Claude Code on `feat/four-direction-lines` (local commits only; no push, no PR, no Mac mini). Astra's code review of `8b644f8` (2026-11-20 22:16 HKT): NOT READY, 0 blocker / 1 major / 5 minor / 0 nit. Version unchanged (unreleased branch).
- `a57ddf5` (the five minors): the ink edge arriving at a join stays faded (`OrientedLineInk.edges`, also used by the board); help lines are chosen from the board the help appeared on (`OrientedLineCopy.helpLine`), and what is said is shown as an `OrientedLineCaption` that hides as soon as F moves; T20 is the full matrix (→ ← ↗ ↙ × each setting alone, all four, dealt 少啲 with 多啲 saved × child and 試玩, with and without the held finish; 48 deals); the → ← ↗ ↙ row moved under the header (`OrientedLineLayout.progressRow`, DECISIONS Q6 「上方進度列」); every line said for this card goes through `orientedLineSay`, which sets the caption first.
- Major (the unrun campaign): design §11.4 M1–M34 run in-tree as 82 semantic mutants (session `impl/mutants/`): each built and run against the whole suite, with a focused run of the planned test when another test failed first. Every mutant was restored from its original bytes (sha256 equal, `git diff --exit-code` 0). At `a57ddf5`, 78 failed a planned test. M2b (start-sign arrow reversed), M2c (chevrons toward green) and M33b (stars copied on the upgrade path) survived; `bed905e` strengthened the view guards and T21, and all three now fail. M23e (static chevrons unfiltered) still survives: with the current constants the loop bounds already keep every chevron within [F, G], so it is equivalent; T4a now pins those margins.
- Verification (Linux box): `scripts/test.sh` EXIT=0, 52 groups / 545 checks after the fixes (2026-11-21 16:43 HKT) and on the clean tree after the campaign (`bed905e`, 2026-11-22 12:33 HKT). From-scratch `swift build --product VisaCoreChecks --scratch-path …` on `a57ddf5`: exit 0, only the pre-existing `ProviderBlockedPolicy.swift:101` deprecation warning. The AppModel type-check harness passes; its 8 compile-fail controls are not counted as mutants. No macOS build or UI test.
- Next: an independent Astra recheck (not done). Then the Mac mini TO-VERIFY list below (separate OK).

## 2026-11-20 — v0.42.0 / 92 — 畫直線・四方 (traceOrientedLines), slices R0–R3

- Written by Claude Code on `feat/four-direction-lines` from `main` @ `3237b46` (0.41.0 / 91), from `visa-games-sessions/rightward-lines/CLAUDE-IMPL-PROMPT.md` and the locked four-direction design (`design.md`, `DECISIONS.md`: Carter t372u Q1–Q10, 2026-11-17 23:50 HKT; t372s2028 C1–C6, 2026-11-18 08:08 HKT). Carter authorised bot-only implementation and tests (t373s2037, 2026-11-18 08:57 HKT): no Mac mini, no install, no merge. Local commits R0 `b850944`, R1 `5821ae2`, R2 `a71e268`, R3 `c585d73`; no push, no PR. Not yet independently reviewed.
- Design review first: Astra's locked-design review (NOT READY, 0 blocker / 1 major / 3 minor / 0 nit) was resolved in the session docs: the card has its own 畫線寬容度 (default 標準; `VisaGames.shapeTraceSettings.v1` never read or written; 跟連一連 not offered; frozen per deal); a missing 線形 decodes as 橫斜都有; M14 rewritten; new T21 / M33.
- Scope: a new card 「畫直線・四方」 (U+30FB) beside 畫直線 · 熱身, which is unchanged. Four oriented strokes → ← ↗ ↙ (↙ is ↗'s road reversed); green = the actual start, red = the actual finish, labelled 起點 / 終點; three lines, one at a time; connected coverage (no teleport, lifting / leaving / rejoining neutral, backtracking free, no speed pressure). Default 橫斜都有 + 兩個方向都有 + 畫線提示 標準 + 畫線寬容度 標準; no 原本; no child choice screen. Default-off; its own 試玩 before a star; practice only (no miss, no fuel loss, normal stamp / visa). Implementer technical defaults (not Carter's wording): English subtitle "Straight lines · Four ways", kind `traceOrientedLines`, stores `VisaGames.orientedLineSettings.v1` and `VisaGames.orientedLineGuideProgress.v1`, config keys `orientedLine_*`.
- VisaCore (new): `OrientedLineCatalog` (variants, direction-free footprints, contracts, layout checks, settings and their store, 3 × 3 generator, copy), `OrientedLineEngine` (`OrientedLineBoard`: frontier F, joins only on earned road and crediting nothing, segment breaks on lift / lateral exit / cancel / > 150 u jump, done only on the joined sample reaching L − 10, red sign and finish zone refused and inert, painted sign targets, faded pre-join ink, practice result fields), `OrientedLineGuide` (coach on the approved tracing-help levels with every guidance paint within [F, G = L − 15.5]; per-line guidance tally; 識咗 per oriented variant starting empty; 試玩 never writes), `OrientedLineFacts` (deal facts from the dealt snapshot; never the shared 畫形狀設定 fields; weekly names).
- VisaCore (changed, additive): `Activity` (kind appended last, not in the 畫形狀設定 family, default-off, own playtest gate, playable beside 畫直線 · 熱身), `PerformanceCatalog`, `PerformanceQuestionFacts`, `QuestionGenerator`, `StatusSlot`, `WeeklyWindow` (area 手眼・畫線, lines family and smooth rule), `WeeklyComparison` (`orientedLine_*` marks only the new row; `line_shape`, `line_direction` in the signature), `WeeklyTextTemplates`. A8 / A9 code is unchanged and still reads 畫直線 · 熱身 (and the shape cards) only. `ShapeTraceCatalog`, `ShapeTraceEngine`, `ShapeTraceArt` and `ChildFinishHold` are untouched.
- App (`VisaGames`; SwiftUI / AppKit are not compiled on this box): new `OrientedLineBoardView` (road, guidance clipped at G below the bars, signs with upright words, navy ink, the taxi with its nose at F and mirrored for ← / ↙, a touch during the demo swallowed, the → ← ↗ ↙ progress row) and `ParentOrientedLineSettingsView` (線形, 方向 with four thumbnails, 畫線提示, 畫線寬容度, 「改咗線款，建議試玩」); `AppDelegate` (deal from the card's own settings, monotonic commits, refusal coaching, 識咗 per dealt variant, help lines once per line, the child's finish held under parent controls and stamped once on Return, own setters and 試玩); `CanvasActivityHost`, `ParentSettingsView`, `ParentGameCard`, `PerformanceRecorder.orientedLineSettingChanged`. `ShapeTraceBoardView` and `ParentShapeTraceSettingsView` are unchanged.
- Version 0.42.0 / 92: `Info.plist`, `ParentSettingsView.versionLabel`, `PerformanceRecordTests`, `WeeklyReportPDFTests`. (The patterns-sorting session plan pencils its unstarted P2 at 0.42.0 / 92; the later merge takes the next free number.)
- Tests: new `OrientedLineRegressionTests` (T17: 畫直線 · 熱身's items and geometry, deals, facts, 12 scripted drives' result fields, settings payload and its AppModel / view source pinned on the unchanged base), `OrientedLineCoreTests` (6: registration and facts, T1, T2 / T2b / T4b geometry, T3, T5, T6), `OrientedLineEngineTests` (10: T7–T12, T15, T18, T4a, T14, T16 pure, T19, T20 pure, T21), `OrientedLineWeeklyTests` (3: T13 (a)–(i)), `OrientedLineWiringTests` (3: app source guards for T16 / T20, layer order, upright words, the own panel); they run first. Updated pins (a kind was added; the version): ActivityTests, HanziTapTests, HanziWriteTests, MissionGameAssignmentTests, PatternSortCoreTests, PerformanceRecordTests, QuestionGeneratorTests, StatusChipLayerTests, StatusClockTests, WeeklyReportPDFTests.
- Verification (Linux box only):
  - `scripts/test.sh` (box toolchain): EXIT=0 at R3 (`c585d73`), 52 groups, 543 checks (baseline 47 groups, 520 checks): + `1 oriented-line-regression`, `6 oriented-line-core`, `10 oriented-line-engine`, `3 oriented-line-weekly`, `3 oriented-line-wiring`. Also EXIT=0 after R0, R1 and R2. Against the baseline run only the new lines, the banner, `weekly report: 4589 → 4591 text budgets` and the version line differ; every weekly golden line is identical, and every fixture file plus the original-card sources (60 sha256 entries) is byte-identical to the start.
  - `swiftc -parse` OK for the 7 new or touched `Sources/VisaGames` files. A type-check harness (the new AppModel code copied verbatim over stand-ins, against the built VisaCore, Swift 6) passes with no warning; its 8 negative controls (wrong labels / types) fail to compile, which shows only that the pass is not vacuous. The SwiftUI views are not type-checked here.
  - Not run yet: the design's in-tree semantic mutants M1–M34 (no source was mutated, so there is no restoration evidence); a from-scratch build warning check.
  - Simplified scan: the new copy and the new app files hold no OpenCC Simplified-only character (one flagged 郁 was rephrased).
- Open (for review; implementer defaults, no new product approval): 跟連一連 not offered; the progress row sits in the tray as in mockup 02 (DECISIONS Q6 says 「上方進度列」); the not-joined ring shows at every 畫線提示 level; the rest of a finishing touch is inert; unjoined lateral exits count in `off_path_count`; demo leads 1.4 s / 4.0 s; new parent wording beyond the design's copy table.
- TO-VERIFY on the Mac mini / TV (separate OK; not done): the SwiftUI build and `scripts/bundle.sh`; screenshots of → ← ↗ ↙ at 1920 × 1080 and 1280 × 720 with K and the parent corner; the live Parent-mode completion (T16) and mid-round settings (T20) flows; speech order with Sinji and with no voice; then R4 / UAT U1–U10 with Cedric. Next step: an independent Astra code review.

## 2026-11-15 — v0.41.0 / 91 — Patterns & sorting P0 core + P1 分類 · 邊個唔同類

- Written by Claude Code on `feat/patterns-sorting-p0-p1` from `main` @ `5867fab` (0.40.1 / 89), from `visa-games-sessions/patterns-sorting/p0-p1/PROMPT.md` and the revised design (`patterns-sorting/design.md` through astra design R3; R4: READY WITH MINORS, 0 blocker / 0 major / 0 minor / 1 nit). Carter authorised P0 + P1 (2026-11-14 21:36 HKT); he has answered none of D1–D14 / Q1–Q15, so every default below is provisional (session `decision-log.md`). No commit, push, stash, checkout or reset; no Mac mini.
- Scope: the pure core for all four cards (P0) and the 邊個唔同類 board (P1). `oddOneOut` joins `playableKinds` (28), default OFF, its own 試玩 before a star. `patternNext` (接落去, P2), `patternMake` (自己排, P5) and `sortGarages` (分車房, P4) are kinds with labels, routes, facts and pure models but no board; the app's switches have placeholders and never deal them. The unbuilt 形狀分類 row stays. No P0-only build (/90) was separately observed.
- VisaCore (new): `PatternSortLook` (looks, colours, intrinsic features, categories, guards, simulated colour vision), `PatternSortProgress` (steps, needs-method tables, eligibility and skipping, step ladder, 14-day warm-up, the `read_through` rule, store `VisaGames.patternSortProgress.v1`), `PatternSortSettings` (跟住排設定 / 分類設定 with `normalized()`, the last-perceptual switch, `config_change` keys, stores `VisaGames.patternSettings.v1` / `VisaGames.sortSettings.v1`, hint threshold, idle nudge), `PatternGenerator` (grammar G1–G2, step specs, `PatternCheck` G3 + look rules, generator, `PatternMakeGenerator`, `PatternDetector`), `OddOneOutGenerator` (targets per step, enumerated items, `OddOneOutCheck` by attribute role), `SortGaragesGenerator` (`SortGaragesCheck` incl. the order rule; seeded draw with a 形狀 fallback), `OddOneOutBoard` (+ the shared after-pause step), `PatternSortBoards` (`PatternRound`, `SortGaragesBoard`, `PatternMakeBoard`), `ReadThroughCursor` (`ReadThroughEngine`, silent timing, deadline), `RoundReveal` (reveal → stamp once; `enterParent()` hold via `ChildFinishHold`; Return release; reset; a playtest lane that never holds), `PatternSortCopy` (display + spoken lines, stable keys; parent copy), `PatternSortLayout` (centred 2 / 3 / 4-card rows, garages, strip, queue, one-cone header, bubble budget, keep-outs), `ShapeBlockArt` (圓形, 正方形, 三角形, 長方形 on a cart, tintable), `PatternSortFacts` (deal facts with the written chance and `ladder_step` / `methods` / `materials` / `voice` / `read_through`, tags, result extras).
- VisaCore (changed): `Activity` (4 kinds, labels, `isPatternFamily`, `isSortFamily`, `usesBoardAfterPause`, default-off, playtest gate, `oddOneOut` playable), `PerformanceCatalog` (reference entries), `PerformanceQuestionFacts` (自己排 is practice), `QuestionGenerator` (the three quiz kinds generated), `StatusSlot` (`.boardTwo`), `WeeklyWindow` (area 其他 until P3), `WeeklyComparison` (`sort_` config family; signature fields `ladder_step`, `methods`, `voice`, `read_through`), `WeeklyTextTemplates` (分類方法 / 分類提示 / 分類語音 / 分類進度 / 題目級數（自動） / 自動讀一次, labels, F8 objects, `allWords`).
- Colour (D8, provisional, [TO-VERIFY U6]): Machado 2009 dichromat simulation + CIELAB; a colour that decides an answer is a listed safe pair ≥ 30 (blue–yellow 66.8, purple–yellow 34.8, blue–orange 87.3); any two colours shown together ≥ 15 (no four body colours stay ≥ 20 apart); never red with green. Cedric's colour vision is unknown (Q6).
- App (`VisaGames`; SwiftUI / AppKit / AVFoundation are not compiled on this box): `SystemSpeechPrompt.speakSequence` with the first `AVSpeechSynthesizerDelegate`, clip-queue start times, the silent beat and one engine per sequence (`speak(_:)` unchanged); `AppDelegate` 邊個唔同類 wiring (deal on the child's ladder step, a new wrong card → `handleEvaluation` once, a known-wrong re-tap → wiggle + name only, the board's after-pause step in both lanes before the generic rule, the read-through and reveal on `speakSequence`, the stamp once through `applyEntrySuccess`, parent entry holds the reveal first, Return releases it last for the open deal, `resetTaskRound` drops it, the playtest's own reveal, 分類設定 setters with `config_change` `sort_*`); `CanvasActivityHost` (the screen, centred row) and `ActivityBoardView.choicesX` (default 110, older boards unchanged); new `OddOneOutBoardView` and `ParentSortSettingsView`; `ParentSettingsView` (panel, version); `ParentGameCard` (分類 card lines beside the 中文字 ones); `PerformanceRecorder.sortSettingChanged`.
- Version 0.41.0 / 91: `Info.plist`, `ParentSettingsView.versionLabel`, `PerformanceRecordTests`, `WeeklyReportPDFTests`.
- Tests: new `PatternSortCoreTests` (11: T11, T1, T2 patterns, T3/T4/T5 patterns, T2/T3 odd one out, T2 sorting, T4, T5, T7, T12, T15), `PatternSortRoundTests` (9: T13, T14, T16 kiosk model, the two lanes' miss wait, the deadline's stop, late speech reports, T6, T8, T10), `OddOneOutWiringTests` (6: T9a, a 形狀 week never reads as 同款唔同色, T17, the R2 wiring, the R3 wiring, board / voice / parent wiring); they run first. Updated pins: ActivityTests, MissionGameAssignmentTests, HanziTapTests, HanziWriteTests, HanziFindTests, HanziParentTests (the four kinds report under 其他 until P3), StatusClockTests, StatusChipLayerTests, PerformanceRecordTests, QuestionGeneratorTests, SessionTests (runner, banner).
- Astra implementation review R1 (2026-11-15 20:18 HKT: NOT READY, 0 blocker / 2 major / 4 minor / 1 nit), fixed on the same branch, still 0.41.0 / 91 (nothing was released):
  - Ladder: both runs belong to the step that earned them (`PatternSortTierProgress.runStep`); `readThrough` reads the dealt step's run; `record` takes the board's dealt step and the 分類方法 it was dealt with (`OddOneOutBoard.methods`), so a 分類設定 change between rounds or during an open deal can no longer skip an unplayed step or drop the read-through. Stored-step skipping unchanged.
  - Determinism: `safePairs` is an ordered array (a set's order changes per process); T1 pins two deals and a digest of 20 seeds at every step of the 3 generators + 自己排, identical in 6 separate processes.
  - Clips all or nothing (`ReadThroughClipPlan`; `SystemSpeechPrompt.playClipSequence` loads every clip first): a clip that does not load or start sends the whole sequence to the zh-HK voice or the silent beat, never a shifted index or an early end.
  - 邊個唔同類 wrong-card tags are `odd_same_<target>` (the older games' `same_shape` means 同款唔同色); no weekly words until P3.
  - 分車房 ★★★ must declare its noise and the noise must vary; the ★★★ 形狀 fallback mixes yellow and blue.
  - The board's hint sets the lane's hint flag, so a later new wrong card records `hint_on` in both lanes.
- Astra code review R2 (2026-11-16 07:20 HKT: NOT READY, 0 blocker / 1 major / 4 minor / 0 nit; R1's findings accepted as resolved), fixed on the same branch, still 0.41.0 / 91:
  - A new wrong card's 0.6 s wait belongs to its lane and deal (`BoardPendingMiss`, one ticket per lane): a 試玩 miss discarded before its callback no longer leaves the child's unfinished board dead; deals, resets and the discard drop only their own lane's wait, and a stale callback applies, clears and blocks nothing.
  - The stamp's 「蓋印！」 follows 分類設定's 廣東話語音 inside `guideSpeakStamped()` (`PatternSortHelp.speaksStamp`), on the stamp's appearance and its replay; other cards unchanged.
  - The 邊個唔同類 row's gap scales with the stage (`CanvasGapRow`, `PatternSortLayout.rowGapPoints`): centred at 640 u at 1920 × 1080 and 1280 × 720 by the layout's numbers; older boards keep their 24-point gap.
  - A sequence's deadline first stops its own speech (deal and generation, `SystemSpeechPrompt.stopSequence`), then ends the light and the reveal; newer or other-lane speech keeps playing.
  - 分車房's look-alike guard also covers a kind or shape helper below ★★★ (blue 巴士 / yellow 叮叮 by colour is refused).
- Astra code review R3 (2026-11-16: READY WITH MINORS, 0 / 0 / 1 / 0; committed as 4b503b0, PR #50) — the one minor fixed on the same branch, still 0.41.0 / 91 (an unreleased PR's fix, as the PR #33 parity hotfix kept 0.33.0 / 68):
  - A speech delegate report now carries its original utterance across the hop to the main actor (`SpeechUnitReport`, alive until routed) and is matched by identity against the current sequence's own utterances (`SpeechSequenceUnits.route`); no `ObjectIdentifier` lookup is left, so a stopped or replaced sequence's late cancel or last finish can no longer be read as the replacement's.
- Verification (Linux box only):
  - `scripts/test.sh` (box toolchain, session `run-tests.sh`): EXIT=0, 47 groups, 520 checks (baseline 44 groups,
    494 checks): + `11 pattern-sort`, `9 pattern-sort-round`, `6 odd-one-out`. At the first delivery (before R1) the
    run printed lines that differed from the baseline only in timing, `weekly report: 4581 → 4589 text budgets` (the
    four new card titles are budget-checked), the version line and the 20 new lines; every weekly golden line is
    identical, and the 8 weekly golden files are byte-identical to the start (also after R1 and R2).
  - A from-scratch build printed only the pre-existing `ProviderBlockedPolicy.swift:101` deprecation (first delivery,
    after R1, after R2 and after R3).
  - `swiftc -parse` OK for the 9 touched `Sources/VisaGames` files. A type-check harness (the new AppModel code and
    `guideSpeakStamped()` copied verbatim over stand-ins, against the built VisaCore, Swift 6) passes; its 8 mutants
    fail. The SwiftUI views and the AVFoundation speech code (incl. the R1 clip code and the R2 `stopSequence`) are
    not type-checked here. R3: a second harness type-checks the speech delegate, its sequence state and
    `sequenceUtterance` verbatim over AVFoundation stand-ins (Swift 6, no warning; 2 negatives fail). Swift 6.0.3 on
    the box also accepts a direct capture of the non-Sendable utterance, so it cannot show the macOS compiler's view.
  - Mutation: first delivery 42 / 42 killed — the 40 design mutants M1–M6, M8–M24, M26–M42 (M7 is P3, M25 is P2) and
    2 extras. After R1 the 42 again (M35 on the new rule) plus M43–M54 for the fixes: 54 / 54 killed. After R2 those
    54 again plus M55–M72 for the R2 fixes: 72 / 72 killed (18 app-file mutants by source guards, 54 by runtime
    checks). R3 (targeted, not the 72 again): 7 new mutants of the report's retention, identity routing, a foreign
    cancel, an early finish, the delegate's phase, the adapter's route and the registration, plus a rerun of the 6
    R2 mutants in the two changed files: 13 / 13 killed. Every restore sha256-verified; the working tree (435 files)
    identical before and after each run.
  - Simplified scan: no Simplified-only character on a new or changed line (48 files).
  - Found by the new tests and fixed: every 分車房 ★ b deal had one item id (so `avoidingItem` could not work); the
    detector's rotation rule was ambiguous (letters now follow first appearance in the row).
  - Design-data deviations: design §4.3's ★★★ b ✓ fixture paints 叮叮 orange, which the tram's art palette does not
    have (the test uses blue); the sorting check reads named colours because the sun PNG's own shade is 12.8 from
    palette orange under deutan.
- Open (Carter, provisional defaults; session `decision-log.md`): the colour thresholds and safe pairs; the category words and scope (Q11); the reveal before the stamp (Q15); free known-wrong re-taps (Q5); what 多啲／標準／少啲 mean here (Q7); four cards at ★★ / ★★★ (Q14); new Cantonese lines beyond Appendix A (size 大嘅 / 細嘅, facing lines, 呢架 / 呢個) and the vehicle words 泥頭車 / 石屎車.
- TO-VERIFY on the Mac mini / TV (not done): `scripts/test.sh`, `scripts/bundle.sh` and the SwiftUI build of every touched app file; the synthesizer delegate under the macOS SDK's Swift 6 isolation; Sinji's `didStart` per utterance; screenshots at 1920 × 1080 and 1280 × 720 with K and the parent corner; the reveal, the parent-entry hold and one stamp on Return with Sinji, clips and the voice off; UAT U1, U2, U6, U7, U9, U10.

## 2026-11-14 — v0.40.1 / 89 — Hanzi H4.1: 中文字 in weekly suggestions, 米字格

- Written by Claude Code on `feat/hanzi-h4-1` from `main` @ `b66e5a4` (0.40.0/88, PR #48), from `visa-games-sessions/hanzi/h4-1/PROMPT.md`: Carter's answers to the five H4 open questions (2026-11-14 03:37 HKT). No change for Q1 (描字提示 labels stay 多啲／標準／少啲; `LetterPickerTests.testReportOffWordingIsOpenClose` unchanged), Q2 (Hanzi's own coach level) and Q5 (stroke_skip counted as a wrong start). Q3 and Q4 below. No commit, push, stash, checkout or reset.
- Q3, 中文字 in the weekly area suggestions:
  - `VisaCore/WeeklyReportText.swift`: `WeeklyTextContext.quizAreas` is now numbers, matching, comparing, letters, hanzi (H4 left hanzi out). It feeds A10 「多做一款「{area}」遊戲。」 (the lowest quiz area two weeks running, among ≥ 2 areas with ≥ 10 answered rounds each, or ≥ 2 of the area's quiz games still learning), A11 「{area}」可以加難度：★★★ 題目／4 個選擇。 and the lowest-area rule. The rules are the ones 字母 already had. 中文字 comes last, in the area map's order (`WeeklyArea.allCases`), so on an equal adjusted rate an earlier area stays the lowest. Hanzi rounds were already quiz rounds with chance 1/45.
  - What follows from the extra candidate: a week where 字母 and 中文字 each have ≥ 10 answered rounds, and no other area does, can now name the lower of the two (before, 字母 had no second area to be compared with); 中文字 rounds can change which area is the lowest.
  - Copy: the existing A10 / A11 templates with the area words 中文字 / "Chinese characters" (`WeeklyArea.hanzi`, D1).
  - Goldens: `weekly-ranking-5.6/reference_text.py` `QUIZ_AREAS` gained "hanzi". The unmodified references reproduced all 8 weekly goldens byte for byte, and the updated reference reproduces them byte for byte too: no fixture holds a Hanzi round. No golden changed.
- Q4, 米字格:
  - `VisaCore/HanziTap.swift`:
    - `HanziWritingGrid` (`tianzi`, `mizi`; the raw values are stored) and `HanziTapSettings.grid`, default `.mizi`. This overrides D3's 田字格 default, pending Carter's confirmation. The key stays `VisaGames.tapHanziSettings.v1`.
    - Decode: a missing, null, mistyped or unknown `grid` reads 米字格 and every other field keeps its saved value. A broken H1 field or an unknown 描字提示 level still loads the defaults (unchanged).
    - `HanziSettingsDraft.setGrid`; `HanziSettingChange` records `grid` (after 描字提示), so a save writes `config_change` `tapHanzi_grid`.
  - `VisaCore/HanziWrite.swift`: `HanziGridLine` and `HanziWritingGridGeometry.lines(for:in:)`. 田字格 = the square's 4 sides plus the centre vertical and horizontal; 米字格 = the same 6 lines plus both corner-to-corner diagonals. The border is solid; the cross and the diagonals are dashed.
  - `VisaCore/HanziParent.swift`: the 寫字格 row: 田字格 / Square grid, 米字格 / Diagonal grid, and the chosen grid's detail line: 「田字格：方框加中間十字；冇斜線，唔會同撇、捺同頭燈爭位。」 or 「米字格（預設）：田字格再加兩條斜線，幫手對準字嘅位置同平衡。」, each with an English line. 「米字格：呢個版本未有。」 is removed.
  - `VisaCore/WeeklyTextTemplates.swift`: `tapHanzi_grid` → 寫字格 / Writing grid, values 田字格 / Square grid and 米字格 / Diagonal grid (in `allWords`, so the weekly word audits cover them).
  - `Resources/HanziTap/hanzi-pack.json`: `defaults.grid` "mizi", `miziGridEnabled` true. The pack mirrors the settings default, as `audioEnabled` did.
  - App (`VisaGames`; SwiftUI / AppKit are not compiled on this box):
    - `TapHanziWriteBoardView` takes `grid`; `drawGrid` strokes the geometry's lines on `HanziWriteBoard.square`. The border is 0xADBFCE, 1.5, solid. The cross and the diagonals share the cross's one style (0xB4C8D8, 1.5, dash 6 / 7).
    - The grid is drawn first on the strokes' canvas (no hit-testing), under the guidance layer and the numbered starts. Border corners are now round caps instead of a 2-unit rounded rectangle.
    - `CanvasActivityHost` passes `model.tapHanziSettings.grid`.
    - `ParentTapHanziSettingsView`: the 寫字格 row has 田字格 / 米字格 buttons through the draft, plus the chosen grid's detail lines.
    - `AppDelegate`: the 中文字設定 save log line adds `grid=`.
    - The find board (翻字卡) has no writing box and is unchanged.
- Version 0.40.1 / 89: `Info.plist`, `ParentSettingsView.versionLabel`, `PerformanceRecordTests`, `WeeklyReportPDFTests`.
- Tests:
  - `HanziParentTests`, new: (15) the grid setting (default, round-trip, a pre-H4.1 blob, 8 odd values, 4 broken blobs, the draft, the recorded change, its weekly names in a card comment and on page 5); (16) the geometry; (17) wiring source guards; (18) 中文字 in the weekly suggestions: A10 still learning, A10 lowest, A11, and none without the rule, including a tie that stays with 字母.
  - `HanziParentTests`, updated: (1) defaults, round-trip, saved keys, pack mirror; (7) copy audit 100 lines (was 96); (13) every row including the grid.
  - `HanziGlyphTests`: the pack's grid. `SessionTests`: runner and banner `18 hanzi-parent`.
- Verification (Linux box only):
  - `scripts/test.sh` (box toolchain): EXIT=0, 44 groups, 494 checks (was 490).
  - `swiftc -parse` OK for the 5 touched app files. A type-check harness (the new app code copied verbatim over a SwiftUI stand-in, against the built VisaCore) passes; its 3 mutants fail.
  - Mutation, 9 / 9 killed: G1 米字格 without diagonals; G2 default back to 田字格; G3 grid key required (old blobs lose their settings); W1 中文字 out of the suggestion areas; W2 中文字 given the 數字・數量 A10 copy. Extras: W3 中文字 before 字母; G4 an unknown grid fails the whole decode; G5 the host passes the default grid; G6 the grid drawn over the strokes. Every restore was sha256-checked; tree and git state identical before and after.
  - Simplified scan: no Simplified-only character on a new or changed line.
- Design: `visa-games-design/hanzi-tap/v2/design.md` decision log gained a "D3 override" row and an "H4 answers" row (Carter 2026-11-14 03:37 HKT, Q1–Q5). `hanzi-spec.json` was not edited (it still has `grid` tianzi, `miziGridEnabled` false).
- Open: confirm the 寫字格 default, 米字格 vs D3's 田字格.
- TO-VERIFY on Mac mini (not done): `scripts/test.sh`, `scripts/bundle.sh` and the SwiftUI build of the 5 touched app files; 米字格 and 田字格 at TV distance, beside 撇／捺 and the headlights; the 寫字格 row layout.

## 2026-11-12 — v0.40.0 / 88 — Hanzi H4: parent cards, 中文字設定 and reporting

- Written by Claude Code on `feat/hanzi-h4` from `main` @ `3ba50e2` (0.39.0/87), from `visa-games-sessions/hanzi/h4/PROMPT.md` (Carter: 「開始做 H4」, 2026-11-12 09:06 HKT), design hanzi-tap v2 (LOCKED D1–D12: the H4 row, § Parent settings, the coach-vs-reveal section, the Parent rows of § Child and parent copy, the reporting paragraph of § Engineering reuse), the v1 H4 row and the six-target addendum. H4 only: no H5 household release, neither card enabled by default, no stroke-order, path, letter, count or clock behaviour change. No commit, push, stash, checkout or reset.
- What H3 already gave (read, unchanged): both Hanzi kinds in `ActivityCatalog.defaultOffKinds` with `requiresPlaytestBeforeStars`; `ParentPlaytestLog` keyed per kind; `toggleMissionStar` refuses a star before that kind's own playtest; `finishTapHanziRound` records the playtest for the kind played only; `tapHanziSpeak` returns at once while 廣東話語音 is off and otherwise uses the existing zh-HK / yue-HK path (silent with no Cantonese voice, never Mandarin, speaks the zhHK line, never jyutping).
- `VisaCore/HanziTap.swift`:
  - `HanziTapSettings.guidance` (描字提示, `TapCountGuidanceLevel`, default `.standard` = the pack's `guideLevel`). Custom decoding: every H1 field is still required (missing / mistyped → the store loads `defaults`); only `guidance` may be missing or null (→ `.standard`), and an unknown value fails the whole decode.
  - `HanziSettingsDraft`: the letter settings' draft + save pattern (`value` / `saved`, `hasChanges`, `revert`, `acceptSaved`). `toggleWeek` keeps 今星期 in pack order, refuses find-only / unknown glyphs (`.notATarget`) and any removal below `HanziScheduler.minimumWeek` = 3 (`.belowMinimum`); choosing the saved week again restores the saved value. `setReviewEvery` accepts 4 or 0 only.
  - `HanziJyutping.line`: a target's pack reading only while 粵拼 is on; nil for find-only glyphs.
- `VisaCore/HanziParent.swift` (new): `HanziParentCopy` — the one 描字提示 label table, every 中文字設定 row, the card lines and the 表現 lines; `TicketUnavailableCopy` — the unavailable ticket's advice per kind.
- `VisaCore/HanziReport.swift` (new): `HanziReportBuilder` / `HanziReportText`, per card and `hanzi:<glyph>` target, from recorded events only with the 表現 review's countable filter and window. Finding: rounds and first try from each round's own `answer_attempt`s (since astra fix1, below; was `round_result.first_try`), wrong cards (`answer_attempt` `correct` false) and confusion pairs (the tapped `glyph` in a pack `confusablePairs` pair with the target). Writing (搵完寫 only, from H3's write fields): writes, trace_clean / trace_assisted (`write_clean`), wrong_start, reverse, off_path, stall (`guide_stalls`), ghost (`guide_ghost_to_end`), redemo (`guide_redemos`). H3 records no separate stroke skip (a pen-down on a later start is a wrong start), so none is shown as a number; the lines say so. No records → one 「未有中文字紀錄。」 line; rounds left only in the rollup are named as such (fix1).
- `VisaCore/PerformanceReport.swift`: `PerfReport.hanzi`; `PerfReportBuilder.build(…, hanziPack:)` (nil → no Hanzi report).
- `VisaCore/WeeklyWindow.swift`: `WeeklyArea.hanzi` 「中文字」 / "Chinese characters" between `letters` and `other`; both Hanzi kinds map to it (were `other`). `WeeklyTextContext.quizAreas` is unchanged.
- `VisaCore/LetterTicketDesk.swift`: `unavailableKinds` (the failed kind, or the assigned kinds the eligibility filters removed from an emptied pool; cleared by a deal or a recovery); `prepare(pool:filtered:seed:…)`.
- D9 labels shipped (Carter has not decided): 多啲／標準／少啲, the labels the app shows for `TapCountGuidanceLevel` today, from `HanziParentCopy.coachLabels`. Detail lines, D9's with the 「提：」 prefix of the standard line dropped (the label is shown before each): 「次次先睇示範；卡住 1 秒就幫。」, 「卡住 2 秒就幫；識寫咗就收少啲提示。」, 「收起路牌同頭燈；卡住 8 秒仲有影子車。」; shown as 「多啲：…」, 「標準（預設）：…」, 「少啲：…」. No 熄 in Sources or fixtures (`LetterPickerTests.testReportOffWordingIsOpenClose` unchanged).
- App (`VisaGames`; SwiftUI / AppKit are not compiled on this box):
  - `ParentTapHanziSettingsView.swift` (new) in the Games tab after the letter settings: header with the play board's robot; 今星期 tiles drawn from the pack's centre lines (targets only; 入 八 本 未 listed as 只做陪襯, not selectable; 「最少要揀 3 個字。」 on a refused toggle); 溫習 關 / 每 4 輪 1 輪; 易混字護欄 開／關; 描字提示 from the label table; 寫字格 田字格 fixed (米字格: not in this build — the H3 write board draws only 田字格); 筆順動畫 「跟現有設定（而家：…）」 read from `tapCountSettings.strokeOrder`, changed only on 數字設定; 粵拼 and 廣東話語音 開／關; 還原 / 儲存 and 「儲存咗先會用；未儲存嘅改動唔會套用。」. The draft is the panel's `@State`, so leaving the Games tab discards it. No sliders.
  - `AppDelegate.swift`: `hanziSettings` is `@Published private(set)`; `saveHanziSettings` (parent mode only) saves through `HanziTapSettingsStore`, reads it back and logs; `tapHanziSettings`; `tapHanziJyutping`; the write round's plan uses `hanziSettings.guidance` (was `tapCountSettings.guidance`); the stroke reveal still uses `tapCountSettings.strokeOrder`; `selectDifficulty` passes the filtered kinds to the desk; `unavailableTicketKinds`; the review build gets the pack.
  - `ParentGameCard.swift`: on both 中文字 cards 「預設關閉 / Off by default」 while no star is on, 建議 ★ / ★★, what the card measures (writing is practice; its help is never a finding miss and costs no time), and 「試玩一次先開星」 under the stars until that card's own playtest. Same robot / cue art as before.
  - `TapHanziBoardView.swift` / `TapHanziWriteBoardView.swift`: an optional `jyutping` line under the flipped card and the two earned picture cards, drawn only when non-nil (the flipped picture gives up 22 u then); hidden from accessibility so it is never read aloud. `CanvasActivityHost.swift` passes `model.tapHanziJyutping`.
  - `ParentReviewView.swift`: a Hanzi row's detail shows `HanziReportText` lines. `PerformanceRecorder.buildReport(…, hanziPack:)`.
  - `LetterUnavailableTicketView.swift`: reachable by Hanzi kinds (a failed Hanzi deal or an emptied pool); the advice now comes from `TicketUnavailableCopy` (Hanzi: 「叫大人長按右下角，睇吓中文字設定。」 plus the card name; letters unchanged); the title lines are unchanged.
- Weekly goldens: the fixtures' own Python references reproduced all 8 goldens byte for byte unchanged, were taught `hanzi` (`reference_model.py` AREAS / AREA_OF, `reference_text.py` AREA_NAMES, `reference_html.py` AREA_ORDER) and regenerated with the README commands: `expected-metrics.json` and `expected-analysis.json` gain a zero `hanzi` area entry; `expected-report.html` differs only in the footer data fingerprint; `expected-text.json` is unchanged. The W1 README's area order line is updated.
- Tests: new `HanziParentTests` adds 9 checks in H4 (banner `9 hanzi-parent`; 44 groups, 485 checks) and 4 more in astra fix1 (banner `13 hanzi-parent`; 44 groups, 489 checks): (1) persistence round-trip of every row, an H1 blob without `guidance`, null `guidance`, 11 invalid / missing blobs → defaults (pack week, audio OFF — ON since the audio-default change below, jyutping OFF, 標準), both games OFF on fresh and corrupt assignments and before each playtest; (2) the week editor over all 42 weeks of 3+ targets, find-only refused, minimum 3, the saved week is what the scheduler deals; (3) coach vs reveal (enum raw values unchanged, only `guidance` changes, the plans' 1 / 2 / 8 s and features match the detail lines, app guards); (4) the label table (labels equal the letter and number parent copy, literal details and lines, each label written once, no 熄); (5) report fixtures with literal counts (playtest, excluded-session, 40-day-old and find-only-target rounds out; writing help never a wrong card; 翻字卡 never has writing; zero events → no report); (6) weekly area and catalogue; (7) 94 new lines (96 after fix1) against both Traditional lists and the OpenCC fixture; (8) the unavailable ticket; (9) SwiftUI wiring source guards. Updated: version asserts 87 → 88 and 0.39.0 → 0.40.0 (PerformanceRecordTests, WeeklyReportPDFTests); HanziWriteTests's H3 guard now expects `TapCountGuidePlan(level: hanziSettings.guidance`.
- Version 0.40.0 / 88 (`Info.plist`, the parent footer `ParentSettingsView.versionLabel`, both version assertions).
- Verification on this Linux box:
  - `bash visa-games-sessions/hanzi/h4/run-tests.sh visa-games-sessions/hanzi/h4/test-box.log` → EXIT=0, 44 groups, 485 checks. The unchanged tree passed first (`test-box-baseline.log`, 43 groups, 476 checks). After astra fix1: `test-box-fix1.log` EXIT=0, 44 groups, 489 checks.
  - A from-scratch build printed only the pre-existing `ProviderBlockedPolicy.swift:101` deprecation (14×), before and after fix1.
  - `swiftc -parse` passed for the 10 touched `Sources/VisaGames` files, before and after fix1.
  - Mutation run (H4 resume session; 8 VisaCore mutants; session `mutations.log`): 7 killed. M4 (`HanziJyutping.line` without the 粵拼 check) survived: no test called `HanziJyutping.line` (fix1 adds that test, below). All 8 restores were sha256-verified, and the post-mutation run (`test-box-postmutation.log`) gave EXIT=0, 44 groups, 485 checks.
  - Not done: no Mac mini build or tests, no `bundle.sh`, no screenshots, no UAT, no install, no TV or Wacom, H5 not started.
- Astra fix1 (review `visa-games-sessions/hanzi/h4/astra/ASTRA-REVIEW.md`: NOT READY, 0 blocker / 2 major / 3 minor / 1 nit). Review findings only; version unchanged (0.40.0 / 88).
  - Major 1, weekly ⚙ for 中文字設定:
    - `saveHanziSettings` now records each field whose read-back value changed. It uses `HanziSettingChange.changes` (VisaCore `HanziTap.swift`) and the new `PerformanceRecorder.tapHanziSettingChanged`, which writes a `config_change` `tapHanzi_<field>` as 數字設定 / 字母設定 do. Values: `week` (pack order), `review_every` (4 / 0), `guard`, `audio` and `jyutping` (on / off), `guidance` (raw level).
    - `WeeklyComparison.kinds(forConfig:)` maps `tapHanzi_` to both 中文字 cards.
    - The deal signature now reads a Hanzi deal's `guard`, and reads its `this_week` as a Hanzi set (`WeeklySignature.hanziSet`) instead of through the ASCII `letterSet` filter. A letter deal's `this_week` is still its legacy `focus_letters`.
    - `WeeklyTextCatalog` names: 今星期中文字 / Characters this week; 中文字溫習 / Character review (每 4 輪 1 輪 / 關); 易混字護欄 / Look-alike guard; 描字提示 / Writing help (also the Hanzi cards' `guide_level`; numbers keep 描數字提示); 廣東話語音 / Cantonese voice; 粵拼 / Jyutping.
    - Locked weekly design §4.10 names the `lineMatch_`, `shapeTrace_` and `tapCount_` families (the code already had `tapLetter_`). `tapHanzi_` follows the same pattern; no other weekly rule changed.
    - The Hanzi review's off label reuses the letter review's 關 / Off words, so `LetterPickerTests.testReportOffWordingIsOpenClose` is unchanged.
  - Major 2: a round's finding first try is now both target cards flipped (`pack.board.targetCards` distinct correct `choice`s) with no wrong card, read from its own `answer_attempt`s. Two flips followed by an abandoned write now count as a first-try find with no write. The 木 fixture now expects first try 1. The generic 表現 ★ rows and the weekly 搵完寫 rate still use the round's `first_try` (unchanged).
  - Minor 1: new `HanziKindReport.rolledUpRounds` counts rollup days with no raw event (the 表現 rows' rule). A card with only rolled-up rounds shows 「呢段時間有 N 局中文字，但逐局紀錄只留 90 日，而家只剩每日總數，冇細項。」 + English instead of 「未有中文字紀錄。」. Beside retained rounds, one line says 「另外 N 局只剩每日總數（逐局紀錄只留 90 日），下面冇計。」 + English.
  - Minor 2: each finding and writing count line is Cantonese, then English on a second line, e.g. "人: rounds 1 · found first time 0 · wrong cards 2 (look-alikes: 入 1)".
  - Minor 3: behavioural `HanziJyutping.line` checks. OFF → nil for every glyph. ON → 人 `jan4`, 木 `muk6` (the pack's data, as the review expected). Find-only glyphs (which have readings under `findOnly`) and unknown glyphs → nil.
  - Nit: the mutation line above now gives the facts.
  - Tests: `HanziParentTests` adds (10)–(13) and updates (5) and (7).
  - Weekly goldens are unchanged (no fixture holds a Hanzi event).
  - A type-check harness of the two changed app members against the built VisaCore passed; its mutated copy failed (session `evidence/fix1-harness.log`).
  - Fix1 mutation run (session `mutations.log`, F1 / F2; same backup and sha256-restore discipline): F1 = M4 again was KILLED by the new jyutping check (HanziParentTests.swift:829). F2 (finding success read from `round_result.first_try` again) was KILLED by the corrected 木 row (HanziParentTests.swift:407). Both restores were sha256-verified. The final `test-box.log` gave EXIT=0, 44 groups, 489 checks. The tree and `git status` were identical before and after.
- Audio default ON (Carter 2026-11-13 00:14 HKT: 「改做預設開，推翻 D4，放入 H4」; session `visa-games-sessions/hanzi/h4/PROMPT-AUDIO.md`). D4's audio default is overridden. Jyutping and both game cards stay OFF; never Mandarin, never romanisation to TTS; no zh-HK / yue-HK voice (and no clip) = silence. Version unchanged (0.40.0 / 88).
  - `HanziTapSettings` init default `audioEnabled: true`, so `HanziTapSettings.defaults` and every store fallback (missing, unreadable, another schema, out-of-range `reviewEvery`) load 廣東話語音 ON. The pack's `defaults.audioEnabled` is `true` (`Resources/HanziTap/hanzi-pack.json`). A saved OFF still loads OFF.
  - Speaker mark: `AppModel.tapHanziAudioOn` is now `hanziSettings.audioEnabled && guideVoice.isAvailable` (`SystemSpeechPrompt.isAvailable`: an installed zh-HK / yue-HK voice), so with no such voice both boards show the mark crossed out. The voice path (`tapHanziSpeak`) is unchanged. `speakQueued` would play a bundled `Voice/hanzi.<key>.m4a` clip even with no system voice; none exists (`Resources/Voice/` holds only README.md).
  - Parent copy unchanged: the 廣東話語音 row (「開咗先出聲，文字提示照常顯示。只用已安裝嘅香港粵語語音；冇就唔出聲。」) makes no default claim, and the 「預設關閉」 lines name the two cards only.
  - Doc comments updated: `HanziTap.swift`, `HanziGlyphs.swift`, `AppDelegate.swift`, and the speaker marks in `TapHanziBoardView.swift` / `TapHanziWriteBoardView.swift` (comments only).
  - Tests: literal ON expectations in HanziTapTests (e) (renamed `testStoresFailClosedWithGamesAndJyutpingOffAudioOn`), HanziGlyphTests (pack defaults) and HanziParentTests (1) (renamed `testSettingsPersistAndFallBackToDefaultsWithAudioOn`). The round-trip and H1-blob values, (12)'s every-other-row value and (13)'s every-field save now carry audio OFF, the non-default; (13) expects `audio=off`. New (14) `testSpeakerMarkShowsOnOnlyWithAnInstalledVoice`: source guards on the expression, both boards' `audioOn:`, the crossed-out mark and `isAvailable` (the HK voice), and no `hanzi.` clip in `Resources/Voice`. Banner `14 hanzi-parent`; 44 groups, 490 checks.
  - Design: `visa-games-design/hanzi-tap/v2/design.md` has a dated "D4 override" row under D4 (the locked D4 text is kept), and its H4 row no longer says "all four OFF defaults". Not edited (design side): `hanzi-spec.json` (`defaults.audioEnabled: false`, `audioDefaultEnabled: false`, `"audio": "OFF"`) and the other design.md lines that give audio OFF as the default.
  - Verification on this Linux box: `run-tests.sh … test-box-audio.log` EXIT=0, 44 groups, 490 checks (one earlier run stopped at a test expectation, fixed). `swiftc -parse` OK for the 3 touched app files. A type-check harness of `tapHanziAudioOn` against the built VisaCore passed; its mutated copy failed (session `evidence/audio-harness.log`).
  - Mutation run (session `mutations.log`, A1 / A2; same backup and sha256-restore discipline): A1 (the init default back to OFF) was KILLED by HanziTapTests.swift:684. A2 (`tapHanziAudioOn` back to `hanziSettings.audioEnabled` only) was KILLED by the new (14) at HanziParentTests.swift:1047. Both restores were sha256-verified. The final `test-box.log` gave EXIT=0, 44 groups, 490 checks. The tree and `git status` were identical before and after.
  - TO-VERIFY on the Mac mini: whether a zh-HK / yue-HK voice is installed (with none, a fresh install stays silent and the mark is crossed out); the voice on by default in both Hanzi games.
- Open (Carter):
  - D9: keep 多啲／標準／少啲, or 教／提／熄 with a narrow exemption in `testReportOffWordingIsOpenClose`, or 教／提 and another word for the off level. One table to change (`HanziParentCopy.coachLabels`).
  - The Hanzi write coach now follows its own 描字提示 (default 標準) instead of the shared number / letter level; a household that had changed the shared level gets 標準 for Hanzi until 中文字設定 is saved.
  - Whether 中文字 should join the weekly report's quiz areas for the area-level suggestions (`quizAreas`, unchanged).
- TO-VERIFY on the Mac mini / TV: the SwiftUI build of every touched view; the 中文字設定 panel layout and scrolling on the Games page; the cards' extra lines; jyutping under the cards at TV distance; the voice when 廣東話語音 is on (installed Cantonese voice); the unavailable ticket text; fix1: a 中文字設定 save writing its `tapHanzi_` lines to the performance log, and the two-line (Cantonese / English) 表現 count lines.

## 2026-11-12 — v0.39.0 / 87 — Clock C5: Watch status strip

- Written by Claude Code on `feat/clock-c5` from `feat/clock-c1` @ `9f00799` (0.39.0/86). Sources: `visa-games-sessions/clock/c5/PROMPT.md`; the clock-playtime design (`visa-games-design/clock-playtime/design.md`: Locked decisions with the R2 84 × 40 u chip, Decision 7, §2.3 row 12, §2.5, §6, §7.1 L3, §9 C5); `chip-rows/compare.md` FINAL v1 §4–§5. Carter's go for C5 with R2: 2026-11-12 00:21 HKT, after TV UAT of C1 showed no clock on Watch. C5 only: no LM header nudge (C4), no parent bars (C2), no ledger (C6), no one-row Watch fallback. No commit, push, stash, checkout or reset.
- `VisaCore/StatusChip.swift`:
  - `StatusChipPlan.hiddenRoutes` is now the LM family only, so Watch gets a plan: strip slot, night tone, Cantonese row, the same accessibility label as the other Cantonese screens.
  - New `StatusChipPlan.screenRect(screenWidth:screenHeight:)`. On Watch it returns the strip chip `WatchStripLayout` places at the top right of the TV safe rect; every other route still maps its slot through the canvas stage.
  - Watch needs this because the stage is letterboxed on screens taller than 16:9. At 1512 × 982 the stage-mapped strip rect (y 108.3–150.8 pt) would sit on the player (top 100.13 pt).
- `VisaCore/StatusSlot.swift`:
  - `rect(for: .watch)` is the strip slot (canvas x 1196–1280, y 0–40).
  - New `watchStripKeepOut` (x 1188–1280, y 0–48): the chip plus the 8 u gap on its left and below.
  - `WatchStripLayout.chip(screenWidth:screenHeight:)` is factored out of `init`, with the same arithmetic.
- App (`VisaGames`; SwiftUI / AppKit are not compiled on this box):
  - `StampWatchTimesUpViews.swift`: `WatchPlaybackView` builds `WatchStripLayout(…, strip: true)` from its GeometryReader size. `watchBody` pads the player's top by `strip.player.y` instead of 20 u.
  - Nothing is drawn in the strip by the Watch view and nothing over the web view. `RoadTimerStrip` (仲有 N 分鐘, last-minute glow / pulse) and the garage hold are unchanged.
  - `StatusClockLayer.swift`: the chip rect is `plan.screenRect(…)`. ShellView's one non-hittable layer now draws the Watch chip as on every other screen.
  - `AppDelegate.swift`: one comment.
- Video size as implemented (the design's geometry model, not measured on a screen):
  - 1920 × 1080: player top 27.0 → 118.8 pt, frame 904.5 → 812.7 pt. A 16:9 video goes 1569.6 × 882.9 → 1406.4 × 791.1 pt: −10.4 % linear / −19.7 % area.
  - 1280 × 720: the same fractions.
  - 1512 × 982: −6.3 % / −12.1 %.
  - The bottom, sides and road strip do not move.
- Tests: new `StatusWatchStripTests` adds 3 checks (banner `3 status-watch`; 43 groups, 476 checks):
  - (1) The Watch plan: slot / keep-out literals; hidden routes = LM family only; 12 shell combinations of a playing video give strip slot, night, Cantonese; Time's up / provider blocked over a video give S; parent gives nil; the night style; the verbatim label, equal to the depot's.
  - (2) L3 at 1920 × 1080, 1280 × 720 and 1512 × 982 with literal values:
    - the chip inside the safe rect on its right / top lines;
    - player top 118.8 / 79.2 / 100.13 pt, exactly 8 u under the chip;
    - the chip clear of the player, web view and video;
    - video sizes and losses;
    - the stage-mapped rect on the player at 1512 × 982; the depot still on the stage;
    - plus 280 window sizes up to 3840 × 2160.
  - (3) Source guards:
    - the Watch view's player top comes from `WatchStripLayout`, one top inset, no hard-coded points;
    - no chip in the Watch view or `ScopedPlayerView`; no overlay attached to the web view; no animation or timer added to the Watch strip (the existing frame outline and the player watchdog timer stay unchanged);
    - road strip and garage-hold needles;
    - one `StatusClockLayer(` in the app and one `StatusChipView(`;
    - no Watch special case around the layer; no parent corner while watching;
    - the layer uses `plan.screenRect` and no focus, key, command or hover API.
- Existing checks updated:
  - version 86 → 87 (PerformanceRecordTests, WeeklyReportPDFTests);
  - StatusClockTests: Watch slot and keep-out, LM family the only hidden route, 15 slot / neighbour pairs (was 14), the Watch view's top needle;
  - StatusChipLayerTests: `testChipSitsAtItsSlotAndHidesOnLineMatch` (renamed; Watch at the strip slot), Watch in the night list, the layer's `plan.screenRect` needle.
- Version 0.39.0 / 87 (`CFBundleVersion` and both version assertions; the footer label stays v0.39.0), continuing the clock capability C0 opened as 0.39.0.
- Verification on this Linux box:
  - `cd /workspace/visa-games-app && env PATH=/tmp/visa-games-swift/toolchain/usr/bin:$PATH LD_LIBRARY_PATH=/home/box/.local/swiftlibs bash scripts/test.sh` → EXIT=0, 43 groups, 476 checks (`visa-games-sessions/clock/c5/test-box.log`). The unchanged tree passed first (`test-box-baseline.log`, 42 groups, 473 checks). The new checks failed to compile before the implementation (`test-box-red.log`).
  - `swiftc -parse` passed for `StampWatchTimesUpViews.swift`, `StatusClockLayer.swift` and `AppDelegate.swift`.
  - Type-check harness (`visa-games-sessions/clock/c5/evidence/`): C1's SwiftUI stand-in, extended, plus `StatusClockLayer.swift`, `WatchPlaybackView` and the C1 ShellView lines copied verbatim. It passed `swiftc -typecheck -swift-version 6` against the built VisaCore module with 0 warnings; three mutated copies failed. The stand-in is not SwiftUI: this is not a macOS build.
  - A from-scratch build printed only the pre-existing `ProviderBlockedPolicy.swift:101` deprecation (14×).
  - Mutation runs with the built binary (`visa-games-sessions/clock/c5/mutations.log`): 8 mutants, all 8 killed, 0 survived. Each touched file was restored byte for byte and checked by sha256, and the post-run list matched the pre-run list for all 4 files. Mutants:
    - Watch back in the hidden rule;
    - the Watch chip in the day tone;
    - the Watch view keeping the 20 u player top;
    - `WatchStripLayout` ignoring the chip;
    - `screenRect` mapping the Watch slot through the stage;
    - the layer placing the chip through the stage (C1);
    - the LM family unhidden with S;
    - an overlay on the web view.
  - The restored tree passed again: `test-box-postmutation.log`, EXIT=0, 476 checks.
  - Not done: no Mac mini build or tests, no `bundle.sh`, no screenshots, no UAT U14, no install, no TV or Wacom.
- Open:
  - Carter, U14: whether the −10.4 % / −19.7 % smaller video is acceptable on the TV.
  - The night chip on the Ink Watch background: the chip's fill (Ink 80 %) matches the background, so it reads by its Paper outline and text. The tone values are still open from C1 (compare.md draws night as #1B2238 / #F4EBD0).
  - TO-VERIFY on the Mac mini / TV:
    - the SwiftUI build;
    - the chip and player from the two GeometryReaders agree at runtime (1080p chip y 54.0–108.0 pt, player from 118.8 pt);
    - the TV's real mode and overscan;
    - taps, pen, keys and first responder still reach the player under the non-hittable layer; VoiceOver reads the chip.
  - Still to do: C4 LM nudge (the LM family is the last hidden route), C2 parent bars, optional C6 ledger.

## 2026-11-10 — v0.39.0 / 86 — Clock C1: child glance chip layer

- Written by Claude Code on `feat/clock-c1` from `feat/clock-c0` @ `0217669` (0.39.0/85), from `visa-games-sessions/clock/c1/PROMPT.md`, the clock-playtime design (`visa-games-design/clock-playtime/design.md`: Locked decisions with the R2 84 × 40 u chip; D-C0a/b/c, Carter 2026-11-10 15:15 HKT; §1.3, §2.1–2.3, §2.7, §6, §9 C1; Appendix A) and `chip-rows/compare.md` FINAL v1 §5. C1 only: no parent bars (C2), no LM header nudge (C4), no Watch strip (C5), no play-time ledger or storage (C6). No commit, push, stash, checkout or reset.
- `VisaCore/StatusSlot.swift`: `StatusRoute.setup` (design §2.3 row 13) at S / K, because D-C0c shows the chip on Setup. The LM family and Watch still have no slot.
- `VisaCore/StatusChip.swift` (new), pure:
  - `StatusRoute(mode:providerBlocked:timesUp:taskRoundOpen:letterTicketUnavailable:boardKind:playRoute:)`: the screen `ShellView.childOrLegacy` shows, in its branch order; nil under parent controls (a parent's 試玩 board included) and for an open round without a kind.
  - `StatusChipPlan(route:activeKind:thinkPauseRemaining:)`: slot, tone, language and Think Pause dim; nil without a route and on `hiddenRoutes` = LM family (until C4) and Watch (until C5).
  - `StatusChipTone`: night on Time's up, Resume and Watch; day elsewhere, Setup included.
  - `StatusChipLanguage` (Q3): English on the Letters boards, on the stamp after a Letters round (`StampSuccessView` `englishOnly`) and on the English tap-count twins; Cantonese elsewhere. `StatusChipText.text(in:)` / `spoken(in:)`.
  - `StatusChipCopy.chipAccessibility`: one label, clock.a11y then chip.a11y (D-C0b): 「而家時間：下午3時45分。由開App計：52 分鐘」 / `Time now: 3:45 PM. Since app start: 52 min`; both languages on Cantonese boards, English alone on English boards.
  - `StatusChipContent(date:launchUptime:nowUptime:language:)`: `h:mm` from the date; the bottom row from the two uptimes only (`ElapsedSinceLaunch`).
  - `StatusChipStyle(tone:increaseContrast:reduceTransparency:)` (design §1.3): day Paper 92 %, inkSoft 2 u outline, Ink text; night Ink 80 %, Paper 2 u outline at 35 %, Paper text; Increase Contrast solid fill and a solid 3 u outline in the text colour; Reduce Transparency solid fill. Think Pause 45 %, 0.2 s fade.
  - `StatusChipLayout`: compare.md §5 inside (padding 6, corner 10, glyph Ø 12 at x 6–18 / y 13.5, `3:45` 16 u bold from x 22 on baseline 18.5, elapsed 11.5 u semibold from x 6 on baseline 33.5) and the R2 mockup glyph proportions.
  - `StatusChipRefresh`: the start, then each wall minute and 1 s after each minute since launch (at most two a minute); the bottom row stops at 100 h (`99+`) and for unusable uptimes; a start that is not a real instant ends the sequence.
- App (`VisaGames`; SwiftUI / AppKit are not compiled on this box):
  - `StatusClockLayer.swift` (new): `StatusClockLayer` (`Equatable`, `.equatable()` at the call site) draws the chip at `StatusSlot.onScreen(plan.slot, …)` in a `GeometryReader`, `.allowsHitTesting(false)` on the whole layer, no gesture, button or focus. A `TimelineView` with a `TimelineSchedule` over `StatusChipRefresh` redraws it; no `Timer`, no `Date()`, no `model.now`. `StatusChipView`: rounded rect with the style's fill and outline, the clock glyph (`Shape`), two rows with `.monospacedDigit()`, `.lineLimit(1)`, `.fixedSize()`, baselines placed by `.alignmentGuide(.top) { $0[.firstTextBaseline] }`; reads `colorSchemeContrast`, `accessibilityReduceTransparency`, `accessibilityReduceMotion`; one static-text accessibility element.
  - `AppDelegate.swift`: `AppModel.launchUptime` (a stored `let` read from `ProcessInfo.systemUptime` when the one AppModel is built, before `app.run()`); `ShellView.statusChipPlan` from the same inputs `childOrLegacy` branches on; the layer in the ZStack after `childOrLegacy` and before the parent corner and pen spark (design §2.1).
- Tests: new `StatusChipLayerTests` adds 8 checks (banner `8 status-chip`; 42 groups, 473 checks):
  - (1) screen → route over `childOrLegacy`'s branches (40 parent combinations nil; provider blocked, then Time's up in lock / play / setup; letter ticket vs depot; the 27 kinds' families; the five play screens; setup);
  - (2) S on 10 routes, S_pick on the picker, nil on the LM family and Watch; `hiddenRoutes` equals the routes without a slot; through the shell: 13 LM boards and Watch hidden, picker S_pick, Time's up over a video S, Setup S, parent nil;
  - (3) tones (3 night routes), languages (7 English pairs, Cantonese elsewhere), dim at 1 s and 5 s but not 0, plans equal across a question change and the pause countdown;
  - (4) the eight tone × Increase Contrast × Reduce Transparency styles by value; WCAG contrast against the chip's fill (text 13.1 : 1, glyph ≥ 8 : 1), outline under the pressable 5 u;
  - (5) words and labels verbatim (0 min, 52 min, 1 h 5 min, 99 h 59 min, 99+; 3:45 PM and 12:05 AM); wall clock never moves the bottom row and uptimes never move the top row; 29,768 generated strings Traditional only (OpenCC fixture and both lists), English boards ASCII; both new sources Traditional only;
  - (6) refresh entries by value (mid-minute, both rows at once, on both boundaries, last change at 100 h, broken uptimes, a non-finite start), 20,000 entries without an end, and one hour drawn every 0.25 s from three starts (one across Hong Kong midnight): the top row never stale, the bottom row at most 1 s stale, at most two redraws a wall minute, none over 60 s apart;
  - (7) the compare.md §5 inside and glyph proportions, with the quarter-em gap and the 5.5 u bottom pad;
  - (8) source guards: ShellView's ZStack order and the plan's inputs; `childOrLegacy`'s branch order and the five play screens (the stamp's `englishOnly`); `launchUptime` a stored `let`, set once; the layer non-hittable once, after its geometry reader, with no button, gesture, focus, timer, `Date()`, `model.`, shrinking, storage or `onReceive`; `StatusChip.swift` reads no clock and stores nothing; the Setup sun accent is non-hittable and accessibility-hidden.
- Existing checks updated: version 85 → 86 (PerformanceRecordTests, WeeklyReportPDFTests); StatusClockTests: 13 routes (was 12) and 14 slot / neighbour pairs (was 13), because Setup is a route.
- Mutation runs with the built binary (`visa-games-sessions/clock/c1/mutations.log`), each file restored and checked by sha256: 18 mutants planned, 14 run (M1–M14), all 14 killed, 0 survived; the writer session hit its usage limit before M15–M18 ran, so those four were NOT run (M15 was left in the tree by the interruption and restored by the coordinator; sha256 of all four touched files then matched `evidence/pre-mutation.sha256`). Mutants planned:
  - Watch dropped from the hidden rule; Setup hidden; the letter-ticket screen mapped to the depot; Time's up tested before provider blocked;
  - no night tone; Letters boards in Cantonese; the dim only from 2 s; Reduce Transparency ignored; an Ink outline at night with Increase Contrast;
  - the English-board label bilingual; the elapsed row read from the wall clock; the bottom row redrawn on wall minutes only (the `.everyMinute` behaviour); no 1 s grace; Setup on S_pick;
  - the layer hit-testable; the launch uptime re-read on every access; the chip dimmed by the playtest's pause; the chip layer above the parent corner;
- Version 0.39.0 / 86 (`CFBundleVersion` and both version assertions; the footer label stays v0.39.0): C1 continues the capability C0 opened as 0.39.0 (D-C0a), as Hanzi H1–H3 kept 0.38.0 over builds 82–84.
- Verification on this Linux box:
  - `cd /workspace/visa-games-app && env PATH=/tmp/visa-games-swift/toolchain/usr/bin:$PATH LD_LIBRARY_PATH=/home/box/.local/swiftlibs bash scripts/test.sh` → EXIT=0, 42 groups, 473 checks, 0 `warning:` lines (coordinator run on the final tree, `test-box.log`). The unchanged tree passed first (`test-box-baseline.log`, 41 groups, 465 checks).
  - `swiftc -parse` passed for `StatusClockLayer.swift` and `AppDelegate.swift`.
  - Type-check harness (`visa-games-sessions/clock/c1/evidence/`): a SwiftUI stand-in with the called signatures plus `StatusClockLayer.swift`, the DesignSystem pieces it uses and the C1 lines of `AppDelegate.swift`, copied verbatim, passed `swiftc -typecheck -swift-version 6` against the built VisaCore module; three mutated copies failed. The stand-in is not SwiftUI: this is not a macOS build.
  - Not done: no Mac mini build or tests, no `bundle.sh`, no screenshots (1920 × 1080 / 1280 × 720 with K outlined), no UAT U1–U8, no install, no TV or Wacom.
- Open:
  - Carter: tone values. design.md §1.3 (and its mockups) is used; compare.md §5 and the chip-rows mockups draw day cream 94 % with a 50 % Ink stroke and night #1B2238 / #F4EBD0.
  - Carter: the accessibility label on English boards is English only (the Cantonese boards' label is bilingual).
  - Increase Contrast at night uses a Paper outline (design §1.3 says "outline Ink 3 u", which would vanish into the Ink fill).
  - TO-VERIFY on the Mac mini / TV: the build; the custom `TimelineSchedule` (redraw at each minute of either row; after a wall-clock change or wake it is not forced to realign, design §1.2 / Appendix B 3); Baloo 2 tabular digits; baselines and row placement; VoiceOver label; Increase Contrast / Reduce Transparency / Reduce Motion; pen, tap and parent-hold pass-through; the chip over the Setup sun accent (1080p: sun x 1744–1884 / y 28–168 pt, chip x 1702.5–1815.9 / y 62.1–116.1); moon vs chip on Time's up / Resume at 1280 × 720.
  - C2 parent bars, C4 LM nudge (remove `.lineMatchFamily` from `hiddenRoutes` and give it S), C5 Watch strip, optional C6 ledger.

## 2026-11-10 — v0.39.0 / 85 — Clock C0: status chip pure core

- Written by Claude Code on `feat/clock-c0` from `main` @ `86002df` (0.38.0/84), from `visa-games-sessions/clock/c0/PROMPT.md`, the clock-playtime design (`visa-games-design/clock-playtime/design.md`: Locked decisions 1–10 with the R2 84 × 40 u chip, Carter 2026-11-10 13:45 HKT; §7.1 L1–L3 and L-E; §9 C0; Appendix A) and `chip-rows/compare.md` FINAL v1 §4–§5. C0 only: VisaCore logic and Linux checks. No view, no AppModel / AppDelegate change, no play-time ledger or storage (C6). No commit, push, stash, checkout or reset.
- `VisaCore/StatusClock.swift` (new):
  - `StatusClockText`, always Asia/Hong_Kong (`PerfClock.calendar(PerfClock.hongKong)`, integer formatting, no locale or formatter template):
    - `clock`: `h:mm`, 12-hour, no AM/PM, no seconds (00:05 → `12:05`, 12:00 → `12:00`, 15:45 → `3:45`);
    - `clock24`: `15:45`;
    - `accessibility`: 「而家時間：下午3時45分」 / `Time now: 3:45 PM`.
  - `ElapsedSinceLaunch(launchUptime:nowUptime:)`: floored whole minutes from two monotonic uptimes; no `Date` goes in. A backwards or non-finite uptime gives 0.
    - `text`: 「0 分鐘」…「59 分鐘」, 「1 小時 0 分」…「99 小時 59 分」, 「99+ 小時」 from 100 h; ABC boards `0 min`…`59 min`, `1 h 0 min`…`99 h 59 min`, `99+ h`;
    - `accessibility`: 「由開App計：52 分鐘」 / `Since app start: 52 min` (from 60 min the chip's own text, e.g. 「由開App計：1 小時 5 分」);
    - `parentCaption`: 「由開App計 52 分鐘」 / `52 min since app start`.
  - `StatusChipCopy` / `StatusChipText` (`zh` for Cantonese boards, `en` for ABC boards, `bilingual` = `zh / en`): Appendix A chip.elapsed, chip.elapsedHours, chip.a11y, bar.sinceStart, clock.a11y and bar.hkTime, plus the `99+` overflow. The C6-only rows (today, card, notes, flags, save banners) are not added.
- `VisaCore/StatusSlot.swift` (new):
  - `StatusRoute`: the 12 child screens of design §2.3 (setup and the parent bars are not canvas routes). `init(board:)` maps every `ActivityKind` to its header family: 10 Board-2, 4 Hanzi / Letter, 13 LM family.
  - `StatusSlot`: S (x 1190–1274, y 6–46), K (x 1182–1280, y 0–56), S_pick (x 1042–1126, y 6–46), K_pick (x 1034–1132, y 0–56) and the Watch strip canvas rect (x 1196–1280, y 0–40). `rect(for:)` / `keepOut(for:)`: S on rows 1–3, 5–7 and 9–11, S_pick on the picker, nil on the LM family (until the C4 nudge) and on Watch (until the C5 strip). `onScreen` uses `DesignTokens.stageLayout`; `safeRect` uses `DesignTokens.safeAreaFraction`.
  - `WatchStripLayout`: today's Watch and the C5 strip in screen points, with today's insets (36 u sides, 20 u top, 12 u spacing, 78 u road strip, 20 u bottom, 8 u web-view inset). With the strip, the chip sits at the top right of the TV safe rect (design §2.5: safe top = 5% of the screen height) and the player top 8 u under it; only the top moves. On 16:9 the chip is the canvas rect x 1196–1280, y 0–40.
- Tests: new `StatusClockTests` adds 9 checks (banner `9 status-clock`; 41 groups, 465 checks):
  - L1:
    - 00:05 → `12:05`, 12:00 → `12:00`, 15:45 → `3:45` / `15:45`, 9:07, 12:55, 1:00, midnight, seconds dropped (15:45:59.999 → `3:45`), and all 1,440 minutes of a Hong Kong day;
    - the process zone forced to UTC, America/New_York and Asia/Kolkata (TZ and Foundation's default; each offset asserted, then restored): still Hong Kong. Source guard: no host zone, calendar, locale, `DateFormatter` or `String(format:)`, and `PerfClock.calendar(PerfClock.hongKong)`;
    - 「而家時間：下午3時45分」 / `Time now: 3:45 PM`, 上午 / 下午 at 12:05 AM, 12:00 PM and 11:59 AM / PM;
  - L-E:
    - 0 s, 59 s, 59.75 s, 60 s, 52 min 59 s, 59 min, 59 min 59.75 s, 60 min, 65 min, 10 h 59 min, 99 h 59 min (and + 59.75 s), 100 h and 1,000 h, floored, on both boards; the accessibility and parent-caption forms; minutes 0–6,001 give only the seven budgeted shapes (widest `99 小時 59 分` / `99 h 59 min`);
    - backwards, negative and non-finite uptimes give 0, and a huge span gives `99+`; the same uptimes under three forced zones give the same figure. Source guard: the type's code names no `Date`, `Calendar`, `TimeZone`, `ProcessInfo`, clock or `mach_` call, and its one initializer takes two `TimeInterval` uptimes;
  - L2:
    - S, K, S_pick, K_pick and the Watch canvas rect by their edges, inside 1280 × 720, each keep-out around its slot; route → slot for all 12 routes; on screen at 1920 × 1080, 1280 × 720 and 1512 × 982 as design §2.2 / compare.md §5 print them (±0.05 pt), inside the safe rect;
    - per route, slot and keep-out clear of the Board-2 cluster, the Hanzi / Letter header, the picker art and the parent corner (13 pairs), with the quoted 8 / 26 / 8 u gaps. S and K sit on the picker art (why the picker uses S_pick). Today's `LineMatchLayout.header` (20, 16, 1240, 96) and visa badge run under S, so the LM family has no slot; the nudged header and badge (§2.4) are clear of S and K. The 27 kinds fall into 10 / 4 / 13 families;
  - L3: at 1920 × 1080, 1280 × 720 and 1512 × 982, the chip is inside the safe rect (right edge on the safe line, top on the safe top), the player starts 8 u under it with the same sides, road strip and bottom, and the frame, web view and video match the design (1080p: player top 118.8 pt, frame 812.7, web view 791.1, video 1406.4 × 791.1; today 27.0, 904.5, 882.9, 1569.6 × 882.9). Video −10.4% linear / −19.7% area (±0.05 points) on 16:9, −6.3% / −12.1% at 1512 × 982. Source guard: the model's insets are today's `StampWatchTimesUpViews` watchBody and road strip;
  - copy: Appendix A verbatim; 19,448 generated strings and both new sources against the OpenCC fixture and both lists (the fixture lists 开 计 钟 时 间, and 「由开App计：52 分钟」 is caught); ABC-board strings are ASCII; no unfilled placeholder.
- Existing checks updated: version 84 → 85 and 0.38.0 → 0.39.0 (PerformanceRecordTests, WeeklyReportPDFTests); the runner registers the new checks before the macOS PDF block.
- Mutation runs with the built binary (`visa-games-sessions/clock/c0/mutations.log`), each file restored and checked by sha256. All 7 fail a status-clock check:
  - elapsed rounded instead of floored (59 s → 1);
  - the clock without the fixed Hong Kong zone. Only the forced-zone check catches it: this box's own zone is +08:00;
  - `99+` from just after 100 h (100 h → 「100 小時 0 分」);
  - no clamp for a backwards uptime (−1);
  - the Watch chip on the canvas instead of the safe rect (1512 × 982: chip top 108.3 pt, not 49.1);
  - the LM family given S before the C4 nudge;
  - noon spoken as 上午 / AM.
- Version 0.39.0 / 85 (`Info.plist`, the parent footer `ParentSettingsView.versionLabel` and both version assertions). The footer line is the only `Sources/VisaGames` change.
- Verification on this Linux box:
  - `cd /workspace/visa-games-app && env PATH=/tmp/visa-games-swift/toolchain/usr/bin:$PATH LD_LIBRARY_PATH=/home/box/.local/swiftlibs bash scripts/test.sh` passed (`visa-games-sessions/clock/c0/test-box.log`, EXIT=0; the banner ends `12 parent-youtube + 9 status-clock`). The unchanged tree passed first (`test-box-baseline.log`, 40 groups, 456 checks).
  - `swiftc -parse` passed for `ParentSettingsView.swift` (version string only).
  - No Mac mini run, no `bundle.sh`, no UAT, no TV or Wacom. The forced-zone checks have run on Linux only.
- Open:
  - Carter: the chip's accessibility wording. The design has three: Appendix A 「由開App計：52 分鐘」 / `Since app start: 52 min` (used), §9 C0 「由開App計：52分鐘」 (no spaces) and compare.md §5 「玩咗 52 分鐘」 / `played 52 min` (Q5).
  - Setup is not a `StatusRoute`: design §2.3 row 13 hides the chip there, compare.md §6 says "same chip at S2, not excluded".
  - TO-VERIFY on the Mac mini: the suite and build; that `systemUptime` stops while the Mac sleeps (Q1); the forced-zone checks under macOS Foundation.
  - C1 chip layer (tones, Think Pause dim, launch uptime captured once), C2 parent bars, C4 LM nudge (`rect(for: .lineMatchFamily)` becomes S), C5 Watch strip (the view uses `WatchStripLayout`), optional C6 ledger.

## 2026-11-07 — v0.38.0 / 84 — Hanzi H3 write board

- Written by Claude Code on `feat/hanzi-tap` @ `6df9bd1` (0.38.0/83), from `visa-games-sessions/hanzi/h3-run3/HANDOFF.md`, design hanzi-tap v2 (§ Writing, the H3 row and the child copy table; LOCKED D5, D10–D12) and the six-target addendum. Two earlier H3 sessions stopped at session limits and left the code below uncommitted and untested (the new files, the wiring, `CFBundleVersion` 84). This run (h3-run3) registered and fixed the checks, brought the H2-era checks up to H3 and verified. H3 only: no parent cards, settings rows, 教／提／熄 labels or report area (H4), no install or Mac mini run (H5). No commit, push, stash, checkout or reset.
- `VisaCore/HanziWrite.swift` (new):
  - `HanziWriteBoard`:
    - the letter write card (440, 126, 400 × 408) with a 350 × 350 田字格 square at (465, 166). The 300 × 300 glyph box is scaled by 7/6 on both axes (no stretch), and the lane is the pack's 36 units on the board. `paths` and `guide` place the pack's centre lines and guide there;
    - `startMarks(_:in:current:)`: every numbered start in MOE order (D10), with its direction arrow 24 glyph units along its stroke and a state (done, current, future). Only the current one takes the pen. A pack leader moves the number, never the start (D12: 右's ③ and ④ share (118, 160) with two leaders);
    - `signBox`: where an AHEAD or STOP sign is drawn, for the clearance checks;
    - `minimumArrivalFraction` 0.7: a stroke counts as drawn no earlier than 70% of its length (design `shortStrokeProgressFraction`), so 下's 點 is a short down-right stroke, never a tap or a nudge.
  - `HanziWriteCopy(pack:)`: the write lines from the pack's copy, with `{H}` filled: header, subline, watch, turn, reprompt, done, re-demo, 停, the tray lines, 「轉彎唔提筆。」 and the legend. It is nil when a key or placeholder is missing.
  - `TapHanziWriteRound`: only a completed 搵完寫 find whose target has a guide opens it. It drives the shared trace engine and coach (`TapCountGuideRun`, `TapCountGuideCoach`, `TapCountDemoTimeline`), as `TapLetterWriteRound` does for letters:
    - the first touch during the car demo only ends it; nothing is painted, not even by that touch's moves;
    - `coachTick` starts each help episode and each sign line once, on the plan's timers: stall ring + ghost, ghost to the stroke end, and the 20 s re-demo at most twice;
    - there is no miss transition. The find board, its misses and its hint are never changed;
    - `resultFields` are practice facts: write_clean, lifts, off_path, wrong_start, reverse, corner_overshoot and the guide's stalls, ghosts and re-demos.
- `VisaCore/TapCountGuidance.swift`:
  - The guide style is injected. `NumeralGuide.compactBoard` / `compactStyles`, set by the letter initialiser (`LetterGuideData`) and the Hanzi one (`HanziGuideData.board` / `.styles`), replace the `latin:` prefix tests. New `aheadSignScale` / `stopSignScale`. Numerals keep their values (nil).
  - `NumeralGuide.CuePauses`: numerals and letters keep `.insideBeats`. Hanzi uses `.stopTurns`: the demo car never waits at an AHEAD sign, and a beat that ends on a STOP turn waits there once for `cuePauseSeconds` (0.3 s), on the same stroke with no hop. That turn is 右's 橫折 corner at (226, 160), the only STOP in the set.
- `VisaCore/HanziGlyphs.swift`:
  - `HanziGuideData.board`: 0.6 car, 42-unit nose, 0.7 chevrons, 30-unit lane dots, STOP 0.8, AHEAD 0.8;
  - `HanziGuideData.styles`: the letter board's widths;
  - the design's `styles.compactBoard.aheadSignScale` is 1.0. At 1.0 the locked 上 and 左 sign centres (glyph y 282) put the sign box at stage y 469–521, past the square's bottom at 516; at 0.8 it ends at 515.8.
- `VisaCore/ShapeTraceCatalog.swift` / `ShapeTraceEngine.swift`: `ShapeTraceQuestion.minimumArrivalFraction` defaults to 0, the old arrival rule for every other trace. When it is above 0, `arrivalDistance` is never earlier than that share.
- `VisaCore/Activity.swift`: `tapHanziWrite` joins `ActivityCatalog.playableKinds` (27 kinds) and stays in `defaultOffKinds` with `requiresPlaytestBeforeStars` (D6). `HanziFind.swift`: comment only.
- App (`VisaGames`; SwiftUI / AppKit are not compiled on this box):
  - `TapHanziWriteBoardView.swift` (new) uses the letter write board's places:
    - the header with the robot (reprompt), the glyph drawn from its centre lines and the 中文 / Find & write pill;
    - the two earned picture cards: cue art, teal glyph and meaning, with 「我隻左手」／「我隻右手」 for 左／右;
    - the cream write card:
      - the 田字格, with a border and a dashed centre cross and no diagonals;
      - the roads, lane dots and teal ink;
      - the numbered starts with their arrows and leaders, and the red end dot;
    - the shared headlights / sign / 「睇住」 badge / demo / ghost drawing, with Reduce Motion;
    - the bubble with the speaker mark, crossed out while 廣東話語音 is off;
    - the tray with the 搵晒 → 寫 chips, its line and the legend for the signs this glyph shows.
    - A touch that ends the demo is dropped until the pen lifts. The STOP sign says 停.
  - `TapCountGuideDrawing.swift` reads the guide's injected widths and sign scales, never a `latin:` key.
  - `CanvasActivityHost.swift`: 搵完寫 shows the write board once its write round is writing or done; before that, the H2 find board.
  - `AppDelegate.swift`:
    - a write round per lane (the child round, a parent's 試玩);
    - after the find and its stroke reveal, `finishTapHanziFind`'s `.awaitWriteRound` begins writing at the shared 描字提示 level (`tapCountSettings.guidance`, never migrated). With a demo it shows 「而家寫『X』！先睇車仔。」, otherwise 「到你喇！跟住箭嘴寫『X』。」;
    - pen down / move / up handlers. The coach runs in `tick()` (every 0.5 s) and on each pen move;
    - coached events show as text and are spoken only through `tapHanziSpeak` (audio on):
      - the beat ahead on a stall or ghost;
      - 「再睇車仔行一次！」 on a re-demo;
      - the sign lines, with 「轉彎唔提筆。」 under 右's corner line;
    - the first help of a write records a non-clean write, as for letters;
    - a drawn write goes back through `finishTapHanziFind`, so the parent-controls hold covers its stamp too;
    - `finishTapHanziRound` merges the write fields and records the write. A playtest records it only in a preview copy, dropped on Return by `clearHanziPreview`. The stamp uses the find's own hint;
    - a reset, a new deal, a new playtest and dropping a playtest clear the write rounds.
    - No penalty, fuel, hint or recognition record comes from writing.
  - By reading (not run): the parent Games list iterates `playableKinds`. 搵完寫 therefore now has its own card ("Games · 27") with its stars locked until its own playtest, and `startPlaytest` accepts it.
- Tests: new `HanziWriteTests` adds 8 checks (banner `8 hanzi-write`):
  - (1) placement and clearance:
    - every beat and cue point projects onto its stroke, and every lane is inside the 田字格;
    - every sign is inside the square and at least half a lane clear of every stroke;
    - numbers are inside the square, clear of the signs and apart;
    - one STOP in the set (右);
    - 右's ③ (arrow down) and ④ (arrow across) share their start with two leaders, and the corner is not a start;
    - find-only glyphs are never written;
    - the compact style is injected for Hanzi, while letters and numerals keep theirs;
  - (2) the demo timeline:
    - one hop per lift, and the duration adds up;
    - Reduce Motion never glides or lifts, and the route covers every stroke;
    - no wait at AHEAD, and no wait anywhere in 人上下左木;
    - 右 waits exactly once, 0.3 s, at its 橫折 corner, on the same stroke on both sides, wheels down (also with Reduce Motion), with the STOP sign blinking;
    - letter and numeral demos keep the pre-H3 pause rule;
  - (3) the round and the coach:
    - only a completed 搵完寫 find opens the round, and a touch during the demo paints nothing;
    - 標準 at 2 / 8 / 20 s. The re-demo restarts the child's turn at its end, so a second 8 s ghost follows inside the 40 s window;
    - the stall ghost and its Reduce Motion pose, and three headlight chevrons;
    - at most two re-demos;
    - 多啲 at 1 / 5 / 15 s, with a demo even once learned;
    - 少啲: no demo, headlights or signs, and only the 8 s ghost;
    - 標準 once learned: headlights only;
  - (4) 右's corner:
    - all six targets at narrow, standard and wide take one pen-down per stroke with no lifts, and only 右's 4th stroke has a corner stop;
    - on 右, a stall before the corner ghosts to the corner;
    - a run-on is held at the corner and coached with the pen still down;
    - turning down finishes the same stroke with no lift, and the write stays clean;
  - (5) 下's 點: a tap, a nudge under 70% or a run down beside the 豎 never draws it; the stroke does, at every tolerance. Without the floor, the wide tolerance counted the dot as drawn before any move;
  - (6) zero penalties, per target:
    - a reversal, a wrong start (右), going off the lane, a lift and a stall are all coached;
    - the find is unchanged: no misses, the same hint, clean recognition;
    - two clean writes make the glyph learned, a coached write resets the streak, and the keys are `hanzi:`;
    - app source guards: no evaluation, fuel, hint, recognition record, entry success or direct voice in the write section; the stamp's hint source; one writing save; a playtest saves only its preview;
  - (7) the write lines are the pack's HK Traditional copy (the fixture, no ASCII letters, no 熄), and the copy fails closed;
  - (8) wiring:
    - playable, default-off and gated by its own playtest; a build-83 assignment reloads with 搵完寫 OFF;
    - host routing;
    - the hold before both the write and the stamp; one `finishTapHanziRound` caller; writing begins once at the shared level; the stamp goes through the hold;
    - the dismissing touch is dropped;
    - write input only in the lock with an open round, or in a parent's 試玩;
    - the tick, the resets and the robot reprompt;
    - the view uses Reduce Motion, the start marks, the shared drawing, pack glyphs and 停, and no Latin furniture;
    - the drawing never tests `latin:`.
- Fixed in this run:
  - two defects in the uncommitted test file:
    - `found` dealt with the default week. A scheduler with no progress always deals the week's first target, so every write round was 人 and `writing("右")` crashed. The parent week now leads with the glyph;
    - check (3) expected one ghost-to-end in its 40 s window, but the shared coach (letters and numerals too) restarts the turn at the re-demo's end;
  - a 熄 in a `HanziWrite.swift` doc comment, which the build-80 rule forbids in Sources (`LetterPickerTests`). It now reads 多啲／標準／少啲.
- Existing checks updated for H3:
  - playable count 26 → 27 (ActivityTests, MissionGameAssignmentTests, HanziTapTests (f)), and no non-playable kind remains;
  - HanziTapTests (e): both Hanzi kinds are OFF on every star for a fresh or corrupt assignment, and a hand-edited one follows its stars. The `.rejectedLastStar` toggle expectation for the formerly unplayable 搵完寫 is dropped;
  - HanziTapTests (f): a build-81/82 assignment reloads with both Hanzi kinds OFF;
  - HanziFindTests (5): 搵完寫 is playable and stamps only once its write round can stamp;
  - HanziFindTests (6): `finishTapHanziRound(token:` has two calls, both in `finishTapHanziFind`;
  - version 83 → 84 (PerformanceRecordTests, WeeklyReportPDFTests; set by the earlier H3 sessions).
- Mutation runs with the built binary (`visa-games-sessions/hanzi/h3-run3/mutations.log`), each file restored and checked by sha256. All 12 fail an H3 check:
  - no 0.3 s wait at the corner;
  - the demo waiting at AHEAD;
  - no 0.7 floor;
  - the dismissing touch painting;
  - no Hanzi style;
  - AHEAD at 1.0;
  - no re-demo cap;
  - letters losing their style;
  - a write wrong start penalised;
  - 搵完寫 stamping without its write;
  - the dismissing touch not dropped;
  - a playtest write saving the child's store.
- Version 0.38.0 / 84 (`CFBundleVersion` and both version assertions, set by the earlier H3 sessions; the footer label stays v0.38.0).
- Verification on this Linux box:
  - `env LD_LIBRARY_PATH=/home/box/.local/swiftlibs PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (`visa-games-sessions/hanzi/h3-run3/test-box.log`, EXIT=0). The banner includes `10 hanzi-glyph + 11 hanzi-tap + 6 hanzi-find + 8 hanzi-write`. The full builds of this run had no compiler warnings.
  - `swiftc -parse` passed for `AppDelegate.swift`, `CanvasActivityHost.swift`, `TapHanziWriteBoardView.swift` and `TapCountGuideDrawing.swift`.
  - The H3 AppModel code was extracted verbatim with stubs for app-only members: the write extension, `speakTapHanziPrompt`, `finishTapHanziFind`, `finishHeldTapHanziFind` and `finishTapHanziRound`. It passed `swiftc -typecheck -swift-version 6` against the built VisaCore module, and a mutated copy failed. SwiftUI / AppKit were not type-checked.
  - No Mac mini run, no `bundle.sh` and no UAT. Not checked: TV / Wacom input, the 田字格 at TV distance, Reduce Motion on the device, the voice.
- Open:
  - Carter: the AHEAD sign scale is 0.8 against the design's 1.0. Keep 0.8, move the 上 / 左 `signAt`, or let the sign cross the square's edge (it stays on the card)?
  - The write round's parent-controls hold is pinned by source guards only, not simulated as in HanziFindTests (6).
  - The 36-unit lane and the 0.7 short-stroke share are still the design's proposed tuning (TO-VERIFY with Wacom / TV).
  - H4: the Hanzi parent cards and settings rows, the 教／提／熄 display labels (D9 vs the build-80 開／關 rule), the 廣東話語音 / 粵拼 toggles and the report area.
  - H5: household release.
- fix1 (`visa-games-sessions/hanzi/h3-fix1/`, a fresh Claude Code session) after the gpt-6-astra ultra review (`h3-astra/ASTRA-REVIEW.md`: NOT READY, 0 blockers / 3 majors / 2 minors). Still 0.38.0 / 84 and uncommitted. All three majors were first reproduced with a probe against the built VisaCore (`h3-fix1/probe/before.log`).
  - M1 and M2 (下's 點 drawn by a still tap; a later start taking the pen, D10). `ShapeTraceQuestion.penRule` is new, and its default `.shared` keeps every other trace as it was. The write round uses `.orderedStarts(holdRadius: 21)`, half the 36-unit lane on the board.
    - Before the car, each only when nearer than the car: a later stroke's numbered start is a wrong start (右's shared ③ / ④ start belongs to the current stroke), the red end is a reversal, and a later stroke's end is a wrong start.
    - The pen takes the car only within 21 units, by a pen-down or a slide. The car then moves only as far as the pen moves on along the stroke.
    - Before, a still tap at 75%, 90% or 100% of the dot drew it at every tolerance, and a tap on 上's ② (88.67 units from ①) painted 60 units of ①. Now both are coached and draw nothing.
  - M3 (the 2 s ghost through 右's STOP). `NumeralGuide.stallGhostEnd` stops a Hanzi guide's stall ghost at the next beat end or STOP the car has not reached. 右 stalled 18 / 6 units before the corner now ghosts to the corner (before: 148 / 224). `TapCountGuideCoach.help` uses it, so the reducer and the view agree. The help bubble's line is `TapHanziWriteRound.helpBeat` (the same boundary). Letters and numerals keep the shared rule. The 8 s ghost still runs to the stroke's end.
  - Minor 1: the numbered starts, their arrows and leaders, and the red end are drawn in a canvas above the guidance layer, so the paint car no longer covers the current number.
  - Minor 2: a scheduled demo line is spoken only while its lane is on screen with its pen open (`tapHanziUsesPlaytest == playtest`, `tapHanziWriteInputOpen`). Entering parent controls bumps `tapHanziGuideSpeechGeneration`.
  - Tests: check (5) adds still taps at 71–100% of the dot, a press, marching taps, a slide and the shared-rule contrast. New check (9) covers only the current start taking the pen and new check (10) the 2 s ghost at 右's STOP. Check (8) adds source guards for both minors and the help line. The banner is now `10 hanzi-write` (40 groups, 455 checks).
  - Verification on this box:
    - box tests EXIT=0 (`h3-fix1/test-box.log`);
    - 13 mutations each fail a check, with files restored and verified by sha256 (`h3-fix1/mutations.log`);
    - `swiftc -parse` passed for `AppDelegate.swift` and `TapHanziWriteBoardView.swift`;
    - the changed AppModel code (with `enterParentAfterAuthentication`) type-checks against VisaCore in a stub harness, and mutated copies fail.
    - No Mac mini, `bundle.sh`, Wacom or TV run.
  - Open: the 21-unit hold radius is new tuning (TO-VERIFY with Wacom / TV). The 口 inset and AHEAD 0.8 vs 1.0 are unchanged.

## 2026-11-06 — v0.38.0 / 83 — Hanzi H2 finding UI

- Written by Claude Code on `feat/hanzi-tap` @ `a8568be` (0.38.0/82), from `visa-games-sessions/hanzi/h2-run2/HANDOFF.md`, design hanzi-tap v2 (§ ★ 搵字翻卡, the child copy table and the H2 row; LOCKED D1–D12) and the six-target addendum. The first H2 session stopped at a session limit before writing any code. H2 only: no 田字格 or write round (H3), no parent cards, toggles or report area (H4), no install or Mac mini run (H5). No commit, push, stash, checkout or reset.
- `VisaCore/HanziFind.swift` (new):
  - `TapHanziBoard`: per-card state for one H1 deal, with `TapLetterBoard.tap`'s rules and its `TapLetterTap` outcomes. Only the first tap on a wrong card is a miss. Tapping a known-wrong card again gives `.knownWrongRetap`, the same card within 0.4 s gives `.doubleTapIgnored`, and a found card gives `.foundRetap`. `init?(deal:pack:)` refuses a deal that some state could not draw: a card glyph without centre lines, a target without a meaning, or a cue picture without artwork. `isClean` means no miss and no hint.
  - `HanziCardFace` / `HanziFlipArt`, `face(_:pack:)` and `slot(_:pack:)`:
    - an unopened card is its glyph, with the same background, ink and scale on every card;
    - a found target shows its cue picture, the target glyph and the meaning;
    - the other target stays an unmarked glyph until it is found;
    - the two collection slots fill in target-card order;
    - the meaning is the pack's `meaning.zhHK`, except that 左／右 use `meaningCue.zhHK` 「我隻左手」／「我隻右手」, because the picture is the child's own hand (D7).
  - `HanziFindCopy(pack:)`: the find lines from the pack copy, with placeholders filled: 「搵晒『上』！」, 「點晒兩張。」, 「仲有一張」, 「搵晒喇！」, 「嗰個係『X』。」, 「呢張係『上』！」, 「再搵『上』！」, 「搵『上』！」 and 「『上』，上面！」. It is nil when a line or a placeholder is missing. Jyutping and voice keys stay separate pack fields and are not shown (D4).
  - `HanziFindFinish`: 翻字卡 stamps; 搵完寫 is `.awaitWriteRound`.
- `VisaCore/HanziCueArt.swift` (new) is generated by the new `scripts/svg_to_hanzicueart.py` from `docs/hanzi-cue-art/illustrations.svg` and `illustration-style.css`:
  - the 14 sprite symbols (12 cue pictures, robot, car-top) as `CanvasArtwork` in their 240 × 200 viewBox;
  - colours from the token sheet's class rules, with `left-hand-2`'s inline skin override applied (and inherited by `right-hand-2`);
  - `<use>` and transforms baked in. The bridge's `scale(1 1.4)` gives its strokes the geometric-mean width, not SVG's anisotropic stroke;
  - an FNV-1a 64 fingerprint of both source files.
  - `docs/hanzi-cue-art/README.md` now describes the converter step.
- App (`VisaGames`; SwiftUI / AppKit are not compiled on this box):
  - `TapHanziBoardView.swift` (new) uses the letter board's places: the header, 2 × 5 cards on the letter grid, a tray with the plaque and two slots, and the bubble at (745, 75). It adds:
    - `HanziGlyphView`: every card, plaque and header glyph is drawn from the pack's centre lines, never from a font;
    - `HanziCueArt` flips with a green tick;
    - the robot as the reprompt button and the 中文 / Find & flip pill;
    - a speaker mark beside every bubble line, crossed out while 廣東話語音 is off. It is not a control;
    - the shared Cantonese tray Think Pause card;
    - a plaque stroke reveal from `StrokeGlyph.hanzi`.
  - `AppDelegate.swift` mirrors the letter round:
    - It loads the Hanzi H1 stores. The settings are read and never saved.
    - The bundled pack and its copy load on first use. If either is missing, the Hanzi kinds are filtered out of tickets.
    - `tapHanziTap` mirrors `tapLetterTap`. A penalty comes only from `.miss`, after 0.6 s, through the shared Think Pause and fuel halving. A known-wrong retap only shows 「嗰個係『X』。」. A first miss keeps that line up through the pause.
    - At pause end it shows the hint after a second miss, or 「再搵『上』！」. The idle nudge comes 10 s after the last action or pause end.
    - When both are found: the plaque stroke reveal (the 筆順動畫 setting), then the stamp for 翻字卡. 搵完寫 holds after the find (H3).
    - Finished and out-of-fuel rounds are recorded in the Hanzi stores (clean = first try, no hint).
    - Playtest rounds go only into preview copies, dropped on leaving parent. A finished playtest is recorded in the playtest log, which is the own-playtest star gate (D6).
    - The deal facts use `gen` `hanzi_v1`.
    - One voice gate, `tapHanziSpeak`: silent unless `audioEnabled` is on, then the existing zh-HK / yue-HK path. A Hanzi round's stamp and out-of-fuel lines go through it too.
  - `CanvasActivityHost.swift` routes `.tapHanziAll` and `.tapHanziWrite` to `TapHanziBoardView`.
  - `ParentGameCard.swift`: the Hanzi art well shows the robot and 人's cue picture. The generic art fell back to a "?" placeholder.
- VisaCore catalogue and desk:
  - `ActivityCatalog.playableKinds` gains `.tapHanziAll` (26 kinds). `tapHanziWrite` stays out until H3, and both stay in `defaultOffKinds` with `requiresPlaytestBeforeStars`. A fresh or build-82 assignment holds 翻字卡 OFF on every star.
  - `LetterTicketDesk.prepare` now also deals the Hanzi board before any round state changes (`dealsBoard`), so a failed Hanzi deal leaves the round untouched (log reason `noHanziDeal`).
- Tests: new `HanziFindTests` adds 5 checks (banner `5 hanzi-find`):
  - (1) tap rules: an explicit sequence, plus 150 scripted deals of both kinds compared step by step with a letter board (same outcomes, misses, finds, known-wrong cards, remaining and tap order); misses always equal the number of known-wrong cards;
  - (2) render data over 48 rounds in the week, retry and review lanes, both kinds, all six targets and all 12 pictures:
    - ten glyph faces unflipped and after a wrong tap;
    - one flipped (its own picture, the target glyph, the meaning), the other target still a glyph, and 「仲有一張」;
    - both flipped, slots in order, and 「搵晒喇！」;
    - a cue picture without artwork refuses the board;
  - (3) copy: the design-table lines, HK Traditional only (fixture and both lists), no ASCII letters, placeholders filled; a missing key or placeholder gives nil;
  - (4) cue art:
    - the fingerprints match the sources;
    - token colours only, and everything inside the viewBox;
    - 右 mirrors 左 element by element, with the arrow on the other side;
    - the second skin tone appears only on the -2 hands;
    - shadow opacity 0.12;
  - (5) wiring:
    - playable / default-off / no stars before the kind's own playtest;
    - the desk deals the Hanzi board first;
    - app source guards: routing; one penalty path, on `.miss`; the wrong line shown before the voice; one audio gate and no settings save; the Hanzi functions never call the voice directly; no write board; playtest saves only previews; glyphs from pack paths.
- Existing checks updated:
  - playable count 25 → 26 (ActivityTests, MissionGameAssignmentTests, HanziTapTests (f));
  - the non-playable list is `[.tapHanziWrite]`;
  - HanziTapTests (e): 翻字卡 is OFF on every star for a fresh or corrupt assignment; a hand-edited one follows its stars; 搵完寫 is dropped;
  - HanziTapTests (f): a 25-kind build-82 assignment reloads with 翻字卡 OFF and nothing else changed;
  - version 82 → 83.
- Mutation runs with the built binary, each source restored and checked by sha256: all 11 fail at least one check:
  - known-wrong retap penalised;
  - no double-tap window;
  - the other target flips too;
  - 左 meaning 左邊;
  - 「仲有一張」 at two remaining;
  - a cue without art accepted;
  - a stale art fingerprint;
  - the app penalising a known-wrong retap;
  - an ungated voice;
  - 搵完寫 stamping;
  - 搵完寫 playable.
- Version 0.38.0 / 83 (`CFBundleVersion` and both version assertions; the footer label stays v0.38.0).
- Verification on this Linux box:
  - `env LD_LIBRARY_PATH=/home/box/.local/swiftlibs PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh`, logged to `visa-games-sessions/hanzi/h2-run2/test-box.log`. The banner includes `10 hanzi-glyph + 11 hanzi-tap + 5 hanzi-find`.
  - One earlier run failed the weekly-model timing budget at 325 ms (budget 300 ms). Two direct re-runs of the same binary took 133 ms and 143 ms, against a 141 ms baseline before any edit.
  - `swiftc -parse` passed for `AppDelegate.swift`, `CanvasActivityHost.swift`, `TapHanziBoardView.swift` and `ParentGameCard.swift`. That is syntax only; SwiftUI / AppKit were not type-checked.
  - No Mac mini run, no `bundle.sh`, and no UAT. TV / Wacom card selection and glyph contrast are not checked.
- Fix round 1 (from `visa-games-sessions/hanzi/h2-astra/ASTRA-REVIEW.md`: NOT READY, 0 blockers, 1 major, 0 minors, 1 nit; handoff `h2-fix1b/HANDOFF.md`, after the `h2-fix1` session stopped at a session limit with no code change). Same build 83. No commit, push, stash, checkout or reset.
  - Major: parent controls opened during the plaque stroke reveal. The delayed finish then ran under parent controls: it saved the round to the Hanzi stores and set `activityJustCompleted`, but `applyEntrySuccess` needs the lock, so Return left a finished board that took no taps, with no visa. Now:
    - `VisaCore/ChildFinishHold.swift` (new): `finishesNow(_:mode:)` holds the round outside the lock; `release(openRound:mode:)` gives it back once, in the lock, only while it is still the open round (any other held round is dropped); `drop()`.
    - `finishTapHanziFind` holds an open child round outside the lock, before the reveal wait and before anything is saved. `returnToChild` calls `finishHeldTapHanziFind()` last, after leaving parent, and the held find runs once. `resetTaskRound` drops the hold (new ticket, out of fuel, storage or entry-UAT reset, a visa ending).
    - A Return into a running visa (測試一分鐘簽證, or a 試播 preview's visa) releases nothing; that visa's end resets the round without saving it or awarding it.
    - `finishTapHanziFind`, `finishTapHanziRound` and the 0.4 s celebrate step read the lane's own board (`playtest ? playtestTapHanziBoard : tapHanziBoard`). `currentTapHanziBoard` is the playtest's board during a parent's Hanzi 試玩.
  - Test: `HanziFindTests.testParentDuringTheRevealFinishesOnceOnReturn` (banner `6 hanzi-find`, was 5) runs the real session, ledger, Hanzi progress and hold in AppModel's finish order. Before the fix: saved, completed, no visa, taps ignored. Fixed: nothing saved under parent controls, then on Return one progress record, one ledger award and one visa; a late finish and a second parent visit change nothing, and the ledger rejects the round's ID again. Also: Return before the finish is due; Return into a test visa (nothing released, dropped at its end); a reset under parent controls; the hold's own rules; and AppModel source guards (order, one `finishTapHanziRound` caller, lane boards, one release call, the drop).
  - Mutation runs (`visa-games-sessions/hanzi/h2-fix1b/mutations.log`), each file restored and checked by sha256: all 11 fail the new check: no hold; a mode guard without resume; no release on Return; release before leaving parent; reset keeps the hold; the find back on `currentTapHanziBoard`; release into the playtest lane; release not clearing; release ignoring the open round; finishing outside the lock; releasing outside the lock.
  - Nit: `scripts/svg_to_hanzicueart.py` (docstring and template) now credits `HanziFindTests` with the fingerprint check; regenerated `HanziCueArt.swift` differs only in that comment.
  - Not changed: the letter, tap-count, shape-trace and guided line-match finishes. By reading, each still drops (or, letters, saves without a visa) a finish that comes due under parent controls; not exercised.
  - Verification on this Linux box: `env LD_LIBRARY_PATH=/home/box/.local/swiftlibs PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (`visa-games-sessions/hanzi/h2-fix1b/test-box.log`, EXIT=0; the banner includes `10 hanzi-glyph + 11 hanzi-tap + 6 hanzi-find`). `swiftc -parse` passed for `AppDelegate.swift`, and the edited AppModel members, extracted verbatim with stubs, passed `swiftc -typecheck -swift-version 6` against the built VisaCore module. SwiftUI / AppKit were not type-checked. No Mac mini run, no `bundle.sh` and no UAT.
- Open:
  - H3: the 搵完寫 write round (田字格, the write-round entry after the find, adding `tapHanziWrite` to `playableKinds`);
  - H4: the Hanzi parent cards (suggested ★ / ★★, settings rows, 廣東話語音 / 粵拼 toggles), the report area, and the unavailable-ticket screen naming letters;
  - Carter: 左／右 flipped-card label (「我隻左手」 vs 「左邊」), and whether a Hanzi round's 「蓋印！」 / out-of-fuel lines should stay silent with audio off;
  - H5: household release.

## 2026-11-06 — v0.38.0 / 82 — Hanzi H1 pure core

- Written by Claude Code on `feat/hanzi-tap` @ `3b73717` (0.38.0/81), from `visa-games-sessions/hanzi/h1-run2/HANDOFF.md`, the six-target addendum (2026-11-06) and `visa-games-design/hanzi-tap/v2` (LOCKED D1–D12). Run 1 stopped at a session limit with the kinds and `HanziTap.swift` uncommitted, untested and without a version bump. Run 2 compiled and checked that code, fixed one defect, and added the tests and the version bump. Pure core only: no SwiftUI view, parent card, report area or install. No commit, push, stash or checkout.
- Kinds `tapHanziAll` (中文字 · 翻字卡 / Find & flip, L1) and `tapHanziWrite` (中文字 · 搵完寫 / Find & write, L2):
  - appended after the 25 build-81 kinds (`ActivityKind.allCases` 27);
  - in `ActivityCatalog.defaultOffKinds` with `requiresPlaytestBeforeStars` (D6), but not in `playableKinds` (still 25) until their UI exists (H2–H4). `MissionGameAssignment` therefore drops them on load, rejects toggling them and never pools them;
  - parent titles, short labels (翻字卡 / 搵完寫, shared with letters), help, hint, perf catalog (ten `card-N` slots, chance 1/45), weekly words 啲中文字 / the characters, and every app switch case. `WeeklyArea` is `.other` until H4. The app's prompt and playtest voice cases return without speaking.
- `VisaCore/HanziTap.swift`:
  - Stores, each under its own key with `hanzi:<glyph>` entries: `VisaGames.tapHanziSettings.v1` (schema 1), `VisaGames.tapHanziProgress.v1`, `VisaGames.tapHanziWriteProgress.v1`, `VisaGames.tapHanziRoundIndex.v1`, `VisaGames.tapHanziCueDecks.v1`. No letter store is read or written.
  - Settings: week, review every 4 or 0, confusable guard, audio OFF, jyutping OFF. Missing, unreadable, other-schema or out-of-range data loads these defaults. A week with fewer than three pack targets (`HanziScheduler.minimumWeek`; two before fix round 1) uses the pack week; find-only and unknown glyphs are dropped from it. The games' on/off stays in the mission assignment, as for letters.
  - `HanziScheduler`: the first cycle in the week's order, later cycles reshuffled by seed; a week or retry round is that cycle's visit; never the last target, also across a cycle boundary; a missed target is dealt by no lane (week, retry or review; all lanes since fix round 1) until two other rounds intervene, then comes back as its retry; every fourth round, an older target outside the week whose box spacing has passed (letters' 0 / 2 / 7 days), never the last target. A review goes before a due retry, which keeps its due round and is dealt in the next round.
  - `HanziBoardBuilder`: 2 × 5; both rows permute one five-glyph set that leads with the target; one target per row in different columns; no row in build or pack order, or reversed. Guard, until the target's first clean find round (persisted as `hasCleanRound` since fix round 1, so a later miss no longer re-arms it): paired glyphs stay off; a paired week glyph is replaced by a validated find-only glyph; with none left, no deal.
  - `HanziCueDecks` (both pictures, the lead alternates), `HanziWriteProgress` (learned = two clean writes in a row; a non-clean write resets; pack targets only; clean = the letter completion rule) and `TapHanziGenerator` (no deal without a pack, for another kind, or when the board refuses).
- Six-target minimal adaptation (addendum): the board stays 2 × 5 with five distinct glyphs per row and two targets. The five-glyph set always holds the target and stays within the pack's pool `board.targetWeek` ∪ the dealable find-only glyphs (addendum §2). After the target (and the guard's stand-ins or, unguarded, its confusable partners), the builder draws from the parent-selected week (`HanziTapSettings.validWeek`, a subset of `board.targetWeek`), then the dealable find-only glyphs, then the pack's other `board.targetWeek` targets. With six week targets at least one week glyph sits each deal out. The guard's stand-ins are 入 八 本 未 (all four `displayFormVerified`). Scheduler rules are unchanged; a cycle is six week rounds.
- Defect fixed in the run-1 code: a two-target parent week with 人 or 木 guarded (人上, 人下, 人左, 人右, 人木, 上木, 下木, 左木, 右木) reached only four glyphs and returned no deal. The builder now tops up from the pack's other targets after the week and find-only glyphs (still within targetWeek ∪ approvedFindOnlyPool). Every other deal is unchanged. No parent UI can set such a week yet (H4). Since fix round 1 a two-target parent week becomes the pack week before the scheduler, so only a direct `HanziBoardBuilder.make` call reaches the top-up.
- Tests: `HanziTapTests` adds 8 checks (banner `8 hanzi-tap`):
  - (a) 2 × 5, two targets, one per row, different columns: 300 seeds × six targets × guard on / off / lifted, plus 3,600 generator deals of both kinds with misses and retries;
  - (b) the balanced set over every parent week of two to six targets, for week and review targets, including the top-up weeks;
  - (c) the guard and its stand-ins, lifting (run 2 also expected re-arming after a miss; fix round 1 replaced that with staying lifted), refusal with no verified find-only glyph, an unverified 本 never shown, and find-only glyphs never targets, cues or writing progress;
  - (d) cycle order, no immediate repeat, determinism, retry after two intervening rounds, and review every fourth round by box spacing;
  - (e) fail-closed settings and stores, and the games off for a fresh, corrupt or hand-edited assignment;
  - (f) letter stores byte-identical after a Hanzi run that writes only the five Hanzi keys; build-81 kinds decode unchanged; real catalog counts; HK Traditional copy;
  - (g) two clean writes in a row per glyph, kept apart from Latin, with the clean rule checked on a real trace.
- Existing checks updated for the two kinds: the `defaultOffKinds` list, `ActivityKind.allCases` 25 → 27 (the extras are exactly the Hanzi kinds), and the single-right-choice loop, which now skips the Hanzi family as it does letters.
- Mutation runs with the built binary, each restored afterwards: removing the top-up fails (`no deal: week 人上 target 人 guard true`); due one round early fails the retry order.
- Version 0.38.0 / 82 (`CFBundleVersion` and both version assertions; the footer label stays v0.38.0).
- Verification on this Linux box: `env PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (`visa-games-sessions/hanzi/h1-run2/test-box.log`, EXIT=0; the banner includes `9 hanzi-glyph + 8 hanzi-tap`). `swiftc -parse` passed for `AppDelegate.swift` and `CanvasActivityHost.swift` (syntax only; SwiftUI/AppKit are not type-checked here). No Mac mini run and no UAT.
- Fix round 1 (from `visa-games-sessions/hanzi/h1-run2/ASTRA-REVIEW.md`: NOT READY, 0 blockers, 3 majors, 2 minors, 1 nit; handoff `h1-fix1/HANDOFF.md`, restarted as `h1-fix1b/HANDOFF.md` after the first fix session was killed mid-way with its source edits uncompiled). Same build 82. No commit, push, stash, checkout or reset.
  - M1 retry spacing: every lane skips a missed target whose retry is not due yet (`ready` = not the last target and not cooling). A parent week under `HanziScheduler.minimumWeek` (3 = intervening rounds + 1) uses the pack week, and a pack whose own week is shorter fails to load. Tests: the retry check now covers every round that deals a missed target (its next deal is its retry exactly three rounds later); new `testMissWaitsTwoRoundsInNarrowWeeksAndAcrossCycles` (every week under three → the pack week; the review's 人上 counterexample; all 20 three-target weeks × 30 seeds with misses; a six-target cycle boundary with 木, or 右 and 木, missed, over 100 seeds).
  - M2 guard: `HanziGlyphState.hasCleanRound` is set by the first clean find round and never cleared; the guard reads it. Decoding is back-compatible: a missing field is derived from `cleanRounds > 0`, and every other field is still required. Tests: the (c) block that expected re-arming now expects the guard to stay lifted; new `testGuardStaysLiftedAfterALaterMiss` (a miss before the first clean find keeps the guard; clean → misses → save/load → still lifted; a blob without the field decodes with the derived value; a missing required field loads empty).
  - M3 adapters (pure data): `StrokeGlyph.hanzi(_:in:)` (`hanzi:<glyph>` id and progress key, script `.hanzi`, the 300 × 300 box, the pack's strokes in MOE order with their 筆劃 kinds, a turn only at 右's 橫折 corner), `HanziGuideData.spec(_:in:)` (the pack guide as `NumeralGuideSpec`, `zh` = `zhHK`) in `HanziGlyphs.swift`, and `NumeralGuide(hanzi:in:offset:scale:)` in `TapCountGuidance.swift`. All are nil for find-only and unknown glyphs. Test: `HanziGlyphTests.testStrokeOrderAndGuideAdapters` (2 / 3 / 3 / 5 / 5 / 4 strokes; order, kinds, starts and ends; box bounds; the 右 turn; the shared timeline's draw order, lifts and only pause; beats, cues and lines; placement; nil for 入 八 本 未 and unknown glyphs).
  - m1: new `testReviewGoesBeforeADueRetryWhichKeepsItsPlace`. 左, missed in round 5, is due in round 8; round 8 reviews 人; the queue still holds (左, 8); round 9 deals 左 as a retry. With review off, round 8 deals it.
  - m2: the progress, writing, cue-deck and round stores are versioned by their `.v1` key, and their doc comments say so. A well-formed `.v1` blob with an added `schemaVersion: 2` loads as v1, a `.v2` key is never read, and unreadable blobs load empty. Only the settings store checks `schemaVersion`.
  - Nit: the six-target bullet above names the pack pool (`board.targetWeek` ∪ dealable find-only glyphs) and the parent-selected week.
  - Banner `10 hanzi-glyph + 11 hanzi-tap` (was 9 + 8).
  - Mutation runs with the built binary, each restored and checked byte-identical, all fail at least one new or updated check: cooldown only in the retry lane, two-target weeks accepted, the guard re-armed by `cleanRounds == 0`, the legacy decode defaulting to false, a review round dropping the postponed retry, reversed adapter strokes, and adapter `zh` lines taken from the English. With the earlier-failing checks skipped, the cooldown mutation also fails the narrow-week part and, on its own, the cycle-boundary part (`木 missed in round 6, dealt again in round 8`).
  - Verification on this Linux box: `env LD_LIBRARY_PATH=/home/box/.local/swiftlibs PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (`visa-games-sessions/hanzi/h1-fix1b/test-box.log`, EXIT=0). No app (VisaGames) source changed in this round. No Mac mini run and no UAT.
- Open: H2 finding UI; H3 trace and headlights: the Hanzi write round (`TapLetterWriteRound` builds Latin paths), the 田字格 stage placement and guide style (the 0.6 style is keyed on `latin:`), and wiring the fix-round-1 adapters into them; H4 parent cards, toggles, a week editor (a week under three targets loads as the pack week) and the report area; H5 household release.

## 2026-11-06 — v0.38.0 / 81 fix round 1 — 入／八 MOE display forms; cue-art README

- From `visa-games-sessions/hanzi/h0/ASTRA-REVIEW.md` (NOT READY: 0 blockers, 1 major, 1 nit). Same build 81; data, tests and docs only. No Swift source changed. No commit, push, stash or checkout.
- MOE retrieval (2026-11-06 05:06 HKT, curl):
  - `dictView.jsp?ID=20837&la=0` is 入 (`入,2 畫,入部`) and `?ID=20843&la=0` is 八 (`八,2 畫,八部`), both HTTP 200;
  - `provideStrokeInfo.do?ucs=5165` / `?ucs=516B` returned HTTP 404, as for 木, so the stroke XML is the pages' embedded `xml[20837]` / `xml[20843]`;
  - raw files are in `visa-games-sessions/hanzi/moe/`.
- MOE forms:
  - 入: the 捺 starts above and left, and the 撇 starts on the 捺 (the reverse of 人);
  - 八: the 捺 head is directly above a short, separate 撇.
  - Both match the 2026-11-03 audit rows exactly, so the run-1 paths were wrong, not the audit.
- Pack:
  - 入 and 八 are re-authored from the MOE tracks with the H0 method (`h0/moe_extract.py` → `fit_centrelines.py` → `build_pack.py`). Two cases were added: outline mid-width points for 八's two-point 撇 track, and a polyline fit for the headed 捺 of both.
  - Paths: 入 `M138 111 C125 156 96 189 51 210` / `M107 91 C167 109 174 215 251 209`; 八 `M117 137 C102 167 79 193 50 210` / `M117 92 C175 107 177 213 250 206`.
  - Every start and end is within 0.61 of its MOE track end.
  - `displayFormVerified` is true for both, `moeSource.checked` is count/order/shape with the track ends, and `dealableFindOnly` is 入, 八, 本, 未.
  - Both stay find-only (D2): never targets, no starts, no writing progress.
  - The rest of the pack is byte-identical, apart from the provenance `geometry` line.
- Tests (`HanziGlyphTests`, still 9 checks):
  - the find-only check pins the raw 入／八 MOE track ends, checks the 人／入／八 start relations and requires all four forms verified;
  - the MOE-track check now covers 木 入 八 本 未;
  - the board check expects four dealable find-only glyphs.
  - Mutation runs with the built binary: the pre-fix pack and 人-like 入 paths both fail.
- `docs/hanzi-cue-art/README.md`: "no inline colours" now applies only to the trees, and the `left-hand-2` palette override (inherited by `right-hand-2`) is documented.
- Comparison: `visa-games-sessions/hanzi/h0/SOURCE-COMPARE.md` §1, §3, §4 and §9.
- Verification on this Linux box: `env PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (`visa-games-sessions/hanzi/h0-fix1/test-box.log`, EXIT=0; the banner includes `9 hanzi-glyph`). No Mac mini run, no UAT, and no Chrome render.

## 2026-11-06 — v0.38.0 / 81 — Hanzi H0 data pack (人上下左右木)

- Written by Claude Code on `feat/hanzi-tap` from `main` @ `cd232f5` (0.37.0/80), from `visa-games-sessions/hanzi/h0/HANDOFF.md`, the six-target addendum (2026-11-06) and `visa-games-design/hanzi-tap/v2` (LOCKED D1–D12). H0 only: data and source contract. No activity kind, deal, scheduler, store, find/write UI, parent card or report was added. No commit, push, stash or checkout.
- `Resources/HanziTap/hanzi-pack.json` (`visagames.hanziPack.v1`) contains:
  - six targets 人 上 下 左 右 木, with ordered 300 × 300 centre lines (2 / 3 / 3 / 5 / 5 / 4 strokes), numbered starts with review-label leaders, guide beats and cues, two cue pictures each, meanings, jyutping and voice keys, and MOE provenance;
  - find-only glyphs 入 八 本 未;
  - the 2×5 board with the six-glyph week, five distinct glyphs per row, and confusable pairs including 木–本 and 木–未;
  - defaults with both games, audio and jyutping OFF;
  - 29 child copy lines. Parent labels are not in the pack (H4).
- 人上下左右: the LOCKED spec's centre lines, markers, beats, cues and copy are carried verbatim (右 in MOE order after D5).
- 木:
  - Taiwan MOE order 橫 → 豎 → 撇 → 捺 (4 strokes), from the `xml[26408]` embedded in the cached dictView page. `provideStrokeInfo.do` returned 404 on 2026-11-06.
  - Centre lines are authored from the MOE tracks: one uniform map (scale 0.11 about the box centre), level 橫, straight 豎, and one cubic per 撇／捺. Every start and end lies within 8.51 units of its MOE track end.
  - New beats 「橫先行！」「直落！」「撇落去！」「捺出去！」, one AHEAD cue where the 豎 crosses the 橫, and no STOP. Cue pictures are `tree` / `tree-2`.
- Find-only:
  - 本 (橫豎撇捺橫) and 未 (橫橫豎撇捺) were checked against the cached MOE pages (count, order, track ends) and added to `approvedFindOnlyPool`.
  - 入 and 八 stay in the pool (D2) but are held back from deals. The run-1 入 display path puts the 撇 on top like 人, which contradicts the 2026-11-03 MOE audit. 八 has no cached MOE page, and its audit row conflicts with its path. (Settled in fix round 1, above.)
  - This is recorded as `board.findOnlyDealRule` plus a per-glyph `displayFormVerified`; `HanziPack.dealableFindOnly` is 本, 未 (入, 八, 本, 未 since fix round 1). With six targets the guard never needs a filler.
- `VisaCore/HanziGlyphs.swift`:
  - `HanziPack` decoder (`load(url:)`, `load(data:)`, `loadBundled()`). It fails closed on a wrong schema, a decoding error or any of its `problems`: reference integrity, stroke numbering and kinds, single-subpath SVG, declared start/end vs the path, corners at path joins, box bounds, marker anchors, beat coverage, and STOP only at a true turn.
  - `HanziGlyphs.paths` returns `TracePath`s. Unknown glyphs have no strokes.
- Cue art: `tree` / `tree-2` were added to the design sprite (`hanzi-tap/v2/assets/illustrations.svg`, shared tokens only) and copied with the token sheet to `docs/hanzi-cue-art/`. The app does not draw them yet (H2).
- `scripts/bundle.sh` copies the pack to `Contents/Resources/HanziTap/`.
- Tests: `HanziGlyphTests` adds 9 checks, registered in the runner; the banner reads `9 hanzi-glyph`. They cover:
  - pack, board and defaults;
  - counts, orders, bounds, corners and the verbatim paths;
  - 木 / 本 / 未 against their MOE tracks, with the order pinned;
  - find-only forms and review status;
  - guide and sign policy (AHEAD only at junctions, exactly one STOP);
  - HK Traditional copy against the OpenCC fixture, with 托 exempted as an OpenCC false positive (托住 is standard Traditional);
  - cue IDs against the sprite, and token-only trees;
  - tracing every target at narrow, standard and wide tolerance, one pen-down per stroke;
  - fail-closed loading over 16 mutated packs, plus a `bundle.sh` source guard.
- Version 0.38.0 / 81 (`Info.plist`, parent footer label, both version assertions).
- Source comparison, MOE citations and open items are in `visa-games-sessions/hanzi/h0/SOURCE-COMPARE.md`. Still open:
  - the 入／八 display forms (MOE XML for dictView ID 20837 / 20843) — settled in fix round 1, above;
  - Carter's naturalness check of the new 木 lines and the 本／未 meanings and readings (not checked against words.hk);
  - the D9 熄 label vs the build-80 開／關 rule (H4);
  - H1–H5.
- Verification on this Linux box:
  - `env PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed with exit 0 in `visa-games-sessions/hanzi/h0/test-box-run3.log` (01:20 HKT; the banner includes `9 hanzi-glyph`) and in the orchestrator's re-run `test-box-orch1.log` (02:02 HKT). The final redirect to `h0/test-box.log` was cut off when the session limit hit, and holds only the build lines (corrected in fix round 1). The unchanged baseline also passed before any H0 edit (`test-box-baseline.log`).
  - The first H0 run stopped at the 托 fixture hit; that was fixed in the test, not in the copy.
  - `swiftc -parse` passed for `ParentSettingsView.swift` (version string only). SwiftUI/AppKit are not type-checked here, and `bundle.sh` was not run (no AppKit on Linux).
  - No Mac mini run, no UAT, and no Chrome render.

## 2026-11-05 — v0.37.0 / 80 fix round 1 — reserved warning slots; 開／關 in reports

- From `b80/ASTRA-REVIEW-r0.md` (two minors). Same build 80; copy/layout only; loading stays off-main. No commit, push, stash or checkout.
- Loading height:
  - The grid notes are a fixed two-slot container (`ParentPickerNotes`, `notesHeight` = 2 × 38 pt + 8 pt) in both the picker and its loading placeholder. The 已揀・暫停 warning no longer adds a slot.
  - The summary's conditional warnings block is replaced by one always-present 44 pt status row: loading, the joined warnings (已揀・暫停 / find-only / nothing to write) with the 搵完寫 recovery button, or an all-clear line. Its source is the new pure `VisaCore/LetterSelectionSummary`, which also gives the reserved chip rows for both states.
  - The recovery button condition is unchanged (nothing to write and 搵完寫 assigned).
  - New check covers the default abcde, a real legacy f–j week (i/j not ready), i/j only, and find-only, plus loading/loaded layout parity.
- 開／關 in reports:
  - The weekly report review and mirror-guard "off" values are now `ParentToggleCopy.off` (關), as is the report HTML review scope. The `setting.off` and `assign.off` sentences say 關咗「…」, and the CSV note says 關片.
  - Both Python reference generators (`reference_text.py`, `reference_html.py`) changed with them. Regenerating all four text/HTML goldens with the generators before and after the change reproduces the committed files byte for byte (the fixture weeks never turn anything off), so the golden files are unchanged.
  - New check: the templates and labels say 關咗, the generators match, and no 熄 remains in Sources, the generators or the goldens.
- Verification: `env PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (`b80/test-box-fix1.log`; all golden byte-match lines present; banner 35 letter-picker + 26 parent-scroll). `swiftc -parse` passed for the two changed SwiftUI files; SwiftUI is not type-checked here.

## 2026-11-05 — v0.37.0 / 80 — Letter picker minors/nits (Carter decision 18:58 HKT; copy/layout only)

- Written by Claude Code on `feat/letter-picker` @ `f9a58d8` (0.37.0/79) from the b79 Astra review, the 78 UX review, `letter-picker/design.md` and mockups 01–05. Save, off-main loading, ticket recovery, hooks-off default, eager grids and clock isolation are unchanged. No commit, push, stash or checkout.
- Toggle wording 開／關 (Carter): new `VisaCore/ParentToggleCopy` (`開 On` / `關 Off`). The count card's `TapCountCopy.on/off` alias it; the shape-trace and letter cards' pills use it (both said 熄). Stroke-order "off" is 關. The letter instruction (關燈), review button (關 · 只練揀咗嘅), tile hint, review save reason and YouTube-finder VPN tips say 關. The weekly-report/CSV narrative was left at 熄 in this pass and changed in fix round 1 (above).
- Presets: `PracticePickerPreset.listsItems` + `PracticePickerModel.label(forPreset:)`. The headline is the ready letters (`f g h`), then `ABC group · 5 letters` (school groups: `Jolly Phonics 1 · 6 letters` etc.), then `i、j 未開放 · not ready`. IDs, item lists and apply are unchanged.
- Save feedback: `LetterPickerMessage` (zh + en) for every validation reason, storage error, loading/bank/check message and the saved / save-failed notices. `reason(for:)` still returns the HK Chinese text, so which reason applies is unchanged. The save bar shows both lines in the same 38 pt area. The 搵完寫 star banner is bilingual.
- Stable loading height: every picker block has a fixed height (presets 62 pt, disclosure, legend, tiles, a 38 pt note slot that is always present). While loading, the card draws the whole loaded structure — placeholder picker + footnote, summary, review, more settings, footer — from the saved settings the draft starts from, dimmed and inactive. Residual: a loaded-only note can still appear at `DRAFT ready` (已揀・暫停, find-only, or no writable letter), because only the loaded capabilities show it.
- Glyphs: no glyph paths exist for i j l m n p q r s t v w x y z (`LatinGlyphs.supported` = a–h, k, o, u). So parent tiles and summary chips use `ParentLetterSymbol`: the authored glyph when `LatinGlyphs.hasPaths`, else the letter in the app font (`CanvasFont`, Baloo 2 / system rounded fallback). Child boards and readiness are untouched.
- 睇吓練習建議: 「呢個版本未有練習建議。」 / "Review suggestions aren't available in this build." (no unlock implied).
- `ticket.fill` on the child unavailable-ticket board matches the existing ticket icon on the Time's-up 「再揀車票 / New mission」 button (`StampWatchTimesUpViews.swift:467`); no change.
- Version 0.37.0 / 80 (`CFBundleVersion` + both version assertions). Docs: ADR 0026 (build-80 section), `docs/parent-scroll-diagnostics.md` (loading height). Tests: six new letter-picker checks (toggle wording, preset headlines/sources/omissions, bilingual save messages, whole-card loading structure, glyph fallback, suggestion copy); 79 guards, the preset sub-line test and the stroke-order copy test updated. Banner: 33 letter-picker + 26 parent-scroll.
- Verification on this Linux box: `env PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (output in `visa-games-sessions/b80/test-box.log`). `swiftc -parse` passed for the seven changed app files (syntax only; SwiftUI/AppKit are not type-checked here). Mac mini: `scripts/test.sh` + `scripts/bundle.sh`, then check presets, glyph fallback and loading height on the TV.

## 2026-11-05 — v0.37.0 / 79 — Letter picker UX alignment (style/copy only)

- Written by Claude Code from the UX review of 78 (`ux78/UX-REVIEW.md`), `letter-picker/design.md`, `picker-spec.json` and mockups 01–05, on `feat/letter-picker` @ `c059a6c`. No behaviour change from 78: save, off-main loading, ticket recovery, hooks-off default, eager grids and clock isolation are untouched. No commit, push or branch switch.
- M1: the picker panel uses the app's chunky controls only. The repair, review, review-letter, choose-again, Find & write link, preview 取消 / 套用 and preset buttons use `ParentSmallButton` (now internal), new `ParentChoiceButton` (count-card choice style) or `ChunkyButtonStyle`. The mirror guard is a 開 / 熄 pill (`ParentOnOffRow`). New file `ParentPickerControls.swift`.
- M2: 按學校次序 and 更多字母設定 use `ParentDisclosureButton`, the 進階 full-width button with chevron and 打開 / 收埋 hint.
- M3: `LetterUnavailableTicketView` is built like `ProviderBlockedView`: stage-scaled `CanvasText` and symbol, sky board, Chinese plus English lines (「呢張遊戲票暫時玩唔到」 / "This ticket can't be played right now."; 「叫大人長按右下角，睇吓字母設定。」). It is not hit-testable, so the parent corner hold above it is unaffected.
- M4: tiles have four states. Lit has lamp + ✓, a 3 pt outline and sunny fill. Dim has a hollow lamp and muted fill. Locked has a dashed outline and lock. 已揀・暫停 / Selected · unavailable has a tomato warning outline and badge and stays tappable for removal. A note under the grid repeats it in English.
- Minors: m1 nine columns × 84 pt (9 × 84 + 8 × 8 = 820 pt card width); m2 legend 「亮起＝已揀；暗色＝未揀；鎖住＝未開放。」 + English using the tiles' own marks, plus a capability line; m3 睇吓練習建議 is the disabled fourth preset; m4 presets have English sub-lines (`PracticePickerPreset.subtitle`, default "") and name omitted letters (「ABC group · i、j 未開放」); m5 English lines under headings, status words (`LetterPickerStatus.english`), summary, review and notes; m6 「未儲存嘅改動唔會套用。」 in the save bar; m7 save bar content capped to the 940 pt column; m8 下局 throughout; m9 「已揀 N 個 / N selected」 badge plus the 3–5 hint.
- Nits: spoken HK Cantonese copy (e.g. 「檢查完，揀修復」, 「✓ 揀咗修復」, 「儲存之前要移除」, 「字母卡讀唔到」); one loading wording 「字母卡載入中…」 (`LetterPickerStatus.loadingLetters`); outlined summary panel with letter chips; tiles use radius 12, 2–3 pt outlines and a 3 pt offset shadow; 3 pt save-bar rule; a loading placeholder with the picker's own preset, disclosure, legend and tile sizes.
- Not done: the save-check reasons in `LetterPickerSaveCheck` (VisaCore) remain Chinese-only, because tests pin them and they are shared with persistence errors. The stock `ticket.fill` symbol stays on the child board (sibling uses a stock symbol too).
- Version 0.37.0 / 79 (`CFBundleVersion` and both version assertions). Docs: ADR 0026 (build-79 UI section), `docs/parent-scroll-diagnostics.md` (79 keeps the 78 experiment; expected one-time growth at `DRAFT ready`).
- Tests: three new letter-picker checks (bilingual status + loading wording, preset sub-lines, build-79 UX source guards incl. Traditional-only scan of the four UI files); the 9-column and loading-word expectations updated. Banner: 27 letter-picker + 26 parent-scroll.
- Verification on this Linux box: `env PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (exit 0). `swiftc -parse` passed for the five changed SwiftUI files (syntax only; SwiftUI/AppKit are not type-checked here). The Mac mini must run `bash scripts/test.sh` and `bash scripts/bundle.sh` and check the screens on the TV.

## 2026-11-05 — v0.37.0 / 78 — Review majors + eager-grid snap experiment (HYPOTHESIS)

- Written by Claude Code from `PROMPT-B78.md` items a–g on `feat/letter-picker` @ `2c6524c` (build 77, never installed; Mac mini has 76). Codex astra reviews next. No commit, push or branch switch.
- a. The v1 key `VisaGames.tapLetterSettings.v1` had no writer in any build, so real installs load `.fresh`. Builds 73–77 made `.fresh` an active v2 selection (abcde, review off) without a Save. Now only a saved v2 is active (`LetterSelectionLoad.activeSelection`). `.fresh`/`.legacy`/`.repairV1` keep the v1 generator (default abcde, review every 4) until the first Save, matching ADR 0026 (updated). The 搵完寫 star guard applies only to saved/corrupt v2. The card says 「未儲存之前，小朋友照用舊設定（每 4 局溫 1 局）…」.
- b. `LetterPickerDraft` turns review off whenever its letter list becomes empty (toggle, preset replace, refresh, enable with no candidates), so Save is never blocked by an unchosen review reason. With nothing saved and no edits, the status reads 「未儲存 · 而家用緊舊設定」. Each Save tap logs `DRAFT save … load=… hasChanges=…` plus `DRAFT save result=notReady|blocked|saved|invalid|storeError|error`; a stored Save also logs `DRAFT save stored key=… v2KeyPresent=… readback=…`. A new offline check saves the unchanged default draft from `.fresh` against the real bundled bank (writing on and off) and reads the v2 key back. The existing check already showed defaults pass the Save check with the real bank, so "defaults cannot be saved" is not the UAT cause. The UAT cause is still unproven; the new log lines decide it.
- c. Opening 遊戲 no longer parses the bank or reads the event store on main. `LetterPickerResources` (bank picker, capabilities, 90-day history) is built on the performance queue once per parent visit and cached; Save validates against that same snapshot (no disk read). `LetterWordBankCache.bundled` parses once (warmed off main at launch) and serves child deals, eligibility and facts. The card shows 「字母卡載入中…」 until ready; `DRAFT ready … elapsedMs=` records the wait.
- d. `unavailableLetterTicket` is cleared on parent entry, return to child, test visa, game-assignment change and letter Save, with `VisaGamesLog` lines for set/clear. `selectDifficulty` now deals the letter board before any round state changes, so a failed letter deal leaves depot state untouched. App-target behaviour is covered by source guards only (AppModel is not built offline).
- e. `ParentScrollHooks` installs nothing unless `defaults write family.visagames.mac ParentScrollStackHooks -bool true` (read once per launch, boolean only). Wrapped object arguments are optional. The observe-only log stays on. With hooks off, a held press that began in the vertical scroller counts as scroller interaction (`ParentScrollerPress`).
- f. HYPOTHESIS, not a proven fix: the theme-chip and game-card `LazyVGrid`s above the letter card are now eager chunked HStack rows (`ParentEagerRows`, `ParentGridColumns`). At the constant 852 pt card width they keep the adaptive columns (games 3 × 272 pt, themes 4 × 204 pt). Videos' allowlist grid is unchanged. `now` is no longer `@Published`; ticks redraw every time only in child modes, parent playtest and the parent finder, and on the settings page only during the card flash and 🧪 minute/state changes. `update()` no longer republishes an unchanged `Session` (now `Equatable`). Verify with the build-78 log: no `JUMP` while scrolling down 遊戲, constant `documentHeight` while only scrolling, `TICK begin publish=none` on the settings page. See `docs/parent-scroll-diagnostics.md`.
- g. Existing UX and button styles kept. `CFBundleVersion` 78 and both version assertions updated; marketing/footer stay 0.37.0. Docs: diagnostics guide, ADR 0026, `logs/README.md`.
- Tests added (registered in `TestRunner`): fresh/legacy keep v1 until Save; default draft saves against the real bank; review turns off when emptied; bank cache parses once and retries failures; build-78 app source guards; hooks opt-in; scroller-press fallback; eager columns match the adaptive grids. The draft lifecycle source guard was updated for the new open/clear/status lines.
- Tests registered in `TestRunner`; banner now 24 letter-picker + 26 parent-scroll checks.
- Codex astra review fixes (same build 78):
  - Finding 2: the ticket transition is VisaCore `LetterTicketDesk` (`prepare` picks the kind and deals the letter board before any round change; `recover(route)`). AppModel's `selectDifficulty` changes the round only on `.ready`, and parent entry, return, test visa, assignment change and letter Save call `recoverLetterTicket`. Executable test: a failed deal leaves a round untouched; every non-Save route clears.
  - Finding 3: the editor's bank + history snapshot is a VisaCore `VersionedLoadCache`. 清除表現紀錄 (after the queue clears) and 唔計呢段 / 計返 invalidate it: an in-flight result is dropped, pending waiters get a fresh load, and an open editor reloads (`letterResourcesRevision`) and keeps its draft; Save stays off until the reload arrives. Executable regression test.
  - Finding 4: status words are VisaCore `LetterPickerStatus`; a corrupt v2 reads 「讀唔到 · 字母遊戲暫停，要修復」 (or 「未儲存 · 字母遊戲暫停，要修復」 with edits), never 「而家用緊舊設定」. Tested.
  - Finding 5: the tick redraw rule is VisaCore `ParentClockRedraw`; on the settings page it redraws while the flash was or is active, so the tick crossing `parentFlashUntil` redraws once even when late. Tested.
  - Finding 1 (macOS compile) is pending on the Mac mini.
- Verification after the astra fixes: NOT yet run (the session was not permitted to run the toolchain); `git diff --check` passed.
- Verification before the astra fixes on this Linux box: `env PATH=/tmp/visa-games-swift/toolchain/usr/bin:/usr/bin:/bin bash scripts/test.sh` passed (exit 0; PASS banner includes 21 letter-picker + 25 parent-scroll checks). The first run failed two new test expectations, both test errors: the lazy-grid source guard matched a code comment (comments reworded, guard now matches `LazyVGrid(`), and the 2000 pt column case assumed width capping where the adaptive maths adds columns (case corrected, cap checked at 700 pt). `git diff --check` passed. AppKit/SwiftUI code (AppDelegate, parent views, probe, hooks, recorder) is not compiled on Linux; the Mac mini must run `bash scripts/test.sh` and `bash scripts/bundle.sh`, then UAT 遊戲 scroll + letter Save with the build-78 log.

## 2026-11-05 — v0.37.0 / 77 — DIAG2 parent scroll caller capture

- Carter selected diagnostics-only caller capture at 06:45 HKT and confirmed that build-76 Videos JUMPs at lines 173, 175, 177 and 179 were his scrollbar drags. The Games caller remains unproven. Preserved the build-77 metadata edits and all 101 verbatim evidence lines; the supplied log SHA-256 still matches.
- Added typed native method wrappers for the existing parent NSClipView bounds setters, scroll-to-point and bounds constraint, NSScrollView reflection, and the vertical NSScroller tracking call. The wrappers invoke the original implementation once with unchanged receiver, selector, arguments and result. Observation is gated to the attached parent's exact native objects on the main thread, with recursion, nesting, installation and teardown ownership guards. No view/layout/button/focus/timer policy was changed.
- Added synchronous raw stack capture for unexplained jumps and recent document-height observations. The history retains at most eight events from two seconds, 96 frames per stack and 20 height captures per second; latest omitted-height metadata is explicit. Stack blocks are limited to one per second and one pending writer payload. Symbolication and writes run on the utility queue only for a jump; each line carries a block UUID, sample kind, capture time/age or frame address/symbol. Both unified and rotating file logs receive the blocks. The docs distinguish observed geometry from a proven setter call and explain missing/truncated frames.
- The classifier now recognizes recent vertical-scroller mouse-down/drag and the full native tracking loop, including events consumed inside AppKit. A later downward wheel overrides older scroller grace; ordinary content clicks do not suppress jumps. Added six classifier checks replaying the confirmed Videos/Games sequences and six bounded-history checks, bringing the parent-scroll group to 22 checks. Tests were added before implementation.
- Swift 5 language-mode syntax parsing passed for all three app diagnostic files; the core stack helper also passed standalone Swift 5 language-mode typechecking. Temporary C/native API declaration checks covered the typed IMP/block and saved-address symbolication expressions, but do not replace macOS SDK compilation. `scripts/bundle.sh` was attempted with the portable Linux toolchain and failed with `no such module 'AppKit'` (exit 1; `/tmp/visa-games-swift/diag2-bundle.log`). Native hook execution, timing overhead and Mac mini reproduction remain unverified.
- Final verification: `PATH=/tmp/visa-games-swift/toolchain/usr/bin:$PATH bash scripts/test.sh` passed (exit 0, including all 22 parent-scroll checks; `/tmp/visa-games-swift/diag2-final-tests.log`). `git diff --check`, version consistency and byte-for-byte evidence verification passed. Version remains 0.37.0 / 77 on `feat/letter-picker` at `a4ea0e3`; no commit, push or branch switch was made.

## 2026-11-05 — v0.37.0 / 77 metadata and build 76 scroll capture analysis for FIX1

- Reviewed all seven `JUMP` records in Carter's `parent-scroll-76-2352.log` (1,154 lines, PID 24568). Added the per-event classification and 101 verbatim source lines to `docs/parent-scroll-diagnostics.md`; excerpt contents and the source SHA-256 were verified.
- Games lines 390, 463 and 520 record upward offset changes of approximately 2,445, 2,568 and 2,583 points during negative/downward wheel input. The same parent/card/native scroll identities remain mounted. Each reversal immediately follows a document-height increase of 57, 52 or 50 points with a constant 884-point viewport; the preceding offsets remain within the valid scroll range. The capture has no associated draft edit, explicit scroll command, native focus change or parent exit.
- Videos lines 173, 175, 177 and 179 follow a mouse-down in the scrollbar strip (line 166) and form one continuous ascent to zero. These are consistent with user scrollbar tracking; the log does not record the hit-tested control or the complete native tracking loop, so they do not establish the Games defect in Videos.
- The prior ticks precede the Games reversals by 406, 336 and 265 ms. After the final reversal, 125 further tick pairs publish state without another geometry or offset change. A clock-only root cause is not established; a lazy-grid/anchoring mechanism remains unproven because no per-section geometry or bounds-setter stack was captured. The Games destinations are around 3,600–3,909, not zero.
- Updated `CFBundleVersion` and the two executable-harness version assertions to 77; marketing version/footer remain 0.37.0. No behavioral fix was made at this stage. The requested proof-only condition did not identify a specific implementation change. Carter subsequently selected caller capture for DIAG2, recorded above.
- An official Swift 6.4.2 Debian toolchain and its runtime library were installed only under `/tmp/visa-games-swift`; the download's Swift signature was verified. The initial harness run encountered the pre-existing generated `scripts/__pycache__` directory in a source scan that assumes files. That cache was preserved at `/tmp/visa-games-swift/preexisting-scripts-cache`, without changing source-scan tests. The unchanged build-76 baseline then passed `scripts/test.sh`, including all ten parent-scroll checks. macOS UI compilation remains unavailable here.
- Verification after the build-77 metadata/assertion edits: `PATH=/tmp/visa-games-swift/toolchain/usr/bin:$PATH bash scripts/test.sh` passed (exit 0; output `/tmp/visa-games-swift/build77-test.log`). `git diff --check` and byte-for-byte excerpt verification passed. UI code and diagnostics remain unchanged; no scroll fix or Mac mini result is claimed. No commit, push or branch switch was made.

## 2026-11-04 — v0.37.0 / 76 — Parent scroll diagnostics; root cause unconfirmed

- Carter reports the Games scroll reset still occurs in 0.37.0 / 75. Reviewed the parent hierarchy, the v0.21.3 single-scroll/pinned-exit change, and `87ec364` through `798acc8`. The prior viewport/draft explanation is not established by runtime evidence. No behavioral scroll fix is included in build 76.
- The supplied PID 21954 log contains 126 bare AppKit `sendAction:` entries, without selectors, senders, input types or offsets. They cannot establish letter-tile activation. Authentication succeeded about 15 seconds before the first action burst; the parent deadline is 600 seconds. The shared shell/clock does not establish that the failure is Games-only. Ranked hypotheses and capture instructions are in `docs/parent-scroll-diagnostics.md`.
- Added parent-only native scroll observations: clip offsets, document/viewport geometry, scroll/clip/document/hosting identities, per-instance parent/card UUIDs and body/appear/disappear, tab/draft/picker actions, all explicit settings scroll commands, first-responder requests/results, window changes, and model tick/session publications. Local wheel, tablet and mouse events pass through unchanged; normal offset and input records are throttled. No new scroll-position, focus, identity or layout policy is applied.
- `parentScroll` uses `os.Logger` subsystem `family.visagames.mac` and an asynchronous append-only file at `~/Library/Application Support/VisaGames/logs/parent-scroll.log`, capped at 1 MiB with one `.1`. Every bounds observation reaches the detector: an offset decrease over 200 points without recent upward wheel input emits `JUMP` with the preceding ten context entries. Input logs omit text, pressure and device identifiers.
- Added ten Foundation-only detector/rotation checks to the existing executable harness, with tests written before the core implementation. Updated the existing draft lifecycle source guard to accept logging in the disappearance callback. `CFBundleVersion` and its assertions are 76; marketing version/footer remain 0.37.0.
- Verification here: `git diff --check` and Python checks of plist/footer/build assertions, draft lifecycle source matching and all ten test registrations passed. `bash scripts/test.sh` and `bash scripts/bundle.sh` both stopped at `swift: command not found` (exit 127). No Swift compilation, test pass, native probe attachment, timing overhead or scroll reproduction is claimed. Mac mini build and mouse/trackpad/Wacom capture remain pending. No commit or push was made.

## 2026-11-04 — v0.37.0 / 75 — Parent letter save bar TV readability source fix

- The pinned letter bar now reuses `ParentActionButton` for 還原 / Revert, 取消 / Cancel and 儲存 / Save. Its existing outlined shape and bilingual labels replace the undersized plain buttons. Save uses the sunny primary fill; disabled controls are dimmed, and the validation reason is shown in larger ink text below the buttons.
- The status header uses the same 17-point weight as the action titles. The bar remains mounted at one fixed 116-point height across draft states, preserving the scroll viewport. `ParentActionButton` has module visibility so the letter bar can reuse it; the source guard checks the labels and fixed height.
- Marketing version and build remain 0.37.0 / 75. No commit was made.
- `git diff --check` passed and `Info.plist` still reads 0.37.0 / 75. `bash scripts/test.sh` and `bash scripts/bundle.sh` both stopped immediately at `swift: command not found` (exit 127), so Swift compilation and the Mac mini TV appearance remain unverified here.

## 2026-11-04 — v0.37.0 / 75 — Parent Games scroll snap source fix

- Carter reported that 0.37.0/74 snaps to the top when scrolling past the letter card. In the Games page, the save bar depended on `letterState.draft != nil` above the outer ScrollView, while the letter card's own `onDisappear` cleared that draft and its `onAppear` reopened it. The resulting bar insertion/removal changed the scroll viewport during scrolling. The tile rows already use stable IDs and do not mint a scroll identity.
- The parent page now opens the draft when Games is selected (and on page appear if already in Games), and clears it only on leaving Games or the parent page. The save bar stays mounted at a fixed 102-point height throughout Games, including a loading placeholder. The letter card no longer owns draft appear/disappear hooks or forces its vertical size. Fresh/legacy settings no longer display 「已儲存」 before a v2 save. A VisaCore harness source guard checks these lifecycle and identity rules; the banner now reports 16 letter-picker checks.
- `CFBundleVersion` is 75; marketing version stays 0.37.0. On this Linux box, `bash scripts/test.sh`, `bash scripts/bundle.sh`, `swift build` and `swift test` all stopped at `swift: command not found` (exit 127). Mac mini compilation and scroll/tile UAT remain pending.

## 2026-11-04 — v0.37.0 / 74 — Parent letter settings UAT fix source

- Carter reported on the Mac mini that Games could not scroll to the bottom and Save produced no v2 defaults key. The letter action/error row was at the end of the long Games section; the letter view also reloaded the bundled bank and recalculated capability data during redraws. The prior parent shell has one proven outer ScrollView, so the letter picker now uses eager rows with fixed tile widths inside it, and the panel reports its full intrinsic height.
- Save, Cancel, Revert and the current validation/store reason are in a pinned parent bar while Games is selected. One parent-visit state owns the draft and caches the bank-derived picker, capabilities and 90-day target history on open. Preflight uses the same validator as persistence and maps every typed validation and store error to HK Traditional Chinese copy. The model tests cover the reason table and pre-save enabled state; all 15 letter-picker checks are registered in the executable harness.
- `CFBundleVersion` and its source assertions are 74; marketing version remains 0.37.0. On this Linux box `swift build`, `swift test`, `bash scripts/test.sh` and `bash scripts/bundle.sh` all stopped at `swift: command not found` (exit 127). macOS compilation and the 1280×720/1920×1080 TV scroll UAT remain unverified here.

## 2026-11-04 — v0.37.0 / 73 — Letter picker fix round 1 source

- The five P3/P4 `LetterPickerTests` methods were already called by `TestRunner`; its PASS banner still printed the previous hardcoded count. The banner now reports 13 letter-picker checks.
- `ParentPracticeItemPicker` now computes locked tile names and reasons before building its text, removing the malformed multiline string interpolation reported by the Mac mini compiler. The new and changed VisaGames app call sites were reviewed for further Swift 6 compile issues; no other source change was made.
- On this Linux box, `bash scripts/test.sh` and `bash scripts/bundle.sh` both stop at `swift: command not found` (exit 127). `git diff --check` passed. Swift compilation and native tests remain unverified here.

## 2026-11-04 — v0.37.0 / 73 — Parent letter picker P3/P4 source and P6 release bits

- Based on `feat/letter-picker` at `92e2b4f` (P0–P2, reported PASS by Carter on the Mac mini). Added one reusable parent light-tile picker and the letter host under Games, with draft Save/Cancel, exact per-game lists, explicit 90-day history review pool, simple and collapsed school-sequence preset previews, capability reasons, disabled P5 suggestions and a protected unavailable ticket.
- The v2 Save remains parent guarded. New letter-setting events carry scalar values and one revision. V2 deals record selected/effective focus and review sets; weekly comparison canonicalises legacy `this_week` arrays and guard encoding. The report shows historical selected scopes and actual child target letters separately, with the find-only first-try caveat.
- Version and footer are 0.37.0 / build 73. ADR 0026 records the rollback limitation: an old binary reads preserved v1 settings, not the newest v2 selection. No number/Hanzi picker adoption, P5 recommendation engine, install, commit or push was done.
- Verification on this Linux box: `sh scripts/test.sh` and `sh scripts/bundle.sh` both stopped at `swift: not found` (exit 127). `git diff --check` passed; Python `plistlib` read 0.37.0 / 73; the repository's simplified-only character list found none in the new UI/copy files. Swift compilation, native UI, Mac mini interaction and PDF pagination remain unverified.

## 2026-11-03 — v0.36.0 / 72 — Letters F1 source (f, h and g words)

- Based on main `05585b7`. Added LWT f and h paths, including h's bottom cusp. The guide spec adds f's two-stroke hop and h's STOP cue; the generator now includes both letters. The existing g guide and i/j data are unchanged. f's hop bows left to stay clear of its vertical stroke. Beat seconds are f 1.5/0.8 and h 1.3/0.7/1.5.
- Added f, g and h mnemonics, additive f:t and h:nb board confusables, and 21 locked f/g/h words with emoji IDs and Hong Kong Traditional Chinese glosses. `fire engine` uses `f.fire_engine` / `word.fire_engine`; existing multiword entries use joined IDs, but this key follows the F1 instruction. The only additional UI text change is the parent version footer, which matches `Info.plist` and its source check.
- Updated Latin glyph, guide, word bank, image map and both parent/PDF version source checks. `LetterDealTests.testF1CatalogWordsAndArt` checks a–h catalog coverage and images by reading the SwiftUI source because the private dictionary is unavailable to VisaCoreChecks. `LetterGuideTests.testLetterDataAndGeometry` checks all authored beat/cue points against paths; `testFHopAndHStop` pins the new guide rules.
- Checks on this Linux box: guide regeneration twice gave identical SHA-256 `6b3a6b1264582e889724367e7727ca0957e4a7caa2cce6a7b7a34479e6373e87`; both JSON files parse; a Python check passed for locked words/glosses, image IDs, g/i/j preservation and sampled f/h bounds; `git diff --check` passed. `swift build`, `swift test` and `sh scripts/test.sh` each stopped because `swift` is not installed. No Swift pass or macOS app result is claimed.

## 2026-10-28 — Weekly report W5 fix loop 1 (Mac mini run at `631aa99`)

- Reported from the Mac mini:
  - `sh scripts/test.sh` built with one warning (`PerformanceReviewTests.swift:207`, unused `i`).
  - `testPDFIsA4SixPages` passed.
  - `testPDFTextContainsKeyStrings` stopped the run (exit 133): 「the PDF text is missing 邊個影子」.
- Diagnosis (box, Python Unicode data):
  - 邊個影子 is the first needle with a character whose Kangxi radical twin shares its glyph (子 / ⼦ U+2F26). The three needles before it have none.
  - macOS's PDF writer finds each glyph's code point by looking it up in the font, so the text layer can say ⼦. All 214 Kangxi radicals fold to their ideographs under NFKC. ADR 0025 has the details.
- Changes:
  - `WeeklyReportPDFMacTests` compares PDFKit's text and the needles under NFKC with whitespace dropped; no needle was removed.
  - A missing needle prints the raw text around it, with any radical code points listed.
  - Each run prints the radical counts of the A4 PDF, its page 1, and WebKit's own page 1 before the redraw.
  - `testPDFIsA4SixPages` also makes the 2026-10-19 week as 6 × A4.
  - `VISA_W5_PDF_OUT=<folder>` keeps `sample-ranking-5.6.pdf` and `weekly-2026-10-19.pdf`, each with a per-page `.txt`.
  - The unused `i` is now `_`.
  - The maker is unchanged.
- Not run: Swift is not installed on this box; the Mac mini re-run is pending.

## 2026-10-28 — v0.35.0 / 71 — Weekly report W5: PDF and the 表現 row (draft PR source)

- W4 is on main via #39 (`6823ad3`). Branch `feat/weekly-report-W5` starts from that commit. The scope is design §12 W5 only: the off-screen WKWebView PDF, the files under `stats/exports/weekly/`, the 每週報告 block in 表現, `stats_marker{weekly_report}` and the clear-dialog sentence (§9.2–§9.5, §10, §11; D1, D2, D3 A, D7, D11). ADR 0025 records the choices made where the design left room, including the copy written for gaps.
- Not built:
  - W5b: the D12 B Sunday 21:00 auto-make and the D7 nickname setting. The name is the existing constant `WeeklyReportText.defaultChildName` (Cedric).
  - W6: an in-app 「分享…」 and the rewrite.
- New VisaCore files:
  - Foundation-only: `WeeklyReportExport.swift` and `WeeklyReportRow.swift`.
  - macOS only: `WeeklyReportPDFMaker.swift`, inside `#if os(macOS) && canImport(WebKit) && canImport(PDFKit) && canImport(AppKit)`.
- PDF:
  - One `createPDF` per 794 × 1123 px section. CoreGraphics redraws each page into a 595.28 × 841.89 pt A4 page (scale 0.749679), keeping vectors and text. PDFKit then checks the page count and boxes.
  - Title 「VisaGames 每週學習報告 yyyy-MM-dd」; Author and Creator VisaGames.
  - Page scripts off, a non-persistent data store and an `about:blank`-only navigation policy. The web view is never in a window.
  - 20 s timeout; teardown on every outcome.
- Files: `VisaGames-weekly-YYYY-MM-DD_to_MM-DD.pdf` and `data/VisaGames-weekly-YYYY-MM-DD.json` (the W1 model JSON). Each is replaced atomically by `rename(2)` from a temporary file in the same folder. 「清除表現紀錄」 deletes them with `stats/`; 「清除簽證及重設儲存」 does not.
- Week list and row:
  - This week plus up to 7 earlier weeks with countable play (8 rows at most).
  - The ready line from Sunday 21:00 HKT.
  - 13 row labels, the §9.4 copy verbatim, and the row states as one `Equatable` value.
- Marker: the report path drops its own `stats_marker{weekly_report}` lines, so making a report changes no W1–W4 output.
- App:
  - `WeeklyReportCoordinator.swift` (`@MainActor`) and three recorder-queue jobs: the week list, the build and the writes.
  - The marker helper now takes a payload.
  - `AppModel` entry points `weeklyMake` and `weeklyShowInFinder`, and a cancel on every way out of parent mode: Return, auto-lock, sleep, test visa, 清除表現紀錄 and quit.
  - The 每週報告 block sits above the 表現 review, with `.equatable()`.
  - The clear confirmation gains 「已經分享出去嘅週報唔會被刪除。」 / "Reports you have already shared are not deleted."
- Version 0.34.0 / 70 → 0.35.0 / 71: `ParentSettingsView.versionLabel`, `Resources/Info.plist` (`CFBundleShortVersionString`, `CFBundleVersion`) and the version check in `PerformanceRecordTests`.
- Checks:
  - 12 Linux checks in `WeeklyReportPDFTests.swift`, registered in `VisaCoreChecks` with the PASS banner updated: `testWeeklyFileNamesAndPaths`, `testWeeklyFilesReplaceAtomicallyAndClearWithRecords`, `testWeeklyWeekListOffersThisWeekAndPlayedWeeks`, `testWeeklyReadyLineFromSunday2100`, `testWeeklyPDFMetadataGeometryAndPolicy`, `testWeeklyMarkerPayload`, `testWeeklyMarkerLeavesW1ToW4Unchanged`, `testWeeklyBuildPagesCutoffAndModelJSON`, `testWeeklyRowStates`, `testWeeklyRowLabelsAreDesignCopyAndTraditionalOnly`, `testClearSentenceAndVersionSourceGuards` and `testPDFMakerAndCoordinatorSourceGuards`.
  - `testReviewViewLayoutSafetySourceGuard` is extended to the new block.
  - 4 macOS-only checks in `WeeklyReportPDFMacTests.swift`, run last: `testPDFIsA4SixPages`, `testPDFTextContainsKeyStrings`, `testPDFMakerFailsCleanly` and `testWebKitPageOverflow` (WebKit's per-page measurement of both fixtures and the ten synthetic weeks, printed per page). Without a window-server session they print a loud SKIP and the banner says so.
  - The runner's `main` is now `@MainActor`.
  - `WeeklyReportHTMLTests` gains one accessor, `reportsForPDF()`; the W1–W4 checks and goldens are unchanged.
- `docs/phase-0-kiosk-checklist.md`: a W5 UAT row. One escape path is noted: like the CSV export, 製作 PDF and 喺 Finder 顯示 make Finder the active app.
- Checked on this box, in Python and headless Chrome only (previews kept outside the repo):
  - The fixtures' Python references, with two app-placed `weekly_report` markers added: all four goldens of both fixtures byte-identical. With stray markers left in (no filter), the W1 and W2 output changes.
  - A Python replay of the pure expectations (file names, week list, ready line, A4 fit, label table, language scans) passes.
  - The design's `check_traditional.py` finds no Simplified characters in the new files. In the changed files it reports only the existing 「准許」 copy and the 搵 / 說 variants.
  - Chrome approximation, not WebKit:
    - Print: both goldens print as 6 A4 pages (594.96 × 841.92 pt in Chrome's PDF). `pdftotext` finds the key strings and every page's 「第 n 頁，共 6 頁」 line.
    - Measurement: the macOS check's page-measurement script, run in Chrome over both goldens and the ten synthetic weeks (rebuilt with the Python references), covers 12 reports and 67 pages. It finds nothing clipped, wider than the page, overflowing or outside its chart.
    - Tallest content per report, of the 1066 px content box: 1026.5 px (§5.6 week, page 3; the W4 figure), 1005.8 (W1 fixture, page 5), 882.3 (fold), 846.5 (caps), 857.1 (baseline and in progress), 809.4 (one earlier), 803.2 (two earlier), 794.1 (low data), 789.3 (videos only), 801.0 (all learning) and 327.9 (the one-page week).
    - A first run of the script also flagged glyphs a few px over the tight line boxes of the page-1 title and tile values (overflow visible, nothing hidden). The check now counts height overflow only in boxes that clip or have a fixed height.
- Not run: Swift is not installed on this Linux box. No Swift compile, check pass, PDF or WebKit result is claimed. The Mac mini `sh scripts/test.sh`, the bundle and Carter's UAT (ADR 0025 list) are pending.

## 2026-10-27 — Weekly report W4: report HTML (VisaCore, draft PR source)

- W3 is on main via #38 (`ef766f1`). Branch `feat/weekly-report-W4` starts from that commit. The scope is design §12 W4: `WeeklyReportHTML.render` with charts C1–C4 and M1 as inline SVG and the CSS ported from `mockups/report.css` (§3, §8, §9.2, §9.5, §9.6; D2, D7, D8, D10, D13). ADR 0024 records the choices made where the design left room, including the copy written for gaps.
- New VisaCore files: `WeeklyReportHTML.swift`, `WeeklyReportCharts.swift`, `WeeklyReportLayout.swift`, `WeeklyReportLabels.swift`, `WeeklyReportCSS.swift` and `WeeklyReportPalette.swift`.
  - API: `WeeklyReportHTML.render(_:options:)` takes the W3 `WeeklyReportText`, which carries the W2 analysis and the W1 model, and `WeeklyReportHTMLOptions(generatedAt:sampleWatermark:)`. It never reads the clock. `fingerprint(_:)` gives the §9.6 數據指紋.
  - Output: one HTML string with six fixed 794 × 1123 px page sections (page 1 only for a week without countable play), inline CSS and inline SVG only; no script, URL, web font or image file.
  - Charts C1, M1 (with the > 22-row fold), C2a, C2b, C3 and C4 with direct labels, and every §3 / §8 empty and low-data state.
  - All static copy sits in one table: 177 labels (Chinese and English), weekdays, months and the 8-entry glossary. Every colour sits in `WeeklyReportPalette` (23 tokens).
  - A deterministic height estimate picks denser page-4 and page-6 variants. Lists are capped; no text is truncated.
  - W1–W3 code and goldens are unchanged.
- Fixtures:
  - `weekly-ranking-5.6/expected-report.html` (72,992 bytes, sample watermark on) and `weekly-2026-10-19/expected-report.html` (67,438 bytes, no watermark). Both come from the new `weekly-ranking-5.6/reference_html.py`, an independent Python reading of the W4 rules over each folder's W1–W3 JSON goldens, with `generatedAt` `2026-10-25T13:00:00.000Z`.
  - New `weekly-ranking-5.6/expected-metrics.json` (198,506 bytes): the W1 model of that folder from `reference_model.py`. The reference reads it, and `testHTMLGolden` compares it before the HTML.
  - Both READMEs have a W4 section with the regeneration commands.
- Nine checks in `WeeklyReportHTMLTests.swift`, registered in `VisaCoreChecks` with the PASS banner updated: `testHTMLGolden`, `testPageCountSix`, `testChartFallbacks`, `testNoTextOverflowBudget`, `testHTMLPaletteTokens`, `testHTMLSelfContained`, `testHTMLWellFormed`, `testW3StringsPresent` and `testHTMLTraditionalOnlyAndNoBannedWords`.
  - `testHTMLGolden` compares the W1–W3 JSON goldens first, then the HTML byte for byte. On a mismatch it reports the first differing line and byte offset and writes the Swift output to `$TMPDIR`.
  - The checks read both goldens and ten synthetic weeks: 0, 1 and 2 weeks of history, a partial previous week with zero minutes, a week in progress, a 28-game fold, no countable play, videos only, nothing going well, and the page-5 caps.
- Palette validator (`validate_palette.js "#2a78d6,#eb6834,#1baf7a" --mode light --surface "#ffffff"`):
  - Adjacent pairs: ALL CHECKS PASS (lightness, chroma, CVD worst ΔE 9.2 deutan, normal-vision worst ΔE 27.6). WARN: #1baf7a is 2.82:1 on white, so direct labels are required; every chart value is labelled or in a table.
  - `--pairs all`: ALL CHECKS PASS, with the same WARN.
  - The app does not run the JS; `testHTMLPaletteTokens` pins the hexes.
- Checked on this box, in Python and headless Chrome only:
  - Regenerating both report goldens gave identical bytes. The W1–W3 references still reproduce all six JSON goldens byte for byte.
  - A script compared the Swift label table, stylesheet and palette with the reference's tables: identical.
  - A Python replay of the nine checks' assertions (8,878) over both goldens and the ten synthetic weeks passes.
  - Chrome (local files only; previews kept outside the repo): both goldens print as 6 A4 pages. Across the goldens and synthetic weeks, the tallest page content ends at 1,026.5 of 1,066 px, and no element overflows the page width.
  - The design's `check_traditional.py` finds no Simplified characters in the new sources, checks, reference and goldens. It reports only the allowed 搵 variant (§6.3).
- Not run: Swift is not installed on this Linux box. No Swift compile, check pass or golden match is claimed. Mac mini `sh scripts/test.sh` is pending.
- No family-visible change: the version stays 0.34.0 / 70. No UI, recording, settings or kiosk change. The OS escape-path inventory remains in `docs/phase-0-kiosk-checklist.md`.

## 2026-10-26 — Weekly report W3: report text (VisaCore, draft PR source)

- W2 is on main via #37 (`9f1087b`). Branch `feat/weekly-report-W3` starts from that commit. The scope is design §12 W3: the §6 templates, highlights, wins text and game comments, and the §7 recommendations and questions, in Chinese and English (D6 B templates, D7 Cedric, D8 B video titles). ADR 0023 records the choices made where the design left room, including the copy written for gaps.
- New VisaCore files: `WeeklyTextFormat.swift`, `WeeklyTextTemplates.swift`, `WeeklyTextFacts.swift` and `WeeklyReportText.swift`.
  - Builder: `WeeklyReportTextBuilder.build(events:rollup:window:childName:videoTitles:)` returns `WeeklyReportText`; `canonicalJSON()` uses the W1 `WeeklyJSON` rules. It reads the W1 index and calls the W2 analysis unchanged.
  - Registry: 154 templates, each with an id, typed slots, Chinese and English text and its precondition. One formatter rounds every number half up in integers, and every printed number is recorded per sentence as (path, value).
  - Text: highlights with their fallbacks and trend fragments; every W2 win candidate; each game's long and page-4 comments (1 main + 1 extra, first match wins); the page-4 list lines; the top 3 videos; 「今個星期冇改設定」.
  - Recommendations: family items F1–F8 (at most 3, F8 as a closing line) and app items A1–A12 with A4b (at most 4). Each section claims its games, and a suggestion equal to this week's recorded setting is skipped. Q1 with its note, and Q2 with the child's name.
  - W1 and W2 code and goldens are unchanged.
- Fixtures:
  - `weekly-ranking-5.6/expected-text.json` and `weekly-2026-10-19/expected-text.json`, with synthetic `video-titles.json` in each folder.
  - The goldens come from the new `weekly-ranking-5.6/reference_text.py`, an independent Python reading of the W3 rules on top of the W1 and W2 references.
  - `traditional-check/simplified-only.txt` holds 2,708 OpenCC Simplified-only characters, without 吓 / 晒, from `make_simplified_list.py` (`opencc-python-reimplemented` 0.1.7). Each folder's README has the regeneration commands.
- Eight checks in `WeeklyTextTests.swift`, registered in `VisaCoreChecks` with the PASS banner updated: `testWeeklyTextFormatter`, `testEveryNumberTraceable`, `testNoBannedWords`, `testReportStringsTraditionalOnly`, `testTemplateSelectionDeterministic`, `testSampleSentences67ReproducedExactly`, `testWeeklyTextGoldenFixtures` and `testRecommendationRulesAndClaims`.
- Checked on this box, in Python only:
  - The reference renders all ten design §6.7 sentences, Chinese and English, exactly from the §5.6 fixture records, which are unchanged. The check's literals match the design text character for character.
  - A script compared the Swift registry with the reference's template table: the same 154 ids, texts and slot names.
  - Regenerating both text goldens gave identical bytes. The W1 and W2 references still reproduce `expected-metrics.json` and both `expected-analysis.json` files byte for byte.
  - A Python mirror of the four language and number checks over both goldens found:
    - no untraced or stale number;
    - no banned phrase or word;
    - no character from the OpenCC list or the existing Simplified sets.
  - The design's `check_traditional.py` finds no Simplified characters in the new sources and goldens. It reports only the allowed 搵 variant (§6.3).
  - The synthetic weeks of `testTemplateSelectionDeterministic` and `testRecommendationRulesAndClaims` were mirrored in Python, and the reference gives the asserted ids and places.
- Not run: Swift is not installed on this Linux box. No Swift compile, check pass or golden match is claimed. Mac mini `sh scripts/test.sh` is pending.
- No family-visible change: the version stays 0.34.0 / 70. No UI, recording, settings or kiosk change. The OS escape-path inventory remains in `docs/phase-0-kiosk-checklist.md`.

## 2026-10-25 — Weekly report W2: ranking, week over week and wins (VisaCore, draft PR source)

- W1 is on main via #36 (`992a7b3`). Branch `feat/weekly-report-W2` starts from that commit. The scope is design §12 W2 (§4.10, §5.1–5.6, the §6.5 rules and the page-5 changes; D4 A, D5 A). ADR 0022 records the choices made where the design left room.
- New VisaCore files: `WeeklyRanking.swift`, `WeeklyComparison.swift`, `WeeklyWins.swift` and `WeeklyAnalysis.swift`.
  - Builder: `WeeklyAnalysisBuilder.build(events:rollup:window:)` returns `WeeklyAnalysis`: the W1 model plus games, ranking, comparison, wins and changes. `canonicalJSON()` uses the W1 `WeeklyJSON` rules and English ids.
  - Ranking (§5):
    - who qualifies (n ≥ 5; otherwise `too_few` or `no_method`) and the §5.2 tiers;
    - T = min(5, ceil(E / 2)), with largest remainder on |Q| : |P| in integers and spill-over;
    - the list orders with the catalog tie-break, and 「其他都做得好」 / 「其他仲學緊」;
    - the one-day case on the 數據唔夠 list, the ★★★ rule, 「同一題」 and the memorised flag.
  - Week over week (§4.10):
    - rate words (n ≥ 5 in both weeks, pooled SE: `up` / `down` / `same` / `unsure`) and the counts and minutes rule;
    - the ⚙ marker: settings families and star assignment, the dominant deal signature including `res.guide_level`, and a ★★★ share move of ≥ 30 points;
    - clear changes, which never include a ⚙ row.
  - Wins (§6.5): the 8 rules in priority order, as ids and parameters. At most 3 are shown; all candidates are kept.
  - Changes panel data: versions, settings old → new, net star-assignment changes, `gen` changes, the game mix, and excluded and open rounds.
  - W1 change: one internal entry point, `WeeklyMetricsBuilder.build(ordered:index:window:)`, so W2 reads the same index. W1 output is unchanged.
- Fixtures:
  - New `Tests/VisaCoreTests/Fixtures/weekly-ranking-5.6/`: the design's sample week as 1,132 synthetic records in 15 HKT day files, with no rollup.
    - `make_fixture.py` copies the sample generator and its random draws from `mockups/make_sample.py`. It adds the previous week (the sample's `PREV`), the Wednesday tolerance change, a star assignment, two versions and 11 parent rounds.
    - `reference_analysis.py` is an independent Python reading of the W2 rules on top of the W1 reference; it gives `expected-analysis.json`. The folder has a README.
  - New `weekly-2026-10-19/expected-analysis.json`: the W2 analysis of the W1 records, with a README section. `expected-metrics.json` is unchanged.
- Nine checks in `WeeklyRankingTests.swift`, registered in `VisaCoreChecks` with the PASS banner updated: `testNoGameInBothLists`, `testInsufficientNeverRanked`, `testStillLearningNeedsTwoDays`, `testProportionalSplitAndSpill`, `testMeaningfulChangeTable`, `testSettingsMarker`, `testWinsCatalogue`, `testWorkedExample56ReproducedExactly` and `testWeeklyAnalysisGoldenFixtures`.
- Checked on this box, in Python only:
  - On the new records, the W1 and W2 references give the §5.6 table at 3 decimals:
    - priors 0.598 / 0.737, and every row's n, k, chance, m (lo – hi) and tier;
    - going well 3 + 2 and still learning 3 + 2 with the design's members;
    - the two "other" lists and the 數據唔夠 rows.
  - The wins, clear changes and memorised flags match the sample model.
  - The assertions of the seven rule checks, mirrored in Python against the reference, hold. The mirror uses the same synthetic events, the same score tables and the same 600-week random placement property.
  - Regenerating both fixtures gave identical bytes. The W1 reference still reproduces `expected-metrics.json` byte for byte.
  - The OpenCC scan (`mockups/check_traditional.py`) of the new Swift files found no Simplified characters.
- Not run: Swift is not installed on this Linux box. No Swift compile, check pass or golden match is claimed. Mac mini `sh scripts/test.sh` is pending.
- No family-visible change: the version stays 0.34.0 / 70. No UI, recording, settings or kiosk change. The OS escape-path inventory remains in `docs/phase-0-kiosk-checklist.md`.

## 2026-10-25 — Weekly report W1: weekly index and metrics (VisaCore, draft PR source)

- Branch `feat/weekly-report-W1` from main `e2c3e2a`. Scope is design `visa-games-design/weekly-report/design.md` §12 W1 (§4.1–4.9, §9.6; D1–D13 locked 2026-10-24 HKT). ADR 0021 records the choices made where the design left room.
- New VisaCore files: `WeeklyWindow.swift`, `WeeklyMetrics.swift`, `WeeklyJSON.swift`.
  - Window: `WeeklyWindow` runs Monday 00:00 to Sunday 24:00 in `Asia/Hong_Kong`, on a Gregorian, Monday-first, POSIX calendar, with a `dataUntil` cut-off.
  - Round index: each `game_dealt` joined to its last `round_result` seen by the cut-off. A deal without a result is either open or lost.
  - Reused unchanged: `PerfCodec.ordered`, `PerfFilter` (countable and excluded sessions), `isPracticeOnly` and `PerfMastery`.
  - Metrics: quiz and practice rows; per-round chance (the written `game_dealt.chance`, else the §4.3 rebuild, else the catalog); §4.4 quiz metrics; §4.5 smooth rules and help-heavy.
  - Time (§4.6): game minutes capped at 10 per round; a missing `video_end` falls back to the last `video_progress`.
  - Also: §4.7 sessions and days, §4.8 totals, §4.9 new kinds (raw records plus rollup, reset by `stats_marker{cleared}`), the §7.2 area map, practice families, the previous week, trend weeks, and `WeeklyModel.canonicalJSON()`.
- Golden fixture `Tests/VisaCoreTests/Fixtures/weekly-2026-10-19/`:
  - Synthetic HKT day files for 2026-10-08 to 10-25: 274 records and 1 torn line, plus a rollup with 2 days.
  - `expected-metrics.json` comes from the independent `reference_model.py`; `make_fixture.py` generates the records; the README states the encoding rules.
  - Cases: parent_uat; playtest; a session excluded then re-included after the cut-off; a session that stays excluded; a round crossing midnight HKT; Sunday 23:59:59 vs Monday 00:00; the version change 0.33.1 → 0.34.0; a config change; tapCountTrace with and without `guide_clean`; an unknown event type and unknown kinds; a missing `video_end` after a power cut; a crash mid-round; a round open at the cut-off; a 15-minute walk-away round.
- Six weekly-metrics checks, registered in `VisaCoreChecks` with the PASS banner updated: `testPracticeNeverInFirstTry`, `testPerRoundChance`, `testGameMinutesCap`, `testNewGameUsesRollup`, `testWeeklyGoldenFixtureByteForByte` and `testWeeklyModel35kEventsUnderBudget` (35,100 events, < 300 ms, prints the measured time). `Package.swift` excludes `Fixtures` from the check target.
- Checked on this box:
  - Regenerating the fixture and the expected file gave identical bytes.
  - The reference's quiz estimates match `mockups/weekly_model.py` within 6-decimal rounding.
  - `git diff --check` passed.
- Not run: Swift is not installed on this Linux box (`which swift` finds nothing). `sh scripts/test.sh` needed sandbox approval and was not run. No Swift compile, golden match or timing result is claimed. Mac mini `sh scripts/test.sh` and `sh scripts/bundle.sh` are pending.
- No family-visible change: the version stays 0.34.0 / 70, as for the letter-tap L0/L1 core slices. No UI, recording, settings or kiosk change. Writing `game_dealt.chance` is deferred (ADR 0021). The OS escape-path inventory remains in `docs/phase-0-kiosk-checklist.md`.

## 2026-10-25 — v0.34.0 / 70 merged

- The letter mid-stroke guide and the letter playtest week rotation are on main via #34 (`fb03304`) and #35 (`e2c3e2a`). As reported for this entry: Mac mini test and bundle exited 0, and Carter's UAT was OK at 2026-10-25 12:13 HKT. Neither was re-run on this box.

## 2026-10-25 — v0.34.0 / 70 — Letter mid-stroke guidance (draft PR source)

- Copied the locked letter guidance JSON without edits and generated English-only Swift data for a, b, c, d, e, g, k, o and u. Regenerating `TapCountGuideData.swift` from the numeral spec produced a byte-identical file.
- The shared guide resolves Latin paths, uses the letter board's car/headlight/ring/route sizes, and turns AHEAD signs along the path for letters and numerals 6/10. Find & write live writing now presents beat demos, cues, stall and idle help, and the engine bubble. The existing shared tracing-help and stroke-order settings gate the two systems; letter learned progress consumes the guide's clean record.
- Added focused offline checks for letter guide coverage, cue geometry, e's junction and help timing, and tangent angle. Updated the product version, build, and version assertion to 0.34.0 / 70. `git diff --check` passed. `sh scripts/test.sh` and `sh scripts/bundle.sh` each exited 127 (`swift: not found`) on Linux, so Swift compilation and Mac/TV behavior are unverified.
- The macOS escape-path inventory remains in `docs/phase-0-kiosk-checklist.md`; no kiosk boundary changed.

## 2026-10-25 — v0.33.1 / 69 — Letter playtest week rotation hotfix (draft PR)

- `finishTapLetterRound` now saves a successful parent playtest to the shared letter progress, word decks, and round index before recording playtest completion. Find & write playtests also save the existing writing progress and stroke glance bookkeeping. Playtest still grants no visa and uses its playtest completion flags.
- Added a focused offline check that simulates a live `a` round followed by persisted playtest saves and verifies the next two default-week targets are `b` and `c`. A source guard checks that letter and writing saves precede the playtest completion return. The parent version label, Info.plist, and version assertion are 0.33.1 / build 69.
- `git diff --check`, shell syntax checks, and plist parsing passed. `sh scripts/test.sh` and `sh scripts/bundle.sh` each exited 127 (`swift: not found`) on Linux; no Swift build or Mac mini/TV result is claimed. The existing OS escape-path inventory remains in `docs/phase-0-kiosk-checklist.md`.
- Next: Visa監 Mac mini test+bundle+install 0.33.1; Carter playtest UAT letter rotation a→b→c…

## 2026-10-25 — 0.33.0 / 68 — L3/L2 letter stroke-order parity hotfix (draft PR #33)

- Carter UAT screenshots found that Find & flip lacked the numeral-style smiley pen on the letter plaque and Find & write used SF Symbol-only guidance over the first path. This source hotfix on `feat/letter-tap-L3-tapLetterWrite-ui` adds Latin stroke-order reveal, teal ink and flash before the stamp or writing transition, and a timeline-driven car demo or silent pen glance on the writing board.
- The reveal uses the existing parent tap-count stroke-order setting and 2.4-second fallback. The writing demo retains the English mnemonic and first-touch dismissal. Plaque tap replay remains a prompt replay, not a pen replay. ADR 0019 records the parity mapping.
- Focused VisaCoreChecks cover Latin a–e timeline duration, reveal transition timing, dosage, and the existing find-to-write phase. `git diff --check` passed. `sh scripts/test.sh` and `sh scripts/bundle.sh` each exited 127 (`swift: not found`) on Linux. Mac mini, TV, Wacom, and household UAT remain pending; PR #33 is unmerged.

## 2026-10-25 — v0.33.0 / 68 — L3 Find & write source (draft review)

- Mac mini `VisaCoreChecks` failed on stale catalog/kind count assertions (24→25); the test-only hotfix was pushed to draft PR #33. Mac mini retest, install, and UAT remain pending.
- Branch `feat/letter-tap-L3-tapLetterWrite-ui` is based on main `e936b57`. It adds a separate default-off, playtest-gated ★★ Find & write card. The child finds and flips both target cards, then traces the same lowercase letter on a four-line board before the existing stamp and visa handoff.
- Writing reuses the monotonic shape-trace model and LWT letter paths. Pen events do not call `WrongAnswerPolicy` or deduct visa minutes. English writing prompts, a–e mnemonics, a writing-progress store, and the parent Hong Kong Traditional Chinese / English title, help, and suggested ★★ badge are included. The parent ball-stick toggle is not wired in this slice.
- `Resources/Info.plist` and the parent version label are 0.33.0 / build 68; the version test asserts both fields. ADR 0019 records the boundary. The existing macOS escape-path inventory remains in `docs/phase-0-kiosk-checklist.md`.
- `git diff --check` passed. `sh scripts/test.sh` and `sh scripts/bundle.sh` each exited 127 (`swift: not found`) on this Linux workspace; no Swift compile or test pass is claimed.
- Mac mini Swift build and tests, Wacom input, TV display, household UAT, and N1–N9 verification have not been run for this slice.

## 2026-10-24 — StrokeGlyph integration compile fix (draft PR #32)

- On `integration/letter-tap-L2-stroke-order`, removed the duplicate `StrokeScript`, `StrokeGlyph`, and digit adapter from `LatinGlyphs.swift`. `StrokeOrder.swift` owns the canonical type and unchanged digit factory; its initializer now provides default LWT order and empty alternates. The Latin factory remains in a `StrokeGlyph` extension with the same authored paths and alternates. Equality now compares all stored glyph metadata.
- Added one Latin glyph equality check and registered it in `VisaCoreChecks` (5 Latin checks). The four existing Latin checks and seven stroke-order checks are unchanged. No test asserted the removed L0 digit adapter's turns; the stroke-order digit factory remains the source of digit turns.
- Audited top-level declarations in all `Sources/` and `Tests/` Swift files; no duplicate source type or function declaration remains. The only repeated test helper name is file-private in separate files, and the shared test assertions have distinct overload signatures.
- `git diff --check` passed. `sh scripts/test.sh` and `swift build -c release --product VisaGames` each exited 127 because `swift` is unavailable on this Linux workspace. Mac mini compile and test verification remain pending. No version or product behavior changed.

## 2026-10-24 — v0.32.0 / 67 — Letter-tap L0–L2 and stroke-order integration (draft UAT)

- Carter approved the integration at 13:13 HKT. Branch `integration/letter-tap-L2-stroke-order` combines letter-tap L0–L2 (`b19be1d`, draft PRs #29–#31) with stroke-order v0.31.0 (`7aef40e`, draft PR #28). It is a source integration for one UAT build; Mac mini build, tests, and Carter UAT are pending.
- Resolved the five merge conflicts by retaining both branch histories, all letter and stroke-order runner calls, the multi-target performance assertions, and the parent stroke-order settings beside the L2 game card. The merged app version and matching assertions are 0.32.0 / build 67. No product behavior was changed beyond combining the two branches.
- `git diff --check`, shell syntax checks, and plist parsing passed on this Linux workspace. `sh scripts/test.sh` and `sh scripts/bundle.sh` both exited 127 (`swift: not found`); no Swift compile or test pass is claimed here. The existing macOS escape-path inventory remains in `docs/phase-0-kiosk-checklist.md`; target-device verification remains pending.

## 2026-10-24 — Find & flip release compile routing fix (draft PR #31)

- Added `tapLetterAll` to the canvas-only cases in the legacy entry-gate switch so the `ActivityKind?` switch is exhaustive. The active child and parent playtest paths still use `CanvasActivityHost`.
- Audited the `ActivityKind` switches in `Sources/VisaGames` and the L2 `VisaGames` source diff from `1acfe45`. No other missing case or obvious source signature mismatch was found. No product behavior, tests, or version changed.
- `git diff --check` and shell syntax checks passed. `sh scripts/test.sh`, `swift build -c release --product VisaGames`, and `sh scripts/bundle.sh` each exited 127 because `swift` is not installed on this Linux workspace. Mac mini release build verification remains pending.

## 2026-10-24 — Find & flip multi-target catalog check (draft PR #31)

- Excluded `tapLetterAll` from the single-correct-choice confusion-tag assertion, matching the existing tap-count family exclusion. Added an explicit check that its catalog has no single correct choice. No VisaCore product code or version changed.
- Audited the VisaCore activity-kind loops and tap-count/multi-step branches. The letter card is already registered as generated and default-off, its fixed catalog has ten card slots and a 1/45 chance, and its parent hint is bilingual while its child board copy is English-only. No further change was needed.
- `git diff --check` and `sh -n scripts/test.sh scripts/bundle.sh` passed. `sh scripts/test.sh` and `sh scripts/bundle.sh` exited 127 (`swift: not found`) on this Linux workspace. Mac mini verification remains pending.

## 2026-10-24 — L2 parent copy hotfix (draft PR #31)

- Made the `tapLetterAll` catalog hint and suggested-star badge bilingual in Hong Kong Traditional Chinese and English. The existing catalog hint test was not changed; child-facing English copy, behavior, and v0.32.0 / 67 are unchanged.
- Reviewed the L2 diff for parent-facing copy. The card title, short label, and help are already displayed with their English counterparts; the version footer uses the locked product name. Child board copy remains English as specified by Appendix A.
- `git diff --check` passed. `sh scripts/test.sh` stopped with exit 127 (`swift: not found`) on this Linux workspace, so Mac mini verification remains pending.

## 2026-10-24 — v0.32.0 / 67 — Letter-tap L2 Find & flip source (draft review)

- Branch `feat/letter-tap-L2-tapLetterAll-ui` is stacked on L1 `1acfe45` (draft PR #30). L2 draft PR #31 is open against main and unmerged; PRs #29 and #30 remain open. Visa監 reported Mac mini L1 `VisaCoreChecks` PASS at `1acfe45`; this is L1 evidence only. The installed `/Applications` app was not changed by this slice.
- Version changed from 0.31.0 / 66 to 0.32.0 / 67 so the L2 build has a distinct identity from the separately installed stroke-order PR #28 build. No L2 behavior changed.
- On this Linux workshop, `sh scripts/test.sh` and `sh scripts/bundle.sh` both stopped with exit 127 (`swift: not found`). No new Mac mini build or test result is claimed.
- Added the default-off, playtest-gated `tapLetterAll` ★ parent card with the locked Hong Kong Traditional Chinese and English titles/help. The child board uses the L1 ten-card/two-target deal, house glyphs, an English-only prompt, word flips and a–e pictograms, a two-slot tray, per-card wrong marks, an in-tray Think Pause, a two-miss assisted ring, a stroke-colour completion cue, and the existing stamp/visa handoff. No ★★ writing board or parent letter settings were added.
- Child round completion and zero-fuel exit update letter progress, word decks, and a persisted completed-round index best effort. Parent playtest does not advance these stores or grant visa time. Missing art uses a safe placeholder; no English voice leaves the screen bubble visible and does not use a Chinese voice.
- The existing performance recorder receives generated deal fields, judged card attempts, and round result fields including first try, misses, assistance, duration, words, scan order, and letter box before/after. It cannot emit the exact retap/double-tap tags without treating an unscored touch as another judged answer; those tags are deferred. Its generic `fast` field is used instead of a separate `fast_tap` field.
- Added two focused `VisaCoreChecks` methods for per-card tap state, copy, registration and round-index persistence; updated catalog counts and the PASS banner. ADR 0018 records the English letter card and residual OS boundary. `sh scripts/test.sh` and `sh scripts/bundle.sh` both stopped with exit 127 (`swift: not found`) on this Linux workshop. No L2 Mac mini, Wacom, TV, or N1–N9 result is claimed.
- Next: Visa監 Mac mini sh scripts/test.sh + install/UAT of L2 tip; then L3 tapLetterWrite after Carter OK.

## 2026-10-24 — Letter-tap L1 review fallback hotfix (draft PR #30)

- The Mac mini L1 first run of `sh scripts/test.sh` failed (exit 133) at `Tests/VisaCoreTests/LetterDealTests.swift:69`: expected review, got week.
- This commit fixes the review slot fallback when the only due old letter equals `lastTarget`. A different due old letter remains preferred. The tests cover both cases. No scheduler policy, board, word bank, UI, or version change was made beyond this fallback.
- On this Linux workshop, `sh scripts/test.sh` stopped with exit 127 (`swift: not found`). Mac mini retest of this fix remains pending.

## 2026-10-24 — Letter-tap L1 pure deal core (review branch)

- Branch `feat/letter-tap-L1-scheduler-board-bank` starts from the L0 tip `58fc854`. It adds path presets, resilient settings/progress/deck stores, scheduled week/retry/review targets, guarded 2×5 boards, curated word deals, and a pure deal composer. No child or parent UI, activity registration, or timer/reward policy was added. The app version remains v0.30.0 because this core slice is not family-visible.
- `Resources/LetterTap/starter-bank.json` is copied from the design repository. Its 26 entries contain 10 full letters and 16 anchor-only entries. Static JSON checks found 101 words and unique word, image, and voice IDs; full entries have at least two core words. Anchor-only entries cannot make a two-word deal and the generator returns no deal for them.
- Four offline VisaCoreChecks methods were added for settings/progress, 1,000-seed scheduler and board properties, word decks, and JSON content. `sh scripts/test.sh` stopped at `swift: not found` on this Linux workshop. No L1 Swift build, Mac mini, Wacom, or TV test result is claimed.
- Next: L2 tapLetterAll ★ UI (cards, flip, Think Pause tray, all-found; a–e word art; IPA speech).

## 2026-10-23 — Letter-tap L0 Latin glyph catalog (review branch)

- Branch `feat/letter-tap-L0-latin-glyphs` starts from `origin/main` `5a4e4cb`. Catalog commit `abab709` is on draft PR #29, open against main and unmerged. Main did not yet contain the stroke-order D11 types, so this branch includes only the generic glyph adapter needed for the catalog. The stroke-order player remains on its separate unmerged branch.
- `LatinGlyphs` contains LWT centre-line paths for a, b, c, d, e, g, k, o, and u, with path data from letter-tap design section 8.2. The `latin:a` path matches stroke-order mockup `03-letter-a.svg` path `la`. Explicitly authored ball-stick paths for a, b, and d are stored as alternates. No UI or activity kind was added.
- Four focused VisaCoreChecks methods cover stroke counts, starts, turns, house bounds, alternates, the a fixture, and tracing at the existing narrow, standard, and wide tolerances.
- Static comparison confirmed all ten default path strings and the four explicit alternate path strings against design section 8.2; `latin:a` matches stroke-order mockup path `la`. `git show --check` was clean. `sh scripts/test.sh` stopped with `swift: not found` on this Linux workshop. No local Swift build or Mac mini result is claimed. The app version stays at v0.30.0 because this catalog has no family-visible surface.
- Next: L1 `LetterScheduler`, `LetterBoardBuilder`, and `LetterWordBank` with pure tests.
## 2026-10-19 — v0.31.0 / 66 — 筆順動畫: stroke-order animation for 1–10 (Cantonese and English)

- Carter approved every Opus default in `visa-games-design/stroke-order` (design.md D1–D15, mockups 01–04). Built for digits only (S0–S2); letters and Chinese characters are still design-only. See ADR 0018.
- ★ 點一點: when the numeral lights up, a silent smiley pen writes it once on the plate (提; 一閃 once 識咗; 教 if the parent picks it). Tapping the plate while it writes finishes it at once; tapping afterwards replays it (at most 2 times). The round waits for the pen plus 0.8 s, never less than 2.4 s. Never a miss.
- ★★ 數完畫 / ★★★: the v0.30 demo car still plays while a numeral is being learned. Once it is 識咗 at 標準, a silent pen glance replaces it, 3 times, then nothing. One refresh glance comes after 7+ days without that numeral. The car and the pen never play together. The first touch ends the glance, paints nothing and is not a miss. A glance is not help. A stall refills the 3 glances. Playtests never use them up.
- Parent: 數字設定 → 筆順動畫 教 / 提 / 熄 (digits default to 提; copy from design D4). v0.30 settings load as 提.
- Reduce Motion: no gliding; each chunk fades in over 0.2 s. The ink on the trace board fades over 1.5 s.
- Code: `VisaCore/StrokeOrder.swift` (glyph model, D7 timeline, progress store, ★ reveal) and `VisaGames/StrokeOrderDrawing.swift`. The pen and start-dot art come from mockup 01 via `docs/art-tap-count-source.svg` → `TapCountArt`.
- Logs: `stroke_reveal`, `stroke_replays`, `stroke_skips`, `stroke_glance`; `guide_demo` = `glance` / `glance_skipped`.
- Tests: new `StrokeOrderTests` (7 checks).

## 2026-10-19 — v0.30.0 / 65 — 描數字提示: tracing guidance for 1–10 (Cantonese and English)

- Carter approved the guidance Opus recommended (`visa-games-design/number-quantity/guidance`, mockups 01–03, options.md). It covers numerals 1–10 in ★★ 數完畫 and ★★★ 揀啱數, on the Cantonese and the English cards alike, through the shared `TapCountLines` and guidance code.
- **標準 (default)**:
  - (a) a demo ghost car drives the numeral once before the child's turn, with the rhyme, one line per beat;
  - (b′) headlights light only the next 3 lane dots ahead of the car;
  - (f) the rhyme;
  - (g) a just-in-time sign and line just before each crossing or turn, shown again with a ring and a short ghost run after a 2 s stall.
- Two-stroke numerals (4, 5, 10): the strokes not reached yet are faded (no dots, no markers); when a stroke finishes, the car hops along a dotted arc to the next one, which lights up, and its ② badge pulses.
- Parent levels in 數字設定 → 描數字提示: 多啲 / 標準 / 少啲 (copy and contents from the Opus spec).
- 識咗 = 2 clean traces of a numeral in a row (no help of any kind). At 標準 a learned numeral skips the demo and keeps only the spec's learned features. Any help puts it back to learning. Playtests never change it. Stored best effort in UserDefaults `VisaGames.tapCountGuideProgress.v1`; a failed save never reaches the child.
- Never blocks the child:
  - the demo never locks input: the first touch ends it at once (the real car wiggles; that touch paints nothing, per mockup 01), and the next stroke paints;
  - tracing is never wrong; help never costs fuel or a miss;
  - the 20 s idle re-demo plays at most twice a round;
  - speech uses the existing voices; with no voice nothing is said and nothing waits.
- Reduce Motion: no gliding, hops or pulses. The demo car jumps beat to beat, the route shows whole and steady, and the animation timer is off.
- Data: `docs/tap-count-guidance-spec.json` (Opus 5.5) → `scripts/guidance_spec_to_swift.py` → `TapCountGuideData.swift`. The engine (`TapCountGuidance.swift`) resolves the spec's glyph points onto the same numeral paths the trace board uses. Art defs (ghost car, chevron, ahead / stop signs, eye, pop) come from the spec's art sheet into `TapCountArt`.
- Logs: trace results gain `guide_level`, `guide_learned_before`, `guide_demo`, `guide_redemos`, `guide_stalls`, `guide_ghost_to_end`, `guide_helps` and `guide_clean`.
- ADR 0011 / 0010 / 0003 are unchanged: no presentation, window, level, frame or menu changes; no `assumeIsolated`, `unowned` or KVO hops; no sign-in. The kiosk checklist has a new row.
- Final Opus 5.5 deliverables (resumed session, 2026-10-19 00:31 HKT): `options.md`, `build/guidance-spec.json` (copied to `docs/tap-count-guidance-spec.json`, regenerated) and `build/guide-art.svg`. The art matches the defs already in `docs/art-tap-count-source.svg`; the new `hop-head` arrowhead is used for the hop arc, and the stop sign carries no baked word (the app writes 停 / STOP).
- 10's sign sits at the very start of the 0 ("Round to the left!"), so a cue may now be at distance 0 of a stroke (shown as that stroke begins).
- English card layout: long bubble lines wrap onto two lines at the middle space instead of shrinking, ": " splits like ", ", and the header prompt shrinks to fit before the card pill ("Your turn! Follow the arrows and draw 8!" ran under it).
- Tests: `sh scripts/test.sh` on the Mac mini → PASS (… 25 tap-count + 8 tap-count-guide + 12 parent-youtube). Offline harness: guide renders (zh + en) and the live NSEvent probe (40 checks, 0 failures).


## 2026-10-18 — v0.29.0 / 64 — Tap & Count in English (three English twins)

- Carter asked for fully English versions of the three 一架一架數 games.
- Three new cards: `tapCountAllEnglish`, `tapCountTraceEnglish` and `tapCountPickEnglish`. Each is an independent card with its own stars and its own 試玩. All three are off by default, and their stars stay locked until that card has been playtested.
- Parent cards are bilingual: 一架一架數（英文）· 點一點 / Tap & Count in English · Tap each one (and 數完畫 / Count & draw, 揀啱數 / Just right). They reuse the 一架一架數 icons and share the 數字設定 panel.
- One game in two languages, not a fork:
  - `ActivityKind.tapCountBase` maps each English card to its Cantonese card. Generation, judging, level, layout, tap targets, penalty, demo, trace, mastery and practice-only rules all use the base card.
  - The same seed deals the same round in both languages.
  - `TapCountLines(language)` is the only source of words for `TapCountBoardView` and the model's tap-count speech. Cantonese returns `TapCountCopy` unchanged. English returns `TapCountEnglishCopy`.
  - Any later guidance change to the game is therefore shared by both languages.
- Everything the child sees or hears on an English card is English:
  - prompts, per-tap counting, totals ("Four trams!"), the ★★★ recount (digits on screen, words in the voice), "We need eight!", tray, chips, legends, buttons (Clear / OK · Done);
  - the Think Pause card, the visa ticket ("min" / "Visa"), the ding / beep marks, trace hints and the hint line.
  - Copy by Claude Code Opus 5.5 (`visa-games-design/number-quantity/english/english-copy.md`).
- Voice: `SpokenPrompt.language = .english` is spoken by the en-GB system voice only. A recorded clip `Voice/en.tapCount.<key>.m4a` wins when bundled. With no English voice nothing is said; nothing crashes or waits, and the screen line still shows.
- Not changed: the shared stamp / watch / out-of-fuel screens after or around a round still use the app's usual bilingual flow.
- Tests:
  - `testEnglishCardsAreDefaultOffIndependentAndNeedAPlaytest`;
  - `testEnglishChildFacingWordsHaveNoChineseAtAll` (every line for 1–10 × every scene; no CJK ideographs or full-width punctuation; English-only `en.` prompts);
  - `testEnglishCardsPlayExactlyTheSameGame` (1,200 deals: same rounds, tap targets, outcomes, misses, chance, trace roads and trace results);
  - `testEnglishVersionsShareTheCodeNotAFork` (source guards: no `TapCountCopy` or Chinese literals in the view, tap-count speech only via `tapCountLines`, base-keyed rules, no forked view).

## 2026-10-18 — v0.28.2 / 63 — 喎 spoken low (UAT)

- UAT (Carter, v0.28.1): in 「要八架喎！」, Sinji said 喎 like 蛙 / 窩 (wo1, high) instead of the intended low particle (like 禍).
- Measured on the Mac mini: the lines were rendered through AVSpeechSynthesizer with Sinji (the app's speech path) and the final syllable's pitch was measured with Praat.
  - 「要八架喎！」: 240 Hz, the same as the 窩 control at 242 Hz.
  - 「要八架禍！」: 179 Hz, about 5 semitones lower.
  - The other lines show the same pattern: 未揀車喎 258 vs 188 Hz, 多咗喎 240 vs 186 Hz, 仲未夠喎 245 vs 179 Hz.
- Fix: `CantoneseSpeech.spoken` swaps 喎 → 禍 in the string sent to the system voice only. The screen copy, the keys and the recorded clips keep 喎.
- Test: `testSpokenParticleReadsLowAndScreenKeepsWo`.

## 2026-10-18 — v0.28.1 / 62 — 一架一架數 tap targets fixed (UAT)

- UAT (Carter, v0.28.0): in the 10-vehicle round (two rows of five), tapping a row-1 vehicle did nothing, tapping row 2 lit row 1, and tapping below row 2 lit row 2.
- Cause: the tap and pen overlays were placed at stage y = 118 (the workspace top), but their gesture locations, which start at 0 at that edge, were read as stage coordinates. Every target therefore sat 118u lower than its vehicle: about one ten-frame row (132u). In the one-row layouts only the lower part of each vehicle worked. The pen had the same offset.
- Fix:
  - one tap target per vehicle, laid on `TapCountVehicleLayout.hitRect` (the bay plus 6u, in stage units) with its own handler that passes the bay; the model no longer converts a point;
  - the drawing takes its scale from the same `TapCountVehicleLayout`;
  - pen points now add the workspace top.
- Test: `testHitTargetsMatchTheDrawnVehiclesForEveryCount` covers every star × scene × count the generator deals (★/★★ 1–10, ★★★ 3–10). For each case it checks that each drawn vehicle's centre and body points hit its own target and no other, that targets don't overlap, and that a point 118u below a vehicle is not that vehicle. The source guards forbid point hit tests in the view.
- Offline render check: the real tap views were tinted (debug-only environment flag) over the drawing for every scene at 4/7/10 vehicles.
- Live input probe (offline harness, outside the repo): real mouse events were sent to an offscreen NSHostingView, with stage → window mapping computed independently from `DesignTokens.stageLayout`.
  - Vehicle taps: 140 layouts and 2,430 clicks on the drawn vehicles, all landing on the right bay. Empty bays and open workspace take no taps.
  - Buttons: the OK, 擦晒 and replay buttons fire inside their frames and not outside them. The parent corner takes no input.
  - Tracing: numerals 1–10 in ★★ and ★★★ complete when the pen follows the drawn path, and the paint car stays under the pointer. The same drags shifted 118u never complete.
  - Arrows: a pen-down on the red stop arrow is flagged.
- Shape-trace, guided line-match and line-match were audited. Their input overlays are full-stage (origin 0,0) with no offset, so they never had this bug.

## 2026-10-18 — v0.28.0 / 61 — 一架一架數 / Tap & Count (number and quantity 1–10)

Branch `feat/number-quantity-v028` from main `b91eb83`. ADR 0017. Carter approved the design defaults (Q1 one numeral, Q2 judge at OK, Q4 LWT strokes with 9 in one stroke, Q6 Sinji + English, the rest bold defaults).

- **VisaCore:**
  - Kinds `tapCountAll` ★ 點一點, `tapCountTrace` ★★ 數完畫, `tapCountPick` ★★★ 揀啱數: default off, playtest-gated, own parent cards.
  - `TapCountGenerator` (pure; T 1–10, half weight for 1–2, last 3 avoided; ★★★ N > T except T = 10), `TapCountBoard` (count / pick / OK / 擦晒 / demo / trace stages, monotonic), `TapCountSettings` + store, copy, perf facts (Give-N tags).
  - `NumeralGlyphs` 0–10 centre lines; the trace engine gains cubic segments, corners and cusp windows.
  - `TapCountArt` generated from the mockup defs and the Opus scene kit.
- **App:**
  - `TapCountBoardView` per mockups 01–08: row / ten-frame / yard, badges, count bubbles, reveal (underbrace, glow, sparkles, 叮 / 嘟 marks), parking strip + numeral trace board, tray (progress dots, step chips, legends, stamp box), 擦晒 and OK, tray Think Pause (06).
  - AppModel wiring for the child round and 試玩; ★★★ wrong answers use the existing penalty; idle nudge / reprompt; 數字設定 in parent controls; mockup 09 card icons.
  - `speakQueued` (rapid counts, optional `Resources/Voice/*.m4a` clips, silent without a voice).
- **Kiosk:** no window, presentation or menu changes (ADR 0011). New checklist row 「一架一架數 tap & count」.
- Version: Info.plist **0.28.0 / 61**, parent footer **Visa Games v0.28.0**.

## 2026-10-17 — v0.27.1 / 60 — Finder aligned with the design (D1–D17, mockups 01, 06–10)

Same branch and PR (#26). Carter approved every bold default in the design notes.

- **VisaCore:** `ParentFinderState` (confirm over the finder, stay after adding, 3 s toast, 復原, flash on close), `ParentEmbedCheck` (oEmbed 401 / 403 / 404 → can't add), `ParentFinderZoom` (125%, A− / A+, remembered), 「✓ 已加」 marks + CSS that hides YouTube's search bar, Shorts shelves and comments, Chinese bot-check text, `ApprovedVideo.addedAt`, `VideoAllowlist.cardNumber`.
- **App:**
  - Top bar with 返回, the auto-lock countdown, version and 離開程式; toolbar with 首頁, zoom and 「完成，返去清單」; ⌘F / ⌘L / ⌘[ / ⌘] / ⌘R / ⌘↩ / Esc.
  - Start page 「今日想搵咩片？」, bot-check banner per mockup 06, add bar per mockup 01 / 07 / 09, confirm card over the darkened finder (08).
  - The finder has its own website data store; 進階 →「清除搵片器資料」. The child player's store is unchanged.
  - New-window links are refused. Autoplay is off (`.all`).
  - Parent list: 「喺 YouTube 搵片」 with 「新 NEW」; scroll to and flash the new card; embed gating on the paste field too.
- Version: Info.plist **0.27.1 / 60**, parent footer **Visa Games v0.27.1**.
- Tests: +4 parent-youtube checks (12 in total). `sh scripts/test.sh` passes on the Mac mini.

## 2026-10-17 — v0.27.0 / 59 — Parent in-app YouTube finder (option A)

Branch `feat/parent-youtube-v027` from main `557f115`. ADR 0016. Carter chose A, with E (favourite channels and RSS) as phase 2.

- **VisaCore:** `ParentYouTubeBrowser` covers URL → page / video id, the add-bar state, the main-frame navigation policy, search destinations, recent searches, page length (ISO 8601) and the read-only probe script. `ParentEditingShortcut` handles the ⌘ keys.
- **App:**
  - `ParentYouTubeBrowserView` is a full page inside the parent view. It has the start page, a toolbar, the bottom add bar (＋ 加入呢條片 / ✓ 已經加咗 / 揀一條片先) and a bot-check banner.
  - The yellow 「喺 YouTube 搜片」 button sits next to the paste field.
  - Add hands the URL to the existing preview card, which gains 試播 (child scoped player) and 片長.
  - ⌘V / ⌘C / ⌘X / ⌘A / ⌘Z now work in parent mode without an Edit menu.
- **Kiosk:** no window, presentation or menu changes (ADR 0011). New checklist row 「家長 YouTube 搜片」.
- Version: Info.plist **0.27.0 / 59**, parent footer **Visa Games v0.27.0**.
- Tests: +8 parent-youtube checks. `sh scripts/test.sh` passes on the Mac mini.


## 2026-10-17 — v0.26.0 / 58 — 畫線畫形 phase 2 (`traceShapesArrows` ★★, `traceShapesFree` ★★★)

Branch `feat/shape-trace-v026` from main `27a975f`. ADR 0015.

- **VisaCore:**
  - Two new kinds, both playable, default-off and playtest-gated.
  - The generator picks a featured group from the mix. A third of rounds are 砌車仔; the rest go to snow town (clock + head as circles), castle hall (3 窗) or castle keep (3 ▲). 99 items per card.
  - New shape kinds: ▲ `triangle`, ◁ `pennant`, ▽ `cone` (★★ / ★★★ only).
  - The engine gains ★★★ ink, `ink_outside_ratio`, and 擦晒 (current shape only: 3 s cooldown, nudge on the 4th press, hidden on the 6th). The monotonic rule covers erases.
  - Art: castle keep, garage, eraser button and corner dots ported from mockups 05 / 06 (26 artworks).
- **App:**
  - ★★ faint outlines, the paint car and shape badges; ★★★ crayon ink, corner dots, a waiting dot and a victory lap.
  - Tray: 「今日砌」 / 「照住畫」 cards and the 擦晒 button. Garage pole, scoop and headlight.
  - Voice: 「砌好喇！嘟嘟，出發！」 and the 擦晒 nudge.
- Version: Info.plist **0.26.0 / 58**, parent footer **Visa Games v0.26.0**.
- Tests: +4 shape-trace checks (20 in total), and the count / default-off / generated-kinds tests are updated. `sh scripts/test.sh` passes on the Mac mini.

## 2026-10-17 — v0.25.0 / 57 — 畫線畫形 phase 1 (`traceLines`, `traceShapesDotted`)

Branch `feat/shape-trace-v025` from main `fce3508`. ADR 0014. Carter approved D1–D13 (all Opus defaults).

- **VisaCore:**
  - `ShapeTraceEngine`: `TracePath` and the `ShapeTraceBoard` reducer. The vehicle only moves forwards; it waits at corners and whenever the pen is off the path. No misses.
  - `ShapeTraceCatalog`: shapes, layout, settings and the store (`VisaGames.shapeTraceSettings.v1`); `ParentPlaytestLog` (`VisaGames.playtestedKinds.v1`); the generator (54 items per card); `ShapeTraceCopy`.
  - `ShapeTraceArt.swift` is generated from `docs/art-shape-trace-source.svg` by `scripts/svg_to_shapetraceart.py`: 21 artworks ported from the Opus mockups.
  - `ActivityKind` gains `traceLines` and `traceShapesDotted`. Both are playable and default-off. 描線 is removed from the unbuilt list.
- **App:**
  - `ShapeTraceBoardView`: lanes, start / end markers, the vehicle that follows the pen, a hint ring, a ghost demo, the 「停！」 sign and the link card.
  - `ParentShapeTraceSettingsView` (畫形狀設定).
  - The parent card shows 已試玩 / 未試玩. Its stars stay grey until one playtest, and a tap explains 「試玩一次先開」.
- **Stats:** `game_dealt` and `round_result` gain the shape-trace fields. Rounds are guided practice only (no visa penalty, no mastery evidence).
- **Kiosk:** new checklist row 「畫線畫形 pen trace」.
- Version: Info.plist **0.25.0 / 57**, parent footer **Visa Games v0.25.0**.
- Tests: +16 shape-trace checks, and the existing count / default-off tests are updated. `sh scripts/test.sh` passes on the Mac mini.

## 2026-10-14 — v0.23.0 / 54 — 連一連 / Line Match (`lineMatch`, slice S5)

Branch `feat/line-match-v023` on v0.22.4 / 53. ADR 0012. Design §1.6, §1.7, §6, §8.4–8.6; D1 A, D2 A+, D3 D, D7 B, D12 A+.

- **VisaCore:**
  - `LineMatchCatalog`: body 6, animals 6, zodiac 12, count objects chick / minifire / apple, confusion groups B1–B2 / A1–A6 / N1, count layouts (dice, ten frame).
  - `LineMatchGenerator`: weighted category draw (35 / 30 / 20 / 15, ★ no zodiac); pairs ★2 / ★★3 / ★★★4; number rules per tier, 6 + 9 never together; right column never straight across; enumerated candidate sets, bounded rerolls.
  - `LineMatchBoard`: lines, 完成 judging, eraser 3 s cooldown / 4th nudge / 6th hide, locked green kept, reject rings, stats fields.
  - `LineMatchLayout` (★ wide, ★★ / ★★★ side) and `LineMatchSettings` + store (`VisaGames.lineMatchSettings.v1`).
  - `LineMatchArt.swift` generated by `scripts/svg_to_canvasart.py` from the Opus icons (24 icons + mini truck). `CanvasArt` gains `clip` and `dashPhase`.
- **D7:** `ActivityCatalog.defaultOffKinds = [.lineMatch]`; `MissionGameAssignment.defaults` / `normalized()` leave it off every star (v0.22 stores too); an empty pool falls back to the default-on kinds. 試玩 cycles ★ → ★★★.
- **App:**
  - `LineMatchBoardView`: one `DragGesture(minimumDistance: 0)`; the live line and the truck are view state, and the model hears begin / end / cancel only. Grey 完成 answers 「仲有未連嘅」.
  - A judged 完成 → one `handleEvaluation` / `playtestHandle`: halve + 10 s pause, hint after 2 misses.
  - The Think Pause cancels a live drag.
  - `ParentLineMatchSettingsView` under 家長 → 遊戲: 窄 / 標準 / 闊 and per-category weight steppers (0–100, step 5, 還原預設, last category cannot be 0).
- **Stats:**
  - `game_dealt`: `gen variants_v1`, `level`, `category`, `pairs`, `items`, `object`, `tolerance`, `category_mix`.
  - One `answer_attempt` per judged 完成 (`choice submit`, tags from the wrong lines, `repeat_wrong` by line).
  - `round_result` gains eraser / submit / stroke counts.
  - `config_change` for settings.
  - Old data decodes unchanged.
- **Review fix (this pass):** `repeat_wrong` was true on every 2nd wrong 完成 (constant `submit` choice id). It is now true only when a line judged wrong before is wrong again; the submit record overrides the tracker field.
- **Deviations from design (ADR 0012):**
  - Weight steppers, not re-normalising sliders.
  - ★★ word boards use the 05e side layout (cards ≥ 120u) instead of 05b–05d / 05f (104u cards).
  - 完成 160 × 160 top-right at ★★ / ★★★ and bottom bar ending x 1080 at ★ (never the parent corner).
  - Word picture cards 140 × 120 at ★★ / ★★★.
  - Motor slips logged in `round_result` only (no `motor_only` attempts).
  - No numbers counting-hint animation and no 完成 shake.
  - Tolerance per game only; Review does not split by tolerance / category yet.
  - No shared `PenStrokeCapture`.
- **Kiosk:** checklist row 「連一連 pen drag」 + Wacom ExpressKeys / edge-drag escape notes (§8.5). No text input, no context menu, no new window. Constant kiosk presentation untouched.
- Version: Info.plist **0.23.0 / 54**, parent footer **Visa Games v0.23.0**.
- Tests: +17 line-match (determinism, 1,000 seeds × 3 tiers well-formed, weights ±2 % over 10,000 seeds, number rules, confusion groups, Traditional / ASCII copy, count-card placement, layout gaps and parent corner, tolerance, art coverage, drag / submit / eraser / rings state machine, deal facts + tags + `repeat_wrong`, default-off + settings store, source guards) → PASS banner adds **17 line-match**.
- Mac mini: release build reported OK at `ce7d788`. Not run: `sh scripts/test.sh`, `sh scripts/bundle.sh` after the review fix, TV playtest. Linux box has no Swift toolchain. No push.

## 2026-10-14 — v0.22.3 / 52 — revert `-disable-dynamic-actor-isolation` (ADR 0010 superseded)

- **Evidence:** v0.22.2 / 51 (built with the flag) crashed at 12:05 on main, right after leaving the parent page: pc 0x7c8 in `SerialExecutor._isSameExecutor` ← `isMainExecutor.getter` ← `_swift_task_isMainExecutorSwift` ← `swift_task_isCurrentExecutorWithFlagsImpl` ← **MenuBarClientCore** (Apple) ← `__CFRunLoopDoBlocks`; x3 = DispatchMainExecutor witness table. No app frame. The flag only removes checks our compiler emits, so it cannot prevent this.
- **Change:** `Package.swift` back to main's plain app target (no `swiftSettings`, no `unsafeFlags`). `ActorIsolationTests.testPackageHasNoUnsafeFlagsOrLanguageModeOverride` replaces the flag guard (still 5 actor-isolation checks).
- **Kept:** S0 generators, explicit closures in ShellView, `[weak self]` contextProvider, Task-based 0.5 s tick, depot ParentCornerLayer skip + pass-through layer, generator termination tests.
- **Analysis (ADR 0010):** in the public Swift 6.3+ runtime the main executor is created once (`swift::once`) and held strongly; both crashes came minutes into a session, after thousands of main-executor jobs. Best fit: the executor ref handed to the check is no longer a valid live object (stale / corrupt). Not proven. Early executor touch, sync `@main` and async `@main` are written up as candidates; **none applied** (the first two have no expected effect; async main changes the startup model).
- Version: Info.plist **0.22.3 / 52**, parent footer **Visa Games v0.22.3**.
- Not run: Linux box has no Swift toolchain. `sh scripts/test.sh`, `sh scripts/bundle.sh`, ASan / MallocScribble run and kiosk run pending on the Mac mini. No push.

## 2026-10-14 — v0.22.2 hang fix (depot tickets unresponsive)

- **Symptom:** 0.22.1/50 hung at 揀一張車票; sample showed idle main thread (mach_msg), not a generator/timer busy loop.
- **Cause (best fit):** ShellView overlaid a full-screen `ParentCornerLayer` (`CanvasStage`/GeometryReader) on `DepotHomeView`, which already has its own parent corner — empty artboard overlay can steal ticket taps. Precomputed `let content = childOrLegacy` and the selector-Timer rewrite from the crash fix were also reverted as caution.
- **Fix:** skip ParentCornerLayer on depot; rewrite layer so only the corner control is hittable; restore Task-based 0.5 s tick; keep `-disable-dynamic-actor-isolation`. + generator termination tests. Build 51.
- Claude Code was 403 at fix time; applied on the box by the executor against the hang sample.

## v0.22.1 / 50 — ShellView runtime isolation-check crash (2026-10-14)

Branch `feat/question-gen-v022` on top of v0.22.0 / 49. ADR 0010.

- **Crash:** v0.22.0 / 49 main thread EXC_BAD_ACCESS 0x220 in `swift_getObjectType` ← `swift_task_isMainExecutorImpl` ← `swift_task_isCurrentExecutorWithFlagsImpl` ← `closure #1 in ShellView.body.getter` ← `ZStack.init`, from the `NSHostingView.beginTransaction` run-loop observer. Same closure as v0.11.6 / 33 (0x1e) and the v0.17.0 SIGBUS. The Swift 6 compiler puts a runtime executor check at the top of the `@MainActor` ZStack builder; the runtime crashed inside that check on the main thread. v0.12.0's closure-for-method-reference swap did not remove it.
- **Fix:** `Package.swift` app target `.unsafeFlags(["-Xfrontend", "-disable-dynamic-actor-isolation"])` (root package only; Swift 6 language mode and compile-time checks kept; VisaCore / VisaCoreChecks unchanged). Fallback if the flag is rejected: `.swiftLanguageMode(.v5)` on the app target (ADR 0010).
- **Hardening:** `ShellView.body` reads `childMode` / `showsParentCorner` / `childOrLegacy` before the ZStack; 33 unapplied `model.method` references in `ShellView` → explicit closures. `perf.contextProvider` `[unowned self]` → `[weak self]` with a lock / not-playtest default. 0.5 s tick is a selector `Timer` (`timerFired(_:)`), no `Task { @MainActor }` job per tick. No `unowned` or `assumeIsolated` left in `Sources/VisaGames`.
- **v0.22 off-main audit:** generators and `PerformanceQuestionFacts` are pure VisaCore; `stats_marker{variants_v1}` and playtest tier cycling run on the `@MainActor` model; `PerformanceRecorder` nonisolated members are only `store` (Sendable struct) and `init`. No AppModel mutation off main found.
- No child-visible change. No new input type, no text input, no new OS escape path.
- Version: Info.plist **0.22.1 / 50**, parent footer **Visa Games v0.22.1**.
- Tests: +4 actor-isolation source guards (flag on app target only, no `unowned` / `assumeIsolated`, no unapplied model method refs in ShellView, weak context + selector timer + recorder isolation) → PASS banner adds **4 actor-isolation**.
- Not run: Linux box has no Swift toolchain. `sh scripts/test.sh`, `sh scripts/bundle.sh` and a kiosk run pending on the Mac mini. No push.

## v0.22.0 / 49 — S0 question variants for countVehicles + findTheSame (2026-10-14)

Branch `feat/question-gen-v022` from `main` @ 4719f54. ADR 0009. Design `new-games/new-games-design.md` §7 (D1 A: ★ = question tier).

- **VisaCore:** `QuestionGenerator.swift` (`ActivityLevel`, `QuestionRNG` FNV-1a → SplitMix64 with own bounded draw, `ActivityQuestionGenerator`, `QuestionGeneration` fixed_v0 / variants_v1); `HeroVehicle.swift` (10 heroes, paint / body families, lookalike pair nyTaxi + toyCar, `VehicleLook` asset ids `silhouette.<v>[+mirror][+star|+flag]`); `CountVehiclesGenerator.swift` (L1 n 1–3 row, L2 n 2–6 two rows, L3 n 4–10 scatter; numerals n−1 / n / n+1 inside 1–10); `FindTheSameGenerator.swift` (L1 131 / L2 47 / L3 180 items); `PerformanceQuestionFacts.swift` (`PerfDealFacts`, `gen` / `level` decode, rollup key, variants marker).
- `CountQuestion` / `FindSameQuestion` gain optional `variant`; count well-formed up to 10, no 6 + 9 together, placements clear; find-the-same needs exactly one matching look. Fixed v0 catalog items unchanged.
- **App:** `selectDifficulty` deals both kinds from (round seed, ★ level), avoiding the last item of the kind; hint text from the question; `game_dealt` adds `gen`, `level`, generator `item`, question-derived tags / assets; one-time `stats_marker{variants_v1}` at launch. Count board uses an 860×260 stimulus with `CountStimulusView`; find-the-same L3 draws mirrored heroes and vector star / flag stickers (`StyledVehicleView`). Playtest walks L1 → L2 → L3 per 試玩, tier shown on the cover. Parent card 「數車仔 / Count the vehicles」.
- **Stats:** old lines (no `gen`) read as `fixed_v0`; rollup key `kind|stars|variants_v1` for generated rounds (schema stays 2); rounds CSV + `question_gen`, `level`; daily games CSV + `question_gen`. Review screens unchanged.
- Kept: option shuffle, halve pending + 10 s pause, hint after 2 misses, save failure never blocks. No new input type, no text input, no new OS escape path.
- Version: Info.plist **0.22.0 / 49**, parent footer **Visa Games v0.22.0**.
- Tests: +20 question-generator (tier mapping, RNG determinism / uniformity, 1,000 seeds × 3 tiers well-formed and deterministic, tier ranges and layouts, no overlap, numerals, findTheSame exactly one match and per-tier similarity, lookalike safety, item counts, diff tags, look ids, no back-to-back repeat, shuffle kept, Traditional / ASCII copy, deal facts vs slots, old-line decode, marker, rollup split, CSV columns, source guards) → PASS banner adds **20 question-generator**.
- Not run: Linux box has no Swift toolchain. `sh scripts/test.sh` and `sh scripts/bundle.sh` pending on the Mac mini. No kiosk launch. No push.

## v0.21.4 / 48 — save failure never blocks the child (2026-10-11)

- `update()` used to reset the session to a fresh lock on any state.json write error (visa lost → no video) and every child action was gated on `storageFailed`. Now: in-memory snapshot is authoritative, failed writes queue in `ResilientSnapshotStore` and retry every 15 s; parent-only banner; no child toast; exact NSError logged. `storageFailed` = load failure only.

## v0.21.3 / 47 — parent scroll + preview (2026-10-10)

- Pin 返回/離開 above one outer ScrollView (TV banners no longer push exit off-screen)
- VPN banner dismissible (X); auto-clear on real playback progress
- Parent 試播 keeps player on blocked signal; playVideo nudge at 1.5s + 8s

## v0.21.2 / 46 — fix false-positive bot-check (2026-10-10)

- Page scan read textContent (inline script i18n contains "Sign in to confirm you’re not a bot") → every load flagged ~1.5s with VPN off. Now visible `.ytp-error` panel only; ignore once playing; watchdog 20s from ready and disarmed by currentTime>0; one playVideo nudge at 8s.

## v0.21.1 / 45 — YouTube blocked fallback (2026-10-10)

Branch `fix/youtube-blocked-fallback-v0211` stacked on `feat/perf-review-v021` (PR #19).

- Persistent `WKWebsiteDataStore.default()` + Safari `applicationNameForUserAgent`
- Three-way blocked detection: page scan, IFrame `onError`, ~12s ready-never-playing watchdog
- Child board 「呢條片而家睇唔到，揀過第二條啦！」→ picker; mark unavailable this visa
- Credit ≤60s/load, ≤180s/visa; after 2 blocked → Time's up (leftover banked to viewing)
- Parent banner mentions Mac mini NordVPN/network; `video_end` stop_reason `blocked`
- Keep nocookie; no sign-in / no password; child never reaches Google pages
- VisaCoreChecks: +7 provider-blocked


- 2026-10-09: PR (pending) MINOR **v0.21.0 / build 44** — D10 **Review**: parent 「表現 / Review」 segment (layout L5, Carter's decisions all A: 5-round minimum, 7-day half-life). Branch `feat/perf-review-v021` from `main` @ 47410fe. Do not merge. No kiosk launch. No child-visible change; no adaptive dealing (v0.22).
  - **VisaCore:** `MasteryEstimator.swift` (decayed Beta–Binomial per kind, pooled prior m̄ clamped 0.2–0.8 / 0.5 below Σw 20, chance-corrected m̂ / m20 / m80, labels 熟手 / 學緊 / 要多練 / 未夠數據, 最近油用晒 flag, 7-day trend, ● ◐ ○ · dots); `VideoAppeal.swift` (expected picks from what was actually drawn on the page, slot model after 30 picks, appeal (O+1)/(E+1), labels 好鍾意 / 間中揀 / 少揀 / 見過未揀過 / 未夠數據 / 未出過; watch outcomes never change a label); `PerformanceReport.swift` (games, videos, paging rate, 4×2 slot map, sessions with exclusions; rollup days only where the raw day file is gone; 30-day / all window, labels always use all kept data).
  - **Rollup schema 2** (`rollup-v1.json`, schema 1 still loads): solved-round active-time histogram, impressions by page, picks per slot, expected picks, picker paging counts. Daily CSVs gain those columns; export adds `games_summary.csv` and `videos_summary.csv` (§5.10).
  - **App:** `ParentReviewView.swift` — 遊戲表現 / 影片表現 tabs, 近 30 日 / 全部, 更新 + 「更新於 HH:mm」, 一眼睇, label rows with a detail panel (掌握度, per-star counts, timings, trend), video header (paging %, 撳邊個位多 map, 冇播放資料 / nav guard counts), 最近玩過 with 唔計呢段 / 計返, empty state 「未有紀錄」 and 未夠數據 · 仲差 n 次. Report built on the recorder queue when the segment opens / 更新 / window change / exclusion; view is `Equatable` + `.equatable()`; plain stacks, full-row buttons, no animation, no I/O in `body`.
  - Version: Info.plist **0.21.0 / 44**, parent footer **Visa Games v0.21.0**.
  - Tests: +19 performance-review (worked examples A–D, §3.5 table, half-life, pooled prior, per-star, trend, exclusion, video labels, appeal vs impressions, paging, watch outcomes, rollup + raw merge, schema-2 rollup, empty + summary CSVs, 35k events, layout source guard) → PASS banner adds **19 performance-review**.
  - **Mac mini toolchain (2026-10-09 23:08 HKT):** tip `1851eb5` — `sh scripts/test.sh` → PASS (**19 performance-review** + full banner; 35k-event report 0.16 s); `sh scripts/bundle.sh` → `.build/Visa Games.app` **0.21.0 / 44** (first try hit a Swift 6 `Equatable` isolation error on the View, fixed with a `nonisolated ==`); `sh scripts/install-mac-mini.sh` → `/Applications/Visa Games.app` **0.21.0 / 44** + Desktop alias. Not running. No kiosk launch. No merge.

- 2026-10-09: PR #18 (pending) PATCH **v0.20.1 / build 43** — UAT fix: tapping 「進階 / Advanced」 in parent settings did nothing. On macOS a SwiftUI `DisclosureGroup` only toggles from its small chevron (same since v0.12), and the section sits at the bottom of the scroll view. Now a plain full-width button (chevron + 「打開 / 收埋」) that also scrolls the section to the top when opened (`ScrollViewReader`, no animation, no grid). Log line `parent advanced — 進階 open|close`. Source guard test + Info.plist/footer match → **20 performance-log** checks.
- 2026-10-09: PR (pending) MINOR **v0.20.0 / build 42** — D10 performance records, **Record** only (ADR 0008; design approved by Carter 2026-10-09 08:03 HKT, §13 all "A", decision 8 replaced). Branch `feat/perf-record-v020` from `main` @ e35430d. Do not merge. No kiosk launch.
  - **Store:** `~/Library/Application Support/VisaGames/stats/events-YYYY-MM-DD.jsonl` (one file per HKT day, append-only JSONL, envelope v1, sorted keys), `rollup-v1.json` (daily summaries), `exports/`. Separate from `state.json` and from the gitignored repo `logs/` mirror (stats are never written there). Serial utility queue; write errors only raise a parent banner, never `storageFailed`.
  - **Events:** launch / terminate / session; parent enter / leave / 🧪 uat_mode; game_dealt (dealt slots) / answer_attempt (choice, asset, slot, tags, pending before/after, convoy step) / hint_shown / round_result (solved / zeroed / abandoned, first try, misses, active / total / parent ms, mash taps); visa_start / visa_end (earned / parent_test); picker_visit / video_impressions (page ids) / video_pick (page, slot, accepted / refused); resume_offered / resume_used / resume_cleared; video_start (pick / continue / after_parent / parent_preview) / video_progress (60 s) / video_end (stop reason, watched / wall s, completion, resume saved); allowlist_change, config_change, stats_exclude / include / marker, clock_jump.
  - **Stop reasons (verified in code):** ended, visa_expired, budget_exhausted, nav_guard, parent_unlock, preview_stopped, allowlist_removed, storage_reset, storage_failure, app_terminate (+ defensive superseded / unknown) in `video_end.stop_reason`; telemetry full / none; resumed_later yes / no / pending / n/a. No quick / early exit (the child cannot close a video).
  - **Parent tagging:** actors child / parent_uat / parent_test_visa / parent_playtest / parent_preview / parent / system; only child lines in sessions not marked 「唔計呢段」 count. 🧪 家長測試中 switch in 測試同主題 (memory only, auto-off after 60 min, header pill). `grant()` now mints a picker visit (entry `test_visa`).
  - **Retention / clear / export:** raw 90 HKT days incl. today, older days folded into daily summaries then deleted (idempotent, launch, background). 「清除表現紀錄」 (Advanced, confirm) deletes `stats/` only; 「清除簽證及重設儲存」 leaves stats. 「匯出表現 (CSV)」 → `stats/exports/performance-…/` (rounds, videos, video_impressions, daily_games, daily_videos, README) and reveals it in Finder.
  - **UI:** parent only (toggle row, header pill, banner, Advanced 表現紀錄 block). No LazyVGrid edits, no I/O in `body`. `VideoPickerView` gains an optional `onPageShown` callback (no visual change).
  - Version: Info.plist **0.20.0 / 42**, parent footer **Visa Games v0.20.0**.
  - Tests: +19 performance-log → PASS banner adds **19 performance-log** (20 from v0.20.1).

- 2026-10-04: PR (pending) MINOR **v0.19.0 / build 41** — Shuffle the video picker once per visit, and dock 「出發！」 / 「再揀車票」 in one of three parking bays. Branch `feat/shuffle-picker-and-docks` from `main` @ 4058370 (same tree as v0.18.0 `47a8541`). Do not merge. No kiosk launch.

  - **Picker:** `VideoPickerDeck` Fisher–Yates via `ActivityChoiceOrder.shuffled(_:seed:)` on the full allowlist. Pages are 8-card slices (4×2). Empty slots stay at the end of the last page. Seed is in-memory, minted when the route becomes the picker (「出發！」, Resume Choice 「揀片睇」, clip ended with time left, or a child stop that returns to the picker). Not minted in `onAppear` or `body`. A refused pick does not roll the seed. Not `VideoPlaybackShuffle`. Not UserDefaults. 0 videos stays on the empty bay.
  - **Docks:** `BayDock` leading x 72 / 400 / 760, y 560. Departure seed minted in `applyEntrySuccess` when `awaitingDeparture` becomes true. Time's up seed minted when `showTimesUp` becomes true, not from `choiceDealSeed` (cleared by `resetTaskRound()`). First frame is already in the bay. Optional 0.12s scale settle; Reduce Motion skips it. Vehicle still drives off locally (+160). No decoy. Button size unchanged. Right bay + ~380 pair budget ends by x 1140.
  - Version: Info.plist **0.19.0 / 41**, parent footer **Visa Games v0.19.0**.
  - Tests: +2 ux (`testVideoPickerDeckIsStableAndNotAlwaysCatalogOrder`, `testBayDockIsStableAcrossRefreshAndUsesThreeBays`) → PASS banner **13 ux-p2-p3**.
  - **Mac mini toolchain (2026-10-04 00:12 HKT):** `sh scripts/test.sh` → PASS (**13 ux-p2-p3** + full banner); `sh scripts/bundle.sh` → `.build/Visa Games.app` **0.19.0 / 41**; `sh scripts/install-mac-mini.sh` → `/Applications/Visa Games.app` **0.19.0 / 41** + Desktop alias. Not running. No kiosk launch. No merge.


- 2026-10-03: PR (pending) MINOR **v0.18.0 / build 40** — Shuffle choice slots so a position is not the answer. Same branch `feat/parent-settings-games-catalog` (open PR #16). Do not merge. No kiosk launch.
  - **Deal:** `choiceDealSeed` (child round UUID) and `playtestChoiceDealSeed` (new UUID per playtest) are the only stored order state. `ActivityChoiceOrder` / `presented*` is a pure Fisher–Yates of that seed via `SeededGenerator`, so a wrong tap or SwiftUI refresh does not reshuffle. Catalog correct ids / short→long tap order / count value / fuller lot / empty bay id are unchanged.
  - **Kinds:** twoPicture, findSame, count (numeral buttons, not a number line), sequence (all vehicles stay in dealt slots; stimulus is a short→long cue, not the answer row), halfMatch, shapeCousin, capacity (preview uses the same order), moreFewer (lots swap screens; side label follows the screen), shadow, emptyBay (preview uses the same order). Legacy boards take the same seed. Live path is `CanvasActivityHost`, including parent playtest.
  - Version: Info.plist **0.18.0 / 40**, parent footer **Visa Games v0.18.0**.
  - Tests: +1 activity (`testChoiceOrderIsStableAndNotAlwaysCatalog`) → PASS banner **19 activity**.


- 2026-10-03: PR (pending) MINOR **v0.17.0 / build 39** — Parent settings game catalog. Branch `feat/parent-settings-games-catalog` from `main` @ 7547988 (v0.16.0 PR #15). Do not merge; Mac mini toolchain after push. No kiosk launch.
  - **Carter lock (2026-10-03):** chunky segment **影片 | 遊戲** under the test row (test/theme stay pinned; Advanced at the bottom; stale four-game sentence deleted). One card per built `ActivityKind` (10): static art, HK title, ★1/★2/★3 toggles (multi-star). All-off hides the game from missions but it stays playtestable. Last star on a tier cannot turn off (banner「每個星級至少要有一個遊戲」). Unbuilt ADR genres are one muted「未做好」row, not fake cards. Playtest cover keeps `session.mode == .parent`, same child board + zh-HK prompt, no visa/stamp/ledger, **返回家長**, wrong answers local only. Child `selectDifficulty` deals from that star's on-set. UserDefaults beside the allowlist; `resetStorage` does not clear it; missing store = all on.
  - **Code:** `MissionGameAssignment` + store; parent names on `ActivityKind`; `ParentSettingsView` segment + grid; `ParentGameCard`; `ParentPlaytestCover`; `CanvasActivityHost` playtest path does not use `.lock` selectors. Info.plist **0.17.0 / 39**; footer **Visa Games v0.17.0**. Design: `docs/designs/parent-settings-games-catalog.md`.
  - Tests: +10 mission-game-assignment (defaults, multi-star, empty-tier reject, hidden kind, corrupt/missing store, new-kind opt-out, empty-star fallback, rotation inside pool, Trad names, UserDefaults round trip). PASS banner adds **10 mission-game-assignment**.
  - **Mac mini toolchain (2026-10-03 15:16 HKT):** tip `e1344c5` — `sh scripts/test.sh` → PASS (**10 mission-game-assignment** + full banner); `sh scripts/bundle.sh` → `.build/Visa Games.app` **0.17.0 / 39**; `sh scripts/install-mac-mini.sh` → `/Applications/Visa Games.app` **0.17.0 / 39** + Desktop alias `~/Desktop/Visa Games`. Not running. No kiosk launch. No merge. PR https://github.com/carter-yu/visa-games-app/pull/16


- 2026-10-03: PR (pending) MINOR **v0.16.0 / build 38** — UI polish: picker **4×2** + floating Stampy HUD + 「仲有」 arrows + peek; watch vertical fill (framed + road strip); `/Applications` install + Desktop alias; Stampy AppIcon. Branch `feat/ui-polish-picker-watch-install` from `main` @ a314769 (v0.15.0 PR #14). Do not merge; Mac mini toolchain UAT after push.
  - **Carter lock:** (1) picker 4×2, no 300u card cap, compact floating Stampy HUD (bubble never overlaps cards), use right space; (2) giant kid 「仲有」 arrows ≥96×160 **and** ~15% next-page peek; (3) Watch grow player vertically, keep framed player + bottom road strip (not overlay); (4) `scripts/install-mac-mini.sh` dittos `.build/Visa Games.app` → `/Applications/Visa Games.app` + Desktop Finder alias; (5) Stampy `AppIcon.icns` + `CFBundleIconFile`. HK Trad for new child copy. Prefer Opus for UX.
  - **Code:** `VideoPickerView` redesign; `WatchPlaybackView` maxHeight grow; `bundle.sh` copies icns; new `install-mac-mini.sh`; Info.plist **0.16.0 / 38**; parent footer **Visa Games v0.16.0**; ADR 0007 picker row; design note `docs/designs/ui-polish-v016-picker-watch-install.md`.
  - Tests: layout-only — expect existing PASS banner unchanged (VisaCoreChecks). Linux box: no Swift.
  - **Mac mini toolchain (2026-10-03 00:30 HKT):** tip `7c0c8af` — `sh scripts/test.sh` → PASS (**11 ux-p2-p3** + full banner); `sh scripts/bundle.sh` → `.build/Visa Games.app` **0.16.0 / 38** with `AppIcon.icns`; `sh scripts/install-mac-mini.sh` → `/Applications/Visa Games.app` **0.16.0 / 38** + Desktop alias `~/Desktop/Visa Games`. No kiosk launch. No merge. PR https://github.com/carter-yu/visa-games-app/pull/15


- 2026-10-02: PR (pending) MINOR **v0.15.0 / build 37** — **Resume Choice** board after stamp 「出發！」when incomplete cursor exists. Branch `feat/resume-choice-board` from `main` @ ec7574b (v0.14.0 PR #13). Do not merge; Mac mini toolchain UAT after push.
  - **Carter lock (2026-10-02):** mid-video visa stop still → classic **TimesUp** (unchanged). After next mission + stamp 「出發！」: if `IncompletePlayback` offerable → **Resume Choice** (not immediate VideoPicker). **Left** 「繼續睇」→ `continueIncompleteVideo()` (PR #12 seek/`start=`). **Right** 「揀片睇」→ VideoPicker and **clear cursor immediately**. Natural end + time left → picker; v1 YouTube thumbnail still; demote picker mint Continue banner to fallback only; HK Trad only; canvas split left/right dusk Depot family (not bolted green chrome).
  - **Code:** `PlayStageRoute.resumeChoice` + `hasResumeCandidate`; `ResumeChoiceView`; AppModel `pickOtherFromResumeChoice` / voice lines; picker Continue banner only when candidate still present (primary path cleared). IncompletePlaybackPolicy / TimesUp / VideoEndRouting unchanged.
  - Tests: +1 ux route (`testPlayStageRoutesResumeChoiceAfterGoWhenIncomplete`) + Trad copy asserts → PASS banner **11 ux-p2-p3**.
  - Version: Info.plist **0.15.0 / 37**, parent footer **Visa Games v0.15.0**.
  - Design: `docs/designs/mid-video-visa-end-resume-choice.md` (D2 lock override noted).
  - **Mac mini toolchain (2026-10-03 00:02 HKT):** tip `cf881a0` — `sh scripts/test.sh` → PASS (**11 ux-p2-p3**); `sh scripts/bundle.sh` → `.build/Visa Games.app` **0.15.0 / 37**. No kiosk launch. No merge. PR https://github.com/carter-yu/visa-games-app/pull/14


- 2026-10-02: PR (pending) MINOR **v0.14.0 / build 36** — wrong-answer **pending-award shrink** + Think Pause (always on). Branch `feat/wrong-answer-pending-shrink` from `feat/resume-and-visa-tiers` @ fe2d090 (v0.13.0 PR #12 tip; do not merge #12). Do not merge; Mac mini toolchain UAT after push.
  - **Policy (Carter 2026-10-02 lock):** each incorrect → feedback → **halve** pending minutes (whole minutes, floor **0**) → **10s Think Pause** (choices locked; mash ignored). Pending is the chosen 5/10/15 ticket award for this round — **never** banked `viewingSeconds` (D2). When pending hits 0: after pause → Depot (reset round / lock entry), no stamp / no `startPlayVisa`. Correct awards **reduced** pending; ticket stars may stay difficulty-chosen; stamp/watch/road follow earned minutes. Auto-hint after pause when pending > 0 (D7 assisted unchanged). No parent feature flag; parent grant / test-visa bypass untouched.
  - **Code:** `WrongAnswerPolicy` + `WrongAnswerCopy` (VisaCore); AppModel pending / Think Pause / fuel feedback; ActivityBoard fuel gauge + 「停一停，想一想！」 overlay; ADR 0004 gentle-retry → pending shrink; tests for 15/10/5 halve chains, pause duration, 0→depot, reduced award, parent grant, Trad-only copy.
  - Version: Info.plist **0.14.0 / 36**, parent footer **Visa Games v0.14.0**.
  - **Mac mini toolchain (2026-10-02 22:38 HKT):** tip `4ed09f8` — `sh scripts/test.sh` → PASS (+8 wrong-answer-policy); `sh scripts/bundle.sh` → `.build/Visa Games.app` **0.14.0 / 36**. No kiosk launch. No merge.

- 2026-10-02: PR (pending) MINOR **v0.13.0 / build 35** — child-play mid-video **resume** + visa tiers **5 / 10 / 15**. Branch `feat/resume-and-visa-tiers` from `main` @ d83b694 (v0.12.0). Do not merge; Mac mini + TV UAT pending.
  - **Slice A — resume (child play only):** persist `Snapshot.lastIncomplete { videoID, positionSeconds }` when a mid-video stop is visa/budget time-out (not ended, not parent preview, not D8 nav reject). Picker offers **繼續睇** / Continue when that id is still allowlisted; card picks start from 0 and clear the cursor; ended / allowlist remove / storage reset clear it. Embed gains optional `start=` + seekTo; HTML shell polls `getCurrentTime` (~1s) via read-only `visaPlayer` `currentTime` events. Resume must not invent viewing budget (D4). Same allowlisted id only (D8).
  - **Slice B — tiers:** `ChildDifficulty` / `MissionTicket` / `PlayPresentation.stars` / AppModel star→seconds fallbacks: 1★→5 min, 2★→10, 3★→15 (300/600/900s). Docs ADR 0004 D6 + 0007 + ux brief live labels updated. Parent auto-lock 10 min and parent preview 600s extend unchanged.
  - Unchanged: kiosk escape blocking, parent LA, D8 navigation gate, provider viewing-budget metering (still open — positive-budget check + absolute visa expiry only).
  - Tests: Session/Canvas/UX stars + scoped `start=` / `currentTime` / IncompletePlaybackPolicy + Snapshot lastIncomplete round-trip. Linux box: `swift: not found` → no compile/test claim here.
  - Version: Info.plist **0.13.0 / 35**, parent footer **Visa Games v0.13.0**.
  - **Mac mini UAT tip for Carter:**
    1. `git fetch && git checkout feat/resume-and-visa-tiers && git pull`
    2. `sh scripts/test.sh`; `sh scripts/bundle.sh` → `.build/Visa Games.app` at **0.13.0 / 35**
    3. Child: start a video, let visa or budget stop mid-play → TimesUp → new visa → picker shows **繼續睇**; Continue resumes; picking another card clears resume. Parent Preview must not leave a Continue cursor.
    4. Tickets show **5 / 10 / 15 分鐘**.

- 2026-10-01: PR #11 MINOR **v0.12.0 / build 34** — end-of-video flow + parent UX rebuild + quit-crash teardown. Branch `feat/parent-ux-end-video-flow` from `main` @ 511a9b6 (v0.11.6 merge of PR #10). Do not merge; Mac mini + TV UAT pending. Prompt: `prompts/pr-0011-parent-ux-end-video-flow.md`.
  - **Bug A (Carter UAT):** after a ~20 min visa the child picked a ~5 min video; when it ended the UI stayed on the YouTube end / recommendations card while the road still read 「仲有 12 分鐘」. No way to pick another video and no Time's up.
  - **Fix A — detect end:** `YouTubeEmbedURL.make` adds `enablejsapi=1` + `origin=https://www.youtube-nocookie.com`; `embedHTMLString` loads the official IFrame API (`https://www.youtube.com/iframe_api`) and attaches `YT.Player` to the same constructed iframe (`id="visa-player"`). `onStateChange` 0 (plus raw widget `infoDelivery` / `onStateChange` messages from the official embed origin as backup) posts `{event, videoID}` to the read-only `WKScriptMessageHandler` `visaPlayer` (weak proxy; removed in `dismantleNSView`). `ScopedPlayerEvent.parse` (VisaCore) drops other ids; `PlaybackEndLatch` reports one `ended` per load; callback runs on the next main-loop turn. Main-frame navigation rules unchanged (ADR 0003 consequence added).
  - **Fix A — route:** `VideoEndRouting` (VisaCore). `AppModel.handleScopedPlaybackEnded`: child play + visa `endsAt` in the future + viewing budget > 0 → clear `activePlayVideoID` → `VideoPickerView` (same visa; Stampy re-asks 「揀片睇！」). No time left → `finishPlayVisaToTimesUp` → new `Session.endPlayVisa(now:)` → existing visa-ended seam → TimesUp (park and sleep). Parent preview → just stops (「影片播完。 / Video finished.」).
  - **Fix A — stops:** `stopScopedPlayback` in child play now routes `.budgetExhausted` / `.sessionExpired` → TimesUp (was: clear id → picker with a dead budget while the road kept ticking). `.navigationRejected` keeps the v0.11.0 behaviour (back to picker + message). A picker tap refused for budget/visa (e.g. viewing bank reset at midnight) also → TimesUp. `returnFromEmptyAllowlist` uses `endPlayVisa` instead of a far-future tick (same result). Logs: `video ended — 片播完 … route=…`, `video ended → picker`, `visa end → timesUp — 冇時間喇 reason=…`, `playback stop — 停止播放 …`; ScopedPlayer log: `player state=…`, `player ready duration=…`, `player ended → app`, `player api-unavailable`.
  - **Slice B — parent UX:** parent mode routes straight to new `ParentSettingsView.swift` (no longer through `legacyShell`; parent now wins over a pending TimesUp board, which shows again after Return). Canvas palette / fonts / ink outlines / chunky buttons. Primary surface: header + auto-lock pill, status banner, 測試同主題 (Test 1-min visa, Test viewing budget, theme chips), 准許影片 (paste row + live preview card with thumbnail + oEmbed title + id + New / Already-added state before Add; card grid with thumbnail, duration chip, title, 試播 Preview, delete with confirm; inline preview player with Stop). Pinned bottom bar: big 返回 Return, `Visa Games v0.12.0`, small 離開程式 Quit. **Advanced** (folded): entry-games / D9 note, Reset entry activity (child UAT), Open logs folder, Clear visa and reset storage (only when a storage message exists), artwork / licence notice. Title / budget-seconds overrides stay in their own small fold next to the paste row.
  - Paste preview: `ParentAllowlistDraft` (VisaCore) uses the same `extractVideoID`; title fetch debounced 0.35 s through the existing oEmbed path and cached so Add does not refetch. Add enabled for a new valid id; for an already-listed id only when an override is typed (button reads 更新 Update — keeps re-add-to-rename). `addAllowlistedVideo` behaviour otherwise unchanged.
  - Duration chip: `ApprovedVideo.playerDurationSeconds` (optional, display-only; old allowlist JSON still decodes) filled from the player's `getDuration` when a video is previewed or watched. Unknown → `~2:00` from the D4 budget-fit `durationSeconds` (unchanged, still default 120; not used for policy).
  - **Slice C — quit crash (7af69db kept):** IPS `VisaGames-2026-10-01-084331.ips` (v0.11.6/33) EXC_BAD_ACCESS 0x1e in `closure #1 in ShellView.body.getter` during `NSHostingView.layout` on parent quit with a live ScopedPlayer. 7af69db: `prepareForTerminate` (timer, monitors, observers, playback, voice, `contentView = nil`), `ScopedPlayerView.dismantleNSView`, closure instead of method reference in `ShellView.body`. v0.12.0 adds: Quit goes through `AppModel.quitFromParent` (log `quit requested — 家長離開程式`, clears the player, `NSApp.terminate` on the next main-loop turn so the button action returns before teardown); dismantle also pauses media and removes the `visaPlayer` handler; parent view uses explicit closures, not method references.
  - Unchanged: reward minutes 10/20/30, kiosk escape blocking, parent authentication (LocalAuthentication, 10-min auto-lock), D8 allowlist gate, passport / D6 / D9 / D10 (not invented).
  - **Deferred:** parent "pick any designed game to review" (out of scope for this PR). Passport board 6, recorded Cantonese clips (D9), daily-cap ending — unchanged from earlier entries.
  - Tests (VisaCoreChecks): +1 session (`testEndPlayVisaEndsOnlyChildPlay`), +4 scoped-playback (IFrame API shell, event parsing + latch, parent draft status, duration label + legacy decode), +3 ux (video ended → picker / → TimesUp, stop routing) → expect banner **PASS: 11 session + 10 reward-ledger + 7 reward-persistence + 6 theme-preference + 16 scoped-playback + 18 activity + 9 canvas + 4 voice + 4 pen-spark + 9 ux-p2-p3 checks**. Linux box: `swift` not installed → `sh scripts/test.sh` exits 127; no compile or test claim here. Embed shell JS exercised under Node with a stub `YT` / `webkit` (one `ended`, duplicate + foreign-origin messages ignored, script-load error reported).
  - Version: Info.plist **0.12.0 / 34**, parent footer **Visa Games v0.12.0**.
  - **Mac mini UAT checklist:**
    1. `git fetch && git checkout feat/parent-ux-end-video-flow && git pull --ff-only`
    2. `sh scripts/test.sh` → expect the PASS banner above; `sh scripts/bundle.sh` → `.build/Visa Games.app` at **0.12.0 / 34**
    3. Quit any running Visa Games; launch only `/Users/carteryu/my-ai-projects/visa-games-app/.build/Visa Games.app`; parent footer reads **Visa Games v0.12.0**
    4. Parent: paste a YouTube URL → thumbnail + title + id appear **before** Add; Add → card with thumbnail / title / `~2:00` chip / Preview / delete; garbage text → 「認唔到呢條連結」 and Add disabled; pasting an already-listed URL → 「已喺清單」
    5. Parent: 試播 Preview a short video to the end → player closes with 「影片播完。」; card chip now shows the real length (e.g. `5:01`); Stop button also closes the preview
    6. Parent: delete asks to confirm; theme chips switch; Test 1-min visa / Test viewing budget still work; Advanced → Reset entry activity shows its confirmation; Open logs folder opens Finder
    7. Child: game → stamp → 「出發！」 → pick a **short** video, let it end with visa time left → back on the **picker** (not the YouTube end card), Stampy says 「揀片睇！」, road minutes keep counting; pick another → plays
    8. Child: let the visa run out mid-video → TimesUp (dusk park and sleep) → 「再揀車票」 → depot
    9. Optional (budget 0 mid-visa): parent Test 1-min visa with an empty viewing bank → child taps a card → TimesUp instead of a stuck picker
    10. Logs: `~/Library/Logs/VisaGames/` shows `player state=playing`, `player ended → app`, `video ended — 片播完 … route=videoPicker` (or `timesUp`); if `player api-unavailable` appears, end detection did not load — report it
    11. Quit: parent → 離開程式 (with and without a preview playing) → app exits cleanly; log has `quit requested — 家長離開程式` and `terminate — 準備離開`; no new `VisaGames-*.ips` in `~/Library/Logs/DiagnosticReports/`
    12. Kiosk: Escape / Cmd-Q blocked on child screens; parent corner 3 s hold and garage hold on Watch still open the macOS password prompt
    13. PR stays unmerged until Carter reports PASS.

- 2026-10-01: PR #10 PATCH **v0.11.6 / build 33** — VideoPicker board truly centered on TV (no left/down cyan cluster). Branch `feat/ux-p2-p3-activity-watch`. Do not merge.
  - **Bug (Carter UAT Mac mini v0.11.5 / 14aa1a3):** 3×2 grid still shifted LEFT and DOWN — large cyan empty on the right, content low. Screenshot confirmed. Prior fix only added `maxWidth: .infinity` around `LazyVGrid` + `canvasPlaced(x:60,y:168)`; LazyVGrid still shrink-wrapped to intrinsic card width and offset placement pinned the board top-left of the remaining band.
  - **Fix:** drop `LazyVGrid` + `canvasPlaced` offsets for the picker. Full 1280×720 artboard `VStack`: Stampy/ticket header → `Spacer` → equal-width 3×2 `HStack` rows (cards `aspectRatio` fill columns) → `Spacer` → dots/message. Horizontally fills; vertically centers under Stampy in remaining space.
  - Version: Info.plist **0.11.6 / 33**, parent footer **v0.11.6**. Linux box: no Swift — Mac mini test+bundle verifies.
  - **Launch path:** `/Users/carteryu/my-ai-projects/visa-games-app/.build/Visa Games.app` only. Parent footer must read **v0.11.6**. Stamp → 「出發！」 → picker 3×2 centered (no big cyan gutter right / low cluster).
  - Mac mini UAT checklist:
    1. `git fetch && git checkout feat/ux-p2-p3-activity-watch && git pull --ff-only`
    2. `sh scripts/test.sh`; `sh scripts/bundle.sh` → expect **0.11.6 / 33**
    3. Parent footer **v0.11.6**; stamp → Go → picker board centered under Stampy, columns fill width evenly


- 2026-10-01: PR #10 PATCH **v0.11.5 / build 32** — VideoPicker cards centered / fill safe canvas (no left-cluster cyan gutter). Branch `feat/ux-p2-p3-activity-watch`. Do not merge.
  - **Bug (Carter UAT Mac mini v0.11.4):** 3×2 card grid clustered/shrunk to the LEFT with large empty cyan sky on the right; page arrows + dots visible on 1280×720 TV.
  - **Fix:** `pickerBoard` HStack + `LazyVGrid` use `frame(maxWidth: .infinity, alignment: .center)` inside a 1160-wide board placed at x:60; each `VideoPreviewCard` also `maxWidth: .infinity` so flexible columns evenly fill. No more intrinsic-width left cluster.
  - Version: Info.plist **0.11.5 / 32**, parent footer **v0.11.5**. Linux box: no Swift — Mac mini test+bundle verifies.
  - **Launch path:** `/Users/carteryu/my-ai-projects/visa-games-app/.build/Visa Games.app` only. Parent footer must read **v0.11.5**. Stamp → 「出發！」 → picker cards centered across the board (no big cyan gutter on the right).
  - Mac mini UAT checklist:
    1. `git fetch && git checkout feat/ux-p2-p3-activity-watch && git pull --ff-only`
    2. `sh scripts/test.sh`; `sh scripts/bundle.sh` → expect **0.11.5 / 32**
    3. Parent footer **v0.11.5**; stamp → Go → picker 3×2 fills/centers on TV

- 2026-10-01: PR #10 PATCH **v0.11.4 / build 31** — picker Stampy voice silent: accept `yue-HK` Sinji. Branch `feat/ux-p2-p3-activity-watch`. Do not merge.
  - **Bug (Carter):** Stampy bubble 「揀片睇！」 on VideoPicker had no sound (tap + auto-speak).
  - **Root cause:** macOS reports Sinji as BCP-47 `yue-HK`, not `zh-HK`. `CantoneseVoicePicker` only matched `zh-hk` → `picked=none` → `speak` no-op. `say -v ?` still listed Sinji; AVSpeech `speechVoices()` zh-HK filter was empty; `AVSpeechSynthesisVoice(language: "zh-HK")` returns Sinji with `lang=yue-HK`.
  - **Fix:** treat `yue-hk` as HK Cantonese (still reject zh-CN/zh-TW/cmn); language-tag fallback in `SystemSpeechPrompt`; log `voice speak` / `voice skip`; utterance volume 1.0. No Mandarin fallback (ADR 0007).
  - Also on tip: v0.11.3 mid-visa `legacyShell` fix (8769a07).
  - Version: Info.plist **0.11.4 / 31**, parent footer **v0.11.4**.
  - **Launch path:** `/Users/carteryu/my-ai-projects/visa-games-app/.build/Visa Games.app` only (no /Applications copy). Parent footer must read **v0.11.4**. Expect log `voice — … picked=Sinji lang=yue-HK` then `voice speak — … key=play.pickVideo`.


- 2026-10-01: PR #10 PATCH **v0.11.3 / build 30** — mid-visa / cold-start no longer falls through to ADR 0006 `legacyShell`. Branch `feat/ux-p2-p3-activity-watch`. Do not merge; Mac mini + TV UAT pending.
  - **Bug (Carter UAT):** after launching tip `.build` v0.11.2/29 he saw wooden 「簽證車廠 / Visa Depot」, 「簽證時間 … 秒」, yellow 「播放准許影片」, desert + parade — legacy play, not canvas Depot/Stampy/tickets.
  - **Root cause (not wrong binary):** running PID was tip `.build` @ 69698cb. Persisted `endsAt` resumes `Session` into `.play` while in-memory `selectedStars` / `awaitingDeparture` / `activePlayVideoID` are nil. `childOrLegacy` required `selectedMissionTicket` for stamp/picker/watch → **else → legacyShell**. Logs: relaunch `shellAppear` with `branch=play-ready` while visa still running.
  - **Fix:** `PlayPresentation.ticket` / stars-from-award helpers; `recoverPlayPresentationAfterLaunch` restores stars from last 10/20/30 award (else easy) and skips stamp gate; `playCanvasBoard` routes **all** `.play` to canvas Stamp/Picker/Watch/Empty; TimesUp uses resolved ticket; parent 「測試一分鐘簽證」 seeds canvas presentation. `legacyShell` remains for setup/parent only.
  - Version: Info.plist **0.11.3 / 30**, parent footer **v0.11.3**. Linux box: no Swift — Mac mini test+bundle verifies.
  - **Mac mini UAT tip for Carter:**
    1. Quit any running Visa Games
    2. Launch **only** `/Users/carteryu/my-ai-projects/visa-games-app/.build/Visa Games.app` (no /Applications copy found)
    3. Parent footer **v0.11.3**; if mid-visa still in `state.json` → expect **VideoPicker** (canvas), not wooden legacy; after visa ends → TimesUp → Depot (Stampy + tickets)
    4. Fresh path: Depot → game → stamp → 「出發！」 → picker → watch
    5. PR stays unmerged until Carter OKs.


- 2026-10-01: PR #10 PATCH **v0.11.2 / build 29** — macOS 13–compatible `onChange` so Release bundle builds on Mac mini (deployment target stays 13.0). Branch `feat/ux-p2-p3-activity-watch`. Do not merge; Mac mini + TV UAT pending.
  - **Blocker (Mac mini Release):** `VideoPickerView.swift` used `.onChange(of:initial:_:)` (two-parameter closure) which requires macOS 14.0+; product targets arm64-apple-macos13.0. Tests passed; Release bundle failed; stale app left at 0.11.0/27.
  - **Fix:** replace with single-arg `.onChange(of:perform:)` / `{ _ in … }` form (macOS 12+/13). Grep of holiday tip: other `onChange` sites in `StampWatchTimesUpViews` / `ChildFeedback` already use the single-arg form; no other macOS 14+ only APIs found in recent holiday commits. Deployment target unchanged (`Package.swift` `.macOS(.v13)`, Info.plist `LSMinimumSystemVersion` 13.0).
  - Version: Info.plist **0.11.2 / 29**, parent footer **v0.11.2**. Linux box: `swift: not found` → no compile or test claim here; Mac mini test+bundle is the verification.
  - **Mac mini UAT tip for Carter:**
    1. `git fetch && git checkout feat/ux-p2-p3-activity-watch && git pull`
    2. `sh scripts/test.sh`; `sh scripts/bundle.sh` → expect fresh `.build/Visa Games.app` at **0.11.2 / 29**
    3. Parent footer **v0.11.2**; stamp → 「出發！」 → picker still 3×2 full cards
    4. PR stays unmerged until Carter OKs the TV check.


- 2026-10-01: PR #10 PATCH **v0.11.1 / build 28** — Video picker shows the full allowlist on TV (no mid-card clip). Branch `feat/ux-p2-p3-activity-watch`. Do not merge; Mac mini + TV UAT pending.
  - **Bug (Carter UAT screenshot):** horizontal one-row picker showed ~2 full cards + a third cut mid-frame with empty blue sky beside it; `showsIndicators: false` gave no scroll affordance for a ~4yo + Wacom.
  - **Fix:** `VideoPickerView` is now a **3×2 page grid** of chunky cards (thumb ~248×132) inside the 1280×720 safe canvas so **up to six videos are fully visible**. More than six → chunky sunny prev/next arrows + page dots; never clip a card mid-frame with dead space beside it. 「揀片睇！」 / thumbnails / D8 pick path unchanged.
  - Version: Info.plist **0.11.1 / 28**, parent footer **v0.11.1**. Linux box: `swift: not found` → no compile or test claim.
  - **Mac mini UAT tip for Carter:**
    1. `git fetch && git checkout feat/ux-p2-p3-activity-watch && git pull`
    2. `sh scripts/test.sh`; `sh scripts/bundle.sh`; parent footer **v0.11.1**
    3. Stamp → 「出發！」 → picker: with ≤6 allowlisted videos, **every card fully on screen** (no half card, no empty blue strip)
    4. Titles readable (… OK); Stampy still says 「揀片睇！」; tap card → watch that video
    5. With >6 videos: big yellow arrows + dots page through the rest; each page still shows whole cards only
    6. PR stays unmerged until Carter OKs the TV check.


- 2026-09-30: PR #10 MINOR **v0.11.0 / build 27** — Holiday P0 on branch `feat/ux-p2-p3-activity-watch` (on top of `f06ae06`). Do not merge; Mac mini + TV UAT pending.
  - **Carter locks (2026-09-30):**
    1. **Parent on garage (Watch only):** `RoadTimerStrip` stacks an invisible `ParentCornerEntry` (72-unit hit target, `showsMark: false`) on the `GarageGlyph`; 3-second hold → `model.unlock` (unchanged auth); tap does nothing. `ShellView` hides the faint `ParentCornerLayer` only while `WatchPlaybackView` shows; all other child screens keep it.
    2. **Last-minute red glow:** when `progress.almostHome` (≤60s) the road bar gets a tomato/stamp-red border + pulsing glow, the garage glows too; Reduce Motion → steady glow. 「仲有 N 分鐘」 and the almost-home voice unchanged.
    3. **Child picks the video:** `applyEntrySuccess` no longer preselects a shuffled video. New `PlayStageRoute` (VisaCore) drives the play branch: stamp → (Go) → empty allowlist | `VideoPickerView` (allowlist non-empty and nothing picked; one video still shows one card) | `WatchPlaybackView`. Card tap → `AppModel.pickVideo` → existing `playAllowlisted` (D8 gate). Thumbnails via `ApprovedVideo.thumbnailURL` + `AsyncImage`; loading/failure → ticket vehicle art. `SpokenPrompt.pickVideo` 「揀片睇！ / Pick a video!」 spoken 1.2s after picker opens. Logs: `videoPicker open`, `videoPicker pick`, `videoPicker pick rejected`.
  - Behaviour note: if a started video is stopped (navigation rejected) the child returns to the picker instead of an empty watch frame. Shuffle helper remains for the legacy shell only.
  - Tests: +1 check (`testPlayStageRoutesPickerBeforeWatch`) and `pickVideo` in the Traditional-only check → expect PASS **10+10+7+6+12+18+9+4+4+5**. Linux box: `swift: not found` → no compile or test claim here.
  - Version: Info.plist **0.11.0 / 27**, parent footer **v0.11.0**. ADR 0007 §5 amended + two decision rows. Prompt: `prompts/pr-0010-holiday-p0-picker-glow.md`.
  - **Mac mini UAT checklist:**
    1. `git fetch && git checkout feat/ux-p2-p3-activity-watch && git pull`
    2. `sh scripts/test.sh` → expect PASS **10+10+7+6+12+18+9+4+4+5**; `swift build` clean
    3. `sh scripts/bundle.sh`; parent footer **v0.11.0**
    4. Correct answer → stamp → 「出發！」 → picker with one card per allowlisted video (thumbnails online; vehicle art offline); Stampy says 「揀片睇！」
    5. With exactly one allowlisted video the picker still shows its card; with none → empty stage + 「返回車廠」
    6. Tap a card → watch screen plays that video; visa minutes unchanged (10/20/30)
    7. Watch: no faint bottom-right corner; tap on garage does nothing; 3s hold on garage → macOS password prompt
    8. At ≤1 min: road bar + garage glow red and pulse; Reduce Motion on → steady glow; almost-home voice still plays
    9. Parent corner still works on Depot, Activity, Stamp, Picker, Time's up, Empty allowlist; Escape / Cmd-Q blocked
    10. PR stays unmerged until Carter OKs the TV check.
- 2026-09-30: PR #10 MINOR **v0.10.0 / build 26** — UX Phases 2+3: voice-first activities + stamp / road timer / Time's up. Branch `feat/ux-p2-p3-activity-watch` from `feat/ux-p1-canvas-depot` @ `4037f93` (includes Depot P1). Do not merge; Mac mini + TV UAT pending. Opus Pro session limit hit mid-build (~00:58 HKT, reset 02:10); implementation continued on the workshop box against Carter's uploaded canvas boards.
  - **Carter locks used:** auto-hint after 2 misses → assisted (D7); Stampy placeholder kept; reward 10/20/30 + kiosk + parent auth + allowlist/visa accounting unchanged; visa clock still starts on correct answer (presentation-only 「出發！」); HK Trad + English only; Phase 4 passport unlocks / rounds / daily-cap skipped (no invented policy).
  - **P2 Activity (board 2) + feedback (board 7):** `ActivityBoardView` + `ChoiceCardChrome` (hop / wiggle / hint glow, Reduce Motion) + `ConeProgressView`; `CanvasActivityHost` rebuilds all 10 kinds as stimulus panel + ≤3 text-free cards; Stampy bubble auto-plays zh-HK prompt via `SystemSpeechPrompt` (no D9 stub toast); miss counter auto-hints at 2.
  - **P2 empty allowlist:** `EmptyAllowlistView` + return to depot (ends visa, skips Time's up).
  - **P3 Stamp (board 3):** `StampSuccessView` passport spread + confetti + mint 「出發！ Go!」 gate before watch UI.
  - **P3 Watch (board 4):** `WatchPlaybackView` + `RoadTimerStrip` (flag → vehicle → garage; 「仲有 N 分鐘」; garage lights + `almostHome` speak at ≤60s).
  - **P3 Time's up (board 5):** `TimesUpView` dusk park-and-sleep + 「再揀車票 New mission」.
  - VisaCore: `ChildUXProgress` (`ActivityHintPolicy`, `RoadTimerProgress`); SpokenPrompt UX lines (`stamped`, `departGo`, `almostHome`, `timesUpPark`, `emptyAllowlist`, `timesUp(for:)`).
  - Concept boards copied to `docs/concept-canvas-boards/` (01–07). ADR 0007 open table updated (assisted + visa-clock presentation decided).
  - Unchanged: D8 scoped player, shuffle, reward minutes, kiosk escape, parent LA, allowlist accounting.
  - Tests: +4 ux-p2-p3 checks → expect PASS **10+10+7+6+12+18+9+4+4+4**. Linux `swift: not found` → no compile claim here.
  - Version: Info.plist **0.10.0 / 26**, parent footer **v0.10.0**. Prompt: `prompts/pr-0010-ux-p2-p3-activity-watch.md`.
  - **Deferred:** passport board 6 (needs Phase 4 decisions); recorded Cantonese clips (D9 / Phase 5); remaining vehicle vector art beyond taxi/fire/metro/bus; daily-cap ending.
  - **Mac mini UAT checklist:**
    1. `git fetch && git checkout feat/ux-p2-p3-activity-watch && git pull`
    2. `sh scripts/test.sh` → expect PASS **10+10+7+6+12+18+9+4+4+4**
    3. `sh scripts/bundle.sh`; footer **v0.10.0**; fonts still bundled
    4. Depot → ticket → activity looks like board 2 (Stampy bubble, stimulus, 3 cards, cones); prompt speaks on entry / bubble replay
    5. Wrong twice → soft wiggle then hint glow + assisted success; no red X
    6. Correct → stamp passport + 「出發！」; visa already ticking; Go → dark watch + road timer 「仲有 N 分鐘」
    7. At 1 min left: garage lights + almost-home voice; expiry → dusk sleep + 「再揀車票」
    8. Empty allowlist after Go → empty stage + 「返回車廠」
    9. Visas stay 10/20/30; parent corner 3s hold; Escape / Cmd-Q blocked
    10. PR stays unmerged until Carter OKs TV check.
- 2026-09-29: PR #9 MINOR **v0.9.0 / build 25** — UX Phase 1: concept-canvas foundation + Depot home (canvas board 1). Branch `feat/ux-p1-canvas-depot` from `main` @ `e77d8ee`. Do not merge; Mac mini + TV UAT pending.
  - Status correction: PR #8 was squash-merged to `main` on 2026-09-28 16:58 UTC as `e77d8ee`; older entries below that say it "must remain unmerged" predate the merge. No v0.8.0 Mac mini UAT result is recorded here.
  - Carter decisions (2026-09-29 chat): the concept canvas is the child-look source of truth (ADR 0007); base branch `main`; go-ahead for UX Phase 1; font download approved.
  - Phase 0 audit (report only, from source): Easy / Medium / Challenge change only visa minutes. The game comes from a random round seed, each game has one fixed question, and each ticket is one question. The app consumed no hover or tablet-proximity events. Child screens showed a one-tap Parent button and the version.
  - VisaCore: `DesignTokens` (canvas palette; 1280×720 stage fitted inside a 5% TV safe area, backdrop full-bleed), `SVGPathData` (path parser incl. arcs), `CanvasArt` (Stampy, taxi, fire engine, metro, bus, depot scene, star, speaker, parent mark, pen spark), `MissionTicket`, `SpokenPrompt` + `CantoneseVoicePicker` (zh-HK only, no Mandarin fallback), `PenSparkState`.
  - VisaGames: `DesignSystem` (colour tokens, `CanvasStage`, `CanvasFont`, `CanvasText`, `ChunkyButtonStyle`), `VectorArtView`, `DepotHomeView` (board 1 without the passport button), `ParentCornerEntry` (3-second hold → existing parent authentication), `SystemSpeechPrompt` (zh-HK system voice; logs installed zh-HK voices), `PenSparkOverlay` (observe-only monitor; logs proximity and first hover per approach). Removed `DifficultyCardsView`. Legacy activity/play screens lost the Parent button and version and gained the parent corner. Version shown in Parent controls.
  - Fonts: Baloo 2 + Noto Sans HK (SIL OFL 1.1) in `Resources/Fonts/` (+12.6 MB); `bundle.sh` copies them with their licences.
  - Unchanged: kiosk key blocking and presentation, parent authentication, allowlist playback, visa accounting, reward policy (10 / 20 / 30), activity content.
  - Tests: +17 checks → PASS **10+10+7+6+12+18+9+4+4**. The new checks failed to compile before implementation.
  - Verification on the dev MacBook Air (M4, macOS 15.5, Swift 6.1.2, Command Line Tools): `sh scripts/test.sh` PASS; `swift build` without warnings; `sh scripts/bundle.sh` built the app with fonts. The depot was rendered offscreen (ImageRenderer) at 1280×720, 1920×1080 and 1440×900 and compared with canvas board 1. The app was not launched on the MacBook (kiosk). No Mac mini, TV, Wacom or voice result is claimed.
  - ADR `docs/decisions/0007-concept-canvas-child-ux.md`; phase file `phases/phase-5-canvas-ux-rebuild.md`; kiosk checklist N8 + two new rows; brief committed at `docs/ux-rebuild-brief.md`. Prompt: `prompts/pr-0009-ux-p1-canvas-depot.md`.
  - **Mac mini UAT checklist:**
    1. `git fetch && git checkout feat/ux-p1-canvas-depot && git pull`
    2. `sh scripts/test.sh` → expect PASS **10+10+7+6+12+18+9+4+4**
    3. `sh scripts/bundle.sh`; `ls ".build/Visa Games.app/Contents/Resources/Fonts"` → two `.ttf` + two `OFL-*.txt`
    4. Depot on the TV looks like canvas board 1 (sign, Stampy, bubble, three tickets with stars and road tiles); nothing is cut off at the TV edges, including the faint bottom-right corner
    5. Voice: Stampy says 「揀一張車票！」 in Cantonese on arrival; tapping the bubble repeats it. If silent, the log shows `voice — 語音 zh-HK picked=none`: add a Cantonese (Hong Kong) voice in System Settings → Accessibility → Spoken Content
    6. Tickets push down when pressed and start a game; visas stay 10 / 20 / 30
    7. Parent: a tap on the corner does nothing; a 3-second hold opens the macOS password prompt; Parent controls show `Visa Games v0.9.0`; no Parent button or version on child screens
    8. Pen: the glow ring follows the pen while hovering or appears on touch. Logs show `pen proximity` lines and, if hover works, `pen hover observed`. Escape / Cmd-Q / Cmd-Tab stay blocked
    9. Games and video playback still work (legacy look until UX Phases 2–3)
    10. PR #9 stays unmerged until Carter OKs the TV check.

- 2026-09-29: PR #8 MINOR **v0.8.0 / build 24** — Visa Depot workbook-mechanic pack (6 new ActivityKinds). Do not merge; Mac mini UAT pending.
  - Inspiration ONLY from Carter's 6 uploaded preschool workbook pages (half-match, shape cousin, capacity, collage count/more/shadow, inside/outside, empty plate) — **mechanics mapped into original Visa Depot vehicles + props**. No squirrels/bears/fruit art, no Gakken/Play Smart pages/characters/layout IP, no Tomica/Thomas/Tayo.
  - **New playable kinds** (rotate with existing two-picture / find-same / count / sequence → **10** total):
    1. `halfMatch` — left half fire truck → pick matching right half
    2. `shapeCousin` — sun is round → pick round tanker among cone/toolbox/tanker
    3. `capacityCompare` — bus vs taxi who carries more people
    4. `moreFewer` — two parking lots (2 vs 4) tap the fuller lot
    5. `shadowMatch` — metro silhouette → pick colored metro hero
    6. `emptyBay` — three depot bays, tap the empty one
  - VisaCore: question structs + evaluators + catalog factories + bilingual HK Trad/English prompts + hints (never Simplified).
  - VisaGames: `ActivityAssetViews` (silhouette + prop + half-clip + shadow mask) + six activity views; AppModel select* + entryGate switch; success stamp / 10/20/30 / YouTube shuffle / D8 / parent IP disclaimer unchanged.
  - Tests: +6 activity checks → offline banner **10+10+7+6+12+18**. Catalog playableKinds == 10; rotation covers all.
  - Info.plist **0.8.0 / 24**, shell footer **v0.8.0**. Prompt: `prompts/pr-0008-m4-workbook-mechanic-pack-v080.md`.
  - Verification: `git diff --check`. `sh scripts/test.sh` / `bundle.sh` exit 127 (`swift: not found`) on Linux — no Swift compile/test/native visual pass claimed.
  - **Mac mini UAT checklist:**
    1. `git fetch && git checkout feat/m4-gakken-style-activities && git pull`
    2. Confirm tip ≥ this commit; `sh scripts/test.sh` → expect PASS **10+10+7+6+12+18**
    3. `sh scripts/bundle.sh` → footer **v0.8.0**; Vehicles (10) + Props (8) still bundled
    4. Lock depot → pick Easy/Medium/Challenge repeatedly until all **10** games appear (兩圖 / 搵相同 / 數車 / 車隊 / 另一半 / 圓形 / 載人 / 停車場 / 影子 / 空車位)
    5. Each new game: wrong → gentle retry; Hint bilingual; success → stamp + visa 10/20/30 + allowlist shuffle play
    6. Confirm art is Visa Depot heroes/props only — no workbook characters
    7. Parent IP disclaimer still present; child path never Simplified Chinese
    8. PR #8 must remain **unmerged**. D9/D10 open.


- 2026-09-28: PR #8 PATCH **v0.7.4 / build 23** — ALL child UI vehicles → illustrated PNGs + soft props. Do not merge; Mac mini visual UAT pending.
  - Carter UAT on tip `701a10c` / v0.7.3: tickets heroes OK, but parade + find-same still showed old geometric SwiftUI cars (`role: .fleet`). Direction otherwise correct.
  - **Fix:** `FriendlyVehicleView` always prefers bundled hero PNG for every `VehicleKind`; procedural silhouette is missing-asset fallback only. All activity views + parade use `.hero`.
  - **New vehicle PNGs** (Codex image_gen, original only): `hero-toy-car`, `hero-crane`, `hero-tanker`, `hero-articulated-bus`, `hero-dino-flatbed` (soft cargo — not a licensed creature), `hero-logistics-truck`. Existing four heroes kept.
  - **Props** under `Resources/Props/`: sun, cloud (world background), traffic-cone + traffic-light (parade accents); also garage-door, stamp, ticket, toolbox bundled for accents. No new activity types.
  - Inspiration only (chunky toy color/energy) — NO IP copy of referenced YouTube characters; NO Tayo/Tomica/Thomas/Iconix.
  - `bundle.sh` copies `Vehicles/*.png` and `Props/*.png`. Parent IP disclaimer + Trad Chinese/English + allowlist shuffle unchanged.
  - Info.plist **0.7.4 / 23**, shell footer **v0.7.4**. Prompt: `prompts/pr-0008-m4-all-png-fleet-props-v074.md`.
  - Verification: `git diff --check`, plist/version assertions. `sh scripts/test.sh` / `bundle.sh` exit 127 (`swift: not found`) on Linux — no Swift compile/test/native visual pass claimed.
  - **Mac mini UAT checklist:**
    1. `git fetch && git checkout feat/m4-gakken-style-activities && git pull`
    2. `sh scripts/test.sh` → expect PASS **10+10+7+6+12+13**
    3. `sh scripts/bundle.sh` → footer **v0.7.4**; confirm `Contents/Resources/Vehicles/*.png` (10) and `Contents/Resources/Props/*.png` (8)
    4. Lock depot: mission tickets still show illustrated heroes; soft sun/cloud in sky
    5. Parade strip: **no** oval/flat geometric cars — all illustrated PNGs (taxi/fire/metro/crane/tanker/bus/truck/toy/flatbed) + cone/light accents
    6. Find-same / two-picture / count / sequence: **no** geometric vehicles — PNG heroes only
    7. Success stamp still fires; allowlist shuffle + parent disclaimer unchanged
    8. PR #8 must remain **unmerged**. D9/D10 open.

- 2026-09-28: PR #8 PATCH **v0.7.3 / build 22** — Option 4 hybrid hero + simple fleet. Do not merge; Mac mini visual UAT pending.
  - Carter locked Option 4 (英雄主角 + 簡車隊). Illustrated hero PNGs for tickets / parade leader / success stamp; procedural simple fleet (faceless) for dense count/sequence/find-same games. Same ToyPaint color language.
  - Assets (original only, Codex image_gen): `Resources/Vehicles/hero-hk-taxi.png`, `hero-ny-taxi.png`, `hero-fire-engine.png`, `hero-metro-train.png`. Transparent BG; no text/logos/roundels. NO Tayo/Tomica/Thomas/Iconix likenesses.
  - Swift: `VehicleVisualRole` + `VehicleHeroAsset`; `FriendlyVehicleView(role:)` loads hero `NSImage` when present, else procedural. Tickets + success + parade index0 → `.hero`; entry/find-same/count/sequence → `.fleet`. `bundle.sh` copies Vehicles into app Resources.
  - Parent IP disclaimer unchanged (ADR 0006). Language HK Trad + English only.
  - Info.plist **0.7.3 / 22**, shell footer **v0.7.3**. Prompt: `prompts/pr-0008-m4-hybrid-hero-fleet-v073.md`.
  - Verification: `git diff --check`, plist/version assertions. `sh scripts/test.sh` / `bundle.sh` exit 127 (`swift: not found`) on Linux — no Swift compile/test/native visual pass claimed.
  - Next: Mac mini fetch tip of `feat/m4-gakken-style-activities`, `sh scripts/test.sh` (expect **10+10+7+6+12+13**), `sh scripts/bundle.sh`, confirm footer v0.7.3 and `Contents/Resources/Vehicles/*.png` present; visual UAT — tickets show illustrated heroes, dense games show simple fleet, success stamp fire hero, parade leader illustrated. PR #8 must remain unmerged. D9/D10 open.

- 2026-09-27: PR #8 PATCH **v0.7.2 / build 21** — storybook face push + allowlist shuffle play. Do not merge; Mac mini UAT pending.
  - Faces (Codex gpt-6-astra polish on workshop rewrite): front-disc / headlight eyes with heavier sleepy lids, cream sclera, low pupils, soft blush + tiny nostrils where natural; chubbier rounded cabs/noses; warmer fills + soft gradients; faces remain non-interactive. Original HK/NY taxi, fire, metro (no roundel), works fleet only — no Egypt IP scenes copied.
  - Shuffle: new VisaCore `VideoPlaybackShuffle` + UserDefaults cursor store. Child visa success and play-mode allowlist button pick next id via Fisher–Yates deck; reshuffle when exhausted; avoid immediate repeat of `lastPlayedVideoID` when allowlist count > 1. Parent preview still uses explicit row / first. D8 scoped player / allowlist / kiosk otherwise unchanged.
  - Tests: +3 scoped-playback (`testPlaybackShuffleAvoidsImmediateRepeatAndReshuffles`, `testPlaybackShuffleSingleAndEmpty`, `testShuffledDeckAvoidsImmediateFirstRepeat`) → expect PASS banner **10+10+7+6+12+13**.
  - Info.plist **0.7.2 / 21**, shell footer **v0.7.2**. Prompt: `prompts/pr-0008-m4-storybook-faces-shuffle-v072.md`.
  - Verification: `git diff --check`, plist/version assertions and shell syntax checks. `sh scripts/test.sh` / `bundle.sh` exit 127 (`swift: not found`) on Linux — no Swift compile/test/native visual pass claimed.
  - Next: Mac mini fetch tip of `feat/m4-gakken-style-activities`, `sh scripts/test.sh` (expect 10+10+7+6+12+13), `sh scripts/bundle.sh`, footer v0.7.2; visual face UAT + shuffle UAT (2+ allowlisted videos → earn visa twice → different order; exhaust deck → reshuffle without immediate repeat). PR #8 must remain unmerged. D9/D10 open.


- 2026-09-27: PR #8 PATCH **v0.7.1 / build 20** — redesigned original fleet faces after Carter's v0.7.0 feedback. Do not merge; Mac mini visual UAT pending.
  - Removed the floating white face plate. Cab-specific glass eye sockets now use cream whites, low pupils, soft brown outlines and heavier sleepy lids; happy mood widens the small curved hood/bumper smile. Flatbed eyes fit its low headlight zone. Drawing coordinates scale with the vehicle, without a minimum eye size.
  - Added warm silhouette outlines and clipped existing highlights/metro stripe to the vehicle body. All ten kinds retain faces; face overlays remain non-interactive. Games, parent IP disclaimer and ADR 0006 unchanged.
  - Info.plist **0.7.1 / 20**, shell footer **v0.7.1**. Prompt: `prompts/pr-0008-m4-cuter-vehicle-faces-v071.md`.
  - Verification: `git diff --check`, plist/version assertions and shell syntax checks passed. `sh scripts/test.sh` and `sh scripts/bundle.sh` each exited 127 (`swift: not found`) on Linux; no Swift compile/test pass or native visual acceptance claimed. No behavior changes or new unit tests in this drawing-only slice.
  - Next: Mac mini test + bundle, then inspect all fleet faces at game/card/parade sizes and calm/happy/sleepy moods; Carter's visual acceptance remains pending. PR #8 must remain unmerged.

- 2026-09-27: PR #8 MINOR **v0.7.0** — storybook child UX + original recognizable vehicles (HK/NY taxi, fire, metro, works). Do not merge; Mac mini visual UAT pending.
  - World shell: warm sand/ochre `StorybookWorldBackground`, wooden station sign 「簽證車廠」, friendly convoy parade.
  - Difficulty: three mission tickets (的士短程 / 消防車任務 / 地鐵長程) with mascots + ★ + Confirmed 10/20/30 + press bounce.
  - Vehicles: original cute faces; `hkTaxi` / `nyTaxi` / `fireEngine` / `metroTrain` (+ existing long works). No licensed character likenesses; metro uses original blue stripe (no transit roundel).
  - Games: faced bigger taps; find-same HK taxi; count fire trucks; **sequence short→long convoy playable** (4 catalog kinds). Success → visa stamp / ticket punch + park-in.
  - Parent: About/license footer (HK Trad + English) — home educational use; original art; not affiliated with named third-party toy/animation companies. ADR `docs/decisions/0006-storybook-child-ux-original-vehicles.md`.
  - Keep: D8 scoped player, one-paste allowlist + oEmbed, parent LA, kiosk, no Simplified Chinese.
  - Version: Info.plist **0.7.0 / 19**, footer **v0.7.0**. Prompt: `prompts/pr-0008-m4-storybook-child-ux-v070.md`.
  - Linux workshop: `swift: not found` expected — no compile/test claim from Linux. Offline suite conceptually **10+10+7+6+9+13**.
  - Exact next task: Mac mini — fetch tip of `feat/m4-gakken-style-activities`, `sh scripts/test.sh` (expect 10+10+7+6+9+13), `sh scripts/bundle.sh`, visual 4yo UAT (depot shell, tickets, faces, all 4 games, stamp, parent footer). Do not merge until Carter OK. D9/D10 remain open.

- 2026-09-27: PR #8 PATCH **v0.6.2** — parent allowlist paste-URL auto-fills title + preview (oEmbed); duration explained. Do not merge; Mac mini UAT pending.
  - Carter ask: extract title + preview from YouTube; explain Duration / why default 120; can duration come from YouTube? Clarification (Mac mini): happy path = paste URL/id only → Add; title/duration not required.
  - Auto-fetch: `YouTubeOEmbed.requestURL` + `parse` (no API key). Parent Add calls oEmbed; stores title into existing `titleEnglish` / `titleCantonese` (CJK → Cantonese field as raw evidence; no invented translation). Preview remains derived `img.youtube.com/vi/{id}/hqdefault.jpg` (oEmbed thumbnail_url also parsed for completeness). Fetching status: 「正在取得片名… / Fetching title…」. Failure still allows add with id + optional Advanced + thumb-from-id.
  - UX: one primary URL/id field + Add; Title/Duration demoted under DisclosureGroup 「進階（可選） / Advanced (optional)」. Duration is **D4 budget-fit** (not live player length); default **120** scaffold when parent only pasted id (upsert needs > 0). oEmbed does **not** return duration — no fragile watch-page scrape in M4; YouTube Data API key left as future; manual Advanced override kept.
  - Tests: +1 scoped-playback (`testYouTubeOEmbedURLAndParseFixture`, fixture JSON only) → expect PASS banner **10+10+7+6+9+12**.
  - Version: Info.plist **0.6.2 / 18**, footer **v0.6.2**. Prompt: `prompts/pr-0008-m4-parent-allowlist-oembed-title.md`.
  - Linux workshop: `swift: not found` expected — no Swift compile/test/bundle claimed here. D8 scoped playback unchanged. M4 not claimed complete.
  - Exact next task: Mac mini — fetch tip of `feat/m4-gakken-style-activities`, `sh scripts/test.sh` (expect 10+10+7+6+9+12), `sh scripts/bundle.sh`, Parent → Allowlist → paste URL only → Add → title+thumb appear; offline oEmbed fail still adds; Advanced optional; footer v0.6.2. Do not merge until Carter OK.


- 2026-09-27: PR #8 PATCH **v0.6.1** — parent allowlist shows YouTube-style preview thumbnail beside Title + ID. Do not merge; Mac mini UAT pending.
  - Carter (Mac mini): add the preview image to the allowed video — parent allowlist rows should show a YouTube-style preview/thumbnail next to Title + ID.
  - Approach (offline-friendly): derive `https://img.youtube.com/vi/{VIDEO_ID}/hqdefault.jpg` from the allowlisted id (`YouTubeEmbedURL.thumbnailURL` + `ApprovedVideo.thumbnailURL`). Nothing extra persisted — Codable allowlist JSON stays backward compatible. No custom image paste required.
  - Parent UI: `AllowlistVideoThumbnail` (SwiftUI `AsyncImage`) beside Title + ID; network failure / invalid id → play-rectangle placeholder (no crash). Still thumbnail CDN only; D8 scoped embed playback unchanged.
  - Tests: +1 scoped-playback (`testYouTubeThumbnailURLDerivedFromID`) → expect PASS banner **10+10+7+6+8+12**.
  - Version: Info.plist **0.6.1 / 17**, footer **v0.6.1**. Prompt: `prompts/pr-0008-m4-parent-allowlist-preview-thumbnail.md`.
  - Linux workshop: `swift: not found` expected — no Swift compile/test/bundle claimed here. M4 not claimed complete.
  - Exact next task: Mac mini — fetch tip of `feat/m4-gakken-style-activities`, `sh scripts/test.sh` (expect 10+10+7+6+8+12), `sh scripts/bundle.sh`, Parent → Allowlist → rows show thumb + Title + ID; offline/placeholder if CDN fails; Play/Remove/Preview still work; footer v0.6.1. Do not merge until Carter OK.


- 2026-09-27: PR #8 MINOR **v0.6.0** — M4 Gakken-style activity TYPES (original vehicles). Do not merge; Mac mini UAT pending.
  - Base: main @ `5603845` after merge of PR #7 (v0.5.1). Carter Confirmed M3 UAT good; asked for more games referencing Play Smart wipe-clean **activity genres only**.
  - Research (public product description): tracing lines/letters/numbers/shapes, matching, mazes, puzzles, search-and-find, counting/sorting → kiosk genres: two-picture choose, find-the-same, count-to-N, sequencing, maze-lite, path-trace lite, shape sort, connect-the-dots lite. **No Gakken pages/art/titles/packaging copied.** ADR 0005 + `phases/phase-4-gakken-style-activities.md`.
  - VisaCore: `ActivityKind`, `FindSameQuestion`, `CountQuestion`, `SequenceQuestion` stub (`isPlayable == false`), `ActivityCatalog` rotation by round seed, evaluator overloads. Playable: two-picture (existing crane-vs-bus), find-same (tanker target), count (3 logistics trucks → tap 2/3/4).
  - VisaGames: `FindSameActivityView`, `CountActivityView`, `SequenceActivityStub` TODO; AppModel picks kind after difficulty; ShellView switches gate; same D1/D7 + `startPlayVisa` 10/20/30 path. Parent note updated. Footer **v0.6.0**.
  - Tests: +5 activity checks → expect PASS banner **10+10+7+6+7+12**. Prompt: `prompts/pr-0008-m4-gakken-style-activities.md`.
  - Linux workshop: `swift: not found` expected — no Swift compile/test/bundle claimed here.
  - Exact next task: Mac mini — fetch tip, `sh scripts/test.sh`, `sh scripts/bundle.sh`, footer v0.6.0, pick Easy/Medium/Challenge repeatedly until all three games appear (兩圖 / 搵相同 / 數車), wrong/retry/hint, visa 10/20/30, allowlist play, Parent Reset still works. Do not merge until Carter OK. D9/D10 remain open.


- 2026-09-27: PR #7 PATCH **v0.5.1** — parent allowlist shows YouTube Title + ID. Do not merge; Mac mini UAT pending.
  - Carter Confirmed (HK Cantonese): allowlist page should show a YouTube Title beside the ID so parents can track what was added.
  - Parent add form gains `parentVideoTitleDraft` + bilingual 「YouTube 標題 / YouTube Title」 field. Upsert writes into existing `ApprovedVideo.titleCantonese` (if draft has CJK) or `titleEnglish` otherwise; empty title leaves both nil. No YouTube network title fetch.
  - Allowlist rows show primary `parentListTitle` (title or 「(未命名 / Untitled)」) and secondary monospaced video id — id is never hidden when a title exists. Title draft clears on successful add.
  - Model: `ApprovedVideo.hasParentTitle` / `parentListTitle`. Existing `testApprovedVideoParentLabelAndUpsert` extended for untitled list semantics. Expect same PASS banner counts (7 scoped-playback).
  - Version: Info.plist **0.5.1 / 15**, footer **v0.5.1**. Prompt: `prompts/pr-0007-m3-parent-allowlist-youtube-title.md`.
  - Linux workshop: `swift: not found` expected — no Swift compile/test/bundle claimed here.
  - Exact next task: Mac mini — pull tip, `sh scripts/test.sh`, `sh scripts/bundle.sh`, Parent → Allowlist → add with title (Title+ID), add without title (Untitled+ID), remove/preview still work, footer v0.5.1. Do not merge until Carter OK. M3 not marked complete.

- 2026-09-27: PR #7 MINOR **v0.5.0** — child difficulty cards → task → visa → scoped playback. Mac mini UAT pending; no merge.
  - Evidence: Carter Confirmed in this task the visa-games reference child flow and **10 / 20 / 30 minutes** (600 / 1200 / 1800 seconds); practical D6 closed for this scaffold. D9 IDs/audio and D10 remain open.
  - Added pure ChildDifficulty mapping and configured lock-only Session.startPlayVisa; parent grant remains parent-only. AppModel keeps round selection/UUID in memory, persists D1 + round-unique D7 reward + visa atomically in existing schema 2, and clears task/hint/retry/video on expiry. Lock cards are independent of the durable D1 completion flag.
  - Play shows visa countdown and existing scoped player through PlaybackPolicy, or bilingual parent-add-video guidance. Existing 1200-second viewing cap remains: Challenge requests 1800 but banks at most 1200, with a 1800-second visa. Existing provider viewing-time accounting is still a follow-up; this slice does not claim full budget metering.
  - Tests added before implementation for mapping, repeated successful rounds despite D1, duplicate rejection, assisted recording/cap, child visa boundaries and expiry; extended persistence check for child visa relaunch. Expected Mac runner: 10 session + 10 reward-ledger + 7 reward-persistence + 6 theme-preference + 7 scoped-playback + 7 activity checks.
  - Version: Info.plist **0.5.0 / 14**, footer **v0.5.0**. Prompt archive: `prompts/pr-0007-m3-difficulty-cards-child-flow.md`. ADR 0004 and Phase 3 updated. Existing OS escape paths remain documented in the Phase 0 kiosk checklist.
  - Linux verification: test and bundle each exited 127 (`swift: not found`); no Swift compile/test/native UAT pass claimed. Plist version assertions, shell syntax, and `git diff --check` passed.
  - Exact next task: Mac mini UAT — run test + bundle, open → 3 cards → pick → two pictures → success → YouTube if allowlisted. Check 10/20/30, wrong/retry, hint/assisted, no-allowlist message, expiry → cards → another success without Reset, parent emergency controls, and existing escape-path checklist. M3 is not marked complete.

- 2026-09-27: PR #7 PATCH **v0.4.3** — restore visible two-picture entry gate (ScrollView collapse regression). Do not merge; Mac mini re-UAT pending.
  - Root cause (Carter confirmed): on **v0.4.1** crane/bus targets visible; after pull to **v0.4.2** (`7bdd592`) they vanished while title + Parent + version remained. `entryGateScroll` wrapped `EntryActivityView` in `ScrollView { … }.frame(maxWidth: .infinity, maxHeight: .infinity)` inside a parent `VStack`; unbounded-height ScrollView often collapses to ~0 flexible height, so the two large silhouettes disappear.
  - Fix: remove collapsing ScrollView; restore **direct** `EntryActivityView` in lock/play via `entryGateContent` (0.4.1 proven path) plus `.frame(minHeight: 480)` so the gate cannot shrink away. Keep good 0.4.2 work: Spacer suppression / compact title when showing entry; Reset always persists incomplete ledger; confirmation under Reset; VisaGamesLog; seedTest without `completeEntry`.
  - Tests: no new unit tests (layout-only). Expect same PASS banner as 0.4.2: 8 session + **10** reward-ledger + 7 reward-persistence + 6 theme-preference + 7 scoped-playback + 7 activity.
  - Version: Info.plist + shell footer **0.4.3** (CFBundleVersion 13). Prompt: `prompts/pr-0007-m3-entry-gate-scrollview-collapse.md`.
  - Linux workshop: `swift: not found` expected — no Swift compile/test/bundle claimed here.
  - Exact next task: Mac mini — fetch tip, `sh scripts/test.sh` (expect 8+10+7+6+7+7), `sh scripts/bundle.sh`, confirm footer **v0.4.3**, Parent → Reset entry if needed → Return → two large crane/bus silhouettes again on lock/play. Do not merge until Carter OK.


- 2026-09-27: PR #7 PATCH **v0.4.2** — lock entry gate visible + parent Reset persists nil reward + VisaGamesLog. Do not merge; Mac mini re-UAT pending.
  - Root cause (code evidence): (1) **Layout** — `ShellView` had `Spacer()` above and below the mode switch; large `EntryActivityView` (two ~280×220 targets) was compressed/clipped so lock looked like title + 先做再玩 + Parent + version only (「冇 game」). Completed-entry short text still fit (earlier 「入口活動完成」 screenshot). (2) **Reset no-op** — `resetEntryActivityForChildUAT` used `guard let reward else { return }`, so nil reward never persisted and left inconsistent state. (3) **No entry/reset logs** — only ScopedPlayer logs existed, so Reset produced no new lines.
  - Fix: suppress competing Spacers when showing entry gate; wrap `EntryActivityView` in `ScrollView` + `layoutPriority(1)`; compact play-mode visa strip while entry incomplete; parade/success `allowsHitTesting(false)`. Reset always ensures ledger with `entryActivityCompleted=false` (create 60/1200 if nil) and persists; immediate `playbackMessage` under Reset button; `objectWillChange.send()`. Added `VisaGamesLog` → `visa-games-YYYYMMDD.log` (Library + repo `logs/`).
  - Tests: +1 reward-ledger (`testNilRewardMeansEntryIncompleteAndFreshLedgerPersistsFlagFalse`). Expect PASS: 8 session + **10** reward-ledger + 7 reward-persistence + 6 theme-preference + 7 scoped-playback + 7 activity.
  - Version: Info.plist + shell footer **0.4.2** (CFBundleVersion 12). Prompt: `prompts/pr-0007-m3-entry-gate-layout-reset-logs.md`.
  - Linux workshop: `swift: not found` expected — no Swift compile/test/bundle claimed here.
  - Exact next task: Mac mini — fetch tip, `sh scripts/test.sh` (expect 8+10+7+6+7+7), `sh scripts/bundle.sh`, Parent → Reset entry (see confirmation) → Return → two large silhouettes on lock/play; open logs folder and confirm `visa-games-*.log` lines. Do not merge until Carter OK.


- 2026-09-27: PR #7 PATCH **v0.4.1** — parent Test viewing budget / Preview no longer completes entry activity (child UAT unblock). Do not merge; Mac mini re-UAT pending.
  - Bug (Carter screenshot): `seedTestViewingBudget()` called `completeEntryActivity`, so lock showed 「入口活動完成 / Entry activity done」 and hid the two-picture game.
  - Fix: seed grants ~60s only via `applyCompletion(id: "parent-test-budget", .unassisted)` when budget ≤ 0; creates RewardLedger(60/1200) if no reward state; **leaves `entryActivityCompleted == false`**. Added `RewardLedger.resetEntryActivityForParentUAT()` + parent button 「重設入口活動（兒童 UAT）/ Reset entry activity (child UAT)」 (clears entry flag + UI hint/retry; keeps viewing seconds).
  - Tests: +1 reward-ledger check (`testResetEntryActivityForParentUATClearsFlagOnly`). Expect PASS: 8 session + **9** reward-ledger + 7 reward-persistence + 6 theme-preference + 7 scoped-playback + 7 activity.
  - Version: Info.plist + shell footer **0.4.1** (CFBundleVersion 11). Prompt: `prompts/pr-0007-m3-parent-test-budget-entry-gate.md`.
  - Linux workshop: `swift: not found` expected — no Swift compile/test/bundle claimed here.
  - Exact next task: Mac mini — fetch/pull branch tip, `sh scripts/test.sh` (expect 8+9+7+6+7+7), `sh scripts/bundle.sh`, Parent → Reset entry activity if needed → Return → confirm two-picture on lock; Parent Preview must not hide entry game. Do not merge until Carter OK.

- 2026-09-27: M3 first learning loop scaffold on `feat/m3-first-learning-loop` as **v0.4.0** (MINOR — family-visible two-picture entry gate); Do not merge; Mac mini verification pending.
  - Base: `origin/main` @ `53e5f29` (PR #6 M2 merged; Carter: play works; UI polish deferred). ADR 0002 D1–D5/D7 Confirmed; D8 Confirmed; **D6/D9/D10 still open**.
  - Docs: `docs/decisions/0004-first-learning-loop-m3.md`; `phases/phase-3-first-learning-loop.md`. States scaffold vs open D9 (pack/audio), D6, D10. No unverified YouTube IDs hardcoded as approved pack.
  - VisaCore: `Activity.swift` — `TwoPictureQuestion`, `ActivityOption`, `ActivityEvaluator`, `FirstEntryActivity` (crane vs articulated bus silhouette asset IDs), `ActivityAudioPrompting` + `StubActivityAudioPrompt` (scaffold only; not “audio done”).
  - VisaGames: lock-mode “activities coming later” replaced with large-target `EntryActivityView`; play mode gates video until entry completion (先做再玩). Success → `completeEntryActivity` + `applyCompletion` (stable completion ID, assisted if hint used, zero extra seconds). Wrong → gentle retry. SuccessParkAnimation reused. Parent note: entry game live; YouTube pack still D9.
  - Tests: `ActivityTests` (7) wired into VisaCoreChecks. Expect PASS: 8+8+7+6+7+**7**.
  - Version: Info.plist + shell footer **0.4.0** (CFBundleVersion 10). Prompt archive `prompts/pr-0007-m3-first-learning-loop.md`.
  - Linux workshop: `swift: not found` expected. No Swift compile/test/bundle claimed here. Mac mini must run test + bundle + Wacom UAT before merge.
  - Exact next task: Mac mini — fetch branch, `sh scripts/test.sh` (expect 8+8+7+6+7+7), `sh scripts/bundle.sh`, child entry UAT, parent visa+allowlist after entry; confirm D9 still open. Do not invent pack IDs.

- 2026-09-17: Created `visa-games-app` bootstrap plan as a native macOS successor to `visa-games`.
  - Product invariants preserved: Visa Games / 簽證遊戲, 先做再玩, pen + finger child path, Cantonese + English UI, no Simplified Chinese, parent-controlled approved content, absolute visa expiry timestamp.
  - Architecture reset: Swift + SwiftUI/AppKit target; browser fullscreen is no longer treated as the kiosk boundary.
  - ADR 0001 defines the app-vs-OS security boundary.
  - Phase 0 is intentionally limited to native shell, persistence, timer, parent boundary, and escape-path testing.
  - No child game tasks or media provider integration yet.

- 2026-09-18: Implemented Phase 0 native shell v0.1.0; target-device acceptance remains pending.
  - Added a dependency-free Swift package with a SwiftUI view hosted in one borderless AppKit window, child presentation options, local key filtering, and a parent-only quit action.
  - Added setup/lock/parent/play state, absolute `endsAt` expiry, atomic versioned JSON persistence, relaunch normalization, and fail-closed storage error handling with authenticated reset.
  - Parent controls use macOS device-owner authentication; parent access is not persisted and closes on a two-minute deadline, sleep, or loss of app activation.
  - Added visible bilingual branding and v0.1.0, a parent-only one-minute visa test, and a playback placeholder. No game tasks, browser, or media integration were added.
  - Initial `swift test` could not run because the installed Command Line Tools lack XCTest. The offline test entry point is now `sh scripts/test.sh`, using a dependency-free Swift executable.
  - Verified debug build and seven offline checks for setup/authentication gating, grants, expiry, relaunch, parent round trips, invalid data, persistence, and escape-key/exit policy. The new key-policy check failed to compile before implementation and passed afterward.
  - Verified release build, plist syntax, shell script syntax, and local ad-hoc signature of `.build/Visa Games.app` on the development host (Swift 6.1.2, arm64 macOS).
  - Added build/run instructions and `docs/phase-0-kiosk-checklist.md`, including OS escape paths and an explicit pending target Mac mini + TV acceptance record. Native GUI, system authentication, sleep/wake, and OS shortcut behavior have not been manually verified.
  - N1–N9 are not yet all green. Phase 0 remains the current phase; child tasks and media work must wait for target-device verification.

- 2026-09-18: User reported seeing the countdown and locked screen during a manual run and approved committing and pushing the implementation.
  - Device/display configuration was not specified. Relaunch behavior and the full target-device escape-path checklist remain unverified manually.

- 2026-09-18: Changed the GitHub repository to public at the user's request and added prominent README implementation credit to OpenAI GPT-6 Astra LLM through Codex, with product direction and manual verification credited to Carter Yu.
  - Debug build and all seven offline checks passed. This documentation update does not change app behavior or the v0.1.0 version.

- 2026-09-26: Reconciled Phase 0 / M0 status on the Linux workshop host.
  - Starting commit: `824e4d1`; branch: `chore/m0-status-reconcile`; working tree was clean before this documentation-only update.
  - Phase 0 remains active and acceptance is incomplete. The target Mac mini + TV checklist has no recorded target observations; Wacom input, system authentication, sleep/wake, and N1–N9 acceptance remain unverified on the target. The earlier countdown/lock report does not identify its device configuration.
  - `docs/project-plan.md` is absent. ADR 0001 is the only recorded ADR; no D1–D10 decisions are recorded. This update approves no proposed policy and changes no app behavior, dependencies, UI, or v0.1.0 version.
  - Verification blocker: `sh scripts/test.sh` exited 127 with `swift: not found` on Linux. No current Swift test or build success is claimed. The app shell was not touched; macOS bundling was not run on this host.
  - The smallest permitted follow-up is target-device Phase 0 evidence collection. Child tasks and media integration remain gated by the active phase's N1–N9 stop condition.
  - Exact next task: run `sh scripts/test.sh` and `sh scripts/bundle.sh` on the target Mac mini, then record the tester, macOS/TV/Wacom/account configuration and actual outcomes in `docs/phase-0-kiosk-checklist.md`, including parent authentication, sleep/wake, relaunch, and OS escape paths. Completion is blocked on access to that target configuration and its observations.

- 2026-09-26: Mac mini toolchain green + Carter Reported N1–N9 Pass + Wacom usable; Phase 0 M0 acceptance recorded as Reported.
  - Parent explicit decision (2026-09-26 chat): “N1-N9 all ok. i can use wacom in the app / merge and proceed”. Evidence label: Reported (Carter Yu), not Confirmed lab instrumentation. This overrides the standing line that said not to mark N1–N9 complete for this documentation slice only.
  - Target path: `/Users/carteryu/my-ai-projects/visa-games-app` @ `chore/m0-status-reconcile` / `45ef1dc`. Xcode 27.0 Build 27A266a; Swift 6.4; `xctest` present. `sh scripts/test.sh` → PASS (7 state, timer, authentication-boundary and persistence tests). `sh scripts/bundle.sh` → Built `.build/Visa Games.app`. `open ".build/Visa Games.app"` succeeded. Wacom input usable in the app (Reported).
  - Mac model, exact macOS marketing name, TV model, account name, and hot-corner inventory: Not specified by tester. Automated checks still do not simulate AppKit/LA; household managed-device caveats remain in `docs/phase-0-kiosk-checklist.md`.
  - Documentation-only update on branch `chore/m0-status-reconcile`. No Swift sources, version number, or app behavior changed. Do not invent Phase 1 timer or reward policy.
  - Exact next task: After this Reported M0 acceptance docs land and parent merges via `gh`, open or update the phase file / D decisions needed before child tasks or media work; child tasks and media remain gated until those Phase 1 decisions exist — do not invent Phase 1 policy.

- 2026-09-27: Phase 1 M1 durable gating/rewards starting policy confirmed by Carter Yu.
  - M0 is recorded as Reported at main commit `7c18c65`.
  - D1–D5 and D7 are Confirmed in `docs/decisions/0002-reward-gating-d1-d7.md`; D6, D8, D9, and D10 remain open.
  - Added `phases/phase-1-gating-rewards.md` with the M1 scope, stop condition, P1-0 through P1-4 slices, and exit evidence.
  - Next task: P1-1 reward model + tests. Do not add YouTube or mark M2/media integration done.

- 2026-09-27: P1-1 in-memory reward model + VisaCoreChecks tests (Linux workshop; Swift not available here).
  - Branch: `feat/p1-1-reward-model`. Added `Sources/VisaCore/RewardLedger.swift` (`RewardPolicy`, `RewardLedger`, `SuccessKind`, `SuccessRecord`, `RewardApplyOutcome`) and `Tests/VisaCoreTests/RewardLedgerTests.swift`; wired eight reward checks into `VisaCoreChecks` via `SessionTests.swift` TestRunner. `Session.swift` / `Snapshot.endsAt` left unchanged.
  - Implements ADR 0002 Confirmed D1 (entry activity unlocks parent-configured initial allowance), D2 (answering does not spend viewing budget), D3 (exactly-once per completion ID, parent-set cap, no next-day carryover via injected Calendar day), D7 (language replay unpenalized; assisted vs unassisted recorded separately). Viewing budget kept separate from absolute session deadline. No YouTube/media/UI; no schemaVersion/persistence change (P1-2); D6 not invented; M1 / Mac mini UAT not marked complete.
  - Verification blocker on this host: `swift: not found`. Mac mini must run `sh scripts/test.sh` (expects PASS: 7 session checks + 8 reward-ledger checks).
  - Exact next task: P1-2 durable gating and session accounting — persist reward/allowance state atomically with the existing local state boundary, keep answering time separate from viewing budget, enforce absolute session deadline independently, normalize stale/expired state on relaunch/wake/clock changes, and add failure-path tests for invalid/duplicated/capped/partially written state.

- 2026-09-27: P1-2 durable reward persistence with Snapshot (Linux workshop; Swift not available here).
  - Branch: `feat/p1-2-reward-persistence`. Bumped `Snapshot.schemaVersion` 1 → 2 with in-memory v1→v2 migration (preserves `configured`/`endsAt`; does not invent reward/allowance). Added `RewardState` and `RewardLedger` export/import + `normalizeAfterLoad` (day-boundary clear without new allowance or policy reset). `SnapshotStore` validates reward fields and fails closed on unsupported schema, corrupt JSON, negative/non-finite values, empty completion IDs, and partial payloads. Absolute `endsAt` remains independent of viewing budget; answering remains a no-op on budget.
  - Tests: `Tests/VisaCoreTests/RewardPersistenceTests.swift` adds seven checks (round-trip, duplicate-after-relaunch, day-carryover-after-reload, endsAt independence, v1 migration, invalid/partial fail-closed, answering-after-reload). Existing 7 session + 8 reward-ledger checks retained.
  - No UI / YouTube / AppKit / skin changes. D6 not invented. M1 / Mac mini UAT not marked complete.
  - Verification blocker on this host: `swift: not found`. Mac mini must run `sh scripts/test.sh` (expects PASS: 7 session + 8 reward-ledger + 7 reward-persistence checks).
  - Exact next task: P1-3 budget-aware approved-video boundary (parent-approved videos with duration/budget-fit; stop at budget boundary; ADR 0002 pause/buffering/ad/seek/sleep/timezone via deterministic playback seam; no provider integration).

- 2026-09-27: Implemented the theme-long-vehicles overnight slice on `feat/theme-long-vehicles` as v0.2.0 source; Mac mini verification is pending.
  - Added three Foundation-only `ThemePack` palettes and a `ThemePreferenceStore` using `VisaGames.themePaletteID` in UserDefaults. The authenticated parent view selects the palette; `Snapshot`, `RewardLedger`, and visa/session semantics were not changed.
  - Added five original SwiftUI vehicle silhouettes in a slow, low-opacity lock/play parade. A lock-mode demo tap calls `AppModel.triggerSuccessFeedback()` and shows a short park-in animation; no activity engine or reward grant was connected by this visual slice.
  - Added five theme-preference checks to the offline runner alongside the existing seven session, eight reward-ledger, and seven reward-persistence checks. Updated the bundle version to 0.2.0. `git diff --check`, plist parsing, and shell syntax checks passed on the Linux workshop host.
  - This Linux workshop has no Swift: `sh scripts/test.sh` and `sh scripts/bundle.sh` both exited 127 with `swift: not found`. No Swift compile, test pass, native launch, or visual UAT is claimed here. M1 completion is not claimed.
  - Existing macOS OS-level escape paths remain as documented in `docs/phase-0-kiosk-checklist.md`; app presentation and key filtering do not replace device policy.
  - Exact next task: morning Mac mini checklist — run `sh scripts/test.sh` and confirm 7 + 8 + 7 + 5 checks; run `sh scripts/bundle.sh` and launch the app; visually check all three parent-only palettes persist across relaunch, the five silhouettes move subtly only in lock/play, and the lock demo parks then clears in about two seconds. Recheck parent authentication, Escape/Cmd shortcuts, display edges, and system OS escape paths on the target setup; record actual outcomes before any M1 claim.

- 2026-09-27: Rebased `feat/theme-long-vehicles` onto main after PR #4 merge (`46f77b9`) and polished yellow-accent UI for ~age-4 attractiveness as v0.2.1 (PATCH); Mac mini verification still pending. Do not merge.
  - Resolved rebase conflicts in `PROGRESS.md` and `SessionTests.swift` TestRunner by keeping P1-2 reward-persistence checks and theme checks together (expect PASS: 7 + 8 + 7 + 6).
  - Added default palette `sunnyYellow` (陽光黃 / Sunny Yellow). All four palettes now carry a dedicated warm `yellow` highlight channel; Engineering Orange warmed; Logistics White-Red and Bus Blue keep identity with yellow button/sparkle highlights. Large backgrounds stay calming soft blue/green — yellow is accents only (buttons, vehicle stripe, soft sun/road stripes, success sparkles), not full-screen walls.
  - Watermark parade: subtle bob/bounce plus small yellow accent stripes on silhouettes; still low opacity / child lock+play only. Park-in success: larger truck (~320pt), soft spring bounce, brief yellow sparkle dots; clear still ~1.8s via `triggerSuccessFeedback`. Rounder / larger TV-readable type and friendlier spacing in `ShellView`.
  - Theme preference tests extended (default → sunnyYellow; allCases count 4; bilingual labels; new yellow-accent invariant). Silhouettes unchanged (crane/tanker/bus/dino flatbed/logistics); no Tomica/Takara/Thomas trademarks, logos, faces, or names. HK Traditional Chinese + English only. Snapshot / RewardLedger / reward policy untouched.
  - Verification blocker on this host: `swift: not found`. No Swift compile, test pass, native launch, or visual UAT claimed here. M1 completion not claimed.
  - Exact next task: Mac mini — `git fetch && git checkout feat/theme-long-vehicles && git pull` (or reset to pushed SHA), `sh scripts/test.sh` (expect 7+8+7+6), `sh scripts/bundle.sh`, launch app; visually check Sunny Yellow default + three other palettes, yellow accents without bedroom-yellow walls, playful parade bob, delightful park-in; record outcomes. Do not merge until parent UAT.

- 2026-09-27: Added top-level `prompts/` archive on `feat/theme-long-vehicles` for English Codex/manager prompts used per PR (README + pr-0001…0005). Sanitized; no secrets; engineering English; no Simplified Chinese. Does not change app behavior.

- 2026-09-27: M2 scoped player scaffold (D8) on `feat/m2-scoped-player-scaffold` as **v0.3.0** (MINOR — family-visible ScopedPlayerView stub); Do not merge; Mac mini verification pending.
  - Base: `origin/main` @ `cfc05d4` (PR #5 theme merged). Parent Confirmed D8 (1+4): child path may only use a scoped official YouTube (or approved) embed with allowlist IDs; no arbitrary navigation, URL bar, or unrestricted search; stop on budget/session expiry.
  - Docs: `docs/decisions/0003-youtube-containment-d8.md`; `phases/phase-2-scoped-playback.md`; ADR 0002 open-decisions line updated (D8 → ADR 0003; D6/D9/D10 still open). M1 reward model exists; **P1-3 / P1-4 may still be open** — M1 is not claimed fully closed.
  - VisaCore: `ApprovedVideo` / `VideoAllowlist` / `VideoAllowlistStore` (UserDefaults scaffold), `YouTubeEmbedURL` (nocookie embed construction + arbitrary-URL reject), `PlaybackPolicy` + `FakePlaybackEngine`, `Session.replaceRewardState`.
  - VisaGames: `ScopedPlayerView` (WKWebView, main-frame embed-only, link clicks cancelled, popups denied); parent-only allowlist text fields + add/remove/play; play-mode scoped surface; parent “Test viewing budget” seeds RewardLedger entry/test completion for demos.
  - Tests: 4 scoped-playback checks wired into VisaCoreChecks (allowlist unknown ID; budget/session stop; D8 non-embed reject; upsert/label). Expect PASS: 7+8+7+6+4.
  - Version: Info.plist + shell footer **0.3.0** (CFBundleVersion 4). Prompt archive `prompts/pr-0006-m2-scoped-player-scaffold.md`.
  - Linux workshop: `swift: not found` (no claim from Linux). **Mac mini toolchain green** on tip `cb871e7`: `sh scripts/test.sh` → PASS (7+8+7+6+4); `sh scripts/bundle.sh` → Built `.build/Visa Games.app` with no WK delegate warning after MainActor decisionHandler fix. Manual parent UAT / residual YouTube chrome observation still pending — do not merge until parent UAT.
  - Exact next task: Parent visual UAT on Mac mini (allowlist add → test viewing budget → 1-min visa → play allowlisted; confirm no child URL field; note residual WK/YouTube chrome); then parent merge decision.

- 2026-09-27: PR #6 Parent window and YouTube paste UX source updated to v0.3.1 (PATCH); Mac mini re-UAT pending.
  - Parent mode now uses a titled, resizable, minimizable window with scrollable controls. Returning to child restores borderless full-screen presentation; screen changes resize only the child presentation. Switching to another app no longer ends Parent mode; the existing two-minute deadline and sleep handling remain.
  - Parent allowlist entry extracts an 11-character ID from a bare ID or known YouTube watch, share, and embed URLs. D8 embed construction and child navigation policy remain separate. Added one scoped-playback check with accepted/rejected paste cases; expected offline output is 7+8+7+6+5 checks.
  - Info.plist is 0.3.1 / build 5; shell footer is v0.3.1. Prompt archived in `prompts/pr-0006-m2-parent-window-url-extract.md`.
  - Linux workshop: `sh scripts/test.sh` and `sh scripts/bundle.sh` exited 127 (`swift: not found`). No new Swift compile, test pass, native launch, or Mac mini PASS is claimed. PR #6 remains open; M1 P1-3/P1-4 and M2 target-device evidence remain open. Existing OS escape paths remain documented in `docs/phase-0-kiosk-checklist.md`.

- 2026-09-27: PR #6 parent preview visa fix prepared as v0.3.2 (PATCH); Mac mini re-UAT pending.
  - Added `Session.extendVisaKeepingParent(seconds:now:)`, limited to configured Parent mode and the existing 3600-second grant ceiling. Parent preview now uses the existing test-budget seeding path when needed, ensures a 600-second visa deadline when absent or expired, and refreshes the Parent deadline after a successful start. `Session.grant` still enters play mode.
  - Parent unlock deadline and the matching bilingual UI copy are now ten minutes. The existing Parent `ScopedPlayerView` was already conditional on `activePlayVideoID`; no player view change was needed.
  - Added one offline session check for unconfigured/child rejection, the visa deadline in Parent mode, and the unchanged grant transition. Expected banner: 8 session + 8 reward-ledger + 7 reward-persistence + 6 theme-preference + 5 scoped-playback checks. Info.plist is 0.3.2 / build 6; shell footer is v0.3.2. Prompt archived in `prompts/pr-0006-m2-parent-preview-visa.md`.
  - Linux workshop: `sh scripts/test.sh` and `sh scripts/bundle.sh` each exited 127 (`swift: not found`). `git diff --check`, plist parsing, and shell syntax checks passed. No Swift compile, test pass, native launch, or Mac mini PASS is claimed. PR #6 remains open; M1 P1-3/P1-4 and M2 target-device evidence remain open. OS escape paths remain documented in `docs/phase-0-kiosk-checklist.md`.

- 2026-09-27: PR #6 Link-blocked UAT fix prepared as **v0.3.3** (PATCH); Mac mini re-UAT pending.
  - Mac mini Reported offline green @ `327d6dd` (PASS 8+8+7+6+5; bundle OK) but real Preview play failed with 「已阻擋連結。 / Link blocked (D8).」 — WK policy cancelled YouTube official embed redirects / in-player chrome and stopped playback.
  - VisaCore: `isAllowedEmbedMainFrameURL(_:videoID:)`, `isBenignBlankURL`, `isClearEscapeURL`, and a tight host allowlist for `/embed/<exact-id>` on nocookie + youtube.com / m.youtube.com. Construction still uses nocookie `make(videoID:)`.
  - ScopedPlayerView: allow main-frame official embed family + about:blank; quiet-cancel linkActivated / popup / non-https subframe noise; call `onNavigationRejected` only for real main-frame escapes. ADR 0003 note: same-id embed redirects permitted; watch/search still denied.
  - Added one scoped-playback check for main-frame allow/reject cases. Expected banner: 8+8+7+6+**6**. Info.plist 0.3.3 / build 7; shell footer v0.3.3. Prompt archive `prompts/pr-0006-m2-embed-navigation-relax.md`. Added tracked `logs/README.md` (gitignore `logs/*` except README) for Mac mini UAT notes — no secret dumps.
  - Linux workshop: `swift: not found` expected. **Mac mini toolchain green** @ `7b505b4`: `sh scripts/test.sh` → PASS **8+8+7+6+7**; `sh scripts/bundle.sh` → Built `.build/Visa Games.app` (Info.plist 0.3.4 / build 8). Visual Error 153 / Preview play UAT still pending — do not merge until Carter OK.

- 2026-09-27: PR #6 YouTube Error 153 embed Referer fix + ScopedPlayer logs prepared as **v0.3.4** (PATCH); Mac mini re-UAT pending.
  - Mac mini Reported offline green @ `08c304c` (PASS 8+8+7+6+6; bundle OK) but Preview play showed **Error 153 — Video player configuration error** (likely missing/invalid Referer on bare WK `URLRequest` to youtube-nocookie).
  - VisaCore: `embedHTMLString(videoID:)`, `embedHTMLBaseURL()`, `isAllowedEmbedShellMainFrameURL` (nocookie host-root only). Construction still nocookie `/embed/<id>`; shell is not a general browse grant. `isClearEscapeURL` treats shell as non-escape.
  - ScopedPlayerView: `loadHTMLString` iframe + `referrerpolicy="strict-origin-when-cross-origin"` + meta referrer + baseURL nocookie `/`; `mediaTypesRequiringUserActionForPlayback = []`. Navigation allow shell or `/embed/<id>`; stop only on real escapes. Lightweight nav/fail/finish logs.
  - ScopedPlayerLog: always `~/Library/Logs/VisaGames/scoped-player-YYYYMMDD.log`; also repo `logs/` when `logs/README.md` found walking up from cwd/bundle; optional `VISA_GAMES_LOG_DIR`. Parent button 「開啟日誌資料夾 / Open logs folder」. Updated `logs/README.md` + ADR 0003 Error 153 note.
  - Added one scoped-playback check for HTML shell / referrerpolicy / shell allowlist. Expected banner: 8+8+7+6+**7**. Info.plist 0.3.4 / build 8; shell footer v0.3.4. Prompt archive `prompts/pr-0006-m2-error153-embed-referrer-logs.md`.
  - Linux workshop: `swift: not found` expected. **Mac mini toolchain green** @ `7b505b4`: `sh scripts/test.sh` → PASS **8+8+7+6+7**; `sh scripts/bundle.sh` → Built `.build/Visa Games.app` (Info.plist 0.3.4 / build 8). Visual Error 153 / Preview play UAT still pending — do not merge until Carter OK.

- 2026-09-27: PR #6 Carter Mac mini UAT reported **play works; Error 153 fixed**. v0.3.5 (PATCH) enlarges the ScopedPlayerView surfaces: Parent preview 420–720 pt, Play mode 480–900 pt, and the default Parent window height is 800 pt so the preview has room to grow. The existing HTML shell already uses margin/padding-free `html, body` plus a 100% width/height iframe, so no CSS behavior change was needed.
  - Log review for the reported run: `load mode=htmlString` and the nocookie embed for `zvdtlrMeR3U` succeeded; `wk didFinish` completed; repeated `popup deny url=www.youtube.com/watch` is expected D8 provider chrome; no Error 153 or `navigationRejected` teardown was present. The remaining small-player issue was UI layout, not WK policy.
  - Info.plist is 0.3.5 / build 9; shell footer is v0.3.5. Prompt archive: `prompts/pr-0006-m2-player-size.md`. Mac mini re-UAT is still required for the enlarged layout; PR #6 remains open and must not be merged here.
