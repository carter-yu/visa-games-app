# 椰子糖貼紙拼圖 scene pictures (Sticker Puzzle)

The ten scenes of 椰子糖貼紙拼圖 (design §2.1), each in three background variants (day, sunset, night) that share one
subject geometry (Carter's decision 3 of 2026-12-23), so the one outline in `scenes.json` fits every variant. The first
two, `raceCar` 椰子糖揸跑車 and `fireEngine` 消防車出動, shipped first (decision 6); the other eight joined on 2026-12-24
(Slice 3). 椰子糖 is drawn into each picture in the storybook style (decision 4), so she is part of the cut stickers.
`StickerPuzzleBoardView` draws them: the whole picture on the board, a faint watermark of it in every empty space, and
every sticker cut from the same picture. `scripts/bundle.sh` copies this folder to `Contents/Resources/StickerPuzzle/` and
fails if `scenes.json` is missing. ADR 0028 records the design.

| Scene | 中文 | Outline | Pictures |
| --- | --- | --- | --- |
| `raceCar` | 椰子糖揸跑車 | 76 points, traced 2026-12-22 (prototype) | supplied 2026-12-23 |
| `fireEngine` | 消防車出動 | 74 points, traced 2026-12-22 (prototype) | supplied 2026-12-23 |
| `redTaxi` | 香港紅的士 | 163 points, traced 2026-12-24 from the day picture | generated and approved 2026-12-24 |
| `doubleDecker` | 雙層巴士 | 166 points, traced 2026-12-24 from the day picture | generated and approved 2026-12-24 |
| `towTruck` | 拖車救援 | 157 points, traced 2026-12-24 from the day picture (boom arm and hook left in the picture) | generated and approved 2026-12-24 |
| `iceCreamVan` | 雪糕車 | 158 points, traced 2026-12-24 from the day picture | redrawn and approved 2026-12-24 |
| `excavator` | 鉤機開工 | 169 points, traced 2026-12-24 from the day picture | redrawn and approved 2026-12-24 |
| `policeCar` | 警車巡邏 | 156 points, traced 2026-12-24 from the day picture | redrawn and approved 2026-12-24 |
| `camperVan` | 露營車 | 150 points, traced 2026-12-24 from the day picture | generated and approved 2026-12-24 |
| `recyclingTruck` | 環保回收車 | 166 points, traced 2026-12-24 from the day picture | redrawn and approved 2026-12-24 |

| File | Scene · variant | Pixels |
| --- | --- | --- |
| `scenes.json` | Schema `visagames.stickerPuzzle.scenes.v1`: the ten scenes, their outlines, 椰子糖's face, fallback seeds for 5–10 pieces, celebration cues and variants | — |
| `sticker-raceCar-day.jpg` | 椰子糖揸跑車 · day | 3200 × 1800 |
| `sticker-raceCar-sunset.jpg` | 椰子糖揸跑車 · sunset | 3200 × 1800 |
| `sticker-raceCar-night.jpg` | 椰子糖揸跑車 · night | 3200 × 1800 |
| `sticker-fireEngine-day.jpg` | 消防車出動 · day | 3200 × 1800 |
| `sticker-fireEngine-sunset.jpg` | 消防車出動 · sunset | 3200 × 1800 |
| `sticker-fireEngine-night.jpg` | 消防車出動 · night | 3200 × 1800 |
| `sticker-redTaxi-day.jpg` | 香港紅的士 · day | 3200 × 1800 |
| `sticker-redTaxi-sunset.jpg` | 香港紅的士 · sunset | 3200 × 1800 |
| `sticker-redTaxi-night.jpg` | 香港紅的士 · night | 3200 × 1800 |
| `sticker-doubleDecker-day.jpg` | 雙層巴士 · day | 3200 × 1800 |
| `sticker-doubleDecker-sunset.jpg` | 雙層巴士 · sunset | 3200 × 1800 |
| `sticker-doubleDecker-night.jpg` | 雙層巴士 · night | 3200 × 1800 |
| `sticker-towTruck-day.jpg` | 拖車救援 · day | 3200 × 1800 |
| `sticker-towTruck-sunset.jpg` | 拖車救援 · sunset | 3200 × 1800 |
| `sticker-towTruck-night.jpg` | 拖車救援 · night | 3200 × 1800 |
| `sticker-iceCreamVan-day.jpg` | 雪糕車 · day | 3200 × 1800 |
| `sticker-iceCreamVan-sunset.jpg` | 雪糕車 · sunset | 3200 × 1800 |
| `sticker-iceCreamVan-night.jpg` | 雪糕車 · night | 3200 × 1800 |
| `sticker-excavator-day.jpg` | 鉤機開工 · day | 3200 × 1800 |
| `sticker-excavator-sunset.jpg` | 鉤機開工 · sunset | 3200 × 1800 |
| `sticker-excavator-night.jpg` | 鉤機開工 · night | 3200 × 1800 |
| `sticker-policeCar-day.jpg` | 警車巡邏 · day | 3200 × 1800 |
| `sticker-policeCar-sunset.jpg` | 警車巡邏 · sunset | 3200 × 1800 |
| `sticker-policeCar-night.jpg` | 警車巡邏 · night | 3200 × 1800 |
| `sticker-camperVan-day.jpg` | 露營車 · day | 3200 × 1800 |
| `sticker-camperVan-sunset.jpg` | 露營車 · sunset | 3200 × 1800 |
| `sticker-camperVan-night.jpg` | 露營車 · night | 3200 × 1800 |
| `sticker-recyclingTruck-day.jpg` | 環保回收車 · day | 3200 × 1800 |
| `sticker-recyclingTruck-sunset.jpg` | 環保回收車 · sunset | 3200 × 1800 |
| `sticker-recyclingTruck-night.jpg` | 環保回收車 · night | 3200 × 1800 |

All 30 pictures: baseline sRGB JPEG, 3200 × 1800, no ICC profile, 4:4:4.

`scenes.json`'s first two scenes hold exactly the geometry of `StickerSceneCatalog.builtIn` (the fallback when the file is
missing or broken); the other eight are only in `scenes.json`. The sticker catalog tests check that, every catalog rule
over the ten (every pair's aligned IoU ≤ 0.82), and that every picture named here ships.

## Provenance

### `raceCar` and `fireEngine` (Slice 1)

- Pictures: supplied pre-generated for Slice 1 on 2026-12-23 as baseline sRGB JPEG (no ICC profile), 3200 × 1800, about
  0.9–1.2 MB each. The tool, prompt and licence that produced them are not recorded in this repository; Carter to confirm
  them before release.
- Outlines: traced for the sticker puzzle prototype on 2026-12-22 (`sticker-puzzle-design-20261222/work/silhouettes.py`,
  normalized to 5 decimals).

### Scenes 3–10 (Slice 3)

- Pictures: generated with the Grok Bot image generation tool on 2026-12-24, using the approved `raceCar` and
  `fireEngine` pictures as style and lighting references. Each scene's sunset and night pictures were relit from its day
  picture; they were not exported from one layered source. `iceCreamVan`, `recyclingTruck`, `policeCar` and `excavator`
  were redrawn on 2026-12-24, replacing their first pictures, whose outlines were too alike for the catalog's 0.82 rule
  (fire engine / recycling truck 0.887) and whose digger arm was too thin to cut. Carter Yu approved all 24 pictures on
  2026-12-24 (a first taxi with lettering was discarded before that and does not ship). Drawn at 1280 × 720, upscaled to
  3200 × 1800 in one resampling step (Lanczos; the four redrawn night pictures through their perspective correction,
  bicubic) and saved as baseline sRGB JPEG with no ICC profile: 4:4:4, IJG quality 88 like the first six, or for a darker
  night picture the lowest quality from 89 to 93 that keeps it at 0.9 MB or more; 0.90–1.20 MB each. The drafts' C2PA
  metadata segment is not carried over.
- Alignment: because the variants were relit, not layered, each sunset and night picture was measured against its own
  day picture at the subject (edge maps inside the traced outline, at 1280 × 720: phase correlation and edge correlation
  over the whole subject and over 128-pixel tiles) and corrected in its upscaling step; the strip a correction exposes at
  the frame's edge repeats the edge pixels, and the subject is never cropped.
  - `redTaxi`, `doubleDecker`, `towTruck`, `camperVan`: every sunset and night picture sat 0.19–0.67 px off its day
    picture and was stretched 0.03–0.40% (mostly vertically), up to 1.75 px out at the wheels; corrected by a stretch
    about the frame's centre plus a shift (exposed strip at most 1.9 px at 1280 × 720, nothing cropped). Measured again on
    the shipped files: within 0.04 px of the day picture over the whole subject and within 0.06 px at its top and bottom.
  - `iceCreamVan`, `recyclingTruck`, `policeCar`, `excavator` (redrawn): each sunset was stretched 0.02–0.68% and shifted
    0.6–1.1 px, corrected the same way (now within 0.02 px over the whole subject, 0.06 px at its top and bottom). Each
    night picture was drawn smaller (1.3–9.6% across, 0.6–6.6% down; the police car's about 10%) and very slightly in
    perspective, so it takes a perspective correction (a homography fitted to the subject's outline edge, which is what one
    outline for all three pictures needs). Enlarging a night picture to the day picture's size moves a strip of its
    scenery out of the frame: at most 19 / 11 / 9 px (left / right / bottom, at 1280 × 720) for the ice-cream van, 15 / 5 / 7
    for the digger, 32 / 19 / 13 and 5 at the top for the recycling truck, 51 / 77 / 15 and 42 at the top for the police
    car. On the shipped night pictures the subject's edge sits on the outline (the police car's front, which was 7 units
    out after a fit to interior detail, is now within 4); inside the outline the redrawn night detail stays as drawn, about
    3 px off the day picture's on the police car, and 椰子糖's face disc and the headlights still sit on her face and the
    lamps.
- Outlines: traced on 2026-12-24 from the approved day pictures (at 1600 × 900, the scene's units): a rough outline read
  off a grid by eye (for the four redrawn scenes starting from the outlines pre-checked when they were drawn), snapped to
  the subject's edge (colour edges along the outline's normal, one closed dynamic-programming path), pushed out 1.5 units
  so the ink line stays on the sticker, opened with a 36-unit disc (the catalog's 18u rule is 34.6 units) so thinner parts
  stay in the picture, then contoured and simplified to 150–169 points. Left in the picture as too thin for a sticker:
  mirrors on stalks, the camper van's awning poles and the canopy's thin outer tip (the outline takes the canopy to 175
  units from the picture's left edge, which also keeps the camper van / fire engine pair at 0.819, under 0.82), and, by
  Carter's decision of 2026-12-24, the tow truck's boom arm and hook (no valid cut exists with them; they stay in the
  background picture and do not hop with the finished picture). The police car's light bar ends are kept in its outline.
  椰子糖's face disc sits on her face. Checked with the outline, the face disc and the headlights drawn over all 24
  pictures.
- Fallback seeds: authored with the VisaCore engine (the relaxed seeds of a valid cut under each count's strictest
  recipe, rounded to 4 decimals, re-validated under every recipe of that count, the face kept where a recipe keeps it).
- Tools (outside the repository): `visa-games-sessions/sticker-puzzle-slice3-art-20261224/work/` (`convert.py`,
  `align2.py` and `alignment-log.md`, `trace.py`) and `visa-games-sessions/sticker-puzzle-slice3-art-final-20261224/work/`
  (`align3.py`, `edgehomog.py`, `convert2.py`, `alignment-redraw4.log`, `scenes_trace.py`, `author/main.swift`,
  `format_scenes.py`).

Each scene's `credits` line in `scenes.json` repeats its provenance.

## Art check (by eye at full size)

- 2026-12-23, `raceCar` and `fireEngine`: no lettering, logos, liveries or third-party characters. The race car's
  grandstand flags are plain colours; 椰子糖's helmet badge is a generic emblem. The race car's face sits on its bonnet
  and lamps. The fire engine's eyes sit in its windscreen, which the design's art rule (`CLAUDE-ARCHITECTURE-DESIGN.md`
  §2.1: no eyes in windscreens) asks to avoid; Carter approved the six pictures as they are, so they stay.
- 2026-12-24, scenes 3–10 (the four redrawn scenes checked again on their redrawn pictures): no lettering, logos or
  third-party characters seen; the taxi's roof sign and the bus's destination blind are blank, the police car carries no
  crest, words or numbers, and the recycling truck's bin no symbol. Every vehicle face (eyes and a smile, or a smile
  alone) sits on the front below the windscreen, none in a windscreen; the digger has no face.

## Not made yet

### Background plates: none of 30

No variant names a plate (`sticker-<scene>-<variant>-plate.jpg`: the scene without its subject). Without a plate the
finished subject does the 3% squash-hop over the cream page instead of the 40u drive along `driveOff`; a plate named in
`scenes.json` but missing from the bundle falls back the same way (logged).

### Effect clips: none of 5

`sfx-peel.m4a`, `sfx-stick.m4a`, `sfx-wobble.m4a`, `sfx-tada.m4a` and `sfx-horn.m4a` would be copied by
`scripts/bundle.sh`; none ships, so the board uses the built-in sounds: peel → Pop, stick → Glass, wobble → none (never the
app's wrong-answer Tink), ta-da → Hero, and no horn (there is no built-in horn; with a clip the horn beeps at 0.7 and 1.0 s
for scenes whose `celebration.horn` is true).

### Mac mini

No Mac mini UAT of these pictures yet (the four sticker rows of `docs/phase-0-kiosk-checklist.md` are pending), and the
N1–N9 target observations have not been repeated for this build.

## Missing files at run time

A missing picture draws plain pastel pieces with the same numbers, and the round still plays. A missing or broken
`scenes.json` falls back to the built-in scenes, `raceCar` and `fireEngine` (logged).
