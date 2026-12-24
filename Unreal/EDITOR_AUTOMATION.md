# Editor automation

Run python Unreal/Scripts/test_editor_sandbox.py from the repository root. Supply --engine if Unreal is installed elsewhere. An equivalent PowerShell wrapper is Test-EditorSandbox.ps1 on machines whose execution policy permits it.

The runner uses the existing fighter preparation script. A disposable project under Unreal/Build/EditorSandbox imports both prepared GLBs and a courtyard texture with the Unreal Python commandlet. The commandlet creates a test material and level, places a directional light, camera and floor, saves the changes and writes a JSON manifest to the sandbox Saved directory. Production imports and verification retain their existing entry points.

The native Win64 cook and package use RunUAT BuildCookRun, the same entry point used by Package-Windows.ps1. Screenshot and runtime benchmark entry points are documented in README.md.
