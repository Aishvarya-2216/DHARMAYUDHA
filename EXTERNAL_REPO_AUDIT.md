# DHARMAYUDHA — External Repository Audit

Date: 2026-12-12. All seven requested repositories were cloned shallow
(`git clone --depth 1 --filter=blob:none`) for audit. They were initially
cloned into `external_repositories/` inside the project, which made the
Godot editor attempt to import ~24 GB of unrelated files (this stalled
imports); the clones were then moved outside the project to
`C:\Users\aish1\dharmayudha_external_audit\` (same commit history, not
tracked by git). Each was audited by
file inventory, licence-file inspection, and README review before any
integration decision. **No third-party asset files were copied into the game
except where noted below.**

## 1. `clintcan/3d-fighter` — INTEGRATED (code, MIT)
- Godot 4.8 fighting game, MIT licence (Copyright 2026 Clint Christopher Canada).
- 1,124 files incl. `.gltf` fighters and UAL animation GLBs
  (`assets/characters/fighter_basic/UAL1_Standard.glb` etc.).
- Decision: our combat was already Tekken-style (command inputs, sidestep,
  throws, launchers, parries) and more complete than this repo's core loop, so
  no gameplay code was replaced. **Adopted (adapted, not copied wholesale):**
  the dynamic action-camera response from `scripts/camera/action_camera.gd`
  (hit-intensity build, FOV punch on heavy/counter hits, dolly-in and
  victim-focus aim) into `scripts/camera/combat_camera.gd`
  (`add_impact()`), wired from `Fighter.take_hit()`, shockwaves and Final
  Astra. Neutral framing at zero intensity is unchanged. Attribution in
  ASSET_LICENSES.md.
- UAL animation GLBs not integrated: their rig (Mixamo-style) differs from our
  MPFB `game_engine` rig and our baked action set already covers the same
  clip list. Recorded as evaluated alternative, not used.

## 2. `TMHSDigital/Free-Game-Dev-Assets` (Paragon catalog) — REFERENCE ONLY
- CC0-1.0 catalogue of 466 asset sources (index/data only, no usable models).
- The Paragon character assets themselves are Epic free content licensed for
  Unreal Engine use; they cannot be shipped inside a Godot game, and no paid
  store was used (₹0 rule). Not integrated. The catalogue remains a useful
  reference list inside the audit clone.

## 3. `MMWilliams/char-kit` — REFERENCE ONLY (no licence)
- 16 MakeHuman-built `.glb` characters, each with 66 animation clips on a
  shared 22-bone UE5-named rig, plus a machine-readable `manifest.json` with
  fight-sync timing.
- **No LICENSE file in the repository** → all rights reserved by default;
  assets must not be redistributed or shipped. Not integrated. Its clip
  naming/timing manifest was read as a reference for animation-sync ideas.

## 4. `TuriaArt/3d-gen-TU` (Ara 3D Gen) — EVALUATED, NOT USED
- MIT-licensed (Josh Ola / Ara 3D Gen contributors) browser/self-hosted
  character generator (TypeScript, 48 animations, GLB/FBX/OBJ export,
  presets incl. African/Dahomey warriors).
- Evaluated as an alternative image/text-to-character path. Not used because
  the proven MPFB pipeline (already generating all 43 fighters with the
  `game_engine` rig our Fighter code consumes) covers the same output with
  fewer moving parts on this Windows RTX 3050 4 GB machine. Kept in the audit
  clone for future reference; no code or assets copied.

## 5. `rollno01-dot/3D-GENERATOR-` (AssetFurnace) — EVALUATED, NOT USED
- Apache-2.0; "one sentence / one picture in, rigged animated GLB out",
  21 animation presets, Pixal3D/TRELLIS.2/Hunyuan3D backends, Pixel Match
  texturing, low-poly cleanup.
- Evaluated seriously as the image-to-3D route. Not adopted for this batch:
  heavyweight local diffusion/3D backends (multi-GB model downloads, VRAM
  pressure on a 4 GB RTX 3050) plus a new rig standard would have required
  re-verifying every clip/facing/sidecar against code that already works.
  The instruction-approved fallback (lightweight MPFB/Blender pipeline) was
  used instead. If a future pass wants reference-image-faithful faces beyond
  MPFB parametrics, AssetFurnace is the recorded first candidate to trial for
  a single hero character before any roster-wide change.

## 6. `Microsoft-Rocketbox` — EVALUATED, NOT USED
- 115 rigged avatars + animals (728 FBX), `LICENSE.md` is MIT text, but the
  library is documented/for research-academic use ("now available for
  research and academic use", crowd simulation/VR embodiment).
- Not integrated: modern-dress contemporary humans requiring full costume/
  weapon redesign to become Ramayana fighters, FBX→GLB conversion + retarget
  to our `game_engine` rig still owed, and 23 GB clone size. The MPFB bases
  already provide equivalent rigged-human starting points. Recorded as a
  possible base-mesh library for a future sculpt pass; nothing shipped.

## 7. `kvriel/MetaHumanForBlender` — REFERENCE ONLY (GPL-3.0)
- GPLv3, unofficial bridge for Epic MetaHuman assets into Blender and back to
  Unreal Engine 5. Requires MetaHuman assets obtained from Epic (Unreal-only
  licence); cannot ship MetaHuman-derived models in a Godot game, and GPL code
  was not integrated into the project. Reference only.

## MPFB asset packs (the pipeline actually used)
- Installed from the official MakeHuman community asset servers into the
  user's MPFB data directory on 2026-12-12: 47 of 48 packs installed
  (system assets, skins01–03, hair01–03, clothes/materials packs, jewelry01–02,
  suits01–05, dress01–03, equipment01–03, poses01–05, bodyparts, arms, ears,
  animal01–04, …). Manifest: `C:\Users\aish1\AppData\Local\Temp\kilo\mpfb_manifest.json`
  (pack licences are carried inside each pack by MakeHuman; see
  ASSET_LICENSES.md).
- Genuine blocker: the `haireditor` pack listing returns 404 on both
  `files.makehumancommunity.org` and `files2.makehumancommunity.org`
  ("no zip listed"). Workaround used: hairs/hair materials from hair01–03 +
  system_hair_materials01/02 packs, which installed successfully.
