import 'package:flutter/material.dart';
import 'package:nukkitok/core/constants/app_constants.dart';
import 'package:nukkitok/core/hive/hive_service.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/screens/home_shell_screen.dart';
import 'package:nukkitok/screens/terms_screen.dart';
import 'package:nukkitok/services/analytics_service.dart';
import 'package:nukkitok/widgets/app_logo.dart';

class AgeGateScreen extends StatefulWidget {
  const AgeGateScreen({super.key});

  @override
  State<AgeGateScreen> createState() => _AgeGateScreenState();
}

class _AgeGateScreenState extends State<AgeGateScreen> {
  bool _ageConfirmed = false;
  bool _termsAccepted = false;

  Future<void> _enterApp() async {
    if (!_ageConfirmed || !_termsAccepted) {
      return;
    }

    await HiveService.instance.acceptAgeGate();
    await AnalyticsService.logAgeGateAccepted();
    if (!mounted) {
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeShellScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canEnter = _ageConfirmed && _termsAccepted;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Center(
                child: AppLogo(
                  size: 168,
                  borderRadius: 32,
                  padding: EdgeInsets.all(10),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                '年齢確認',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: 12),
              Text(
                '本アプリは18歳以上の方を対象としたコンテンツを含みます。',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
              ),
              const SizedBox(height: 32),
              _CheckTile(
                value: _ageConfirmed,
                title: '私は18歳以上です',
                onChanged: (v) => setState(() => _ageConfirmed = v ?? false),
              ),
              const SizedBox(height: 12),
              _CheckTile(
                value: _termsAccepted,
                title: '利用規約に同意します',
                subtitle: AppConstants.fanzaDisclaimer,
                trailing: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TermsScreen(),
                      ),
                    );
                  },
                  child: const Text('全文を読む'),
                ),
                onChanged: (v) => setState(() => _termsAccepted = v ?? false),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: canEnter ? _enterApp : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  disabledBackgroundColor: AppTheme.surface,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  '入場する',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text(
                  '18歳未満の方は閉じる',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  const _CheckTile({
    required this.value,
    required this.title,
    required this.onChanged,
    this.subtitle,
    this.trailing,
  });

  final bool value;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: CheckboxListTile(
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primary,
        title: Text(
          title,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall,
              )
            : null,
        controlAffinity: ListTileControlAffinity.leading,
        secondary: trailing,
      ),
    );
  }
}
