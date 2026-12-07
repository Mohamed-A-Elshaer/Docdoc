import 'package:intl/intl.dart';

String formatNotificationDayLabel(DateTime createdAt) {
  final local = createdAt.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(local.year, local.month, local.day);
  if (date == today) return 'Today';
  if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return DateFormat('d MMM').format(local);
}

String formatNotificationAge(DateTime createdAt) {
  final diff = DateTime.now().difference(createdAt.toLocal());
  if (diff.inSeconds < 60) {
    final seconds = diff.inSeconds < 1 ? 1 : diff.inSeconds;
    return '${seconds}s';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes}m';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours}h';
  }
  final days = diff.inDays < 1 ? 1 : diff.inDays;
  return '${days}d';
}
