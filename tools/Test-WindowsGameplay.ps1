[CmdletBinding()]
param(
    [string]$GodotPath,
    [string]$ProjectPath = (Split-Path $PSScriptRoot -Parent),
    [string]$OutputPath = (Join-Path (Split-Path $PSScriptRoot -Parent) 'qa-results'),
    [switch]$SkipRecording
)
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run this script on the Windows PC being measured.' }
$ProjectPath = (Resolve-Path $ProjectPath).Path
New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null
$OutputPath = (Resolve-Path $OutputPath).Path

# Search known installation locations without scanning every disk.
if (-not $GodotPath) {
    $candidate = Get-Command godot*, Godot* -CommandType Application -ErrorAction SilentlyContinue |
        Where-Object { $_.Source -match '\.exe$' } | Select-Object -First 1
    if ($candidate) { $GodotPath = $candidate.Source }
}
if (-not $GodotPath) {
    $roots = @((Join-Path $env:USERPROFILE 'Downloads'), (Join-Path $env:USERPROFILE 'Desktop'),
        (Join-Path $env:LOCALAPPDATA 'Programs'), (Join-Path $env:ProgramFiles 'Godot'),
        (Join-Path $env:ProgramFiles 'Steam\steamapps\common\Godot Engine'))
    $candidate = $roots | Where-Object { Test-Path $_ } | ForEach-Object {
        Get-ChildItem -LiteralPath $_ -Filter '*Godot*.exe' -File -Recurse -Depth 3 -ErrorAction SilentlyContinue
    } | Sort-Object @{Expression={ $_.Name -match 'console' };Descending=$true},LastWriteTime -Descending | Select-Object -First 1
    if ($candidate) { $GodotPath = $candidate.FullName }
}
if (-not $GodotPath -or -not (Test-Path -LiteralPath $GodotPath)) {
    throw 'Godot was not detected. Pass -GodotPath with the full path to your Godot 4 executable.'
}
$GodotPath = (Resolve-Path $GodotPath).Path
$version = (& $GodotPath --version | Out-String).Trim()
if ($version -notmatch '^4\.') { throw "Expected Godot 4, detected $version" }
$nvidia = Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
if (-not $nvidia) {
    $nvPath = Join-Path $env:WINDIR 'System32\nvidia-smi.exe'
    if (Test-Path $nvPath) { $nvidia = Get-Item $nvPath }
}
$adapters = @(Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,PNPDeviceID)
$audio = @(Get-CimInstance Win32_SoundDevice | Select-Object Name,Status)
$hardware = [ordered]@{
    captured_utc = (Get-Date).ToUniversalTime().ToString('o')
    godot = $GodotPath
    godot_version = $version
    gpu_adapters = $adapters
    sound_devices = $audio
    cpu = @(Get-CimInstance Win32_Processor | Select-Object Name)
    system_ram_bytes = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory
    physical_audio_playback = 'Requires listening to the running game. Device presence and movie audio do not prove speaker playback.'
}
$hardware | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 (Join-Path $OutputPath 'hardware.json')
Write-Host "Godot $version at $GodotPath"
$adapters | Format-Table Name,DriverVersion | Out-Host

# Import is graphical as well. Tests always run in real windows using Forward+.
$import = Start-Process -FilePath $GodotPath -ArgumentList @('--path',('"'+$ProjectPath+'"'),'--editor','--import','--rendering-method','forward_plus') -PassThru -Wait
if ($import.ExitCode -ne 0) { throw "Godot asset import failed, exit $($import.ExitCode)." }

function Invoke-GraphicalRun {
    param([int]$Preset,[string]$Name,[switch]$Record)
    $folder = Join-Path $OutputPath $Name
    New-Item -ItemType Directory -Path $folder -Force | Out-Null
    $arguments = @('--path',('"'+$ProjectPath+'"'),'--rendering-method','forward_plus',
        '--rendering-driver','vulkan','--resolution','1920x1080','--position','0,0','--disable-vsync')
    if ($Record) {
        # Godot's AVI writer records the rendered frames and mixed audio. This
        # fixed-rate recording pass is excluded from performance measurements.
        $arguments += @('--write-movie',('"'+(Join-Path $folder 'gameplay.avi')+'"'),'--fixed-fps','60')
    }
    $arguments += @('--','--qa',"--qa-preset=$Preset",'--qa-rounds=3',('"--qa-output='+$folder+'"'))
    $process = Start-Process -FilePath $GodotPath -ArgumentList $arguments -PassThru `
        -RedirectStandardOutput (Join-Path $folder 'godot.log') -RedirectStandardError (Join-Path $folder 'godot-errors.log')
    $samples = [System.Collections.Generic.List[object]]::new()
    $deadline = (Get-Date).AddMinutes(20)
    try {
        while (-not $process.HasExited) {
            if ((Get-Date) -gt $deadline) { throw "Timed out waiting for $Name after 20 minutes." }
            $working = $null
            try { $working = (Get-Process -Id $process.Id -ErrorAction Stop).WorkingSet64 } catch { }
            $gpuDedicated = $null
            try {
                $gpuRows = @(Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUProcessMemory -ErrorAction Stop |
                    Where-Object { $_.Name -match ('pid_'+$process.Id+'_') })
                if ($gpuRows.Count -gt 0) {
                    $gpuDedicated = ($gpuRows | Measure-Object -Property DedicatedUsage -Sum).Sum
                }
            } catch { }
            $boardUsed = $null
            $gpuUtil = $null
            if ($nvidia) {
                $nvExe = if ($nvidia.Source) { $nvidia.Source } else { $nvidia.FullName }
                $values = @(& $nvExe --query-gpu=memory.used,utilization.gpu --format=csv,noheader,nounits 2>$null)
                if ($values.Count -gt 0) {
                    $parts = $values[0] -split ','
                    $boardUsed = $parts[0].Trim()
                    $gpuUtil = $parts[1].Trim()
                }
            }
            $samples.Add([pscustomobject]@{utc=(Get-Date).ToUniversalTime().ToString('o');pid=$process.Id;
                process_ram_bytes=$working;process_gpu_dedicated_bytes=$gpuDedicated;
                gpu0_total_used_mib=$boardUsed;gpu0_utilization_percent=$gpuUtil})
            Start-Sleep -Milliseconds 1000
            $process.Refresh()
        }
    } finally {
        $samples | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $folder 'hardware-samples.csv')
        if (-not $process.HasExited) { Stop-Process -Id $process.Id }
    }
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) { throw "Run $Name failed, exit $($process.ExitCode). Inspect $folder." }
    $summaryPath = Join-Path $folder 'summary.json'
    if (-not (Test-Path $summaryPath)) { throw "Missing summary for $Name. Inspect Godot logs." }
    $summary = Get-Content -Raw $summaryPath | ConvertFrom-Json
    if ($summary.rendering_method -ne 'forward_plus') { throw "Forward+ was not active during $Name." }
    if ($summary.rounds -lt 3) { throw "Fewer than three complete rounds during $Name." }
    if ($summary.resolution -ne '(1920, 1080)') { throw "Unexpected resolution $($summary.resolution)." }
    if ($Record) { return }
    [pscustomobject]@{preset=$Name;fps=$summary.fps;one_percent_low_fps=$summary.one_percent_low_fps;
        median_frame_ms=$summary.frame_ms_median;p99_frame_ms=$summary.frame_ms_p99;
        rounds=$summary.rounds;adapter=$summary.adapter;
        peak_process_ram_bytes=($samples | Measure-Object process_ram_bytes -Maximum).Maximum;
        peak_process_gpu_dedicated_bytes=($samples | Measure-Object process_gpu_dedicated_bytes -Maximum).Maximum;
        peak_gpu0_total_used_mib=($samples | Measure-Object gpu0_total_used_mib -Maximum).Maximum}
}
$results = foreach ($preset in 0..3) {
    $name = @('Low','Medium','High','Ultra')[$preset]
    Write-Host "Running $name at 1080p in Forward+"
    Invoke-GraphicalRun -Preset $preset -Name $name
}
$results | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputPath 'comparison.csv')
$results | Format-Table | Out-Host
if (-not $SkipRecording) { Invoke-GraphicalRun -Preset 1 -Name 'Recording-Medium' -Record }
Write-Host "Saved results to $OutputPath. Listen to the game and inspect the screenshots and recording before marking audio or visuals verified."
