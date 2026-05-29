import 'package:flutter/material.dart';
import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/widgets/app_logo.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key, this.showAcceptButton = false});

  final bool showAcceptButton;

  static const sections = [
    _TermsSection(
      title: '1. サービス概要',
      body:
          'nukkitok（ヌッキトック）は、FANZA公式サンプル動画を垂直スワイプ形式で視聴できるアプリです。'
          '本アプリはDMMアフィリエイトプログラムを利用し、動画視聴後の商品購入を案内します。',
    ),
    _TermsSection(
      title: '2. 利用条件',
      body:
          '・本アプリは18歳以上の方のみご利用いただけます。\n'
          '・完全ゲストモードで動作し、ユーザー登録は不要です。\n'
          '・サンプル動画はFANZA公式CDNから直接ストリーミングされます。',
    ),
    _TermsSection(
      title: '3. コンテンツについて',
      body:
          '${AppConstants.fanzaDisclaimer}\n'
          '掲載コンテンツの著作権は各権利者に帰属します。'
          'サンプル動画の再配布・録画・商用利用は禁止されています。',
    ),
    _TermsSection(
      title: '4. アフィリエイト',
      body:
          '購入ボタンから遷移するリンクはDMMアフィリエイトURLです。'
          '購入により開発者に報酬が発生する場合があります。',
    ),
    _TermsSection(
      title: '5. 免責事項',
      body:
          '本アプリは現状有姿で提供されます。'
          '動画の可用性、APIの変更、リンク切れ等によりサービス内容が変更される場合があります。'
          '開発者は本アプリの利用により生じた損害について責任を負いません。',
    ),
    _TermsSection(
      title: '6. データの保存',
      body:
          '視聴履歴・お気に入り・いいね・設定は端末内（Hive）にのみ保存されます。'
          'サーバーへの個人情報送信は行いません。',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('利用規約')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(child: AppLogo(size: 88, borderRadius: 18)),
          const SizedBox(height: 20),
          const Text(
            AppConstants.appDisplayName,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '最終更新: 2026年5月',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 24),
          for (final section in sections) ...[
            Text(
              section.title,
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              section.body,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}

class _TermsSection {
  const _TermsSection({required this.title, required this.body});

  final String title;
  final String body;
}
