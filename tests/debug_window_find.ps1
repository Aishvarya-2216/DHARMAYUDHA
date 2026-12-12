$ErrorActionPreference = "Continue"
$g = "C:\Users\aish1\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
$proj = "C:\Users\aish1\OneDrive\Documents\dharmayudha"
$p = Start-Process -FilePath $g -ArgumentList '--path', $proj, '--resolution', '1280x720' -PassThru
Write-Output "stub=$($p.Id)"
for ($i = 0; $i -lt 10; $i++) {
  Start-Sleep -Seconds 1
  $kids = Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq $p.Id }
  foreach ($k in $kids) {
    try {
      $cp = [System.Diagnostics.Process]::GetProcessById([int]$k.ProcessId)
      $cp.Refresh()
      Write-Output "iter=$i child=$($k.ProcessId) handle=$($cp.MainWindowHandle) title=$($cp.MainWindowTitle)"
    } catch { Write-Output "iter=$i child=$($k.ProcessId) err=$($_.Exception.Message)" }
  }
  if (-not $kids) { Write-Output "iter=$i no child yet" }
}
# cleanup ONLY my tree (not editor 36468)
Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq $p.Id } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Write-Output "done"
