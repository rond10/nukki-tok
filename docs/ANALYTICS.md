# Firebase Analytics（Google Analytics 4）セットアップ

Nukki-Tok は **Firebase Analytics** を使い、Google Analytics 4 のダッシュボードで利用状況を確認できます。

## 1. Firebase プロジェクト作成

1. [Firebase Console](https://console.firebase.google.com/) でプロジェクトを作成
2. **Android アプリを追加**
   - パッケージ名: `com.nukkitok.nukkitok`
3. `google-services.json` をダウンロードし、次の場所に配置:

```
android/app/google-services.json
```

（例は `android/app/google-services.json.example` を参照）

## 2. FlutterFire で設定ファイルを生成

```powershell
cd C:\Users\myPC\dev\nukki-tok
dart pub global activate flutterfire_cli
flutterfire configure --project=YOUR_PROJECT_ID
```

`lib/firebase_options.dart` が上書きされます。`REPLACE_ME` が残っているとアナリティクスは無効のままです。

## 3. リリース APK をビルド

```powershell
.\scripts\build-release.ps1
```

デバッグビルドではイベント送信をオフにしています（`kDebugMode`）。

## 4. GA4 でデータを見る

1. Firebase Console → **Analytics** → **Dashboard**
2. または [Google Analytics](https://analytics.google.com/) で同じプロジェクトの GA4 プロパティを開く

初回データ反映まで **24〜48時間** かかることがあります。DebugView は即時確認用:

```powershell
adb shell setprop debug.firebase.analytics.app com.nukkitok.nukkitok
```

## 記録される主なイベント

| イベント名 | 内容 |
|-----------|------|
| `app_open` | アプリ起動 |
| `screen_view` / `tab_selected` | タブ切り替え |
| `video_sample_start` | サンプル再生開始 |
| `video_sample_watched` | 50%以上視聴 |
| `affiliate_click` | FANZA購入リンクタップ |
| `share` | 共有 |
| `add_to_wishlist` / `remove_from_wishlist` | お気に入り |
| `watch_later_add` / `watch_later_remove` | あとで見る |
| `not_interested` | 興味がない |
| `feed_refresh` | フィード更新 |
| `search` | 作品検索 |
| `age_gate_accepted` | 年齢確認完了 |

## 未設定時の挙動

`google-services.json` または `firebase_options.dart` が未設定でも、アプリは通常どおり動作します（アナリティクスはスキップ）。
