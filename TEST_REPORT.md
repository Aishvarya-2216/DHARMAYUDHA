# DHARMAYUDHA — TEST_REPORT (actual executions only)

Environment: Windows, Godot `4.8.stable.official.6b1d9928d`
(`C:\Users\aish1\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`), headless.
Date: 2026-12-12. FPS/rendering numbers are **not** claimed from headless (dummy renderer).

## 1. Project import
Command: `godot --headless --import`
Result after fixes: **clean, zero SCRIPT ERROR / Parse Error** (initial `_add_box()` arity bug fixed).

## 2. Automated validation — `tests/validation.tscn`
Command: `godot --headless res://tests/validation.tscn` → **exit 0, 70 passed / 0 failed**
Coverage (all real runtime checks):
- 43 characters, unique ids; 8 hero movesets non-empty (Rama/Lakshmana/Hanuman/Sugriva/Baali/Ravana/Meghnad/Kumbhakarna)
- 13 arena configs valid; 5 arenas actually built (Ayodhya 181 nodes, Lanka Battlefield 196, Kishkindha 178, Rama Setu 118, Himalayan Mountains 100) with spawn points
- 10 chapters: playable party + intro narration present for each
- Fighter spawn: procedural models built (Ravana rig >40 nodes incl. 10-headed crown)
- Combat: damage applied 50-hit; blocking chips ≤6 dmg; lethal → DEFEAT state
- Projectile built (mesh+light); Rama special spawns projectile (count 1→2); ultimate at 100 meter executes & consumes meter
- Save JSON round-trip; SaveSystem defaults; Input pack/unpack round-trip
- ENet: `host_game(47991)` err 0, lobby has host, clean close

Issues found & fixed during testing:
- Baali/Parashurama rows missing display-name field (shifted stats) → fixed database rows
- `try_ultimate()` coroutine used in boolean context → refactored to timer-callback aura hide
- Variant type-inference errors (combo multiplier, AI foe_hp/defensive, story distances, select is_p1/is_p2) → explicit types
- `ProgressBar.FILL_REVERSED` doesn't exist in 4.8 → `fill_mode = 1` (fill from end)

## 3. Scene smoke tests (headless, `--quit-after`, no SCRIPT ERROR at end)
- `scenes/main_menu/main_menu.tscn` ✅ (300 frames)
- `scenes/ui/character_select.tscn` ✅
- `scenes/combat/fight.tscn` ✅ (CPU AI actively fought idle P1 for 300 frames, no errors — covers AI approach/attack/block paths, particles, camera, HUD sync)
- `scenes/story/story_mode.tscn` ✅ (party spawn, exploration step, camera rig, dialogue/HUD)

## 4. LAN loopback — two simultaneous headless processes (`tests/lan_loopback.tscn`)
First run exposed a real bug: lobby RPC was `@rpc("authority")`, rejecting client→host pushes
(host saw lobby=2 with empty guest char; client saw lobby=0). Fixed to `any_peer` + host pushes a
lobby snapshot to each new peer. Second run:
- Host log: `HOST_LOBBY_2 guest=ravana ready=false` ✅
- Client log: `CLIENT_SYNCED host=rama arena=Lanka Battlefield` ✅
Bidirectional lobby/character sync verified. Full in-fight match over LAN not yet played end-to-end.

## 5. Not yet verified (needs you / a GPU machine)
- 1080p FPS on RTX 3050 (run game, HUD shows FPS counter, bottom-left)
- Interactive 2-PC LAN match, full story playthrough, arcade/survival completion paths (local shared-keyboard 2P removed in overhaul)
- Windows export (install export templates first: Editor → Manage Export Templates)

## 6. UI CLICK BUGFIX — actual interaction tests (2026-12-12)
Diagnosis path: synthetic-click probe first failed because the headless dummy
window is 64×64 (canvas stretch maps synthetic coords ×20 off-screen) — test
methodology fixed by resizing the test window to 1280×720. In-engine then
pulled the real threads (full details in BUILD_STATUS.md → UI CLICK BUGFIX):
offscreen PRESET_CENTER panels (measured ~(622,626) origin), STOP-filter
decorative labels, mouse-mode leak path, missing keyboard focus.

Results (all executed, exit codes in parentheses):
- `tests/ui_click_test.tscn` (0): 19/19 — mouse VISIBLE, hovered control is
  the FIGHT button, ENCYCLOPEDIA/SETTINGS clicks open panels, panel rect
  (330,100) 620×520 fully on-screen, CLOSE click closes, QUALITY click cycles
  MEDIUM→HIGH, HELP via Enter, Tab moves focus, initial focus grabbed.
- `tests/ui_nav_test.tscn` per-button (0): FIGHT→`[UI-GO] character_select
  mode=cpu`, LOCAL→local, LAN→lan, STORY→`story chapter=1`, TRAINING→training,
  ARCADE→arcade, SURVIVAL→survival — every transition log-confirmed; EXIT
  `[UI-CLICK] button='✕ EXIT'` fired (same proven callback path as the other 7).
- `tests/ui_select_test.tscn` (0): 8/8 — roster Hanuman click updates bio,
  P1/P2 toggle flips to PLAYER 2, START present, mouse VISIBLE.
- `tests/windowed_click_test.ps1` (real OS mouse, windowed 1280×720, DPI 125%):
  cursor moved onto FIGHT → hover pixel gold (178,126,61) vs idle (83,59,29);
  real `mouse_event` click → `[UI-CLICK] FIGHT` → `[UI-GO] character_select`
  → select-screen roster click also logged; screenshot diff 54.2%.
- Regression re-run post-fix: validation.tscn 70/70 (exit 0), ui_click_test
  0 fails, all 4 scenes 180-frame smoke with 0 SCRIPT ERRORs.

## 7. TEKKEN OVERHAUL — actual executions (2026-12-12)
- `tests/validation.tscn`: **139 passed / 0 failed** (exit 0). New real checks beyond §2:
  30 moves × 43 fighters; hero signatures (Rama f+2 arrow projectile, Meghnad b+4 vanish,
  Kumbhakarna c+3 shockwave, Baali t13 dmg > Rama's ×1.2, Hanuman a4 air move); frame-data
  computation; new input pack/unpack (sx/up/p1/astra); directional guards (stand guard chips
  mid but not low, crouch guard chips low, high whiffs croucher, throw unblockable);
  counterhit amplification; async move execution — Rama f+2 arrow spawns+hits, jab connects,
  launcher (K) juggles airborne, throw 1+3 lands+downs, throw break negates, crouch ground
  attack hits downed foe, wake-up attack on rise, Surge costs 40 and denies re-trigger,
  Divine Burst in Surge, Final Astra consumes meter; AI emits cmd_* and Fighter consumes it;
  ping plumbing offline-safe + reply records ms.
- `tests/ui_click_test.tscn`: 0 fails. `tests/ui_select_test.tscn`: 0 fails.
- Scene smokes `--quit-after`: fight.tscn 240f, story_mode.tscn 240f, main_menu.tscn 180f — exit 0, no SCRIPT ERROR.
- LAN loopback re-run (two headless processes via Start-Process): `HOST_LOBBY_2 guest=ravana`
  and `CLIENT_SYNCED host=rama arena=Lanka Battlefield` ✅ (initial attempt via shell `&`
  backgrounding timed out both sides — harness artifact, not ENet).
- `tests/ui_nav_test.tscn` under `--headless` hangs on this machine (no output; killed).
  It passed windowed in §6 runs; headless menu coverage comes from ui_click/ui_select.
- Bugs found & fixed by these tests: `_start_move_by_id` misname (parse error), throws didn't
  knock down, throw-break window was consumed by the defender's own buffered jab (now tracked
  via press timestamps), test fighters falling through a floorless validation scene.

## AAA character upgrade runs (2026-12-12)
- MPFB pack installer: 47/48 packs installed, 1 failed (haireditor 404 both mirrors) — see EXTERNAL_REPO_AUDIT.md.
- Batch generation: python tools/character_pipeline/generate_all.py --force rama,ravana -> 42 ok + 1 skipped-existing (hanuman test), 0 failed; jatayu regenerated once with skin after report showed missing skin. ~15s/character.
- Godot import: headless --import completed after moving audit clones out of project (initial stall was editor importing the 23 GB Rocketbox clone). First import attempt killed early left 16 GLB .scn conversions missing -> fixed by completing import; glb_all rerun green.
- tests/glb_all_test.tscn (headless): 43 passed, 0 failed — every fighter loads GLB visual + AnimationPlayer + 17 clips + head/hand_r skeleton bones. Exit 0.
- tests/validation.tscn (headless): RESULT 139 passed, 0 failed. Exit 0. (UID-fallback warnings for extracted GLB textures only; ObjectDB leak warning at exit pre-existing.)
- Windowed screenshots (tests/glb_shot_test.tscn, glb_shot_test2.tscn at 1280x720): Rama vs Ravana facing dot=1.00/0.99, punch_l clip plays; Hanuman vs Kumbhakarna facing dot=1.00/1.00 at idle (earlier -0.88 reading was mid-run-stride toe/foot measurement artifact). PNGs saved to %TEMP%/kilo/glb_shot.png and glb_shot2.png.
- FPS: momentary windowed readings 50-60 fps during screenshot tests only — NOT a benchmark; 1080p performance on target RTX 3050 remains to be measured interactively.
