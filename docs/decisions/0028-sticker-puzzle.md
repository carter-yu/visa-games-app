# ADR 0028: 椰子糖貼紙拼圖 / Coconut Candy's Sticker Puzzles (three sticker cards)

Date: 2026-12-24
Status: Slice 0 (VisaCore engine) and Slice 1 (the three cards wired into the app, `raceCar` and `fireEngine` in three
variants each) implemented on `main` via PR #61 (merge `3075903`; Carter's release bump 0.45.0 / 106 in `103dbc5`). This
ADR records the decision after the fact (Slice 2, with the phase 0 kiosk checklist rows). Slice 3 on
`feat/yeyetong-sticker-slice23`: celebration polish, the release catalog gate test, and the 24 pictures of scenes 3–10
(approved by Carter on 2026-12-24, four of the scenes redrawn that day) with outlines traced from them, so the release
catalog holds the design's ten scenes (30 pictures) and the gate is met on the box. The optional background plates (0 of
30) and the five effect clips are not made (fallbacks in place). Mac mini native build, Mac mini + TV + Wacom UAT and the
N1–N9 target observations for this build pending.

## Context

Carter asked for a sticker-book puzzle starring 椰子糖, the family's cat: the whole picture on the left, every missing piece
an empty numbered space, the stickers on a sheet on the right with the same number, put back with the Wacom pen. The product
design (`visa-games-sessions/sticker-puzzle-design-20261222/DESIGN.md`, its LOCKED SPEC) and the engineering design
(`CLAUDE-ARCHITECTURE-DESIGN.md` in the same folder) proposed three cards built like the three 椰子糖 maze cards (ADR 0027),
a pure-Swift polygon engine in VisaCore and ten original scenes with ten different outlines. Carter decided the six open
questions on 2026-12-23:

1. Six stickers in view and a small waiting stack for 7–10 pieces (not every sticker at once in smaller cells).
2. The finished picture keeps faint white facet lines, like a real sticker book.
3. Up to three background variants per scene (day, sunset, night) of one subject geometry.
4. 椰子糖 is drawn into each scene in the storybook style, so she is part of the cut pieces; the existing photo sticker appears
   in the celebration.
5. A tap on an empty space says its number (on by default); placing stays drag only.
6. The first look ships two scenes, `raceCar` and `fireEngine`, before all ten.

## Decision

### Three cards, one family

| | Card A | Card B | Card C |
| --- | --- | --- | --- |
| Title | 椰子糖貼貼紙 · 大塊塊 | 椰子糖貼貼紙 · 對號碼 | 椰子糖貼貼紙 · 挑戰版 |
| English | Coconut Candy Stickers · Big pieces | Coconut Candy Stickers · Match the numbers | Coconut Candy Stickers · Challenge |
| `ActivityKind` | `stickerPuzzleBigPieces` | `stickerPuzzleMatchNumbers` | `stickerPuzzleChallenge` |
| Pieces ★ / ★★ / ★★★ | 5 / 6 / 6 | 7 / 8 / 8 | 9 / 10 / 10 |
| Watermark in empty spaces | 22% | 15% | 10% |
| Slot digits (stage units) | 40 | 36 | 32 |
| Tray | 2 × 3 cells, every sticker in view | six in view + waiting stack (1–2) | six in view + waiting stack (3–4) |
| 椰子糖's face kept whole | ★, ★★ | ★ | never |
| Suggested star (parent card) | 四歲建議 ★ | 建議由 ★ 開始 | 做完對號碼先玩 |

★★★ keeps ★★'s count with a livelier cut (two Lloyd rounds instead of three, wider shape limits), so shape alone is a
weaker clue and the number matters more.

The three raw values are listed last in `ActivityKind` (44 kinds; no older kind moves) and right after the maze's three
cards in `ActivityCatalog.playableKinds`. Each card is default-off (`defaultOffKinds`), needs its own 試玩 before a star (a
試玩 unlocks only its own card; it walks ★ → ★★ → ★★★), and has its own stars, which are both its on/off (every star off:
the card is hidden) and its difficulty (the ticket's stars pick the count). The three share one ticket family,
`sticker-puzzle` (「唔好連住同一款」 never deals two sticker rounds in a row while another family is eligible; a sticker
round may follow a maze round), one board view, one AppModel extension and 貼紙設定. Each parent card's 16:9 well draws its
own reference board (two stickers placed, two in the tray; the waiting stack on B and C).

The cards are generated (`QuestionGeneration.generatedKinds`), practice only (`isPracticeOnly`: chance 1, slots
`["picture"]`, no right choice, `match_mode: guided`), use the pen-board header (`StatusRoute.lineMatchFamily`) and the
觀察・配對 weekly area (`.matching`) with no practice family, so no weekly golden changes.

### Conventions

- **Practice only, zero deduction.** A wrong space, a dropped sticker or a peek never deducts minutes, never starts a Think
  Pause and is never a miss. After the last snap a 3.2 s celebration plays, then the round stamps through
  `applyEntrySuccess(assisted: false)`; a finish under parent controls is held and stamps once on Return.
- **Drag only** (Carter's lock). A press that never moves "peeks": the sticker bobs and Stampy says 「呢塊係三號！」. A drag
  past 12u peels the sticker off; it grows to board size about the pen tip in 0.18 s without leaving the tip. Its own space
  glows within 140u; let go within 90u (or, for a big piece, with its middle over its own space grown by 24u) and it snaps in
  with 「三號，貼啱喇！」. Over another empty space it moves onto it, the shapes visibly differ, it wobbles and floats home by
  1.2 s with 「呢格係五號，呢塊係三號喎！搵吓三號喺邊度？」 (both numbers: a number lesson, never a scolding); the same
  sticker's second wrong drop adds 「搵吓三號喺邊度！」 and sunny dots from its cell to its space. Let go anywhere else and it
  floats home silently in 0.35 s. A hovering pen only lifts a tray sticker.
- **A tap on an empty space says its number** (「呢格係五號！」; 貼紙設定 點空格讀號碼, default on). A tap never places.
- **A 4-year-old on a Wacom and a big TV.** Every piece passes child-ergonomics limits per card and star (area, inscribed
  radius, aspect, roundness, cut angles and edges, no slivers); the whole tray cell plus 12u is a sticker's target; nothing is
  drawn or touchable in the parent corner (x ≥ 1060, y ≥ 560), and a sticker on the pen is clamped out of it.
- **Hints** (`StickerPuzzleCoach`, model clock): after 8 s quiet the lowest-numbered sticker in view bobs and its space's
  number pulses (every 10 s); after 20 s the round's line again, once per quiet stretch; one line at most once in 8 s.

### The sticker-book board

The board shows the whole scene picture. Inside the subject's outline every empty space shows a cream fill, a faint
watermark of its own part of the picture (22 / 15 / 10%) and a clear dark number with a cream halo. Every placed piece is
the picture itself, all placed pieces drawn through one path, so abutting pieces leave no seam. Every sticker in the tray
is cut from the same picture with the same polygon, wears a white die-cut border with a thin ink line and a soft shadow, and
carries the same number in red on a white badge outside the die-cut. Tray scale and badge position are searched jointly per
sticker against the die-cut outline (`StickerTrayLayout.fit`): the badge stays at least 17u outside the die-cut and inside
its own cell (the prototype's badge rule overlapped stickers; a regression test keeps it out).

### Six stickers in view and a waiting stack (decision 1)

大塊塊 shows every sticker (5 or 6 in 2 × 3 cells). 對號碼 and 挑戰版 show six; the rest wait in a fanned stack of plain
sticker backs (no numbers) under the cells, and after each placement the next one slides into the freed cell (0.35 s). With
nine or ten pieces, 6 and 9 are never neighbours on the board, never both in the first six in view, and a refill skips a
waiting sticker that would show 6 and 9 together while another is waiting.

### The finished picture (decision 2)

Over 0.6 s the numbers and the grey cut lines fade out while faint white facet lines (35%, 1.5u) fade in and stay (貼紙設定
砌好後保留白色切線, default on). The scene's cheer (`cheerZh`, e.g. 「嘩！椰子糖同消防車幅圖砌好晒！」) and 「嘟嘟！車車出發喇！」
are queued after the last number line; at 0.6 s the cheer shows in a pill at the board's foot and the ta-da plays. From 0.6
to 2.2 s the picture comes alive (design §5.8): headlight glows pulse twice at the scene's `celebration.headlights`, the horn
beeps at 0.7 and 1.0 s when a horn clip ships, sparkles twinkle round the scene (little stars at night), and 椰子糖's photo
sticker hops into the emptied tray from the board's side, hops twice and waves (tilt and lift only, the photo never
distorted). Since Slice 3 the subject (the picture cut to the outline as one sticker, under the facet lines, which move
with it) comes alive too: with a background plate it drives 40u along `driveOff` and springs back 8% past its place; without
one it squashes 3%, hops 3% of the outline's height and lands, over the cream page. No plate ships, so every finished
picture squash-hops. Petals drift by day and at sunset; little stars twinkle at twilight and night and stay until the
stamp. Every shape of that time is a pure function in `StickerPuzzleCoach` (polynomials only, tested on the box). Reduce
Motion shows everything at rest: no pulse, hop, drive or petals; still stars.

### Scenes, variants and variety (decision 3)

`Resources/StickerPuzzle/scenes.json` (schema `visagames.stickerPuzzle.scenes.v1`) lists 1–10 scenes: an original picture
with 椰子糖 and one vehicle in 1–3 background variants (`day`, `sunset`, `twilight` or `night`; files
`sticker-<scene>-<variant>.jpg`, 16:9, at least 2400 px wide, 3200 × 1800 shipped) of identical subject geometry, so one
outline fits every variant. Each scene holds its outline (24–200 normalized points: simple, inside the 2% margin, 30–62% of
the board, no feature thinner than an 18u disc), 椰子糖's face as a protected disc, authored fallback seeds for 5–10 pieces,
a safe box, celebration cues (headlights, horn, `driveOff`, optional plates) and a credits line. A strict validator fails the
whole file on any problem; the app then uses the built-in scenes (logged, never a crash), and a missing picture draws pastel
pieces with the same numbers (the round still plays). Any two outlines, centroids aligned and scaled to one area, overlap
at most 0.82 (raster IoU).

One shuffle bag is shared by the three cards (`VisaGames.stickerPuzzleHistory.v1`): every scene before any comes back,
never the same outline twice in a row (also across a bag's end, a relaunch and a 試玩), never a scene's last variant again.
Every play is a fresh cut from the round's own seed; a returning scene is re-cut until its piece centres move at least 45u
on average (or the count differs). Numbers 1…N are a random permutation, not reading order.

### 椰子糖 in the scenes and in the celebration (decision 4)

椰子糖 is drawn into every scene by the illustration, inside the outline, so she is cut into the stickers like the vehicle
(her face stays whole on the easier recipes). The finished picture adds the existing photo sticker
(`Resources/CatBalance/cat-centre-butterfly-clean-sticker.png`, read from that folder, never copied; a vector cat when it is
missing).

### Voice: 椰子糖 spoken tong2

Every line is said by the model through the guide voice (queued; a recorded `Resources/Voice/stickerPuzzle.*.m4a` clip wins
once there is one), never from a view, so narration follows the parent's 旁白音量. `CantoneseSpeech.spoken(_:key:)` speaks
椰子糖 as 椰子倘 (tong2, Carter's 2026-12-21 rule for the maze) for keys `stickerPuzzle.*` too; the screen, the keys and clips
keep 椰子糖, and 喎 → 禍 still applies to the wrong-space line. Numbers are words (二 as a label, 兩 for a count); 英文數字 adds
the English number after the Cantonese.

### Sounds

`StickerPuzzleSound`: a peel when a drag starts, a stick on a snap, a soft boing on a wrong space, a ta-da and the horn at the
finish. Each prefers an optional bundled clip (`Resources/StickerPuzzle/sfx-peel.m4a`, `sfx-stick.m4a`, `sfx-wobble.m4a`,
`sfx-tada.m4a`, `sfx-horn.m4a`) and falls back to a built-in macOS sound (Pop, Glass, none, Hero, none): a wrong space is
never the app's wrong-answer "Tink". Every effect plays at 0.8 × 旁白音量, read again at each play, so effects never shout
over narration on the TV.

### 貼紙設定 (`StickerPuzzleSettings`, `VisaGames.stickerPuzzleSettings.v1`)

Shared by the three cards, after 迷宮設定: 英文數字 (off), 點空格讀號碼 (on) and 砌好後保留白色切線 (on). UserDefaults only,
decoded field by field; each change has its own `config_change` (`stickerPuzzle_*`) and applies from the next round. The
panel also lists what each star deals and that the cards are switched on their own stars.

### Records

Deal facts: practice `sticker_puzzle`, `card`, `scene`, `variant`, `pieces`, `english`, `slot_taps_read`, chance 1, slots
`["picture"]`, no correct choice, guided, the ticket's level; item id `stickerPuzzle.v1.<card>.<scene>.<variant>.<N>.<cut8>`
(eight hex digits of the cut digest). Results add `placed`, `drops`, `wrong_drops`, `returned_drops`, `first_try_pieces`,
`peeks`, `slot_taps` and `help_lines`. Practice exposure, never mastery evidence.

### The geometry engine (VisaCore, Linux-testable)

Twelve Foundation-only files cut a concave outline exactly: convex decomposition (ear clipping + Hertel–Mehlhorn), a
convex ∩ Voronoi-cell clip per part with canonical crossings, a welded vertex pool, T-junction splitting, an edge-cancelling
merge, island repair, an exactness and ergonomics validator, polylabel numbers and the tray fit. No libm trigonometry, powers
or exponentials and no toolchain randomness are used in the deal path (source-guarded), so the box and the Mac mini cut
identically; three golden lattice digests are pinned from the box and must reproduce on the Mac mini.

### Art and IP rules

Original storybook vehicles and 椰子糖 only (ink outline, soft colours); nothing from any commercial sticker book; no eyes in
windscreens (a face, if any, sits on the grille); no logos, real liveries (taxi companies, bus operators, ice-cream brands,
police insignia), lettering or third-party characters. Provenance is recorded in `Resources/StickerPuzzle/README.md` and in
each scene's `credits`. Carter approved the six first-look pictures, including the fire engine's eyes in its windscreen; they
are not to be replaced. The 24 pictures of scenes 3–10 were generated with the Grok Bot image generation tool on 2026-12-24,
using the approved `raceCar` and `fireEngine` pictures as style and lighting references; each scene's sunset and night
pictures were relit from its day picture, not exported from one layered source. The first pictures of `iceCreamVan`,
`recyclingTruck`, `policeCar` and `excavator` could not meet the catalog rules (four outline pairs above 0.82, the worst
fire engine / recycling truck at 0.887, and a digger arm too thin to cut), so those four scenes were redrawn on 2026-12-24;
Carter Yu approved all 24 pictures that day. Drawn at 1280 × 720, they were upscaled to 3200 × 1800 baseline sRGB JPEG.
Because relit variants are not one geometry by construction, each sunset and night picture was measured against its day
picture at the subject and corrected in its single upscaling step (edges filled by repeating the edge pixels, the
subject never cropped): the first four scenes' variants and the redrawn scenes' sunsets were slightly shifted and
stretched (up to 0.68%) and take a stretch plus a shift, now within 0.04 px of the day picture; the redrawn night pictures
were drawn 1–10% smaller and very slightly in perspective and take a homography fitted to the subject's outline edge, so
the one outline fits them too (a strip of their scenery, at most 77 px at 1280 × 720 on the police car, leaves the frame).
The eight outlines were traced from the approved day pictures and their fallback seeds authored with the engine. The tow
truck's boom arm and hook stay in the background picture (Carter's decision of 2026-12-24: no valid cut exists with them,
so they do not hop with the finished picture); the camper van's outline takes its awning canopy to 175 units from the
picture's left edge, which keeps the camper van / fire engine pair at 0.819.

### Phased delivery

| Slice | Scope | Version |
| --- | --- | --- |
| Slice 0 | VisaCore engine: geometry, partition, polylabel, tray fit, drag math, catalog (fixture + built-in), shuffle bag, board, coach, settings, copy; seven test groups. | unchanged (0.44.2 / 105) |
| Slice 1 | The three cards registered and wired: AppModel lanes (child ticket, 試玩, finish hold), board view, renderer, drawing, sounds, 貼紙設定, the parent cards' wells, the 椰子倘 rule; `raceCar` and `fireEngine` with day / sunset / night pictures. Merged via PR #61. | 0.45.0 / 106 (Carter's bump, `103dbc5`) |
| Slice 2 | This ADR and four phase 0 kiosk checklist rows (design §1.7, procedures from the §6.5 UAT). | unchanged |
| Slice 3 | Done on `feat/yeyetong-sticker-slice23`: the celebration polish above, the horn gated on the scene's `horn` and a clip, the release catalog tests (`testBundledCatalogLoadsAndValidates`, `testReleaseCatalogHasEightToTenDistinctScenes`, `testShippedScenesCutValidlyAtEveryCardAndStar`), and scenes 3–10: `redTaxi`, `doubleDecker`, `towTruck`, `iceCreamVan`, `excavator`, `policeCar`, `camperVan` and `recyclingTruck`, each with its three approved pictures (four scenes redrawn), an outline traced from its day picture and engine-authored fallback seeds, in `scenes.json` (ten scenes, 30 pictures, every pair's aligned IoU ≤ 0.82, worst fire engine / camper van 0.819; the draft outlines that stood in for them before their pictures existed were removed). Not done: the optional background plates (0 of 30) and the effect clips (0 of 5); Mac mini build, UAT and N1–N9 for this build. | Carter assigns |

## Consequences

- No new OS escape path: no text input, web view, window, menu or link; the board's touch area excludes the header band and
  the parent corner. App-level kiosk controls remain no substitute for macOS device policy (ADR 0001).
- Oracles that list kinds changed once in Slice 1: 44 kinds, 21 ticket families (11 absent from the default pool), 26
  pen-board headers, 24 special prompt routes per lane (`speakStickerPuzzlePrompt(playtest:)`).
- The release catalog holds the design's ten scenes (30 pictures) since Slice 3; the bag rotates all ten. The built-in
  fallback stays the two first-look scenes (`StickerSceneCatalog.builtIn`, equal to the first two entries of `scenes.json`):
  every displayed title and spoken cheer comes from the loaded catalog, so the fallback only matters when `scenes.json`
  fails to load. The release gate test requires the release file alone to hold 8–10 pairwise distinct scenes and fails if
  a drafts file reappears.
- Measured on the box with the ten scenes (no rule fails): dealing one scene six times running at each card and star,
  0–2 of its 45 returns are cut too much like the last time (centres moved under 45u) for seven scenes, 11 for the
  ice-cream van, 9 for the police car and 15 for the digger, whose 大塊塊 ★ / ★★ and 對號碼 ★ cuts nearly always come
  from its authored seeds (22 of 24 in a sweep of eight cuts per card and star; no other scene needed them); those three
  scenes can look alike on a return. A random tray-fit sweep of 3,312 stickers needed the fallback fit 3 times (the wide
  「10」 badge on a 挑戰版 piece of the ice-cream van or the recycling truck), the known edge case of
  `StickerTrayLayout.fit`; the release test's 690 stickers need it none.
- Version 0.45.0 / 106 (MINOR: new capability). Install for UAT only after Carter's OK; the phase 0 checklist rows are
  pending Mac mini UAT.
