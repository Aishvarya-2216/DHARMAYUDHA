# DHARMAYUDHA — ASSET_LICENSES

Date: 2026-12-12. ₹0 budget respected: no paid assets, services, plugins or subscriptions were used.

## Game-generated fighter models (in this repository)
- All 43 fighter GLBs in `assets/models/characters/`, their `.blend` sources in
  `assets/blender/`, sidecars/reports, and runtime texture copies were generated
  locally by `tools/character_pipeline/generate_character.py` (MPFB2 inside
  Blender 5.3) from parameters in `tools/character_pipeline/characters.json`.
- Custom-built geometry (Ravana ten-head crown, Vanara tails, Jatayu wings,
  Trishira extra heads, fallback bow/sword/spear/axe/gada weapons) is original
  work created by this project's generator scripts.

## MPFB / MakeHuman community assets used as generation input
- The generator consumes locally installed MakeHuman/MPFB community asset packs
  (official packs from files.makehumancommunity.org, installed 2026-12-12 into
  the user's MPFB data directory; 47 of 48 packs installed —
  `haireditor` listing 404s on both mirrors, see EXTERNAL_REPO_AUDIT.md).
- Packs actually consumed by generated fighters include (per
  `assets/models/characters/<id>.report.json` "assets_used"):
  skins (young/middleage asian male, cutoff3d indian female enhanced),
  `long01`/`short01` hair, eyebrows/eyelashes, `rehmanpolanski_viking_tunic`,
  `matcreator_mc-scifi-armor_guardian`, `culturalibre_wooden_bow`,
  `joepal_crude_sword`, plus MPFB `game_engine` rig and eye materials.
- Each MakeHuman community pack ships its own licence file inside the pack
  (packs are distributed under CC0 / CC-BY terms by their authors; e.g.
  suits01/02/04/05 and dress01/02 are `*_cc0.zip`, jewelry01/02 CC-BY).
  Installer manifest with per-pack results:
  `C:\Users\aish1\AppData\Local\Temp\kilo\mpfb_manifest.json` (local machine;
  regenerate with `install_mpfb_packs.ps1` from the same temp folder).
  **Action for release:** re-verify each consumed pack's licence file in the
  local MPFB data directory and copy CC-BY attributions here before any
  commercial distribution. MPFB/MakeHuman body assets are free to use in
  games including commercial ones under their pack terms.

## Reference images
- `assets/references/characters/*.png` (43) are the project's own character
  concept/reference images (original artwork for this project); they are
  design references only and are not shipped as game assets at runtime.

## Code adapted from external repositories
- `scripts/camera/combat_camera.gd`: action-camera intensity/FOV-punch/
  victim-focus response adapted from `ActionCamera`
  (`scripts/camera/action_camera.gd`) in
  https://github.com/clintcan/3d-fighter — MIT License, Copyright (c) 2026
  Clint Christopher Canada. Adapted, not copied wholesale; neutral framing
  behaviour of this project is unchanged at zero intensity.
- Full audit of all seven requested external repositories (including why
  MetaHumanForBlender [GPL-3.0], char-kit [no licence], Paragon/Epic content
  [Unreal-only], Rocketbox [research-use documentation], Ara 3D Gen [MIT,
  evaluated], AssetFurnace/3D-GENERATOR [Apache-2.0, evaluated] were not
  integrated): see `EXTERNAL_REPO_AUDIT.md`. No other third-party code or
  assets were copied into this repository. Audit clones live outside the
  project at `C:\Users\aish1\dharmayudha_external_audit\` (git-ignored).

## Engine / tools
- Godot 4.8 (MIT), Blender 5.3 (GPLv3 — generated output is not encumbered),
  MPFB2 (GPLv3 tool; generated models are usable in games per asset/mhclo
  terms above). No paid services were used at any stage.
