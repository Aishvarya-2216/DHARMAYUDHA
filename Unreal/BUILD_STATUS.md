# Unreal migration build status

The original denial and file hashes below are retained as historical evidence. See [Phase 0.1 results](PHASE_0_1.md) for the retry after the laptop owner resolved the restriction and [Windows development and file review](WINDOWS_DEVELOPMENT.md) for the separate development environment and submission options.

## Verified before the Phase 0.1 retry

- The `unreal-engine-migration` branch was created from `main` at `6ead710`. All tracked Godot files and assets match that revision. The Unreal project is under `Unreal/`.
- Unreal Engine 5.9 ran its asset verification commandlet successfully. Rama has 104 imported bones and all 17 clips used by his gameplay and menu. Ravana has 86 imported bones and all 18 clips he uses. The weapon attachment bones, foot and toe bones, Lanka map, material assets and Niagara system loaded.
- All 14 attack records match `warrior.gd` for clip, startup, active frames, recovery, reach, damage, hit height and stun.
- Visual Studio 2022 17.14 and Windows SDK 10.0.26100 were detected after setup. MSVC compiled and linked the standalone combat and test sources with C++20 and warning level 4. Windows rejected the resulting console executable before its tests ran.

## Original Windows blocker

Code Integrity event **3077** records Unreal's bundled `dotnet.exe` trying to load `Unreal/Intermediate/Build/BuildRules/DharmayudhaModuleRules.dll`. Event 3033 also records the rejection. The DLL had no Authenticode signature.

| Field | Observed value |
| --- | --- |
| Policy | `VerifiedAndReputableDesktop` |
| Policy GUID | `{0283ac0f-fff1-49ae-ada1-8a933130cad6}` |
| Windows status | `0xc0e90002` |
| UBT error | `0x800711C7` |
| Requested / validated signing level | `2 / 1` |
| SHA-256 of the rejected DLL | `401F12E0D768B28FA3D0EC048EF34F930B0386F645AB2291BE8042A426771EC9` |

Microsoft identifies the policy as Smart App Control enforcement. It provides no per-app exception. Windows Sandbox is unavailable on this laptop's Windows 11 Home Single Language edition. The current user and local machine personal stores contained no usable code-signing certificate. [Microsoft inbox policies](https://learn.microsoft.com/en-us/windows/security/application-security/application-control/app-control-for-business/operations/inbox-appcontrol-policies), [Smart App Control FAQ](https://support.microsoft.com/en-us/windows/security/threat-malware-protection/smart-app-control-frequently-asked-questions), [Windows Sandbox requirements](https://learn.microsoft.com/en-us/windows/security/application-security/application-isolation/windows-sandbox/windows-sandbox-overview), [trusted signing guidance](https://learn.microsoft.com/en-us/windows/apps/develop/smart-app-control/code-signing-for-smart-app-control)

### Free Microsoft review route

Microsoft can review the exact binary. A later build may generate a different file that requires its own review. No repeatable free signing route for the laptop and this project was verified.

1. In Event Viewer, open **Applications and Services Logs > Microsoft > Windows > CodeIntegrity > Operational**. Find event **3077** for `DharmayudhaModuleRules.dll`. Confirm the policy, status and path on the **Details** tab. For optional administrative inventory, open Terminal as administrator and run `CiTool.exe --list-policies -json`.
2. In PowerShell at the repository root, run `Get-FileHash .\Unreal\Intermediate\Build\BuildRules\DharmayudhaModuleRules.dll -Algorithm SHA256`. Compare the current file with the hash above.
3. In Microsoft's file-submission form, choose **Software developer** if prompted, select **Smart App Control**, and submit only that generated DLL if it is approved for disclosure. Give Microsoft Unreal Engine 5.9, event 3077, the policy GUID and signing levels. Explain that Unreal Build Tool generated the DLL locally from the project rules. Keep the submission ID. [Microsoft file submission](https://www.microsoft.com/en-us/wdsi/filesubmission)
4. After Microsoft's response, retry the packaging command in [README.md](README.md). If Windows reports a different binary, record the new event. A repeatable workflow requires an authorized signer trusted by Smart App Control for the generated artifacts.

## Pending native validation

The Development Editor target and headless launch were validated in Phase 0.1. A playable Windows package, rendered matches, manual input and collision checks, gameplay screenshots, and RTX 3050 benchmarking remain pending. Confirm the third-party rights in [ASSETS.md](ASSETS.md) before public distribution.
