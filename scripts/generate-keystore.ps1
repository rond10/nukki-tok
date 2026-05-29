# nukkitok リリース用キーストア生成
# 初回のみ実行。パスワードは安全な場所に保管してください。

$ErrorActionPreference = 'Stop'

$jdk = "$env:USERPROFILE\jdk-17\bin\keytool.exe"
if (-not (Test-Path $jdk)) {
  Write-Host 'keytool not found. Install JDK 17 first.' -ForegroundColor Red
  exit 1
}

$keystoreDir = Join-Path $PSScriptRoot '..\android\keystore'
$keystoreFile = Join-Path $keystoreDir 'nukkitok-release.jks'
$keyProps = Join-Path $PSScriptRoot '..\android\key.properties'

New-Item -ItemType Directory -Force -Path $keystoreDir | Out-Null

if (Test-Path $keystoreFile) {
  Write-Host "Keystore already exists: $keystoreFile" -ForegroundColor Yellow
  exit 0
}

$storePass = Read-Host 'Keystore password (storePassword)'
$keyPass = $storePass

& $jdk -genkeypair -v `
  -keystore $keystoreFile `
  -alias nukkitok `
  -keyalg RSA -keysize 2048 -validity 10000 `
  -storepass $storePass -keypass $keyPass `
  -dname 'CN=nukkitok, OU=Dev, O=nukkitok, L=Tokyo, ST=Tokyo, C=JP'

@(
  "storePassword=$storePass"
  "keyPassword=$keyPass"
  "keyAlias=nukkitok"
  "storeFile=../keystore/nukkitok-release.jks"
) | ForEach-Object { $_ } | Out-String | ForEach-Object {
  $utf8NoBom = New-Object System.Text.UTF8Encoding $false
  [System.IO.File]::WriteAllText($keyProps, $_.TrimEnd(), $utf8NoBom)
}

Write-Host ''
Write-Host 'Created:' -ForegroundColor Green
Write-Host "  $keystoreFile"
Write-Host "  $keyProps"
Write-Host ''
Write-Host 'Next: scripts\build-release-apk.ps1' -ForegroundColor Cyan
