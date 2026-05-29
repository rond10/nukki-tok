import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/providers/ux_providers.dart';
import 'package:nukkitok/providers/video_providers.dart';
import 'package:nukkitok/screens/age_gate_screen.dart';
import 'package:nukkitok/screens/app_lock_screen.dart';
import 'package:nukkitok/screens/favorites_screen.dart';
import 'package:nukkitok/screens/history_screen.dart';
import 'package:nukkitok/screens/main_swipe_screen.dart';
import 'package:nukkitok/screens/settings_screen.dart';
import 'package:nukkitok/services/analytics_service.dart';
import 'package:nukkitok/utils/fullscreen_utils.dart';

class HomeShellScreen extends ConsumerStatefulWidget {
  const HomeShellScreen({super.key});

  @override
  ConsumerState<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends ConsumerState<HomeShellScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _needsAppLock = false;
  bool _showingAppLock = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentIndex = ref.read(homeShellTabProvider);
  }

  Future<void> _exitLandscapeIfNeeded() async {
    if (!ref.read(landscapeModeProvider)) {
      return;
    }
    await FullscreenUtils.exitToPortrait();
    ref.read(landscapeModeProvider.notifier).state = false;
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return const MainSwipeScreen(
          key: PageStorageKey<String>('feed_home'),
          tab: FeedTab.home,
        );
      case 1:
        return const MainSwipeScreen(
          key: PageStorageKey<String>('feed_new_release'),
          tab: FeedTab.newRelease,
        );
      case 2:
        return const MainSwipeScreen(
          key: PageStorageKey<String>('feed_popular'),
          tab: FeedTab.popular,
        );
      case 3:
        return const FavoritesScreen();
      case 4:
        return const HistoryScreen();
      case 5:
        return const SettingsScreen();
      default:
        return const MainSwipeScreen(
          key: PageStorageKey<String>('feed_home'),
          tab: FeedTab.home,
        );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FullscreenUtils.exitToPortrait();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _needsAppLock = true;
    } else if (state == AppLifecycleState.resumed) {
      _presentAppLockIfNeeded();
    }
  }

  Future<void> _presentAppLockIfNeeded() async {
    if (!mounted ||
        _showingAppLock ||
        !_needsAppLock ||
        !HiveService.instance.appLockEnabled) {
      return;
    }
    _showingAppLock = true;
    final unlocked = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => const AppLockScreen(),
      ),
    );
    _showingAppLock = false;
    if (!mounted) {
      return;
    }
    _needsAppLock = unlocked != true;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(homeShellTabProvider, (previous, next) {
      if (next == _currentIndex || !mounted) {
        return;
      }
      setState(() => _currentIndex = next);
    });

    final landscapeMode = ref.watch(landscapeModeProvider);
    final controlsVisible = ref.watch(feedControlsVisibleProvider);
    final showBottomNav = !landscapeMode || controlsVisible;

    return PopScope(
      canPop: !landscapeMode,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || !landscapeMode) {
          return;
        }
        await _exitLandscapeIfNeeded();
      },
      child: Scaffold(
        body: _buildBody(),
        bottomNavigationBar:
            showBottomNav ? _buildBottomNav(compact: landscapeMode) : null,
      ),
    );
  }

  bool get _isFeedTabIndex =>
      _currentIndex == 0 || _currentIndex == 1 || _currentIndex == 2;

  Future<void> _onNavTap(int index) async {
    final switchingFeedTabs =
        (index == 0 || index == 1 || index == 2) && _isFeedTabIndex;
    if (!switchingFeedTabs) {
      await _exitLandscapeIfNeeded();
    }

    ref.read(feedDetailOpenProvider.notifier).state = false;
    ref.read(feedControlsVisibleProvider.notifier).state = false;
    ref.read(homeShellTabProvider.notifier).state = index;
    ref.read(visibleFeedTabProvider.notifier).state = switch (index) {
      0 => FeedTab.home,
      1 => FeedTab.newRelease,
      2 => FeedTab.popular,
      _ => null,
    };
    if (index == 0 && _currentIndex != 0) {
      ref.read(videoFeedProvider(FeedTab.home).notifier).loadInitial();
    }
    setState(() => _currentIndex = index);
    AnalyticsService.logTabSelected(_tabNameForIndex(index));
  }

  String _tabNameForIndex(int index) => switch (index) {
        0 => 'home',
        1 => 'new_release',
        2 => 'popular',
        3 => 'library',
        4 => 'history',
        5 => 'settings',
        _ => 'unknown',
      };

  Widget _buildBottomNav({required bool compact}) {
    if (compact) {
      return Material(
        color: Theme.of(context).bottomNavigationBarTheme.backgroundColor ??
            Theme.of(context).colorScheme.surface,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                _CompactNavItem(
                  index: 0,
                  currentIndex: _currentIndex,
                  outlinedIcon: Icons.home_outlined,
                  filledIcon: Icons.home,
                  onTap: () => _onNavTap(0),
                ),
                _CompactNavItem(
                  index: 1,
                  currentIndex: _currentIndex,
                  outlinedIcon: Icons.fiber_new_outlined,
                  filledIcon: Icons.fiber_new,
                  onTap: () => _onNavTap(1),
                ),
                _CompactNavItem(
                  index: 2,
                  currentIndex: _currentIndex,
                  outlinedIcon: Icons.trending_up_outlined,
                  filledIcon: Icons.trending_up,
                  onTap: () => _onNavTap(2),
                ),
                _CompactNavItem(
                  index: 3,
                  currentIndex: _currentIndex,
                  outlinedIcon: Icons.favorite_border,
                  filledIcon: Icons.favorite,
                  onTap: () => _onNavTap(3),
                ),
                _CompactNavItem(
                  index: 4,
                  currentIndex: _currentIndex,
                  outlinedIcon: Icons.history,
                  filledIcon: Icons.history,
                  onTap: () => _onNavTap(4),
                ),
                _CompactNavItem(
                  index: 5,
                  currentIndex: _currentIndex,
                  outlinedIcon: Icons.settings_outlined,
                  filledIcon: Icons.settings,
                  onTap: () => _onNavTap(5),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return BottomNavigationBar(
      currentIndex: _currentIndex,
      type: BottomNavigationBarType.fixed,
      onTap: _onNavTap,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'ホーム',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.fiber_new_outlined),
          activeIcon: Icon(Icons.fiber_new),
          label: '新着',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.trending_up_outlined),
          activeIcon: Icon(Icons.trending_up),
          label: '人気',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.favorite_border),
          activeIcon: Icon(Icons.favorite),
          label: 'お気に入り',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.history),
          label: '履歴',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings_outlined),
          activeIcon: Icon(Icons.settings),
          label: '設定',
        ),
      ],
    );
  }
}

class _CompactNavItem extends StatelessWidget {
  const _CompactNavItem({
    required this.index,
    required this.currentIndex,
    required this.outlinedIcon,
    required this.filledIcon,
    required this.onTap,
  });

  final int index;
  final int currentIndex;
  final IconData outlinedIcon;
  final IconData filledIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = index == currentIndex;
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Icon(
            selected ? filledIcon : outlinedIcon,
            size: 22,
            color: color,
          ),
        ),
      ),
    );
  }
}

class AppBootstrap extends ConsumerWidget {
  const AppBootstrap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accepted = ref.watch(ageGateProvider);

    if (accepted) {
      return const HomeShellScreen();
    }

    return const AgeGateScreen();
  }
}
