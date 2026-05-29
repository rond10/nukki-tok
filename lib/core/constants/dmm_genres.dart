class DmmGenre {
  const DmmGenre({required this.id, required this.name});

  final String id;
  final String name;
}

/// ジャンル表示ヘルパ（GenreSearch API 取得結果と併用）
class DmmGenres {
  static String labelForIds(List<String> ids, {List<DmmGenre> catalog = const []}) {
    if (ids.isEmpty) {
      return 'すべて表示';
    }
    return ids
        .map((id) => findById(id, catalog: catalog)?.name ?? id)
        .join(', ');
  }

  static DmmGenre? findById(String id, {List<DmmGenre> catalog = const []}) {
    for (final genre in catalog) {
      if (genre.id == id) {
        return genre;
      }
    }
    return null;
  }
}
