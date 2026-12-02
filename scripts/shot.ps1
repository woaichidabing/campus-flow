$ErrorActionPreference = 'Stop'
$Sdk  = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\sdk'
$Hdc  = "$Sdk\default\openharmony\toolchains\hdc.exe"
$Out  = 'F:\campus-flow\app\.workbuddy\screens'
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$remote = '/data/local/tmp/shot.png'
$local = "$Out\shot-$stamp.png"

& $Hdc shell uitest screenCap -p $remote | Out-Null
& $Hdc file recv $remote $local | Out-Null
if (Test-Path $local) {
  Write-Host "SCREENSHOT OK -> $local" -ForegroundColor Green
} else {
  Write-Host 'SCREENSHOT FAILED' -ForegroundColor Red
  exit 1
}