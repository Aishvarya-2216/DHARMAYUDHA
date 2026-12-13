# Run one unreal_pipeline Python script in UE 5.9 headless editor (PythonScript commandlet).
# Usage: .\tools\unreal_pipeline\run_unreal_python.ps1 -Script probe_unreal.py [-EnvJsonFile file.json]
# EnvJsonFile: optional JSON object whose entries become DHARMA_* environment variables for the script
# (UE Python scripts read config from os.environ so no argv parsing is needed inside UE).
param(
    [Parameter(Mandatory = $true)][string]$Script,
    [string]$EnvJsonFile = "",
    [int]$TimeoutSec = 1200
)
$ErrorActionPreference = "Continue"
$UE = "C:\Users\aish1\Epic Games\UE_5.9\Engine\Binaries\Win64\UnrealEditor-Cmd.exe"
$Project = "C:\Users\aish1\OneDrive\Documents\Unreal Projects\Dharmayudhaa\Dharmayudhaa.uproject"
$Root = "C:\Users\aish1\OneDrive\Documents\dharmayudha"
$ScriptPath = Join-Path $Root "tools\unreal_pipeline\$Script"
if ($EnvJsonFile) {
    $cfg = Get-Content $EnvJsonFile -Raw | ConvertFrom-Json
    foreach ($p in $cfg.PSObject.Properties) {
        Set-Item -Path "Env:\$($p.Name)" -Value ([string]$p.Value)
        Write-Host "[PIPE] env $($p.Name)=$($p.Value)"
    }
}
Write-Host "[PIPE] UE python: $ScriptPath"
$work = Start-Process -FilePath $UE -ArgumentList @("`"$Project`"", "-run=pythonscript", "-script=`"$ScriptPath`"", "-unattended", "-nop4", "-nosplash") -PassThru -NoNewWindow -RedirectStandardOutput "C:\Users\aish1\AppData\Local\Temp\kilo\ue_out.txt" -RedirectStandardError "C:\Users\aish1\AppData\Local\Temp\kilo\ue_err.txt"
if (-not $work.WaitForExit($TimeoutSec * 1000)) {
    Write-Host "[PIPE] TIMEOUT after $TimeoutSec s; killing"
    Stop-Process -Id $work.Id -Force
    exit 124
}
Write-Host "[PIPE] UE exit code: $($work.ExitCode)"
Get-Content "C:\Users\aish1\AppData\Local\Temp\kilo\ue_out.txt" -Tail 40
exit $work.ExitCode
