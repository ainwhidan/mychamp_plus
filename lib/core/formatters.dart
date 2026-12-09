import 'package:flutter/material.dart';

class Fmt {
  Fmt._();

  static const List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  /// 03 November 2026
  static String date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}';

  /// 3 November 2026
  static String dateShort(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  /// 8:00 PM
  static String time(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  static String timeOfDay(TimeOfDay t) =>
      time(DateTime(2000, 1, 1, t.hour, t.minute));

  static String money(double value) => 'RM ${value.toStringAsFixed(2)}';

  /// 03
  static String day(DateTime d) => d.day.toString().padLeft(2, '0');

  /// NOV
  static String monthShort(DateTime d) =>
      _months[d.month - 1].substring(0, 3).toUpperCase();

  /// 29 Oct 2026
  static String dateCompact(DateTime d) =>
      '${d.day} ${_months[d.month - 1].substring(0, 3)} ${d.year}';

  /// Just now, 5 min ago, 3 h ago, Yesterday, atau 29 Oct 2026
  static String timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    return dateCompact(d);
  }

  /// Semester UPSI ikut bulan semasa. Sem 1: Sep hingga Feb, Sem 2: Mac hingga Ogos.
  static String currentSemester([DateTime? now]) {
    final d = now ?? DateTime.now();
    if (d.month >= 9) return 'Semester 1 ${d.year}/${d.year + 1}';
    if (d.month <= 2) return 'Semester 1 ${d.year - 1}/${d.year}';
    return 'Semester 2 ${d.year - 1}/${d.year}';
  }
}