#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
swift build -c release --product VisaGames
bundle=".build/Visa Games.app"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources/Vehicles" "$bundle/Contents/Resources/Props" \
  "$bundle/Contents/Resources/Fonts"
cp .build/release/VisaGames "$bundle/Contents/MacOS/VisaGames"
cp Resources/Info.plist "$bundle/Contents/Info.plist"
mkdir -p "$bundle/Contents/Resources/LetterTap"
cp Resources/LetterTap/starter-bank.json "$bundle/Contents/Resources/LetterTap/starter-bank.json"
# Hanzi H0 data pack (HanziPack.loadBundled; no game reads it before H1).
mkdir -p "$bundle/Contents/Resources/HanziTap"
cp Resources/HanziTap/hanzi-pack.json "$bundle/Contents/Resources/HanziTap/hanzi-pack.json"
# Stampy app icon (CFBundleIconFile = AppIcon).
if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$bundle/Contents/Resources/AppIcon.icns"
fi
# Illustrated vehicle heroes (all child-visible kinds) + soft world props.
if [ -d Resources/Vehicles ]; then
  cp Resources/Vehicles/*.png "$bundle/Contents/Resources/Vehicles/" 2>/dev/null || true
fi
if [ -d Resources/Props ]; then
  cp Resources/Props/*.png "$bundle/Contents/Resources/Props/" 2>/dev/null || true
fi
# 0.43.0 貓貓天平: the clean cat stickers (the board draws a paw block if one is missing).
if [ -d Resources/CatBalance ]; then
  mkdir -p "$bundle/Contents/Resources/CatBalance"
  cp Resources/CatBalance/*.png "$bundle/Contents/Resources/CatBalance/" 2>/dev/null || true
fi
# 椰子糖貼紙拼圖: the scene pictures and their outlines. The outline file is required: a missing scenes.json fails the
# bundle. A missing picture only draws plain pastel pieces (the game still plays); effect clips are optional.
mkdir -p "$bundle/Contents/Resources/StickerPuzzle"
cp Resources/StickerPuzzle/scenes.json "$bundle/Contents/Resources/StickerPuzzle/scenes.json"
cp Resources/StickerPuzzle/*.jpg "$bundle/Contents/Resources/StickerPuzzle/" 2>/dev/null || true
cp Resources/StickerPuzzle/*.m4a "$bundle/Contents/Resources/StickerPuzzle/" 2>/dev/null || true
# v0.28.0 recorded voice clips (optional; the system voice speaks any key without a clip).
if [ -d Resources/Voice ]; then
  mkdir -p "$bundle/Contents/Resources/Voice"
  cp Resources/Voice/*.m4a "$bundle/Contents/Resources/Voice/" 2>/dev/null || true
fi
# Canvas fonts (SIL OFL 1.1) travel with their licence files; a missing font fails the bundle.
cp Resources/Fonts/*.ttf Resources/Fonts/OFL-*.txt "$bundle/Contents/Resources/Fonts/"
codesign --force --sign - "$bundle"
printf '%s\n' "Built $bundle"
