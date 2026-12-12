$ErrorActionPreference = "Continue"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32 {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
}
"@
$p = Get-Process -Id 36468 -ErrorAction SilentlyContinue
if ($p) {
  $r = New-Object W32+RECT
  [W32]::GetWindowRect($p.MainWindowHandle, [ref]$r) | Out-Null
  $w = $r.R - $r.L; $h = $r.B - $r.T
  Write-Output "editor rect ($($r.L),$($r.T)) ${w}x${h} title=$($p.MainWindowTitle)"
  $bmp = New-Object System.Drawing.Bitmap($w, $h)
  $gfx = [System.Drawing.Graphics]::FromImage($bmp)
  $gfx.CopyFromScreen($r.L, $r.T, 0, 0, $bmp.Size)
  $bmp.Save("$env:TEMP\dy_editor.png")
  $gfx.Dispose(); $bmp.Dispose()
  Write-Output "saved $env:TEMP\dy_editor.png"
} else {
  Write-Output "editor process 36468 not found"
}
