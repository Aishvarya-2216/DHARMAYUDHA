$output = $args[0]
$interval = [int]$args[1]
$header = """Time""","CommittedBytes","CommitLimitBytes","PhysicalUsedBytes","PhysicalTotalBytes","VramUsedMiB","VramTotalMiB","ShaderWorkers"
Add-Content -Path $output -Value ($header -join ",")
while ($true) {
    $time = Get-Date -Format "o"
    $os = Get-CimInstance Win32_OperatingSystem
    $committed = $os.TotalVirtualMemorySize - $os.FreeVirtualMemorySize
    $commitLimit = $os.TotalVirtualMemorySize
    $physUsed = $os.TotalVisibleMemorySize - $os.FreePhysicalMemory
    $physTotal = $os.TotalVisibleMemorySize
    # VRAM via nvidia-smi
    $vramUsed = 0
    $vramTotal = 4096
    $nv = & nvidia-smi --query-gpu=memory.used,memory.total --format=csv,noheader,nounits 2>$null
    if ($nv) {
        $parts = $nv -split ','
        if ($parts.Length -ge 2) { $vramUsed = [int]($parts[0].Trim()); $vramTotal = [int]($parts[1].Trim()) }
    }
    $row = """$time""",$committed,$commitLimit,$([math]::Round($physUsed*1MB,0)),$([math]::Round($physTotal*1MB,0)),$vramUsed,$vramTotal,0
    Add-Content -Path $output -Value ($row -join ",")
    Start-Sleep -Seconds $interval
}