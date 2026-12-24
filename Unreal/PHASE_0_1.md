# Phase 0.1 — Windows build and launch validation

## Original restriction

Unreal Build Tool exited during rules loading with `FileLoadException` and `0x800711C7`. The Windows loader rejected the unsigned `Unreal/Intermediate/Build/BuildRules/DharmayudhaModuleRules.dll` from Unreal's bundled `dotnet.exe`. Code Integrity event 3077 named `VerifiedAndReputableDesktop`, the Windows Smart App Control policy with GUID `{0283ac0f-fff1-49ae-ada1-8a933130cad6}`. The requested signing level was 2 and the validated level was 1. The same policy rejected `Unreal/Intermediate/CombatTests.exe` from `cmd.exe`. The original signatures and SHA-256 hashes are recorded in [Windows development and file review](WINDOWS_DEVELOPMENT.md).

The laptop owner manually resolved the restriction. The retry observed Smart App Control state `0` and made no changes to Windows security settings. The original denial was verified from Code Integrity and the saved build log. The restriction was not re-enabled for reproduction.

## Toolchain and build

| Item | Observed version |
| --- | --- |
| Unreal Engine | 5.9.0, changelist 61469031 |
| Visual Studio | Community 2022, 17.14 |
| MSVC toolchain | 14.44.35230 |
| Windows SDK | 10.0.26100.0 |
| .NET Framework Developer Pack | 4.8.1 |
| Unreal Build Tool bundled .NET SDK | 10.0 win-x64 |

From repository root, the rejected command used `-MaxParallelActions=1`. The successful Development Editor build used:

```powershell
$project = (Resolve-Path Unreal/Dharmayudha.uproject).Path
$engine = Join-Path $env:USERPROFILE 'Epic Games/UE_5.9/Engine'
& (Join-Path $engine 'Build/BatchFiles/Build.bat') DharmayudhaEditor Win64 Development $project -WaitMutex -NoHotReload -MaxParallelActions=2
```

The retry loaded the project rules and reached UnrealHeaderTool and MSVC. The project was moved to the installed engine's V8 target defaults, the .NET Framework 4.8.1 developer dependency was installed, and compile fixes were limited to Unreal header locations, C++ symbol qualification and numeric conversions. The build linked `UnrealEditor-Dharmayudha.dll`, wrote the target receipt, reported `Result: Succeeded`, and exited with code `0`. Non-fatal warnings remain, including an engine plug-in dependency warning and C++ float conversion warnings from the prior compile.

## Standalone tests

`Unreal/Build/MicrosoftReview/CombatTests.exe`, the byte-identical copy of the original blocked test binary, executed and exited with code `0`. It passed 16 combat checks. The three complete simulated matches finished at Rama vs. Ravana scores of 0–2, 2–1, and 1–2 with seeds 118, 119 and 120 respectively.

## Unreal launch

```powershell
$log = Join-Path (Resolve-Path Unreal/Build/Phase01).Path 'launch-editor.log'
& (Join-Path $engine 'Binaries/Win64/UnrealEditor-Cmd.exe') $project /Game/Lanka/Lanka -game -nullrhi -nosound -unattended -nop4 -stdout -FullStdOutLogOutput -benchmark -fps=60 -DharmaBenchmark "-abslog=$log"
```

The first launch completed all three matches and exposed two initialization errors from the default Enhanced Input plugin. A launch with the plug-in marked disabled still logged them. The editor uses the plug-in by default, so the final configuration explicitly supplies its player-input and input-component classes while leaving existing controller bindings and gameplay code in place. [Epic's input setup](https://dev.epicgames.com/documentation/en-us/unreal-engine/input-overview-in-unreal-engine)

The final standalone Unreal invocation loaded the rebuilt DLL, started game mode `LankaMode` on `/Game/Lanka/Lanka`, and loaded Rama (104 bones, 17 clips) and Ravana (86 bones, 18 clips). The native runtime completed all three seeded CPU matches with the same outcomes as the standalone tests. The startup errors did not recur, and the process exited with code `0`. This was a NullRHI launch with a fixed simulation rate. It validates project startup and execution without measuring GPU rendering or testing a packaged build.

There were no matching new enforcement events for the rules DLL, project DLL or combat test during the retry. The generated rules DLL was unsigned and had SHA-256 `E365CB5200CE6A6A1A74835C87230DFA5B17D1F25DA48E76EB92C4477F1A92F3`. The editor module was unsigned and had SHA-256 `697148C51C44A2FD4AFCBD7BC7EC6C175AF3FFB73A446B040305DCD1A883D483`.

No further user action is required for Phase 0.1 on the current laptop configuration. The two Microsoft review files remain available as historical samples. Phase 0.2 and the earlier presentation edits are outside this validation.

## Evidence

The local logs are under `Unreal/Build/Phase01/`: `original-build.log`, `code-integrity-before.log`, `code-integrity-retry.log`, `toolchain-and-review.log`, `build-editor.log`, `build-final-config.log`, `combat-tests.log`, `launch-editor.log`, and `launch-console.log`.
