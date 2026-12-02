$ErrorActionPreference = 'Stop'
$Emu  = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\tools\emulator\Emulator.exe'
$Inst = 'D:/HuaweiEmu'
$Name = 'Mate 90 Pro'
$Img  = 'D:/HuaweiSdk'
$Hdc  = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe'

function Get-Targets {
    $out = & $Hdc list targets 2>$null | Out-String
    return $out.Trim()
}

$t = Get-Targets
if ($t -and $t -notmatch '\[Empty\]') {
    Write-Host "Emulator already running: $t" -ForegroundColor Green
    exit 0
}

Write-Host "[1/2] Starting emulator '$Name' (instance on D drive) ..."
Start-Process -FilePath $Emu -ArgumentList "-start `"$Name`" -instancePath `"$Inst`" -imageRoot `"$Img`" -noWindow" -WindowStyle Hidden

Write-Host '[2/2] Waiting for device online (max 180s) ...'
for ($i = 1; $i -le 90; $i++) {
    Start-Sleep -Seconds 2
    $t = Get-Targets
    if ($t -and $t -notmatch '\[Empty\]') {
        Write-Host "DEVICE READY: $t" -ForegroundColor Green
        exit 0
    }
    if ($i % 10 -eq 0) { Write-Host "  ... $($i*2)s" }
}

Write-Host 'TIMEOUT: emulator did not come online.' -ForegroundColor Red
exit 1