import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/utils/date_utils.dart' as app_date;
import 'package:nukkitok/utils/url_utils.dart';

class VideoDetailOverlay extends ConsumerStatefulWidget {
  const VideoDetailOverlay({
    super.key,
    required this.video,
    required this.onPurchase,
    this.onActressTap,
    this.onGenreTap,
    this.onNotInterested,
    this.onToggleWatchLater,
    this.isWatchLater = false,
  });

  final Video video;
  final VoidCallback onPurchase;
  final VoidCallback? onActressTap;
  final ValueChanged<int>? onGenreTap;
  final VoidCallback? onNotInterested;
  final VoidCallback? onToggleWatchLater;
  final bool isWatchLater;

  @override
  ConsumerState<VideoDetailOverlay> createState() => _VideoDetailOverlayState();
}

class _VideoDetailOverlayState extends ConsumerState<VideoDetailOverlay> {
  bool _isLoadingRelated = false;
  List<Video> _relatedVideos = const [];

  @override
  void initState() {
    super.initState();
    _fetchRelatedVideos();
  }

  Future<void> _fetchRelatedVideos() async {
    final hasActress = widget.video.actressIds.isNotEmpty;
    final hasGenre = widget.video.genreIds.isNotEmpty;
    if (!hasActress && !hasGenre) {
      return;
    }

    setState(() => _isLoadingRelated = true);
    try {
      final repository = ref.read(dmmRepositoryProvider);
      final fetched = await repository.fetchVideos(
        actressIds: hasActress ? [widget.video.actressIds.first] : null,
        genreIds: !hasActress && hasGenre ? [widget.video.genreIds.first] : null,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _relatedVideos = fetched
            .where((video) => video.contentId != widget.video.contentId)
            .take(10)
            .toList();
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _relatedVideos = const []);
    } finally {
      if (mounted) {
        setState(() => _isLoadingRelated = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.overlay,
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 48),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.video.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (widget.video.actressNames.isNotEmpty) ...[
                const Text(
                  '出演',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.video.actressNames
                      .map(
                        (name) => InkWell(
                          onTap: widget.onActressTap,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: Text(
                              name,
                              style: TextStyle(
                                color: widget.onActressTap != null
                                    ? AppTheme.primary
                                    : Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
              ],
              if (widget.video.genres.isNotEmpty) ...[
                const Text(
                  'ジャンル',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.video.genres
                      .asMap()
                      .entries
                      .map(
                        (entry) => InkWell(
                          onTap: () => widget.onGenreTap?.call(entry.key),
                          borderRadius: BorderRadius.circular(16),
                          child: Chip(
                            label: Text(entry.value),
                            backgroundColor: AppTheme.surface,
                            labelStyle: TextStyle(
                              color: widget.onGenreTap != null
                                  ? AppTheme.primary
                                  : Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                '発売日: ${app_date.formatReleaseDate(widget.video.releaseDate)}',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              if (widget.video.description != null &&
                  widget.video.description!.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  '概要',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.video.description!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
              if (widget.onNotInterested != null ||
                  widget.onToggleWatchLater != null) ...[
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (widget.onToggleWatchLater != null)
                      OutlinedButton.icon(
                        onPressed: widget.onToggleWatchLater,
                        icon: Icon(
                          widget.isWatchLater
                              ? Icons.watch_later
                              : Icons.watch_later_outlined,
                        ),
                        label: Text(
                          widget.isWatchLater ? 'あとで見る済み' : 'あとで見る',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white54),
                        ),
                      ),
                    if (widget.onNotInterested != null)
                      OutlinedButton(
                        onPressed: widget.onNotInterested,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        child: const Text('興味がない'),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                '関連動画',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 124,
                child: _isLoadingRelated
                    ? const Center(
                        child: CircularProgressIndicator(color: AppTheme.primary),
                      )
                    : _relatedVideos.isEmpty
                        ? const Center(
                            child: Text(
                              '関連動画がありません',
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _relatedVideos.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, index) {
                              final related = _relatedVideos[index];
                              return InkWell(
                                onTap: () => openAffiliateUrl(related.affiliateUrl),
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 160,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: related.thumbnailUrl.isEmpty
                                        ? const ColoredBox(
                                            color: AppTheme.surface,
                                            child: Center(
                                              child: Icon(
                                                Icons.movie_outlined,
                                                color: Colors.white54,
                                              ),
                                            ),
                                          )
                                        : Image.network(
                                            related.thumbnailUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const ColoredBox(
                                              color: AppTheme.surface,
                                              child: Center(
                                                child: Icon(
                                                  Icons.broken_image_outlined,
                                                  color: Colors.white54,
                                                ),
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: widget.onPurchase,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text(
                    'FANZAで購入する',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
