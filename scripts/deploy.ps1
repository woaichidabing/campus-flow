$ErrorActionPreference = 'Stop'
$Proj   = 'F:\campus-flow\app'
$Sdk    = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\sdk'
$Lib    = "$Sdk\default\openharmony\toolchains\lib"
$Hdc    = "$Sdk\default\openharmony\toolchains\hdc.exe"
$Java   = 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\jbr\bin\java.exe'
$Keytool= 'D:\devecostudio-windows-26.0.0.851\DevEco Studio\jbr\bin\keytool.exe'
$Work   = "$Proj\.workbuddy\signing"
$Bundle = 'com.campus.circulation'
$HapIn  = "$Proj\entry\build\default\outputs\default\entry-default-unsigned.hap"
$HapOut = "$Work\entry-signed.hap"

if (-not (Test-Path $HapIn)) { Write-Host 'Unsigned hap not found. Run build first.' -ForegroundColor Red; exit 1 }
New-Item -ItemType Directory -Force -Path $Work | Out-Null

Write-Host '[1/4] Reading device UDID ...'
$udidOutput = & $Hdc shell bm get -u 2>$null
$udid = ($udidOutput | Out-String) -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^[0-9A-Fa-f]{64}$' } | Select-Object -First 1
if (-not $udid) { Write-Host 'Device not connected.' -ForegroundColor Red; & $Hdc list targets; exit 1 }
Write-Host "UDID = $udid"

Write-Host '[2/4] Generating profile bound to this device ...'
$tpl = Get-Content "$Lib\UnsgnedDebugProfileTemplate.json" -Raw | ConvertFrom-Json
$tpl.'bundle-info'.'bundle-name' = $Bundle
$tpl.'debug-info'.'device-ids' = @($udid)
$tpl.validity.'not-before' = 1700000000
$tpl.validity.'not-after' = 2000000000
$tpl | ConvertTo-Json -Depth 12 | Set-Content "$Work\profile.json" -Encoding utf8

& $Java -jar "$Lib\hap-sign-tool.jar" sign-profile `
  -keyAlias 'openharmony application profile debug' `
  -signAlg 'SHA256withECDSA' -mode 'localSign' `
  -profileCertFile "$Lib\OpenHarmonyProfileDebug.pem" `
  -inFile "$Work\profile.json" `
  -keystoreFile "$Lib\OpenHarmony.p12" `
  -outFile "$Work\profile.p7b" `
  -keyPwd '123456' -keystorePwd '123456' | Select-Object -Last 1
if (-not (Test-Path "$Work\profile.p7b")) { Write-Host 'sign-profile FAILED' -ForegroundColor Red; exit 1 }

Write-Host '[3/4] Building certificate chain ...'
$prof = Get-Content "$Work\profile.json" -Raw | ConvertFrom-Json
Set-Content "$Work\leaf.pem" $prof.'bundle-info'.'development-certificate' -Encoding ascii -NoNewline
Copy-Item "$Work\leaf.pem" "$Work\app-chain.pem" -Force
foreach ($alias in @('openharmony application ca','openharmony application root ca')) {
  & $Keytool -exportcert -rfc -alias $alias -keystore "$Lib\OpenHarmony.p12" -storetype PKCS12 -storepass 123456 2>$null | Out-File "$Work\app-chain.pem" -Append -Encoding ascii
}
$certCount = (Select-String -Path "$Work\app-chain.pem" -Pattern 'BEGIN CERTIFICATE').Count
Write-Host "certificates in chain = $certCount"

Write-Host '[3/4] Signing hap ...'
& $Java -jar "$Lib\hap-sign-tool.jar" sign-app `
  -mode localSign -keyAlias 'openharmony application release' -signAlg 'SHA256withECDSA' `
  -appCertFile "$Work\app-chain.pem" -profileFile "$Work\profile.p7b" `
  -inFile $HapIn -outFile $HapOut `
  -compatibleVersion 24 -keystoreFile "$Lib\OpenHarmony.p12" `
  -keyPwd '123456' -keystorePwd '123456' | Select-Object -Last 1
if (-not (Test-Path $HapOut)) { Write-Host 'sign-app FAILED' -ForegroundColor Red; exit 1 }

Write-Host '[4/4] Installing and launching ...'
& $Hdc install -r $HapOut
& $Hdc shell aa force-stop $Bundle | Out-Null
& $Hdc shell aa start -a EntryAbility -b $Bundle
Write-Host 'DONE' -ForegroundColor Green