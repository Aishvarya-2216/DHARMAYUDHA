# Lanka milestone status

The latest origin/main was fetched before editing and again before publishing. New mouse-menu and import changes were discovered at 6ead710 and incorporated. Work continues in the existing Godot project on upgrade/lanka-vertical-slice. backup/pre-vertical-slice preserves the starting commit. Original and playable GLBs are unchanged. The preceding commit 836f4ff records the trade fix and Windows runner.

## Implemented in this milestone

- Two-phase contact gathering and damage commit, including frozen defense state for trades.
- Animated torso, head and leg capsules, swept distal-limb segments, a corrected actual sword segment, and swept arrow collision.
- A data-driven 32-profile move set for each fighter, with distinct names, frame data, travel, knockdown and launcher properties. Related profiles share source clips. Sixty meaningful techniques per fighter are not complete.
- Input buffering, directional moves, multidirectional sidesteps, dashes, wake-up routes, low/standing guard, throw breaks and timed parries.
- Horizontal source root correction, pose transitions, analytic two-bone foot placement, sword grip correction and character-specific generated reaction, throw and victory offsets. These are early animation improvements, not production motion matching or fully authored paired throws.
- Modeled Lanka architecture, court, towers, gate, carved relief, pillars, rubble and terrain, with batched meshes, materials, fire, smoke and embers. The original image is retained as an unused reference.
- Tracked camera, entrance and ultimate camera variations, weapon-following trails, impact effects, generated soundtrack, synthesized effects and revised UI/training tools.
- Five CPU difficulty settings, delayed decisions, hit-confirm routes, recovery punish choices and simple repeated-attack memory.

## Tests and evidence

Current contact assertions are run with godot --headless --script verify.gd. They are logic checks. Rendered acceptance is separate. Three-round runs use real windows, Mesa llvmpipe and Xvfb. Controlled demonstrations cover movement, punch, kick, sword, arrow, guard, parry, combo, both ultimates, throw and sidestep. The controller resets between demonstrations, rather than presenting them as an uninterrupted match.

The earlier prototype's 44 assertions and the first trade assertions are archival evidence. Their old distance-contact assumptions are superseded. The current suite reports 18 assertions and also samples every configured profile at four animation phases for finite poses and capsules.

All original imported clips were sampled at 31 points for the animation audit. This is a structural audit. Screenshots and recordings inspect the gameplay animations actually covered; every frame of every source clip has not been visually certified.

## Hardware limitations

This session can execute only on Linux Cloud. No NVIDIA device, nvidia-smi, Windows process connection or physical RTX 3050 is available. Software renderer frame rates are measured wall time and include screenshot overhead. They do not establish 1080p target GPU performance.

OpenGL Compatibility does not exercise Forward+ volumetrics, SSR, SSAO and DOF in the same way as Windows. The supplied native Windows runner launches Vulkan Forward+, samples process RAM and available NVIDIA counters, compares all four presets, and makes a separate recording. That PowerShell runner is prepared but unexecuted on Windows.

Mixed movie audio is present and has measured signal levels. Desktop captures are silent, and physical speaker playback remains unverified. The synthesized theme and grunts are preliminary original audio, rather than an orchestral production or recorded voice acting.

See QUALITY_REVIEW.md for the 100-point evaluation, observed defects, fixes and remaining limitations. The current internal review score is 40/100. The broader master upgrade is unfinished.

The final review also corrected foot locks after menu/scenario repositioning and corrected AI attack memory to count a repeated attack once per occurrence. The generic engine splash was replaced with an original game title card.

An attempt to generate an orchestral theme with the available Sound tool was rejected before submission. No new recording was produced. The existing synthesized theme remains, with production audio unfinished.

## Latest merge verification

The latest user main commit 6ead710 was merged before publishing. Mouse clicks were retained and adapted to the new settings rows. Mouse selection, fighter choice, difficulty, start, resume, graphics, remapping and Back passed eight checks through actual viewport input in a graphical run. The exact user import metadata was retained after creating the Cloud engine's local texture cache. Some Godot 4.8 import fields are unknown to the available 4.7.2 Cloud editor, so the source retains those fields explicitly. Project feature metadata remains 4.8, while Cloud tests and Windows export use 4.7.2.
