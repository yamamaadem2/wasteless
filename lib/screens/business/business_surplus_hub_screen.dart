import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/donation.dart';
import '../../models/surplus_item.dart';
import '../../providers/business_catalog_provider.dart';
import '../../providers/donation_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../../widgets/business/surplus_hub_tokens.dart';
import '../../widgets/item_image_thumbnail.dart';

/// Surplus hub: two stacked sections (Items for Sale + Items for Donation).
/// dashboard style — gray page background, white shadowed cards, green accent.
class BusinessSurplusHubScreen extends StatefulWidget {
  final String businessId;

  const BusinessSurplusHubScreen({super.key, required this.businessId});

  @override
  State<BusinessSurplusHubScreen> createState() =>
      _BusinessSurplusHubScreenState();
}

class _BusinessSurplusHubScreenState extends State<BusinessSurplusHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.businessId.isEmpty) return;
      context.read<SurplusItemProvider>().streamBusinessSurplusItems(
            widget.businessId,
          );
      context.read<DonationProvider>().streamBusinessDonations(
            widget.businessId,
          );
      context.read<BusinessCatalogProvider>().streamCatalogItems(
            widget.businessId,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final surplusProv = context.watch<SurplusItemProvider>();
    final donationProv = context.watch<DonationProvider>();
    final catalogProv = context.watch<BusinessCatalogProvider>();

    final surplusImageLookup = surplusProv.items
        .map((s) => (id: s.id, imageUrl: s.imageUrl))
        .toList();
    final catalogImageLookup = catalogProv.items
        .map((c) => (id: c.id, imageUrl: c.imageUrl))
        .toList();

    final allSaleListings = surplusProv.items
        .where(
          (i) =>
              i.businessId == widget.businessId && i.listingType == 'sale',
        )
        .toList()
      ..sort((a, b) {
        final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return tb.compareTo(ta);
      });

    final allDonations = donationProv
        .getDonationsByBusiness(widget.businessId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ColoredBox(
      color: SurplusHubTokens.pageBackground,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _SectionTitleRow(
              icon: Icons.receipt_long_outlined,
              title: 'Items for Sale',
              count: allSaleListings.length,
            ),
          ),
          if (surplusProv.error != null && allSaleListings.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: _ErrorBanner(text: surplusProv.error!),
              ),
            ),
          if (surplusProv.isLoading && allSaleListings.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(
                    color: SurplusHubTokens.primary,
                  ),
                ),
              ),
            )
          else if (allSaleListings.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: _HubEmptyCard(
                  icon: Icons.receipt_outlined,
                  title: 'No items for sale today',
                  subtitle:
                      "Today's sale items will appear here in real time.",
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: _HubContentCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < allSaleListings.length; i++) ...[
                        _ListingItemRow(item: allSaleListings[i]),
                        if (i < allSaleListings.length - 1)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                      ],
                    ],
                  ),
                ),
              ),
            ),

          SliverToBoxAdapter(
            child: _SectionTitleRow(
              icon: Icons.volunteer_activism_outlined,
              title: 'Items for Donation',
              count: allDonations.length,
            ),
          ),
          if (donationProv.isLoading && allDonations.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: CircularProgressIndicator(
                    color: SurplusHubTokens.primary,
                  ),
                ),
              ),
            )
          else if (allDonations.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: _HubEmptyCard(
                  icon: Icons.volunteer_activism_outlined,
                  title: 'No items for donation today',
                  subtitle:
                      "Today's surplus donation items will appear here.",
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: _HubContentCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < allDonations.length; i++) ...[
                        _DonationItemRow(
                          donation: allDonations[i],
                          imageUrl: allDonations[i].resolveImageUrl(
                            surplusItems: surplusImageLookup,
                            catalogItems: catalogImageLookup,
                          ),
                        ),
                        if (i < allDonations.length - 1)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                      ],
                    ],
                  ),
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _SectionTitleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;

  const _SectionTitleRow({
    required this.icon,
    required this.title,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: SurplusHubTokens.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.roboto(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: SurplusHubTokens.titleText,
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: SurplusHubTokens.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HubEmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _HubEmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: SurplusHubTokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [SurplusHubTokens.cardShadow],
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: const Color(0xFF6B7280).withValues(alpha: 0.35)),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.roboto(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.roboto(
              fontSize: 12,
              color: const Color(0xFF6B7280).withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubContentCard extends StatelessWidget {
  final Widget child;

  const _HubContentCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: SurplusHubTokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [SurplusHubTokens.cardShadow],
      ),
      child: child,
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String text;

  const _ErrorBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFEF4444).withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.roboto(
                fontSize: 12,
                color: const Color(0xFFEF4444),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DonationItemRow extends StatelessWidget {
  final Donation donation;
  final String? imageUrl;

  const _DonationItemRow({
    required this.donation,
    this.imageUrl,
  });

  static String _statusLabel(DonationStatus status) {
    switch (status) {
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

  static Color _statusColor(DonationStatus status) {
    switch (status) {
      case DonationStatus.available:
      case DonationStatus.accepted:
        return SurplusHubTokens.primary;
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

  static Color _statusBg(DonationStatus status) {
    switch (status) {
      case DonationStatus.available:
      case DonationStatus.accepted:
        return const Color(0xFFE8F5E9);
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

  String _subtitle() {
    if (donation.charityName != null && donation.charityName!.trim().isNotEmpty) {
      return 'Qty ${donation.quantity} · ${donation.charityName!.trim()}';
    }
    return 'Qty ${donation.quantity}';
  }

  @override
  Widget build(BuildContext context) {
    final statusLabel = _statusLabel(donation.status);
    final statusColor = _statusColor(donation.status);
    final statusBg = _statusBg(donation.status);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ItemImageThumbnail(imageUrl: imageUrl, size: 48, borderRadius: 8),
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
                    color: SurplusHubTokens.titleText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _subtitle(),
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: const Color(0xFF6B7280),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              statusLabel,
              style: GoogleFonts.roboto(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingItemRow extends StatelessWidget {
  final SurplusItem item;

  const _ListingItemRow({required this.item});

  static String _statusLabel(SurplusItem item) {
    if (item.status == 'donated') return 'Donated';
    if (item.status == 'sold' ||
        (item.listingType == 'sale' && item.quantityAvailable <= 0)) {
      return 'Sold';
    }
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    if (item.expiryDate.isBefore(todayMidnight)) return 'Expired';
    return 'Available';
  }

  static Color _statusColor(String label) {
    switch (label) {
      case 'Sold':
        return const Color(0xFF6B7280);
      case 'Donated':
        return const Color(0xFFD97706);
      case 'Expired':
        return const Color(0xFFDC2626);
      default:
        return SurplusHubTokens.primary;
    }
  }

  static Color _statusBg(String label) {
    switch (label) {
      case 'Sold':
        return const Color(0xFFF3F4F6);
      case 'Donated':
        return const Color(0xFFFEF3C7);
      case 'Expired':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFE8F5E9);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusLabel = _statusLabel(item);
    final statusColor = _statusColor(statusLabel);
    final statusBg = _statusBg(statusLabel);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ItemImageThumbnail(imageUrl: item.imageUrl, size: 48, borderRadius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.roboto(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: SurplusHubTokens.titleText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.quantityAvailable} left · ${item.discountedPrice.toStringAsFixed(2)} JOD',
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              statusLabel,
              style: GoogleFonts.roboto(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

