# GitHub Release: build release APK, tag vX.Y.Z, upload Nukki-Tok.apk
param(
  [Parameter(Mandatory = $true)]
  [string]$Version,

  [string]$Notes = '',

  [switch]$SkipBuild
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root

$tag = "v$Version"
$apkName = 'Nukki-Tok.apk'
$stagingApk = Join-Path $root $apkName

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
  Write-Host 'GitHub CLI (gh) is required: https://cli.github.com/' -ForegroundColor Red
  exit 1
}

if (-not (Test-Path (Join-Path $root '.git'))) {
  Write-Host 'Git is not initialized. Run: git init' -ForegroundColor Red
  exit 1
}

$commitCount = (git rev-list --count HEAD 2>$null)
if (-not $commitCount -or [int]$commitCount -eq 0) {
  Write-Host 'No git commits yet. Commit first, then push to GitHub.' -ForegroundColor Red
  Write-Host 'Example:' -ForegroundColor Yellow
  Write-Host '  git add .'
  Write-Host '  git commit -m "Initial release: Nukki-Tok v1.0.0"'
  Write-Host '  gh repo create rond10/nukki-tok --public --source=. --push'
  exit 1
}

$remoteUrl = git remote get-url origin 2>$null
if (-not $remoteUrl) {
  Write-Host 'No git remote (origin). Create GitHub repo and add remote first.' -ForegroundColor Red
  Write-Host 'Example:' -ForegroundColor Yellow
  Write-Host '  gh repo create rond10/nukki-tok --public --source=. --push'
  exit 1
}

if (-not $SkipBuild) {
  Write-Host "Building release APK for $tag ..." -ForegroundColor Cyan
  & (Join-Path $PSScriptRoot 'build-release.ps1') -Target apk
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} else {
  Write-Host "Skipping build (-SkipBuild). Using existing APK." -ForegroundColor Yellow
}

$builtApk = Join-Path $root 'build\app\outputs\flutter-apk\app-release.apk'
if (-not (Test-Path $builtApk)) {
  Write-Host "APK not found: $builtApk" -ForegroundColor Red
  exit 1
}

Copy-Item $builtApk $stagingApk -Force

if ([string]::IsNullOrWhiteSpace($Notes)) {
  $Notes = "Nukki-Tok $tag`n`n- FANZA official sample videos (TikTok-style swipe)`n- Download: $apkName"
}

Write-Host "Creating GitHub release $tag ..." -ForegroundColor Cyan
$releaseArgs = @(
  'release', 'create', $tag, $stagingApk,
  '--title', "Nukki-Tok $tag",
  '--notes', $Notes
)

& gh @releaseArgs
$exit = $LASTEXITCODE
Remove-Item $stagingApk -ErrorAction SilentlyContinue

if ($exit -eq 0) {
  $remote = (gh repo view --json url -q '.url' 2>$null)
  if ($remote) {
    Write-Host ''
    Write-Host 'Release published!' -ForegroundColor Green
    Write-Host "Latest APK: $remote/releases/latest/download/$apkName"
    Write-Host "This tag:   $remote/releases/download/$tag/$apkName"
  }
} else {
  Write-Host 'gh release create failed.' -ForegroundColor Red
  Write-Host 'Check: gh auth status / git push / tag already exists' -ForegroundColor Yellow
}

exit $exit
