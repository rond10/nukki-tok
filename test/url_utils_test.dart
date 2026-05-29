import 'package:flutter_test/flutter_test.dart';
import 'package:nukkitok/utils/url_utils.dart';

void main() {
  test('isAllowedExternalUrl accepts al.fanza.co.jp affiliate links', () {
    final uri = Uri.parse(
      'https://al.fanza.co.jp/?lurl=https%3A%2F%2Fvideo.dmm.co.jp%2Fav%2Fcontent%2F%3Fid%3Dtest&af_id=x',
    );
    expect(isAllowedExternalUrl(uri), isTrue);
  });

  test('buildFanzaReviewUri adds review anchor to lurl not affiliate wrapper', () {
    const affiliate =
        'https://al.fanza.co.jp/?lurl=https%3A%2F%2Fvideo.dmm.co.jp%2Fav%2Fcontent%2F%3Fid%3Dnqtd00022&af_id=nukizakaz-990&ch=api';

    final uri = buildFanzaReviewUri(affiliate);
    expect(uri, isNotNull);
    expect(uri!.fragment, isEmpty);

    final landing = Uri.parse(uri.queryParameters['lurl']!);
    expect(landing.fragment, 'review');
    expect(landing.host, 'video.dmm.co.jp');
  });

  test('buildFanzaReviewUri adds review fragment to direct product URLs', () {
    const url = 'https://video.dmm.co.jp/av/content/?id=nqtd00022';
    final uri = buildFanzaReviewUri(url);
    expect(uri?.fragment, 'review');
  });
}
