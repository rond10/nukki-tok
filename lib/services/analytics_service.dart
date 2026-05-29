import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:nukkitok/firebase_options.dart';

/// Firebase Analytics（Google Analytics 4）ラッパー。
///
/// [google-services.json] と [DefaultFirebaseOptions] が未設定の場合は
/// イベント送信を行わず、ビルド・開発はそのまま続行できます。
class AnalyticsService {
  AnalyticsService._();

  static FirebaseAnalytics? _analytics;
  static bool _initialized = false;

  static bool get isEnabled => _analytics != null;

  static FirebaseAnalytics? get instance => _analytics;

  static Future<void> init() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    if (!DefaultFirebaseOptions.isConfigured) {
      debugPrint('[Analytics] Firebase options not configured — skipping.');
      return;
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _analytics = FirebaseAnalytics.instance;
      await _analytics!.setAnalyticsCollectionEnabled(!kDebugMode);
      await _analytics!.logAppOpen();
      debugPrint('[Analytics] Firebase Analytics initialized.');
    } catch (error, stackTrace) {
      debugPrint('[Analytics] init failed: $error');
      debugPrint('$stackTrace');
      _analytics = null;
    }
  }

  static Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    await _analytics?.logScreenView(
      screenName: screenName,
      screenClass: screenClass ?? screenName,
    );
  }

  static Future<void> logTabSelected(String tabName) async {
    await logScreenView(screenName: 'tab_$tabName');
    await _analytics?.logEvent(
      name: 'tab_selected',
      parameters: {'tab_name': tabName},
    );
  }

  static Future<void> logVideoSampleStart({
    required String contentId,
    required String feedTab,
  }) async {
    await _analytics?.logEvent(
      name: 'video_sample_start',
      parameters: {
        'content_id': _truncate(contentId),
        'feed_tab': feedTab,
      },
    );
  }

  static Future<void> logVideoSampleWatched({
    required String contentId,
    required String feedTab,
  }) async {
    await _analytics?.logEvent(
      name: 'video_sample_watched',
      parameters: {
        'content_id': _truncate(contentId),
        'feed_tab': feedTab,
      },
    );
  }

  static Future<void> logAffiliateClick({
    required String contentId,
    required String source,
  }) async {
    await _analytics?.logEvent(
      name: 'affiliate_click',
      parameters: {
        'content_id': _truncate(contentId),
        'source': source,
      },
    );
  }

  static Future<void> logShare({required String contentId}) async {
    await _analytics?.logShare(
      contentType: 'video',
      itemId: _truncate(contentId),
      method: 'system_share',
    );
  }

  static Future<void> logFavoriteToggle({
    required String contentId,
    required bool added,
  }) async {
    await _analytics?.logEvent(
      name: added ? 'add_to_wishlist' : 'remove_from_wishlist',
      parameters: {'content_id': _truncate(contentId)},
    );
  }

  static Future<void> logWatchLaterToggle({
    required String contentId,
    required bool added,
  }) async {
    await _analytics?.logEvent(
      name: added ? 'watch_later_add' : 'watch_later_remove',
      parameters: {'content_id': _truncate(contentId)},
    );
  }

  static Future<void> logNotInterested({
    required String scope,
    required String contentId,
  }) async {
    await _analytics?.logEvent(
      name: 'not_interested',
      parameters: {
        'scope': scope,
        'content_id': _truncate(contentId),
      },
    );
  }

  static Future<void> logFeedRefresh({required String feedTab}) async {
    await _analytics?.logEvent(
      name: 'feed_refresh',
      parameters: {'feed_tab': feedTab},
    );
  }

  static Future<void> logSearch({required String queryLength}) async {
    await _analytics?.logSearch(searchTerm: 'query_len_$queryLength');
  }

  static Future<void> logAgeGateAccepted() async {
    await _analytics?.logEvent(name: 'age_gate_accepted');
  }

  static String _truncate(String value, [int max = 100]) {
    if (value.length <= max) {
      return value;
    }
    return value.substring(0, max);
  }
}
