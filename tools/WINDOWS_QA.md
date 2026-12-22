# Windows graphical test runner

Open PowerShell in this project on the Windows PC and run

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Test-WindowsGameplay.ps1
```

If automatic detection cannot locate Godot, pass its installed executable

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Test-WindowsGameplay.ps1 -GodotPath 'C:\path\Godot_v4.7.2-stable_win64_console.exe'
```

The runner imports the existing project, detects Windows GPU and sound devices, then launches a real Godot window with Vulkan Forward+ at 1920 × 1080 for each graphics preset. Each run controls both fighters through the regular CPU logic until three complete rounds end. It does not force damage, reset health during rounds or invent winners. A separate Medium recording pass uses Godot's movie writer, including mixed audio. Allow several GB of disk space for the AVI. Keep the game visible during tests. Screenshots, CSV files, logs and a per-preset JSON summary appear in qa-results/. Use -SkipRecording to omit the separate recording pass.

The result CSV reports observed rendered-frame FPS, 1% low FPS (inverse mean of the slowest 1% frame times), median and 99th-percentile frame times. Warmup and round transitions are excluded. Per-frame CSVs include engine memory counters and draw calls. Hardware samples record Windows process working set, process dedicated GPU memory where available, and NVIDIA board memory and utilization where nvidia-smi is installed. Board memory includes other applications. Unavailable hardware values remain empty. CPU-side static memory is not the process RAM measurement. Window dimensions and renderer are checked before a run is accepted.

Recording has fixed simulation timing and encoder overhead, so it is deliberately excluded from benchmark comparison. Screenshot writes add occasional stalls to the benchmark and are identified in events.jsonl. Results reflect the configured render scale of each preset. Medium uses 85% internal rendering, Low 67%, High and Ultra 100%. The output window remains 1080p for all four.

Listen to the actual game through the selected Windows output device, and watch the saved recording. A detected audio device or an audio track proves neither audible speaker playback nor acceptable sound quality. Current game audio consists of synthetic effects and ambience. The runner does not claim an orchestral soundtrack or recorded character voices.

Inspect coverage in summary.json. Images are captured when an action is actually observed. Missing entries mean that the CPU run did not cover those actions. This runner does not declare animations or hitbox alignment correct from scripted results. Review arrows, sword grip, foot sliding, contact points, camera framing, UI overlap, combos, ultimates and KO frames manually before accepting the build.

This script was prepared in Linux Cloud. Native Windows PowerShell execution, NVIDIA measurements and physical audio output have not been verified here. The current engine still uses approximate contact distances. A separate snapshot-and-commit pass fixes order-dependent trades. The broader animation, environment, 30-move roster and sound upgrades are still outstanding.
