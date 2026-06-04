import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../models/order.dart';
import '../../models/donation.dart';
import '../../providers/business_order_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../../providers/donation_provider.dart';
import 'business_surplus_hub_screen.dart';

enum HistoryCategory { listingsForSale, orders, donations }

class BusinessHistoryDetailScreen extends StatefulWidget {
  final String businessId;
  final HistoryCategory category;

  const BusinessHistoryDetailScreen({
    super.key,
    required this.businessId,
    required this.category,
  });

  @override
  State<BusinessHistoryDetailScreen> createState() =>
      _BusinessHistoryDetailScreenState();
}

class _BusinessHistoryDetailScreenState
    extends State<BusinessHistoryDetailScreen> {
  bool _fetched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch());
  }

  void _fetch() {
    if (_fetched || !mounted || widget.businessId.isEmpty) return;
    _fetched = true;
    context.read<BusinessOrderProvider>().streamBusinessOrders(widget.businessId);
    context.read<SurplusItemProvider>().streamBusinessSurplusItems(widget.businessId);
    context.read<DonationProvider>().streamBusinessDonations(widget.businessId);
  }

  String get _title {
    switch (widget.category) {
      case HistoryCategory.listingsForSale:
        return 'Items for Sale';
      case HistoryCategory.orders:
        return 'Orders';
      case HistoryCategory.donations:
        return 'Items for Donation';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          _title,
          style: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: switch (widget.category) {
        HistoryCategory.listingsForSale =>
          BusinessSurplusHubScreen(businessId: widget.businessId),
        HistoryCategory.orders => _OrdersBody(businessId: widget.businessId),
        HistoryCategory.donations =>
          _DonationsBody(businessId: widget.businessId),
      },
    );
  }
}

// ── Orders ────────────────────────────────────────────────────────────────────

class _OrdersBody extends StatelessWidget {
  final String businessId;
  const _OrdersBody({required this.businessId});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<BusinessOrderProvider>();
    final orders = List<AppOrder>.from(prov.orders)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (prov.isLoading && orders.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (orders.isEmpty) {
      return _empty(Icons.receipt_long_outlined, 'No orders yet');
    }
    return _DateGroupedList<AppOrder>(
      items: orders,
      getDate: (o) => o.createdAt,
      rowBuilder: (o) => _OrderHistoryBlock(order: o),
    );
  }
}

// ── Donations ─────────────────────────────────────────────────────────────────

class _DonationsBody extends StatelessWidget {
  final String businessId;
  const _DonationsBody({required this.businessId});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DonationProvider>();
    final list = prov.getDonationsByBusiness(businessId)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (prov.isLoading && list.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (list.isEmpty) {
      return _empty(Icons.volunteer_activism_outlined, 'No donations yet');
    }
    return _DateGroupedList<Donation>(
      items: list,
      getDate: (d) => d.createdAt,
      rowBuilder: (d) => _DonationHistoryBlock(donation: d),
    );
  }
}

// ── Full-detail row blocks ──────────────────────────────────────────────────────

class _OrderHistoryBlock extends StatelessWidget {
  final AppOrder order;
  const _OrderHistoryBlock({required this.order});

  @override
  Widget build(BuildContext context) {
    final shortId = order.id.length >= 6
        ? order.id.substring(order.id.length - 6).toUpperCase()
        : order.id.toUpperCase();

    final details = <(String, String)>[];
    for (final item in order.items) {
      details.add((item.name, '× ${item.quantity}'));
    }
    details.addAll([
      ('Status', _orderStatusLabel(order)),
      ('Total', '${order.total.toStringAsFixed(2)} JOD'),
    ]);

    return _HistoryDetailBlock(
      icon: order.isDelivery
          ? Icons.delivery_dining_outlined
          : Icons.store_outlined,
      headline: 'Order #$shortId',
      details: details,
    );
  }
}

class _DonationHistoryBlock extends StatelessWidget {
  final Donation donation;
  const _DonationHistoryBlock({required this.donation});

  @override
  Widget build(BuildContext context) {
    final details = <(String, String)>[
      ('Status', _donationStatusLabel(donation.status)),
      ('Quantity', '${donation.quantity}'),
      ('Type', donation.donationTypeText),
    ];
    if (donation.charityName != null && donation.charityName!.trim().isNotEmpty) {
      details.add(('Charity', donation.charityName!));
    }
    return _HistoryDetailBlock(
      icon: Icons.volunteer_activism_outlined,
      headline: donation.itemName,
      details: details,
    );
  }
}

class _HistoryDetailBlock extends StatelessWidget {
  final IconData icon;
  final String headline;
  final List<(String label, String text)> details;

  const _HistoryDetailBlock({
    required this.icon,
    required this.headline,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                  headline,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ...details.map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.$1,
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          d.$2,
                          style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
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

String _orderStatusLabel(AppOrder o) {
  if (o.isPending) return 'Pending';
  if (o.isAccepted) return 'Accepted';
  if (o.isRejected) return 'Rejected';
  if (o.isReady) {
    return o.isDelivery ? 'Out for delivery' : 'Ready for pickup';
  }
  if (o.isCompleted) {
    return o.isDelivery ? 'Delivered' : 'Picked up';
  }
  return o.status;
}

String _donationStatusLabel(DonationStatus s) {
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
      return 'Ready for pickup';
    case DonationStatus.completed:
      return 'Completed';
    case DonationStatus.cancelled:
      return 'Cancelled';
  }
}

// ── Date-grouped white cards (match settings ACCOUNT INFO card) ───────────────

class _DateGroupedList<T> extends StatelessWidget {
  final List<T> items;
  final DateTime Function(T) getDate;
  final Widget Function(T) rowBuilder;

  const _DateGroupedList({
    required this.items,
    required this.getDate,
    required this.rowBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final groups = _groupByCalendarDay<T>(items, getDate);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Text(
              entry.key,
              style: GoogleFonts.dmSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
                letterSpacing: 1.2,
              ),
            ),
          ),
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
              children: entry.value.asMap().entries.map((e) {
                return Column(
                  children: [
                    rowBuilder(e.value),
                    if (e.key < entry.value.length - 1)
                      Divider(
                        height: 1,
                        indent: 66,
                        endIndent: 16,
                        color: AppColors.border,
                      ),
                  ],
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

Map<String, List<T>> _groupByCalendarDay<T>(
  List<T> items,
  DateTime Function(T) getDate,
) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final map = <String, List<T>>{};
  for (final item in items) {
    final d = getDate(item);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    final String label;
    if (diff == 0) {
      label = 'Today';
    } else if (diff == 1) {
      label = 'Yesterday';
    } else {
      const weekdays = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday'
      ];
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      label = '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
    }
    map.putIfAbsent(label, () => []).add(item);
  }
  return map;
}

Widget _empty(IconData icon, String msg) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44,
              color: AppColors.textSecondary.withValues(alpha: 0.3)),
          const SizedBox(height: 12),
          Text(
            msg,
            style: GoogleFonts.dmSans(
              fontSize: 15,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}
