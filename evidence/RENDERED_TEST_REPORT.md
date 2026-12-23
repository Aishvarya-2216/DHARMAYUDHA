# Rendered milestone verification

The game was exercised through actual Godot windows on Linux, using Xvfb and Mesa llvmpipe. Both the source project and exported Windows game data were launched graphically. The Windows executable itself has not run on Windows.

## Source acceptance run

The final source acceptance completed three CPU rounds. Rama won the first at 49 HP. Ravana won the next two at 21 HP and 36 HP. Both fighters therefore completed wins in the same run. The source files used the skeletal capsule and swept contact system, corrected foot locks, revised AI memory, modeled palace and procedural sunset sky.

| Measurement | Observed value |
|---|---:|
| Backend | OpenGL Compatibility, Mesa llvmpipe |
| Window size | 640 × 360 |
| Graphics preset | Low, 67% internal 3D scale |
| Average rendered FPS | 9.46 |
| 1% low FPS | 2.10 |
| Median wall frame time | 89.34 ms |
| 99th percentile frame time | 362.99 ms |
| Sampled combat frames | 360 |
| Whole run duration | 56.84 seconds |
| Peak observed process resident memory | 585.98 MiB |
| Engine rendering memory counter at end | 158.99 MiB |
| Physical NVIDIA VRAM | Unavailable |

Frame timing excludes the first three seconds and round transitions. Screenshot writes remain included. Memory was sampled from this Godot process every 250 ms. The render memory value is an engine counter on a software renderer, not a dedicated GPU VRAM measurement. The capture and software renderer consume CPU resources. These figures do not demonstrate the required 1080p 60 FPS on an RTX 3050.

Earlier source milestones also completed three rendered rounds. Their raw Low and Medium results are retained separately. Different resolution, scene and import configurations prevent treating those runs as a controlled optimization comparison.

## Recorded and inspected coverage

The three-round desktop video includes movement, melee, guard, combos, specials, round transitions and KO presentation. It has no audio track. Separate controlled demonstrations include movement, jab, kick, sword, arrow, guard, parry, combo, Rama's ultimate, Ravana's ultimate, throw and sidestep. The movie writer recorded an audiovisual file. The demonstration controller resets between cases and does not count them as complete matches.

An earlier audiovisual take has measured mean level -21.0 dB and peak -1.4 dB after AAC conversion, with no digital silence across the whole file. These measurements establish mixed signal, not listening quality or physical speaker playback. New Sound generation failed before submission, so the original synthesized score remains.

Screenshot and video review found and corrected sequential hit priority, source root drift, incorrect kicking-foot mappings, floating sword placement, stale foot locks after repositioning, inherited KO pose state, overlapping special names, excessive palace scale, absent distant ground and repeated-attack overcounting in AI. Further pose cleanup, hand alignment and small clipping defects remain.

## Input and regression verification

The current mechanical suite passes 18 assertions, including finite sampled animation/capsule poses for all 64 configured move profiles, swept projectile tunneling, off-plane avoidance, both hit-commit orders, standing/low guard, throw escape, parry, ultimate meter, remote melee rejection, real punch contact, foot-lock repositioning and AI attack memory.

Eight further checks used actual viewport mouse events in a graphical window after merging the user's mouse-menu changes. All passed. The settings check specifically ensures clicking a graphics row stays in settings and does not start a match.

## Unverified target tests

The connected machine has no Windows connection or RTX 3050. Native Forward+, 1080p Low/Medium/High/Ultra comparisons, GPU VRAM peaks, hardware controller input, physical audio output and long-duration Windows stability remain unverified. tools/Test-WindowsGameplay.ps1 prepares those tests on a Windows machine. It has not been executed natively from this session.

OpenGL Compatibility lacks several Forward+ effects. Preset handling now enables those effects only on a supported backend, which avoids warnings during Compatibility testing. The actual target GPU remains necessary to validate their appearance and cost.

## Exported data check

The exported DHARMAYUDHA.pck was loaded in a real graphical window with the Linux Godot engine and completed the same three-round 1–2 result. No critical runtime errors occurred. It measured 9.11 average FPS, 1.07 FPS 1% low, 85.37 ms median and 513.19 ms p99 wall frame time at 640 × 360 Low in this run. The rendering memory counter at the end was 48.32 MiB after compressed texture imports. This validates packaged resource loading and gameplay data. It does not validate the native Windows executable or measure NVIDIA VRAM.

## Final media export

After the foot-lock and merge corrections, all 12 controlled scenarios were recorded again without critical runtime errors. The movie writer produced 502 frames at 20 FPS. The delivered MP4 is 25.10 seconds, H.264 at 1280 × 720 with AAC audio. It was rendered offline from the 640 × 360 software window and rescaled for delivery, so its output size is not a native 1080p performance test. The final encoded audio measured -20.9 dB mean and -1.0 dB peak. The recording was decoded and sampled for visual review. Listening and physical audio output remain unverified.

The delivered real-time three-round video is 57.31 seconds at 640 × 360, without audio. Startup footage was trimmed while retaining the three complete rounds. Raw timing and event data remain separate from this edited delivery video.
