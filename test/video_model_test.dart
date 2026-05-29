import 'package:flutter_test/flutter_test.dart';
import 'package:nukkitok/models/video.dart';

void main() {
  test('Video model serializes to and from JSON', () {
    final video = Video(
      contentId: 'abc123',
      title: 'Test Title',
      mp4Url: 'https://example.com/video.mp4',
      thumbnailUrl: 'https://example.com/thumb.jpg',
      affiliateUrl: 'https://example.com/affiliate',
      releaseDate: DateTime(2024, 1, 1),
      isNew: true,
      actressNames: const ['Actress A'],
      genres: const ['Genre B'],
      description: 'Description',
      reviewAverage: 4.5,
      reviewCount: 12,
    );

    final json = video.toJson();
    final restored = Video.fromJson(json);

    expect(restored.contentId, video.contentId);
    expect(restored.title, video.title);
    expect(restored.mp4Url, video.mp4Url);
    expect(restored.isNew, true);
    expect(restored.actressNames, video.actressNames);
    expect(restored.reviewAverage, 4.5);
    expect(restored.reviewCount, 12);
  });
}
