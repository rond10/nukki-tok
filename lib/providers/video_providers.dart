import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/providers/ux_providers.dart';
import 'package:nukkitok/repositories/dmm_repository.dart';

final hiveServiceProvider = Provider<HiveService>((ref) {
  return HiveService.instance;
});

final dmmRepositoryProvider = Provider<DmmRepository>((ref) {
  return DmmRepository();
});

final ageGateProvider = Provider<bool>((ref) {
  return HiveService.instance.isAgeGateAccepted &&
      HiveService.instance.isTermsAccepted;
});

enum FeedTab { home, newRelease, popular }

/// 現在再生してよいフィードタブ。お気に入り等では null で全停止。
final visibleFeedTabProvider = StateProvider<FeedTab?>((ref) => FeedTab.home);

/// 詳細オーバーレイ表示中（検索ボタン非表示など）
final feedDetailOpenProvider = StateProvider<bool>((ref) => false);

/// 横画面表示（フィード UI を維持したまま端末を回転）
final landscapeModeProvider = StateProvider<bool>((ref) => false);

/// 一時停止時にコントロール・タブを表示（横画面向け）
final feedControlsVisibleProvider = StateProvider<bool>((ref) => false);

class VideoFeedState {
  const VideoFeedState({
    this.videos = const [],
    this.isLoading = false,
    this.error,
    this.currentIndex = 0,
  });

  final List<Video> videos;
  final bool isLoading;
  final String? error;
  final int currentIndex;

  VideoFeedState copyWith({
    List<Video>? videos,
    bool? isLoading,
    String? error,
    int? currentIndex,
    bool clearError = false,
  }) {
    return VideoFeedState(
      videos: videos ?? this.videos,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      currentIndex: currentIndex ?? this.currentIndex,
    );
  }
}

class VideoFeedNotifier extends StateNotifier<VideoFeedState> {
  VideoFeedNotifier(
    this._dmmRepository,
    this._hiveService,
    this._tab,
    this._onWatchHistoryChanged,
    this._ref,
  ) : super(const VideoFeedState());

  final DmmRepository _dmmRepository;
  final HiveService _hiveService;
  final FeedTab _tab;
  final VoidCallback? _onWatchHistoryChanged;
  final Ref _ref;
  int _offset = 1;
  bool _hasMore = true;
  bool _isPrefetching = false;

  Future<void> loadInitial() async {
    _offset = 1;
    _hasMore = true;
    state = state.copyWith(
      isLoading: true,
      currentIndex: 0,
      clearError: true,
    );

    try {
      final fetched = await _fetchPage(
        targetCount: AppConstants.feedInitialCount,
      );
      if (_tab == FeedTab.home && fetched.isNotEmpty) {
        await _hiveService.markHomeShown(fetched.first.contentId);
      }
      state = state.copyWith(
        videos: fetched,
        isLoading: false,
      );
      if (fetched.length < AppConstants.dmmHitsPerPage) {
        unawaited(_prefetchRemainder());
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> _prefetchRemainder() async {
    if (_isPrefetching) {
      return;
    }
    if (state.videos.length >= AppConstants.dmmHitsPerPage) {
      return;
    }

    _isPrefetching = true;
    try {
      final need = AppConstants.dmmHitsPerPage - state.videos.length;
      final more = await _fetchPage(targetCount: need);
      if (more.isEmpty) {
        return;
      }

      final existingIds = state.videos.map((video) => video.contentId).toSet();
      final added = more
          .where((video) => !existingIds.contains(video.contentId))
          .toList();
      if (added.isNotEmpty) {
        state = state.copyWith(videos: [...state.videos, ...added]);
      }
    } catch (_) {
      // バックグラウンド取得の失敗は初回表示を妨げない
    } finally {
      _isPrefetching = false;
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || !_hasMore) {
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final fetched = await _fetchPage();
      state = state.copyWith(
        videos: [...state.videos, ...fetched],
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<List<Video>> _fetchPage({
    int targetCount = AppConstants.dmmHitsPerPage,
  }) async {
    switch (_tab) {
      case FeedTab.home:
        return _fetchHomeRandomPage(targetCount: targetCount);
      case FeedTab.newRelease:
        return _fetchNewReleasePage(targetCount: targetCount);
      case FeedTab.popular:
        return _fetchPopularPage(targetCount: targetCount);
    }
  }

  Future<List<Video>> _fetchHomeRandomPage({
    int targetCount = AppConstants.dmmHitsPerPage,
  }) async {
    var videos = await _fetchHomeRandomBatch(
      alsoExcludeCurrentFeed: true,
      targetCount: targetCount,
    );
    if (videos.isEmpty) {
      await _hiveService.trimHomeRecentShown();
      videos = await _fetchHomeRandomBatch(
        alsoExcludeCurrentFeed: true,
        targetCount: targetCount,
      );
    }
    if (videos.isEmpty) {
      videos = await _fetchHomeRandomBatch(
        alsoExcludeCurrentFeed: false,
        excludeHomeRecent: false,
        targetCount: targetCount,
      );
    }
    _hasMore = true;
    return _applyFeedFilters(videos);
  }

  Future<List<Video>> _fetchHomeRandomBatch({
    required bool alsoExcludeCurrentFeed,
    bool excludeHomeRecent = true,
    int targetCount = AppConstants.dmmHitsPerPage,
  }) async {
    final exclude = _homeExcludeIds(
      alsoExcludeCurrentFeed: alsoExcludeCurrentFeed,
      excludeHomeRecent: excludeHomeRecent,
    );
    final result = await _dmmRepository.fetchRandomReviewFeedVideos(
      excludeContentIds: exclude,
      smartphoneOnly: _hiveService.smartphoneSamplesOnly,
      targetCount: targetCount,
    );
    return result.videos;
  }

  Set<String> _homeExcludeIds({
    required bool alsoExcludeCurrentFeed,
    bool excludeHomeRecent = true,
  }) {
    final exclude = <String>{};
    if (_hiveService.excludeWatchedFromFeed) {
      exclude.addAll(_hiveService.watchedIds);
    }
    if (excludeHomeRecent) {
      exclude.addAll(_hiveService.homeRecentContentIds);
    }
    if (alsoExcludeCurrentFeed) {
      exclude.addAll(state.videos.map((video) => video.contentId));
    }
    return exclude;
  }

  Future<List<Video>> _fetchNewReleasePage({
    int targetCount = AppConstants.dmmHitsPerPage,
  }) async {
    final genreIds = _hiveService.selectedGenres;
    final result = await _dmmRepository.fetchFeedVideos(
      offset: _offset,
      sort: DmmSort.date,
      genreIds: genreIds.isEmpty ? null : genreIds,
      smartphoneOnly: _hiveService.smartphoneSamplesOnly,
      preferReviewed: true,
      releaseWindowDays: AppConstants.newReleaseFeedWindowDays,
      targetCount: targetCount,
    );
    _offset = result.nextOffset;
    _hasMore = result.hasMore;
    return _applyFeedFilters(_personalize(_filterWatched(result.videos)));
  }

  Future<List<Video>> _fetchPopularPage({
    int targetCount = AppConstants.dmmHitsPerPage,
  }) async {
    final quickFilter = _ref.read(quickFeedFilterProvider);
    final genreIds = quickFilter.isActive && quickFilter.genreId != null
        ? [quickFilter.genreId!]
        : (_hiveService.selectedGenres.isEmpty
            ? null
            : _hiveService.selectedGenres);
    final actressIds = quickFilter.isActive && quickFilter.actressId != null
        ? [quickFilter.actressId!]
        : null;

    if (quickFilter.isActive &&
        (actressIds != null || genreIds != null)) {
      final videos = await _dmmRepository.fetchVideos(
        sort: DmmSort.rank,
        offset: _offset,
        genreIds: actressIds == null ? genreIds : null,
        actressIds: actressIds,
      );
      _offset += AppConstants.dmmHitsPerPage;
      _hasMore = videos.length >= AppConstants.feedInitialCount;
      return _applyFeedFilters(videos);
    }

    final result = await _dmmRepository.fetchFeedVideos(
      offset: _offset,
      sort: DmmSort.rank,
      genreIds: genreIds == null || genreIds.isEmpty ? null : genreIds,
      smartphoneOnly: _hiveService.smartphoneSamplesOnly,
      targetCount: targetCount,
    );
    _offset = result.nextOffset;
    _hasMore = result.hasMore;
    return _applyFeedFilters(_filterWatched(result.videos));
  }

  List<Video> _applyFeedFilters(List<Video> videos) {
    _ref.watch(hiddenContentVersionProvider);
    final filtered =
        videos.where((v) => !_hiveService.isHiddenVideo(v)).toList();
    return _filterWatched(filtered);
  }

  List<Video> _filterWatched(List<Video> videos) {
    if (!_hiveService.excludeWatchedFromFeed) {
      return videos;
    }
    final watched = _hiveService.watchedIds;
    return videos.where((v) => !watched.contains(v.contentId)).toList();
  }

  List<Video> _personalize(List<Video> videos) {
    if (_tab != FeedTab.newRelease || videos.length <= 1) {
      return videos;
    }

    final genreCounts = <String, int>{};
    for (final video in _hiveService.historyVideos.take(30)) {
      for (final genre in video.genres) {
        genreCounts[genre] = (genreCounts[genre] ?? 0) + 1;
      }
    }

    if (genreCounts.isEmpty) {
      return videos;
    }

    int score(Video video) {
      return video.genres.fold<int>(
        0,
        (sum, genre) => sum + (genreCounts[genre] ?? 0),
      );
    }

    final sorted = [...videos]..sort((a, b) => score(b).compareTo(score(a)));
    return sorted;
  }

  void setCurrentIndex(int index) {
    state = state.copyWith(currentIndex: index);
    if (_tab == FeedTab.home &&
        index >= 0 &&
        index < state.videos.length) {
      _hiveService.markHomeShown(state.videos[index].contentId);
    }
    if (index >= state.videos.length - 3) {
      loadMore();
    }
  }

  Future<void> markWatched(Video video) async {
    await _hiveService.markWatched(video);
    _onWatchHistoryChanged?.call();
  }

  void removeUnavailable(Video video) {
    final remaining = state.videos
        .where((v) => v.contentId != video.contentId)
        .toList();
    if (remaining.length == state.videos.length) {
      return;
    }
    final newIndex = state.currentIndex.clamp(
      0,
      remaining.isEmpty ? 0 : remaining.length - 1,
    );
    state = state.copyWith(
      videos: remaining,
      currentIndex: newIndex,
    );
  }
}

final videoFeedProvider = StateNotifierProvider.family<
    VideoFeedNotifier, VideoFeedState, FeedTab>((ref, tab) {
  return VideoFeedNotifier(
    ref.watch(dmmRepositoryProvider),
    ref.watch(hiveServiceProvider),
    tab,
    () => ref.invalidate(watchHistoryListProvider),
    ref,
  );
});

/// 視聴履歴（markWatched 時に invalidate）
final watchHistoryListProvider = Provider<List<Video>>((ref) {
  return HiveService.instance.historyVideos;
});

final isMutedProvider = StateProvider<bool>((ref) {
  return HiveService.instance.isMuted;
});

final playbackSpeedProvider = StateProvider<double>((ref) {
  return HiveService.instance.playbackSpeed;
});

final excludeWatchedProvider = StateProvider<bool>((ref) {
  return HiveService.instance.excludeWatchedFromFeed;
});

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, Set<String>>((ref) {
  return FavoritesNotifier(ref.watch(hiveServiceProvider));
});

class FavoritesNotifier extends StateNotifier<Set<String>> {
  FavoritesNotifier(this._hiveService)
      : super(_hiveService.favoriteIds.toSet());

  final HiveService _hiveService;

  Future<void> toggle(Video video) async {
    await _hiveService.toggleFavorite(video);
    final next = Set<String>.from(state);
    if (next.contains(video.contentId)) {
      next.remove(video.contentId);
    } else {
      next.add(video.contentId);
    }
    state = next;
  }

  bool isFavorite(String contentId) => state.contains(contentId);
}

class SearchState {
  const SearchState({
    this.results = const [],
    this.isLoading = false,
    this.error,
    this.query = '',
  });

  final List<Video> results;
  final bool isLoading;
  final String? error;
  final String query;

  SearchState copyWith({
    List<Video>? results,
    bool? isLoading,
    String? error,
    String? query,
    bool clearError = false,
  }) {
    return SearchState(
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      query: query ?? this.query,
    );
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  SearchNotifier(this._repository, this._hiveService)
      : super(const SearchState());

  final DmmRepository _repository;
  final HiveService _hiveService;

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      state = const SearchState();
      return;
    }

    state = state.copyWith(isLoading: true, query: trimmed, clearError: true);

    try {
      final actressIds = await _repository.searchActressIds(trimmed);
      final results = await _repository.fetchVideos(
        keyword: actressIds.isEmpty ? trimmed : null,
        actressIds: actressIds.isNotEmpty ? [actressIds.first] : null,
      );
      final filtered = _hiveService.excludeWatchedFromFeed
          ? results
              .where((v) => !_hiveService.watchedIds.contains(v.contentId))
              .toList()
          : results;
      state = state.copyWith(results: filtered, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clear() {
    state = const SearchState();
  }
}

final searchProvider =
    StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  return SearchNotifier(
    ref.watch(dmmRepositoryProvider),
    ref.watch(hiveServiceProvider),
  );
});

void reloadAllFeeds(WidgetRef ref) {
  ref.read(videoFeedProvider(FeedTab.home).notifier).loadInitial();
  ref.read(videoFeedProvider(FeedTab.newRelease).notifier).loadInitial();
  ref.read(videoFeedProvider(FeedTab.popular).notifier).loadInitial();
}
