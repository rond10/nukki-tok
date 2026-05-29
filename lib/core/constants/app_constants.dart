class HiveBoxes {
  static const settings = 'settings';
  static const favorites = 'favorites';
  static const watchHistory = 'watch_history';
  static const watchLater = 'watch_later';
  static const likedVideos = 'liked_videos';
  static const watchedContentIds = 'watched_content_ids';
}

class HiveKeys {
  static const ageGateAccepted = 'age_gate_accepted';
  static const termsAccepted = 'terms_accepted';
  static const isMuted = 'is_muted';
  static const startWithSound = 'start_with_sound';
  static const playbackSpeed = 'playback_speed';
  static const selectedGenres = 'selected_genres';
  static const recentGenreIds = 'recent_genre_ids';
  static const excludeWatchedFromFeed = 'exclude_watched_from_feed';
  static const smartphoneSamplesOnly = 'smartphone_samples_only';
  static const homeRecentShown = 'home_recent_shown';
  static const hiddenContentIds = 'hidden_content_ids';
  static const hiddenActressIds = 'hidden_actress_ids';
  static const hiddenGenreIds = 'hidden_genre_ids';
  static const appLockEnabled = 'app_lock_enabled';
}

class AppConstants {
  static const appName = 'nukkitok';
  static const appDisplayName = 'ヌッキトック';
  static const fanzaDisclaimer = 'FANZA公式サンプル動画を使用しています';

  static const newBadgeDays = 7;

  /// 新着フィード: 発売済みのみ・この日数以内の作品を対象
  static const newReleaseFeedWindowDays = 30;

  /// ホーム（ランダム）: レビュー件数の下限
  static const homeRandomMinReviewCount = 10;

  /// ホーム（ランダム）: offset 上限（sort=review）
  static const homeRandomOffsetMax = 2000;

  /// ホーム（ランダム）: 1回の取得で試すランダムページ数
  static const homeRandomPagesPerFetch = 4;

  /// ホームで最近表示した作品 ID の保持上限
  static const homeRecentMaxEntries = 400;

  /// ホーム最近表示リストの保持日数
  static const homeRecentRetentionDays = 7;

  static const dmmHitsPerPage = 50;

  /// 初回表示用に先に読み込む件数（残りはバックグラウンド取得）
  static const feedInitialCount = 10;

  /// 視聴履歴に記録する再生割合（完走しなくても記録）
  static const watchHistoryProgress = 0.5;

  static const watchHistoryNote =
      '視聴履歴は、動画を半分以上視聴した場合のみ残ります';

  /// ホーム初回表示時の操作ヒント表示時間
  static const homeGestureHintDuration = Duration(seconds: 5);

  static const seekSeconds = 10;

  /// フィード再生の開始位置（先頭の静止画・ロゴ区間をスキップ）
  static const feedStartOffset = Duration(seconds: 5);

  static const playbackSpeeds = [0.75, 1.0, 1.5];

  /// 長押し早送りの倍率
  static const holdPlaybackSpeed = 2.0;

  static const undoSwipeDuration = Duration(seconds: 4);
}
