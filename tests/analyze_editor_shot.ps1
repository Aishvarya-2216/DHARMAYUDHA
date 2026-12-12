$ErrorActionPreference = "Continue"
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Bitmap]::FromFile("$env:TEMP\dy_editor.png")
Write-Output "size $($img.Width)x$($img.Height)"
$minX = $img.Width; $maxX = -1; $minY = $img.Height; $maxY = -1; $gold = 0; $saffron = 0
for ($y = 0; $y -lt $img.Height; $y += 3) {
  for ($x = 0; $x -lt $img.Width; $x += 3) {
    $c = $img.GetPixel($x, $y)
    $isGold = ($c.R -gt 170 -and $c.G -gt 110 -and $c.G -lt 200 -and $c.B -lt 120)
    $isSaff = ($c.R -gt 200 -and $c.G -gt 80 -and $c.G -lt 170 -and $c.B -lt 90)
    if ($isGold -or $isSaff) {
      $gold++
      if ($x -lt $minX) { $minX = $x }; if ($x -gt $maxX) { $maxX = $x }
      if ($y -lt $minY) { $minY = $y }; if ($y -gt $maxY) { $maxY = $y }
    }
  }
}
if ($gold -gt 0) {
  Write-Output "gold/saffron samples=$gold bbox=($minX,$minY)-($maxX,$maxY) size=$((($maxX-$minX)+1))x$((($maxY-$minY)+1))"
} else {
  Write-Output "no gold/saffron pixels found (game NOT embedded in editor)"
}
# coarse map: 48x27 cells, classify average brightness
$cols = 48; $rows = 27
$cw = [Math]::Floor($img.Width / $cols); $ch = [Math]::Floor($img.Height / $rows)
for ($ry = 0; $ry -lt $rows; $ry++) {
  $line = ""
  for ($rx = 0; $rx -lt $cols; $rx++) {
    $sum = 0; $n = 0; $warm = 0
    for ($yy = 0; $yy -lt $ch; $yy += 7) {
      for ($xx = 0; $xx -lt $cw; $xx += 7) {
        $c = $img.GetPixel($rx * $cw + $xx, $ry * $ch + $yy)
        $sum += ($c.R + $c.G + $c.B) / 3; $n++
        if ($c.R -gt 150 -and $c.B -lt 120) { $warm++ }
      }
    }
    $avg = if ($n) { $sum / $n } else { 0 }
    if ($warm -gt $n * 0.25) { $line += "G" }
    elseif ($avg -gt 170) { $line += "#" }
    elseif ($avg -gt 100) { $line += "+" }
    elseif ($avg -gt 45) { $line += "." }
    else { $line += " " }
  }
  Write-Output $line
}
$img.Dispose()
