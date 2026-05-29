import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/widgets/video_feed_item.dart';

class VideoWatchScreen extends ConsumerStatefulWidget {
  const VideoWatchScreen({
    super.key,
    required this.video,
    this.trackWatchHistory = true,
  });

  final Video video;
  final bool trackWatchHistory;

  @override
  ConsumerState<VideoWatchScreen> createState() => _VideoWatchScreenState();
}

class _VideoWatchScreenState extends ConsumerState<VideoWatchScreen> {
  bool _watchReported = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: VideoFeedItem(
        video: widget.video,
        isActive: true,
        onWatched: widget.trackWatchHistory && !_watchReported
            ? () async {
                _watchReported = true;
                await HiveService.instance.markWatched(widget.video);
                ref.invalidate(watchHistoryListProvider);
              }
            : () {},
      ),
    );
  }
}
