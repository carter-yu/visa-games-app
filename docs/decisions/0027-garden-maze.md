# ADR 0027: 椰子糖車車迷宮 / Coconut Candy's Car Maze (`gardenMaze`)

Date: 2026-12-19
Status: Batch 1 (Slice 0 + Slice 1), Batch 2 (all three car games playable, 0.44.0 / 103) and the UAT round 1 amendment
(three cards, route and theme rotation, forks on 數住兜風; 0.44.1 / 104, see the end) source implementation; Mac mini + TV +
Wacom validation pending

Supersedes, for this one card, `docs/designs/parent-settings-games-catalog.md`'s line "Do not invent playable cards for
these" about 迷宮 maze-lite: Carter asked for the maze on 2026-12-19. The other unbuilt genres (形狀分類, 連點) stay unbuilt.

## Context

The design audit `maze-design-20261219/DESIGN-YEYETONG-MAZE.md` (§0–§F) proposed a four-card garden maze family with a
shared settings panel, built on a new branching pen engine. None of the app's three pen engines (`LineMatchGuidedBoard`,
`ShapeTraceBoard`, `OrientedLineBoard`) supports branches, backing up or dead ends. Carter then approved three 16:9
concept mockups (`maze-design-20261219/mockups/yeyetong-maze-0{1,2,3}-*.png`) and a different card structure.

## Decision

### One card, three car sub-modes

One `ActivityKind`, `.gardenMaze` (raw `gardenMaze`, listed last so no older kind moves), titled 「椰子糖車車迷宮」 /
"Coconut Candy's Car Maze", short label 「車車迷宮」. Inside it, three sub-modes (`GardenMazeSubmode`):

| Sub-mode | Ladder | What the child does |
| --- | --- | --- |
| `carWalk` 車車搵路 | ★ 入門 | Drives 椰子糖's chunky yellow-and-mint toy car through a wide hedge maze (3–5 right-angle turns, one or two short dead ends) to the 花園車房 garden garage or the 魚仔小食 fish treats. |
| `fixRoad` 補條馬路 | ★★ 進階 | An overhead road map has one missing slot and three roads on to 泡泡洗車屋, 魚仔小食檔 and 花園長凳; only one road is whole. Of three chunky non-rotating tiles exactly one completes the road; then the red convertible drives along it. |
| `countDelivery` 數住兜風＋派禮物 | ★★★ 挑戰 | A sky-blue convertible drives an S-curve flower road; stepping stones bloom and are counted aloud (1–5 by default, 1–10 in 迷宮設定, English optional); two or three friends' mailboxes get a gift envelope before the flower arch. |

Why one card instead of the design's four: Parent Settings stays uncluttered (one card, one 試玩, one row of stars); the
card takes one slot in a ticket's random draw instead of four (a four-card family on one star made up about 28.6% of the
draw before the family rule); `ticketGameFamily` is its own family, `"garden-maze"`, so 「唔好連住同一款」 never deals the
maze twice in a row; and the three sub-modes share one settings panel (迷宮設定). What is given up: per-sub-mode stars,
per-sub-mode 試玩 records and per-sub-mode weekly rows. The sub-modes are recorded in each round's facts (`submode`), so
the weekly report can split them later without a schema change.

The card is default-off, needs its own 試玩 before a star (D11), is practice only (`isPracticeOnly`: chance 1, no right
choice, `match_mode: guided`), is generated (`QuestionGeneration.generatedKinds`), uses the pen-board header
(`StatusRoute.lineMatchFamily`) and the 手眼・畫線 weekly area (`.pen`) with no practice family or smooth rule, so no
weekly golden changes. The 未做好 row no longer lists 迷宮.

### Conventions

- **Green start arrow → coral/red goal arrow**, the app's own convention (畫直線・四方's green 起點 and red 終點; 畫直線 ·
  熱身's 「由綠色箭嘴畫去紅色箭嘴」), not the worksheets' red-start / blue-goal. Both arrows point the way the car drives.
- **Practice only, zero deduction.** Hedge bumps, dead ends and wrong tiles never deduct minutes, never start a Think
  Pause, never reset the car. A finished round stamps through `applyEntrySuccess(assisted: false)`; under parent controls
  the finish is held (`ChildFinishHold`) and stamps once on Return.
- **A 4-year-old on a Wacom and a big TV.** Corridor floors ≥ 100u (packs use 106u and 120u), hedges ≥ 20u (28u, 30u);
  the pen takes hold within 90u; lifting the pen never moves the car; a bump is a 6% squash and rebound for 0.3 s.

### The walker and anti-wall-tunnelling (`GardenMazeWalker`)

One pen reducer drives every sub-mode on a corridor graph (`GardenMazeGraph`: nodes on centre lines, edges as sampled
polylines with their own judged half-width). Grid mazes become a node per open cell and an edge per passage; roads become
polylines. Rules, all on the model clock and all practice:

1. The pen counts only through the nearest centre line of the whole graph (the Voronoi rule). A hedge sits on the boundary
   between two corridors, so a pen across it is nearer the other corridor's centre line.
2. That point must be within `leadLimit` (150u) of the car along the graph. Close in space but far along the graph means
   the pen crossed a hedge: a soft bump. Far in both: the car waits (the glow ring and 「椰子糖等緊你」 after 2 s).
3. Each pen event is walked in sub-steps of at most 20u from the last pen point, and the car moves at most `maxStep` (60u)
   per event along the graph. A 400u jump moves the car 60u and never skips a junction or crosses a hedge.
4. Junctions (three or more ways) hold the car until the pen is 30u into one way (stop and choose; the open ways shimmer).
   Corners never stop it. Backing up needs the pen 24u behind (no jitter). The dotted trail is always the route from the
   start to the car, so backing up shortens it. Dead ends are found once each and spoken once.
5. The model keeps only a board that grew from its own (`isSuccessor`: same round, revision and counters never go down,
   found dead ends and visited corridors only grow, an arrival stays). Backing up is allowed.

`GardenMazeWalkerTests` scans every walled neighbour pair of every maze, as written and mirrored, with the pen every 2u
across the hedge, and every crossing over a whole flowerbed block: the car never leaves its cell; a control shows the naive
nearest-corridor rule would cross every hedge. The scanned pairs are cross-checked against the hedges actually drawn.

### Packs (handcrafted, never generated at run time)

`GardenMazePack`: 7 車車搵路 mazes (a 5 × 3 frame of 150u cells and a 6 × 4 frame of 134u cells, both centred on the stage),
5 補條馬路 maps and 4 數住兜風＋派禮物 roads, each valid as written and mirrored (mazes about their frame's centre, road maps
about the map's centre, flower roads about the stage's centre). Each sub-mode never deals one of its last three puzzles
(`GardenMazeRecentPuzzles`, in memory like 貓貓天平's recent targets), and a re-deal of the last item rerolls. Item ids are
`gardenMaze.v1.<walk|fix|count>.<id>.<n|m>[.r10]`. Everything stays under the header, clear of the clock keep-out and the
parent corner (x ≥ 1060, y ≥ 560); the frames exclude no corner cells because gates sit only on rows whose arrow badge
stays above y 560.

### 迷宮設定 (`GardenMazeSettings`, `VisaGames.gardenMazeSettings.v1`)

Enabled sub-modes (default all three; at least one always stays on), 數數範圍 1–5 (default) or 1–10, 英文數數 (default
off). UserDefaults only, decoded field by field (a missing, wrongly typed or unknown value falls back on its own); each
change has its own `config_change` (`gardenMaze_*`) and applies from the next round. The open round keeps its snapshot.

### The playability guard

Every deal, child ticket and 試玩 alike, comes from `GardenMazeSettings.playableSubmodes(in:
GardenMazeSubmode.availableInCurrentBuild)`: the enabled sub-modes whose board this build has (`isImplementedInUI`). In
Batch 1 that was 車車搵路 only: 補條馬路 and 數住兜風＋派禮物 were modelled, packed and tested, 迷宮設定 showed them as
「即將推出（Batch 2）」 with their switches greyed, and a toggle that would leave nothing playable was refused. Batch 2
(0.44.0 / 103) ships both boards and turns the flag on for all three; the guard stays for any future sub-mode, and 迷宮設定
has a 試玩 button on each car game's row (the card's own 試玩 deals what 迷宮設定 deals).

### Batch 2 boards

- **補條馬路** (`GardenMazeFixRoadScene`): an overhead lawn map with sandy roads; the road from the green arrow reaches a
  dashed empty slot; three roads go on to 泡泡洗車屋, 魚仔小食檔 and 花園長凳, two of them closed by a little white picket
  fence. The tray on the right holds three tiles exactly as they would lie (no rotation). Tap first, drag second (12u, 0.6 s,
  as on 貓貓天平): a tap flies the tile into the slot; a drag carries it on the pen at full size, and within 140u the slot glows
  and the roads it would join light up ("hold it over first"); a pen or pointer hovering over a tray tile, before any press,
  lights them up softly too (`onContinuousHover`; it never places a tile); let go within 90u and it snaps in, else it floats
  back with no try counted. The right tile stays, the road lights up once and 「駁好喇！」; a wrong one wobbles in the slot and
  floats back by 1.2 s with 「條路仲未駁得通，試吓第二塊？」 (never a miss), and the right tile placed meanwhile ends that wobble
  at once (the slot is never shown with two tiles). Driving to the empty slot is a dead end with its own line
  (「呢度斷咗，要搵塊路補返！」) and lights up the tray, which also glows after 8 s still. Once fixed, a coral flag marks the place
  (never before, so it never gives the answer) and 椰子糖's red convertible drives on to it.
- **數住兜風＋派禮物** (`GardenMazeCountScene`): a pastel rainbow road from the green arrow to a flower arch with the coral
  arrow under it; round numbered stepping stones (1–5, or 1–10 in 迷宮設定) bloom with a pop and petals as the sky-blue
  convertible reaches each one, and Stampy counts in Cantonese (`number.N.yue`, queued so a fast car never cuts one off; the
  English word follows with 英文數數); paw prints trail behind the car; each friend's mailbox (兔仔, 鴨仔, 松鼠: a roof colour
  and a door sign each, no words) takes its gift when the car pulls up or on a tap near the car, its flag popping up. The
  arrival line is queued after the last number.
- Every drivable road of every puzzle stays at least 90u below the header (`GardenMazeLayout.carHeadroom`), so 椰子糖's head
  is never hidden behind it; three 補條馬路 approach roads and one branch moved down from y 190 / 196 to 212 for this.

### Visual direction

The hydrangea storybook garden of 貓貓天平 (style 1): `CatBalanceDrawing.pictureBook` behind the maze, green hedges with
lavender flowers and the `#3A2718` ink outline, a cream road with a glowing dotted trail, pastel props. 椰子糖 rides in a
vector toy car and is the photo sticker already in the app, `Resources/CatBalance/cat-centre-butterfly-clean-sticker.png`
(read from the CatBalance folder, never copied; a vector cat is drawn if it is missing). States are puppeteered without
distorting the photo: a wave before the first move, a wiggle while driving, a curious tilt and 6% squash on a bump or a
dead end, a shimmer at junctions, and at the goal the car drives out past the coral arrow to the garage or the fish
treats, then a hop with petals. Stampy reads the lines in the header (撳一下再聽); narration goes through
`SystemSpeechPrompt` (queued, so a recorded `Resources/Voice/gardenMaze.*.m4a` clip wins once there is one), so it follows
the parent's 旁白音量 like every other line.

### Gentle hints (`GardenMazeCoach`, pure functions of the walker on the model clock)

The car resting 0.4 s at a junction makes its untried ways shimmer; 8 s without a move shows ghost dots along the next
280u of the one way to the goal (from inside a dead end they lead back out, never deeper in); 20 s without a move says
the round's line again, once per quiet stretch; the pen away from the car for 2 s during a stroke shows a glow ring and
says 「椰子糖等緊你」. A start on the goal, a dead end found and the arrival each have a line; any one line is said at most
once in 8 s. The stamp follows the arrival by 2.2 s, after the finish drive and the cheer. None of it is ever a miss.

### Phased delivery

| Batch | Scope | Version |
| --- | --- | --- |
| Batch 1 (Slice 0) | VisaCore: graph, walker, all three sub-modes' models, packs and board rules, settings and store, copy, tests. | unchanged |
| Batch 1 (Slice 1) | `.gardenMaze` registered; 車車搵路 playable (`GardenMazeBoardView`, car and character drawing); the parent card's 16:9 well art; `ParentGardenMazeSettingsView`; AppModel lanes, finish hold, records. | unchanged (0.43.9 / 102, by Carter's batch plan) |
| Batch 2 (Slices 2–3) | Interactive 補條馬路 (tray: tap first, drag second, magnetic snap, preview, wobble back) and 數住兜風＋派禮物 (counting voice, gifts, arch) boards plugged into `GardenMazeBoardView`'s sub-mode switch; `isImplementedInUI` on for all three; a 試玩 per car game in 迷宮設定. Done (this branch). | 0.44.0 / 103 |
| UAT round 1 | Three cards (`gardenMazeCarWalk`, `gardenMazeFixRoad`, `gardenMazeCountDelivery`) with their own stars, 試玩 and well art; ★ / ★★ / ★★★ route banks (15 + 12 + 12) dealt from saved decks; six garden themes; forks on 數住兜風; the start arrow clear of the car; the old card's data carried over (see the amendment). Done (this branch). | 0.44.1 / 104 |
| Pronunciation fixes | Spoken only: 椰子糖 → 椰子倘 on `gardenMaze.*` keys (tong2); 片 → 覑 on `play.pickVideo` and `play.emptyAllowlist` (pin2). Screen text unchanged. | 0.44.2 / 105 |

## Consequences

- No new OS escape path: no text input, no window, no web view, no menu; the board's touch area excludes the header band and
  the parent corner. App-level kiosk controls remain no substitute for macOS device policy (ADR 0001).
- Oracles that list kinds change once (39 kinds, 36 playable, 20 ticket families); the frozen prompt matrix gains one
  special route per lane (`speakGardenMazePrompt(playtest:)`).
- Batch 1 did not bump the version (it read 0.43.9 / 102); Batch 2 is 0.44.0 / 103 (MINOR: new capability). Install for
  UAT only after Carter's OK.

## Amendment: UAT round 1 (0.44.1 / 104, 2026-12-20)

Carter tested 0.44.0 / 103 on the Mac mini with Cedric (4). 車車搵路 and 補條馬路 play well (their interaction is kept as it
was). All three games needed far more variety: routes must differ play to play, and the scenery should change. 數住兜風＋派禮物
(one unbranched S-road) was too easy and too close to the line games. And the one card could not give the three car games
their own stars or switch them on and off one by one. This amendment supersedes, above: "One card, three car sub-modes",
the playability guard, 迷宮設定's car game switches and 數數範圍, the recent-3 rule, and the start arrow's place on the open
roads. Everything else stands.

### Three cards

- `ActivityKind.gardenMazeCarWalk` 椰子糖車車搵路, `.gardenMazeFixRoad` 椰子糖補條馬路 and `.gardenMazeCountDelivery`
  椰子糖數住兜風 (raw values listed last, so no older kind moves; after 貓貓天平 in the parent grid). Each is default-off, needs
  its own 試玩 before a star (a 試玩 unlocks only its own card), and has its own stars. The stars are the card's on/off (every
  star off: 唔會出現) and its difficulty: the ticket's stars pick the card's ★ / ★★ / ★★★ bank, as on every generated card,
  and the 試玩 walks ★ → ★★ → ★★★.
- As with the six 貓貓天平 cards, the three are one ticket family (`garden-maze`: a ticket never deals two maze rounds in a
  row while another family is eligible), share 迷宮設定, one board view and one AppModel extension.
- Each card has its own parent card art: the hedge maze with the yellow car, the broken road with its tray of tiles, the
  forked number road with the blue car (drawn with the board's own pieces; no size of their own in the 16:9 well).
- 迷宮設定 keeps only 英文數數, lists what each star deals on each card and says the cards are switched on their stars.
  數數範圍 is superseded by the stars (★ counts to 5, ★★ to 6 or 7, ★★★ to 8 or 10).
- `GardenMazeSubmode` stays as the car game a card plays (`ActivityKind.gardenMazeSubmode`, `GardenMazeSubmode.kind`);
  records keep their `submode` field. What the one card gave up (per-game stars, 試玩 records, weekly rows) is back.

### The old card's saved data (`GardenMazeLegacy`)

"gardenMaze" decodes as no kind. Its saved stars go to each car game the old 迷宮設定 had on (one turned off starts with no
star; a card's own entry wins; unreadable settings mean all three); its 試玩 date unlocks all three (a card's own record
wins); 迷宮設定 keeps 英文數數 from the old payload (same key, field by field); old performance records stay in 手眼・畫線 with
the maze's weekly words. At launch `GardenMazeLegacy.migrate` rewrites the star assignment and the 試玩 record once in the
new names (logged; a second launch finds nothing to rewrite).

### Route banks and rotation

- 車車搵路: 15 mazes. ★: the 5 × 3 frame, 3–4 turns, one or two dead ends. ★★: the 6 × 4 frame, 3–5 turns, two dead ends.
  ★★★: the 6 × 4 frame, 5–8 turns, two or three dead ends up to three cells deep, a way of at least 11 cells. Two mazes start
  and finish on the same side. Two new goal props: 雪糕車 (an ice-cream van) and 野餐墊 (a picnic blanket).
- 補條馬路: 12 maps. ★: neither wrong tile meets the road from the car. ★★: one does. ★★★: all three do, and only the road
  without a fence is right. Across the bank the road comes into the slot from every side.
- 數住兜風: 12 forked routes (below).
- `GardenMazeHistory` (UserDefaults `VisaGames.gardenMazeHistory.v1`) replaces the in-memory recent-3: a deck per card and
  star deals every route of the bank once before any comes back, never the same route twice in a row (also across a deck's
  end and a relaunch); the six themes go round the same way across the three cards, never twice in a row.
- Item ids are `gardenMaze.v2.<walk|fix|count>.<route>.<n|m>`; the theme is a deal fact and a result field.

### Six garden themes (`GardenMazeTheme`)

陽光花園, 繡球草地 (0.44.0's look), 海邊公園, 秋日楓葉徑, 櫻花小路 and 黃昏燈籠園. A theme changes the sky, hills, hedges,
florets, the flowerbed and roadside accents (sunflowers, hydrangeas, shells, maple bushes, blossom trees, lanterns), the
補條馬路 lawn and sand, the rainbow road's bands and the car's trim and seat. The ink outlines, the cream roads, the arrows and
椰子糖 stay. Tests keep the ink at least 7:1 on every road surface and 4.5:1 on the rainbow, and corridors at least 1.5:1
against the hedges. The header capsule names the theme. Nothing is drawn in the parent corner.

### 數住兜風: forks and number steering

- The main road runs from the green arrow to the flower arch through 2 forks (★), 3 (★★) or 4 (★★★, one or two of them
  three-way). At each fork the right way's first stone, 96u down it, shows the next number. Each wrong lane (110–145u, a dead
  end ending in a nook: pond, flowerbed, fence or mushrooms) shows another number: never the next one, nor the one just
  counted. Stones are coloured by their number, so a colour never gives the answer.
- The car stops at a fork (its ways shimmer alike) and Stampy asks 「（n − 1）之後係幾號呀？揀啱條路！」 once per fork, queued
  after the number. At a wrong lane's stone: a soft bump (6% for 0.3 s), 椰子糖's curious look, 「呢個係 X 號，我哋搵緊 Y
  號呀！揸返去路口睇吓！」, the stone shakes (it never blooms) and dots glow back to the fork with a ring on the junction. Never
  a miss, never a reset; a pen lift keeps the car. Back on the right way the number blooms and is counted aloud. A second
  visit to the lane counts again.
- Records: `forks_reached`, `forks_total`, `wrong_turns`.
- Geometry rules (tests, as written and mirrored): a fork's ways at least 70° apart; two points far apart along the roads
  (≥ 260u) at least 150u apart in a straight line (130u when one is on a lane); stones apart; houses clear of every road and
  stone; everything clear of the header, clock and parent corner; headroom on every road.

### The start arrow

On the open roads (補條馬路, 數住兜風) the green arrow now stands `GardenMazeLayout.startBadgeGap` behind the start along the
road (badge radius 38 + the car's rear reach 58 + 8 = 104u; 0.44.0 put it 62u behind, under the waiting car's rear).
補條馬路's starts moved from x 130 / 140 to x 170 to keep the arrow on the stage. 車車搵路's arrows already cleared the car.

### Consequences of the amendment

- 41 kinds, 38 playable; 20 ticket families (the three cards are one); the frozen prompt matrix has 21 special routes per lane.
- No new OS escape path: no text input, no web view, no window or menu. App-level kiosk controls remain no substitute for
  macOS device policy (ADR 0001).
- Version 0.44.1 / 104 (Carter's numbering for UAT round 1). Mac mini, TV and Wacom checks are pending (phase 0 checklist).

## Amendment: pronunciation fixes (0.44.2 / 105, 2026-12-21)

Carter's Mac mini UAT of 0.44.1 / 104 found the game logic right but the pronunciation of 椰子糖 and 揀片睇 wrong.
The system voice (Sinji) reads the shown characters; `CantoneseSpeech.spoken(_:key:)` now hands it homophones that
read as Carter asked, as 喎 → 禍 and 貓貓天平's 重 → 緟 already do:

- 椰子糖: 「糖」 takes the colloquial changed tone tong2 (as 倘 / 躺 / 淌). Keys `gardenMaze.*` speak 椰子倘.
- 揀片睇 / 未有片睇: 「片」 is pin2. `play.pickVideo` and `play.emptyAllowlist` speak 覑 (Carter confirmed clip q01 「揀覑睇！」).

Only the spoken string changes; the screen, the prompt keys and recorded clips keep 椰子糖 and 片. Mac mini listening
check of the built 0.44.2 is pending (phase 0 checklist).
