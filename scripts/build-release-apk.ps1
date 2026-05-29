# nukkitok リリース APK ビルド
$ErrorActionPreference = 'Stop'

$env:JAVA_HOME = "$env:USERPROFILE\jdk-17"
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:Path = "$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:USERPROFILE\flutter\bin;$env:Path"

$projectRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
Set-Location $projectRoot

$keyProps = Join-Path $projectRoot 'android\key.properties'
if (-not (Test-Path $keyProps)) {
  Write-Host 'key.properties not found. Building with debug signing.' -ForegroundColor Yellow
  Write-Host 'For release signing run: scripts\generate-keystore.ps1' -ForegroundColor Yellow
}

Write-Host 'Building release APK...' -ForegroundColor Cyan
flutter pub get
flutter build apk --release

$apk = Join-Path $projectRoot 'build\app\outputs\flutter-apk\app-release.apk'
if (Test-Path $apk) {
  $info = Get-Item $apk
  Write-Host ''
  Write-Host 'Build successful!' -ForegroundColor Green
  Write-Host "Output: $($info.FullName)"
  Write-Host "Size:   $([math]::Round($info.Length / 1MB, 2)) MB"
} else {
  Write-Host 'APK not found after build.' -ForegroundColor Red
  exit 1
}
