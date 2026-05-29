import 'package:nukkitok/core/config/app_secrets.dart';

/// DMM アフィリエイト API 認証設定
/// ガイド: https://affiliate.dmm.com/api/guide/
/// ItemList: https://affiliate.dmm.com/api/v3/itemlist.html
/// FloorList: https://affiliate.dmm.com/api/v3/floorlist.html
/// GenreSearch: https://affiliate.dmm.com/api/v3/genresearch.html
/// ActressSearch: https://affiliate.dmm.com/api/v3/actresssearch.html
class DmmApiConfig {
  DmmApiConfig._();

  static int _affiliateIdIndex = 0;
  static final _apiAffiliateSuffix = RegExp(r'-(99[0-9])$');

  /// WEBサービス利用登録で発行される API ID（`api_id` パラメータ）
  static String get apiId => AppSecrets.dmmApiId;

  /// サイト用アフィリエイトID（リンク等。ItemList では使わない）
  static String get siteAffiliateId => AppSecrets.siteAffiliateId;

  /// ItemList 用 affiliate_id 一覧（990〜999）
  static List<String> get affiliateIds {
    final bulk = AppSecrets.dmmAffiliateIds;
    if (bulk.isNotEmpty) {
      return _splitIds(bulk);
    }

    final legacyBulk = AppSecrets.dmmApiIdsLegacy;
    if (legacyBulk.isNotEmpty) {
      return _splitIds(legacyBulk);
    }

    final single = AppSecrets.dmmAffiliateId;
    if (single.isNotEmpty) {
      return [single];
    }
    return [];
  }

  static List<String> _splitIds(String value) {
    return value
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// リクエストごとに affiliate_id をローテーション
  static String nextAffiliateId() {
    final ids = affiliateIds;
    if (ids.isEmpty) {
      return '';
    }
    final id = ids[_affiliateIdIndex % ids.length];
    _affiliateIdIndex++;
    return id;
  }

  static bool get isConfigured => apiId.isNotEmpty && affiliateIds.isNotEmpty;

  /// API ID / affiliate_id の設定ミス検出
  static String? get configurationHint {
    if (apiId.isEmpty) {
      return 'DMM_API_ID が未設定です。scripts\\run-dev.ps1 で起動するか、'
          'env.local.json に API ID を設定してください。';
    }
    if (_apiAffiliateSuffix.hasMatch(apiId)) {
      return 'DMM_API_ID に nukizakaz-990 などの値が入っています。これは affiliate_id 用です。'
          '「WEBサービス利用登録」で発行した別の API ID を DMM_API_ID に設定してください。';
    }
    if (affiliateIds.isEmpty) {
      return 'DMM_AFFILIATE_ID または DMM_AFFILIATE_IDS を設定してください（990〜999）。';
    }
    if (affiliateIds.every((id) => !_apiAffiliateSuffix.hasMatch(id))) {
      return 'ItemList の affiliate_id は 990〜999 で終わる ID が必要です（例: nukizakaz-990）。';
    }
    return null;
  }

  static String get configSummary {
    if (!isConfigured) {
      return '未設定';
    }
    final hint = configurationHint;
    if (hint != null) {
      return '要確認';
    }
    return '設定済み（affiliate ${affiliateIds.length}件）';
  }
}
