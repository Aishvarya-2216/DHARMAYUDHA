# Quality review

These are conservative internal review scores, not independent ratings or percentage estimates of work remaining. Full points require the stated target to be demonstrated, including physical hardware testing. The benchmark reference is a commercial fighting game. No commercial parity is claimed.

The starting score is based on the prototype recordings and its documented tests. The current score is based on the rendered Lanka milestone, contact checks and the listed limitations. Review dates refer to this development session.

| Category | Weight | Prototype | Current milestone | Evidence and deductions |
|---|---:|---:|---:|---|
| Character graphics | 15 | 5 | 5 | Original meshes preserved, working PBR materials. Facial expressions, hair simulation and wardrobe refinement absent. |
| Combat | 20 | 5 | 10 | Bone capsules, swept fist/foot/blade/arrow tests, fair trades, guard, parry, launch and wall rules. 32 profiles per fighter share source animations. 60 meaningful techniques and competitive balance remain open. |
| Animation | 15 | 2 | 5 | Root drift removal, sampled pose blending, analytic foot placement, sword hand grip correction, character-specific generated reaction/throw/victory offsets. Visible pose and foot artifacts remain. |
| Environment | 10 | 2 | 4 | Fully modeled procedural palace, gate, towers, court, pillars, terrain and rubble. Materials and detail still look stylized. Bespoke production art and LOD refinement are needed. |
| VFX and cinematics | 10 | 2 | 4 | Bone-following blade trails, distinct ultimate charge and camera angles, fire, smoke and embers. Effects are preliminary and lack high-end compositing. |
| Camera | 5 | 2 | 3 | Smooth two-fighter framing, entrances, ultimate focus and KO camera. Needs more side-switch and extreme-position inspection. |
| AI | 5 | 1 | 2 | Five reaction/defense levels, recovery punish choices, hit-confirm routes and repeated-attack memory. No statistical balance study. |
| Audio | 5 | 1 | 2 | Original synthesized theme, impacts, clash, grunts and ambience. These are not recorded voice performances or an orchestral production. Speaker playback unverified. |
| UI and UX | 5 | 2 | 3 | Remappable controls, difficulty selection, frame-data list, updated fight overlay and separated special labels. Portrait and menu transition work remains. |
| Performance and stability | 10 | 2 | 2 | Rendered matches and contact checks pass. Software rendering remains slow. RTX 3050 Forward+ benchmarks and long-duration native Windows stability are unverified. |
| **Total** | **100** | **24** | **40** | A functional development milestone with substantial visual and content work remaining. |

## Observed defects and fixes

The original sequential damage loop gave the first fighter unfair same-frame priority. Contact snapshots and deferred commits fix this. Counters and guard decisions are captured before either hit mutates an actor.

Animations contained large root translations that moved meshes away from their gameplay bodies. Horizontal root removal and explicit move travel reduce this. The audit also exposed incorrect left/right leg assumptions in several kick clips. Their hit segments now use the actual striking foot.

The imported sword could appear away from its hand. It now receives a corrected right-hand transform, and the left arm uses an analytic grip target. The collision segment follows that same blade transform. This is an improvement, with further pose inspection required.

The first modeled stage was too flat, bright and close to the camera, and its ground did not extend under distant architecture. Stone normal mapping, revised lighting, modeled relief, a farther palace and extended terrain address those defects. It remains below the supplied visual reference's detail.

Special names overlapped and appeared over KO text. The HUD now separates the labels and suppresses them outside combat. The demonstration driver initially called one extra physics step after its final scene. A bounds guard and disabled game physics correct the exit.

## Remaining limitations

The scene has original procedural architecture and repeated meshes, rather than production sculpted environment assets. Hair and cloth simulation, facial acting, 60 independent techniques, authored paired throws, extensive input-latency measurement and a polished cinematic direction pass are not complete. Some related attacks use the same source clip with different timing and movement. IK does not guarantee zero sliding in every pose. Sweeps follow skeletal capsules and blade geometry, rather than per-triangle skin collision.

The Cloud renderer is Mesa llvmpipe on Linux. OpenGL Compatibility does not exercise Forward+ volumetric fog, SSAO, SSR or DOF in the same way as the Windows target. Native target performance must be measured with the supplied Windows runner. The silent desktop capture and the movie's mixed audio are separate artifacts. Neither proves audible physical playback.

Subsequent menu inspection caught stale foot locks after actor repositioning, which pulled the feet toward the old location. Lock invalidation, reachable-target clamping and updated bone transforms fix the observed menu posture. The revised suite includes repositioning tests for both fighters. An AI memory correction prevents counting one attack multiple times. The newest user mouse-control changes were merged and validated graphically.
