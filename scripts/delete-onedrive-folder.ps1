# OneDrive 側の空フォルダを削除するスクリプト
# Cursor で C:\Users\myPC\dev\nukki-tok を開いた状態で実行してください

$path = "D:\OneDrive\ドキュメント\nukki-tok"

if (-not (Test-Path $path)) {
  Write-Host "Already deleted: $path" -ForegroundColor Green
  exit 0
}

try {
  Remove-Item $path -Recurse -Force
  Write-Host "Deleted: $path" -ForegroundColor Green
} catch {
  Write-Host "Failed: $($_.Exception.Message)" -ForegroundColor Red
  Write-Host "Close Cursor windows using the OneDrive folder, then run this script again."
  exit 1
}
