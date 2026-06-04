import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import 'customer_explore_header_date.dart';

/// Green header shared by explore, cart, orders, and settings.
class CustomerGreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool subtitleIsDate;

  const CustomerGreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.subtitleIsDate = false,
  });

  factory CustomerGreenHeader.withDate({
    Key? key,
    required String title,
    required DateTime date,
  }) {
    return CustomerGreenHeader(
      key: key,
      title: title,
      subtitle: formatCustomerExploreHeaderDate(date),
      subtitleIsDate: true,
    );
  }

  static TextStyle get _titleStyle => GoogleFonts.dmSans(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      );

  static TextStyle get _subtitleStyle => GoogleFonts.dmSans(
        fontSize: 13,
        color: Colors.white.withValues(alpha: 0.85),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ?leading,
            if (leading != null && subtitle != null) const SizedBox(width: 16),
            Expanded(
              child: subtitle == null
                  ? Text(
                      title,
                      style: _titleStyle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: _titleStyle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: subtitleIsDate
                              ? _subtitleStyle
                              : GoogleFonts.dmSans(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
