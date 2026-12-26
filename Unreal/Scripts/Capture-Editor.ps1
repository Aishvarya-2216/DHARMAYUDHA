# Captures the 18 presentation screenshots from the editor game build at 1080p.
# The game mode writes PNGs into Saved/Screenshots and does not exit on its own once done.
param(
    [string]$LogName = 'capture',
    [int]$Quality = 1,
    [int]$TimeoutSeconds = 150
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$editor = 'C:\Users\aish1\Epic Games\UE_5.9\Engine\Binaries\Win64\UnrealEditor.exe'
$project = Join-Path $root 'Dharmayudha.uproject'
$log = Join-Path $root "Build\$LogName.log"
$victory = Join-Path $root 'Saved\Screenshots\Victory.png'
$start = Get-Date
$arguments = @(
    "`"$project`"", '/Game/Lanka/Lanka', '-game', '-DharmaCaptureAll', "-DharmaQuality=$Quality",
    '-windowed', '-ResX=1920', '-ResY=1080', '-ForceRes', '-NoShaderWorker', "-abslog=$log"
)
$watch = [Diagnostics.Stopwatch]::StartNew()
$process = Start-Process -FilePath $editor -ArgumentList $arguments -PassThru
$ok = $false
while ($watch.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
    Start-Sleep -Milliseconds 800
    if ((Test-Path $victory) -and ((Get-Item $victory).LastWriteTime -gt $start)) {
        Start-Sleep -Seconds 2
        $ok = $true
        break
    }
    if ($process.HasExited) { break }
}
if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
$watch.Stop()
Write-Output "CAPTURE_OK=$ok SECONDS=$([math]::Round($watch.Elapsed.TotalSeconds,1)) LOG=$log"
$files = Get-ChildItem (Join-Path $root 'Saved\Screenshots') -Filter *.png | Where-Object { $_.LastWriteTime -gt $start }
Write-Output "PNG_COUNT=$($files.Count)"
Add-Type -AssemblyName System.Drawing
$files | Select-Object -First 1 | ForEach-Object {
    $image = [System.Drawing.Image]::FromFile($_.FullName)
    Write-Output "FIRST=$($_.Name) $($image.Width)x$($image.Height)"
    $image.Dispose()
}
$usage = Select-String -Path $log -Pattern 'missing usage flag' -ErrorAction SilentlyContinue
Write-Output "USAGE_WARNINGS=$(@($usage).Count)"
if ($usage) { $usage | Select-Object -First 5 | ForEach-Object { $_.Line } }
