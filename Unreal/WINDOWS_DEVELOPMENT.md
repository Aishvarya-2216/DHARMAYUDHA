# Windows development and Microsoft file review

## Exact files for review

The files under `Unreal/Build/MicrosoftReview/` are byte-for-byte copies of the two unsigned binaries Windows recorded in Code Integrity event 3077. The review folder is ignored by Git and sits outside Unreal's temporary rules directory.

| File | Bytes | SHA-256 |
| --- | ---: | --- |
| `DharmayudhaModuleRules.dll` | 3,584 | `401F12E0D768B28FA3D0EC048EF34F930B0386F645AB2291BE8042A426771EC9` |
| `CombatTests.exe` | 184,320 | `E9E73DC7BC3C00D5F2EF2EB37E0F100036D5B51D996181CB45A236E7B69C9954` |

1. Open [Microsoft Security Intelligence file submission](https://www.microsoft.com/en-us/wdsi/filesubmission). Select **Software developer** if prompted, and choose **Smart App Control** as the product.
2. Submit `DharmayudhaModuleRules.dll` first. In the description, use: “Unreal Engine 5.9's bundled .NET host loads this locally generated Unreal Build Tool project-rules assembly. Smart App Control blocked it with Code Integrity event 3077, policy `VerifiedAndReputableDesktop`, GUID `{0283ac0f-fff1-49ae-ada1-8a933130cad6}`, and Unreal Build Tool error `0x800711C7`. Please review this exact file for a false block.” The DLL gates the Unreal build.
3. Open a separate submission for `CombatTests.exe`. In the description, use: “Standalone C++20 combat test runner for DHARMAYUDHA. Built locally with MSVC 14.44 and Windows SDK 10.0.26100. Windows blocked execution before the tests ran. Code Integrity event 3077 reported Smart App Control policy `VerifiedAndReputableDesktop`, GUID `{0283ac0f-fff1-49ae-ada1-8a933130cad6}`. Please review this exact binary for a false block.”
4. Save the two submission IDs separately and check Microsoft's **Submission history**. Keep the copies so the reviewed hashes can be matched to the originals. A rules DLL or executable built later may have a new hash. The same policy can also evaluate the editor module, packaged executable and other generated binaries individually.

The two files are ready for manual submission. No file was sent to Microsoft from this workspace.

The owner subsequently resolved the local restriction. The [Phase 0.1 retry](PHASE_0_1.md) validated the editor build and the original test executable. Submission remains optional for the current local workflow.

## Dedicated Windows development environment

A separate, properly licensed Windows development PC or persistent VM, provisioned with its own approved application-control policy, is a supported long-term option for unsigned internal development builds. It can keep application control enabled and allow audited outputs from a dedicated, administrator-writable build location. Microsoft documents App Control for Business file path rules and keeps the runtime write-permission check enabled by default. This avoids maintaining a new hash rule after each rebuild. A second enforcing base policy requires the binary to satisfy both policies, so adding a custom allow rule alongside the laptop's enforcing Smart App Control policy would leave this block in place. [Microsoft policy design](https://learn.microsoft.com/en-us/windows/security/application-security/application-control/app-control-for-business/design/create-appcontrol-policy-for-lightly-managed-devices), [file-rule behavior](https://learn.microsoft.com/en-us/windows/security/threat-protection/windows-defender-application-control/create-path-based-rules), [multiple policy behavior](https://learn.microsoft.com/en-us/windows/security/application-security/application-control/app-control-for-business/design/deploy-multiple-appcontrol-policies)

If an approved development machine becomes available, use this acceptance sequence:

1. Have its administrator provision Windows and approve the source and build toolchain. Install UE 5.9, Visual Studio 2022 17.14 with MSVC v143, and Windows SDK 10.0.26100. Use a dedicated output location under the development machine's policy. Keep its write control with the authorized build operator, since the policy trusts output from that location.
2. Have the administrator validate the policy on that machine and audit the Unreal and SDK toolchain. Build the branch, check that Unreal Build Tool loads its generated rules, run the packaged game, then rebuild once and confirm that the regenerated binaries also load without a new file approval. The personal laptop's policy remains independent.
3. Run the [Windows build and gameplay verification](README.md) there. A native benchmark for this particular laptop still requires a build that can run under its own Smart App Control policy. Measure a virtual GPU or another machine under its own hardware label.

Windows Sandbox is disposable and unsupported on this laptop's Windows 11 Home Single Language edition. Microsoft's Hyper-V role is available on supported Windows Pro, Enterprise and Education hosts. Microsoft's current Hyper-V guidance excludes client OS and desktop-class hardware from supported DDA and GPU partitioning, so it does not provide a supported path to benchmark the laptop RTX 3050 from a Windows guest. The Enterprise Evaluation is limited to 90 days. A permanent Windows guest or second PC needs its own applicable Windows license. [Windows Sandbox editions](https://learn.microsoft.com/windows/security/application-security/application-isolation/windows-sandbox/windows-sandbox-overview), [Hyper-V availability](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/overview), [GPU assignment support](https://learn.microsoft.com/en-us/troubleshoot/windows-server/virtualization/troubleshoot-hyper-v-gpu-assignment-partitioning-passthrough-issues), [Windows evaluation](https://www.microsoft.com/en-us/evalcenter/download-windows-11-enterprise)
