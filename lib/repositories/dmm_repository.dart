import 'dart:math';

import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/constants/dmm_api_endpoints.dart';
import 'package:nukkitok/core/constants/dmm_genres.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/repositories/dmm_api_client.dart';
import 'package:nukkitok/utils/dmm_sample_video.dart';

enum DmmSort { date, rank, review }

class DmmFeedFetchResult {
  const DmmFeedFetchResult({
    required this.videos,
    required this.nextOffset,
    required this.hasMore,
  });

  final List<Video> videos;
  final int nextOffset;
  final bool hasMore;
}

class DmmRepository {
  DmmRepository({DmmApiClient? api}) : _api = api ?? DmmApiClient();

  final DmmApiClient _api;
  String? _cachedVideoFloorId;

  /// [FloorList](https://affiliate.dmm.com/api/v3/floorlist.html) から videoa の floor_id を取得
  Future<String> videoFloorId() async {
    if (_cachedVideoFloorId != null) {
      return _cachedVideoFloorId!;
    }

    try {
      final result = await _api.getResult(DmmApiEndpoints.floorList, {});
      final sites = result['site'] as List<dynamic>? ?? [];
      for (final site in sites) {
        final siteMap = site as Map<String, dynamic>;
        if (siteMap['code'] != DmmTarget.site) {
          continue;
        }
        final services = siteMap['service'] as List<dynamic>? ?? [];
        for (final service in services) {
          final serviceMap = service as Map<String, dynamic>;
          if (serviceMap['code'] != DmmTarget.service) {
            continue;
          }
          final floors = serviceMap['floor'] as List<dynamic>? ?? [];
          for (final floor in floors) {
            final floorMap = floor as Map<String, dynamic>;
            if (floorMap['code'] == DmmTarget.floor) {
              _cachedVideoFloorId = '${floorMap['id']}';
              return _cachedVideoFloorId!;
            }
          }
        }
      }
    } catch (_) {
      // FloorList 失敗時は既知 ID にフォールバック
    }

    _cachedVideoFloorId = DmmTarget.videoFloorIdFallback;
    return _cachedVideoFloorId!;
  }

  /// [GenreSearch](https://affiliate.dmm.com/api/v3/genresearch.html)
  Future<List<DmmGenre>> fetchGenres({String? initial}) async {
    final floorId = await videoFloorId();
    final params = <String, String>{
      'floor_id': floorId,
      'hits': '500',
      'offset': '1',
    };
    if (initial != null && initial.isNotEmpty) {
      params['initial'] = initial;
    }

    final result = await _api.getResult(DmmApiEndpoints.genreSearch, params);
    final genres = result['genre'] as List<dynamic>? ?? [];
    return genres
        .map((g) {
          final map = g as Map<String, dynamic>;
          return DmmGenre(
            id: '${map['genre_id']}',
            name: map['name'] as String? ?? '',
          );
        })
        .where((g) => g.id.isNotEmpty && g.name.isNotEmpty)
        .toList();
  }

  /// [ActressSearch](https://affiliate.dmm.com/api/v3/actresssearch.html)
  Future<List<String>> searchActressIds(String keyword) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      return [];
    }

    final result = await _api.getResult(
      DmmApiEndpoints.actressSearch,
      {
        'keyword': trimmed,
        'hits': '5',
        'offset': '1',
      },
    );

    final actresses = result['actress'] as List<dynamic>? ?? [];
    return actresses
        .map((a) => '${(a as Map<String, dynamic>)['id']}')
        .where((id) => id.isNotEmpty)
        .toList();
  }

  /// フィード用: サンプル動画 + sp_flag 条件で絞り、件数が足りなければ API を追加取得
  Future<DmmFeedFetchResult> fetchFeedVideos({
    required int offset,
    DmmSort sort = DmmSort.date,
    List<String>? genreIds,
    bool smartphoneOnly = true,
    int targetCount = AppConstants.dmmHitsPerPage,
    bool preferReviewed = false,
    int? releaseWindowDays,
  }) async {
    final now = DateTime.now();
    final lteDate = sort == DmmSort.date
        ? DateTime(now.year, now.month, now.day, 23, 59, 59)
        : null;
    final gteDate = sort == DmmSort.date && releaseWindowDays != null
        ? DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: releaseWindowDays))
        : null;

    final videos = <Video>[];
    var currentOffset = offset;
    var hasMore = true;
    var rounds = 0;
    const maxRounds = 6;
    final newThreshold =
        now.subtract(const Duration(days: AppConstants.newBadgeDays));

    while (hasMore && rounds < maxRounds) {
      final items = await _fetchItemList(
        sort: sort,
        offset: currentOffset,
        genreIds: genreIds,
        gteDate: gteDate,
        lteDate: lteDate,
      );
      hasMore = items.length >= AppConstants.dmmHitsPerPage;
      currentOffset += AppConstants.dmmHitsPerPage;
      rounds++;

      final candidates = <Video>[];
      for (final item in items) {
        final map = item as Map<String, dynamic>;
        if (!DmmSampleVideo.isFeedEligible(
          map,
          smartphoneOnly: smartphoneOnly,
        )) {
          continue;
        }
        candidates.add(_parseItem(map, newThreshold));
      }

      final playableUrls = await DmmSampleVideo.resolvePlayableUrlsUntil(
        candidates.map((video) => video.contentId),
        maxPlayable: targetCount - videos.length,
      );
      for (final video in candidates) {
        if (videos.length >= targetCount) {
          break;
        }
        final playableUrl = playableUrls[video.contentId.trim().toLowerCase()];
        if (playableUrl != null) {
          videos.add(video.copyWith(mp4Url: playableUrl));
        }
      }

      if (videos.length >= targetCount) {
        break;
      }
    }

    if (preferReviewed && videos.length > 1) {
      videos.sort(_compareNewReleaseFeedVideos);
    }

    final trimmed = videos.length > targetCount
        ? videos.sublist(0, targetCount)
        : videos;

    return DmmFeedFetchResult(
      videos: trimmed,
      nextOffset: currentOffset,
      hasMore: hasMore,
    );
  }

  int _compareNewReleaseFeedVideos(Video a, Video b) {
    final aHasReview = (a.reviewCount ?? 0) > 0;
    final bHasReview = (b.reviewCount ?? 0) > 0;
    if (aHasReview != bHasReview) {
      return aHasReview ? -1 : 1;
    }
    return b.releaseDate.compareTo(a.releaseDate);
  }

  /// ホーム用: レビュー多い作品プールからランダム取得
  Future<DmmFeedFetchResult> fetchRandomReviewFeedVideos({
    required Set<String> excludeContentIds,
    bool smartphoneOnly = true,
    int targetCount = AppConstants.dmmHitsPerPage,
    Random? random,
  }) async {
    final rng = random ?? Random();
    final now = DateTime.now();
    final newThreshold =
        now.subtract(const Duration(days: AppConstants.newBadgeDays));
    final byId = <String, Video>{};
    final usedOffsets = <int>{};
    const pageSize = AppConstants.dmmHitsPerPage;
    const maxOffset = AppConstants.homeRandomOffsetMax;
    final maxPage = max(1, maxOffset ~/ pageSize);
    final maxAttempts = targetCount <= AppConstants.feedInitialCount ? 3 : 16;

    var attempts = 0;
    while (byId.length < targetCount && attempts < maxAttempts) {
      attempts++;
      for (var pageIndex = 0;
          pageIndex < AppConstants.homeRandomPagesPerFetch;
          pageIndex++) {
        if (byId.length >= targetCount) {
          break;
        }

        final page = rng.nextInt(maxPage) + 1;
        final offset = (page - 1) * pageSize + 1;
        if (usedOffsets.contains(offset)) {
          continue;
        }
        usedOffsets.add(offset);

        final items = await _fetchItemList(
          sort: DmmSort.review,
          offset: offset,
        );

        final candidates = <Video>[];
        for (final item in items) {
          final map = item as Map<String, dynamic>;
          if (!DmmSampleVideo.isFeedEligible(
            map,
            smartphoneOnly: smartphoneOnly,
          )) {
            continue;
          }
          final video = _parseItem(map, newThreshold);
          if (excludeContentIds.contains(video.contentId)) {
            continue;
          }
          if ((video.reviewCount ?? 0) <
              AppConstants.homeRandomMinReviewCount) {
            continue;
          }
          candidates.add(video);
        }

        if (candidates.isEmpty) {
          continue;
        }

        final playableUrls = await DmmSampleVideo.resolvePlayableUrlsUntil(
          candidates.map((video) => video.contentId),
          maxPlayable: targetCount - byId.length,
        );
        for (final video in candidates) {
          if (byId.length >= targetCount) {
            break;
          }
          final playableUrl =
              playableUrls[video.contentId.trim().toLowerCase()];
          if (playableUrl != null) {
            byId[video.contentId] = video.copyWith(mp4Url: playableUrl);
          }
        }
      }

      if (byId.length >= targetCount) {
        break;
      }
    }

    final videos = byId.values.toList()..shuffle(rng);
    final trimmed = videos.length > targetCount
        ? videos.sublist(0, targetCount)
        : videos;

    return DmmFeedFetchResult(
      videos: trimmed,
      nextOffset: 1,
      hasMore: true,
    );
  }

  /// [ItemList](https://affiliate.dmm.com/api/v3/itemlist.html)
  Future<List<Video>> fetchVideos({
    DmmSort sort = DmmSort.date,
    int offset = 1,
    String? keyword,
    List<String>? genreIds,
    List<String>? actressIds,
  }) async {
    final items = await _fetchItemList(
      sort: sort,
      offset: offset,
      keyword: keyword,
      genreIds: genreIds,
      actressIds: actressIds,
    );
    final now = DateTime.now();
    final newThreshold =
        now.subtract(const Duration(days: AppConstants.newBadgeDays));

    final parsed = items
        .where(
          (item) => DmmSampleVideo.isFeedEligible(
            item as Map<String, dynamic>,
            smartphoneOnly: true,
          ),
        )
        .map((item) => _parseItem(item as Map<String, dynamic>, newThreshold))
        .toList();

    final playableUrls = await DmmSampleVideo.resolvePlayableUrls(
      parsed.map((video) => video.contentId),
    );
    final videos = <Video>[];
    for (final video in parsed) {
      final playableUrl = playableUrls[video.contentId.trim().toLowerCase()];
      if (playableUrl != null) {
        videos.add(video.copyWith(mp4Url: playableUrl));
      }
    }
    return videos;
  }

  Future<List<dynamic>> _fetchItemList({
    DmmSort sort = DmmSort.date,
    required int offset,
    String? keyword,
    List<String>? genreIds,
    List<String>? actressIds,
    DateTime? gteDate,
    DateTime? lteDate,
  }) async {
    final sortValue = switch (sort) {
      DmmSort.date => 'date',
      DmmSort.rank => 'rank',
      DmmSort.review => 'review',
    };
    final params = <String, String>{
      'site': DmmTarget.site,
      'service': DmmTarget.service,
      'floor': DmmTarget.floor,
      'sort': sortValue,
      'hits': '${AppConstants.dmmHitsPerPage}',
      'offset': '$offset',
    };

    if (keyword != null && keyword.isNotEmpty) {
      params['keyword'] = keyword;
    }

    if (gteDate != null) {
      params['gte_date'] = _formatDmmDateTime(gteDate);
    }
    if (lteDate != null) {
      params['lte_date'] = _formatDmmDateTime(lteDate);
    }

    var articleIndex = 0;
    void addArticle(String article, String articleId) {
      params['article[$articleIndex]'] = article;
      params['article_id[$articleIndex]'] = articleId;
      articleIndex++;
    }

    if (genreIds != null) {
      for (final id in genreIds) {
        if (id.isNotEmpty) {
          addArticle('genre', id);
        }
      }
    }

    if (actressIds != null) {
      for (final id in actressIds) {
        if (id.isNotEmpty) {
          addArticle('actress', id);
        }
      }
    }

    final result = await _api.getResult(DmmApiEndpoints.itemList, params);
    return result['items'] as List<dynamic>? ?? [];
  }

  Video _parseItem(Map<String, dynamic> item, DateTime newThreshold) {
    final contentId = item['content_id'] as String? ?? '';
    final title = item['title'] as String? ?? '';
    final affiliateUrl = item['affiliateURL'] as String? ?? '';

    final imageUrl = item['imageURL'] as Map<String, dynamic>?;
    final thumbnailUrl =
        imageUrl?['large'] as String? ?? imageUrl?['small'] as String? ?? '';

    final dateStr = item['date'] as String? ?? '';
    final releaseDate =
        DateTime.tryParse(dateStr) ?? DateTime.fromMillisecondsSinceEpoch(0);
    final isNew = releaseDate.isAfter(newThreshold);

    final itemInfo = item['iteminfo'] as Map<String, dynamic>? ?? {};
    final actressList = itemInfo['actress'] as List<dynamic>? ?? [];
    final genreList = itemInfo['genre'] as List<dynamic>? ?? [];

    final actressNames = actressList
        .map((a) => (a as Map<String, dynamic>)['name'] as String? ?? '')
        .where((name) => name.isNotEmpty)
        .toList();

    final actressIds = actressList
        .map((a) => '${(a as Map<String, dynamic>)['id']}')
        .where((id) => id.isNotEmpty && id != 'null')
        .toList();

    final genres = genreList
        .map((g) => (g as Map<String, dynamic>)['name'] as String? ?? '')
        .where((name) => name.isNotEmpty)
        .toList();

    final genreIds = genreList
        .map((g) => '${(g as Map<String, dynamic>)['id']}')
        .where((id) => id.isNotEmpty && id != 'null')
        .toList();

    final review = item['review'] as Map<String, dynamic>?;
    double? reviewAverage;
    int? reviewCount;
    if (review != null) {
      reviewAverage = double.tryParse('${review['average']}');
      final count = review['count'];
      if (count is int) {
        reviewCount = count;
      } else {
        reviewCount = int.tryParse('$count');
      }
    }

    return Video(
      contentId: contentId,
      title: title,
      mp4Url: DmmSampleVideo.primaryUrl(contentId),
      thumbnailUrl: thumbnailUrl,
      affiliateUrl: affiliateUrl,
      releaseDate: releaseDate,
      isNew: isNew,
      actressNames: actressNames,
      genres: genres,
      actressIds: actressIds,
      genreIds: genreIds,
      description: _extractDescription(item),
      reviewAverage: reviewAverage,
      reviewCount: reviewCount,
    );
  }

  String _formatDmmDateTime(DateTime dateTime) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${dateTime.year}-${two(dateTime.month)}-${two(dateTime.day)}'
        'T${two(dateTime.hour)}:${two(dateTime.minute)}:${two(dateTime.second)}';
  }

  String? _extractDescription(Map<String, dynamic> item) {
    final itemInfo = item['iteminfo'] as Map<String, dynamic>?;
    if (itemInfo == null) {
      return null;
    }
    final keyword = itemInfo['keyword'] as String?;
    if (keyword != null && keyword.isNotEmpty) {
      return keyword;
    }
    return null;
  }
}
