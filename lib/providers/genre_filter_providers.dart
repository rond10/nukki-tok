import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/widgets/genre_bottom_sheet.dart';

final selectedGenresProvider =
    StateNotifierProvider<SelectedGenresNotifier, List<String>>((ref) {
  return SelectedGenresNotifier(ref.watch(hiveServiceProvider));
});

class SelectedGenresNotifier extends StateNotifier<List<String>> {
  SelectedGenresNotifier(this._hiveService)
      : super(List.unmodifiable(_hiveService.selectedGenres));

  final HiveService _hiveService;

  Future<void> apply(List<String> genreIds, WidgetRef ref) async {
    final normalized = genreIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList();
    await _hiveService.setSelectedGenres(normalized);
    if (normalized.isNotEmpty) {
      await _hiveService.pushRecentGenres(normalized);
    }
    state = List.unmodifiable(normalized);
    reloadAllFeeds(ref);
  }

  Future<void> clear(WidgetRef ref) => apply(const [], ref);

  Future<void> setSingle(String genreId, WidgetRef ref) async {
    await apply([genreId], ref);
  }

  Future<void> toggleQuickGenre(String genreId, WidgetRef ref) async {
    if (state.length == 1 && state.first == genreId) {
      await clear(ref);
      return;
    }
    await setSingle(genreId, ref);
  }

  Future<void> removeGenre(String genreId, WidgetRef ref) async {
    await apply(
      state.where((id) => id != genreId).toList(),
      ref,
    );
  }
}

Future<void> showGenreFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppTheme.surface,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const GenreBottomSheet(),
  );
}
