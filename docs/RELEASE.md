# Nukki-Tok リリース手順（GitHub Releases）

ブログに貼る **直接ダウンロードURL** は GitHub Releases の APK 添付ファイルを使います。

## ブログ用ダウンロードURL（例）

リポジトリが `https://github.com/YOUR_USER/nukki-tok` の場合:

| 用途 | URL |
|------|-----|
| **常に最新版** | `https://github.com/YOUR_USER/nukki-tok/releases/latest/download/Nukki-Tok.apk` |
| **特定バージョン** | `https://github.com/YOUR_USER/nukki-tok/releases/download/v1.0.0/Nukki-Tok.apk` |

WordPress のボタン・リンクの `href` にそのまま貼れます。

## 初回セットアップ

### 1. GitHub リポジトリ作成

```powershell
cd C:\Users\myPC\dev\nukki-tok
git init
git add .
git commit -m "Initial release: Nukki-Tok v1.0.0"
gh repo create YOUR_USER/nukki-tok --private --source=. --push
```

（公開リポジトリにする場合は `--public`）

### 2. 署名キー（初回のみ）

```powershell
.\scripts\generate-keystore.ps1
```

`android/key.properties` と `android/keystore/nukkitok-release.jks` を生成（**Git にコミットしない**）。

### 3. Firebase（アナリティクス）

`docs/ANALYTICS.md` を参照し、`google-services.json` と `flutterfire configure` を完了してからリリースビルドしてください。

### 4. API キー

`.env` または `env.local.json` に DMM API キーを設定（`env.defines.example.json` 参照）。

## リリースの作り方

### 方法A: スクリプト（推奨）

[GitHub CLI](https://cli.github.com/) をインストールし、ログイン済みであること。

```powershell
.\scripts\publish-github-release.ps1 -Version 1.0.0
```

- `pubspec.yaml` のバージョンと一致するタグ `v1.0.0` を作成
- リリース APK をビルド
- GitHub Release に `Nukki-Tok.apk` をアップロード

### 方法B: 手動

```powershell
.\scripts\build-release.ps1
gh release create v1.0.0 `
  build\app\outputs\flutter-apk\app-release.apk `
  --title "Nukki-Tok v1.0.0" `
  --notes "初回リリース"
```

アセット名を `Nukki-Tok.apk` にしたい場合:

```powershell
Copy-Item build\app\outputs\flutter-apk\app-release.apk Nukki-Tok.apk
gh release create v1.0.0 Nukki-Tok.apk --title "Nukki-Tok v1.0.0"
Remove-Item Nukki-Tok.apk
```

### 方法C: タグ push で自動（CI）

`v*` タグを push すると `.github/workflows/release.yml` がビルドして Release を作成します。  
GitHub リポジトリの **Secrets** に以下を登録してください:

| Secret | 内容 |
|--------|------|
| `DMM_API_ID` | DMM API ID |
| `DMM_AFFILIATE_ID` | アフィリエイト ID |
| `DMM_AFFILIATE_IDS` | カンマ区切り ID 一覧 |
| `AFFILIATE_ID` | サイト用 ID |
| `ANDROID_KEYSTORE_BASE64` | release keystore の Base64 |
| `ANDROID_KEYSTORE_PASSWORD` | keystore パスワード |
| `ANDROID_KEY_ALIAS` | エイリアス |
| `ANDROID_KEY_PASSWORD` | キーパスワード |
| `GOOGLE_SERVICES_JSON` | `google-services.json` の全文 |

## バージョン更新時

1. `pubspec.yaml` の `version:` を更新（例 `1.0.1+2`）
2. `.\scripts\publish-github-release.ps1 -Version 1.0.1`
3. ブログの「latest」リンクはそのまま使える（常に最新を指す）

## 注意

- APK は **提供元不明アプリ** としてのインストールが必要
- `.env` / `env.local.json` / 署名キーはリポジトリに含めない
- プライバシーポリシーに Firebase Analytics の利用を記載することを推奨
