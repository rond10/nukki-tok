# 開発用: .env または env.local.json から API キーを注入して flutter run
# 使い方: .\scripts\run-dev.ps1 [-Device emulator-5554]

param(
  [string]$Device = 'emulator-5554'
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
  Write-Host "Loaded secrets from .env -> env.local.json"
} elseif (-not (Test-Path $definesFile)) {
  Copy-Item (Join-Path $root 'env.defines.example.json') $definesFile
  Write-Host "Created env.local.json from example. Edit it with your API keys." -ForegroundColor Yellow
}

$flutter = Join-Path $env:USERPROFILE 'flutter\bin\flutter.bat'
if (-not (Test-Path $flutter)) {
  $flutter = 'flutter'
}

& $flutter run -d $Device --dart-define-from-file=env.local.json
