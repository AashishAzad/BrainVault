import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  /// e.g. "Mar 25, 2025"
  static String formatDate(DateTime date) {
    return DateFormat('MMM d, y').format(date);
  }

  /// e.g. "March 25, 2025"
  static String formatDateLong(DateTime date) {
    return DateFormat('MMMM d, y').format(date);
  }

  /// e.g. "Mar 25"
  static String formatShort(DateTime date) {
    return DateFormat('MMM d').format(date);
  }

  /// e.g. "2 hours ago", "just now", "yesterday"
  static String timeAgo(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
    return '${(diff.inDays / 365).floor()}y ago';
  }

  /// e.g. "10:30 AM"
  static String formatTime(DateTime date) {
    return DateFormat('h:mm a').format(date);
  }

  /// e.g. "Today", "Yesterday", or "Mar 25"
  static String formatSmart(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateDay = DateTime(date.year, date.month, date.day);
    final diff = today.difference(dateDay).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return DateFormat('EEEE').format(date); // "Monday"
    return formatShort(date);
  }
}