# DHARMAYUDHA continuation prompt

Continue on the existing Windows workstation at C:/Users/aish1/dypc/DHARMAYUDHA/Unreal. Start by checking Git status and reading this handoff. Preserve the current working tree on phase-2-aaa-presentation and the original assets. Do not reset, clean, or check out the public checkpoint over the local project. The public phase-3-fighter-checkpoint branch is a source and court art snapshot based on origin/main. It requires local dependencies. Keep raw Marketplace content, licensed animation data, MetaHumans, derived Royal fighter assets and third-party plugins local. Use the installed MotionCombatSystem and NightSkyEngine versions under Unreal/Plugins including the local MCS_DebugViewportDrawer.cpp compatibility fix. Do not purchase anything or publish third-party assets.

## Phase 4 source checkpoint on phase-4-contact

Cloud work started from e5c4c49 on main, which has the same tree as 8addeb6. The Windows working copy, a6e2dde, was inaccessible and untouched. Preserve local changes and licensed dependencies. Apply the source patch on a separate branch after checking for conflicts with the Windows tree. No derived meshes or third-party data are included.

### Verified in Linux

- Compiled Duel.cpp and DuelTests.cpp with GCC C++20, warnings as errors, AddressSanitizer and UndefinedBehaviorSanitizer. All 85 checks passed, including the original 35. Seed results were unchanged from this Linux baseline. Seed 118 finished 2–0 in 1313 ticks, 119 finished 2–1 in 1820 and 120 finished 0–2 in 988. Ticks exclude hit-stop and do not measure render speed.
- A guard spends one contact but cannot unlock Attack02. Repeat L after damage can chain during the first five recovery ticks. Attack02 starts in 18 ticks and preserves meter if Attack01 filled it. A buffered repeat on first contact connected through pushback at 100, 185 and 280 cm initial spacing in both directions. At 285 and 300 cm the first swing missed. Reach is 245 cm after startup homing. A late follow-up can leave a defensive gap. No promise of a true combo for every input time.
- Hit-stop now retains command edges in Match. Dodge has a short recovery buffer. Impact markers use pre-push torso bounds and sampled projectile height. Melee is still box-based. The revised sword reach and timing require comparison with rendered blade motion.
- Ran prepare_fighters.py on both public GLBs and ran Blender 4.3.2 with the geometry check below. Rama had 28,783 vertices and Ravana 34,992. Checks cover finite positions and normals, weights, indices, and disjoint secondary head bounding boxes in bind pose. Rama has new weighted waist layers, hem, beading and trim. Ravana retains nine textured secondary heads above the main face, supported by collars and fluted armour. No independent facial motion was added.
- Python syntax passed for import_duel_fighters.py. Unreal material compilation is pending. Verify the packed roughness and metallic texture resolves, samples linearly and retains skin and ornament contrast.

From Unreal after prepare_fighters.py, run the following without writing Royal outputs.

~~~powershell
& "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python-exit-code 2 -t 4 -P Scripts/Blender/duel_fighters.py -- --check-geometry
~~~

### Required Windows validation

First inspect the original footage and board listed below. Only older Phase05 images were present in Cloud. Back up Royal, then follow the existing export, full Blender and import steps below. Keep the corrected retargeter. Verify the new wrap through kicks, rigid gorget during neck turns, primary face visibility, shoulder clearance, blade grip, grounded soles and material response. Avoid adjustments to hair, IK, crown spacing or camera based only on mesh counts.

Use a Development build with -DharmaContact. Green or blue shows the hurtbox or invulnerability, red shows active strikes, orange spent, silver inactive, cyan limb and bow samples, yellow weapon paths and white impact markers. Compare CONTACT log ticks against slow motion. Socket markers sample render updates and may lag animation evaluation. The overlay is excluded from Shipping.

Run the Shipping build and cook instructions below. Review-Fighters.ps1 now compares staged and built executable hashes, stores timestamped runs under each mode directory and requests 45 seconds by default in Video. Verify duration and scene coverage independently. Measure without recording. DuelBenchmark.txt includes fight-only median, p95, p99, frames above 16.67 and 33.33 ms and reciprocal mean time of the slowest rounded-up 1%. Adapter CSV samples include all adapter users. RHI texture counters are partial. Use Insights separately for CPU, GPU, animation, draws, streaming, particles and shader stalls.

No UE build, render, footage, reference comparison, Windows script execution or RTX measurement was possible in Cloud. The introductions, cinematic ultimates, Niagara, further animation integration, hair, facial and anatomical development remain open. No new Shipping executable exists for this checkpoint.

## Review before editing

Run Build/Champions/Windows/Dharmayudha.exe. Review Build/FighterEvidence/Video-Q2/Lanka.mp4 (15 seconds of silent automated Shipping combat, 1080p60 recording), the 18 Screens-Q2 captures and FirstFit/WideLanka.png. Compare against Downloads/Rama vs Ravana_ Clash in Lanka.png and the other supplied references after every major upgrade. Preserve Lanka, its lighting, flames, HUD and Ravana armour. The latest cook succeeded and 35 standalone checks passed. Capture cadence is not a frame-time measurement. Do not reuse earlier court-only performance results. This is a playable intermediate pass, well short of the reference.

## Highest priority

1. Inspect actual contact in slow motion first. Trace blade base, tip, fist, ankle, opponent hurtboxes and the fixed 60 Hz Duel.cpp hit tick together. Correct weapon grip and retarget timing in LankaMode.cpp and Scripts/Blender/duel_fighters.py. Keep gameplay deterministic. Check facing swaps, overshoot, foot slide, crouch, landing, grounded soles and guard. Add constrained foot IK and pelvis correction where justified. Test L follow-up after Chandrahasa on hit, block and whiff, especially Spent on guard and pushback range. Test buffered dodge, hit-stop, combo windows and directional reactions. Extend DuelTests.cpp and rerun seeds 118–120.
2. Refine Rama’s fitted pleated saffron dhoti, skin shading, hair, ornaments, bow and quiver. Check cuffs, cloth intersections and arrow placement during kicks. Refine Ravana’s ten distinct heads, neck support, crowns, shoulder anatomy and sword hand. Remove visible spokes and head overlap without losing his silhouette. Current /Game/Fighters/Royal/RamaRoyal and RavanaRoyal use dressed Mixamo rigs. MetaHuman preview is incomplete and opt-in via -DharmaPreviewMetaHumans. Keep the working rigs until a measured replacement wins in motion.
3. Review REPOSITORY_REUSE_REPORT.md against actual code. Melee clips are sampled and retargeted. NightSky and MotionCombatSystem being installed does not demonstrate active motion matching. Evaluate permitted GASPALS locomotion, Unreal Pose Search, Control Rig, Niagara, Fab and Quixel within the GPU budget. Verify rights before using CombatGameplay and KatanaCombat_Demo. Keep GreatSword, Knight Zweihander and Protector local. Improve blade trails and impacts in LankaStage.cpp, then introductions, Brahmastra release and Ravana’s ultimate. Frame both fighters, feet and crown tips through crossovers. Prefer targeted changes to rewrites.

## Reproduction from Unreal in PowerShell

Keep the working local Content/Migrations/Melee and Content/Characters/Mannequin_UE4/Meshes, original ../fighters GLBs and /Game/Fighters/Rama/KodandaFinish materials. Back up Royal before reimporting. Only regenerate when needed. Avoid the rejected stock IK bake in Build/RejectedDuelMotion which displaced feet by about 57 cm.

~~~powershell
$ue="$HOME/Epic Games/UE_5.9/Engine"
$project="$PWD/Dharmayudha.uproject"
python Scripts/prepare_fighters.py
& "$ue/Binaries/Win64/UnrealEditor-Cmd.exe" $project -run=pythonscript "-script=$PWD/Scripts/export_melee_motion.py" -unattended -nop4 -nosplash -stdout
& "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python-exit-code 2 -t 4 -P Scripts/Blender/duel_fighters.py
& "$ue/Binaries/Win64/UnrealEditor-Cmd.exe" $project -run=pythonscript "-script=$PWD/Scripts/import_duel_fighters.py" -unattended -nop4 -nosplash -stdout
& "$ue/Build/BatchFiles/Build.bat" Dharmayudha Win64 Shipping "-Project=$project" -MaxParallelActions=4
& "$ue/Build/BatchFiles/RunUAT.bat" BuildCookRun "-project=$project" -noP4 -platform=Win64 -clientconfig=Shipping -skipbuild -cook -stage -pak -iostore "-stagingdirectory=$PWD/Build/Champions" -unattended -utf8output
~~~

Check each exit code and confirm the staged Shipping executable matches Binaries/Win64. Run Scripts/Review-Fighters.ps1 separately with -Mode Measure, -Mode Screens and -Mode Video at -Quality 2. Video uses imageio-ffmpeg installed under Build/VideoTools. Measure first without recording, on the RTX 3050 Laptop 4GB at 1920x1080. Check repeated rounds, supers, frame-time percentiles, frames over 16.67 ms and peak adapter memory. Target stable 60 FPS with VRAM headroom. Report evidence, remaining visual defects, any unavailable dependencies and exact build and footage paths. Stop after one verified improvement if credits are low.
