# Development environment

Phase 0.1 regression passed on Windows. The branch starts at validated migration commit 4c022f0, a descendant of main. The root Godot project was preserved.

| Component | Verified version |
| --- | --- |
| Unreal Engine | 5.9.0 CL 61469031 |
| Visual Studio | Community 17.14.38010.16 |
| MSVC | 14.44.35230 |
| Windows SDK | 10.0.26100.0 |
| .NET Framework SDK | 4.8.1 |
| Python / NumPy | 3.12.10 / 2.5.4 |
| Blender | 5.3.1 |
| Git / Git LFS | 2.56.0 / 3.8.0 |

Reissued the Development Editor build from PHASE_0_1.md on this branch. Unreal Build Tool accepted its existing rules and reported success with the target up to date. The existing standalone executable passed all 16 combat checks and six assertions across three seeded matches. The Unreal NullRHI startup and three-match smoke run exited 0. Windows reported zero new matching Code Integrity denials. The installed Fab plug-in emitted a dependency warning. No Windows security settings changed.

Local logs are in Unreal/Build/Phase01, prefixed phase0-. Headless execution establishes startup and simulation behavior.
