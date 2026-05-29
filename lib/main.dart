import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nukkitok/app.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/services/analytics_service.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await HiveService.instance.init();
  await AnalyticsService.init();

  if (HiveService.instance.startWithSound) {
    await HiveService.instance.setMuted(false);
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  FlutterNativeSplash.remove();

  runApp(
    const ProviderScope(
      child: NukkitokApp(),
    ),
  );
}
