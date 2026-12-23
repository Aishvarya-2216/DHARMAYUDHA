# Uploaded resource pass checkpoint

Pushed at the user's request to stop further work because credits are exhausted. This is a development checkpoint, not AAA or Tekken parity.

## Completed

- Imported and retargeted 38 supplied FBX motions onto each existing 65-bone fighter rig. Both original GLBs and both playable GLBs are byte-for-byte unchanged from latest main (6ead710).
- Integrated selected kicks, body punches, sword attacks, hit reactions, victories and defeat motions. Selected clip windows prevent an unintended second strike in single-hit moves. Unused baked clips remain available for future integration.
- Corrected left/right strike selection using mirrored derivatives of original animations. Added consistent transition snapshots and recovery blending.
- Corrected native sword attachment, clip-specific leading grip, left-hand IK and blade collision alignment. Replaced the unsuitable Great Sword Impact attack with the first Great Sword Slash window. The crouching sword command hits mid.
- Fixed a drawn bow persisting into a queued skeletal-only kick. Entrance and victory presentation now manage corrected weapon visibility.
- Added seven Kenney CC0 particle textures, using two for contact flashes. Other uploaded effect packs remain outside the project pending verified license links.
- Reduced excessive fog and fill lighting, added ACES tone mapping, anisotropic floor/stone filtering and preset MSAA, increased column/dome tessellation and replaced box rubble with irregular fragments.
- Preserved latest user mouse controls and Godot 4.8 metadata. Available Cloud engine is 4.7.2.

## Verification at checkpoint

18 combat assertions and 21 uploaded-motion/weapon assertions passed. Five sword contact checks passed, and mirrored limb-position errors were below 8 mm. Sampled uploaded bone lengths were preserved. The measured secondary sword grip error was at most 15.4 mm in the tested phases; this does not prove perfect finger contact in every rendered frame.

Native 1920x1080 Forward+ posed captures were inspected on Linux llvmpipe software Vulkan. They exposed backward sword direction and an extra crouch offset, which were corrected. The final bow and weapon presentation corrections passed mechanical checks afterward. These stills do not validate animation quality in motion or target GPU performance.

A three-round Forward+ graphical CPU match and screen recording were started at 640x360 because CPU-only 1080p rendering was extremely slow. They were interrupted at the user's checkpoint request before completion. No three-round acceptance, new action recording, final Windows export, physical audio playback or RTX 3050 FPS/VRAM result is claimed for this checkpoint. Earlier milestone test results describe earlier code and do not certify this checkpoint.

## Remaining

1. Complete three rendered rounds after the final fixes, review the recording, inspect all new clips in motion, test audio output, and fix resulting defects. Repeat graphical menu checks and verify a fresh Windows build.
2. Run native Windows Forward+ tests at 1080p on the actual RTX 3050 across all four presets. Measure real FPS, 1% lows, frame times, process RAM and GPU VRAM. The Cloud has no NVIDIA device or Windows connection.
3. Finish animation authoring and cleanup: foot planting and sliding, finger/weapon grip, bowstring/arrow timing for the new bow clips, paired throws, wake-ups, distinct hit reactions, facial acting and cloth/hair motion.
4. Build genuinely distinct balanced techniques and combo routes. The database still has 32 profiles per fighter with shared source motions; this is not 30 independently authored finished techniques each.
5. Replace coarse procedural architecture with production environment art, improve carved details, terrain/rubble variety, PBR surfaces and LODs. Refine VFX, entrances, ultimates, cameras, UI and KO presentation.
6. Replace preliminary synthesized sounds/voices/music with suitable high-quality licensed audio, and validate the mix and speaker playback. Confirm licenses for the staged golden sheets and HighPixelLabs pack.
7. Broaden AI and balance testing, input-latency measurement, collision edge cases and long-duration stability. Optimize against measured target hardware results.

No percentage estimate or commercial-quality parity is asserted. Main is preserved; changes are on upgrade/lanka-vertical-slice.
