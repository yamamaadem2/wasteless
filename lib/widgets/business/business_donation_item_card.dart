import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/donation.dart';
import '../../providers/business_catalog_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../item_image_thumbnail.dart';

/// Business-facing card for a surplus donation item the business posted.
class BusinessDonationItemCard extends StatelessWidget {
  final Donation donation;
  final String? imageUrl;

  const BusinessDonationItemCard({
    super.key,
    required this.donation,
    this.imageUrl,
  });

  static const _green = Color(0xFF519A66);
  static const _dark = Color(0xFF1F2937);
  static const _gray = Color(0xFF6B7280);
  static const _border = Color(0xFFE5E7EB);
  static const _lightGreen = Color(0xFFE8F5E9);

  static String _statusLabel(DonationStatus s) {
    switch (s) {
      case DonationStatus.available:
        return 'Available';
      case DonationStatus.pending:
        return 'Pending';
      case DonationStatus.accepted:
        return 'Accepted';
      case DonationStatus.rejected:
        return 'Rejected';
      case DonationStatus.readyForPickup:
        return 'Ready';
      case DonationStatus.completed:
        return 'Completed';
      case DonationStatus.cancelled:
        return 'Cancelled';
    }
  }

  static Color _statusColor(DonationStatus s) {
    switch (s) {
      case DonationStatus.available:
      case DonationStatus.accepted:
        return _green;
      case DonationStatus.pending:
        return const Color(0xFFD97706);
      case DonationStatus.rejected:
      case DonationStatus.cancelled:
        return const Color(0xFFDC2626);
      case DonationStatus.readyForPickup:
      case DonationStatus.completed:
        return const Color(0xFF2563EB);
    }
  }

  static Color _statusBg(DonationStatus s) {
    switch (s) {
      case DonationStatus.available:
      case DonationStatus.accepted:
        return _lightGreen;
      case DonationStatus.pending:
        return const Color(0xFFFEF3C7);
      case DonationStatus.rejected:
      case DonationStatus.cancelled:
        return const Color(0xFFFEE2E2);
      case DonationStatus.readyForPickup:
      case DonationStatus.completed:
        return const Color(0xFFEFF6FF);
    }
  }

  String? _resolveImageUrl(BuildContext context) {
    if (imageUrl != null && imageUrl!.trim().isNotEmpty) return imageUrl;
    final surplus = context.watch<SurplusItemProvider>();
    final catalog = context.watch<BusinessCatalogProvider>();
    return donation.resolveImageUrl(
      surplusItems: surplus.items.map((s) => (id: s.id, imageUrl: s.imageUrl)),
      catalogItems: catalog.items.map((c) => (id: c.id, imageUrl: c.imageUrl)),
    );
  }

  String _subtitle() {
    if (donation.charityName != null && donation.charityName!.trim().isNotEmpty) {
      return 'Qty ${donation.quantity} · ${donation.charityName!.trim()}';
    }
    return 'Qty ${donation.quantity}';
  }

  @override
  Widget build(BuildContext context) {
    final s = donation.status;
    final resolvedImage = _resolveImageUrl(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ItemImageThumbnail(
              imageUrl: resolvedImage,
              size: 48,
              borderRadius: 8,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    donation.itemName,
                    style: GoogleFonts.roboto(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _dark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _subtitle(),
                    style: GoogleFonts.roboto(fontSize: 12, color: _gray),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: _statusBg(s),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _statusLabel(s),
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _statusColor(s),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
