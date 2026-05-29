import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/providers/ux_providers.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/services/analytics_service.dart';
import 'package:nukkitok/services/video_preload_service.dart';
import 'package:nukkitok/utils/haptic_utils.dart';
import 'package:nukkitok/utils/dmm_sample_video.dart';
import 'package:nukkitok/utils/fullscreen_utils.dart';
import 'package:nukkitok/utils/toast_utils.dart';
import 'package:nukkitok/utils/url_utils.dart';
import 'package:nukkitok/widgets/bookmark_animation_overlay.dart';
import 'package:nukkitok/widgets/fanza_review_badge.dart';
import 'package:nukkitok/widgets/seek_popup.dart';
import 'package:nukkitok/widgets/video_detail_overlay.dart';
import 'package:nukkitok/widgets/video_seek_bar.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

class VideoFeedItem extends ConsumerStatefulWidget {
  const VideoFeedItem({
    super.key,
    required this.video,
    required this.isActive,
    required this.onWatched,
    this.onCompleted,
    this.onUnavailable,
  });

  final Video video;
  final bool isActive;
  final VoidCallback onWatched;
  final VoidCallback? onCompleted;
  final VoidCallback? onUnavailable;

  @override
  ConsumerState<VideoFeedItem> createState() => _VideoFeedItemState();
}

class _VideoFeedItemState extends ConsumerState<VideoFeedItem> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _showDetail = false;
  bool _watchReported = false;
  bool _pausedByUser = false;
  bool _holdSpeedActive = false;
  bool _playbackFailed = false;
  Timer? _positionTimer;
  final GlobalKey<BookmarkAnimationOverlayState> _bookmarkAnimationKey =
      GlobalKey<BookmarkAnimationOverlayState>();

  bool _analyticsStartLogged = false;

  String get _feedTabLabel {
    final tab = ref.read(visibleFeedTabProvider);
    return switch (tab) {
      FeedTab.home => 'home',
      FeedTab.newRelease => 'new_release',
      FeedTab.popular => 'popular',
      null => 'unknown',
    };
  }

  void _logVideoSampleStartIfNeeded() {
    if (_analyticsStartLogged || !widget.isActive) {
      return;
    }
    _analyticsStartLogged = true;
    AnalyticsService.logVideoSampleStart(
      contentId: widget.video.contentId,
      feedTab: _feedTabLabel,
    );
  }

  int? _seekPopupSeconds;
  bool _seekForward = true;
  Timer? _seekPopupTimer;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _initController();
    }
  }

  bool get _shouldPlay => widget.isActive && !_pausedByUser;

  @override
  void didUpdateWidget(VideoFeedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.contentId != widget.video.contentId) {
      _disposeController();
      _watchReported = false;
      _analyticsStartLogged = false;
      _unavailableReported = false;
      _pausedByUser = false;
      _initController();
    } else if (oldWidget.isActive != widget.isActive) {
      if (!widget.isActive) {
        _checkWatchProgress(allowWhenInactive: true);
        if (_showDetail) {
          setState(() => _showDetail = false);
          _deferDetailOpenProvider(false);
        }
        _pausedByUser = false;
        _disposeController();
      } else if (_controller == null) {
        _initController();
      }
      _syncPlayback(defer: true);
    }
  }

  bool _unavailableReported = false;
  bool _suppressControllerUpdates = false;
  bool _pendingControllerRebuild = false;
  bool _lastKnownPlaying = false;

  Future<void> _initController() async {
    if (!mounted) {
      return;
    }
    setState(() {
      _playbackFailed = false;
      _initialized = false;
    });

    final preloaded = VideoPreloadService.instance.take(widget.video.contentId);
    if (preloaded != null) {
      try {
        final isMuted = ref.read(isMutedProvider);
        final speed = ref.read(playbackSpeedProvider);
        await preloaded.setVolume(isMuted ? 0 : 1);
        await preloaded.setPlaybackSpeed(speed);
        await preloaded.setLooping(false);
        await _seekToFeedStart(preloaded);

        _controller = preloaded;
        preloaded.addListener(_onControllerUpdate);
        _lastKnownPlaying = preloaded.value.isPlaying;
        setState(() => _initialized = true);
        _logVideoSampleStartIfNeeded();
        _syncPlayback();
        return;
      } catch (_) {
        await preloaded.dispose();
      }
    }

    final urls = widget.video.mp4Url.isNotEmpty
        ? [
            widget.video.mp4Url,
            ...DmmSampleVideo.candidateUrls(widget.video.contentId)
                .where((url) => url != widget.video.mp4Url),
          ]
        : DmmSampleVideo.candidateUrls(widget.video.contentId);
    if (urls.isEmpty) {
      setState(() => _playbackFailed = true);
      return;
    }

    for (final url in urls) {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      try {
        await controller.initialize();
        if (!mounted) {
          await controller.dispose();
          return;
        }

        final isMuted = ref.read(isMutedProvider);
        final speed = ref.read(playbackSpeedProvider);
        await controller.setVolume(isMuted ? 0 : 1);
        await controller.setPlaybackSpeed(speed);
        await controller.setLooping(false);
        await _seekToFeedStart(controller);

        _controller = controller;
        controller.addListener(_onControllerUpdate);
        _lastKnownPlaying = controller.value.isPlaying;
        setState(() => _initialized = true);
        _logVideoSampleStartIfNeeded();
        _syncPlayback();
        return;
      } catch (_) {
        await controller.dispose();
      }
    }

    if (mounted) {
      setState(() {
        _initialized = false;
        _playbackFailed = true;
      });
    }
  }

  Future<void> _seekToFeedStart(VideoPlayerController controller) async {
    if (!controller.value.isInitialized) {
      return;
    }

    final duration = controller.value.duration;
    const offset = AppConstants.feedStartOffset;
    if (duration <= offset) {
      return;
    }

    await controller.seekTo(offset);
  }

  void _reportUnavailable() {
    if (_unavailableReported || widget.onUnavailable == null) {
      return;
    }
    _unavailableReported = true;
    widget.onUnavailable!();
  }

  void _onControllerUpdate() {
    if (!mounted || _suppressControllerUpdates) {
      return;
    }
    _checkWatchProgress();

    final playing = _controller?.value.isPlaying ?? false;
    if (playing == _lastKnownPlaying) {
      return;
    }
    _lastKnownPlaying = playing;
    _scheduleControllerRebuild();
  }

  void _scheduleControllerRebuild() {
    if (_pendingControllerRebuild || !mounted) {
      return;
    }
    _pendingControllerRebuild = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingControllerRebuild = false;
      if (mounted && !_suppressControllerUpdates) {
        setState(() {});
      }
    });
  }

  void _deferDetailOpenProvider(bool open) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(feedDetailOpenProvider.notifier).state = open;
      }
    });
  }

  void _setDetailOpen(bool open) {
    if (_showDetail == open) {
      return;
    }
    setState(() => _showDetail = open);
    ref.read(feedDetailOpenProvider.notifier).state = open;
    if (open) {
      _controller?.pause();
      _positionTimer?.cancel();
    } else if (_shouldPlay && !_pausedByUser) {
      _syncPlayback();
    }
  }

  void _closeDetailFromProvider() {
    if (!_showDetail) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_showDetail) {
        return;
      }
      setState(() => _showDetail = false);
      if (_shouldPlay && !_pausedByUser) {
        _syncPlayback();
      }
    });
  }

  void _syncPlayback({bool defer = false}) {
    void apply() {
      final controller = _controller;
      if (controller == null || !_initialized || !mounted) {
        return;
      }

      if (_shouldPlay) {
        controller.play();
        _startWatchTracking();
      } else {
        controller.pause();
        _positionTimer?.cancel();
      }
    }

    if (defer) {
      WidgetsBinding.instance.addPostFrameCallback((_) => apply());
    } else {
      apply();
    }
  }

  Future<void> _togglePlayPause() async {
    if (_showDetail) {
      return;
    }

    final controller = _controller;
    if (controller == null || !_initialized) {
      return;
    }

    if (controller.value.isPlaying) {
      await controller.pause();
      _pausedByUser = true;
      _positionTimer?.cancel();
    } else {
      _pausedByUser = false;
      await controller.play();
      _startWatchTracking();
    }
    _syncControlsVisible();
    setState(() {});
  }

  void _syncControlsVisible() {
    if (!widget.isActive) {
      return;
    }
    ref.read(feedControlsVisibleProvider.notifier).state = _pausedByUser;
  }

  void _startWatchTracking() {
    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _checkWatchProgress();
    });
  }

  void _checkWatchProgress({bool allowWhenInactive = false}) {
    if (_watchReported) {
      return;
    }
    if (!allowWhenInactive &&
        (!widget.isActive || _pausedByUser || _showDetail)) {
      return;
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    final duration = controller.value.duration;

    if (duration.inMilliseconds <= 0) {
      return;
    }

    final progress = controller.value.position.inMilliseconds /
        duration.inMilliseconds;

    if (controller.value.isCompleted) {
      _watchReported = true;
      final secretViewing = ref.read(secretViewingProvider);
      if (!secretViewing) {
        widget.onWatched();
        AnalyticsService.logVideoSampleWatched(
          contentId: widget.video.contentId,
          feedTab: _feedTabLabel,
        );
      }
      widget.onCompleted?.call();
      return;
    }

    if (progress >= AppConstants.watchHistoryProgress) {
      _watchReported = true;
      final secretViewing = ref.read(secretViewingProvider);
      if (!secretViewing) {
        widget.onWatched();
        AnalyticsService.logVideoSampleWatched(
          contentId: widget.video.contentId,
          feedTab: _feedTabLabel,
        );
      }
    }
  }

  void _disposeController() {
    _positionTimer?.cancel();
    _seekPopupTimer?.cancel();
    _holdSpeedActive = false;
    final controller = _controller;
    _controller = null;
    _initialized = false;
    if (controller != null) {
      controller.removeListener(_onControllerUpdate);
      controller.dispose();
    }
  }

  @override
  void deactivate() {
    _suppressControllerUpdates = true;
    _positionTimer?.cancel();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _suppressControllerUpdates = false;
    _lastKnownPlaying = _controller?.value.isPlaying ?? false;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  void _showSeekPopup(int seconds, bool forward) {
    setState(() {
      _seekPopupSeconds = seconds;
      _seekForward = forward;
    });
    _seekPopupTimer?.cancel();
    _seekPopupTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() => _seekPopupSeconds = null);
      }
    });
  }

  Future<void> _seekRelative(int seconds) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    final current = controller.value.position;
    final duration = controller.value.duration;
    var target = current + Duration(seconds: seconds);
    if (target < Duration.zero) {
      target = Duration.zero;
    }
    if (target > duration) {
      target = duration;
    }
    await controller.seekTo(target);
    AppHaptics.medium();
    _showSeekPopup(seconds, seconds > 0);
  }

  void _onDoubleTapDown(TapDownDetails details, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final x = details.localPosition.dx;

    if (x < width * 0.33) {
      _seekRelative(-AppConstants.seekSeconds);
    } else if (x > width * 0.66) {
      _seekRelative(AppConstants.seekSeconds);
    } else {
      _toggleFavorite(triggeredByCenterDoubleTap: true);
    }
  }

  Future<void> _toggleMute() async {
    final controller = _controller;
    if (controller == null) {
      return;
    }

    final current = ref.read(isMutedProvider);
    final next = !current;
    ref.read(isMutedProvider.notifier).state = next;
    await HiveService.instance.setMuted(next);
    await controller.setVolume(next ? 0 : 1);
  }

  Future<void> _cycleSpeed() async {
    final controller = _controller;
    if (controller == null) {
      return;
    }

    const speeds = AppConstants.playbackSpeeds;
    final current = ref.read(playbackSpeedProvider);
    final index = speeds.indexOf(current);
    final next = speeds[(index + 1) % speeds.length];

    ref.read(playbackSpeedProvider.notifier).state = next;
    await HiveService.instance.setPlaybackSpeed(next);
    await controller.setPlaybackSpeed(next);
  }

  Future<void> _shareVideo() async {
    await AnalyticsService.logShare(contentId: widget.video.contentId);
    await Share.share(
      '${widget.video.title}\n${widget.video.affiliateUrl}',
    );
  }

  Future<void> _openPurchase() async {
    await AnalyticsService.logAffiliateClick(
      contentId: widget.video.contentId,
      source: 'purchase_button',
    );
    final ok = await openAffiliateUrl(widget.video.affiliateUrl);
    if (!ok) {
      showAppToast('リンクを開けませんでした');
    }
  }

  Future<void> _toggleFavorite({bool triggeredByCenterDoubleTap = false}) async {
    final wasFavorite =
        ref.read(favoritesProvider).contains(widget.video.contentId);
    await ref.read(favoritesProvider.notifier).toggle(widget.video);
    AppHaptics.light();
    AnalyticsService.logFavoriteToggle(
      contentId: widget.video.contentId,
      added: !wasFavorite,
    );
    if (!wasFavorite && triggeredByCenterDoubleTap) {
      _bookmarkAnimationKey.currentState?.play();
    }
    showAppToast(wasFavorite ? 'お気に入りから削除' : 'お気に入りに追加');
  }

  Future<void> _toggleWatchLater() async {
    final wasWatchLater =
        ref.read(watchLaterProvider).contains(widget.video.contentId);
    await ref.read(watchLaterProvider.notifier).toggle(widget.video);
    final enabled = ref.read(watchLaterProvider).contains(widget.video.contentId);
    AnalyticsService.logWatchLaterToggle(
      contentId: widget.video.contentId,
      added: !wasWatchLater,
    );
    showAppToast(enabled ? 'あとで見るに追加' : 'あとで見るから削除');
  }

  Future<void> _showNotInterestedMenu() async {
    final selection = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.surface,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.block, color: Colors.white),
                title: const Text(
                  'この作品を非表示',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () => Navigator.of(context).pop('video'),
              ),
              if (widget.video.actressIds.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.person_off, color: Colors.white),
                  title: Text(
                    widget.video.actressNames.isNotEmpty
                        ? '${widget.video.actressNames.first}を非表示'
                        : 'この女優を非表示',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () => Navigator.of(context).pop('actress'),
                ),
              if (widget.video.genreIds.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.label_off, color: Colors.white),
                  title: Text(
                    widget.video.genres.isNotEmpty
                        ? '${widget.video.genres.first}を非表示'
                        : 'このジャンルを非表示',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () => Navigator.of(context).pop('genre'),
                ),
            ],
          ),
        );
      },
    );

    if (selection == null) {
      return;
    }
    AnalyticsService.logNotInterested(
      scope: selection,
      contentId: widget.video.contentId,
    );
    if (selection == 'video') {
      await hideVideoFromFeed(widget.video, ref);
    } else if (selection == 'actress' && widget.video.actressIds.isNotEmpty) {
      await hideActressFromFeed(widget.video.actressIds.first, ref);
    } else if (selection == 'genre' && widget.video.genreIds.isNotEmpty) {
      await hideGenreFromFeed(widget.video.genreIds.first, ref);
    }
    widget.onUnavailable?.call();
  }

  Future<void> _handleLongPressStart() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _showDetail) {
      return;
    }
    _holdSpeedActive = true;
    await controller.setPlaybackSpeed(AppConstants.holdPlaybackSpeed);
  }

  Future<void> _handleLongPressEnd() async {
    if (!_holdSpeedActive) {
      return;
    }
    _holdSpeedActive = false;
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return;
    }
    await controller.setPlaybackSpeed(ref.read(playbackSpeedProvider));
  }

  Future<void> _toggleLandscapeMode() async {
    final isLandscape = ref.read(landscapeModeProvider);
    if (isLandscape) {
      await FullscreenUtils.exitToPortrait();
      if (!mounted) {
        return;
      }
      ref.read(landscapeModeProvider.notifier).state = false;
      ref.read(feedControlsVisibleProvider.notifier).state = false;
    } else {
      await FullscreenUtils.enterLandscape();
      if (!mounted) {
        return;
      }
      ref.read(landscapeModeProvider.notifier).state = true;
      ref.read(feedControlsVisibleProvider.notifier).state = _pausedByUser;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(feedDetailOpenProvider, (previous, next) {
      if (!next && _showDetail) {
        _closeDetailFromProvider();
      }
    });

    final isFavorite = ref.watch(favoritesProvider).contains(widget.video.contentId);
    final isMuted = ref.watch(isMutedProvider);
    final isWatchLater =
        ref.watch(watchLaterProvider).contains(widget.video.contentId);
    final speed = ref.watch(playbackSpeedProvider);
    final landscapeMode = ref.watch(landscapeModeProvider);
    final isLandscape =
        landscapeMode ||
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final showOverlay = !_showDetail && (!isLandscape || _pausedByUser);
    final showSeekBar = !_showDetail && _initialized && _controller != null;
    final seekBarInOverlay = showSeekBar && isLandscape;
    final seekBarHeight = showSeekBar && !isLandscape
        ? VideoSeekBar.touchHeight + 8
        : 0.0;
    final gestureBottom = isLandscape
        ? (_pausedByUser
            ? 100.0
            : (seekBarInOverlay ? VideoSeekBar.compactVisualHeight + 4 : 8.0))
        : (_pausedByUser ? 120.0 : 8.0);
    final sideTop = MediaQuery.paddingOf(context).top + (isLandscape ? 4.0 : 48.0);
    final reviewTop = MediaQuery.paddingOf(context).top +
        ((!landscapeMode || _pausedByUser) && !_showDetail ? 48.0 : 8.0);
    final sideBottom = isLandscape
        ? (_pausedByUser ? 56.0 : 8.0)
        : seekBarHeight + 8;

    ref.listen(isMutedProvider, (prev, next) async {
      final controller = _controller;
      if (controller != null && controller.value.isInitialized) {
        await controller.setVolume(next ? 0 : 1);
      }
    });

    ref.listen(playbackSpeedProvider, (prev, next) async {
      final controller = _controller;
      if (controller != null && controller.value.isInitialized) {
        await controller.setPlaybackSpeed(next);
      }
    });

    return ColoredBox(
      color: AppTheme.background,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_initialized && _controller != null)
                  RepaintBoundary(
                    child: FittedBox(
                      fit: isLandscape ? BoxFit.contain : BoxFit.cover,
                      child: SizedBox(
                        width: _controller!.value.size.width,
                        height: _controller!.value.size.height,
                        child: VideoPlayer(_controller!),
                      ),
                    ),
                  )
                else
                  Center(
                    child: widget.video.thumbnailUrl.isNotEmpty
                        ? Image.network(
                            widget.video.thumbnailUrl,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            filterQuality: FilterQuality.medium,
                            errorBuilder: (_, __, ___) =>
                                const CircularProgressIndicator(
                              color: AppTheme.primary,
                            ),
                          )
                        : const CircularProgressIndicator(
                            color: AppTheme.primary,
                          ),
                  ),
                if (_playbackFailed)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black54,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            '再生できませんでした',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _initController,
                            child: const Text('再試行'),
                          ),
                          TextButton(
                            onPressed: _reportUnavailable,
                            child: const Text('スキップ'),
                          ),
                        ],
                      ),
                    ),
                  ),

                Positioned(
                  left: 0,
                  top: 0,
                  right: isLandscape && showOverlay ? 0 : 68,
                  bottom: gestureBottom,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onDoubleTapDown: (details) =>
                            _onDoubleTapDown(details, constraints),
                        onTap: _togglePlayPause,
                        onLongPressStart: (_) => _handleLongPressStart(),
                        onLongPressEnd: (_) => _handleLongPressEnd(),
                        onLongPressCancel: _handleLongPressEnd,
                      );
                    },
                  ),
                ),

                Center(
                  child: IgnorePointer(
                    child: BookmarkAnimationOverlay(key: _bookmarkAnimationKey),
                  ),
                ),

                if (_seekPopupSeconds != null)
                  Center(
                    child: SeekPopup(
                      seconds: _seekPopupSeconds!,
                      isForward: _seekForward,
                    ),
                  ),

                if (_pausedByUser &&
                    _initialized &&
                    _controller != null &&
                    !_controller!.value.isPlaying)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Colors.black45,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 48,
                      ),
                    ),
                  ),

                if (showOverlay && isLandscape) ...[
            Positioned(
              left: 8,
              top: sideTop,
              bottom: sideBottom,
              child: SingleChildScrollView(
                child: _SideActionColumn(
                  compact: true,
                  isFavorite: isFavorite,
                  isMuted: isMuted,
                  speed: speed,
                  isNew: false,
                  isLandscapeMode: landscapeMode,
                  showLeftGroup: true,
                  onToggleFavorite: _toggleFavorite,
                  onShare: _shareVideo,
                  onPurchase: _openPurchase,
                  onToggleMute: _toggleMute,
                  onCycleSpeed: _cycleSpeed,
                  onToggleDetail: () => _setDetailOpen(true),
                  onFullscreen: _toggleLandscapeMode,
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: sideTop,
              bottom: sideBottom,
              child: SingleChildScrollView(
                child: _SideActionColumn(
                  compact: true,
                  isFavorite: isFavorite,
                  isMuted: isMuted,
                  speed: speed,
                  isNew: widget.video.isNew,
                  isLandscapeMode: landscapeMode,
                  showLeftGroup: false,
                  onToggleFavorite: _toggleFavorite,
                  onShare: _shareVideo,
                  onPurchase: _openPurchase,
                  onToggleMute: _toggleMute,
                  onCycleSpeed: _cycleSpeed,
                  onToggleDetail: () => _setDetailOpen(true),
                  onFullscreen: _toggleLandscapeMode,
                ),
              ),
            ),
          ] else if (showOverlay && !isLandscape)
            Positioned(
              right: 4,
              top: sideTop,
              bottom: sideBottom,
              width: 72,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _SideActionColumn(
                    compact: false,
                    isFavorite: isFavorite,
                    isMuted: isMuted,
                    speed: speed,
                    isNew: widget.video.isNew,
                    isLandscapeMode: landscapeMode,
                    showLeftGroup: false,
                    includeFullscreenAndDetail: false,
                    onToggleFavorite: _toggleFavorite,
                    onShare: _shareVideo,
                    onPurchase: _openPurchase,
                    onToggleMute: _toggleMute,
                    onCycleSpeed: _cycleSpeed,
                    onToggleDetail: () => _setDetailOpen(true),
                    onFullscreen: _toggleLandscapeMode,
                  ),
                  const SizedBox(height: 8),
                  _ActionButton(
                    icon: landscapeMode
                        ? Icons.fullscreen_exit
                        : Icons.fullscreen,
                    label: landscapeMode ? '縦画面' : '全画面',
                    onTap: _toggleLandscapeMode,
                  ),
                  const SizedBox(height: 8),
                  _ActionButton(
                    icon: Icons.info_outline,
                    onTap: () => _setDetailOpen(true),
                  ),
                ],
              ),
            ),

          if (showOverlay)
            Positioned(
              left: 12,
              top: reviewTop,
              child: FanzaReviewBadge(video: widget.video),
            ),

          if (showOverlay)
            Positioned(
              left: 12,
              right: isLandscape ? 120 : 72,
              bottom: isLandscape ? 20 : seekBarHeight + 8,
              child: _VideoInfoBar(
                video: widget.video,
                compact: isLandscape,
                onActressTap: () => applyActressFeedFilter(ref, widget.video),
                onGenreTap: (index) =>
                    applyGenreFeedFilter(ref, widget.video, index),
              ),
            ),

          if (_showDetail)
            Positioned.fill(
              child: VideoDetailOverlay(
                video: widget.video,
                onPurchase: _openPurchase,
                onActressTap: () => applyActressFeedFilter(ref, widget.video),
                onGenreTap: (index) =>
                    applyGenreFeedFilter(ref, widget.video, index),
                onNotInterested: _showNotInterestedMenu,
                onToggleWatchLater: _toggleWatchLater,
                isWatchLater: isWatchLater,
              ),
            ),

          if (showOverlay && !isLandscape)
            Positioned(
              left: 12,
              bottom: seekBarHeight + 8,
              child: const Text(
                AppConstants.fanzaDisclaimer,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 10,
                ),
              ),
            ),

          if (seekBarInOverlay)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ColoredBox(
                color: Colors.black54,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: ControllerSeekBar(
                    controller: _controller!,
                    compact: !_pausedByUser,
                    showTimeLabels: _pausedByUser,
                    onSeekComplete: AppHaptics.selection,
                  ),
                ),
              ),
            ),
              ],
            ),
          ),
          if (showSeekBar && !isLandscape)
            ColoredBox(
              color: Colors.black54,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: ControllerSeekBar(
                    controller: _controller!,
                    compact: false,
                    showTimeLabels: false,
                    onSeekComplete: AppHaptics.selection,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SideActionColumn extends StatelessWidget {
  const _SideActionColumn({
    required this.compact,
    required this.isFavorite,
    required this.isMuted,
    required this.speed,
    required this.isNew,
    required this.isLandscapeMode,
    required this.showLeftGroup,
    this.includeFullscreenAndDetail = true,
    required this.onToggleFavorite,
    required this.onShare,
    required this.onPurchase,
    required this.onToggleMute,
    required this.onCycleSpeed,
    required this.onToggleDetail,
    required this.onFullscreen,
  });

  final bool compact;
  final bool isFavorite;
  final bool isMuted;
  final double speed;
  final bool isNew;
  final bool isLandscapeMode;
  final bool showLeftGroup;
  final bool includeFullscreenAndDetail;
  final VoidCallback onToggleFavorite;
  final VoidCallback onShare;
  final VoidCallback onPurchase;
  final VoidCallback onToggleMute;
  final VoidCallback onCycleSpeed;
  final VoidCallback onToggleDetail;
  final VoidCallback onFullscreen;

  double get _gap => compact ? 8 : 16;

  @override
  Widget build(BuildContext context) {
    if (showLeftGroup) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ActionButton(
            compact: compact,
            icon: isFavorite ? Icons.bookmark : Icons.bookmark_border,
            color: isFavorite ? AppTheme.primary : Colors.white,
            onTap: onToggleFavorite,
          ),
          SizedBox(height: _gap),
          _ActionButton(
            compact: compact,
            icon: Icons.share_outlined,
            onTap: onShare,
          ),
          SizedBox(height: _gap),
          _ActionButton(
            compact: compact,
            icon: isMuted ? Icons.volume_off : Icons.volume_up,
            onTap: onToggleMute,
          ),
          SizedBox(height: _gap),
          _ActionButton(
            compact: compact,
            icon: Icons.speed,
            label: compact ? null : '${speed}x',
            onTap: onCycleSpeed,
          ),
        ],
      );
    }

    if (!compact) {
      return Column(
        children: [
          if (isNew)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'NEW',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          _ActionButton(
            icon: isFavorite ? Icons.bookmark : Icons.bookmark_border,
            color: isFavorite ? AppTheme.primary : Colors.white,
            onTap: onToggleFavorite,
          ),
          SizedBox(height: _gap),
          _ActionButton(
            icon: Icons.shopping_cart_outlined,
            label: '購入',
            onTap: onPurchase,
          ),
          SizedBox(height: _gap),
          _ActionButton(
            icon: Icons.share_outlined,
            onTap: onShare,
          ),
          SizedBox(height: _gap),
          _ActionButton(
            icon: isMuted ? Icons.volume_off : Icons.volume_up,
            onTap: onToggleMute,
          ),
          SizedBox(height: _gap),
          _ActionButton(
            icon: Icons.speed,
            label: '${speed}x',
            onTap: onCycleSpeed,
          ),
          if (includeFullscreenAndDetail) ...[
            SizedBox(height: _gap),
            _ActionButton(
              icon: isLandscapeMode ? Icons.fullscreen_exit : Icons.fullscreen,
              label: isLandscapeMode ? '縦画面' : '全画面',
              onTap: onFullscreen,
            ),
            SizedBox(height: _gap),
            _ActionButton(
              icon: Icons.info_outline,
              onTap: onToggleDetail,
            ),
          ],
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isNew)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'NEW',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        _ActionButton(
          compact: true,
          icon: Icons.shopping_cart_outlined,
          onTap: onPurchase,
        ),
        SizedBox(height: _gap),
        _ActionButton(
          compact: true,
          icon: isLandscapeMode ? Icons.fullscreen_exit : Icons.fullscreen,
          onTap: onFullscreen,
        ),
        SizedBox(height: _gap),
        _ActionButton(
          compact: true,
          icon: Icons.info_outline,
          onTap: onToggleDetail,
        ),
      ],
    );
  }
}

class _VideoInfoBar extends StatelessWidget {
  const _VideoInfoBar({
    required this.video,
    this.compact = false,
    this.onActressTap,
    this.onGenreTap,
  });

  final Video video;
  final bool compact;
  final VoidCallback? onActressTap;
  final ValueChanged<int>? onGenreTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (video.actressNames.isNotEmpty)
          GestureDetector(
            onTap: onActressTap,
            child: Text(
              video.actressNames.join(' / '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: onActressTap != null ? AppTheme.primary : Colors.white,
                fontSize: compact ? 12 : 14,
                fontWeight: FontWeight.w600,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
              ),
            ),
          ),
        SizedBox(height: compact ? 2 : 4),
        Text(
          video.title,
          maxLines: compact ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontSize: compact ? 11 : 13,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
          ),
        ),
        if (video.genres.isNotEmpty) ...[
          SizedBox(height: compact ? 4 : 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List<Widget>.generate(video.genres.length, (index) {
              return GestureDetector(
                onTap: onGenreTap != null ? () => onGenreTap!(index) : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '#${video.genres[index]}',
                    style: TextStyle(
                      color: onGenreTap != null ? AppTheme.primary : Colors.white70,
                      fontSize: compact ? 10 : 11,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.onTap,
    this.label,
    this.color = Colors.white,
    this.compact = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? label;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 20.0 : 28.0;
    final padding = compact ? 6.0 : 10.0;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(padding),
            decoration: const BoxDecoration(
              color: Colors.black38,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: iconSize),
          ),
          if (label != null) ...[
            const SizedBox(height: 4),
            Text(
              label!,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 10 : 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
