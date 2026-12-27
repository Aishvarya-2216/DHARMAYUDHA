param([ValidateSet("Screens","Measure","Video","Tour")] [string] $Mode="Screens",[ValidateRange(0,3)][int] $Quality=2,
      [ValidateRange(15,60)][int] $Seconds=45,[ValidateRange(-1,5)][int] $Hero=-1,[switch]$Cap60,[switch]$NativePreview,[switch]$Abilities)
$ErrorActionPreference="Stop"
$exe=Resolve-Path "$PSScriptRoot/../Build/DivineDuel/Windows/Dharmayudha/Binaries/Win64/Dharmayudha-Win64-Shipping.exe"
$built=Resolve-Path "$PSScriptRoot/../Binaries/Win64/Dharmayudha-Win64-Shipping.exe"
if((Get-FileHash $exe).Hash -ne (Get-FileHash $built).Hash){throw "Staged executable differs from latest Shipping build"}
$run=(Get-Date -Format "yyyyMMdd-HHmmss-fff")+"-hero$Hero"
$results=Join-Path $PSScriptRoot "../Build/FighterEvidence/$Mode-Q$Quality/$run"
Write-Host "Evidence directory $results"
New-Item -ItemType Directory -Force -Path $results | Out-Null
$saved=Join-Path $env:LOCALAPPDATA "Dharmayudha/Saved"
$flags="-windowed -ForceRes -ResX=1920 -ResY=1080 -unattended -d3d12 -DharmaQuality=$Quality"
if($Abilities){ $flags+=" -DharmaAbilities" }
if($NativePreview){ $flags+=" -DharmaNativePreview" }
if($Cap60){ $flags+=" -DharmaCap60" }
if($Hero -ge 0 -and $Mode -ne "Tour"){ $flags+=" -DharmaHero=$Hero" }
if($Mode -eq "Tour"){ $flags+=" -DharmaTour" }
elseif($Mode -eq "Screens"){ $flags+=" -DharmaCaptureAll -benchmark -fps=30" }
else { $flags+=" -DharmaBenchmark" }
$start=Get-Date
$p=Start-Process $exe -ArgumentList $flags -PassThru
if($Mode -eq "Video"){
    $ff=(Get-ChildItem "$PSScriptRoot/../Build/VideoTools/imageio_ffmpeg/binaries/ffmpeg*.exe")[0].FullName
    do {
        Start-Sleep -Milliseconds 250
        $p.Refresh()
        if($p.HasExited -or (Get-Date) -gt $start.AddSeconds(60)){ throw "Game window unavailable" }
    } until ($p.MainWindowHandle -ne 0 -and $p.MainWindowTitle -match 'Dharmayudha')
    Start-Sleep -Seconds 3
    $hwnd=$p.MainWindowHandle.ToInt64()
    & $ff -nostdin -y -loglevel error -filter_complex "gfxcapture=hwnd=${hwnd}:capture_cursor=0:max_framerate=60,hwdownload,format=bgra,fps=60,scale=1920:1080:flags=lanczos,format=yuv420p" -t $Seconds -c:v h264_nvenc -preset p3 -cq 18 -movflags +faststart "$results/Lanka.mp4"
    if($LASTEXITCODE){throw "Window recording failed"}
    [void]$p.CloseMainWindow()
    if(!$p.WaitForExit(60000)){throw "Timed out waiting for capture window to close"}
    return
}
if($Mode -eq "Measure"){
    $samples=while(!$p.HasExited -and (Get-Date) -lt $start.AddMinutes(5)){
        $m=& nvidia-smi --query-gpu=index,memory.used,utilization.gpu --format=csv,noheader,nounits
        if($LASTEXITCODE){throw "NVIDIA adapter sampling failed"}
        foreach($line in $m){
            $gpu,$memory,$utilization=$line -split ',\s*'

            [pscustomobject]@{Elapsed=((Get-Date)-$start).TotalSeconds; GPU=$gpu; AdapterMiB=[int]$memory; UtilizationPct=$utilization}
        }
        Start-Sleep -Milliseconds 800
    }
    $samples|Export-Csv "$results/adapter.csv" -NoTypeInformation
    $samples|Measure-Object AdapterMiB -Maximum
}
if(!$p.WaitForExit(900000) -or $p.ExitCode -ne 0){ throw "Game did not exit cleanly ($($p.ExitCode))" }
if($Mode -eq "Screens"){
    $shots=Get-ChildItem "$saved/Screenshots/*.png" | Where-Object LastWriteTime -ge $start
    $shots|Copy-Item -Destination $results
    if($shots.Count -ne 18){throw "Expected 18 captures, got $($shots.Count)"}
}else{
    $report=Get-Item "$saved/DuelBenchmark.txt"
    if($report.LastWriteTime -lt $start){throw "Stale results"}
    if($Mode -eq "Tour"){
        $matches=Select-String -Path $report.FullName -Pattern '^(.+ vs .+) seed='
        if(($matches|ForEach-Object {$_.Matches[0].Groups[1].Value}|Sort-Object -Unique).Count -ne 15){throw 'Incomplete tour'}
        # Five fixed simulation ticks per render is used for test throughput. No performance data from this run.
        $matches.Line|Set-Content "$results/Matchups.txt"
        return
    }
    $delays=Get-Item "$saved/DuelSlowFrames.csv"
    if($delays.LastWriteTime -lt $start){throw "Stale frame trace"}
    Copy-Item $delays.FullName $results
    Copy-Item $report.FullName $results
    Get-Content $report.FullName
}

