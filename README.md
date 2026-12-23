# DHARMAYUDHA · Lanka vertical slice

An evolving Rama versus Ravana fighting game in Godot 4.x. The original supplied GLBs and their textures are preserved. This branch upgrades the existing project, with no engine restart. It remains a development milestone with the limits documented in evidence/QUALITY_REVIEW.md.

## Run

Import project.godot into Godot 4.8 (the version used by your latest editor changes), wait for asset import, then press F5. Use arrows and Enter to navigate. In fighter selection, left/right changes the fighter and up/down chooses one of five CPU difficulty levels. Choose Training for a passive opponent. F11 toggles fullscreen.

The Windows ZIP contains DHARMAYUDHA.exe and DHARMAYUDHA.pck. Extract both and keep them together. Windows execution is not verified from the Linux Cloud machine.

| Action | Keyboard |
|---|---|
| Walk and back guard | A / D |
| Sidestep into / out of the screen | W / Q |
| Crouch, low guard | S, S + back |
| Jab / cross | U / I |
| Kicks | J / K |
| Throw or throw break | H or U + J |
| Special / full-meter ultimate | L |
| Crouching special | S + L |
| Timed parry | O |
| Jump | Space |
| Pause | Esc |
| Display bone contact segments | F2 |
| Training move list | Tab |

Settings remaps keyboard and gamepad buttons. A gamepad left stick moves in the arena plane. Double-tap a direction for a dash. Hold forward/back/crouch while attacking for directional variants. Attack while airborne, stepping, or rising from crouch for additional routes. Try jab → cross → rising uppercut after confirming a hit. Use back guard to block mids/highs and crouching back guard against lows. Parry has a brief window and a cooldown. It does not stop throws or low attacks.

The current move database contains 32 profiles per fighter. Related techniques use supplied clips with different timing, travel and properties. There are not yet 60 independently authored techniques per fighter. The training list shows startup / active / recovery frames at the fixed 60 Hz simulation rate.

See [the uploaded resource pass](UPLOADED_RESOURCES.md) for the 38 motions retargeted onto each original rig, selected move windows, grip corrections and Kenney CC0 particle assets.

## Architecture

- warrior.gd handles fixed-step state, animation sampling/blending, root correction, foot IK, hand grip correction, defensive state and damage.
- moves.gd contains fighter-specific names, inputs, frame data, hit levels, travel and knockdown properties.
- collision.gd tests animated capsules and swept distal limb, blade and arrow segments. lanka.gd gathers all contacts before committing damage, so same-frame attacks can trade fairly.
- stage.gd builds actual modeled Lanka architecture, batches repeated geometry, and manages lighting, fire, smoke, embers, camera and impacts. The old Lanka image is retained as an unused reference.
- controls.gd, hud.gd and sound.gd handle settings, presentation and generated audio. tools/make_score.py regenerates the original synthesized theme. It is not a sampled orchestral recording.

## Testing and evidence

Run current checks with `godot --headless --script verify.gd`. These check contact geometry, parries, guard, throws, meter use, source animation availability and order-independent trades. Graphical runs are separate.

Use [the Windows runner](tools/WINDOWS_QA.md) for real Forward+ windows, three rounds per preset, screenshots, frame timing, hardware telemetry and a separate AVI recording. Use `godot --path . -- --qa --qa-preset=1 --qa-rounds=3 --qa-output=C:/results` for the in-game controller. `tools/showcase.tscn` provides separately staged demonstrations of movement, attacks, guard, parry, combos and ultimates. It resets between scenarios and is distinct from the full CPU rounds.

See evidence/QUALITY_REVIEW.md and evidence/UPGRADE_STATUS.md for the actual review and outstanding work. Legacy prototype test scripts and results are archival. Current assertions replace their old distance-contact assumptions. Cloud execution and Windows export use the available Godot 4.7.2 engine. Your Godot 4.8 project metadata and mouse-menu changes are preserved.

## Assets

Original uploaded binaries remain in originals/. Playable copies in fighters/ avoid singular zero-scale weapon keys through prepare.py. No mesh, texture or skin was regenerated. Runtime corrections leave the source binaries unchanged.

The floor textures are Stone Tiles 02 from Poly Haven, CC0, https://polyhaven.com/a/stone_tiles_02. Cinzel uses the SIL Open Font License in OFL.txt. Godot license and third-party notices are included. Kenney particle textures use CC0 with their included license. The uploaded motion provenance and pending effect packs are recorded in UPLOADED_RESOURCES.md. New architecture, shaders, procedural effects and synthesized theme were authored for this project without third-party paid inputs. Original uploaded character, weapon and animation attribution follows the supplied files and prior repository notes preserved on the backup branches.
