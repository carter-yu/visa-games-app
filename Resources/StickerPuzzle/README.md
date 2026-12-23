# 椰子糖貼紙拼圖 scene pictures (Sticker Puzzle, Slice 1)

The two first-look scenes of 椰子糖貼紙拼圖, `raceCar` 椰子糖揸跑車 and `fireEngine` 消防車出動 (Carter's decision 6 of
2026-12-23), each in three background variants that share one subject geometry (decision 3), so the one outline in
`scenes.json` fits every variant. 椰子糖 is drawn into each picture in the storybook style (decision 4), so she is part of
the cut stickers. `StickerPuzzleBoardView` draws them: the whole picture on the board, a faint watermark of it in every
empty space, and every sticker cut from the same picture. `scripts/bundle.sh` copies this folder to
`Contents/Resources/StickerPuzzle/` and fails if `scenes.json` is missing.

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
  rule (`CLAUDE-ARCHITECTURE-DESIGN.md` §2.1: no eyes in windscreens) asks to avoid: flagged for Carter's review.
- Checked with the outline drawn over every variant: the traced outline holds the vehicle and 椰子糖 in all six pictures,
  and 椰子糖's face disc sits on her face.

## Missing files

A missing picture draws plain pastel pieces with the same numbers, and the round still plays. A missing or broken
`scenes.json` falls back to the built-in scenes (logged). Optional effect clips `sfx-peel.m4a`, `sfx-stick.m4a`,
`sfx-wobble.m4a`, `sfx-tada.m4a` and `sfx-horn.m4a` would be copied too; none ship yet, so the board uses built-in macOS
sounds (and no sound for a wrong space).
