import 'package:intl/intl.dart';

String formatReleaseDate(DateTime date) {
  return DateFormat('yyyy/MM/dd').format(date);
}

String formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inDays == 0) {
    return '今日';
  }
  if (diff.inDays == 1) {
    return '昨日';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays}日前';
  }
  return formatReleaseDate(date);
}
