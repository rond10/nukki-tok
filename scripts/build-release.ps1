# Release APK/AAB (API keys via dart-define; .env is not bundled)
param(
  [ValidateSet('apk', 'appbundle')]
  [string]$Target = 'apk'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

$definesFile = Join-Path $root 'env.local.json'
$dotEnv = Join-Path $root '.env'

function Write-Utf8NoBom {
  param([string]$Path, [string]$Content)
  $utf8NoBom = New-Object System.Text.UTF8Encoding $false
  [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

function Convert-DotEnvToJson {
  param([string]$Path)
  $map = [ordered]@{}
  Get-Content $Path -Encoding UTF8 | ForEach-Object {
    $line = $_.Trim()
    if ($line.Length -eq 0 -or $line.StartsWith('#')) { return }
    $eq = $line.IndexOf('=')
    if ($eq -lt 1) { return }
    $key = $line.Substring(0, $eq).Trim()
    $value = $line.Substring($eq + 1).Trim()
    $map[$key] = $value
  }
  return ($map | ConvertTo-Json -Compress)
}

if (Test-Path $dotEnv) {
  Write-Utf8NoBom -Path $definesFile -Content (Convert-DotEnvToJson -Path $dotEnv)
} elseif (-not (Test-Path $definesFile)) {
  Write-Host "env.local.json not found. Copy env.defines.example.json and set your API keys." -ForegroundColor Red
  exit 1
}

$flutter = Join-Path $env:USERPROFILE 'flutter\bin\flutter.bat'
if (-not (Test-Path $flutter)) { $flutter = 'flutter' }

if ($Target -eq 'apk') {
  & $flutter build apk --release --dart-define-from-file=env.local.json
} else {
  & $flutter build appbundle --release --dart-define-from-file=env.local.json
}

if ($LASTEXITCODE -ne 0) {
  exit $LASTEXITCODE
}
