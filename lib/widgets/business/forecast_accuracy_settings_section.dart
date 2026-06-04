import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/forecast_accuracy_service.dart';
import '../../theme/app_theme.dart';

/// Settings-style block for ML forecast accuracy (not a banner).
class ForecastAccuracySettingsSection extends StatelessWidget {
  const ForecastAccuracySettingsSection({
    super.key,
    required this.businessId,
  });

  final String businessId;

  @override
  Widget build(BuildContext context) {
    if (businessId.isEmpty) return const SizedBox.shrink();

    final service = ForecastAccuracyService();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: service.businessMetricsRef(businessId).snapshots(),
      builder: (context, businessSnap) {
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: service.globalMetricsRef().snapshots(),
          builder: (context, globalSnap) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: service.predictionItemsQuery(businessId).snapshots(),
              builder: (context, predictionsSnap) {
                final businessData =
                    businessSnap.hasError ? null : businessSnap.data?.data();
                final globalData =
                    globalSnap.hasError ? null : globalSnap.data?.data();
                final metricsData = businessData ?? globalData;

                double? accuracy;
                Map<String, dynamic> descriptionData = {};

                if (metricsData != null) {
                  accuracy = ForecastAccuracyService.accuracyFromMap(metricsData);
                  descriptionData = metricsData;
                }

                if (accuracy == null && predictionsSnap.hasData) {
                  for (final doc in predictionsSnap.data!.docs) {
                    final data = doc.data();
                    final fromPred =
                        ForecastAccuracyService.accuracyFromPredictionMap(data);
                    if (fromPred != null) {
                      accuracy = fromPred;
                      descriptionData = {
                        'forecastAccuracySource': data['forecastAccuracySource'],
                      };
                      break;
                    }
                  }
                }

                if (accuracy == null) {
                  return const SizedBox.shrink();
                }

                final pct = accuracy.clamp(0, 100).round();
                final description =
                    ForecastAccuracyService.descriptionFor(descriptionData);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FORECAST ACCURACY',
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _ForecastAccuracyInfoRow(
                            icon: Icons.insights_outlined,
                            title: 'Forecast accuracy',
                            value: '$pct%',
                          ),
                          const Divider(
                            height: 1,
                            indent: 56,
                            endIndent: 16,
                            color: AppColors.border,
                          ),
                          _ForecastAccuracyInfoRow(
                            icon: Icons.info_outline,
                            title: 'How this is measured',
                            value: description,
                            multilineValue: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ForecastAccuracyInfoRow extends StatelessWidget {
  const _ForecastAccuracyInfoRow({
    required this.icon,
    required this.title,
    required this.value,
    this.multilineValue = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final bool multilineValue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.dmSans(
                    fontSize: multilineValue ? 13 : 14,
                    fontWeight: multilineValue ? FontWeight.w400 : FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: multilineValue ? 1.35 : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
