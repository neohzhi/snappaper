import 'package:intl/intl.dart';

/// "Today, 3:45 PM" / "Yesterday, 9:10 AM" / "Mar 4, 1:20 PM" / "Mar 4, 2025".
String formatDocDate(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  final time = DateFormat.jm().format(d);
  if (diff == 0) return 'Today, $time';
  if (diff == 1) return 'Yesterday, $time';
  if (d.year == now.year) return '${DateFormat('MMM d').format(d)}, $time';
  return DateFormat('MMM d, yyyy').format(d);
}

String pluralPages(int n) => '$n ${n == 1 ? 'page' : 'pages'}';
