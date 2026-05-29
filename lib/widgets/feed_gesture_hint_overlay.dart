import 'package:flutter/material.dart';
import 'package:nukkitok/core/constants/app_constants.dart';

/// アプリ起動中にホームヒントを1回だけ出すためのセッション状態
class FeedGestureHintSession {
  FeedGestureHintSession._();

  static bool shownThisLaunch = false;
}

/// ホーム初回表示時の操作ヒント（タップ透過・約5秒でフェードアウト）
class FeedGestureHintOverlay extends StatefulWidget {
  const FeedGestureHintOverlay({
    super.key,
    required this.onDismissed,
  });

  final VoidCallback onDismissed;

  @override
  State<FeedGestureHintOverlay> createState() => _FeedGestureHintOverlayState();
}

class _FeedGestureHintOverlayState extends State<FeedGestureHintOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final AnimationController _motionController;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: AppConstants.homeGestureHintDuration,
    );
    _motionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _opacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0, end: 0.42),
        weight: 12,
      ),
      TweenSequenceItem(
        tween: ConstantTween(0.42),
        weight: 58,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.42, end: 0),
        weight: 30,
      ),
    ]).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _fadeController.forward().whenComplete(() {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([_opacity, _motionController]),
        builder: (context, _) {
          final bob = (_motionController.value - 0.5) * 16;
          return Opacity(
            opacity: _opacity.value,
            child: Stack(
              children: [
                Positioned(
                  left: 24,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(0, bob),
                      child: const _HintColumn(
                        icon: Icons.replay_10,
                        label: 'ダブルタップ',
                        sublabel: '巻き戻し',
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 24,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(0, bob),
                      child: const _HintColumn(
                        icon: Icons.forward_10,
                        label: 'ダブルタップ',
                        sublabel: '早送り',
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(0, bob),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.keyboard_arrow_up,
                            color: Colors.white,
                            size: 36,
                          ),
                          SizedBox(height: 4),
                          Text(
                            '上下スワイプ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '動画切替',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          SizedBox(height: 4),
                          Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.white,
                            size: 36,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HintColumn extends StatelessWidget {
  const _HintColumn({
    required this.icon,
    required this.label,
    required this.sublabel,
  });

  final IconData icon;
  final String label;
  final String sublabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 40),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          sublabel,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
