import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nukkitok/core/config/dmm_api_config.dart';

/// DMM Affiliate API v3 共通 HTTP クライアント
class DmmApiClient {
  DmmApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> authParams() {
    final hint = DmmApiConfig.configurationHint;
    if (hint != null) {
      throw Exception(hint);
    }
    return {
      'api_id': DmmApiConfig.apiId,
      'affiliate_id': DmmApiConfig.nextAffiliateId(),
      'output': 'json',
    };
  }

  Future<Map<String, dynamic>> getResult(
    String endpoint,
    Map<String, String> params,
  ) async {
    final query = {...authParams(), ...params};
    final uri = Uri.parse(endpoint).replace(queryParameters: query);
    final response = await _client.get(uri);

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final result = json['result'] as Map<String, dynamic>?;
    if (result == null) {
      throw Exception('DMM API: レスポンス形式が不正です');
    }

    final status = result['status'];
    final statusCode = status is int ? status : int.tryParse('$status');
    if (response.statusCode != 200 ||
        (statusCode != null && statusCode != 200)) {
      throw Exception(_formatApiError(result, response.statusCode));
    }

    return result;
  }

  String _formatApiError(Map<String, dynamic> result, int httpStatus) {
    final status = result['status'] ?? httpStatus;
    final message = result['message'] as String? ?? '不明なエラー';
    final errors = result['errors'];
    var detail = message.toString();
    if (errors is Map) {
      final parts =
          errors.entries.map((e) => '${e.key}: ${e.value}').join(', ');
      if (parts.isNotEmpty) {
        detail = '$detail ($parts)';
      }
    }

    if (errors is Map && errors['api_id'] != null) {
      detail =
          '$detail\nDMM管理画面の「WEBサービス利用登録」で発行した API ID を DMM_API_ID に設定してください。';
    }

    return 'DMM API error ($status): $detail';
  }
}
