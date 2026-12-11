import 'package:intl/intl.dart';

String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inSeconds < 60) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w';
  return DateFormat('d MMM').format(date);
}

String fullDate(DateTime date) => DateFormat('EEE, d MMM yyyy').format(date);
String shortDate(DateTime date) => DateFormat('d MMM').format(date);
String dayName(DateTime date) => DateFormat('EEE').format(date);
String dayNumber(DateTime date) => DateFormat('d').format(date);
String monthShort(DateTime date) => DateFormat('MMM').format(date);
String clockTime(DateTime date) => DateFormat('HH:mm').format(date);
String chatTime(DateTime date) {
  final now = DateTime.now();
  if (now.difference(date).inDays == 0) return DateFormat('HH:mm').format(date);
  return DateFormat('d MMM, HH:mm').format(date);
}

String money(double amount, {String currency = 'ETB'}) {
  if (amount <= 0) return 'Free';
  return '$currency ${NumberFormat('#,##0').format(amount)}';
}

String compactCount(int value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
  return '$value';
}
