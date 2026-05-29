# nukkitok Android エミュレータ起動スクリプト

$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:JAVA_HOME = "$env:USERPROFILE\jdk-17"
$env:Path = "$env:JAVA_HOME\bin;$env:ANDROID_HOME\emulator;$env:ANDROID_HOME\platform-tools;$env:USERPROFILE\flutter\bin;$env:Path"

$avd = 'nukkitok_pixel'

Write-Host "Launching emulator: $avd" -ForegroundColor Cyan
Start-Process -FilePath "$env:ANDROID_HOME\emulator\emulator.exe" -ArgumentList "-avd", $avd

Write-Host 'Waiting for boot...'
for ($i = 1; $i -le 72; $i++) {
  $out = adb devices 2>&1 | Out-String
  if ($out -match 'emulator-\d+\s+device') {
    Write-Host 'Emulator ready!' -ForegroundColor Green
    flutter devices
    exit 0
  }
  Start-Sleep -Seconds 5
}

Write-Host 'Timeout. Check if hypervisor driver is installed (run setup-emulator-admin.ps1 as Admin).' -ForegroundColor Red
adb devices
exit 1
