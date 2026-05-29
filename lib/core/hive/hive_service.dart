import 'package:hive_flutter/hive_flutter.dart';
import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/hive/hive_crypto.dart';
import 'package:nukkitok/models/video.dart';

class HiveService {
  HiveService._();

  static final HiveService instance = HiveService._();

  Box? _settingsBox;
  Box<Video>? _favoritesBox;
  Box<Video>? _watchHistoryBox;
  Box<Video>? _watchLaterBox;
  Box<String>? _likedVideosBox;
  Box<String>? _watchedContentIdsBox;

  Box get settings => _settingsBox!;
  Box<Video> get favorites => _favoritesBox!;
  Box<Video> get watchHistory => _watchHistoryBox!;
  Box<Video> get watchLater => _watchLaterBox!;
  Box<String> get likedVideos => _likedVideosBox!;
  Box<String> get watchedContentIds => _watchedContentIdsBox!;

  Future<void> init() async {
    await Hive.initFlutter();

    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(VideoAdapter());
    }

    _settingsBox = await HiveCrypto.openEncryptedBox(HiveBoxes.settings);
    _favoritesBox =
        await HiveCrypto.openEncryptedBox<Video>(HiveBoxes.favorites);
    _watchHistoryBox =
        await HiveCrypto.openEncryptedBox<Video>(HiveBoxes.watchHistory);
    _watchLaterBox =
        await HiveCrypto.openEncryptedBox<Video>(HiveBoxes.watchLater);
    _likedVideosBox =
        await HiveCrypto.openEncryptedBox<String>(HiveBoxes.likedVideos);
    _watchedContentIdsBox =
        await HiveCrypto.openEncryptedBox<String>(HiveBoxes.watchedContentIds);
  }

  bool get isAgeGateAccepted =>
      settings.get(HiveKeys.ageGateAccepted, defaultValue: false) as bool;

  bool get isTermsAccepted =>
      settings.get(HiveKeys.termsAccepted, defaultValue: false) as bool;

  Future<void> acceptAgeGate() async {
    await settings.put(HiveKeys.ageGateAccepted, true);
    await settings.put(HiveKeys.termsAccepted, true);
  }

  bool get isMuted => settings.get(HiveKeys.isMuted, defaultValue: true) as bool;

  Future<void> setMuted(bool value) async {
    await settings.put(HiveKeys.isMuted, value);
  }

  bool get startWithSound =>
      settings.get(HiveKeys.startWithSound, defaultValue: false) as bool;

  Future<void> setStartWithSound(bool value) async {
    await settings.put(HiveKeys.startWithSound, value);
  }

  /// 起動時のミュート初期値（startWithSound が ON なら音あり）
  bool get initialMuted => !startWithSound;

  double get playbackSpeed =>
      (settings.get(HiveKeys.playbackSpeed, defaultValue: 1.0) as num)
          .toDouble();

  Future<void> setPlaybackSpeed(double speed) async {
    await settings.put(HiveKeys.playbackSpeed, speed);
  }

  List<String> get selectedGenres {
    final raw = settings.get(HiveKeys.selectedGenres);
    if (raw is List) {
      return raw.cast<String>();
    }
    return [];
  }

  Future<void> setSelectedGenres(List<String> genres) async {
    await settings.put(HiveKeys.selectedGenres, genres);
  }

  List<String> get recentGenreIds {
    final raw = settings.get(HiveKeys.recentGenreIds);
    if (raw is List) {
      return raw.cast<String>();
    }
    return [];
  }

  Future<void> pushRecentGenres(Iterable<String> genreIds) async {
    final merged = <String>[];
    for (final id in genreIds) {
      if (id.isNotEmpty && !merged.contains(id)) {
        merged.add(id);
      }
    }
    for (final id in recentGenreIds) {
      if (!merged.contains(id)) {
        merged.add(id);
      }
    }
    await settings.put(
      HiveKeys.recentGenreIds,
      merged.take(8).toList(),
    );
  }

  bool get excludeWatchedFromFeed =>
      settings.get(HiveKeys.excludeWatchedFromFeed, defaultValue: true) as bool;

  Future<void> setExcludeWatchedFromFeed(bool value) async {
    await settings.put(HiveKeys.excludeWatchedFromFeed, value);
  }

  bool get smartphoneSamplesOnly => settings.get(
        HiveKeys.smartphoneSamplesOnly,
        defaultValue: true,
      )
      as bool;

  Future<void> setSmartphoneSamplesOnly(bool value) async {
    await settings.put(HiveKeys.smartphoneSamplesOnly, value);
  }

  Map<String, int> get homeRecentShownAt {
    final raw = settings.get(HiveKeys.homeRecentShown);
    if (raw is Map) {
      return raw.map(
        (key, value) => MapEntry('$key', (value as num).toInt()),
      );
    }
    return {};
  }

  Set<String> get homeRecentContentIds => homeRecentShownAt.keys.toSet();

  Future<void> markHomeShown(String contentId) async {
    if (contentId.isEmpty) {
      return;
    }
    final map = Map<String, int>.from(homeRecentShownAt);
    map[contentId] = DateTime.now().millisecondsSinceEpoch;
    _pruneHomeRecent(map);
    await settings.put(HiveKeys.homeRecentShown, map);
  }

  Future<void> trimHomeRecentShown({double fraction = 0.5}) async {
    final map = Map<String, int>.from(homeRecentShownAt);
    if (map.isEmpty) {
      return;
    }
    final entries = map.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final removeCount = (entries.length * fraction).ceil();
    for (var i = 0; i < removeCount && i < entries.length; i++) {
      map.remove(entries[i].key);
    }
    await settings.put(HiveKeys.homeRecentShown, map);
  }

  void _pruneHomeRecent(Map<String, int> map) {
    final cutoff = DateTime.now()
        .subtract(const Duration(days: AppConstants.homeRecentRetentionDays))
        .millisecondsSinceEpoch;
    map.removeWhere((_, shownAt) => shownAt < cutoff);

    if (map.length <= AppConstants.homeRecentMaxEntries) {
      return;
    }

    final entries = map.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    while (map.length > AppConstants.homeRecentMaxEntries && entries.isNotEmpty) {
      map.remove(entries.removeAt(0).key);
    }
  }

  Future<void> clearHomeRecentShown() async {
    await settings.delete(HiveKeys.homeRecentShown);
  }

  Future<void> clearLikedVideos() async {
    await likedVideos.clear();
  }

  Future<void> clearFavorites() async {
    await favorites.clear();
  }

  bool isFavorite(String contentId) => favorites.containsKey(contentId);

  Future<void> toggleFavorite(Video video) async {
    if (favorites.containsKey(video.contentId)) {
      await favorites.delete(video.contentId);
    } else {
      await favorites.put(video.contentId, video);
    }
  }

  bool isLiked(String contentId) => likedVideos.containsKey(contentId);

  Future<void> toggleLike(String contentId) async {
    if (likedVideos.containsKey(contentId)) {
      await likedVideos.delete(contentId);
    } else {
      await likedVideos.put(contentId, contentId);
    }
  }

  bool isWatched(String contentId) => watchedContentIds.containsKey(contentId);

  Future<void> markWatched(Video video) async {
    await watchedContentIds.put(video.contentId, video.contentId);
    final watchedVideo = video.copyWith(watchedAt: DateTime.now());
    await watchHistory.put(video.contentId, watchedVideo);
  }

  Set<String> get watchedIds => watchedContentIds.keys.cast<String>().toSet();

  List<Video> get historyVideos {
    return watchHistory.values.toList()
      ..sort((a, b) {
        final aTime = a.watchedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.watchedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
  }

  List<Video> get favoriteVideos {
    return favorites.values.toList();
  }

  List<String> get favoriteIds => favorites.keys.cast<String>().toList();

  Future<void> clearWatchHistory() async {
    await watchHistory.clear();
    await watchedContentIds.clear();
  }

  List<String> _readStringList(String key) {
    final raw = settings.get(key);
    if (raw is List) {
      return raw.cast<String>();
    }
    return [];
  }

  Future<void> _writeStringList(String key, List<String> values) async {
    await settings.put(key, values);
  }

  List<String> get hiddenContentIds =>
      _readStringList(HiveKeys.hiddenContentIds);

  List<String> get hiddenActressIds =>
      _readStringList(HiveKeys.hiddenActressIds);

  List<String> get hiddenGenreIds => _readStringList(HiveKeys.hiddenGenreIds);

  Future<void> hideContent(Video video) async {
    final ids = {...hiddenContentIds, video.contentId}.toList();
    await _writeStringList(HiveKeys.hiddenContentIds, ids);
  }

  Future<void> hideActress(String actressId) async {
    if (actressId.isEmpty) {
      return;
    }
    final ids = {...hiddenActressIds, actressId}.toList();
    await _writeStringList(HiveKeys.hiddenActressIds, ids);
  }

  Future<void> hideGenre(String genreId) async {
    if (genreId.isEmpty) {
      return;
    }
    final ids = {...hiddenGenreIds, genreId}.toList();
    await _writeStringList(HiveKeys.hiddenGenreIds, ids);
  }

  Future<void> clearHiddenContent() async {
    await settings.delete(HiveKeys.hiddenContentIds);
    await settings.delete(HiveKeys.hiddenActressIds);
    await settings.delete(HiveKeys.hiddenGenreIds);
  }

  bool isHiddenVideo(Video video) {
    if (hiddenContentIds.contains(video.contentId)) {
      return true;
    }
    if (video.actressIds.any(hiddenActressIds.contains)) {
      return true;
    }
    if (video.genreIds.any(hiddenGenreIds.contains)) {
      return true;
    }
    return false;
  }

  bool isWatchLater(String contentId) => watchLater.containsKey(contentId);

  List<Video> get watchLaterVideos => watchLater.values.toList();

  Future<void> toggleWatchLater(Video video) async {
    if (watchLater.containsKey(video.contentId)) {
      await watchLater.delete(video.contentId);
    } else {
      await watchLater.put(video.contentId, video);
    }
  }

  Future<void> clearWatchLater() async {
    await watchLater.clear();
  }

  bool get appLockEnabled =>
      settings.get(HiveKeys.appLockEnabled, defaultValue: false) as bool;

  Future<void> setAppLockEnabled(bool value) async {
    await settings.put(HiveKeys.appLockEnabled, value);
  }
}
