# DHARMAYUDHA

**When Dharma Rises, Adharma Falls.**

A complete, playable 3D mythological fighting/adventure foundation in **Godot 4.8 + GDScript** —
Tekken-style combat × GTA-style character switching × Ramayana story campaign. ₹0 budget:
every model, animation, sound and arena is procedural. No accounts, no paid services.

## Run it (Windows, your machine)
1. Open `project.godot` in Godot 4.8 → **Play (F5)**. Main scene = animated 3D menu (Rama vs Ravana).
2. Or from a terminal in this folder:
   `& "C:\Users\aish1\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --path .`
3. Target: Ryzen 7 / RTX 3050 4GB @1080p — start on **MEDIUM** quality (Settings in main menu).
   The HUD (bottom-left) shows live FPS. LOW drops shadows/particles and renders at 0.75× scale.

## What's in the game
- **Fight vs Computer** — any of 43 warriors vs any, 5 AI difficulties (Easy→Divine)
- **Local Multiplayer** — P1 keyboard/pad · P2 arrows+numpad/pad
- **Online (LAN)** — Host/Join by IP (port 47811), lobby + ready + synced picks, host-authoritative fights
- **Story Mode** — 10 chapters (Valmiki Ramayana-guided), exploration, dialogue, checkpoints,
  and Tab-wheel warrior switching (Ch.6 Lanka Battlefield is the free-switch demo)
- **Training / Arcade (5-fight ladder) / Survival waves**
- **Encyclopedia** — all 43 warriors with bios, specials, ultimates
- 13 arenas · best-of-3 rounds · combos, parries, grapples, projectiles, ultimates, slow-mo KOs

## Controls
| | Player 1 | Player 2 |
|---|---|---|
| Move | WASD (A/D sidestep) | Arrows |
| Light / Heavy | J / K | Numpad 1 / 2 |
| Special / Secondary | L / E | Numpad 3 / 5 |
| Ultimate | R (100% meter) | Numpad 6 |
| Block (tap = parry) | Q | Numpad 0 |
| Dodge / Jump | Shift / Space | Numpad 4 / Numpad Enter |
| Story interact / switch | F / Tab (+1/2/3) | — |

Gamepads: LB block · RB ultimate · A light · X heavy · Y special · B secondary.

## Tech map
`scripts/core` (Game/Save/Audio autoloads, 13-arena DB) · `scripts/characters` (Fighter FSM,
procedural pivot-rig models, 43-def database, explorer) · `scripts/combat` (match/round/HUD) ·
`scripts/ai` (5-difficulty brain) · `scripts/networking` (ENet LAN) · `scripts/story`
(10 chapters + switcher) · `scripts/camera` · `scripts/input` · `shaders/divine_aura.gdshader`.
Swap-in point for future Blender GLBs: `ProceduralModel.animate()` — gameplay never touches meshes.

## Tests
`godot --headless res://tests/validation.tscn` (70 checks) · two-process LAN test `tests/lan_loopback.tscn`.
See **BUILD_STATUS.md** (implemented/partial/pending, honestly) and **TEST_REPORT.md** (actual run output).

## Export to .exe
Editor → Manage Export Templates (install) → Project → Export → *Windows Desktop* (`../build/DHARMAYUDHA.exe`).
Preset file `export_presets.cfg` is included as a starting point.

Saves live at `%APPDATA%\Godot\app_userdata\DHARMAYUDHA\dharmayudha_save.json` (Godot `user://`).
