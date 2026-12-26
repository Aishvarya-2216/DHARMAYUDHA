# DHARMAYUDHA continuation prompt

Continue on the existing Windows workstation at C:/Users/aish1/dypc/DHARMAYUDHA/Unreal. Start by checking Git status and reading this handoff. Preserve the current working tree on phase-2-aaa-presentation and the original assets. Do not reset, clean, or check out the public checkpoint over the local project. The public phase-3-fighter-checkpoint branch is a source and court art snapshot based on origin/main. It requires local dependencies. Keep raw Marketplace content, licensed animation data, MetaHumans, derived Royal fighter assets and third-party plugins local. Use the installed MotionCombatSystem and NightSkyEngine versions under Unreal/Plugins including the local MCS_DebugViewportDrawer.cpp compatibility fix. Do not purchase anything or publish third-party assets.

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
