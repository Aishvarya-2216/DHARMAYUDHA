param(
    [Parameter(Mandatory)][string]$Package,
    [ValidateRange(0, 3)][int]$Quality = 1,
    [ValidateRange(60, 900)][int]$TimeoutSeconds = 300,
    [int]$MaxFps = 0
)
$ErrorActionPreference = "Stop"
$packageRoot = (Resolve-Path -LiteralPath $Package).Path
$binaryDir = Join-Path $packageRoot "Dharmayudha/Binaries/Win64"
$game = Get-ChildItem -LiteralPath $binaryDir -Filter "Dharmayudha*.exe" |
    Where-Object { $_.Name -notmatch 'Shipping' } | Select-Object -First 1
if (!$game) { throw "Build the Development package before benchmarking." }
$logPath = Join-Path $packageRoot "Benchmark-Q$Quality.log"
Remove-Item -LiteralPath $logPath -ErrorAction SilentlyContinue
$csvPath = Join-Path $packageRoot "Benchmark-Q$Quality.csv"
$jsonPath = Join-Path $packageRoot "Benchmark-Q$Quality.json"
$arguments = @(
    "-DharmaBenchmark", "-DharmaCapture", "-DharmaQuality=$Quality",
    "-windowed", "-ForceRes", "-ResX=1920", "-ResY=1080", '-unattended', '-nosplash', ('-abslog="{0}"' -f $logPath)
)
if ($MaxFps -gt 0) { $arguments += '-ExecCmds="t.MaxFPS ' + $MaxFps + '"' }
$process = Start-Process -FilePath $game.FullName -WorkingDirectory $packageRoot -PassThru -ArgumentList $arguments
$start = Get-Date
$deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
$peakRam = 0
$peakVram = $null
$peakGpuNvidia = 0.0
$peakVramNvidia = 0
$cpuPeak = 0.0
$prevCpu = [double]$process.TotalProcessorTime.TotalSeconds
$prevWall = (Get-Date).ToUniversalTime()
$loadSeconds = $null
$samples = @()
$hasGpuCounter = $true
try {
    while (!$process.HasExited -and [DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 1000
        $process.Refresh()
        if ($process.HasExited) { break }
        $ram = $process.WorkingSet64
        $peakRam = [Math]::Max($peakRam, $ram)
        $nowWall = (Get-Date).ToUniversalTime()
        $wallDelta = [Math]::Max(0.001, ($nowWall - $prevWall).TotalSeconds)
        $cpuNow = [double]$process.TotalProcessorTime.TotalSeconds
        $cpuPercent = (($cpuNow - $prevCpu) / $wallDelta / [Environment]::ProcessorCount) * 100
        $cpuPeak = [Math]::Max($cpuPeak, $cpuPercent)
        $prevCpu = $cpuNow
        $prevWall = $nowWall
        if ($null -eq $loadSeconds) {
            try {
                if ((Select-String -LiteralPath $logPath -Pattern "DHARMA MATCH" -ErrorAction SilentlyContinue)) {
                    $loadSeconds = [math]::Round(($nowWall - $start.ToUniversalTime()).TotalSeconds, 2)
                }
            } catch {}
        }
        $nvidia = & nvidia-smi --query-gpu=utilization.gpu,memory.used --format=csv,noheader,nounits 2>$null | Select-Object -First 1
        if ($nvidia) {
            $parts = $nvidia -split ','
            if ($parts.Count -ge 2) {
                $gpuN = [double]::Parse($parts[0].Trim(), [Globalization.CultureInfo]::InvariantCulture)
                $vramN = [int64]::Parse($parts[1].Trim(), [Globalization.CultureInfo]::InvariantCulture)
                $peakGpuNvidia = [Math]::Max($peakGpuNvidia, $gpuN)
                $peakVramNvidia = [Math]::Max($peakVramNvidia, $vramN)
            }
        }
        if ($hasGpuCounter) {
            try {
                $samplesVram = (Get-Counter -Counter '\GPU Process Memory(*)\Dedicated Usage' -ErrorAction Stop).CounterSamples |
                    Where-Object { $_.InstanceName -like "pid_$($process.Id)_*" }
                if ($samplesVram) {
                    $bytes = ($samplesVram | Measure-Object -Property CookedValue -Sum).Sum
                    $peakVram = [Math]::Max([double]$peakVram, $bytes)
                }
                $samplesGpu = (Get-Counter -Counter '\GPU Engine(*)\Utilization Percentage' -ErrorAction Stop).CounterSamples |
                    Where-Object { $_.InstanceName -like "pid_$($process.Id)_*" }
                $gpuUtil = if ($samplesGpu) { ($samplesGpu | Measure-Object -Property CookedValue -Average).Average } else { 0 }
            } catch { $hasGpuCounter = $false; $gpuUtil = 0 }
        } else { $gpuUtil = 0 }
        $samples += [pscustomobject]@{
            second = [math]::Round(((Get-Date) - $start).TotalSeconds, 2)
            ram_mib = [math]::Round($ram / 1MB, 1)
            cpu_percent = [math]::Round($cpuPercent, 1)
            gpu_util_percent = [math]::Round($gpuUtil, 1)
            vram_mib = if ($null -ne $peakVram) { [math]::Round($peakVram / 1MB, 1) } else { $null }
        }
    }
    if (!$process.HasExited) { throw "Benchmark timed out after $TimeoutSeconds seconds." }
    if ($process.ExitCode -ne 0) { throw "The game exited with code $($process.ExitCode)." }
    $report = Select-String -LiteralPath $logPath -Pattern "DHARMA (GPU|RIG|MATCH|PERF|OUTPUT)" | ForEach-Object Line
    $report
    if (@($report | Where-Object { $_ -match "DHARMA MATCH" }).Count -ne 3) { throw "Fewer than three matches were logged." }
    $perf = ($report | Where-Object { $_ -match "DHARMA PERF" } | Select-Object -Last 1)
    $output = ($report | Where-Object { $_ -match "DHARMA OUTPUT" } | Select-Object -Last 1)
    [pscustomobject]@{
        quality = $Quality
        frames = if ($perf) { ($perf -split 'frames=')[1] -split ' ' | Select-Object -First 1 } else { $null }
        mean_fps = if ($perf) { ($perf -split 'mean_fps=')[1] -split ' ' | Select-Object -First 1 } else { $null }
        p1_ms = if ($perf) { ($perf -split 'p1_ms=')[1] -split ' ' | Select-Object -First 1 } else { $null }
        low1_fps = if ($perf) { [math]::Round(1000.0 / [double]($perf -split 'p99_ms=')[1].Split(' ')[0], 1) } else { $null }
        p95_ms = if ($perf) { ($perf -split 'p95_ms=')[1] -split ' ' | Select-Object -First 1 } else { $null }
        p99_ms = if ($perf) { ($perf -split 'p99_ms=')[1] -split ' ' | Select-Object -First 1 } else { $null }
        max_ms = if ($perf) { ($perf -split 'max_ms=')[1] -split ' ' | Select-Object -First 1 } else { $null }
        peak_working_set_mib = if ($perf) { ($perf -split 'peak_working_set_MiB=')[1] -split ' ' | Select-Object -First 1 } else { $null }
        peak_rhi_texture_mib = if ($perf) { ($perf -split 'peak_rhi_texture_MiB=')[1] -split ' ' | Select-Object -First 1 } else { $null }
        peak_process_ram_mib = [math]::Round($peakRam / 1MB, 1)
        peak_cpu_percent = [math]::Round($cpuPeak, 1)
        peak_gpu_util_percent = [math]::Round($peakGpuNvidia, 1)
        peak_dedicated_vram_mib = if ($null -ne $peakVramNvidia) { [math]::Round($peakVramNvidia, 1) } else { if ($null -ne $peakVram) { [math]::Round($peakVram / 1MB, 1) } else { $null } }
        peak_gpu_util_process_counter = if ($samples) { [math]::Round((($samples | Measure-Object -Property gpu_util_percent -Maximum).Maximum), 1) } else { 0 }
        loading_seconds = $loadSeconds
        output_line = $output
    } | ConvertTo-Json | Set-Content -LiteralPath $jsonPath -Encoding UTF8
    $samples | Export-Csv -LiteralPath $csvPath -NoTypeInformation
    "Peak sampled process working set: {0:N1} MiB" -f ($peakRam / 1MB)
    if ($null -ne $peakVram) { "Peak sampled dedicated GPU memory: {0:N1} MiB" -f ($peakVram / 1MB) }
    else { "Process dedicated GPU memory counter unavailable." }
} finally {
    if (!$process.HasExited) { $process.Kill() }
}