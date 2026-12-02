$ErrorActionPreference = 'Stop'
$Proj = 'F:\campus-flow\app'
$Sdk  = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\sdk'
$Hvigor = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\tools\hvigor\bin\hvigorw.js'

$env:DEVECO_SDK_HOME = $Sdk
Set-Location $Proj

Write-Host '[1/1] Building hap ...'
# hvigor 会把普通警告写到 stderr，这里统一收进来，避免被当成致命错误
$prev = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
$log = & node $Hvigor --mode module -p product=default -p module=entry@default assembleHap --no-daemon 2>&1
$code = $LASTEXITCODE
$ErrorActionPreference = $prev

$log | Select-Object -Last 12 | ForEach-Object { Write-Host $_ }

if ($code -ne 0 -or ($log | Out-String) -notmatch 'BUILD SUCCESSFUL') {
  Write-Host 'BUILD FAILED' -ForegroundColor Red
  exit 1
}
Write-Host 'BUILD OK' -ForegroundColor Green