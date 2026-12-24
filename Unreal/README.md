# DHARMAYUDHA for Unreal Engine 5.9

The Unreal project is on branch `unreal-engine-migration`. The original Godot project and assets remain at the repository root. See [BUILD_STATUS.md](BUILD_STATUS.md) for the Windows policy blocking the playable build and its verification.

## Build and launch on Windows

1. Install or locate Unreal Engine 5.9. Install Visual Studio 2022 17.14 with Desktop development with C++, MSVC v143 x64/x86, Windows SDK 10.0.26100, and the .NET Framework 4.8.1 Developer Pack. [Epic's setup guide](https://dev.epicgames.com/documentation/unreal-engine/setting-up-visual-studio-development-environment-for-cplusplus-projects-in-unreal-engine), [Microsoft Developer Pack](https://dotnet.microsoft.com/en-us/download/dotnet-framework/net481)
2. After the local development binaries have an approved execution route, run `.\Unreal\Scripts\Package-Windows.ps1` from the repository root. The script reads the registered engine path. For another installation, add `-Engine "D:\Epic Games\UE_5.9"`. The package is expected at `Unreal\Build\Windows\Windows`.
3. Extract or copy the entire `Windows` folder and run `Dharmayudha.exe` from it. Keep the `Dharmayudha` and `Engine` subfolders beside the launcher. For development, open `Unreal\Dharmayudha.uproject` in Unreal and play the Lanka map.
4. Open Settings to select a graphics preset. Medium is the default for the 4 GB RTX 3050 target. F11 toggles borderless fullscreen and windowed mode.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Walk or guard by walking away | A / D | D-pad Left / Right |
| Sidestep / crouch | W / S | D-pad Up / Down |
| Jab / cross | U / I | X / Y |
| Kick / roundhouse | J / K | A / B |
| Throw or break throw | H or U + J | Back or X + A |
| Special | L | RB |
| Jump | Space | LB |
| Pause | Esc | Start |

Use arrow keys and Enter, D-pad and A, or the mouse in menus. Choose Fight vs CPU or Training, then Rama or Ravana. Fight vs CPU takes two round wins. Training has no timer. Hold crouch and back to block lows. Forward + U hooks, forward + I launches, and crouch + kick sweeps. Crouch + Special selects Varunastra or Quake. Special at full meter selects Brahmastra or Nightfall.

## Validation

Run the `Dharmayudha.Combat` suite in Unreal's Session Frontend Automation tab. It covers move timing, hit outcomes, collision volumes, full-meter specials and three seeded matches in the combat core.

Once the Windows Development package runs, capture a benchmark on the laptop:

```powershell
.\Unreal\Scripts\Benchmark-Windows.ps1 -Package .\Unreal\Build\Windows\Windows -Quality 1
```

The packaged game logs the selected GPU, three complete seeded CPU matches and rendered frame-time statistics. The script samples process RAM and dedicated GPU memory. The game requests gameplay PNGs in its Saved/Screenshots directory. For a separate 60 FPS pacing check, complete three regular matches with the cap and VSync active. Test keyboard and a physical gamepad.

## Assets and source

- `Duel.cpp` is the fixed-step combat and match simulation. `LankaMode.cpp` binds input and drives the camera and game state. `LankaStage.cpp` builds the arena presentation. `DuelAnimation.cpp` evaluates the original clips with pose blending and limited grounded two-bone IK.
- Fighter and arena assets are included. To regenerate them, run `python Unreal/Scripts/prepare_fighters.py` with NumPy installed, then run `Scripts/import_content.py` through the Unreal Python commandlet. Run `Scripts/verify_content.py` the same way to check imported dependencies. Credits are in [ASSETS.md](ASSETS.md).
