import 'package:flutter/material.dart';
import 'package:nukkitok/core/theme/app_theme.dart';
import 'package:nukkitok/services/app_lock_service.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final TextEditingController _pinController = TextEditingController();
  bool _requiresPin = false;
  bool _authenticating = true;
  bool _submittingPin = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startUnlockFlow();
    });
  }

  Future<void> _startUnlockFlow() async {
    final biometricOk = await AppLockService.instance.authenticate(
      reason: 'アプリを開くには認証してください',
    );
    if (!mounted) {
      return;
    }
    if (biometricOk) {
      Navigator.of(context).pop(true);
      return;
    }

    final hasPin = await AppLockService.instance.hasPin();
    if (!mounted) {
      return;
    }
    setState(() {
      _requiresPin = hasPin;
      _authenticating = false;
      _errorText = hasPin ? null : 'PINが未設定です。設定からPINを登録してください。';
    });
  }

  Future<void> _submitPin() async {
    if (_submittingPin) {
      return;
    }
    final pin = _pinController.text.trim();
    if (pin.length != 4) {
      setState(() => _errorText = '4桁のPINを入力してください');
      return;
    }

    setState(() {
      _submittingPin = true;
      _errorText = null;
    });
    final ok = await AppLockService.instance.verifyPin(pin);
    if (!mounted) {
      return;
    }
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _submittingPin = false;
      _errorText = 'PINが違います';
      _pinController.clear();
    });
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline,
                    color: Colors.white,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'ロック解除',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '認証して続行してください',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 20),
                  if (_authenticating)
                    const CircularProgressIndicator(color: AppTheme.primary)
                  else if (_requiresPin) ...[
                    TextField(
                      controller: _pinController,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: '4桁のPIN',
                        hintStyle: TextStyle(color: Colors.white38),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.white38),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.primary),
                        ),
                      ),
                      onSubmitted: (_) => _submitPin(),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submittingPin ? null : _submitPin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: _submittingPin
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('PINで解除'),
                      ),
                    ),
                  ],
                  if (_errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _errorText!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
