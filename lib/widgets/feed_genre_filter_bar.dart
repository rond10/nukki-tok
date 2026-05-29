import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/constants/dmm_genres.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/providers/genre_filter_providers.dart';
import 'package:nukkitok/providers/genre_providers.dart';

/// フィード上部のジャンルチップバー（新着・人気）
class FeedGenreFilterBar extends ConsumerWidget {
  const FeedGenreFilterBar({
    super.key,
    this.reserveSearchSpace = false,
  });

  /// ホームタブの検索ボタン分、右側に余白を確保（未使用・後方互換）
  final bool reserveSearchSpace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedGenresProvider);
    final catalog = ref.watch(genreCatalogProvider);
    final recentIds = HiveService.instance.recentGenreIds;

    return catalog.when(
      loading: () => const SizedBox(height: 36),
      error: (_, __) => _BarShell(
        reserveSearchSpace: reserveSearchSpace,
        child: _FilterChipButton(
          label: '＋ ジャンル',
          selected: false,
          onTap: () => showGenreFilterSheet(context),
        ),
      ),
      data: (genres) {
        final chips = <Widget>[
          _FilterChipButton(
            label: 'すべて',
            selected: selected.isEmpty,
            onTap: () => ref.read(selectedGenresProvider.notifier).clear(ref),
          ),
        ];

        for (final id in selected) {
          final name = DmmGenres.findById(id, catalog: genres)?.name ?? id;
          chips.add(
            _FilterChipButton(
              label: name,
              selected: true,
              onTap: () =>
                  ref.read(selectedGenresProvider.notifier).removeGenre(id, ref),
            ),
          );
        }

        var quickCount = 0;
        for (final id in recentIds) {
          if (selected.contains(id) || quickCount >= 4) {
            continue;
          }
          final name = DmmGenres.findById(id, catalog: genres)?.name;
          if (name == null) {
            continue;
          }
          quickCount++;
          chips.add(
            _FilterChipButton(
              label: name,
              selected: false,
              onTap: () => ref
                  .read(selectedGenresProvider.notifier)
                  .toggleQuickGenre(id, ref),
            ),
          );
        }

        chips.add(
          _FilterChipButton(
            label: '＋ ジャンル',
            selected: false,
            accent: true,
            onTap: () => showGenreFilterSheet(context),
          ),
        );

        return _BarShell(
          reserveSearchSpace: reserveSearchSpace,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  chips[i],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BarShell extends StatelessWidget {
  const _BarShell({
    required this.child,
    required this.reserveSearchSpace,
  });

  final Widget child;
  final bool reserveSearchSpace;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsets.only(
        top: top + 4,
        left: 8,
        right: reserveSearchSpace ? 56 : 8,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.55),
              Colors.black.withValues(alpha: 0.2),
              Colors.transparent,
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: child,
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? AppTheme.primary
        : accent
            ? Colors.black54
            : Colors.black45;
    final border = selected
        ? AppTheme.primary
        : accent
            ? AppTheme.primary.withValues(alpha: 0.5)
            : Colors.white24;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
