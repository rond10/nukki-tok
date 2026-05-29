import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/providers/ux_providers.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/screens/video_watch_screen.dart';
import 'package:nukkitok/utils/url_utils.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ライブラリ'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'お気に入り'),
              Tab(text: 'あとで見る'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _FavoritesTab(ref: ref),
            _WatchLaterTab(ref: ref),
          ],
        ),
      ),
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final videos = HiveService.instance.favoriteVideos;
    final favoriteIds = ref.watch(favoritesProvider);
    final sorted = [...videos]..sort((a, b) => a.title.compareTo(b.title));

    if (sorted.isEmpty) {
      return const Center(
        child: Text(
          'お気に入りはありません',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: sorted.length,
      itemBuilder: (context, index) {
        return _VideoListTile(
          video: sorted[index],
          isBookmarked: favoriteIds.contains(sorted[index].contentId),
          onToggleBookmark: () {
            ref.read(favoritesProvider.notifier).toggle(sorted[index]);
          },
        );
      },
    );
  }
}

class _WatchLaterTab extends StatelessWidget {
  const _WatchLaterTab({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final watchLaterIds = ref.watch(watchLaterProvider);
    final videos = HiveService.instance.watchLaterVideos
        .where((v) => watchLaterIds.contains(v.contentId))
        .toList()
      ..sort((a, b) => a.title.compareTo(b.title));

    if (videos.isEmpty) {
      return const Center(
        child: Text(
          'あとで見るリストは空です',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
        return _VideoListTile(
          video: video,
          isBookmarked: watchLaterIds.contains(video.contentId),
          bookmarkIcon: Icons.watch_later,
          bookmarkActiveIcon: Icons.watch_later,
          onToggleBookmark: () {
            ref.read(watchLaterProvider.notifier).toggle(video);
          },
        );
      },
    );
  }
}

class _VideoListTile extends StatelessWidget {
  const _VideoListTile({
    required this.video,
    required this.isBookmarked,
    required this.onToggleBookmark,
    this.bookmarkIcon = Icons.bookmark_border,
    this.bookmarkActiveIcon = Icons.bookmark,
  });

  final Video video;
  final bool isBookmarked;
  final VoidCallback onToggleBookmark;
  final IconData bookmarkIcon;
  final IconData bookmarkActiveIcon;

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
      subtitle: Text(video.actressNames.join(' / ')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(
              isBookmarked ? bookmarkActiveIcon : bookmarkIcon,
              color: isBookmarked ? AppTheme.primary : null,
            ),
            onPressed: onToggleBookmark,
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => openAffiliateUrl(video.affiliateUrl),
          ),
        ],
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
