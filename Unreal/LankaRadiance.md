# Lanka Radiance

## Divine Duel default roster

Selection follows hero identity on either player side. Duel owns timing, collision, damage and bindings. The presentation layer mounts weapons and plays clips. RamaClips and RavanaClips are player slot libraries with historical names.

|Hero|Body|Adaptation|
|---|---|---|
|Rama|RamaRoyal|Original dressed archer and Brahmastra|
|Ravana|RavanaRoyal|Original crowned fighter and hand-mounted Chandrahasa|
|Hanuman|SunWukong|Staff motion adapted to gada and aerial strike|
|Kumbhakarna|Steel|Shula thrust from Feng Mao and heavy clips from Crunch and Rampage|
|Lakshmana|FengMao|Sparrow draw, aim, release and fast shot|
|Meghnad|Gideon|Sparrow bow motion and guardable serpent binding|

Keep Champions installed. Each of the four other slots requires its NativeRoster body and twelve matching sequences. Missing sets can trigger legacy fallback. Use -DharmaNativePreview to compare Greystone and Kwang. Costume work remains, especially Steel's armour. Check spear clearance at the HUD, grips and crown silhouettes.

### Local build

1. Follow the archived UE 5.9 preparation below through lanka_radiance.py. Keep RamaRoyal, HanumanRoyal and RavanaRoyal GLBs in Build for geometry extraction.
2. Run Scripts/native_transfers.py and Scripts/lanka_storm.py in Unreal Python. Transfers overwrite generated clips and check the target skeleton.
3. Run Blender 5.3 with --background --python Scripts/Blender/divine_gear.py and python Scripts/ability_foley.py with NumPy. Then use Unreal Python for Scripts/import_divine.py and Scripts/divine_impacts.py to generate local equipment, materials, MetaSounds and selected Niagara copies.
4. Build Win64 Shipping using the packaging steps below with staging directory Build/DivineDuel. Keep earlier builds separate. Refresh the staged inner executable on code-only builds.
5. Run Scripts/Review-Fighters.ps1 for each -Hero from 0 through 5 with -Mode Screens, then -Mode Measure -Abilities -Cap60, then -Mode Video -Abilities -Cap60 -Seconds 15. Run serially. Save combined Windows PowerShell output as UTF-16 and run python Scripts/ability_review.py path/to/log --frames. Open Build/FighterEvidence/DivineDuel/index.html. Keep the adjacent Video-Q2 directory for playback. Measure reports are independent of the 60 FPS video encoder.

### Mixed roster validation on 27 December 2026

Shipping at 1920 x 1080, Quality 2, capped at 60 on the RTX 3050 Laptop GPU with 4 GB. All six heroes landed seven of seven scripted Special inputs against a training opponent. Each run lasts about 20 seconds. The following results include stalls and exclude video recording.

|Hero|Mean FPS|P99 ms|Max ms|Frames above 33.33 ms|
|---|---:|---:|---:|---:|
|Rama|58.22|33.94|127.97|13|
|Ravana|59.98|16.67|22.34|0|
|Hanuman|54.35|73.61|97.74|42|
|Kumbhakarna|54.38|53.60|237.17|40|
|Lakshmana|45.59|101.91|147.10|107|
|Meghnad|60.00|16.67|16.85|0|

The sample peak was 862 MiB adapter-wide. Stable 60 FPS remains open. Repeat Lakshmana and Kumbhakarna with GPU and game-thread traces before attributing the stalls to a particular rig or effect. Scripted hits establish contact against an idle target. They do not measure manual input latency or prove precise grip alignment.

## Archived six-Paragon preview

The earlier preview used six locally supplied Paragon meshes and their own native animation sequences. Duel still controls damage, timing, spacing, hero names and move sets. The models are temporary stand-ins. The side-specific gameplay HUD retains the story names.

|Duel slot|Native mesh|
|---|---|
|Rama|Greystone|
|Ravana|Kwang|
|Hanuman|SunWukong|
|Kumbhakarna|Steel|
|Lakshmana|FengMao|
|Meghnad|Gideon|

Keep the EpicDuel and Champions builds intact. Keep the local branch and content private. A source checkout alone cannot supply the licensed assets.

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
