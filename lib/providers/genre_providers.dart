import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/constants/dmm_genres.dart';
import 'package:nukkitok/providers/video_providers.dart';

final genreCatalogProvider = FutureProvider<List<DmmGenre>>((ref) async {
  final repository = ref.watch(dmmRepositoryProvider);
  return repository.fetchGenres();
});
