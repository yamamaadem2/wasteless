import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/business_catalog_provider.dart';
import '../../widgets/insights_icon_no_stars.dart';

// Design tokens (mirrors business_home.dart / business_dashboard.dart)
const _kPrimary = Color(0xFF519A66);
const _kLightGreen = Color(0xFFE8F5E9);
const _kDarkText = Color(0xFF1F2937);
const _kMediumGray = Color(0xFF6B7280);
const _kBorderGray = Color(0xFFE5E7EB);
const _kWhite = Color(0xFFFFFFFF);
const _kBg = Color(0xFFF9FAFB);
const _kOrange = Color(0xFFF59E0B);
const _kOrangeLight = Color(0xFFFEF3C7);
const _kRed = Color(0xFFEF4444);
const _kRedLight = Color(0xFFFEE2E2);

/// Vertex-backed production recommendations for the signed-in business.
class PredictionsScreen extends StatelessWidget {
  const PredictionsScreen({super.key});

  static const cardUpdatedLabel = 'Updated daily at 6:00 AM';

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: _kBg,
      body: uid.isEmpty
          ? _buildScrollBody(
              context: context,
              child: _signedOutBody(context),
            )
          : _PredictionsBody(uid: uid),
    );
  }

  Widget _signedOutBody(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            'Sign in as a business to see production recommendations.',
            style: GoogleFonts.roboto(
              fontSize: 12,
              color: _kMediumGray.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  static List<String> _headerSubtitles(int? itemCount) {
    if (itemCount == 0) {
      return ['Collecting sales data for recommendations'];
    }
    return const [];
  }

  static Widget _buildScrollBody({
    required BuildContext context,
    required Widget child,
    int? itemCount,
  }) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: _PredictionsHeader(
                subtitles: _headerSubtitles(itemCount),
              ),
            ),
          ),
        ),
        child,
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ],
    );
  }

  /// e.g. "Recommended for Tuesday, May 27" from Firestore [predictedFor] (usually tomorrow).
  static String recommendedForLine(String? predictedForYmd) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final target = _parseYmd(predictedForYmd) ??
        DateTime.now().add(const Duration(days: 1));

    return 'Recommended for ${days[target.weekday - 1]}, ${months[target.month - 1]} ${target.day}';
  }

  static DateTime? _parseYmd(String? ymd) {
    if (ymd == null || ymd.length < 10) return null;
    final y = int.tryParse(ymd.substring(0, 4));
    final m = int.tryParse(ymd.substring(5, 7));
    final d = int.tryParse(ymd.substring(8, 10));
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }
}

class _PredictionsBody extends StatefulWidget {
  const _PredictionsBody({required this.uid});

  final String uid;

  @override
  State<_PredictionsBody> createState() => _PredictionsBodyState();
}

class _PredictionsBodyState extends State<_PredictionsBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BusinessCatalogProvider>().streamCatalogItems(widget.uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<BusinessCatalogProvider>();
    final catalogIds = catalog.items.map((i) => i.id).toSet();

    final itemsRef = FirebaseFirestore.instance
        .collection('ml_predictions')
        .doc(widget.uid)
        .collection('items');

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: itemsRef.snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return PredictionsScreen._buildScrollBody(
            context: context,
            child: const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: _kPrimary),
              ),
            ),
          );
        }

        if (snap.hasError) {
          return PredictionsScreen._buildScrollBody(
            context: context,
            child: SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Text(
                    'Could not load predictions.',
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      color: _kMediumGray.withValues(alpha: 0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }

        final allDocs = snap.data?.docs ?? [];
        final docs = catalogIds.isEmpty
            ? allDocs
            : allDocs.where((d) => catalogIds.contains(d.id)).toList();

        if (docs.isEmpty) {
          return PredictionsScreen._buildScrollBody(
            context: context,
            itemCount: 0,
            child: SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(),
            ),
          );
        }

        final lowCount = docs
            .where((d) => (d.data()['confidence'] as String? ?? '') == 'low')
            .length;
        final showLearningBanner = lowCount > docs.length / 2;

        return PredictionsScreen._buildScrollBody(
          context: context,
          itemCount: docs.length,
          child: SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (showLearningBanner) ...[
                  _LearningBanner(),
                  const SizedBox(height: 16),
                ],
                ...docs.map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PredictionCard(
                      docId: d.id,
                      data: d.data(),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class _PredictionsHeader extends StatelessWidget {
  const _PredictionsHeader({this.subtitles = const []});

  final List<String> subtitles;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: _kPrimary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _kPrimary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Production Recommendation',
            style: GoogleFonts.dmSans(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _kWhite,
            ),
          ),
          for (final line in subtitles) ...[
            const SizedBox(height: 4),
            Text(
              line,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: _kWhite.withValues(alpha: 0.85),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LearningBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _kOrangeLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kOrange.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline, color: _kOrange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your predictions are still learning. Keep logging daily production to improve accuracy.',
              style: GoogleFonts.roboto(
                fontSize: 13,
                color: _kMediumGray,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          InsightsIconNoStars(
            size: 56,
            outlined: true,
            color: _kMediumGray.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 16),
          Text(
            'Predictions coming soon',
            style: GoogleFonts.roboto(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _kMediumGray,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            "We're collecting your sales data. Recommendations will appear here within a few weeks.",
            style: GoogleFonts.roboto(
              fontSize: 12,
              color: _kMediumGray.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PredictionCard extends StatelessWidget {
  const _PredictionCard({
    required this.docId,
    required this.data,
  });

  final String docId;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final name = (data['itemName'] as String?)?.trim().isNotEmpty == true
        ? data['itemName'] as String
        : docId;
    final qty = data['recommendedQuantity'];
    final recommended = qty is int ? qty : int.tryParse('$qty') ?? 0;
    final confidence = (data['confidence'] as String? ?? 'low').toLowerCase();
    final recommendedFor = PredictionsScreen.recommendedForLine(
      data['predictedFor'] as String?,
    );

    return Container(
      decoration: BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorderGray),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: GoogleFonts.roboto(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _kDarkText,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _ConfidenceBadge(confidence: confidence),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: _kBorderGray),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$recommended',
                  style: GoogleFonts.roboto(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: _kPrimary,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'units to produce',
                      style: GoogleFonts.roboto(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _kMediumGray,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              recommendedFor,
              style: GoogleFonts.roboto(fontSize: 12, color: _kMediumGray),
            ),
            const SizedBox(height: 4),
            Text(
              PredictionsScreen.cardUpdatedLabel,
              style: GoogleFonts.roboto(fontSize: 11, color: _kMediumGray),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceBadge extends StatelessWidget {
  const _ConfidenceBadge({required this.confidence});

  final String confidence;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;
    switch (confidence) {
      case 'high':
        bg = _kLightGreen;
        fg = _kPrimary;
        label = 'High confidence';
        break;
      case 'medium':
        bg = _kOrangeLight;
        fg = _kOrange;
        label = 'Medium confidence';
        break;
      default:
        bg = _kRedLight;
        fg = _kRed;
        label = 'Still learning';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: GoogleFonts.roboto(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: fg,
        ),
      ),
    );
  }
}
