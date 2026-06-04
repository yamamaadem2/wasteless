import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Visual tokens for the business surplus hub and bottom sheets (aligned with Home).
abstract final class SurplusHubTokens {
  static const Color pageBackground = Color(0xFFF5F5F5);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color titleText = Color(0xFF1A1A1A);
  static const Color inputBorder = Color(0xFFE0E0E0);
  static const Color mediumGray = Color(0xFF6B7280);

  static Color get primary => AppColors.primary;

  static const List<String> categories = [
    'Bakery',
    'Produce',
    'Dairy',
    'Prepared Food',
    'Other',
  ];

  static const List<String> units = [
    'items',
    'kg',
    'loaves',
    'portions',
  ];

  static BoxShadow get cardShadow => BoxShadow(
        color: Colors.black.withValues(alpha: 0.08),
        blurRadius: 8,
        offset: const Offset(0, 2),
      );
}

String formatTimeAmPm(TimeOfDay t) {
  final hour24 = t.hour;
  final minute = t.minute;
  final period = hour24 < 12 ? 'AM' : 'PM';
  var h = hour24 % 12;
  if (h == 0) h = 12;
  final mm = minute.toString().padLeft(2, '0');
  return '$h:$mm $period';
}

DateTime combineToday(TimeOfDay t) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day, t.hour, t.minute);
}
