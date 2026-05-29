import 'package:flutter/material.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/models/video.dart';
import 'package:nukkitok/utils/toast_utils.dart';
import 'package:nukkitok/utils/url_utils.dart';

/// FANZA 平均評価・レビュー件数（左上表示）
class FanzaReviewBadge extends StatelessWidget {
  const FanzaReviewBadge({
    super.key,
    required this.video,
  });

  final Video video;

  bool get _hasRating =>
      video.reviewAverage != null && video.reviewAverage! > 0;

  bool get _hasReviewCount =>
      video.reviewCount != null && video.reviewCount! > 0;

  @override
  Widget build(BuildContext context) {
    if (!_hasRating && !_hasReviewCount) {
      return const SizedBox.shrink();
    }

    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_hasRating) ...[
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(
                  video.reviewAverage!.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_hasRating && _hasReviewCount)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '·',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              if (_hasReviewCount)
                InkWell(
                  onTap: _openReviews,
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      '${video.reviewCount}件のレビュー',
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                        decorationColor: AppTheme.primary,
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

  Future<void> _openReviews() async {
    final ok = await openFanzaReviews(video.affiliateUrl);
    if (!ok) {
      showAppToast('レビューページを開けませんでした');
    }
  }
}
