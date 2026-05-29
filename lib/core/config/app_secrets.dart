/// ビルド時注入シークレット（`--dart-define-from-file`）。
/// `.env` を APK に同梱せず、コンパイル時定数としてのみ渡す。
/// `String.fromEnvironment` は const 呼び出しのみビルド時の値が入る。
class AppSecrets {
  AppSecrets._();

  static String get dmmApiId =>
      const String.fromEnvironment('DMM_API_ID').trim();

  static String get siteAffiliateId =>
      const String.fromEnvironment('AFFILIATE_ID').trim();

  static String get dmmAffiliateIds =>
      const String.fromEnvironment('DMM_AFFILIATE_IDS').trim();

  static String get dmmAffiliateId =>
      const String.fromEnvironment('DMM_AFFILIATE_ID').trim();

  /// 旧 .env 互換
  static String get dmmApiIdsLegacy =>
      const String.fromEnvironment('DMM_API_IDS').trim();
}
