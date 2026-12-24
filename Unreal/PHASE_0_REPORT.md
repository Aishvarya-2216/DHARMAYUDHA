# DHARMAYUDHA — Phase 0 Verification Report

## Summary

| Milestone | Status | Evidence |
| --- | --- | --- |
| 0.1 Build environment regression | PASS | Editor Development build succeeded; 16/16 combat checks and 3/3 simulated matches passed; packaged Unreal launch exited 0 |
| 0.2 Blender automation pipeline | PASS | `Unreal/Scripts/Blender/asset_pipeline.py` supports inspect, render, export and round-trip inspection |
| 0.3 Unreal Editor automation | PASS | `Unreal/Scripts/editor_sandbox.py` ran successfully; Rama 22 clips, Ravana 24 clips, material and level created |
| 0.4 Automated testing | PASS | 16/16 combat checks + 3/3 full matches; `verify_content` 0 errors; `run_regression.py` produces JSON/Markdown |
| 0.5 GPU gameplay baseline | PASS | Packaged build on RTX 3050; four presets with three rendered matches each; full screenshot set; 60 FPS capped test; new instrumentation |

## Evidence

- Commit `62e307e` — first packaged GPU benchmark and baseline report.
- Commit with the complete Phase 0.5 evidence — updated `Unreal/PERFORMANCE_BASELINE.md`, `Unreal/PHASE_0_REPORT.md`, 17 screenshots and benchmark JSON/CSV/log files.
- `Unreal/PERFORMANCE_BASELINE.md` — actual results: Low 175.96 FPS, Medium 138.37, High 125.43, Ultra 123.99; P1 3.49-5.56 ms; P99 9.69-15.71 ms; dedicated VRAM 430.3-612.7 MiB; process RAM 1093.0-1217.5 MiB; load 32.56-36.93 s.
- 60 FPS capped High test: 59.30 FPS, P95 16.67 ms, P99 16.81 ms, 400 ms max spike.
- `Unreal/Screenshots/Phase05/` — 1920x1080 captures for menu, select, Rama/Ravana full body and face, wide Lanka, punch/kick impact, blocking, hit reaction, both ultimates, knockout and victory.
- Benchmark JSON/CSV/log evidence under `Unreal/Performance/Phase05/`.
- `Unreal/TEST_REPORT.md` — 19/19 combat checks, verify_content PASS, prepare_fighters PASS.

## Known gaps

1. This environment cannot display images to the reviewing model, so human visual defect review (framing, missing assets, black screens) is still outstanding. Automated checks confirmed 1920x1080, non-black and finite variance.
2. The packaged build is Development, not Shipping.
3. Some 400 ms max frame spikes remain (shader/streaming hits).
4. Scalability reports -1 for Q0-Q2; Q3 reports 3.

## Recommended Phase 1 tasks

1. Complete human visual review of the 17 captures and fix any framing/defect issues.
2. Build Shipping configuration and run the same regression/benchmark suite as a release gate.
3. Address material/texture resolution, animation validation and lighting configuration identified by the visual audit.
4. Only then start Phase 1.