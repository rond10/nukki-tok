import 'package:flutter/material.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:video_player/video_player.dart';

/// シークバー本体（48dp タッチ領域、ドラッグ中は外部 position 更新を無視）
class VideoSeekBar extends StatefulWidget {
  const VideoSeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.onDragStart,
    this.onSeekComplete,
    this.compact = false,
    this.showTimeLabels = true,
  });

  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  final VoidCallback? onDragStart;
  final VoidCallback? onSeekComplete;
  final bool compact;
  final bool showTimeLabels;

  static const compactVisualHeight = 16.0;
  static const touchHeight = 48.0;

  @override
  State<VideoSeekBar> createState() => _VideoSeekBarState();
}

class _VideoSeekBarState extends State<VideoSeekBar> {
  double? _dragValueMs;

  bool get _isDragging => _dragValueMs != null;

  @override
  void didUpdateWidget(VideoSeekBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isDragging) {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = widget.duration.inMilliseconds;
    if (maxMs <= 0) {
      return const SizedBox.shrink();
    }

    final currentMs = (_dragValueMs ?? widget.position.inMilliseconds.toDouble())
        .clamp(0, maxMs.toDouble())
        .toDouble();

    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 2,
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: widget.compact ? 4 : 6,
        ),
        overlayShape: RoundSliderOverlayShape(
          overlayRadius: widget.compact ? 12 : 16,
        ),
      ),
      child: Slider(
        value: currentMs,
        max: maxMs.toDouble(),
        activeColor: AppTheme.primary,
        inactiveColor: Colors.white38,
        onChangeStart: (_) {
          widget.onDragStart?.call();
          setState(() {
            _dragValueMs = widget.position.inMilliseconds.toDouble();
          });
        },
        onChanged: (value) {
          setState(() => _dragValueMs = value);
        },
        onChangeEnd: (value) {
          widget.onSeek(Duration(milliseconds: value.round()));
          widget.onSeekComplete?.call();
          setState(() => _dragValueMs = null);
        },
      ),
    );

    final track = widget.compact
        ? SizedBox(
            height: VideoSeekBar.compactVisualHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: slider,
            ),
          )
        : SizedBox(
            height: VideoSeekBar.touchHeight,
            child: slider,
          );

    if (widget.compact || !widget.showTimeLabels) {
      return track;
    }

    return Row(
      children: [
        Text(
          _formatDuration(Duration(milliseconds: currentMs.round())),
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        Expanded(child: track),
        Text(
          _formatDuration(widget.duration),
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

/// コントローラ接続・更新間引き・ドラッグ中一時停止付きシークバー
class ControllerSeekBar extends StatefulWidget {
  const ControllerSeekBar({
    super.key,
    required this.controller,
    required this.compact,
    required this.showTimeLabels,
    this.onSeekComplete,
  });

  final VideoPlayerController controller;
  final bool compact;
  final bool showTimeLabels;
  final VoidCallback? onSeekComplete;

  @override
  State<ControllerSeekBar> createState() => _ControllerSeekBarState();
}

class _ControllerSeekBarState extends State<ControllerSeekBar> {
  static const _updateInterval = Duration(milliseconds: 250);

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _dragging = false;
  bool _resumeAfterSeek = false;
  DateTime? _lastUiUpdate;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _syncFromController(force: true);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (_dragging) {
      return;
    }
    _syncFromController();
  }

  void _syncFromController({bool force = false}) {
    final value = widget.controller.value;
    if (!value.isInitialized) {
      return;
    }

    final now = DateTime.now();
    if (!force &&
        value.isPlaying &&
        _lastUiUpdate != null &&
        now.difference(_lastUiUpdate!) < _updateInterval) {
      return;
    }

    final duration = value.duration.inMilliseconds > 0
        ? value.duration
        : (value.position + const Duration(seconds: 1));

    if (!force &&
        _position == value.position &&
        _duration == duration) {
      return;
    }

    _lastUiUpdate = now;
    setState(() {
      _position = value.position;
      _duration = duration;
    });
  }

  Future<void> _onDragStart() async {
    final controller = widget.controller;
    _resumeAfterSeek = controller.value.isPlaying;
    if (_resumeAfterSeek) {
      await controller.pause();
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _dragging = true;
      _position = controller.value.position;
    });
  }

  Future<void> _onSeek(Duration target) async {
    final controller = widget.controller;
    await controller.seekTo(target);
    if (!mounted) {
      return;
    }
    setState(() {
      _dragging = false;
      _position = target;
      _lastUiUpdate = null;
    });
    if (_resumeAfterSeek) {
      await controller.play();
    }
    _resumeAfterSeek = false;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    return VideoSeekBar(
      position: _position,
      duration: _duration,
      compact: widget.compact,
      showTimeLabels: widget.showTimeLabels,
      onDragStart: _onDragStart,
      onSeek: _onSeek,
      onSeekComplete: widget.onSeekComplete,
    );
  }
}
