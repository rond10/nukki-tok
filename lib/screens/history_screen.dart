import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/screens/video_watch_screen.dart';
import 'package:nukkitok/utils/date_utils.dart' as app_date;
import 'package:nukkitok/utils/url_utils.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<void> _clearHistory(WidgetRef ref, BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('履歴をクリア'),
        content: const Text('視聴履歴をすべて削除しますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await HiveService.instance.clearWatchHistory();
      ref.invalidate(watchHistoryListProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videos = ref.watch(watchHistoryListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('視聴履歴'),
        actions: [
          if (videos.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '履歴をクリア',
              onPressed: () => _clearHistory(ref, context),
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              AppConstants.watchHistoryNote,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: videos.isEmpty
                ? const Center(
                    child: Text(
                      '視聴履歴はありません',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  )
                : ListView.builder(
                    itemCount: videos.length,
                    itemBuilder: (context, index) {
                      return _HistoryTile(video: videos[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.video});

  final Video video;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: video.thumbnailUrl.isNotEmpty
          ? Image.network(
              video.thumbnailUrl,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.movie, color: AppTheme.primary),
            )
          : const Icon(Icons.movie, color: AppTheme.primary),
      title: Text(
        video.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        video.watchedAt != null
            ? app_date.formatRelativeDate(video.watchedAt!)
            : '',
      ),
      trailing: IconButton(
        icon: const Icon(Icons.shopping_cart_outlined),
        onPressed: () => openAffiliateUrl(video.affiliateUrl),
      ),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VideoWatchScreen(
              video: video,
              trackWatchHistory: false,
            ),
          ),
        );
      },
    );
  }
}
