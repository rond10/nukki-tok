# Android Emulator ハイパーバイザセットアップ（管理者として実行）
# 右クリック → 「管理者として実行」

$ErrorActionPreference = 'Stop'

Write-Host '=== nukkitok Android Emulator Setup ===' -ForegroundColor Cyan

$features = @('HypervisorPlatform', 'VirtualMachinePlatform')
foreach ($feature in $features) {
  $state = (Get-WindowsOptionalFeature -Online -FeatureName $feature).State
  Write-Host "Feature $feature : $state"
  if ($state -ne 'Enabled') {
    Write-Host "Enabling $feature ..."
    Enable-WindowsOptionalFeature -Online -FeatureName $feature -All -NoRestart | Out-Null
  }
}

$driverDir = Join-Path $env:LOCALAPPDATA 'Android\Sdk\extras\google\Android_Emulator_Hypervisor_Driver'
$installer = Join-Path $driverDir 'silent_install.bat'

if (-not (Test-Path $installer)) {
  Write-Host "Driver not found: $installer" -ForegroundColor Red
  Write-Host 'Run sdkmanager first: emulator, system-images;android-35;google_apis_playstore;x86_64'
  exit 1
}

Write-Host 'Installing Android Emulator Hypervisor Driver ...'
Push-Location $driverDir
cmd /c silent_install.bat
Pop-Location

Write-Host ''
Write-Host 'Done. A reboot may be required.' -ForegroundColor Green
Write-Host 'After reboot, run: scripts\start-emulator.ps1' -ForegroundColor Yellow
Read-Host 'Press Enter to close'
