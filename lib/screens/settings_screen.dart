import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/constants/dmm_genres.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/core/theme/app_fonts.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/providers/genre_filter_providers.dart';
import 'package:nukkitok/providers/genre_providers.dart';
import 'package:nukkitok/providers/ux_providers.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/screens/search_screen.dart';
import 'package:nukkitok/screens/terms_screen.dart';
import 'package:nukkitok/services/app_lock_service.dart';
import 'package:nukkitok/utils/toast_utils.dart';
import 'package:nukkitok/widgets/app_logo.dart';
import 'package:nukkitok/widgets/feed_gesture_hint_overlay.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hive = HiveService.instance;
    final selectedGenres = ref.watch(selectedGenresProvider);
    final isMuted = ref.watch(isMutedProvider);
    final speed = ref.watch(playbackSpeedProvider);
    final excludeWatched = ref.watch(excludeWatchedProvider);
    final secretViewing = ref.watch(secretViewingProvider);
    final startWithSound = ref.watch(startWithSoundProvider);
    final appLockEnabled = ref.watch(appLockEnabledProvider);
    final genreCatalog = ref.watch(genreCatalogProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        children: [
          const _SectionHeader(title: '再生'),
          SwitchListTile(
            title: const Text('ミュート'),
            subtitle: const Text('再生中の音量をオフにする'),
            value: isMuted,
            activeThumbColor: AppTheme.primary,
            onChanged: (value) async {
              ref.read(isMutedProvider.notifier).state = value;
              await hive.setMuted(value);
            },
          ),
          SwitchListTile(
            title: const Text('起動時に音をオン'),
            subtitle: const Text('アプリ起動のたびにミュートを解除'),
            value: startWithSound,
            activeThumbColor: AppTheme.primary,
            onChanged: (value) async {
              await hive.setStartWithSound(value);
              ref.read(startWithSoundProvider.notifier).state = value;
              if (value) {
                ref.read(isMutedProvider.notifier).state = false;
                await hive.setMuted(false);
              }
              showAppToast(value ? '起動時は音あり' : '設定を保存しました');
            },
          ),
          ListTile(
            title: const Text('再生速度'),
            subtitle: Text('${speed}x'),
            trailing: SegmentedButton<double>(
              segments: AppConstants.playbackSpeeds
                  .map(
                    (s) => ButtonSegment(
                      value: s,
                      label: Text('${s}x'),
                    ),
                  )
                  .toList(),
              selected: {speed},
              onSelectionChanged: (values) async {
                final next = values.first;
                ref.read(playbackSpeedProvider.notifier).state = next;
                await hive.setPlaybackSpeed(next);
              },
            ),
          ),
          const _SectionHeader(title: 'プライバシー'),
          SwitchListTile(
            title: const Text('シークレット視聴'),
            subtitle: const Text('ONの間は視聴履歴に記録しない'),
            value: secretViewing,
            activeThumbColor: AppTheme.primary,
            onChanged: (value) {
              ref.read(secretViewingProvider.notifier).state = value;
            },
          ),
          SwitchListTile(
            title: const Text('アプリロック'),
            subtitle: const Text('バックグラウンド復帰時に認証'),
            value: appLockEnabled,
            activeThumbColor: AppTheme.primary,
            onChanged: (value) async {
              if (value) {
                final pin = await _promptPin(context);
                if (pin == null || pin.length != 4) {
                  return;
                }
                await AppLockService.instance.savePin(pin);
              }
              await hive.setAppLockEnabled(value);
              ref.read(appLockEnabledProvider.notifier).state = value;
              showAppToast(value ? 'アプリロックを有効にしました' : 'アプリロックをオフにしました');
            },
          ),
          ListTile(
            title: const Text('PINを変更'),
            subtitle: const Text('アプリロック用4桁PIN'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final pin = await _promptPin(context);
              if (pin != null && pin.length == 4) {
                await AppLockService.instance.savePin(pin);
                showAppToast('PINを更新しました');
              }
            },
          ),
          const _SectionHeader(title: 'フィード'),
          SwitchListTile(
            title: const Text('視聴済みを除外'),
            subtitle: const Text('一度最後まで見た作品をフィードに出さない'),
            value: excludeWatched,
            activeThumbColor: AppTheme.primary,
            onChanged: (value) async {
              ref.read(excludeWatchedProvider.notifier).state = value;
              await hive.setExcludeWatchedFromFeed(value);
              reloadAllFeeds(ref);
            },
          ),
          ListTile(
            title: const Text('ジャンルフィルター'),
            subtitle: Text(
              genreCatalog.maybeWhen(
                data: (catalog) =>
                    DmmGenres.labelForIds(selectedGenres, catalog: catalog),
                orElse: () => DmmGenres.labelForIds(selectedGenres),
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showGenreFilterSheet(context),
          ),
          ListTile(
            title: const Text('作品検索'),
            subtitle: const Text('タイトル・女優名で探す'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SearchScreen(),
                ),
              );
            },
          ),
          const _SectionHeader(title: 'データ'),
          ListTile(
            title: const Text('非表示リストをクリア'),
            subtitle: Text(
              '${hive.hiddenContentIds.length + hive.hiddenActressIds.length + hive.hiddenGenreIds.length} 件',
            ),
            trailing: const Icon(Icons.delete_outline),
            onTap: () => _confirmClear(
              context,
              title: '非表示をクリア',
              message: '「興味がない」で非表示にした作品・女優・ジャンルを解除します。',
              onConfirm: () async {
                await hive.clearHiddenContent();
                bumpHiddenContent(ref);
                showAppToast('非表示リストをクリアしました');
              },
            ),
          ),
          ListTile(
            title: const Text('あとで見るをクリア'),
            subtitle: Text('${hive.watchLaterVideos.length} 件'),
            trailing: const Icon(Icons.delete_outline),
            onTap: () => _confirmClear(
              context,
              title: 'あとで見るをクリア',
              message: 'あとで見るリストを空にします。',
              onConfirm: () async {
                await hive.clearWatchLater();
                ref.invalidate(watchLaterProvider);
                showAppToast('あとで見るをクリアしました');
              },
            ),
          ),
          ListTile(
            title: const Text('操作ガイドを再表示'),
            subtitle: const Text('次回ホーム起動時に表示'),
            trailing: const Icon(Icons.touch_app_outlined),
            onTap: () {
              FeedGestureHintSession.shownThisLaunch = false;
              showAppToast('次の起動時に操作ガイドを表示します');
            },
          ),
          ListTile(
            title: const Text('ホームの表示履歴をクリア'),
            subtitle: Text('${hive.homeRecentContentIds.length} 件'),
            trailing: const Icon(Icons.delete_outline),
            onTap: () => _confirmClear(
              context,
              title: 'ホームの表示履歴をクリア',
              message: 'ホームで最近表示した作品の記録を削除します。',
              onConfirm: () async {
                await hive.clearHomeRecentShown();
                showAppToast('ホームの表示履歴をクリアしました');
              },
            ),
          ),
          ListTile(
            title: const Text('視聴履歴をクリア'),
            subtitle: Text('${hive.watchedContentIds.length} 件'),
            trailing: const Icon(Icons.delete_outline),
            onTap: () => _confirmClear(
              context,
              title: '視聴履歴をクリア',
              message: '視聴履歴と視聴済みフラグを削除します。',
              onConfirm: () async {
                await hive.clearWatchHistory();
                ref.invalidate(watchHistoryListProvider);
                reloadAllFeeds(ref);
                showAppToast('視聴履歴をクリアしました');
              },
            ),
          ),
          ListTile(
            title: const Text('お気に入りをクリア'),
            subtitle: Text('${hive.favoriteIds.length} 件'),
            trailing: const Icon(Icons.delete_outline),
            onTap: () => _confirmClear(
              context,
              title: 'お気に入りをクリア',
              message: 'お気に入りをすべて削除します。',
              onConfirm: () async {
                await hive.clearFavorites();
                ref.invalidate(favoritesProvider);
                showAppToast('お気に入りをクリアしました');
              },
            ),
          ),
          const _SectionHeader(title: 'アプリ'),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Center(
              child: AppLogo(
                size: 112,
                borderRadius: 24,
                padding: EdgeInsets.all(8),
              ),
            ),
          ),
          ListTile(
            title: const Text('利用規約'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TermsScreen(),
                ),
              );
            },
          ),
          ListTile(
            title: const Text('アプリ名'),
            subtitle: Text(AppConstants.appDisplayName),
          ),
          ListTile(
            title: const Text('免責事項'),
            subtitle: Text(AppConstants.fanzaDisclaimer),
          ),
          ListTile(
            title: const Text('バージョン'),
            subtitle: Text('${AppConstants.appDisplayName} v1.0.0'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _confirmClear(
    BuildContext context, {
    required String title,
    required String message,
    required Future<void> Function() onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await onConfirm();
    }
  }

  Future<String?> _promptPin(BuildContext context) async {
    final controller = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('4桁PIN'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            counterText: '',
            hintText: '0000',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    return pin;
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: AppFonts.japaneseStyle(
          fontSize: 13,
          color: AppTheme.primary,
        ),
      ),
    );
  }
}
