# Lanka prototype test report

Godot 4.7.2 stable, Linux x86-64. Source test command `godot --headless --script verify.gd`. All 44 assertions passed. The seeded CPU match ended 2–1. The counters below include the preceding combat tests. See the end of this file for the raw run.

## Rendering and package

Godot exported Windows x86-64 in release mode. The Linux engine loaded the resulting DHARMAYUDHA.pck headlessly and rendered a staged training sequence with OpenGL Compatibility, Mesa llvmpipe, Xvfb and dummy audio at 960 × 540. Captures cover the menu, draw, arrow in flight, hit and sword. No critical runtime errors occurred in those runs. VSync was unavailable. ZIP integrity passed. The Windows executable has not been launched here.

84 fixed simulation frames including screenshot writes took 15.326 seconds of wall time, about 5.48 frames/s or 182.5 ms/frame on this software renderer. Godot reported 50,000,596 bytes static memory and 177,352,071 bytes of rendering memory at the last capture. These are engine counters. There is no physical GPU VRAM measurement. The engine simulation uses a 60 Hz physics tick. The target of stable 60 FPS on a Ryzen 7 and RTX 3050 is unverified. Native Forward+, hardware controller input, audio output and prolonged performance require Windows testing.

## Source asset inspection

The original GLBs in originals/ match the uploaded SHA-256 hashes. Each has 65 skin joints. The main Rama mesh has 6,413 vertices and 9,755 triangles, with a rest height of 1.85 units. Ravana has 13,605 vertices and 22,363 triangles at 2.10 units before the crown. The original GLBs have 10 and 6 embedded images respectively, and 22 and 24 clips. All sampled joint indices on the primary meshes were within range. Original WEIGHTS_0 totals ranged from 0.969 to 1.000 for Rama and 0.945 to 1.000 for Ravana. Check weight normalization before future retargeting. The supplied animation tracks drive the weapon sockets. Gameplay adds the projectile, string recovery and sword arc. Contact timing and volumes still need individual pose tuning. Exact hand alignment and every animation frame have not been verified.

## Automated output

```
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

PASS skeleton 0 and idle
PASS clip jab
PASS clip cross
PASS clip hook
PASS clip kick
PASS clip round
PASS clip sweep
PASS clip launch
PASS clip throw
PASS clip Agneyastra
PASS clip Varunastra
PASS clip Brahmastra
PASS skeleton 1 and idle
PASS clip jab
PASS clip cross
PASS clip hook
PASS clip kick
PASS clip round
PASS clip sweep
PASS clip launch
PASS clip throw
PASS clip Agneyastra
PASS clip Varunastra
PASS clip Brahmastra
PASS clip Chandrahasa
PASS clip Quake
PASS clip Nightfall
PASS menu to fighter selection
PASS select Ravana
PASS confirm selection
PASS pause
PASS resume
PASS arrow release on frame 28
PASS arrow contact
PASS sword contact
PASS back guard
PASS low guard
PASS interrupt startup
PASS throw escape
PASS jab to cross
PASS sidestep
PASS ultimate spends meter
wins 2/1 ticks 1415 hits 27 shots 8
PASS full CPU match
PASS camera follows midpoint
failures 0
```
