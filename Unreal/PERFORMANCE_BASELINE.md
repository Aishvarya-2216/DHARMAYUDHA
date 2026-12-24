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
| Evidence | Unreal/Performance/Phase05/ |

The game logged `DHARMA GPU: NVIDIA GeForce RTX 3050 Laptop GPU` and initialized D3D11 on the RTX 3050 (DeviceId 0x25a2, dedicated 4,154,458,112 bytes). No NullRHI or headless simulation was used.

## Full preset results (three completed rendered matches each)

| Preset | Frames | Avg FPS | Mean ms | P1 ms | P95 ms | P99 ms | Max ms | Peak process RAM | Peak RHI texture | Peak dedicated VRAM | Peak CPU | Peak GPU util | Load to first match |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Low (0) | 11159 | 175.96 | 5.68 | 3.49 | 7.73 | 9.69 | 398.98 | 1093.0 MiB | 117.5 MiB | 430.3 MiB | 30.1% | 5.2% | 32.56 s |
| Medium (1) | 8810 | 138.37 | 7.23 | 4.64 | 9.91 | 12.02 | 400.00 | 1192.0 MiB | 130.1 MiB | 438.0 MiB | 32.7% | 5.3% | 36.42 s |
| High (2) | 7961 | 125.43 | 7.97 | 5.03 | 11.13 | 14.48 | 400.00 | 1217.5 MiB | 160.1 MiB | 471.5 MiB | 31.8% | 6.3% | 36.93 s |
| Ultra (3) | 7867 | 123.99 | 8.07 | 5.56 | 11.11 | 15.71 | 400.00 | 1248.1 MiB | 177.0 MiB | 612.7 MiB | 30.3% | 6.6% | 35.98 s |

Dedicated VRAM is sampled from the Windows `GPU Process Memory(*)\Dedicated Usage` counter and is not the same as Peak RHI texture memory. Output resolution logged as 1920x1080; scalability reports -1 for Q0-Q2 (the value is not persisted from the command line) and 3 for Q3. The benchmark loop is uncapped.

## Capped 60 FPS frame-pacing test (High)

Run with `-ExecCmds="t.MaxFPS 60"` on the High preset:

| Metric | Value |
| --- | --- |
| Frames | 3760 |
| Avg FPS | 59.30 |
| Mean frame time | 16.86 ms |
| P1 ms | 16.67 |
| P95 ms | 16.67 |
| P99 ms | 16.81 |
| Max ms | 400.00 |
| Peak process RAM | 1208.4 MiB |
| Peak dedicated VRAM | 471.0 MiB |

The 60 FPS cap held at 59.30 average with P95/P99 near the 16.67 ms frame budget. One 400 ms spike remains (shader/streaming hit), which is the same tail seen in every preset.

## Match results

Each preset completed three matches. Seed results were consistent: 118 Rama 0-2, 119 Rama 2-1, 120 Rama 1-2.

## Screenshot evidence

Captured at 1920x1080 from the packaged executable with `-DharmaCaptureAll` and copied to `Unreal/Screenshots/Phase05/`:

- `MainMenu.png`, `CharacterSelect.png`
- `RamaFullBody.png`, `RamaFace.png`
- `RavanaFullBody.png`, `RavanaFace.png`
- `WideLanka.png`
- `PunchImpact.png`, `KickImpact.png`
- `Blocking.png`, `HitReaction.png`
- `RamaBrahmastra.png`, `RavanaUltimate.png`
- `Knockout.png`, `Victory.png`
- `Combat.png`, `RoundEnd.png`, `Ultimate.png` (earlier capture harness)

Automated checks confirmed all are 1920x1080 PNGs with non-black content and finite variance. This environment cannot display images to the reviewing model, so the final human visual review of framing and defects is still outstanding.

## Visual quality assessment (internal, 0-10)

| Category | Score | Basis and required improvements |
| --- | ---: | --- |
| Rama model | 6 | 104-bone rig and 17 clips; close-up captured. Improve silhouette/face detail and hand/weapon join. |
| Ravana model | 6 | 86-bone rig and 18 clips; close-up captured. Improve armour/weapon detail and silhouette separation. |
| Skin, hair, materials | 5 | Base/texture pipeline verified; no capture confirms hair/cloth detail. Increase texture resolution and material variation. |
| Animation quality | 6 | 17/18 clips; no motion-capture validation or foot-skid evidence captured. Add mocap clips and animation scrub tests. |
| Environment | 6 | Lanka stage and materials present; wide view captured. Improve mid-ground detail and particle density. |
| Lighting | 5 | D3D11 SM5 and ray tracing disabled. Add configurable GI/lighting capture and tune for RTX 3050. |
| Visual effects | 6 | Brahmastra, shot and ultimate captures exist. Add impact/block VFX capture and tune GPU cost. |
| Combat presentation | 7 | 16 verified combat rules and fixed 60 Hz simulation; no input-lag measurement. Add latency and hit-stop validation. |
| Camera | 6 | Cinematic/ultimate sequence implemented; close-ups and wide view captured. Improve framing for all states. |
| Interface | 6 | Menu/select/round-end/victory screens captured. Add HUD legibility and controller navigation testing. |

Most significant deficiencies: texture/material resolution, animation source/validation, lighting configuration, and the missing human visual review of framing and defects.

## Acceptance status

- Packaged Windows build launched and used the RTX 3050: PASS.
- All four presets, three rendered matches each, 1% lows, dedicated VRAM, GPU/CPU/RAM, loading, output resolution: PASS.
- Separate 60 FPS capped test: PASS (59.30 FPS, P95/P99 16.67/16.81 ms).
- Full screenshot coverage: PASS for capture; human visual defect review: OPEN.