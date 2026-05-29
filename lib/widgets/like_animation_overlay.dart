import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class LikeAnimationOverlay extends StatefulWidget {
  const LikeAnimationOverlay({super.key});

  @override
  State<LikeAnimationOverlay> createState() => LikeAnimationOverlayState();
}

class LikeAnimationOverlayState extends State<LikeAnimationOverlay>
    with SingleTickerProviderStateMixin {
  bool _visible = false;
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _visible = false);
      }
    });
  }

  void play() {
    setState(() => _visible = true);
    _controller
      ..reset()
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return const SizedBox.shrink();
    }

    return Center(
      child: Lottie.asset(
        'assets/lottie/like.json',
        controller: _controller,
        width: 200,
        height: 200,
        onLoaded: (composition) {
          _controller.duration = composition.duration;
          _controller.forward(from: 0);
        },
        errorBuilder: (context, error, stackTrace) {
          return const Icon(
            Icons.favorite,
            color: Colors.red,
            size: 120,
          );
        },
      ),
    );
  }
}
