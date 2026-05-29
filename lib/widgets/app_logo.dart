import 'package:flutter/material.dart';
import 'package:nukkitok/core/constants/app_constants.dart';

/// 公式ロゴ（assets/images/app_logo.png）
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 160,
    this.borderRadius = 24,
    this.semanticsLabel = AppConstants.appDisplayName,
    this.fit = BoxFit.contain,
    this.padding = EdgeInsets.zero,
  });

  final double size;
  final double borderRadius;
  final String semanticsLabel;
  final BoxFit fit;
  final EdgeInsets padding;

  static const assetPath = 'assets/images/app_logo.png';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Padding(
          padding: padding,
          child: Image.asset(
            assetPath,
            width: size,
            height: size,
            fit: fit,
            errorBuilder: (_, __, ___) => Icon(
              Icons.play_circle_fill,
              size: size * 0.6,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}
