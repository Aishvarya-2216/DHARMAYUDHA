"""Run Unreal editor verification in an isolated project using the installed tools."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

PROJECT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--engine", type=Path, default=Path.home() / "Epic Games/UE_5.9")
    args = parser.parse_args()
    sandbox = PROJECT / "Build/EditorSandbox"
    sandbox.mkdir(parents=True, exist_ok=True)
    descriptor = json.loads((PROJECT / "Dharmayudha.uproject").read_text())
    descriptor.pop("Modules", None)
    project = sandbox / "Phase0Sandbox.uproject"
    project.write_text(json.dumps(descriptor, indent=2), encoding="utf-8")
    scripts = PROJECT / "Scripts"
    subprocess.run([sys.executable, scripts / "prepare_fighters.py"], check=True)
    inputs = PROJECT / "Intermediate/Fighters"
    shutil.copy2(PROJECT.parent / "diff.jpg", inputs)
    editor = args.engine / "Engine/Binaries/Win64/UnrealEditor-Cmd.exe"
    subprocess.run([editor, project, "-run=pythonscript", f"-script={scripts / 'editor_sandbox.py'}",
                    "-unattended", "-nop4", "-nullrhi", "-stdout"], check=True,
                   env={**os.environ, "DHARMA_AUTOMATION_INPUT": str(inputs)})


if __name__ == "__main__":
    main()
