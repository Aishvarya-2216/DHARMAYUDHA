# DHARMAYUDHA — ASSET_PIPELINE_STATUS (Unreal MetaHuman → Blender → Godot)

Last updated: 2026-12-13. Git backup taken BEFORE any integration work:
branch `backup/pre-unreal-pipeline` + tag `checkpoint-pre-unreal-pipeline`
at `b30a859`, both pushed. No Godot gameplay files were modified by this
pipeline work (new files only under `tools/unreal_pipeline/` and
`tools/character_pipeline/convert_metahuman.py`).

## Detected environment (verified by execution, not assumed)
| Software | Found |
|---|---|
| Unreal Engine | `5.9.0-61469031+++UE5+Release-5.9` at `C:\Users\aish1\Epic Games\UE_5.9` (UnrealEditor.exe + UnrealEditor-Cmd.exe present) |
| UE Python | 3.13 (`Engine\Binaries\ThirdParty\Python3`), PythonScriptPlugin commandlet works headless (`-run=pythonscript`) |
| MetaHuman plugins | `Engine\Plugins\MetaHuman\*` incl. MetaHumanCharacter, plus official Python examples/tests under `MetaHumanCharacter\Content\Python\examples\` |
| UE project | `C:\Users\aish1\OneDrive\Documents\Unreal Projects\Dharmayudhaa\Dharmayudhaa.uproject` (EngineAssociation 5.9; MetaHumanCharacter + MetaHumanCoreTech enabled) |
| Existing MetaHuman | `/Game/rama` (MetaHumanCharacter, 171.7 cm archetype, hi-res textures NOT downloaded) — only character asset in project |
| Blender / MPFB2 | Blender 5.3 + MPFB2 (existing Godot pipeline, unchanged) |
| Godot | 4.8 console at `C:\Users\aish1\Downloads\Godot_v4.8-stable_win64.exe\...` |
| Fab / Quixel Bridge | detected as installed by user statement only; **not** verified/used — no Fab assets imported (see Gaps) |

## Execution-order checklist
1. ✅ **Verify UE + MetaHuman Python** — `tools/unreal_pipeline/probe_unreal.py`:
   engine 5.9.0; MetaHumanCharacterEditorSubsystem + ExportBlueprintLibrary +
   skin/sculpt/texture params all present; all 10 subsystem methods present.
2. ✅ **Test-edit Rama via Python** — `test_edit_rama.py` on a DUPLICATE
   (`/Game/_PipelineTests/rama_test`): skin committed, saved, reloaded OK;
   original `/Game/rama` untouched. Also inventoried 30 body constraints.
3. ✅ **Customization (body/face)** — `customize_character.py` +
   `manifests/rama.json`: duplicated to `/Game/Dharmayudha/rama_mh`, skin
   u=0.42/v=0.55/roughness 0.58 committed, body constraints applied
   (Height 174, Chest 106, Waist 84, Bicep 35, Across Shoulder 46 cm),
   saved. Facial sculpt beyond skin/body constraints not yet applied
   (constraint API inventoried; face sculpt params are the next increment).
4. ❌ **Rig + export one optimized character — BLOCKED (B1 below).**
   `export_character.py` written and executed twice (headless Cmd + GUI
   editor); produced **zero export files** (verified empty export dir).
   Nothing is claimed as generated. A second, local-only attempt
   (`export_geometry_local.py`: assembly build → geometry → FBX, skipping
   cloud steps) also failed deterministically:
   `Error: MetaHuman Character 'rama_mh' not ready for assembly: Character
   is not rigged.` followed by the same SlateApplication assertion crash in
   `export_geometry`. So assembly/geometry export cannot bypass auto-rig,
   and the export library crashes under `-run=pythonscript` commandlets
   (SlateApplication missing) even when launched from the GUI binary.
5. ⏳ **Blender conversion** — `tools/character_pipeline/convert_metahuman.py`
   written (FBX → merge → scale to MPFB target height → automatic-weights
   skin to existing game_engine armature/17 actions = retarget route →
   decimate ~45k → textures diffuse ≤2048/others ≤1024 → `<id>_mh.glb`).
   Not yet exercised: no FBX input exists until B1 clears.
6. ⏳ **Import Rama into Godot + verify combat** — pending B1. Until then the
   live Godot fighters remain the verified MPFB GLBs (fallback, see below).
7. ⏳ **Ravana** — no MetaHuman source asset exists yet in the UE project.
   `create_character.py` (MetaHumanCharacterFactoryNew) + `manifests/ravana.json`
   prepared; deliberately NOT run/generated before Rama validates (order rule).
8. ⏳ **Remaining 41** — not started, per order rule.

## Blocker B1 — Epic login required for MetaHuman cloud steps (genuine, reproduced)
- Headless `UnrealEditor-Cmd`: auto-rig log `Requesting Auto-Rigging for
  rama_mh...` then `Error: Auto-Rigging of Face failed with code 'Login
  Failed'`; texture request: `Error: User not logged in, please autorig
  before downloading source face/body textures`. Geometry export then
  crashed headless (`Assertion failed: CurrentApplication.IsValid()`
  SlateApplication.h:383) — export-geometry also needs the GUI editor.
- GUI `UnrealEditor.exe` attempt: EOS auth fell back to device-code polling
  (`authorization_pending`, epicgames.com/activate) — i.e. no Epic account
  session exists for the editor on this machine; a human must sign in once
  (Epic Launcher / editor account / device-code activation).
- Consequence: auto-rig (cloud) and hi-res texture download cannot run
  scripted until the user completes that one interactive sign-in. Assembly
  requires a rigged character, so there is no local-only bypass (proven by
  the `export_geometry_local.py` attempt above).
- **Unblock procedure (once):** sign in to Epic in the editor/Launcher, then
  run the export inside the GUI editor (Slate present —
  `Tools ▸ Execute Python Script…` on `export_character.py`, or
  `UnrealEditor.exe <uproject> -ExecutePythonScript=<path>`), with env
  `DHARMA_CHAR_ID=rama`, `DHARMA_EXPORT_DIR=C:/Users/aish1/AppData/Local/Temp/kilo/ue_exports/rama`
  (examples kept at `%TEMP%\kilo\rama_export_env.json`), then
  `blender --background --python tools/character_pipeline/convert_metahuman.py -- --id rama --root <repo> --fbx-dir %TEMP%\kilo\ue_exports\rama`.
- VRAM note: customization/probe runs peaked ~5.3 GB RAM (system), no GPU
  OOM observed; auto-rig is cloud-side, so the 4 GB RTX 3050 is not the
  current constraint — login is. One character at a time remains the rule.

## Fallback status (user-authorized, already live)
Per the brief ("If MetaHuman cannot run reliably … use Blender and MPFB as
the fallback"), the game continues shipping the MPFB-generated GLB roster:
43/43 GLB load test, 139/139 validation, windowed facing/clip verification
(see CHARACTER_ASSET_STATUS.md / TEST_REPORT.md at commit `b30a859`).
convert_metahuman.py writes `<id>_mh.glb` separately so the fallback live
`<id>.glb` is never overwritten until a MetaHuman conversion is verified.

## Gaps / not done (honest list)
- No MetaHuman FBX/GLB exists yet; steps 4–8 above are pending B1.
- Face sculpt (beyond skin U/V + body constraints) not yet parameterized from
  the 43 reference images; manifests currently encode skin/body deltas from
  `tools/character_pipeline/characters.json` intent (Rama blue-toned skin,
  Ravana imposing build).
- No Fab armour/clothing/weapons imported: Fab downloads require the same
  Epic account session + per-asset licence review; nothing was downloaded or
  claimed. MPFB garments/weapons remain the live wardrobe.
- Pose-copy retarget (MH skeleton ← game_engine) not attempted; v1 retarget
  is automatic-weights transfer to the existing rig (documented in the
  converter), which preserves all 17 combat clips exactly if B1 clears.
- UE-project-side artifacts created by runs (outside this repo):
  `/Game/_PipelineTests/rama_test`, `/Game/Dharmayudha/rama_mh` in
  Dharmayudhaa.uproject's Content — original `/Game/rama` unmodified.

## Files added by this pipeline work
- `tools/unreal_pipeline/run_unreal_python.ps1` — headless UE Python launcher (env-JSON config)
- `tools/unreal_pipeline/probe_unreal.py` — API/asset probe
- `tools/unreal_pipeline/test_edit_rama.py` — duplicate-edit verification
- `tools/unreal_pipeline/customize_character.py` + `manifests/{rama,ravana}.json`
- `tools/unreal_pipeline/create_character.py` — blank MetaHumanCharacter factory creation
- `tools/unreal_pipeline/export_character.py` — auto-rig → textures → geometry/DCC export
- `tools/unreal_pipeline/export_geometry_local.py` — local-only attempt (assembly→geometry→FBX); proven blocked by unrigged-character prerequisite
- `tools/character_pipeline/convert_metahuman.py` — FBX→GLB converter (retarget via existing rig)
