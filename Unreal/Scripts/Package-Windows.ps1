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
$package = Join-Path $Output "Windows"
Copy-Item (Join-Path $projectRoot "ASSETS.md") (Join-Path $package "ASSET_CREDITS.md")
Write-Output (Join-Path $package "Dharmayudha.exe")
