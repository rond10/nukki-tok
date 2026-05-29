import 'package:url_launcher/url_launcher.dart';

/// 購入リンク等で許可するホスト（フィッシング対策）
bool isAllowedExternalUrl(Uri uri) {
  if (uri.scheme != 'https') {
    return false;
  }
  final host = uri.host.toLowerCase();
  return host == 'dmm.co.jp' ||
      host.endsWith('.dmm.co.jp') ||
      host == 'dmm.com' ||
      host.endsWith('.dmm.com') ||
      host == 'fanza.com' ||
      host.endsWith('.fanza.com') ||
      host == 'fanza.co.jp' ||
      host.endsWith('.fanza.co.jp');
}

Future<bool> _launchExternal(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<bool> openAffiliateUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !isAllowedExternalUrl(uri)) {
    return false;
  }
  return _launchExternal(uri);
}

/// アフィリエイト URL の lurl（商品ページ）に #review を付与する
Uri? buildFanzaReviewUri(String affiliateUrl) {
  final uri = Uri.tryParse(affiliateUrl);
  if (uri == null || !isAllowedExternalUrl(uri)) {
    return null;
  }

  final lurl = uri.queryParameters['lurl'];
  if (lurl != null && lurl.isNotEmpty) {
    final landing = Uri.tryParse(lurl);
    if (landing == null || !isAllowedExternalUrl(landing)) {
      return null;
    }
    final reviewLanding = landing.replace(fragment: 'review');
    final params = Map<String, String>.from(uri.queryParameters);
    params['lurl'] = reviewLanding.toString();
    return uri.replace(queryParameters: params, fragment: '');
  }

  return uri.replace(fragment: 'review');
}

Future<bool> openFanzaReviews(String affiliateUrl) async {
  final uri = buildFanzaReviewUri(affiliateUrl);
  if (uri == null) {
    return false;
  }
  return _launchExternal(uri);
}

Future<bool> openUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !isAllowedExternalUrl(uri)) {
    return false;
  }
  return _launchExternal(uri);
}
