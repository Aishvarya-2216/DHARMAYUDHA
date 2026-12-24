param(
    [Parameter(Mandatory)][string]$Package,
    [ValidateRange(0, 3)][int]$Quality = 1,
    [ValidateRange(60, 900)][int]$TimeoutSeconds = 300
)
$ErrorActionPreference = "Stop"
$packageRoot = (Resolve-Path -LiteralPath $Package).Path
$binaryDir = Join-Path $packageRoot "Dharmayudha/Binaries/Win64"
$game = Get-ChildItem -LiteralPath $binaryDir -Filter "Dharmayudha*.exe" |
    Where-Object { $_.Name -notmatch 'Shipping' } | Select-Object -First 1
if (!$game) { throw "Build the Development package before benchmarking." }
$logPath = Join-Path $packageRoot "Benchmark-Q$Quality.log"
$process = Start-Process -FilePath $game.FullName -WorkingDirectory $packageRoot -PassThru -ArgumentList @(
    "-DharmaBenchmark", "-DharmaCapture", "-DharmaQuality=$Quality",
    "-windowed", "-ForceRes", "-ResX=1920", "-ResY=1080", '-unattended', '-nosplash', ('-abslog="{0}"' -f $logPath)
)
$deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
$peakVram = $null
$peakRam = 0
$hasGpuCounter = $true
try {
    while (!$process.HasExited -and [DateTime]::UtcNow -lt $deadline) {
        Start-Sleep -Milliseconds 750
        $process.Refresh()
        if ($process.HasExited) { break }
        $peakRam = [Math]::Max($peakRam, $process.WorkingSet64)
        if ($hasGpuCounter) {
            try {
                $path = '\GPU Process Memory(*)\Dedicated Usage'
                $samples = (Get-Counter -Counter $path -ErrorAction Stop).CounterSamples | Where-Object {
                    $_.InstanceName -like "pid_$($process.Id)_*"
                }
                if ($samples) {
                    $bytes = ($samples | Measure-Object -Property CookedValue -Sum).Sum
                    $peakVram = [Math]::Max([double]$peakVram, $bytes)
                }
            } catch { $hasGpuCounter = $false }
        }
    }
    if (!$process.HasExited) { throw "Benchmark timed out after $TimeoutSeconds seconds." }
    if ($process.ExitCode -ne 0) { throw "The game exited with code $($process.ExitCode)." }
    $report = Select-String -LiteralPath $logPath -Pattern "DHARMA (GPU|RIG|MATCH|PERF)" | ForEach-Object Line
    $report
    if (@($report | Where-Object { $_ -match "DHARMA MATCH" }).Count -ne 3) { throw "Fewer than three matches were logged." }
    "Peak sampled process working set: {0:N1} MiB" -f ($peakRam / 1MB)
    if ($null -ne $peakVram) { "Peak sampled process dedicated GPU memory, all adapters: {0:N1} MiB" -f ($peakVram / 1MB) }
    else { "Process dedicated GPU memory counter unavailable." }
} finally {
    if (!$process.HasExited) { $process.Kill() }
}
