import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// Opens a time picker styled to match the Wasteless app theme (12-hour AM/PM).
Future<TimeOfDay?> showAppTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) {
  return showTimePicker(
    context: context,
    initialTime: initialTime,
    initialEntryMode: TimePickerEntryMode.dial,
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: AppColors.textPrimary,
            surface: AppColors.surface,
          ),
          timePickerTheme: TimePickerThemeData(
            backgroundColor: AppColors.surface,
            hourMinuteColor: AppColors.inputFill,
            hourMinuteTextColor: AppColors.textPrimary,
            dayPeriodColor: AppColors.inputFill,
            dayPeriodTextColor: AppColors.textPrimary,
            dialHandColor: AppColors.primary,
            dialBackgroundColor: AppColors.inputFill,
            dialTextColor: AppColors.textPrimary,
            entryModeIconColor: AppColors.textSecondary,
            hourMinuteTextStyle: GoogleFonts.dmSans(
              fontSize: 52,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            dayPeriodTextStyle: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            helpTextStyle: GoogleFonts.dmSans(
              fontSize: 0,
              height: 0,
              color: Colors.transparent,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              textStyle: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        ),
      );
    },
  );
}
