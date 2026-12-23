# 椰子糖貼紙拼圖 scene pictures (Sticker Puzzle)

The two first-look scenes of 椰子糖貼紙拼圖, `raceCar` 椰子糖揸跑車 and `fireEngine` 消防車出動 (Carter's decision 6 of
2026-12-23), each in three background variants that share one subject geometry (decision 3), so the one outline in
`scenes.json` fits every variant. 椰子糖 is drawn into each picture in the storybook style (decision 4), so she is part of
the cut stickers. `StickerPuzzleBoardView` draws them: the whole picture on the board, a faint watermark of it in every
empty space, and every sticker cut from the same picture. `scripts/bundle.sh` copies this folder to
`Contents/Resources/StickerPuzzle/` and fails if `scenes.json` is missing. ADR 0028 records the design.

| File | Scene · variant | Pixels |
| --- | --- | --- |
| `scenes.json` | Schema `visagames.stickerPuzzle.scenes.v1`: both scenes, their outlines, 椰子糖's face, fallback seeds for 5–10 pieces, celebration cues and variants | — |
| `sticker-raceCar-day.jpg` | 椰子糖揸跑車 · day | 3200 × 1800 |
| `sticker-raceCar-sunset.jpg` | 椰子糖揸跑車 · sunset | 3200 × 1800 |
| `sticker-raceCar-night.jpg` | 椰子糖揸跑車 · night | 3200 × 1800 |
| `sticker-fireEngine-day.jpg` | 消防車出動 · day | 3200 × 1800 |
| `sticker-fireEngine-sunset.jpg` | 消防車出動 · sunset | 3200 × 1800 |
| `sticker-fireEngine-night.jpg` | 消防車出動 · night | 3200 × 1800 |

## Provenance

- Pictures: supplied pre-generated for Slice 1 on 2026-12-23 as baseline sRGB JPEG (no ICC profile), 3200 × 1800, about
  0.9–1.2 MB each. The tool, prompt and licence that produced them are not recorded in this repository; Carter to confirm
  them before release.
- Outlines: traced for the sticker puzzle prototype on 2026-12-22 (`sticker-puzzle-design-20261222/work/silhouettes.py`,
  normalized to 5 decimals). `scenes.json` holds exactly the geometry of `StickerSceneCatalog.builtIn`; the sticker
  catalog tests check that, and that every picture named here ships.
- Each scene's `credits` line in `scenes.json` repeats this provenance.

## Art check (2026-12-23, by eye at full size)

- No lettering, logos, liveries or third-party characters. The race car's grandstand flags are plain colours; 椰子糖's
  helmet badge is a generic emblem.
- The race car's face sits on its bonnet and lamps. The fire engine's eyes sit in its windscreen, which the design's art
  rule (`CLAUDE-ARCHITECTURE-DESIGN.md` §2.1: no eyes in windscreens) asks to avoid; Carter approved the six pictures as
  they are, so they stay.
- Checked with the outline drawn over every variant: the traced outline holds the vehicle and 椰子糖 in all six pictures,
  and 椰子糖's face disc sits on her face.

## Not made yet (Slice 3, 2026-12-24)

### Scenes 3–10: 24 pictures

The design has ten scenes (§2.1). These eight have no pictures, so they are not in `scenes.json` and the app never deals
them; the two scenes above take turns. No placeholder picture ships for any of them.

| Scene | 中文 | Missing pictures (3200 × 1800 baseline sRGB JPEG, one subject geometry) |
| --- | --- | --- |
| `redTaxi` | 香港紅的士 | `sticker-redTaxi-day.jpg`, `sticker-redTaxi-sunset.jpg`, `sticker-redTaxi-night.jpg` |
| `doubleDecker` | 雙層巴士 | `sticker-doubleDecker-day.jpg`, `sticker-doubleDecker-sunset.jpg`, `sticker-doubleDecker-night.jpg` |
| `towTruck` | 拖車救援 | `sticker-towTruck-day.jpg`, `sticker-towTruck-sunset.jpg`, `sticker-towTruck-night.jpg` |
| `iceCreamVan` | 雪糕車 | `sticker-iceCreamVan-day.jpg`, `sticker-iceCreamVan-sunset.jpg`, `sticker-iceCreamVan-night.jpg` |
| `excavator` | 鉤機開工 | `sticker-excavator-day.jpg`, `sticker-excavator-sunset.jpg`, `sticker-excavator-night.jpg` |
| `policeCar` | 警車巡邏 | `sticker-policeCar-day.jpg`, `sticker-policeCar-sunset.jpg`, `sticker-policeCar-night.jpg` |
| `camperVan` | 露營車 | `sticker-camperVan-day.jpg`, `sticker-camperVan-sunset.jpg`, `sticker-camperVan-night.jpg` |
| `recyclingTruck` | 環保回收車 | `sticker-recyclingTruck-day.jpg`, `sticker-recyclingTruck-sunset.jpg`, `sticker-recyclingTruck-night.jpg` |

Their outlines exist only as drafts in `Tests/VisaCoreTests/Fixtures/sticker-puzzle/scenes-awaiting-art.json` (same
schema, never bundled): drawn on 2026-12-24 from rounded rectangles, discs and bars to each scene's silhouette signature
in the design (§2.1), opened with a 38-unit disc (the catalog's 18u thickness rule is 34.6 units), traced with contourpy
and simplified (Douglas–Peucker, 0.8 units); not traced from any picture. Their fallback seeds were authored with the
VisaCore engine (the relaxed seeds of a valid cut, rounded to 4 decimals, re-validated under every recipe of that count).
Tools: `make_draft_outlines.py`, `author/main.swift` and `format_fixture.py` in
`visa-games-sessions/sticker-puzzle-slice23-20261224/work/`. The sticker catalog tests check that the ten outlines pass
every catalog rule together (every pair's aligned IoU ≤ 0.82), that the drafts cut validly at every card and star, and
that none of their 24 pictures exists.

When a scene's pictures are made: draw original storybook art (rules below) in three variants from one layered source,
trace the outline from the picture's subject layer (the art decides the outline; the draft is only a brief), re-author
the fallback seeds, move the entry from the drafts file into `scenes.json` with its credits, list the files above, and run
`scripts/test.sh`.

Art rules for the new scenes: original vehicles and 椰子糖 only, ink outline and soft colours as in the first two scenes;
no eyes in windscreens (a face on the grille is fine); no logos, real liveries (taxi companies, bus operators, ice-cream
brands, police insignia), lettering, commercial sticker-book art or third-party characters. Record the tool, prompt or
artist and the licence here and in each scene's `credits`.

### Background plates: none of 30

No variant names a plate (`sticker-<scene>-<variant>-plate.jpg`: the scene without its subject), for the two shipped
scenes or the eight drafts. Without a plate the finished subject does the 3% squash-hop over the cream page instead of
the 40u drive along `driveOff`; a plate named in `scenes.json` but missing from the bundle falls back the same way (logged).

### Effect clips: none of 5

`sfx-peel.m4a`, `sfx-stick.m4a`, `sfx-wobble.m4a`, `sfx-tada.m4a` and `sfx-horn.m4a` would be copied by
`scripts/bundle.sh`; none ships, so the board uses the built-in sounds: peel → Pop, stick → Glass, wobble → none (never the
app's wrong-answer Tink), ta-da → Hero, and no horn (there is no built-in horn; with a clip the horn beeps at 0.7 and 1.0 s
for scenes whose `celebration.horn` is true).

## Missing files at run time

A missing picture draws plain pastel pieces with the same numbers, and the round still plays. A missing or broken
`scenes.json` falls back to the built-in scenes (logged).
