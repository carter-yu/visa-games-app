# ADR 0019 — English letter family: Find & write

Status: Proposed. v0.33.0 / build 68 on `feat/letter-tap-L3-tapLetterWrite-ui`, based on main `e936b57`. Mac mini build and household UAT are pending.

## Decision

- `tapLetterWrite` is the separate, default-off ★★ card. The child finds both letter cards and flips their words before the board transitions to writing the same lowercase letter. A completed trace precedes the stamp and visa handoff.
- Finding retains the existing per-card wrong-answer rule. Writing uses `ShapeTraceBoard` practice events only: an off-path move, wrong start, reversal, lift, or repeated stroke is never submitted to `WrongAnswerPolicy` and never deducts visa minutes.
- LWT is the default letter formation. The parent ball-stick formation toggle is outside this slice and is not wired into the board.
- The child board and speech use English only. The parent card title, help, and suggested ★★ badge use Hong Kong Traditional Chinese and English. The app adds no browser or navigation surface. OS escape paths remain documented in `docs/phase-0-kiosk-checklist.md`.

## Verification

The source includes a find-to-write phase test and version assertions. Native Swift compilation, Mac mini input, TV display, and household UAT remain pending.

## 2026-10-25 parity addendum

- Find & flip and Find & write now show the shared Latin smiley-pen stroke reveal on the letter plaque after the two cards are found. The existing parent tap-count stroke-order setting supplies the dosage; missing glyph data or Off uses a 2.4-second fallback. Stamp or writing starts only after the reveal and flash.
- Find & write uses the Latin stroke timeline for the full car demo and the learned-letter pen glance. The car uses tap-count guide artwork and retains the English mnemonic. A first touch still dismisses either guide without painting or judging a wrong answer.
- Plaque tap replay is not included in this hotfix. The existing plaque button remains a prompt replay.

## 2026-11-03 F1 addendum — letters f and h, g words

- The LWT catalog and letter guide add f and h. f has two strokes and a hop to its crossbar; h has one retracing stroke with a STOP cue at (44, 270). No ball-stick path was added.
- The word bank now has full f, g and h decks, with 21 approved words, Hong Kong Traditional Chinese parent glosses and matching emoji IDs. g's existing guide is unchanged; f, g and h have mnemonic copy.
- The i/j dot completion rule remains deferred to F2. No tracing engine or device policy changed. The macOS escape paths remain in `docs/phase-0-kiosk-checklist.md`.

## 2026-12-14 F2 addendum — letters i and j, the tap-to-complete dot

- The LWT catalog and letter guide add i (stick, then dot) and j (stick down to the descender, curl left, then dot), in the same four-line box. Paths follow `letter-fj/brief.md` §3 unchanged; each dot is `LatinStroke.dot(x, y)`, a 2-unit tick down through (96, 84) or (120, 84), so round caps draw a dot and every stroke timeline has a stroke to write.
- Dot rule (Carter, 2026-11-03): a stroke flagged `TracePath.isDot` is drawn as soon as the held pen is on its lane, the same judged corridor as every stroke (half of 36 × 1.5 at the letter board's standard tolerance, 27 units). A tap reaches the rule as the board's pen-down plus a move on one point, so no app change was needed; a short stroke onto the dot also counts. A pen off the dot's lane is off the path, as on any stroke, and never draws it; a dot has no red end, so no reversal. Every other stroke is unchanged (`isDot` is false unless set).
- Guide: i "Straight down!" then "Dot!", j "Straight down..." / "Down low, and curl back!" then "Dot!", hop "Now the dot!" bowing left of the stem, no STOP or ahead sign. Mnemonics i "Straight down! / Now the dot!", j "Straight down… / Down low, and curl back! / Now the dot!". Additive confusables i:"jl", j:"ig".
- Words: j gets jelly (anchor), jam, jet, juice, jeep, jellyfish and jigsaw; Carter approved jeep on 2026-12-14, so jeep replaced jacket. Pictures are emoji only where one shows the word: insect, iguana, jet, juice, jellyfish, jigsaw. Igloo, ink, inchworm, jelly, jam and jeep (no clear jeep emoji) have none and are not dealt until they get a picture. Igloo has no emoji, so iguana became core to give i two pictured core words.
- No device policy changed. The macOS escape paths remain in `docs/phase-0-kiosk-checklist.md`.

## 2026-12-17 G3 addendum — letters k, l, m, n and o

- The LWT catalog adds l, m and n in the same four-line box; k and o keep their authored paths. l is one stick from the top (M96 30 L96 270). n is h's hill on a stick from the middle line (M44 130 L44 270 L44 186 …, turn-back cusp at (44, 270)). m is the same with two narrower hills (sticks at x 26, 96 and 166, centred on 96, its 46-unit lane ink inside the 190-unit box), with turn-back cusps at (26, 270) and (96, 270). No ball-stick path was added.
- Guide (letter-tap design §8.4, guide §4 and §9): l "Straight down from the top!"; n "Down, stop!" / "Back up a bit..." / "Over the hill and down!" with h's STOP at the bottom ("Stop! Back up!", sign at (−20, 262)); m "Down, stop!" / "Back up, over the hill..." / "Back up, over again!" with a STOP at each bottom turn-back, the second sign under the middle stick at (96, 334), where the car is heading. Every sign centre is 64 glyph units from every centre line (13 units clear of the lane ink), and m's two STOPs are more than 100 units apart. The generator writes `abcdefghijklmnou`; k and o are unchanged.
- Mnemonics: k "Down from the top! / Kick in, kick out!", n "Down… / Back up, stop! / Over the hill and down!", o "Start at the top… / Round and close it!" (design §8.4); l and m are their guide lines. Each bank `rhyme_en` matches (n's "Down..." became "Down…"). Additive confusables from each letter's bank list: k:"hx", l:"it", m:"nw", o:"cae".
- Words: k kite, key, kangaroo, koala, kettle, kiwi, kayak; l lion, lorry, leaf, lemon, lollipop, lamp, ladybird; m moon, monkey, mango, milk, mouse, motorbike, minibus; n keeps its eight words; o octopus, orange, otter, ox, ostrich, olive. Glosses are Hong Kong Traditional Chinese. Pictures are emoji only where one shows the word; kettle, kayak, lamp, minibus (the minibus emoji reads as a van as much as a minibus, and van is the v anchor), net (a goal), necklace, nurse (reads as a doctor) and ostrich have none and are not dealt until they get a picture. Each letter keeps at least three pictured core words.
- The find hint's article follows the bank (appendix A: "an" for a e f h i l m n o r s x), so "Here's an l!" and "Here's a u!"; before G3 only the vowels took "an".
- Parent picker: a third ABC preset, k l m n o. The letter page's first row now holds four presets (the three ABC groups, then 近 90 日練過) and the loading stand-in five slots, so 近 90 日練過 stays out of the 按學校次序 disclosure.
- No tracing engine or device policy changed. The macOS escape paths remain in `docs/phase-0-kiosk-checklist.md`.

## 2026-12-17 G4 addendum — letters p, q, r, s and t

- The LWT catalog adds p, q, r, s and t in the same four-line box. p is b's tummy on a stick that dives from the middle line to the descender line (M44 130 L44 350 L44 186 …), with a turn-back cusp at (44, 350). q is g's magic c and middle-line turn-back (148, 130), then down to the descender line and a small hook the other way, ending at (166, 350) so its lane ink stays inside the 190-unit box. r rises on n's hill curve from a stick at x 54 and stops just over the top (a little hill), with a turn-back cusp at (54, 270). s is one line, round like a c, a slide across and round the other way, unchanged by a half turn about (96, 200). t is a stick from a little below the top (M96 50 L96 270), then f's 92-unit crossbar on the middle line, centred on the stick. No ball-stick path was added.
- Guide (letter-tap design §8.4, guide §4 and §9): p "Down low, stop!" / "Back up a bit..." / "Round the tummy!" with b's STOP at the descender turn-back (sign at (−20, 342)); q "Round like a c..." / "Up the side, stop!" / "Down low, and flick!" with g's STOP ("Stop! Now straight down!", sign at (212, 126)); r "Down, stop!" / "Back up a bit..." / "Over a little hill!" with n's STOP (sign at (−10, 262)); s "Round like a c..." / "Slide across..." / "Round the other way!" with no sign (guide §9 adds an ahead sign only if UAT shows stalls); t "Straight down!", f's hop "Now cross it!" bowing left, then "Across!". Every sign centre is 64 glyph units from every centre line. The generator writes `abcdefghijklmnopqrstu`; a–o and u are unchanged.
- Mnemonics: p "Dive down to the bottom… / Back up, stop! / Round the tummy!", s "Round like a c… / Slide across… / Round the other way!", t "Straight down! / Cross it!" (design §8.4); q "Round like a c… / Up, stop! / Down, and flick!" (g's rhyme with q's flick) and r "Down… / Back up, stop! / Over a little hill!" (n's rhyme with a little hill). Each bank `rhyme_en` matches. Additive confusables from each letter's bank list: p:"qbdg", q:"pgd", r:"n", s:"zc", t:"flij"; the mirror guard still keeps q, b and d off a fresh p board and p, b and d off a fresh q board.
- Words: p, s and t keep their twelve words; q queen, quilt, question, quail, quad bike; r rabbit, rocket, robot, rainbow, ring, roller. Glosses are Hong Kong Traditional Chinese (queen 女王, design §7.2). Pictures are emoji only where one shows the word; puppy (reads as the d dog), pumpkin (only a carved lantern), plane (the aeroplane is j's jet), quilt, quail, quad bike, roller, sausage (reads as a hot dog), sailboat (b's boat), seesaw, submarine, table, tap (a drinking-water sign), toes (a's ankle), tow truck and tram (reads as a train) have none and are not dealt until they get a picture. q has exactly two pictured core words: queen, by the crowned-woman emoji that Unicode names princess (UAT checks it reads as a queen), and question, by the question mark (the label "question mark" does not fit a word card). p, r, s and t have five to eight, and every anchor is pictured.
- The find hint's article is unchanged: "Here's a p!", "Here's an r!", "Here's an s!".
- Parent picker: a fourth ABC preset, p q r s t. The letter page's first row now holds five presets (the four ABC groups, then 近 90 日練過) and the loading stand-in six slots, so 近 90 日練過 stays out of the 按學校次序 disclosure.
- No tracing engine or device policy changed. The macOS escape paths remain in `docs/phase-0-kiosk-checklist.md`.
