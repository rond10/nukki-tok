import 'package:hive/hive.dart';

part 'video.g.dart';

@HiveType(typeId: 0)
class Video {
  @HiveField(0)
  final String contentId;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String mp4Url;

  @HiveField(3)
  final String thumbnailUrl;

  @HiveField(4)
  final String affiliateUrl;

  @HiveField(5)
  final DateTime releaseDate;

  @HiveField(6)
  final bool isNew;

  @HiveField(7)
  final List<String> actressNames;

  @HiveField(8)
  final List<String> genres;

  @HiveField(9)
  final String? description;

  @HiveField(10)
  final DateTime? watchedAt;

  @HiveField(11)
  final double? reviewAverage;

  @HiveField(12)
  final int? reviewCount;

  @HiveField(13, defaultValue: <String>[])
  final List<String> actressIds;

  @HiveField(14, defaultValue: <String>[])
  final List<String> genreIds;

  const Video({
    required this.contentId,
    required this.title,
    required this.mp4Url,
    required this.thumbnailUrl,
    required this.affiliateUrl,
    required this.releaseDate,
    required this.isNew,
    required this.actressNames,
    required this.genres,
    this.description,
    this.watchedAt,
    this.reviewAverage,
    this.reviewCount,
    this.actressIds = const [],
    this.genreIds = const [],
  });

  Video copyWith({
    String? contentId,
    String? title,
    String? mp4Url,
    String? thumbnailUrl,
    String? affiliateUrl,
    DateTime? releaseDate,
    bool? isNew,
    List<String>? actressNames,
    List<String>? genres,
    String? description,
    DateTime? watchedAt,
    double? reviewAverage,
    int? reviewCount,
    List<String>? actressIds,
    List<String>? genreIds,
  }) {
    return Video(
      contentId: contentId ?? this.contentId,
      title: title ?? this.title,
      mp4Url: mp4Url ?? this.mp4Url,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      affiliateUrl: affiliateUrl ?? this.affiliateUrl,
      releaseDate: releaseDate ?? this.releaseDate,
      isNew: isNew ?? this.isNew,
      actressNames: actressNames ?? this.actressNames,
      genres: genres ?? this.genres,
      description: description ?? this.description,
      watchedAt: watchedAt ?? this.watchedAt,
      reviewAverage: reviewAverage ?? this.reviewAverage,
      reviewCount: reviewCount ?? this.reviewCount,
      actressIds: actressIds ?? this.actressIds,
      genreIds: genreIds ?? this.genreIds,
    );
  }

  factory Video.fromJson(Map<String, dynamic> json) {
    return Video(
      contentId: json['contentId'] as String,
      title: json['title'] as String,
      mp4Url: json['mp4Url'] as String,
      thumbnailUrl: json['thumbnailUrl'] as String,
      affiliateUrl: json['affiliateUrl'] as String,
      releaseDate: DateTime.parse(json['releaseDate'] as String),
      isNew: json['isNew'] as bool? ?? false,
      actressNames: (json['actressNames'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      genres: (json['genres'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      description: json['description'] as String?,
      watchedAt: json['watchedAt'] != null
          ? DateTime.parse(json['watchedAt'] as String)
          : null,
      reviewAverage: (json['reviewAverage'] as num?)?.toDouble(),
      reviewCount: json['reviewCount'] as int?,
      actressIds: (json['actressIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      genreIds: (json['genreIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contentId': contentId,
      'title': title,
      'mp4Url': mp4Url,
      'thumbnailUrl': thumbnailUrl,
      'affiliateUrl': affiliateUrl,
      'releaseDate': releaseDate.toIso8601String(),
      'isNew': isNew,
      'actressNames': actressNames,
      'genres': genres,
      'description': description,
      'watchedAt': watchedAt?.toIso8601String(),
      'reviewAverage': reviewAverage,
      'reviewCount': reviewCount,
      'actressIds': actressIds,
      'genreIds': genreIds,
    };
  }
}
