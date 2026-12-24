param([string]$Engine = (Join-Path $env:USERPROFILE 'Epic Games/UE_5.9'))
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$root = Split-Path $project -Parent
$directory = Join-Path $project 'Build/EditorSandbox'
New-Item -ItemType Directory -Force -Path $directory | Out-Null
$descriptor = Get-Content (Join-Path $project 'Dharmayudha.uproject') -Raw | ConvertFrom-Json
$descriptor.PSObject.Properties.Remove('Modules')
$file = Join-Path $directory 'Phase0Sandbox.uproject'
$descriptor | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $file -Encoding ASCII
python (Join-Path $PSScriptRoot 'prepare_fighters.py')
if($LASTEXITCODE){throw 'Fighter preparation failed.'}
$env:DHARMA_AUTOMATION_INPUT = Join-Path $project 'Intermediate/Fighters'
Copy-Item (Join-Path $root 'diff.jpg') $env:DHARMA_AUTOMATION_INPUT
$python = Join-Path $PSScriptRoot 'editor_sandbox.py'
& (Join-Path $Engine 'Engine/Binaries/Win64/UnrealEditor-Cmd.exe') $file -run=pythonscript "-script=$python" -unattended -nop4 -nullrhi -stdout
if($LASTEXITCODE){throw 'Unreal commandlet failed.'}
