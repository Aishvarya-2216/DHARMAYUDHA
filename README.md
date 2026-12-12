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
- **Online (LAN)** — Host/Join by direct IP (port 47811), lobby + ready + synced picks, host-authoritative fights, ping display. Both players use the identical keyboard binding on their own PC (no shared-keyboard 2P, no controllers)
- **Story Mode** — 10 chapters (Valmiki Ramayana-guided), exploration, dialogue, checkpoints,
  and Tab-wheel warrior switching (Ch.6 Lanka Battlefield is the free-switch demo)
- **Training / Arcade (5-fight ladder) / Survival waves**
- **Encyclopedia** — all 43 warriors with bios, specials, ultimates
- 13 arenas · best-of-3 rounds · 30-move lists per fighter (directionals, strings, throws with
  breaks, launchers/juggles, wall splats, downed + wake-up attacks), Divine Surge/Burst, Final Astras

## Controls (identical for both players — vs CPU and LAN)
| Action | Key |
|---|---|
| Move (auto-reverses with sides) | WASD / Arrows |
| Left punch / Right punch | U / I |
| Left kick / Right kick | J / K |
| Throw (1+3) / Throw (2+4) | U+J / I+K |
| Divine Surge, then Burst in Surge | I+J |
| Final Astra (full meter) | L |
| Guard | Hold Back (standing) · Down+Back (crouch) — no block button |
| Sidestep | Tap W / Tap S · Hold S crouch · Double-tap fwd/back dash · W+dir jump |
| Pause | Esc |
| Story: interact / switch warrior | F / Tab |

Rebindable in Settings (bind presets incl. a laptop cluster) + optional alt combo chords
(J+K Surge · U+K Throw · I+J Throw2) for keyboards with ghosting.

## Tech map
`scripts/core` (Game/Save/Audio autoloads, 13-arena DB) · `scripts/characters` (Fighter FSM,
procedural pivot-rig models, 43-def database, explorer) · `scripts/combat` (match/round/HUD,
30-move-per-fighter MoveDatabase) ·
`scripts/ai` (5-difficulty brain) · `scripts/networking` (ENet LAN) · `scripts/story`
(10 chapters + switcher) · `scripts/camera` · `scripts/input` · `shaders/divine_aura.gdshader`.
Swap-in point for future Blender GLBs: `ProceduralModel.animate()` — gameplay never touches meshes.

## Tests
`godot --headless res://tests/validation.tscn` (139 checks) · two-process LAN test `tests/lan_loopback.tscn`.
See **BUILD_STATUS.md** (implemented/partial/pending, honestly) and **TEST_REPORT.md** (actual run output).

## Export to .exe
Editor → Manage Export Templates (install) → Project → Export → *Windows Desktop* (`../build/DHARMAYUDHA.exe`).
Preset file `export_presets.cfg` is included as a starting point.

Saves live at `%APPDATA%\Godot\app_userdata\DHARMAYUDHA\dharmayudha_save.json` (Godot `user://`).
