import 'package:fluttertoast/fluttertoast.dart';
import 'package:nukkitok/core/theme/app_theme.dart';

void showAppToast(String message) {
  Fluttertoast.showToast(
    msg: message,
    toastLength: Toast.LENGTH_SHORT,
    gravity: ToastGravity.CENTER,
    backgroundColor: AppTheme.surface,
    textColor: AppTheme.textPrimary,
    fontSize: 14,
  );
}
