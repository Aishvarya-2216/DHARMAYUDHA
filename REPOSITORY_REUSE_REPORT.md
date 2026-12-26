# REPOSITORY_REUSE_REPORT.md

## Located Repositories (C:\Users\aish1\dypc)

| # | Repo | Folder | Engine | License |
|---|------|--------|--------|---------|
| 1 | NightSkyEngine | WistfulHopes-NightSkyEngine-f26e5a1 | 5.7 | MIT |
| 2 | CombatGameplay | Vinnava-CombatGameplay-b529022 | 5.4.4 | No license file found; not redistributed |
| 3 | Unreal-Melee-Combat-System | georgehuan1994-Unreal-Melee-Combat-System-dde95eb | 5.1.0 | MIT |
| 4 | MotionCombatSystem | kevinnewkevin-MotionCombatSystem-7bfb556 | 5.6.1 | God's Studio free use/copy/distribute |
| 5 | GASPALS | PolygonHive-GASPALS-948a728 | 5.7 | Polygon Hive + UE-Only (in-game use, no redistribution) |
| 6 | KatanaCombat_Demo | noahbutcher97-KatanaCombat_Demo-bc0385d | 5.6 | Epic Games All Rights Reserved badge; no permissive LICENSE file; not redistributed |

## DHARMAYUDHA Project
- Path: C:\Users\aish1\dypc\DHARMAYUDHA
- Branch: phase-2-aaa-presentation
- Commit: c13271d
- UE: 5.9 (C:\Users\aish1\Epic Games\UE_5.9)

## Inspection Findings

- NightSkyEngine: MIT; plugin + full source + real Content assets; GGPOUE4 rollback networking and CollisionEditor present.
- CombatGameplay: 944 files / ~840 MB; C++ + motion-matching locomotion + motion-warping targeting; NO LICENSE FILE (verify upstream before redistribution).
- Unreal-Melee-Combat-System: MIT; Blueprint soulslike framework (UE 5.1.0 asset-format); 2615 content files / ~1.66 GB; not migrated because asset upgrade to 5.9 and marketplace plugin dependencies (SwitchLanguage, DidItHit) require editor validation.
- MotionCombatSystem: 5.6.1; plugin + Source (targeting, AI, combat components); README grants free use/learning/build-on. Migrated and compiled.
- GASPALS: UE 5.7; content-only plugin (1261 files / ~1.21 GB, animations/audio/IK). No LICENSE file in the downloaded folder, but upstream PolygonHive/GASPALS docs state: Polygon Hive license (can build/sell games with it; cannot redistribute the content/template) and UE-Only Content under the Unreal EULA. License permits in-game use, not redistribution of the plugin/content. Not migrated into DHARMAYUDHA to avoid redistributing the sample content; reusable in-game assets would require a separate asset-level license check.
- KatanaCombat_Demo: original repo cloned to `C:/Users/aish1/dypc/KatanaClone`; 1474 LFS pointers replaced by 3148 real files / 1.508 GB via `git lfs pull`. REJECTED for migration: README/docs say `Copyright Epic Games, Inc. All Rights Reserved` and follow Epic's licensing terms; no permissive license file.

## Rejected / Blocked

- KatanaCombat_Demo: LFS objects retrieved, but Epic Games All Rights Reserved + Epic licensing terms; no permissive redistribution. Do not copy into DHARMAYUDHA.
- GASPALS: Polygon Hive license allows in-game use but not redistribution; no file-level asset audit. Not migrated to avoid redistributing sample content.
- CombatGameplay: no license file; not migrated.
- Unreal-Melee-Combat-System: MIT but UE 5.1 Blueprint assets and marketplace dependencies; migration pending editor validation.

## Migration and Integration

### NightSkyEngine (primary framework candidate)
- Source: C:/Users/aish1/dypc/WistfulHopes-NightSkyEngine-f26e5a1/Plugins/NightSkyEngine
- Destination: C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Plugins/NightSkyEngine
- Status: Plugin folder migrated, enabled in Dharmayudha.uproject, compiled in UE 5.9.
- License: MIT (retain copyright notice).
- Build fix: `Source/GGPOUE4/Private/include/connection_manager.cpp:71` mismatched `UE_LOG` format specifier; replaced with `Send completed: Connection ID: %d (result: %d).`
- Runtime use: `Duel.cpp` uses its collision-box hit/hurt model, input buffer, chains, just-guard parry, dodge i-frames, startup homing; `DuelTests.cpp` verifies these. Packaged runtime: 3/3 matches, 12,161 frames, 165.52 mean FPS, 144.5 MiB peak RHI.

### MotionCombatSystem
- Source: C:/Users/aish1/dypc/kevinnewkevin-MotionCombatSystem-7bfb556/Plugins/MotionCombatSystem
- Destination: C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Plugins/MotionCombatSystem
- Status: Plugin folder migrated, enabled, compiled in UE 5.9.
- Build fixes: `MCS_CombatCoreComponent.cpp:269` removed deleted template enum-to-string; `MCS_TargetingSubsystem.cpp:237` added `Engine/OverlapResult.h` include for `FOverlapResult`.
- Runtime use: Duel implements MCS-style startup homing/attack positioning (`Duel.cpp:98-112`) and transition/clip selection (`LankaMode.cpp:46-84`); `DuelTests.cpp` verifies homing budget and combat transitions.
- Integration: `ALankaMode::BeginPlay` registers both fighter actors with `UMCS_TargetingSubsystem::RegisterTarget` (LankaMode.cpp:119-128). MCS targeting subsystem available and functional in packaged Shipping build.
- Integration limitation: MCS's actor-component framework is not wired as the authoritative state machine; Duel remains the single authoritative simulation to avoid duplicate input/state handlers.

### Melee Combat System (Unreal-Melee-Combat-System, MIT)
- Source: C:/Users/aish1/dypc/georgehuan1994-Unreal-Melee-Combat-System-dde95eb
- Destination: C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Content/Migrations/Melee/
- Status: Assets migrated. Weapon meshes (SM_GreatSword_00, SM_Axe01, etc.) and effects now cooked into Shipping build via `DirectoriesToAlwaysCook` in DefaultGame.ini.
- Runtime use: Ravana weapon (SM_GreatSword_00) attached to Ravana skeleton socket in `ALankaMode::CreateFighters` (LankaMode.cpp:251-264). Ravana extra heads mesh (Ravana_Nine_Additional_Heads) attached via socket (LankaMode.cpp:278-295).
- Build config: `/Game/Migrations/Melee/CombatSystem/Meshes/Weapons` added to `DirectoriesToAlwaysCook`; `/Game/Fighters/Ravana/Ravana/StaticMeshes` removed from `DirectoriesToNeverCook` to allow Ravana_Nine_Additional_Heads cooking.

### Integration Status
- NightSkyEngine: compiled into UnrealEditor and packaged; runtime 3-match verification passed.
- MotionCombatSystem: compiled into UnrealEditor and packaged; runtime homing/transition behavior verified by tests; MCS targeting subsystem registered in packaged build.
- Melee Combat System: assets migrated and cooked into Shipping build; Ravana weapon and extra heads meshes verified present in IoStore container.
- Both plugin source and .uplugin committed; build artifacts excluded via .gitignore.
- The single authoritative combat state machine is `Duel::Match::Tick`; no duplicate input handlers or combat state machines were added.
- Packaging: Shipping build succeeds (0 errors, 412 warnings). Ravana_Nine_Additional_Heads.uasset (360KB) and SM_GreatSword_00.uasset (6.9KB) verified in IoStore container.
## Phase 4 public source audit

This section supersedes earlier runtime claims for the public checkout at e5c4c49. The six Windows sibling checkouts, local plugins and licensed exports were unavailable. Inspected Dharmayudha.uproject, Duel, tests, Lanka presentation and the preparation, export, Blender and import scripts. No third-party assets, code or plugins were added in this pass.

| Source | Evidence and limits |
|---|---|
| NightSkyEngine | Duel owns its fixed-step boxes, input and hit-stop. The standalone tests run without NightSky. No live NightSky collision or rollback integration established. |
| MotionCombatSystem | LankaMode calls RegisterTarget. Startup positioning and timing remain local Duel logic. Runtime plugin behavior needs the Windows build. |
| Unreal Melee Combat System | Export and Blender paths target Protector defense, dodge and hit clips, GreatSword idle, attacks 01–03 and hit, and a trimmed Zweihander cleave. Attack05 is skipped. Royal animation selection and the right-hand GreatSword attachment are present in source. Royal secondary heads come from the fighter GLB. No fresh retarget or licensed animation verification occurred here. |
| GASPALS | No runtime pose search integration established. Keep licensed content local pending compatibility and rights checks. |
| CombatGameplay | No reuse beyond general combat techniques. No redistribution permission established. |
| KatanaCombat Demo | No code or asset reuse. Redistribution rights remain unresolved. |

Only the standalone Duel simulation and Blender geometry check ran in Cloud. The historical Shipping results above do not establish performance or plugin activity for the new branch.
