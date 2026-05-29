import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/utils/dmm_sample_video.dart';
import 'package:video_player/video_player.dart';

/// 次の動画用 VideoPlayerController を先に初期化
class VideoPreloadService {
  VideoPreloadService._();

  static final VideoPreloadService instance = VideoPreloadService._();

  final Map<String, VideoPlayerController> _controllers = {};

  Future<void> preload(Video video) async {
    final id = video.contentId;
    if (id.isEmpty || _controllers.containsKey(id)) {
      return;
    }

    final urls = video.mp4Url.isNotEmpty
        ? [
            video.mp4Url,
            ...DmmSampleVideo.candidateUrls(video.contentId)
                .where((url) => url != video.mp4Url),
          ]
        : DmmSampleVideo.candidateUrls(video.contentId);

    for (final url in urls) {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      try {
        await controller.initialize();
        if (controller.value.duration > AppConstants.feedStartOffset) {
          await controller.seekTo(AppConstants.feedStartOffset);
        }
        await controller.setLooping(false);
        await controller.pause();
        _controllers[id] = controller;
        return;
      } catch (_) {
        await controller.dispose();
      }
    }
  }

  VideoPlayerController? take(String contentId) {
    return _controllers.remove(contentId);
  }

  void releaseExcept(Set<String> keepIds) {
    final remove = _controllers.keys
        .where((id) => !keepIds.contains(id))
        .toList();
    for (final id in remove) {
      _controllers.remove(id)?.dispose();
    }
  }

  void disposeAll() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
  }
}
