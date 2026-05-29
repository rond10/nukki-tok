import 'package:flutter/material.dart';
import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/screens/home_shell_screen.dart';

class NukkitokApp extends StatelessWidget {
  const NukkitokApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appDisplayName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: const AppBootstrap(),
    );
  }
}
