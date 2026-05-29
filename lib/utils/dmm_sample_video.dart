import 'package:http/http.dart' as http;

/// FANZA 公式サンプル動画（cc3001 CDN）URL 生成。
/// sampleMovieURL（litevideo ページ）から再生用 MP4 を導出する。
class DmmSampleVideo {
  DmmSampleVideo._();

  static const _cdnBase = 'https://cc3001.dmm.co.jp/litevideo/freepv';
  static const _movieSizeKeys = [
    'size_720_480',
    'size_644_414',
    'size_560_360',
    'size_476_306',
  ];
  static const _qualitySuffixes = [
    '_hhb_w',
    '_hhb_b',
    '_dm_w',
    '_dm_s',
    '_dm_b',
    '_sm_w',
  ];

  static final Map<String, String?> _resolvedUrlCache = {};
  static final Set<String> _unplayableCache = {};

  /// sampleMovieURL.sp_flag が 1（[ItemList API](https://affiliate.dmm.com/api/v3/itemlist.html)）
  static bool isSmartphoneSample(Map<String, dynamic> item) {
    final sampleMovie = item['sampleMovieURL'];
    if (sampleMovie is! Map<String, dynamic>) {
      return false;
    }
    final flag = sampleMovie['sp_flag'];
    return flag == 1 || flag == '1';
  }

  /// フィード掲載可否（サンプル動画あり + 任意で sp_flag）
  static bool isFeedEligible(
    Map<String, dynamic> item, {
    bool smartphoneOnly = true,
  }) {
    if (!hasSampleMovie(item)) {
      return false;
    }
    if (smartphoneOnly && !isSmartphoneSample(item)) {
      return false;
    }
    return true;
  }

  /// ItemList の sampleMovieURL に動画サイズ URL があるか
  static bool hasSampleMovie(Map<String, dynamic> item) {
    final sampleMovie = item['sampleMovieURL'];
    if (sampleMovie is! Map<String, dynamic>) {
      return false;
    }
    return _movieSizeKeys.any((key) {
      final value = sampleMovie[key];
      return value is String && value.isNotEmpty;
    });
  }

  /// 再生候補 URL（高画質 → 低画質の順）
  static List<String> candidateUrls(String contentId) {
    final cid = contentId.trim().toLowerCase();
    if (cid.length < 3) {
      return const [];
    }
    final prefix = cid.substring(0, 1);
    final sub = cid.substring(0, 3);
    return _qualitySuffixes
        .map((suffix) => '$_cdnBase/$prefix/$sub/$cid/$cid$suffix.mp4')
        .toList();
  }

  static String primaryUrl(String contentId) {
    final urls = candidateUrls(contentId);
    return urls.isEmpty ? '' : urls.first;
  }

  /// CDN 上に実際に存在する MP4 URL を解決（キャッシュ付き）
  static Future<String?> resolvePlayableUrl(String contentId) async {
    final cid = contentId.trim().toLowerCase();
    if (cid.isEmpty) {
      return null;
    }
    if (_resolvedUrlCache.containsKey(cid)) {
      return _resolvedUrlCache[cid];
    }
    if (_unplayableCache.contains(cid)) {
      return null;
    }

    for (final url in candidateUrls(cid)) {
      if (await _urlExists(url)) {
        _resolvedUrlCache[cid] = url;
        return url;
      }
    }

    _unplayableCache.add(cid);
    _resolvedUrlCache[cid] = null;
    return null;
  }

  static Future<bool> isPlayable(String contentId) async {
    return await resolvePlayableUrl(contentId) != null;
  }

  /// 複数 contentId の URL 解決を並列実行（フィード取得の高速化）
  static Future<Map<String, String?>> resolvePlayableUrls(
    Iterable<String> contentIds, {
    int concurrency = 8,
  }) async {
    final ids = contentIds
        .map((id) => id.trim().toLowerCase())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    return resolvePlayableUrlsUntil(
      ids,
      maxPlayable: ids.length,
      concurrency: concurrency,
    );
  }

  /// 再生可能 URL が [maxPlayable] 件見つかった時点で打ち切る
  static Future<Map<String, String?>> resolvePlayableUrlsUntil(
    Iterable<String> contentIds, {
    required int maxPlayable,
    int concurrency = 8,
  }) async {
    final ids = contentIds
        .map((id) => id.trim().toLowerCase())
        .where((id) => id.isNotEmpty)
        .toList();
    if (ids.isEmpty || maxPlayable <= 0) {
      return const {};
    }

    final results = <String, String?>{};
    var playableCount = 0;

    for (var start = 0; start < ids.length && playableCount < maxPlayable;
        start += concurrency) {
      final end = (start + concurrency).clamp(0, ids.length);
      final batch = ids.sublist(start, end);
      final batchResults = await Future.wait(
        batch.map((id) async => MapEntry(id, await resolvePlayableUrl(id))),
      );
      for (final entry in batchResults) {
        results[entry.key] = entry.value;
        if (entry.value != null) {
          playableCount++;
          if (playableCount >= maxPlayable) {
            return results;
          }
        }
      }
    }
    return results;
  }

  static Future<bool> _urlExists(String url) async {
    final uri = Uri.parse(url);
    try {
      final head = await http
          .head(uri)
          .timeout(const Duration(seconds: 3));
      if (head.statusCode >= 200 && head.statusCode < 400) {
        return true;
      }
    } catch (_) {
      // HEAD 非対応 CDN 向けに Range GET へフォールバック
    }

    try {
      final response = await http
          .get(
            uri,
            headers: {'Range': 'bytes=0-0'},
          )
          .timeout(const Duration(seconds: 4));
      return response.statusCode == 200 || response.statusCode == 206;
    } catch (_) {
      return false;
    }
  }
}
