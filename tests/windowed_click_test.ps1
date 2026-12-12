# Real OS-mouse windowed test for DHARMAYUDHA main menu.
# Launches the game WINDOWED (console exe keeps stdout for [UI] logs),
# screenshots it, moves the REAL Windows cursor onto the FIGHT button,
# screenshots hover state, performs a REAL OS click (mouse_event), then
# checks logs + screenshot diff to prove scene transition happened.
$ErrorActionPreference = "Continue"
$proj = "C:\Users\aish1\OneDrive\Documents\dharmayudha"
$g = "C:\Users\aish1\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
$dir = "$env:TEMP\dy_windowed"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class U32 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, int e);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", SetLastError=true)] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  public static IntPtr FindByPid(uint targetPid) {
    IntPtr found = IntPtr.Zero;
    EnumWindows(delegate(IntPtr h, IntPtr l) {
      uint pid; GetWindowThreadProcessId(h, out pid);
      if (pid == targetPid && IsWindowVisible(h)) {
        var sb = new System.Text.StringBuilder(256);
        GetWindowText(h, sb, 256);
        if (sb.ToString().Contains("DHARMAYUDHA")) { found = h; return false; }
      }
      return true;
    }, IntPtr.Zero);
    return found;
  }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X,Y; }
}
"@

function Get-ClientOrigin($hwnd) {
  $r = New-Object U32+RECT
  [U32]::GetWindowRect($hwnd, [ref]$r) | Out-Null
  $winW = $r.R - $r.L
  $winH = $r.B - $r.T
  $ox = $r.L
  $oy = $r.T
  # outer window -> client area (standard Win11 borders at 100% DPI)
  $clientX = $ox + 8
  $clientY = $oy + 31
  $clientW = $winW - 16
  $clientH = $winH - 39
  return @($clientX, $clientY, $clientW, $clientH)
}
function Shot($path, $x0, $y0, $w, $h) {
  $bmp = New-Object System.Drawing.Bitmap($w, $h)
  $gfx = [System.Drawing.Graphics]::FromImage($bmp)
  $gfx.CopyFromScreen($x0, $y0, 0, 0, $bmp.Size)
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $gfx.Dispose(); $bmp.Dispose()
}
function Pixel($img, $x, $y) { $c = $img.GetPixel($x, $y); return @($c.R, $c.G, $c.B) }
function DiffScore($a, $b) {
  $n = 0; $diff = 0
  for ($x = 8; $x -lt $a.Width - 8; $x += 24) {
    for ($y = 8; $y -lt $a.Height - 8; $y += 24) {
      $n++
      $pa = $a.GetPixel($x, $y); $pb = $b.GetPixel($x, $y)
      if ([Math]::Abs([int]$pa.R - $pb.R) + [Math]::Abs([int]$pa.G - $pb.G) + [Math]::Abs([int]$pa.B - $pb.B) -gt 60) { $diff++ }
    }
  }
  if ($n -eq 0) { return 0 }
  return [Math]::Round(100.0 * $diff / $n, 1)
}

$out = "$dir\game.log"; $err = "$dir\game.err"
Remove-Item $out, $err -ErrorAction SilentlyContinue
$proc = Start-Process -FilePath $g -ArgumentList '--path', $proj, '--resolution', '1280x720' -RedirectStandardOutput $out -RedirectStandardError $err -PassThru
Write-Output "launched pid=$($proc.Id)"
$hwnd = [IntPtr]::Zero
for ($i = 0; $i -lt 40; $i++) {
  Start-Sleep -Milliseconds 500
  # console stub spawns the real GUI exe as a child process; use ITS handle
  $kids = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.ParentProcessId -eq $proc.Id }
  foreach ($child in $kids) {
    try {
      $cp = [System.Diagnostics.Process]::GetProcessById([int]$child.ProcessId)
      $cp.Refresh()
      if ($cp.MainWindowHandle -ne 0) { $hwnd = $cp.MainWindowHandle; break }
    } catch {}
  }  if ($hwnd -eq [IntPtr]::Zero) { $hwnd = [U32]::FindByPid([uint32]$proc.Id) }
  if ($hwnd -ne [IntPtr]::Zero) { break }
  if ($proc.HasExited) { break }
}
if ($hwnd -eq [IntPtr]::Zero) { Write-Output "RESULT NO_WINDOW"; if (-not $proc.HasExited) { Stop-Process $proc.Id -Force }; exit 3 }
Start-Sleep -Seconds 3
$co = Get-ClientOrigin $hwnd
$cx0, $cy0, $cw, $ch = $co[0], $co[1], $co[2], $co[3]
Write-Output "client origin=($cx0,$cy0) size=($cw,$ch)"
$sx = $cw / 1280.0; $sy = $ch / 720.0
Shot "$dir\before.png" $cx0 $cy0 $cw $ch

# FIGHT button rect (canvas coords, measured in-engine): (38,188) size (424,42)
$bcx = [int](250 * $sx); $bcy = [int](209 * $sy)
[U32]::SetCursorPos($cx0 + $bcx, $cy0 + $bcy) | Out-Null
Start-Sleep -Milliseconds 700
Shot "$dir\hover.png" $cx0 $cy0 $cw $ch
$imgH = [System.Drawing.Bitmap]::FromFile("$dir\hover.png")
$imgB = [System.Drawing.Bitmap]::FromFile("$dir\before.png")
$ph = Pixel $imgH $bcx $bcy
$pb = Pixel $imgB $bcx $bcy
Write-Output "pixel@FIGHT before=($($pb[0]),$($pb[1]),$($pb[2])) hover=($($ph[0]),$($ph[1]),$($ph[2]))"

[U32]::mouse_event(2, 0, 0, 0, 0)  # LEFTDOWN
Start-Sleep -Milliseconds 120
[U32]::mouse_event(4, 0, 0, 0, 0)  # LEFTUP
Start-Sleep -Seconds 3
Shot "$dir\after.png" $cx0 $cy0 $cw $ch
$imgA = [System.Drawing.Bitmap]::FromFile("$dir\after.png")
$diff = DiffScore $imgB $imgA
Write-Output "screenshot diff before->after = $diff %"
Write-Output "--- game log [UI] lines ---"
Get-Content $out -ErrorAction SilentlyContinue | Select-String "\[UI" | ForEach-Object { $_.Line }
Write-Output "--- game log errors ---"
Get-Content $out, $err -ErrorAction SilentlyContinue | Select-String "SCRIPT ERROR|ERROR:" | Select-Object -First 5 | ForEach-Object { $_.Line }
if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
Write-Output "RESULT screenshots in $dir (before.png hover.png after.png)"
