import 'package:flutter/material.dart';

/// Satoshi（欧文）+ Noto Sans JP（日本語）
class AppFonts {
  AppFonts._();

  static const String satoshi = 'Satoshi';
  static const String notoSansJp = 'NotoSansJP';

  static TextStyle satoshiStyle({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontFamily: satoshi,
      fontFamilyFallback: const [notoSansJp],
      fontWeight: fontWeight,
      fontSize: fontSize,
      color: color,
      height: height,
    );
  }

  static TextStyle japaneseStyle({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w900,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontFamily: notoSansJp,
      fontFamilyFallback: const [satoshi],
      fontWeight: fontWeight,
      fontSize: fontSize,
      color: color,
      height: height,
    );
  }
}
