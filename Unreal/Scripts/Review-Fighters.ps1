param([ValidateSet("Screens","Measure","Video")] [string] $Mode="Screens",[ValidateRange(0,3)][int] $Quality=2)
$ErrorActionPreference="Stop"
$exe=Resolve-Path "$PSScriptRoot/../Build/Champions/Windows/Dharmayudha/Binaries/Win64/Dharmayudha-Win64-Shipping.exe"
$results=Join-Path $PSScriptRoot "../Build/FighterEvidence/$Mode-Q$Quality"
New-Item -ItemType Directory -Force -Path $results | Out-Null
$saved=Join-Path $env:LOCALAPPDATA "Dharmayudha/Saved"
$flags="-windowed -ForceRes -ResX=1920 -ResY=1080 -unattended -d3d12 -DharmaQuality=$Quality"
if($Mode -eq "Screens"){ $flags+=" -DharmaCaptureAll -benchmark -fps=30" }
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
    & $ff -nostdin -y -loglevel error -filter_complex "gfxcapture=hwnd=${hwnd}:capture_cursor=0:max_framerate=60,hwdownload,format=bgra,fps=60,scale=1920:1080:flags=lanczos,format=yuv420p" -t 15 -c:v h264_nvenc -preset p3 -cq 18 -movflags +faststart "$results/Lanka.mp4"
    if($LASTEXITCODE){throw "Window recording failed"}
    [void]$p.CloseMainWindow()
    if(!$p.WaitForExit(60000)){throw "Timed out waiting for capture window to close"}
    return
}
if($Mode -eq "Measure"){
    $samples=while(!$p.HasExited -and (Get-Date) -lt $start.AddMinutes(5)){
        $m=& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits
        [pscustomobject]@{Elapsed=((Get-Date)-$start).TotalSeconds; AdapterMiB=[int]$m}
        Start-Sleep -Milliseconds 800
    }
    $samples|Export-Csv "$results/adapter.csv" -NoTypeInformation
    $samples|Measure-Object AdapterMiB -Maximum
}
if(!$p.WaitForExit(300000) -or $p.ExitCode -ne 0){ throw "Game did not exit cleanly ($($p.ExitCode))" }
if($Mode -eq "Screens"){
    $shots=Get-ChildItem "$saved/Screenshots/*.png" | Where-Object LastWriteTime -ge $start
    $shots|Copy-Item -Destination $results
    if($shots.Count -ne 18){throw "Expected 18 captures, got $($shots.Count)"}
}else{
    $report=Get-Item "$saved/DuelBenchmark.txt"
    if($report.LastWriteTime -lt $start){throw "Stale results"}
    Copy-Item $report.FullName $results
    Get-Content $report.FullName
}

