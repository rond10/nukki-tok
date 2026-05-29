import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/providers/genre_filter_providers.dart';
import 'package:nukkitok/providers/ux_providers.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/screens/search_screen.dart';
import 'package:nukkitok/widgets/feed_genre_filter_bar.dart';
import 'package:nukkitok/widgets/feed_gesture_hint_overlay.dart';
import 'package:nukkitok/widgets/feed_skeleton_loader.dart';
import 'package:nukkitok/widgets/video_feed_item.dart';
import 'package:nukkitok/services/video_preload_service.dart';
import 'package:nukkitok/services/analytics_service.dart';

class MainSwipeScreen extends ConsumerStatefulWidget {
  const MainSwipeScreen({super.key, required this.tab});

  final FeedTab tab;

  @override
  ConsumerState<MainSwipeScreen> createState() => _MainSwipeScreenState();
}

class _MainSwipeScreenState extends ConsumerState<MainSwipeScreen> {
  late PageController _pageController;
  int _lastVideoCount = 0;
  int _lastPreloadVideoCount = -1;
  int _lastPreloadIndex = -1;
  bool _showGestureHint = false;
  bool _gestureHintScheduled = false;

  void _maybeScheduleGestureHint({required bool hasVideos}) {
    if (_gestureHintScheduled ||
        _showGestureHint ||
        widget.tab != FeedTab.home ||
        !hasVideos ||
        FeedGestureHintSession.shownThisLaunch) {
      return;
    }
    _gestureHintScheduled = true;
    FeedGestureHintSession.shownThisLaunch = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _showGestureHint = true);
      }
    });
  }

  void _dismissGestureHint() {
    if (mounted) {
      setState(() => _showGestureHint = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final feedState = ref.read(videoFeedProvider(widget.tab));
      if (feedState.videos.isEmpty) {
        ref.read(videoFeedProvider(widget.tab).notifier).loadInitial();
        return;
      }
      if (!mounted || !_pageController.hasClients) {
        return;
      }
      final index =
          feedState.currentIndex.clamp(0, feedState.videos.length - 1);
      _pageController.jumpToPage(index);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _syncVideoPreload(VideoFeedState feedState) {
    final videos = feedState.videos;
    if (videos.isEmpty) {
      VideoPreloadService.instance.releaseExcept(const <String>{});
      return;
    }

    final currentIndex = feedState.currentIndex.clamp(0, videos.length - 1);
    final keepIds = <String>{videos[currentIndex].contentId};
    final nextIndex = currentIndex + 1;
    if (nextIndex < videos.length) {
      final nextVideo = videos[nextIndex];
      keepIds.add(nextVideo.contentId);
      VideoPreloadService.instance.preload(nextVideo);
    }
    VideoPreloadService.instance.releaseExcept(keepIds);
  }

  Future<void> _advanceToNextVideo() async {
    if (!mounted || !_pageController.hasClients) {
      return;
    }

    final notifier = ref.read(videoFeedProvider(widget.tab).notifier);
    var feedState = ref.read(videoFeedProvider(widget.tab));
    final currentIndex = feedState.currentIndex;

    if (currentIndex < feedState.videos.length - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    final previousLength = feedState.videos.length;
    await notifier.loadMore();
    if (!mounted || !_pageController.hasClients) {
      return;
    }

    feedState = ref.read(videoFeedProvider(widget.tab));
    if (feedState.videos.length > previousLength &&
        currentIndex < feedState.videos.length - 1) {
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _overlayChrome({
    required BuildContext context,
    required bool detailOpen,
    required bool showGenreBar,
    required bool showSearchButton,
    required bool showRefreshButton,
    required WidgetRef ref,
    required Widget child,
  }) {
    return Stack(
      children: [
        child,
        if (showGenreBar)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: FeedGenreFilterBar(
              reserveSearchSpace: false,
            ),
          ),
        if (showRefreshButton || showSearchButton)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4,
            right: 8,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showRefreshButton)
                  IconButton(
                    onPressed: _refreshFeed,
                    tooltip: '更新',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.refresh),
                  ),
                if (showSearchButton)
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SearchScreen(),
                        ),
                      );
                    },
                    tooltip: '検索',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.search),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String get _feedTabLabel => switch (widget.tab) {
        FeedTab.home => 'home',
        FeedTab.newRelease => 'new_release',
        FeedTab.popular => 'popular',
      };

  Future<void> _refreshFeed() async {
    await AnalyticsService.logFeedRefresh(feedTab: _feedTabLabel);
    await ref.read(videoFeedProvider(widget.tab).notifier).loadInitial();
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(videoFeedProvider(widget.tab));
    final detailOpen = ref.watch(feedDetailOpenProvider);
    final landscapeMode = ref.watch(landscapeModeProvider);
    final controlsVisible = ref.watch(feedControlsVisibleProvider);
    final selectedGenres = ref.watch(selectedGenresProvider);
    final quickFilter = ref.watch(quickFeedFilterProvider);
    final showChrome = !detailOpen && (!landscapeMode || controlsVisible);
    final showGenreBar = widget.tab != FeedTab.home && showChrome;
    final showQuickFilter =
        widget.tab == FeedTab.popular && showChrome && quickFilter.isActive;
    final showSearchButton = widget.tab == FeedTab.home && showChrome;
    final showRefreshButton = showChrome;

    if (feedState.isLoading && feedState.videos.isEmpty) {
      return _overlayChrome(
        context: context,
        detailOpen: detailOpen,
        showGenreBar: showGenreBar,
        showSearchButton: showSearchButton,
        showRefreshButton: showRefreshButton,
        ref: ref,
        child: const FeedSkeletonLoader(),
      );
    }

    if (feedState.error != null && feedState.videos.isEmpty) {
      return _overlayChrome(
        context: context,
        detailOpen: detailOpen,
        showGenreBar: showGenreBar,
        showSearchButton: showSearchButton,
        showRefreshButton: showRefreshButton,
        ref: ref,
        child: _MessageView(
          icon: Icons.error_outline,
          message: feedState.error!,
          actionLabel: '再読み込み',
          onAction: () =>
              ref.read(videoFeedProvider(widget.tab).notifier).loadInitial(),
        ),
      );
    }

    if (feedState.videos.isEmpty) {
      final hasGenreFilter = selectedGenres.isNotEmpty;
      return _overlayChrome(
        context: context,
        detailOpen: detailOpen,
        showGenreBar: showGenreBar,
        showSearchButton: showSearchButton,
        showRefreshButton: showRefreshButton,
        ref: ref,
        child: _MessageView(
          icon: Icons.video_library_outlined,
          message: hasGenreFilter
              ? '選択したジャンルに該当する動画がありません'
              : '視聴可能な動画がありません',
          actionLabel: hasGenreFilter ? 'ジャンルをクリア' : '再読み込み',
          onAction: hasGenreFilter
              ? () => ref.read(selectedGenresProvider.notifier).clear(ref)
              : () => ref
                  .read(videoFeedProvider(widget.tab).notifier)
                  .loadInitial(),
          secondaryActionLabel: hasGenreFilter ? '再読み込み' : null,
          onSecondaryAction: hasGenreFilter
              ? () => ref
                  .read(videoFeedProvider(widget.tab).notifier)
                  .loadInitial()
              : null,
        ),
      );
    }

    if (feedState.videos.length != _lastVideoCount) {
      _lastVideoCount = feedState.videos.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_pageController.hasClients) {
          return;
        }
        final index =
            feedState.currentIndex.clamp(0, feedState.videos.length - 1);
        _pageController.jumpToPage(index);
      });
    }

    if (feedState.videos.length != _lastPreloadVideoCount ||
        feedState.currentIndex != _lastPreloadIndex) {
      _lastPreloadVideoCount = feedState.videos.length;
      _lastPreloadIndex = feedState.currentIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        _syncVideoPreload(ref.read(videoFeedProvider(widget.tab)));
      });
    }

    _maybeScheduleGestureHint(hasVideos: feedState.videos.isNotEmpty);

    return Stack(
      children: [
        PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          itemCount: feedState.videos.length,
          onPageChanged: (index) {
            ref
                .read(videoFeedProvider(widget.tab).notifier)
                .setCurrentIndex(index);
            ref.read(feedControlsVisibleProvider.notifier).state = false;
          },
          itemBuilder: (context, index) {
            final video = feedState.videos[index];
            return VideoFeedItem(
              key: ValueKey('${widget.tab.name}_${video.contentId}'),
              video: video,
              isActive: index == feedState.currentIndex,
              onWatched: () {
                if (ref.read(secretViewingProvider)) {
                  return;
                }
                ref
                    .read(videoFeedProvider(widget.tab).notifier)
                    .markWatched(video);
              },
              onCompleted: _advanceToNextVideo,
              onUnavailable: () {
                ref
                    .read(videoFeedProvider(widget.tab).notifier)
                    .removeUnavailable(video);
              },
            );
          },
        ),
        if (detailOpen)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Material(
              color: Colors.black87,
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          ref.read(feedDetailOpenProvider.notifier).state =
                              false;
                        },
                        tooltip: '閉じる',
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                      const Expanded(
                        child: Text(
                          '作品詳細',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (showGenreBar)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: FeedGenreFilterBar(
              reserveSearchSpace: false,
            ),
          ),
        if (showSearchButton || showRefreshButton)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4,
            right: 8,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showRefreshButton)
                  IconButton(
                    onPressed: _refreshFeed,
                    tooltip: '更新',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.refresh),
                  ),
                if (showSearchButton)
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SearchScreen(),
                        ),
                      );
                    },
                    tooltip: '検索',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.search),
                  ),
              ],
            ),
          ),
        if (showQuickFilter)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4,
            left: 8,
            right: 56,
            child: Material(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '「${quickFilter.label}」で絞り込み中',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => clearQuickFeedFilter(ref),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (feedState.isLoading && feedState.videos.isNotEmpty)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(
              color: AppTheme.primary,
              backgroundColor: Colors.transparent,
              minHeight: 2,
            ),
          ),
        if (_showGestureHint && showChrome && !detailOpen)
          Positioned.fill(
            child: FeedGestureHintOverlay(
              onDismissed: () => _dismissGestureHint(),
            ),
          ),
      ],
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppTheme.primary, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              child: Text(actionLabel),
            ),
            if (secondaryActionLabel != null && onSecondaryAction != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: onSecondaryAction,
                child: Text(secondaryActionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
