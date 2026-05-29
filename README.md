# nukkitok（ヌッキトック）

TikTok風垂直スワイプでFANZA公式サンプル動画を無限再生するAndroidアプリ（MVP）。

**プロジェクト場所:** `C:\Users\myPC\dev\nukki-tok`

## セットアップ

1. [Flutter SDK](https://docs.flutter.dev/get-started/install) をインストール
2. 依存関係を取得:

```powershell
cd C:\Users\myPC\dev\nukki-tok
flutter pub get
```

3. `.env` に DMM API 認証情報を設定（ヌキ坂Z / nukizakaz）:

```
# WEBサービス利用登録で発行（api_id）
DMM_API_ID=（管理画面で発行した API ID）

# 商品情報API用登録の ID（affiliate_id、990〜999）
DMM_AFFILIATE_ID=nukizakaz-990
DMM_AFFILIATE_IDS=nukizakaz-990,...,nukizakaz-999

# サイト用（リンク等）
AFFILIATE_ID=nukizakaz-001
```

参照: [DMM API ガイド](https://affiliate.dmm.com/api/guide/) / [ItemList API](https://affiliate.dmm.com/api/v3/itemlist.html)

4. 実行:

```powershell
flutter run
```

## Android エミュレータ

AVD **`nukkitok_pixel`**（Pixel 6 / Android 15）を作成済みです。

初回のみ、**管理者として**ハイパーバイザドライバをインストールしてください:

```powershell
# エクスプローラーで右クリック → 管理者として実行
scripts\setup-emulator-admin.bat
```

再起動後、エミュレータ起動:

```powershell
scripts\start-emulator.ps1
cd C:\Users\myPC\dev\nukki-tok
flutter run
```

APK ビルド（デバッグ）:

```powershell
flutter build apk --debug
# 出力: build\app\outputs\flutter-apk\app-debug.apk
```

## リリース（GitHub APK 配布）

詳細: [`docs/RELEASE.md`](docs/RELEASE.md)

**ブログ用ダウンロードURL（例）**

```
https://github.com/YOUR_USER/nukki-tok/releases/latest/download/Nukki-Tok.apk
```

```powershell
# 署名キー作成（初回のみ）
.\scripts\generate-keystore.ps1

# リリース APK ビルド
.\scripts\build-release.ps1

# GitHub Release 作成（gh CLI）
.\scripts\publish-github-release.ps1 -Version 1.0.0
```

## アナリティクス（Firebase / GA4）

詳細: [`docs/ANALYTICS.md`](docs/ANALYTICS.md)

```powershell
dart pub global activate flutterfire_cli
flutterfire configure --project=YOUR_PROJECT_ID
```

`android/app/google-services.json` を配置後、リリースビルドで GA4 にイベントが送信されます。

## リリース APK（野良配布用）

### 1. 署名キー作成（初回のみ）

```powershell
scripts\generate-keystore.ps1
```

`android/key.properties` と `android/keystore/nukkitok-release.jks` が生成されます。

### 2. リリース APK ビルド

```powershell
scripts\build-release-apk.ps1
```

出力: `build\app\outputs\flutter-apk\app-release.apk`

> `key.properties` がない場合は debug 署名でビルドされます（配布には release 署名を推奨）。

### 3. 端末へインストール

```powershell
adb install build\app\outputs\flutter-apk\app-release.apk
```

## プロジェクト構成

```
lib/
├── main.dart                 # エントリーポイント（Hive / dotenv 初期化）
├── app.dart                  # MaterialApp
├── core/
│   ├── constants/            # アプリ定数・DMM定数
│   ├── hive/                 # HiveService（永続化）
│   └── theme/                # ダークテーマ
├── models/
│   └── video.dart            # Videoモデル + Hiveアダプター
├── providers/
│   └── video_providers.dart  # Riverpodプロバイダー
├── repositories/
│   └── dmm_repository.dart   # DMM ItemList API
├── screens/
├── widgets/
└── utils/
```

## 注意

- FANZA公式サンプル動画CDNを直接ストリーミング（サーバー不要）
- `.env` は Git 管理外（`.env.example` を参照）
- Android ビルドは C ドライブの ASCII パスで行うこと（OneDrive 日本語パスではビルド不可）
