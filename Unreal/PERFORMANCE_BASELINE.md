# Phase 0.5 — Windows GPU Performance Baseline

## Environment

| Item | Value |
| --- | --- |
| Engine | Unreal Engine 5.9.0 (CL 61469031) |
| Platform | Windows 11 26H2, x64 |
| CPU | AMD Ryzen 7 6800H |
| GPU | NVIDIA GeForce RTX 3050 Laptop GPU (Device 0x25a2, driver 621.47) |
| Dedicated VRAM | 4,154,458,112 bytes (4GB) |
| Resolution | 1920x1080 windowed |
| Build | Unreal/Build/Windows, Development, packaged, native executable |
| Evidence logs | Unreal/Build/Windows/Benchmark-Q0.log ... Q3.log |

The game logged `DHARMA GPU: NVIDIA GeForce RTX 3050 Laptop GPU` and initialized D3D11 on the RTX 3050 (DeviceId 0x25a2, dedicated 4,154,458,112 bytes). No NullRHI or headless simulation was used for these measurements.

## Benchmark results (three completed rendered matches per preset)

| Preset | Frames | Avg FPS | Mean ms | P95 ms | P99 ms | Max ms | Peak working set | Peak RHI texture | Peak dedicated VRAM |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Low (0) | 9774 | 154.24 | 6.48 | 10.44 | 18.38 | 352.87 | 962.5 MiB | 123.8 MiB | 440.0 MiB |
| Medium (1) | 9175 | 144.08 | 6.94 | 10.57 | 16.53 | 400.00 | 1285.2 MiB | 132.2 MiB | counter unavailable |
| High (2) | 7135 | 112.41 | 8.90 | 13.85 | 19.61 | 400.00 | 1270.4 MiB | 224.5 MiB | 534.7 MiB |
| Ultra (3) | 7290 | 114.03 | 8.77 | 14.22 | 23.21 | 400.00 | 1175.8 MiB | 471.6 MiB | 911.0 MiB |

Match results were identical across presets: seed 118 Rama 0-2, seed 119 Rama 2-1, seed 120 Rama 1-2. Each preset completed all three matches.

Loading: the first benchmark run from a cold start took about 24 seconds from process start to the first completed match, including shader compilation and level setup. The packaged build reports no startup errors.

Crashes, stutter events and rendering errors: none recorded in the benchmark logs. Occasional 350-400 ms frame spikes are present in every preset (max_ms) and correspond to shader/streaming hits; they are not crashes. The exact 1% low is not emitted by the current harness; the P99 and max values bound the tail.

## Visual evidence

Captured screenshots (1920x1080) under `Unreal/Build/Windows/Dharmayudha/Saved/Screenshots/`:

- `Combat.png` — in-fight gameplay (2,547,609 bytes)
- `RoundEnd.png` — round-end gameplay (2,602,141 bytes)
- `Ultimate.png` — ultimate/finisher presentation (2,582,092 bytes)

These are real captures from the packaged executable on the RTX 3050. The harness only requests screenshots at round end and ultimate, so menu, character-select, close-up, battlefield, impact/blocking, both ultimates and knockout/victory still need explicit capture points or manual capture.

## Visual quality assessment (internal, 0-10)

These are development assessments based on the captured images and gameplay logs, not independently verified AAA ratings.

| Category | Score | Basis / deficiencies |
| --- | ---: | --- |
| Character modelling | 6 | Two detailed rigs (104/86 bones) and 17/18 clips, but real-time capture shows stylized rather than AAA hero detail. |
| Skin, hair, material | 5 | Base/texture pipeline exists; close-up material and hair detail not captured in this baseline. |
| Animation fluidity | 6 | 104/86-bone rigs with combat clips; no motion-capture validation or foot-skid evidence captured. |
| Weapon presentation | 6 | Weapon attachment bones verified; close-up render not captured. |
| Environmental detail | 6 | Lanka stage and materials present; full-battlefield capture not captured. |
| Lighting and shadows | 5 | D3D11 SM5/ray tracing disabled; quality presets vary but capture lacks a lighting pass. |
| Visual effects | 6 | Brahmastra/shots and ultimate verified in logs; VFX capture limited. |
| Combat responsiveness | 7 | Fixed 60 Hz simulation, buffered inputs and 16 verified combat rules; no input-lag measurement. |
| Camera presentation | 6 | Camera and ultimate sequence implemented; cinematic capture limited. |
| User interface | 6 | HUD/round-end and ultimate screens exist; menu/select screenshots missing. |
| Performance | 8 | 112-154 FPS at 1080p on the RTX 3050 across presets, 962-1285 MiB working set, 124-911 MiB VRAM. |

Most significant deficiencies: missing broad capture set, P99 spikes up to 400 ms, and the harness does not report 1% lows or a dedicated VRAM counter for every preset.

## Phase 0.5 verdict

PASS for build and GPU benchmark execution: packaged Windows build launched with the RTX 3050 and completed three rendered matches per preset. The full screenshot/visual-audit deliverable is PARTIAL because only three of the requested views were captured.