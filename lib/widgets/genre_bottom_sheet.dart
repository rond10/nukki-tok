import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/constants/dmm_genres.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/providers/genre_filter_providers.dart';
import 'package:nukkitok/providers/genre_providers.dart';

class GenreBottomSheet extends ConsumerStatefulWidget {
  const GenreBottomSheet({super.key});

  @override
  ConsumerState<GenreBottomSheet> createState() => _GenreBottomSheetState();
}

class _GenreBottomSheetState extends ConsumerState<GenreBottomSheet> {
  late Set<String> _selected;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = HiveService.instance.selectedGenres.toSet();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    await ref
        .read(selectedGenresProvider.notifier)
        .apply(_selected.toList(), ref);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _clear() {
    setState(() => _selected.clear());
  }

  void _selectSingle(String genreId) {
    setState(() => _selected
      ..clear()
      ..add(genreId));
  }

  List<DmmGenre> _filteredGenres(List<DmmGenre> genres) {
    if (_query.isEmpty) {
      return genres;
    }
    final lower = _query.toLowerCase();
    return genres
        .where((genre) => genre.name.toLowerCase().contains(lower))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final genresAsync = ref.watch(genreCatalogProvider);
    final recentIds = HiveService.instance.recentGenreIds;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Material(
          color: AppTheme.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'ジャンルで絞り込み',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(onPressed: _clear, child: const Text('クリア')),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  _selected.isEmpty
                      ? '未選択ですべてのジャンルを表示します'
                      : _selected.length == 1
                          ? '1ジャンルで絞り込み中'
                          : '${_selected.length}ジャンル（すべてに該当する作品のみ）',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
              if (_selected.length > 1)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Text(
                    '複数選択は AND 条件のため、該当作品が少なくなることがあります',
                    style: TextStyle(color: AppTheme.accent, fontSize: 11),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'ジャンル名で検索',
                    hintStyle: const TextStyle(color: AppTheme.textSecondary),
                    prefixIcon:
                        const Icon(Icons.search, color: Colors.white54),
                    filled: true,
                    fillColor: AppTheme.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(
                child: genresAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppTheme.primary),
                  ),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        error.toString(),
                        style: const TextStyle(color: AppTheme.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  data: (genres) {
                    final filtered = _filteredGenres(genres);
                    final recentGenres = recentIds
                        .map((id) => DmmGenres.findById(id, catalog: genres))
                        .whereType<DmmGenre>()
                        .where(
                          (genre) =>
                              _query.isEmpty ||
                              genre.name
                                  .toLowerCase()
                                  .contains(_query.toLowerCase()),
                        )
                        .toList();

                    if (filtered.isEmpty) {
                      return const Center(
                        child: Text(
                          '該当するジャンルがありません',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      );
                    }

                    return ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        if (_query.isEmpty && recentGenres.isNotEmpty) ...[
                          const Text(
                            '最近使ったジャンル',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: recentGenres.map((genre) {
                              final selected = _selected.contains(genre.id);
                              return ActionChip(
                                label: Text(genre.name),
                                backgroundColor: selected
                                    ? AppTheme.primary.withValues(alpha: 0.25)
                                    : AppTheme.background,
                                side: BorderSide(
                                  color: selected
                                      ? AppTheme.primary
                                      : Colors.white24,
                                ),
                                onPressed: () => _selectSingle(genre.id),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'すべてのジャンル',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: filtered.map((genre) {
                            final selected = _selected.contains(genre.id);
                            return FilterChip(
                              label: Text(genre.name),
                              selected: selected,
                              onSelected: (value) {
                                setState(() {
                                  if (value) {
                                    _selected.add(genre.id);
                                  } else {
                                    _selected.remove(genre.id);
                                  }
                                });
                              },
                              selectedColor:
                                  AppTheme.primary.withValues(alpha: 0.3),
                              checkmarkColor: AppTheme.primary,
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: ElevatedButton(
                    onPressed: _apply,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(
                      _selected.isEmpty ? 'すべて表示' : 'この条件でフィード更新',
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
