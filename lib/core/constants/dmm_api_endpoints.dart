/// DMM Affiliate API v3 エンドポイント
/// リファレンス: https://affiliate.dmm.com/api/
class DmmApiEndpoints {
  DmmApiEndpoints._();

  static const baseUrl = 'https://api.dmm.com/affiliate/v3';

  /// [ItemList](https://affiliate.dmm.com/api/v3/itemlist.html)
  static const itemList = '$baseUrl/ItemList';

  /// [FloorList](https://affiliate.dmm.com/api/v3/floorlist.html)
  static const floorList = '$baseUrl/FloorList';

  /// [GenreSearch](https://affiliate.dmm.com/api/v3/genresearch.html)
  static const genreSearch = '$baseUrl/GenreSearch';

  /// [ActressSearch](https://affiliate.dmm.com/api/v3/actresssearch.html)
  static const actressSearch = '$baseUrl/ActressSearch';

  /// [MakerSearch](https://affiliate.dmm.com/api/v3/makersearch.html)
  static const makerSearch = '$baseUrl/MakerSearch';

  /// [SeriesSearch](https://affiliate.dmm.com/api/v3/seriessearch.html)
  static const seriesSearch = '$baseUrl/SeriesSearch';

  /// [AuthorSearch](https://affiliate.dmm.com/api/v3/authorsearch.html)
  static const authorSearch = '$baseUrl/AuthorSearch';
}

/// FANZA 動画（ItemList / GenreSearch）の対象フロア
class DmmTarget {
  DmmTarget._();

  static const site = 'FANZA';
  static const service = 'digital';
  static const floor = 'videoa';

  /// FloorList で取得（FANZA > 動画 > ビデオ）。取得失敗時のフォールバック
  static const videoFloorIdFallback = '43';
}
