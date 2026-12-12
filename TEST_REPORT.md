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
- Interactive 2-player local game, gamepad mapping feel, full story playthrough, arcade/survival completion paths
- Windows export (install export templates first: Editor → Manage Export Templates)
