import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/providers/video_providers.dart';

/// シークレット視聴（履歴に残さない）— セッションのみ
final secretViewingProvider = StateProvider<bool>((ref) => false);

final startWithSoundProvider = StateProvider<bool>(
  (ref) => HiveService.instance.startWithSound,
);

final appLockEnabledProvider = StateProvider<bool>(
  (ref) => HiveService.instance.appLockEnabled,
);

/// ホームシェルのタブ index（0=ホーム…）
final homeShellTabProvider = StateProvider<int>((ref) => 0);

class QuickFeedFilter {
  const QuickFeedFilter({
    this.actressId,
    this.actressName,
    this.genreId,
    this.genreName,
  });

  final String? actressId;
  final String? actressName;
  final String? genreId;
  final String? genreName;

  bool get isActive =>
      (actressId != null && actressId!.isNotEmpty) ||
      (genreId != null && genreId!.isNotEmpty);

  String get label {
    if (actressName != null && actressName!.isNotEmpty) {
      return actressName!;
    }
    if (genreName != null && genreName!.isNotEmpty) {
      return genreName!;
    }
    return '';
  }

  QuickFeedFilter clear() => const QuickFeedFilter();
}

final quickFeedFilterProvider =
    StateProvider<QuickFeedFilter>((ref) => const QuickFeedFilter());

final watchLaterProvider =
    StateNotifierProvider<WatchLaterNotifier, Set<String>>((ref) {
  return WatchLaterNotifier(ref.watch(hiveServiceProvider));
});

class WatchLaterNotifier extends StateNotifier<Set<String>> {
  WatchLaterNotifier(this._hiveService)
      : super(_hiveService.watchLaterVideos.map((v) => v.contentId).toSet());

  final HiveService _hiveService;

  Future<void> toggle(Video video) async {
    await _hiveService.toggleWatchLater(video);
    final next = Set<String>.from(state);
    if (next.contains(video.contentId)) {
      next.remove(video.contentId);
    } else {
      next.add(video.contentId);
    }
    state = next;
  }

  bool contains(String contentId) => state.contains(contentId);
}

final hiddenContentVersionProvider = StateProvider<int>((ref) => 0);

void bumpHiddenContent(WidgetRef ref) {
  ref.read(hiddenContentVersionProvider.notifier).state++;
  reloadAllFeeds(ref);
}

Future<void> hideVideoFromFeed(Video video, WidgetRef ref) async {
  await HiveService.instance.hideContent(video);
  bumpHiddenContent(ref);
}

Future<void> hideActressFromFeed(String actressId, WidgetRef ref) async {
  await HiveService.instance.hideActress(actressId);
  bumpHiddenContent(ref);
}

Future<void> hideGenreFromFeed(String genreId, WidgetRef ref) async {
  await HiveService.instance.hideGenre(genreId);
  bumpHiddenContent(ref);
}

void applyActressFeedFilter(WidgetRef ref, Video video) {
  if (video.actressIds.isEmpty) {
    return;
  }
  ref.read(quickFeedFilterProvider.notifier).state = QuickFeedFilter(
    actressId: video.actressIds.first,
    actressName:
        video.actressNames.isNotEmpty ? video.actressNames.first : null,
  );
  ref.read(homeShellTabProvider.notifier).state = 2;
  ref.read(visibleFeedTabProvider.notifier).state = FeedTab.popular;
  ref.read(videoFeedProvider(FeedTab.popular).notifier).loadInitial();
}

void applyGenreFeedFilter(WidgetRef ref, Video video, int genreIndex) {
  if (genreIndex >= video.genreIds.length) {
    return;
  }
  ref.read(quickFeedFilterProvider.notifier).state = QuickFeedFilter(
    genreId: video.genreIds[genreIndex],
    genreName: video.genres[genreIndex],
  );
  ref.read(homeShellTabProvider.notifier).state = 2;
  ref.read(visibleFeedTabProvider.notifier).state = FeedTab.popular;
  ref.read(videoFeedProvider(FeedTab.popular).notifier).loadInitial();
}

void clearQuickFeedFilter(WidgetRef ref) {
  ref.read(quickFeedFilterProvider.notifier).state = const QuickFeedFilter();
  ref.read(videoFeedProvider(FeedTab.popular).notifier).loadInitial();
}
