# DHARMAYUDHA — BUILD_STATUS

Godot 4.8.stable · Windows · GDScript · procedural assets only (₹0)
Engine found: `C:\Users\aish1\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`
Tagline: *When Dharma Rises, Adharma Falls.*
Last verified: 2026-12-12 (see TEST_REPORT.md for actual run output — nothing here is claimed without a test)

## Legend
✅ Implemented & tested · 🟡 Implemented, interactive/manual verification pending · 🔶 Partial / framework · ⏳ Pending/future

## Phase 1 — Architecture, state, inputs, menu ✅
- `project.godot` (autoloads Game/SaveSystem/AudioMan/Net, Forward+, 60Hz physics) ✅
- Folders: scenes/{main_menu,characters,arenas,combat,story,multiplayer,training,ui}, scripts/{core,combat,ai,networking,characters,story,camera,input,arenas}, resources/{characters,abilities,missions}, assets/{models,animations,audio,textures}, shaders, tests ✅
- InputMap actions registered at runtime: P1 WASD+J/K/L/E/R/Q/Shift/Space/Tab, P2 Arrows+Numpad, gamepads 0/1 (`scripts/core/game_manager.gd`, `scripts/input/input_manager.gd`) ✅
- Animated 3D main menu: Rama vs Ravana procedural models, orbiting camera, gold/saffron/crimson UI, all 10 options, encyclopedia (43 bios), settings, help ✅ (scene smoke-tested)
- Local save `user://dharmayudha_save.json` (campaign/stats/history/settings) ✅ round-trip tested

## Phase 2 — Controller, models, camera, combat ✅
- `Fighter` (CharacterBody3D): FSM idle/move/attack/block/dodge/air/hitstun/defeat/victory; auto-facing; sidestep; jump; sprint; input buffering (0.22s); combo chains w/ scaling; low/mid/high; grapple at close range; parry (tap-block window); dodge i-frames; stamina; cooldowns; knockback; hitstun; arena clamp ✅ damage/block/defeat unit-tested
- Hitbox+hurtbox Area3Ds with per-attack single-hit dedup; projectiles (homing-lite arrows/astra/maya/brahmastra) ✅ projectile + special-fire tested
- Procedural pivot-rig models (`ProceduralModel`): distinct height/bulk/crown/tail (10 heads Ravana), weapons per archetype (bow/gada/sword/spear/axe/clubs), faction palettes; code-driven idle/walk/attack/block/hit/air/victory/defeat animation. **GLB swap interface = `ProceduralModel.animate()`** 🔶 (no Blender/Mixamo assets yet; AnimationPlayer/Tree not used — procedural pivot animation instead, documented deviation)
- `CombatCamera`: midpoint framing, FOV-by-distance, impact shake ✅
- FX: impact particles, weapon-trail-less arcs via swing anim, slow-mo on ultimates/KO, divine-aura shader (`shaders/divine_aura.gdshader`), procedural synth audio (hit/slash/block/ult/KO) ✅

## Phase 3 — 43 characters, hero movesets, AI, selection ✅
- All 43 `CharacterDef` Resources (stats/weapon/faction/bio/specials/ult/AI style) in `character_database.gd` ✅ count/uniqueness/hero-moveset tested
- 8 priority heroes mechanically distinct: Rama volley/charged/Brahmastra; Lakshmana rapid volley+counter stance; Hanuman leap-slam AoE; Sugriva dash-flurry; Baali counter stance+grapple (secondary); Ravana maya volleys/10-projectile ult; Meghnad decoy+vanish i-frames+teleport; Kumbhakarna shockwaves. Other 35 use archetype kits (archer/swordsman/gada/grappler/illusion/heavy/agile/spear) ✅ (ult+special executed in tests for Rama; others code-reviewed, need interactive pass)
- Archetype AI strategies + 5 difficulties (reaction/block/dodge/combo/projectile-avoidance scaled): archer keeps range, grappler rushes/throws, heavy trades, agile sidesteps, illusion vanishes ✅ (AI ran headless in fight smoke test vs idle P1 without errors)
- Character select: 43 roster, faction format filters, mirror lock, 13 arenas, difficulty, bios, live previews, random ✅ (scene smoke-tested)

## Phase 4 — Arenas, training, arcade, survival ✅/🟡
- 13 procedural arenas via `ArenaBuilder` (ground/collision/boundaries/pillars/trees/palaces/mountains/water/Setu causeway/torches/petals/spawns), config in `ArenaDatabase` ✅ (5 arenas build-tested incl. node counts; all 13 configs validated)
- Training: infinite-HP dummy (in `_apply_damage`), passive/aggressive toggle, damage/hit counter, input history, hitbox visualisation toggle, move hints, reset (Backspace), ult refill, H panel 🟡 implemented (menu→fight training path; needs interactive pass)
- Arcade: 5-fight ladder, escalating difficulty 🟡 · Survival: waves, +25% heal between, best-wave saved 🟡

## Phase 5 — Multiplayer ✅ lobby / 🟡 in-fight
- Local PvP: P2 arrows+numpad+pad1 in same `fight.tscn` 🟡
- LAN (ENetMultiplayerPeer, port 47811): host/join-by-IP, lobby with char/arena/ready/format sync, host-start validation, mirror enforcement ✅ **two-process loopback verified** (host received guest `ravana`; client received host snapshot)
- In-fight: client sends packed input (unreliable), host simulates authoritatively, broadcasts positions/HP/ult/stamina/state ~12Hz, round events/rematch RPCs 🟡 (code complete; full two-instance match not yet played through headlessly)
- Disconnect: peer_gone → lobby cleanup; in-fight host menu-return on quit 🟡
- Tag-team 2v2/3v3: party data field only 🔶 · Public matchmaking/relay: explicitly future (needs servers) ⏳ · Direct-IP internet works if ports forwarded

## Phase 6 — Story (10 chapters), exploration, switching ✅/🟡
- 10 chapters in `MissionDatabase` (Valmiki Ramayana primary source noted per chapter; book mapping + fictional mechanics flagged): intro narration, objectives, canonical playable party, arena, enemy groups, dialogue, checkpoints, save/resume, next-chapter transition ✅ configs tested, scene smoke-tested
- Exploration controller (`ExplorationController`, camera-relative WASD/Shift/Space, mouse/Q camera) separate from duel controller; NPC allies follow; marker beacons + F interact; dialogue queue; explore→combat and back 🟡
- GTA switching: Tab wheel (slow-mo 0.22×), 1/2/3 or click, camera swoop, input transfer, previous→AI ally, position/HP/cooldowns preserved (same persistent nodes), canonical party restriction, auto-switch on active defeat 🟡 **Lanka Battlefield demo = Chapter 6**
- Chapter specials: Ch2 Ravana scripted duel at 40% HP; Ch9 Ravana phases (HP-scaled + phase dialogue); Ch10 Sita intentionally not a combatant (no disrespectful portrayal) 🔶

## Phase 7 — Save, settings, performance ✅/🟡
- Save/load, match history (50), campaign checkpoints/completion, stats ✅
- Settings: quality LOW/MED/High (shadows, particles, resolution scale), volume, FPS toggle, persisted ✅
- Perf: capped lights (≤4 omni/arena + sun/rim), low-poly primitives, particle ratios, distance-scaled FOV; FPS counter ✅. **1080p/60FPS not measured** — headless runs use dummy renderer; verify on your RTX 3050 (target spec in README) ⏳

## Phase 8 — Polish, audio, export ✅/🟡
- Golden/crimson art direction, fog, glow (quality-gated), petal particles, gold UI 🟡
- Audio: 100% procedural generated WAV SFX; no music tracks/BGM loops yet 🔶
- `export_presets.cfg` Windows Desktop preset 🟡 (export templates must be installed in editor; verify once via Project→Export)
- `BUILD_STATUS.md` (this) + `TEST_REPORT.md` maintained ✅

## Known limitations (honest list)
1. Characters are procedural primitive rigs — no GLB/Mixamo models or mocap yet (swap via ProceduralModel interface).
2. Story cinematics are text dialogue + markers; one encounter-group per stage (not full open-world missions).
3. In-fight LAN replication and local 2P splitscreen-feel (shared camera) need a human two-device pass.
4. No BGM; SFX only. No voice acting.
5. Animation is procedural pivot posing, not AnimationTree blend trees.
6. Export templates untested on this machine until installed.

## UI CLICK BUGFIX (2026-12-12, user report: menu buttons unresponsive)
Exact root causes found by instrumentation (see TEST_REPORT.md → UI section):
- **A. Offscreen panels (confirmed code bug):** Encyclopedia/Settings/Help panels (and fight pause, story wheel, end panels) used bare `PRESET_CENTER` with zero offsets → measured panel origin ≈(622,626) on 1280×720, mostly off-screen. Fixed with symmetric ±310/±260 anchors (panel now (330,100) 620×520, test-asserted).
- **B. Labels ate clicks (confirmed):** every decorative Label defaulted to `mouse_filter=STOP`. All UI labels now `IGNORE` (menu/select/HUD/story); containers `PASS`; buttons explicitly `STOP`.
- **C. Mouse mode could leak captured (confirmed gap):** story explorer's C-toggle could leave `MOUSE_MODE_CAPTURED` active when returning to menus in-session. `MOUSE_MODE_VISIBLE` is now forced in menu/select/fight/story `_ready` and every `Game` scene transition.
- **D. No keyboard focus (confirmed gap):** menu now grabs focus to first button with explicit Tab/arrow focus-neighbor chain; select grabs START. Enter/Tab verified working.
- **E. Editor-run focus consumption (environment):** standalone windowed real-OS clicks verified working (scripted click + hover + transition, incl. select-screen clicks). When launching from the editor, the very first click on an unfocused/embedded game window can be consumed by window activation — click once to focus, or run standalone (disable "Embed Game on Next Play", use F6/terminal/export). `[UI-CLICK]`/`[UI-GO]` stdout logs added to confirm every click/transition in console builds.
- Regression: `tests/ui_click_test.tscn` (19 checks), `tests/ui_nav_test.tscn` (all 11 menu buttons), `tests/ui_select_test.tscn` (8 checks), `tests/windowed_click_test.ps1` (real OS mouse). Validation suite still 70/70.
