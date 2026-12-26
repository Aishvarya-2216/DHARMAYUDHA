# Lanka visual review, 26 December 2026

The baseline review used the written brief. Five images arrived during the session. The final arena pass uses the lower panels of Rama vs Ravana ? Clash in Lanka for framing, materials, hierarchy and effects. The original Windows Shipping package ran in D3D12 benchmark mode. Its automatic exit follows the third match in ALankaMode. Original captures are under Build/AuditOriginal. Combat, RoundEnd and Ultimate came from the original default benchmark. The menu, solo and pose sequence in that directory used the alternate dressed rigs. Pose captures are staged views, not evidence of input latency or attack contact.

## Observations and causes

| Area | Finding | Acceptance test still needed |
|---|---|---|
| Stage and composition | Three directional lights, camera-following fill, flat-colour palace blocks and opaque emissive spheres obscured the sunset, reliefs and masonry. The painting is camera-relative, so a camera orbit lacks distant parallax. | Check lateral tracking and low angles, animated fire, shadows and temporal stability. A matte cannot supply a walkable 3D palace. |
| Bodies, faces, wardrobe | Default MetaHuman assemblies showed white tops and shorts. Only Rama had fitted external pieces. The visible rigid skirt and spikes require bind-pose and weight inspection. Cooking also warns of zero-scale joints in wardrobe candidates. | Fit both outfits, test facial detail, skin, hair cards and LOD transitions in moving close-ups. The older dressed rigs are temporary. |
| Head formation and weapons | The raw static fan was attached in head-local axes with a fixed offset. A failed weapon socket search could attach at the root. The dressed rig includes the fan and bow, and uses Mixamo bone names. The fan reads as a stack from the side and has visible air gaps from the front. | Build physical support, verify nine secondary heads through turns and check hands, bowstring and blade clearance frame by frame. |
| Movement and attacks | Duel runs at 60 ticks. Pose samples normalized clip time and assumes a common contact fraction across attack groups. Grounding uses a custom animation proxy. Damage tests rectangular volumes relative to fighter positions independently of blade geometry. | Validate planted feet and visible contact per clip. Measure controller-to-display latency. Verify parry, dodge, launcher and cancel windows against frame captures. |
| AI and multiplayer | Seeded distance and chance rules drive the opponent. MotionCombatSystem registers actors. Registration alone does not align attacks. NightSky hit handling expects its own actor and game-state types. | Test adaptation, punish choices, rollback state and desync recovery separately. Retain Duel as authority. |
| HUD and menus | The drawn health bars and timer read at distance, but selection text is small and the upper HUD crossed the crown in portrait captures. | Inspect typography, focus and navigation at native output, keyboard and controller. |
| Ultimates, sound and impact | The sequence uses a fade, camera moves, procedural beams and spheres. ImpactDust is conditional. The charge positions are fixed world offsets. No event-driven sound playback was found in the inspected Duel presentation paths. | Verify arrow and sword paths, Niagara, timed audio and transition back to control. No audio listening test was completed. |

## Reuse boundaries

The migrated greatsword is used visually. The migrated attack clips, trail materials and impact particles need skeleton, dependency and usage-right checks before integration. GASPALS has a sandbox animation blueprint with its own locomotion dependencies. CombatGameplay's attack task expects its combat interface and an AI pawn. No permissions were assumed for redistributing KatanaCombat or CombatGameplay content. None of those dependencies are counted as working combat features.

## Reproduction

Run Blender in background with Scripts/Blender/lanka_terrace.py, then run the UE editor Python commandlet with Scripts/import_terrace.py and Scripts/import_palace.py in sequence. Package Win64 Shipping with BuildCookRun and -stagingdirectory pointing to Build/RoyalCourt. Scripts/Review-Terrace.ps1 takes Screens, Measure or Video as its mode. Video uses the local FFmpeg binary under Build/VideoTools and records the game window only. Measure uses NVIDIA adapter samples and gameplay frame deltas. Quality 1 uses 85% internal resolution. Quality 2 requests 100%. A successful run alone does not establish that the historical GPU hang is fixed.


## Comparison with the five supplied images

1. The two-colour elemental shot uses dense, turbulent energy and light spill. The new lamp shader uses four octaves of animated noise, crossed surfaces and moving embers. The spells do not have equivalent volumetric detail.
2. The Tekken example separates the fighters with rim light and a bold timer. The current presentation adds rear lights, increases name and timer sizes and keeps the upper health bars. The stone still needs more varied wear, debris and contact shading.
3. The Shadow Fight example keeps the middle distance quiet behind the weapons. The palace is busier, especially in the side lanes. The center of the lattice is open to leave a clear line to the steps.
4. The Wukong example uses a bright translucent apparition with deep architectural layers. The foreground here has actual meshes. The distant court uses a generated painting on a camera-relative plane with limited translation and zoom, so it cannot match that depth.
5. The Lanka board shows burgundy sun banners, lion guardians, gold firelight on damp slate and concentric energy around the archer. The new court painting supplies the steps, banners, guardians and upper buildings. The floor, openwork rail, oil lamps, animated fire, local lights, solar arcs and arrow are rendered in engine. Close-ups still lack the reference's facial and cloth detail. The fan overlaps in profile and lacks a supporting crown. The slash path is procedural and is not a blade trace.

The original palace and character resources remain available. No reference screenshot is used as an in-game texture. The current fighter default uses the older dressed models. The command-line switch -DharmaPreviewMetaHumans opts into inspection of the incomplete assemblies. Cooking identified missing retargeter rig references and zero-scale joints in wardrobe candidates. These are unresolved.

## Evidence limits

The video is a silent game-window capture. The frame-time run is separate, uncapped, with no recording. Captures use fixed poses in the screenshot suite. NVIDIA adapter samples are periodic, so brief peaks can be missed. HZB occlusion was already disabled in the input config. Automatic exit after the final screenshot bounds the old post-victory loop. Neither this change nor clean runs isolate the original GPU failure.

## Royal court checkpoint

On this laptop the Win64 Shipping executable completed the 18-frame capture suite and a separate three-match D3D12 run at 1920x1080, Quality 2. The 13,154 measured combat frames averaged 179.05 FPS with p95 6.65 ms, p99 7.63 ms and a maximum of 23.75 ms. Five frames exceeded 16.67 ms. The largest of 114 NVIDIA adapter readings was 663 MiB. This measures sampled usage reported by nvidia-smi, not dedicated per-process residency. Seeds 118, 119 and 120 produced 2–0, 2–1 and 0–2 for Rama and matched the standalone test results. All 29 standalone assertions passed.

The first cold launch showed missing meshes. The updated version holds gameplay and input while render pipelines prepare, with a timeout. The follow-up captures were complete on a warmed machine. A clean-cache and extended stability test are still outstanding. Build/VisualReview/Compare.html pairs the provided reference with local screenshots and the silent recording made before the startup and menu text adjustments. Build/RoyalCourt/Windows contains the playable local package. These build outputs and the user's reference are local only. The source checkpoint relies on the supplied local migrations and is not a standalone asset distribution.
