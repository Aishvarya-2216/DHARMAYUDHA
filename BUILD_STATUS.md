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
- InputMap actions registered at runtime: unified WASD+U/I/J/K/L (identical both players), 2 bind presets (`scripts/core/game_manager.gd`, `scripts/input/input_manager.gd`) ✅
- Animated 3D main menu: Rama vs Ravana procedural models, orbiting camera, gold/saffron/crimson UI, all 10 options, encyclopedia (43 bios), settings, help ✅ (scene smoke-tested)
- Local save `user://dharmayudha_save.json` (campaign/stats/history/settings) ✅ round-trip tested

## Phase 2 — Controller, models, camera, combat ✅
- `Fighter` (CharacterBody3D): FSM idle/move/attack/block/dodge/air/hitstun/crouch/downed/defeat/victory; opponent-relative `cmd_*` commands auto-REVERSED on side switch; directional guard (hold back / down-back, no block button, guard-start parry window); tap-W/S sidesteps, double-tap dashes, W+dir jumps; executed from `MoveDatabase` (30 moves/fighter: startup/active/recovery, high/mid/low, strings with cancel, throws 1+3/2+4 with breaks, launchers + juggle scaling, wall bounce/splat, ground bounces, downed + ground attacks + wake-up attacks, counterhits); Divine Surge (I+J, 40 meter) + character Divine Burst; Final Astra (L, full meter); input buffering 0.22s ✅ unit-tested (139 checks)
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
- Training: infinite-HP dummy, dummy modes PASSIVE/BLOCKING(practice directional guard)/AGGRESSIVE, damage/hit counter, input history, frame-data readout, full 30-move list panel (H), combo challenge (5 hits/15s), hitbox toggle, reset (Backspace), ult refill 🟡 implemented (needs interactive pass)
- Arcade: 5-fight ladder, escalating difficulty 🟡 · Survival: waves, +25% heal between, best-wave saved 🟡

## Phase 5 — Multiplayer ✅ lobby / 🟡 in-fight
- Local PvP: **removed in overhaul** (identical binding on both PCs; no shared-keyboard 2P) ✅
- LAN (ENetMultiplayerPeer, port 47811): host/join-by-IP, lobby with char/arena/ready/format sync, host-start validation, mirror enforcement, ping round-trip display ✅ **two-process loopback re-verified 2026-12-12** (host received guest `ravana`; client received host snapshot)
- In-fight: client sends packed input (unreliable, new sx/up/down/p1/p2/k3/k4/astra schema translated opponent-relative on host), host simulates authoritatively, broadcasts positions/HP/ult/stamina/state/Surge ~12Hz, round events/rematch RPCs 🟡 (code complete; full two-instance match not yet played through headlessly)
- Disconnect: peer_gone → lobby cleanup + in-fight pause/announce 🟡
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
3. In-fight LAN replication needs a human two-PC pass (loopback lobby sync verified; breathing-room: direct-IP only, port 47811 must be forwarded for internet play).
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
- Regression after fix: `tests/ui_click_test.tscn` (19 checks), `tests/ui_nav_test.tscn` (all 11 menu buttons), `tests/ui_select_test.tscn` (8 checks), `tests/windowed_click_test.ps1` (real OS mouse). Validation suite still 70/70.

## TEKKEN OVERHAUL (2026-12-12)
- Unified opponent-relative `cmd_*` schema for human/AI/remote; camera-side signs auto-reverse movement so WASD always means "toward/away from opponent" on both PCs (identical `WASD + U/I/J/K/L`, alt preset `J K L ; '` + optional alt chords in Settings).
- `MoveDatabase`: exactly 30 moves per fighter (20 core incl. crouch/air + 6 strings + 2 throws + Divine Burst + Final Astra), hero signatures (Rama f+2 arrow, Meghnad b+4 vanish, Kumbhakarna c+3 shockwave, Baali throw damage, Hanuman air launcher…) + archetype kits for the other 35.
- New mechanics verified by executed tests: directional standing/crouch guard (lows beat stand-guard, highs whiff crouch), counterhits, string/throw execution + throw breaks, launcher juggles, downed ground attacks + wake-up attacks, Surge/Burst/Astra meter flow, AI cmd emission.
- Validation: **139 passed / 0 failed** (was 70). UI click 19/19, UI select 8/8, fight/story/menu 180–240-frame smokes clean, LAN loopback re-verified. `ui_nav_test` hangs under `--headless` on this machine (passes windowed per earlier runs; click/select tests cover the menu headlessly).

## AAA character upgrade (2026-12-12) — MPFB GLB roster ✅/partial
- 43/43 fighters generated as rigged GLBs via tools/character_pipeline (MPFB2/Blender 5.3): game_engine 53-bone rig, 17 baked clips each (idle/walk/run/punches/kicks/guard/crouch/hit/air/dash/throw/surge/ult/victory/defeat), ~21-31k polys post-decimation, diffuse<=1024/normal<=512 textures, ~4-6 MB per GLB (233 MB total roster). Editable .blend per character in assets/blender/ (90 MB total, unpacked by design). See CHARACTER_ASSET_STATUS.md per-character table.
- Faction dressing: Vanara tails (13), Jatayu wings, Trishira extra heads, Ravana ten-head crown, Kumbhakarna 3.18 m giant scale, Tataka female base with Indian female skin, tinted skins/garments/weapons (wooden bow, crude sword, custom spear/axe/gada fallbacks).
- Action camera (Phase D): intensity/FOV-punch/dolly + victim focus adapted from clintcan/3d-fighter ActionCamera (MIT) into CombatCamera.add_impact(), wired in Fighter.take_hit/shockwave/Final Astra. Neutral framing unchanged.
- External repo audit complete (EXTERNAL_REPO_AUDIT.md): 3d-fighter integrated (camera), Ara/AssetFurnace/Rocketbox evaluated-not-used, MetaHumanForBlender GPL / char-kit unlicensed / Paragon UE-only excluded. MPFB packs 47/48 installed (haireditor 404 blocker recorded).
- Remaining honest gaps: garments are tinted MPFB library pieces, not bespoke sculpted Ramayana armour (future hero sculpt pass); no LOD chain yet; 1080p FPS on RTX 3050 still to measure interactively; character-select animated GLB previews not yet wired.
