# Phase 0 kiosk acceptance — v0.1.0

## Evidence and status

The native source builds on the development host using Swift 6.1.2 and the
macOS Command Line Tools. Automated checks exercise the state model, atomic
JSON persistence, invalid data, authentication result gating, expiry, and key
policy. They do not simulate AppKit, LocalAuthentication, or macOS shortcuts.

Target Mac mini + TV: **Pass (Reported)** on 2026-09-26 by Carter Yu. Evidence
label is Reported (Carter Yu), not Confirmed lab instrumentation. Phase 0 M0
acceptance is recorded as Reported on that date.

Target run context (Reported by Carter Yu, 2026-09-26):

- Path: `/Users/carteryu/my-ai-projects/visa-games-app` @ `chore/m0-status-reconcile` / `45ef1dc`
- Xcode 27.0 Build 27A266a; Swift 6.4; `xctest` present
- `sh scripts/test.sh` → PASS: 7 state, timer, authentication-boundary and persistence tests
- `sh scripts/bundle.sh` → Built `.build/Visa Games.app`
- `open ".build/Visa Games.app"` succeeded
- Wacom input usable in the app (Reported)
- Mac model: Not specified by tester
- Exact macOS marketing name: Not specified by tester
- TV model / display configuration: Not specified by tester
- Account name / restrictions: Not specified by tester
- Hot-corner inventory: Not specified by tester

On 2026-09-18, the user reported seeing the countdown and locked screen during
a manual run. Device/display configuration was not specified for that earlier
report.

Automated checks still do not simulate AppKit, LocalAuthentication, or macOS
shortcuts. Household managed-device caveats in the sections below still apply.
Use the bundled app, not a second command-line process, for any further target
observations.

## Manual acceptance record

N1–N9 Target observation cells below are **Pass (Reported)** per Carter Yu on
2026-09-26 (“N1-N9 all ok. i can use wacom in the app / merge and proceed”).
“Expected” remains implementation intent; Reported is not Confirmed lab
instrumentation. Rows beyond N1–N9 that Carter did not name stay as previously
recorded unless noted.

| Check | Procedure and expected result | Target observation |
| --- | --- | --- |
| N1 Setup | Fresh dedicated account: setup appears; only successful parent authentication permits finishing setup. | Pass (Reported) |
| N2 Native presentation | Finish setup: one owned screen-filling borderless window appears. | Pass (Reported) |
| N3 Chrome | Inspect all edges and corners: no traffic lights, title bar, toolbar, or browser. | Pass (Reported) |
| N4 Absolute expiry | Parent grants the test visa: one minute from grant time, including time spent in parent controls. | Pass (Reported); model checks also pass |
| N5 Active relaunch | Grant, quit through parent controls, relaunch before expiry: remaining time is preserved. | Pass (Reported); model checks also pass |
| N6 Expired relaunch | Relaunch after the stored timestamp: lock appears. | Pass (Reported); model checks also pass |
| N7 Parent boundary | Cancel/fail authentication: no access. Succeed: controls appear. Return preserves visa; expiry still applies. Parent access ends after two minutes, sleep, or loss of activation. | Pass (Reported); model gating also passes |
| N8 Version | Branding and v0.1.0 are visible at TV viewing distance. Since v0.9.0 the version shows in Parent controls, not on child screens (ADR 0007). | Pass (Reported) for v0.1.0; v0.9.0 placement pending Mac mini UAT |
| N9 Escape | Press Escape in setup, lock, and play: no exit or window change. | Pass (Reported); key policy also passes |
| N9 Cmd-Tab | Try app switching in each child state; presentation requests suppression. | Pass (Reported) |
| N9 Cmd-Q / Cmd-W | Try quit and close in each child state; app rejects them. Authenticated Quit works. | Pass (Reported); exit policy also passes |
| N9 Mission Control | Try keyboard, trackpad, Spaces, Show Desktop, and Stage Manager entry points. Record any exposure. | Pass (Reported); hot-corner inventory not specified by tester |
| N9 Hot corners | Exercise all configured hot corners, including screen lock and desktop. Record any exposure. | Pass (Reported); hot-corner inventory not specified by tester |
| N9 Menu bar / Dock | Move pointer and drag at all edges; try secondary displays. Record visibility and interaction. | Pass (Reported) |
| N9 Sleep/wake | Sleep beyond expiry, wake: lock. Sleep while parent controls are open: authentication required again. | Pass (Reported); expiry model also passes |
| N9 Relaunch | Crash/force terminate from a parent-controlled session, restart: parent access is never restored. | Pass (Reported); model also passes |
| Authentication surface | Verify the system prompt appears above the window; cancel returns safely; repeated taps create only one prompt. | Not tested |
| Storage failure | With app closed, back up then corrupt state; relaunch must lock with an error. Parent reset clears the visa. Repeat with unwritable storage. | Store decoding passes; GUI recovery not tested |
| Display change | Disconnect/reconnect TV and change resolution; window resizes to its screen. | Not tested |
| Parent corner (v0.9.0) | On lock and play, a tap on the faint bottom-right corner does nothing; a 3-second hold opens the macOS authentication prompt. A visible Parent button appears only in setup or after a storage error. The corner is not cut off by TV overscan. | Pending Mac mini UAT |
| 字母設定 picker (v0.37.0) | In authenticated Games, edit and cancel, save, then leave/auto-lock and relaunch; check the next new deal uses the saved set and an old paused deal keeps its target. With no eligible letter ticket, the child sees the unavailable ticket and only the three-second corner hold can open parent authentication. Check pen, finger, keyboard, screen reader, 720p scrolling, Reduce Motion and the PDF's long letter lists. | Pending Mac mini UAT; source prepared without Swift |
| Pen glow monitor (v0.9.0) | The pointer monitor only observes: Escape, Cmd-Q, Cmd-W and Cmd-Tab stay blocked in every child state; taps still reach buttons; the glow never blocks a tap. | Pending Mac mini UAT |
| Performance export (v0.20.0) | Parent controls → Advanced → 匯出表現 (CSV): files are written to `~/Library/Application Support/VisaGames/stats/exports/…`. Since v0.21.5 (ADR 0011) Finder opens behind the kiosk window; quit with 「離開程式」 to see it. No Finder window is reachable from child screens. | Pending Mac mini UAT |
| 每週報告 weekly PDF (v0.35.0) | Parent controls → 表現 → 每週報告 → 製作 PDF on last week, then on this week. Then start a make and let the 10-minute auto-lock (or sleep) end parent mode while it says 製作緊…. Expected: the button reads 製作緊… and is off while making; the PDF lands in `stats/exports/weekly/` and Finder is asked to show it, under the kiosk window as for the CSV export (quit with 「離開程式」 to see it); no window, panel or sheet appears over the kiosk at any point, including after the auto-lock (the make is cancelled and `logs/` shows `weekly report — cancelled`); nothing about it is reachable from child screens. | Pending Mac mini UAT |
| Constant presentation (v0.21.5) | Open and leave parent controls repeatedly (and the `VISAGAMES_SOAK=1` soak, ADR 0011): the window stays borderless and full screen, Dock and menu bar stay hidden in parent mode, no crash. 「離開程式」 quits and restores the Dock / menu bar. | Pending Mac mini UAT (macOS 27) |
| 連一連 pen drag (v0.23.0) | On a 連一連 board, drag a line with the Wacom pen and with a finger: from a green dot to a red dot, then off every screen edge and corner (Dock, hot corners, Mission Control) and into the bottom-right parent corner. Expected: the line follows, letting go off a dot springs it back (no miss); no Dock, menu bar, Mission Control or other OS surface appears; holding still in the corner for 3 s only opens the parent prompt (an explicit parent surface, not an escape). Pen side button (right click) on the board opens no context menu. Record whether Wacom drags arrive as `leftMouseDragged` and whether finger drags work (D8). | Pending Mac mini UAT |
| 畫線畫形 pen trace (v0.25.0) | On 畫直線 and 畫形狀 boards, trace with the Wacom pen and with a finger: follow a lane, leave it, lift the pen, start at the red ring, then drag off every screen edge and corner and into the bottom-right parent corner. Expected: the vehicle waits off the lane (no miss), 「停！」 shows at corners, nothing is drawn in the parent corner, no Dock / menu bar / Mission Control or other OS surface appears, and the pen side button opens no context menu. Each shape completes by itself (no 完成 / 擦晒). | Pending Mac mini UAT |
| 畫形狀 ★★ / ★★★ and 擦晒 (v0.26.0) | On 跟箭嘴 and 自己畫, draw with the Wacom pen and with a finger. On 自己畫, tap 擦晒 quickly several times, then press and hold it, and drag from it off the screen edge and into the bottom-right parent corner. Expected: 擦晒 clears only the shape being drawn (finished shapes stay), quick repeat taps do nothing for 3 s, the 4th press shows the nudge and the 6th hides the button until that shape is done, nothing is drawn in the parent corner, and no OS surface or context menu appears. | Pending Mac mini UAT |
| 家長 YouTube 搵片 (v0.27.1) | In parent controls press 「喺 YouTube 搵片」. Watch the top-bar countdown; search, open a video, press back / forward / 首頁 / reload, A− / A+, click YouTube's Sign in and a link that opens a new window, then add a video (confirm card over the finder, Return adds) and press 「完成，返去清單」 while a video plays. Expected: the window stays borderless and full screen with no Dock or menu bar; the finder stays open after adding with a toast; Sign in, other sites and new-window links are refused with a note; audio stops on the confirm card and on close; the list scrolls to and flashes the new card; Return / auto-lock closes the finder; nothing about it is reachable from child screens. | Pending Mac mini UAT |
| 一架一架數 tap & count (v0.28.0) | Turn on 點一點 / 數完畫 / 揀啱數 after a parent 試玩. Tap every vehicle with a finger and with the Wacom pen (fast taps, a double tap, a tap between bays, a tap on a counted vehicle), then trace the numeral; on 揀啱數 pick too many, press OK, wait out the Think Pause, use 擦晒 six times, and press a grey OK. Also tap and drag into the bottom-right parent corner on every stage. Expected: each tap is counted once (「一、二、三」), a double tap or re-tap never counts twice, nothing is drawn or tappable in the parent corner, a wrong OK halves the fuel with the 10 s Think Pause card in the tray, the 2nd miss rings the demo count, no Dock / menu bar / Mission Control or other OS surface appears, and with no Cantonese voice installed the game stays silent but keeps working. | Pending Mac mini UAT |
| Tap & Count English versions (v0.29.0) | Turn on the three English cards (Tap each / Count & draw / Just right) after a parent 試玩 of each; their Cantonese cards stay off. Play each once, including a wrong OK on Just right. Then repeat with no English system voice available. Expected: the same game as 一架一架數 (same vehicles, taps, OK, Clear, Think Pause, trace); every word on screen and spoken is English (en-GB voice), no Chinese anywhere on the child screens of these cards; with no English voice the round is silent but keeps working; no Dock / menu bar / Mission Control or other OS surface appears. | Pending Mac mini UAT |
| 描數字提示 tracing guidance (v0.30.0) | In 數字設定 leave 描數字提示 on 標準. Play 數完畫 and 揀啱數 (Cantonese and English cards) for 8, 5 and 4: watch the demo car once, then on the next round touch the board during the demo; hold the pen still for 3 s mid-stroke; leave the board alone for 25 s; trace an 8 cleanly twice. Repeat with 多啲 and 少啲, with Reduce Motion on, and with no Cantonese / English voice installed. Expected: the demo plays with its rhyme and the first touch stops it at once (the car wiggles, nothing is painted, no lock); headlights show only the next 3 dots; the crossing / turn sign and line come just before it; a 2 s stall shows the ring and a short ghost run; 20 s idle replays the demo (at most twice); two-stroke numerals fade stroke ② until the car hops to it; after 2 clean traces 標準 stops playing the demo for that numeral; tracing is never marked wrong and fuel never changes; with Reduce Motion nothing glides (the car jumps beat to beat); with no voice it stays silent and keeps working; no Dock / menu bar / Mission Control or other OS surface appears. | Pending Mac mini UAT |
| 筆順動畫 stroke order (v0.31.0) | In 數字設定 leave 筆順動畫 on 提 and 描數字提示 on 標準. Play 點一點 (Cantonese and English cards) for 8, 4 and 1: watch the pen write the lit numeral; next round tap the plate while it writes, then tap it 3 more times. Play 數完畫 for 8 until it is 識咗 (2 clean traces), then 4 more rounds of 8; touch the board during one glance. Repeat with 教 and 熄, with Reduce Motion on, and with no voice installed. Expected: the pen writes silently right after 「八架！」, start to end in the traced stroke order; a tap while writing finishes it at once, a tap after replays it (at most twice), never a miss; the stamp waits for the pen; while learning 數完畫 shows only the car demo; after 識咗 a quick silent pen glance (no car, no 「睇住」, normal prompt) plays 3 rounds, then none; a touch ends the glance with nothing painted; 熄 = no pen anywhere; with Reduce Motion the pen jumps and each piece fades in; no Dock / menu bar / Mission Control or other OS surface appears. | Pending Mac mini UAT |
| 貓貓天平 balance (v0.43.0) | Turn on 貓對貓 / 數字對貓 / 加埋 and their English cards, each after its own parent 試玩. With the Wacom pen and with a finger: tap counter cats fast, double-tap a pan cat, tap between pan cats, drag a cat onto the given pan, drag one off every screen edge and corner and into the bottom-right parent corner; tap the given cats on 貓對貓 and a numeral on 數字對貓 / 加埋; leave the board for 8 s and then 10 s more; open parent controls within 2.4 s of the beam levelling. Repeat with Reduce Motion on, with 左右隨機 on, and with no Cantonese / English voice installed. Expected: each tap moves one cat and a double tap removes one, never two; the beam tilts 4 / 6.5 / 8.5 / 10° by the gap while the pans stay level; the given side never moves and a drop there floats back (「呢邊唔使擺」 once); nothing is drawn or tappable in the parent corner; never a miss, Think Pause or fuel change; the round completes once, 0.6 s after the beam is level and still, the fulcrum turns mint with no sign on it and the equation above the given pan shows the answer; a finish under parent controls stamps once on Return; the pen side button opens no context menu; no Dock / menu bar / Mission Control or other OS surface appears; with no voice the round is silent but keeps working. At TV distance, check the 「1」 block (52u), a one-cat tilt (4°) and the counter cats are easy to see. | Mac mini UAT passed (Carter, 2026-12-04 23:32 HKT: 「試過ok」), after the spoken-重 and 加埋 recap follow-up installed at 22:55 HKT |
| 貓貓天平 確認 (v0.43.1) | On 貓對貓 / 數字對貓 / 加埋 and their English cards, each after its own 試玩, with the Wacom pen and with a finger: put all ten cats on, take cats off until the beam is level, wait 10 s without 確認, then tap 確認. Next round: tap 確認 with a wrong count twice, then fix the count and tap 確認. On a ★ ticket tap 確認 wrong three times. Tap 確認 with an empty pan, and again right after tapping a counter cat (while it flies). Repeat once in 試玩. Expected: 「確認」 / "Confirm" on the English cards sits bottom left where the 「冇得錯」 sign was; grey with an empty pan or a cat moving, lit once a cat lies on the pan whatever the count; a level beam, the mint fulcrum and the answer in the equation never finish the round by themselves; a right 確認 locks the board, the mascot hops, the success line plays (加埋: the three counts first), then the stamp shows the minutes left; a wrong 確認 halves the minutes (15 → 7 → 3), shows the 10 s Think Pause card over the counter (「15 → 7 分鐘」) with every tap ignored, then the board opens with the cats where they were; at 0 minutes the pause ends at the depot with no stamp; an empty-pan 確認 says the opening line again and costs nothing; in 試玩 only the 試玩's minutes change. At TV distance check the button, and that nothing appears in the parent corner. | Pending Mac mini UAT |
| 唔好連住同一款 (v0.43.2) | In 家長 → 遊戲 turn four 貓貓天平 cards on for ★ (after their 試玩) and keep the 10 default games on. Take about 20 ★ tickets in one sitting, finishing or leaving each round as usual; in between, run one parent 試玩 and return. Then leave only the six 貓貓天平 cards on for ★ and take five more ★ tickets. Quit from parent controls, relaunch and take one more. Expected: no two tickets in a row are from the same game; two 貓貓天平 cards (English ones too) count as one game, and so do two 一架一架數 or two 連一連 cards; 貓貓天平 still comes up; the 試玩 changes nothing for the child's next ticket; with only 貓貓天平 on, every ticket deals a 貓貓天平 card and never 「呢張遊戲票暫時玩唔到」; after the relaunch the first ticket may be any game. The app log's 「選擇難度」 lines show each ticket's kind. | Pending Mac mini UAT |
| 字母 i、j (v0.43.3) | In 家長 → 遊戲 → 字母設定 check i and j are ready (not 未開放), pick the f g h i j group and save. On 搵完寫 / Find & write play i and j, each at least once with the car demo, with the Wacom pen and with a finger: after the stick (j: down, curl left) tap the dot once; another round tap beside it (the top of the stick, then a pen-width to its side), then draw a short dash through it; once tap the dot before writing the stick. Play 翻字卡 / Find & flip on i and j. Repeat one round with 描字母提示 少啲 (no demo). Expected: the demo car drives the stick, hops up bowing left and sits on the dot ("Dot!"); after the child's stick the car hops to the dot; one tap on the dot, or a short dash through it, finishes the letter, then "You wrote i!" / "You wrote j!" and the stamp; a tap beside the dot, on the stick or anywhere else never finishes it and is never a miss; a tap on the dot before the stick draws nothing; the dots look round on the board, cards, plaque and header; word cards show insect 🪲 / iguana 🦎 and jet ✈️ / juice 🧃 (jeep is in the j deck but has no picture yet, so it is never dealt; jellyfish 🪼 / jigsaw 🧩 once j is 熟緊), never a placeholder picture; the red end marker sits on the green start marker on the dot, as at o's start (note whether that confuses); no Dock / menu bar / Mission Control or other OS surface appears. | Pending Mac mini UAT |
| 語音音量 narration volume (v0.43.4) | With the TV at its usual volume, listen to each voice path: the depot's 「揀一張車票！」 and a stamp's 「蓋印！」, 一架一架數 點一點 counting taps, an English Tap each card, guided 連一連's word after a road, and a 邊個唔同類 read-through; then play an approved video for a minute and go back to a game. Expected: every spoken prompt is quieter than in 0.43.3 / 96 and closer to the video, still clear, never cut short or missing; the video sounds exactly as before. Note whether 0.6 is still too loud or now too quiet next to the videos: from v0.43.5 the level is 家長設定 → 旁白音量 (default 60%). | Pending Mac mini UAT |
| 旁白音量 parent control (v0.43.5) | Open 家長設定 without opening 進階 and find 「旁白音量 / Narration volume」 right under 測試同主題, above 影片 / 遊戲 / 表現, on each of the three tabs. With the Wacom pen and with a finger: tap minus to 30%; then minus to 0% and plus to 100%; then set 40%. Return to the child path without relaunching: take a ticket and listen to 「揀一張車票！」, a stamp's 「蓋印！」, 一架一架數 counting taps and a 邊個唔同類 read-through; run one parent 試玩 too. Quit from parent controls, relaunch and open 家長設定 again; then play an approved video for a minute. Expected: a Mac that never changed it shows 60%; each tap moves 10% and the percentage changes at once; minus is greyed at 0% and plus at 100%; the first spoken prompt after a change is at the new level with no relaunch (0% is silent, 100% as loud as 0.43.3 / 96); after the relaunch the control still shows 40% and narration stays at that level; the video's volume is the same at every level; the control never appears on a child screen; no text field, slider or keyboard appears. Note the level Carter keeps. | Pending Mac mini UAT |
| 字母 k–o (v0.43.6) | In 家長 → 遊戲 → 字母設定 check k, l, m, n and o are ready (搵＋寫, not 未開放); the first preset row shows a b c d e, f g h i j, k l m n o and 近 90 日練過, then 睇吓練習建議 (none of them hidden under 按學校次序, nothing cut off at TV distance), and a loading card has the same row height. Pick k l m n o, preview, save. On 搵完寫 / Find & write play each of k, l, m, n, o at least once with the car demo, with the Wacom pen and with a finger; on n and m, once go down to the bottom and slide on along the bottom line towards the next stick before going back up. Play 翻字卡 / Find & flip on each letter; once on l, m or n tap two wrong cards. Repeat one round with 描字母提示 少啲 (no demo). Expected: l, m and n look like the other letters on the board, cards, plaque and header (m wider, inside its card); the demo says l "Straight down from the top!", n "Down, stop!" · "Back up a bit..." · "Over the hill and down!", m "Down, stop!" · "Back up, over the hill..." · "Back up, over again!", and a STOP sign shows at each bottom turn-back (m's second one under the middle stick), never on the letter; the voice says the letter names (el, em, en); after a turn-back the car goes back up the same stick, and sliding along the bottom never moves it on and is never a miss; each letter finishes with "You wrote …!" and the stamp; the hint says "Here's a k!", "Here's an l!", "Here's an m!", "Here's an n!", "Here's an o!"; word cards show k kite 🪁 key 🔑 kangaroo 🦘 koala 🐨, l lion 🦁 lorry 🚛 leaf 🍁 lemon 🍋 lollipop 🍭, m moon 🌙 monkey 🐒 mango 🥭 milk 🥛 mouse 🐭 motorbike 🏍️, n nest 🪺 nose 👃 nut 🌰 noodles 🍜, o octopus 🐙 orange 🍊 otter 🦦 (once a letter is 熟緊 also kiwi 🥝, ladybird 🐞, newspaper 📰, ox 🐂, olive 🫒), never a placeholder picture and never kettle, kayak, lamp, minibus, net, necklace, nurse or ostrich (no picture yet); every emoji draws on the Mac mini's macOS (🪺 nest needs macOS 12.3 or later); no Dock / menu bar / Mission Control or other OS surface appears. | Pending Mac mini UAT |

## Remaining OS and physical escape paths

This is an app-level kiosk, not a managed-device security boundary. Presentation
options and local event filtering are requests to macOS. Their actual effect
must be measured with the table above.

The letter picker's unavailable ticket uses the same app-level corner authentication. It adds no OS-level lock; the escape paths below apply while that ticket is shown.

- Mission Control, Spaces, Stage Manager, hot corners, system shortcuts,
  Spotlight, Siri, accessibility shortcuts, notification/system overlays,
  screen locking, and external devices may provide OS-owned surfaces.
- Wacom ExpressKeys, Touch Ring and pen side buttons can be mapped to any key or
  app in the Wacom driver. The app cannot block them; disable or neutralise them in
  the Wacom Tablet preferences on the Mac mini (design §8.5, v0.23.0 連一連).
- A pen or finger drag that ends at a screen edge can still reach OS edge features
  (hot corners, Dock reveal) wherever macOS ignores the presentation options.
- A second display is not covered by another kiosk window. Use one TV/display;
  verify mirroring and display changes on the target.
- 「匯出表現 (CSV)」, 「製作 PDF」 and 「喺 Finder 顯示」 (v0.35.0 weekly report) make Finder the active app.
  Expected, not yet observed on the Mac mini (ADR 0011, ADR 0025): its windows stay under the kiosk
  window, but until the kiosk window is clicked again the app's presentation options do not apply, so
  keyboard shortcuts (Cmd-Tab, Spotlight) reach Finder and macOS, also after the auto-lock has returned
  the screen to the child. Use these actions with a parent at the Mac, and tap the screen once afterwards.
- Force termination through other sessions, Activity Monitor, remote access,
  administrator tools, crashes, logout, reboot, power loss, and recovery/startup
  controls are outside the app's boundary. Launch-at-login is not configured by
  this app, and a stopped process cannot hide the desktop.
- Parent authentication uses the current macOS account's device-owner policy,
  including its password or enrolled biometrics. This is not a separate parent
  identity. Keep those credentials parent-only and do not enroll child biometrics.
  The authentication dialog itself is an explicit parent system surface and may
  use the macOS system language. It is not a child text-entry task.
- Since v0.21.5 (ADR 0011) authenticated parent mode keeps the kiosk presentation (no Dock,
  menu bar or app switching). Leaving needs 「離開程式」.
  Supervise this interval. Parent access is memory-only and expires after two
  minutes, on sleep, or when the app loses activation.
- State is local, unencrypted JSON under the current user's Application Support
  directory. A user with filesystem access can edit/delete it. Changing the
  system clock can extend/shorten an absolute timestamp. Restrict both through
  account/device policy; this app supplies no tamper-proof clock or storage.

Household deployment requires a dedicated non-admin account, parent-controlled
credentials, appropriate device restrictions, login/startup configuration, and
removal/restriction of unrelated applications and remote access. Evaluate any
stronger managed-device guarantees separately. This implementation does not
configure or verify those policies.

For recovery during testing, use Parent → authenticate → Quit. If authentication
or the window fails, a parent must use an OS-controlled recovery route such as
another administrative session or restart. Verify recovery before household use.
