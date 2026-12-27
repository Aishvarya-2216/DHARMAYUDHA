# Lanka Radiance

The requested default roster uses six locally supplied Paragon meshes and their own native animation sequences. Duel still controls damage, timing, spacing, hero names and move sets. The models are temporary stand-ins. The side-specific gameplay HUD retains the story names.

|Duel slot|Native mesh|
|---|---|
|Rama|Greystone|
|Ravana|Kwang|
|Hanuman|SunWukong|
|Kumbhakarna|Steel|
|Lakshmana|FengMao|
|Meghnad|Gideon|

Use -DharmaRoyal to compare the existing Champions roster. Keep the EpicDuel and Champions builds intact. Keep the local branch and content private. A source checkout alone cannot supply the licensed assets.

## Local rebuild

In the existing UE 5.9 project with all six Paragon packs mounted, run Scripts/audit_library.py in Unreal Python to refresh Build/Library.json. Run Scripts/native_lineup.py for the isolated mesh and animation copies, then Scripts/lanka_radiance.py for the six additive materials. Existing native copies are reused. The material generator replaces the expression graphs of its six named materials. Avoid hand editing those generated graphs.

Build Dharmayudha Win64 Shipping, then run BuildCookRun for Windows Shipping with -skipbuild -cook -stage -pak -iostore and -stagingdirectory pointing to Unreal/Build/Radiance. Check for failed material compilations even if automation exits successfully. Scripts/Review-Fighters.ps1 checks executable hashes before starting. Run -Mode Screens with default hero and heroes 2 through 5, then Tour, Measure and Video separately at -Quality 2. The tour accelerates the simulation and the video is resampled. Use only the normal-speed Measure report for performance. Evidence is saved in Build/FighterEvidence.

## Further work

Prioritize effect readability, temple depth and frame pacing. Compare WideLanka, projectile and both ultimate frames with the supplied Lanka reference. Verify hit poses in motion before adjusting the generic strike landmarks per clip. Rig-specific idle and attack clips are a visual substitution. Their weapons, guard poses and contact timing still need dedicated review. Keep the 60 Hz simulation authoritative and retain the existing story roster as a fallback.

## Verified preview

Build/Radiance/Windows is the separately staged native preview. All 2,084 packages cooked, the six material shaders passed the second cook, and six runs captured 108 frames. The local Build/FighterEvidence/ParagonSix/index.html gallery provides stance and power views plus six selected PNGs. The screenshots are scripted in the game. Kwang reads dark against the central stair. The native models have mismatched story gear, notably Greystone casting a bow attack with a sword. Do not treat these as finished Ramayana designs.

## Production allocation after preview

Run Scripts/resource_assignments.py after refreshing the local registry export. It writes the recursive folder inventory, license filename hints, per-product assignments, animation tags and effect paths into Build. Run Scripts/production_sources.py to resolve exact candidates and check package headers. The 16 entries include shared Sparrow clips. These checks are separate from editor compatibility, license clearance and actual retargeting.

Keep the existing MetaHuman bodies for Rama and Ravana. Test Greystone movement and Sparrow archery on Rama, then Kwang and Greystone sword moves on Ravana. Use Feng Mao and Sparrow for Lakshmana, Wukong for Hanuman, Sevarog with Sparrow and Gideon effects for Meghnad, and Rampage, Crunch and Steel for Kumbhakarna. Treat the animated meshes in this preview as references. Keep the playable preview available until replacements pass side-by-side combat tests.

NightSkyEngine, Monolith and Unreal-Melee include MIT notices for their code. Preserve those notices and review separate third-party dependencies. Asset presence does not establish reuse rights. Consult the local repository report, check individual Fab entitlements, keep KatanaCombat_Demo and CombatGameplay evaluation-only, and confirm GASPALS and MotionCombatSystem terms before further transfers. Retain Duel as the authoritative state machine.

## Shipping validation on the RTX 3050 Laptop GPU

Monolith project_query matched 14 unique production packages plus the Lanka map. The 16 assignments share Sparrow's archery clip. Run Scripts/monolith_sources.py while the project's Monolith editor is listening. This checks package names and classes only. Direct Unreal inspection confirmed five local-space additive Hurt clips and one mesh-space rotation offset on Kwang. The animation proxy now applies these to Ready before blending.

The first preview completed 15 distinct matchups and 108 scripted screenshots. Before the additive fix, three uncapped Q2 matches at 1920 x 1080 averaged 155.31 FPS with an 8.49 ms P99. Do not infer stable 60 FPS from that result. After the fix, the same seeds and Q2 with Review-Fighters.ps1 -Mode Measure -Cap60 averaged 55.09 FPS, 53.11 ms P99, 12.06 FPS 1% low and 1178 MiB peak sampled adapter usage. The frame pacing target is open. Profile the stalls and retest identical builds capped and uncapped. Inspect knockdown root travel at the edge of the camera. The corrected silent recording is in Build/FighterEvidence/Video-Q2/20261227-132636-517-hero-1/Lanka.mp4.
