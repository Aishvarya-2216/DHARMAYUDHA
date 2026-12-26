param(
    [string]$Engine = "",
    [string]$Output = "",
    [ValidateSet("Development", "Shipping")][string]$Configuration = "Development"
)
$ErrorActionPreference = "Stop"
$projectRoot = Split-Path $PSScriptRoot -Parent
$project = Join-Path $projectRoot "Dharmayudha.uproject"
if (!$Engine) {
    $registration = Get-ItemProperty 'HKCU:/Software/Epic Games/Unreal Engine/Builds' -ErrorAction SilentlyContinue
    $Engine = $registration.'5.9'
    if (!$Engine) { $Engine = "C:/Program Files/Epic Games/UE_5.9" }
}
if (!$Output) { $Output = Join-Path $projectRoot "Build/Windows" }
$automation = Join-Path $Engine "Engine/Build/BatchFiles/RunUAT.bat"
if (!(Test-Path -LiteralPath $automation)) { throw "Unreal Engine 5.9 not found at $Engine. Pass -Engine with the installation path." }
& $automation BuildCookRun "-project=$project" -noP4 -platform=Win64 "-clientconfig=$Configuration" -build -cook -stage -pak -iostore -archive "-archivedirectory=$Output" -unattended -utf8output
if ($LASTEXITCODE -ne 0) { throw "Windows build failed with exit code $LASTEXITCODE." }
# RunUAT may archive straight into $Output or into a Windows subfolder, depending on version.
$package = if (Test-Path (Join-Path $Output "Dharmayudha")) { $Output } else { Join-Path $Output "Windows" }
$credits = Join-Path $projectRoot "ASSETS.md"
if (Test-Path $credits) { Copy-Item $credits (Join-Path $package "ASSET_CREDITS.md") }
else { Write-Warning "ASSETS.md not found at $credits; package shipped without the credits copy." }
Write-Output (Join-Path $package "Dharmayudha\Binaries\Win64\Dharmayudha.exe")
