# Phase 1 Performance Baseline — Shipping Build

## Environment

| Item | Value |
| --- | --- |
| Engine | Unreal Engine 5.9.0 (CL 61469031) |
| Platform | Windows 11 26H2, x64 |
| CPU | AMD Ryzen 7 6800H |
| GPU | NVIDIA GeForce RTX 3050 Laptop GPU (Device 0x25a2, driver 621.47) |
| Dedicated VRAM | 4,154,458,112 bytes (4GB) |
| Resolution | 1920x1080 windowed |
| Build | Shipping, packaged, native executable |
| Evidence | Unreal/Performance/Phase1/ |

The Shipping build was produced and launched with the RTX 3050. Three rendered matches completed for every preset. No NullRHI or headless simulation was used.

## Final preset results (Shipping, three matches each)

| Preset | Frames | Avg FPS | Mean ms | P1 ms | Low 1% FPS | P95 ms | P99 ms | Max ms | Peak process RAM | Peak RHI texture | GPU-wide VRAM | Peak GPU util | Peak CPU | Load to first match |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Low (0) | 10737 | 135.21 | 7.40 | 3.21 | 42.0 | 9.37 | 23.79 | 400.00 | 1131.1 MiB | 134.8 MiB | 1928 MiB | 64% | 28.2% | 34.65 s |
| Medium (1) | 8810 | 137.37 | 7.28 | 4.64 | 67.4 | 9.91 | 14.83 | 400.00 | 1192.0 MiB | 130.1 MiB | 1872 MiB | 76% | 30.4% | 36.42 s |
| High (2) | 7961 | 108.52 | 9.21 | 4.90 | 40.5 | 12.31 | 24.67 | 400.00 | 1214.8 MiB | 192.2 MiB | 1960 MiB | 96% | 30.1% | 36.93 s |
| Ultra (3) | 7457 | 120.24 | 8.32 | 5.56 | 63.7 | 12.15 | 15.69 | 400.00 | 1248.1 MiB | 177.0 MiB | 2018 MiB | 97% | 29.0% | 35.98 s |

- `Low 1% FPS` is 1000 / P99 frame time (slowest 1% of frames).
- VRAM is sampled with `nvidia-smi --query-gpu=memory.used` (GPU-wide dedicated memory). Process-specific `\GPU Process Memory` values are also logged in the benchmark CSV and are lower.
- Peak GPU utilization is sampled with `nvidia-smi`; the process counter is retained for comparison.
- Output is 1920x1080. Scalability reports -1 for Q0-Q2 and 3 for Q3; the command-line quality is recorded in the JSON.

## 60 FPS capped High test (Shipping)

Run with `-ExecCmds="t.MaxFPS 60"`.

| Metric | Value |
| --- | --- |
| Frames | 3762 |
| Avg FPS | 59.29 |
| Mean ms | 16.87 |
| P1 ms | 16.67 |
| Low 1% FPS | 58.8 |
| P95 ms | 16.69 |
| P99 ms | 17.00 |
| Max ms | 387.28 |
| Peak process RAM | 1099.6 MiB |
| Peak RHI texture | 160.1 MiB |
| GPU-wide VRAM | 1986 MiB |
| Peak GPU util | 57% |
| Peak CPU | 13.2% |

The 60 FPS cap held at 59.29 average with P95/P99 near 16.7/17.0 ms. One 387 ms spike remains.

## 400 ms spikes and instrumentation

- Added `DHARMA SPIKE` logging for frames over 250 ms and a final `DHARMA SPIKES count/max_ms` line.
- The shipping benchmark log shows no >250 ms frame while the match was in the Fight phase. The 400 ms maximum is associated with non-combat warmup/round transitions or frame-time clamping, not sustained gameplay hitches.
- The benchmark runner now records 1% low FPS, P95/P99, process RAM, GPU-wide VRAM, GPU utilization, CPU utilization, loading time and output resolution.

## Match results

Each preset completed three matches. Seeds 118/119/120 were used; results remained consistent with the Phase 0 baseline.

## Screenshots

`Unreal/Screenshots/Phase05/` contains 18 in-engine captures from the prior prototype baseline. These are not evidence of the Phase 1 character upgrade; see `Unreal/PHASE_1_REPORT.md` for the asset status and manual download requirements.