import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/donation_provider.dart';
import '../../models/donation.dart';
import '../../theme/app_theme.dart';

// ── Design tokens (match charity_home.dart) ───────────────────────────────────
const _kPrimary = Color(0xFF519A66);
const _kLightGreen = Color(0xFFE8F5E9);
const _kDarkText = Color(0xFF1F2937);
const _kMediumGray = Color(0xFF6B7280);
const _kBorderGray = Color(0xFFE5E7EB);
const _kWhite = Color(0xFFFFFFFF);
const _kBg = Color(0xFFF9FAFB);
const _kRed = Color(0xFFEF4444);

bool _isActiveCharityRequest(DonationStatus status) {
  return status == DonationStatus.pending ||
      status == DonationStatus.accepted ||
      status == DonationStatus.readyForPickup ||
      status == DonationStatus.rejected;
}

DateTime _requestListDate(Donation d) {
  if (d.status == DonationStatus.completed) {
    return d.completedAt ?? d.createdAt;
  }
  return d.pickupRequestedAt ?? d.createdAt;
}

String _requestStatusLabel(DonationStatus status) {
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
      return 'Ready for Pickup';
    case DonationStatus.completed:
      return 'Completed';
    case DonationStatus.cancelled:
      return 'Cancelled';
  }
}

Color _requestStatusColor(DonationStatus status) {
  if (status == DonationStatus.rejected || status == DonationStatus.cancelled) {
    return _kRed;
  }
  if (status == DonationStatus.pending) return const Color(0xFFD97706);
  if (status == DonationStatus.readyForPickup) return const Color(0xFF2563EB);
  return _kPrimary;
}

Color _requestStatusBg(DonationStatus status) {
  if (status == DonationStatus.rejected) return const Color(0xFFFEE2E2);
  if (status == DonationStatus.pending) return const Color(0xFFFEF3C7);
  if (status == DonationStatus.readyForPickup) return const Color(0xFFEFF6FF);
  return _kLightGreen;
}

class CharityHistory extends StatefulWidget {
  const CharityHistory({super.key});

  @override
  State<CharityHistory> createState() => _CharityHistoryState();
}

class _CharityHistoryState extends State<CharityHistory> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = context.read<AuthProvider>().currentUser?.id ?? '';
      if (id.isEmpty) return;
      context.read<DonationProvider>().streamCharityDonations(id);
    });
  }

  Map<String, List<Donation>> _groupByDate(List<Donation> donations) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    const days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
    ];

    final grouped = <String, List<Donation>>{};
    for (final d in donations) {
      final date = _requestListDate(d);
      final day = DateTime(date.year, date.month, date.day);
      final String label;
      if (day == today) {
        label = 'Today';
      } else if (day == yesterday) {
        label = 'Yesterday';
      } else {
        label = '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
      }
      grouped.putIfAbsent(label, () => []).add(d);
    }
    return grouped;
  }

  void _showDetail(BuildContext context, Donation donation) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DonationRequestDetailSheet(
        donationId: donation.id,
        fallbackDonation: donation,
        charityId: context.read<AuthProvider>().currentUser?.id ?? '',
      ),
    );
  }

  List<Donation> _allCharityRequests(
    DonationProvider donationProv,
    String charityId,
  ) {
    if (charityId.isEmpty) return [];
    return donationProv
        .getDonationsByCharity(charityId)
        .where(
          (d) =>
              _isActiveCharityRequest(d.status) ||
              d.status == DonationStatus.completed,
        )
        .toList()
      ..sort((a, b) => _requestListDate(b).compareTo(_requestListDate(a)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final donationProv = context.watch<DonationProvider>();
    final charityId = auth.currentUser?.id ?? '';
    final orgName = auth.currentUser?.organizationName ?? 'Organization';

    final requests = _allCharityRequests(donationProv, charityId);
    final completed = requests
        .where((d) => d.status == DonationStatus.completed)
        .toList();
    final totalUnits = completed.fold<int>(0, (s, d) => s + d.quantity);
    final showBack = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HistoryHeader(
              orgName: orgName,
              showBack: showBack,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.check_circle_outline,
                      value: '${completed.length}',
                      label: 'Completed',
                      active: completed.isNotEmpty,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.inventory_2_outlined,
                      value: '$totalUnits',
                      label: 'Units received',
                      active: totalUnits > 0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _buildRequestsList(
                context,
                donationProv,
                requests: requests,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsList(
    BuildContext context,
    DonationProvider donationProv, {
    required List<Donation> requests,
  }) {
    if (donationProv.isLoading && requests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: _kPrimary),
      );
    }

    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_outlined,
              size: 56,
              color: _kMediumGray.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'No requests yet',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _kMediumGray,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'When you request a pickup, it will appear here.',
              style: GoogleFonts.dmSans(fontSize: 13, color: _kMediumGray),
            ),
          ],
        ),
      );
    }

    final grouped = _groupByDate(requests);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: grouped.length,
      itemBuilder: (context, gi) {
        final dateLabel = grouped.keys.elementAt(gi);
        final dayRequests = grouped[dateLabel]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 10),
              child: Text(
                dateLabel,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _kMediumGray,
                ),
              ),
            ),
            ...dayRequests.map(
              (d) => _DonationRequestRow(
                donation: d,
                statusLabel: _requestStatusLabel(d.status),
                statusColor: _requestStatusColor(d.status),
                statusBg: _requestStatusBg(d.status),
                onTap: () => _showDetail(context, d),
              ),
            ),
            const SizedBox(height: 4),
          ],
        );
      },
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  final String orgName;
  final bool showBack;

  const _HistoryHeader({required this.orgName, required this.showBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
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
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showBack) ...[
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: _kWhite,
                  size: 20,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Your requests',
                    style: GoogleFonts.dmSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _kWhite,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    orgName,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: _kWhite.withValues(alpha: 0.85),
                    ),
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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool active;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 110,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _kLightGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _kPrimary, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _kPrimary,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: _kMediumGray,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonationRequestRow extends StatelessWidget {
  final Donation donation;
  final String statusLabel;
  final Color statusColor;
  final Color statusBg;
  final VoidCallback onTap;

  const _DonationRequestRow({
    required this.donation,
    required this.statusLabel,
    required this.statusColor,
    required this.statusBg,
    required this.onTap,
  });

  String _summary(Donation d) {
    final area = d.businessArea.trim();
    if (area.isNotEmpty) return '${d.businessName} · $area';
    return d.businessName;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: _kWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kBorderGray),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 28),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: _kLightGreen,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.storefront_outlined,
                        color: _kPrimary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  donation.itemName,
                                  style: GoogleFonts.dmSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: _kDarkText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${donation.quantity} units',
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _kDarkText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _summary(donation),
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: _kMediumGray,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Transform.translate(
                            offset: const Offset(-4, 0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                statusLabel,
                                style: GoogleFonts.dmSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  height: 1.1,
                                  color: statusColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonationRequestDetailSheet extends StatefulWidget {
  final String donationId;
  final Donation fallbackDonation;
  final String charityId;

  const _DonationRequestDetailSheet({
    required this.donationId,
    required this.fallbackDonation,
    required this.charityId,
  });

  @override
  State<_DonationRequestDetailSheet> createState() =>
      _DonationRequestDetailSheetState();
}

class _DonationRequestDetailSheetState extends State<_DonationRequestDetailSheet> {
  bool _completing = false;

  String _shortId(String id) =>
      id.length >= 6 ? id.substring(id.length - 6).toUpperCase() : id.toUpperCase();

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'AM' : 'PM';
    return '${days[dt.weekday - 1]}, ${dt.day} ${months[dt.month - 1]} · $h:$m $ampm';
  }

  String _pickedUpLabel(Donation d) {
    final completed = d.completedAt ?? d.createdAt;
    final day = completed.day.toString().padLeft(2, '0');
    final month = completed.month.toString().padLeft(2, '0');
    return '$day/$month/${completed.year}';
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: GoogleFonts.dmSans(fontSize: 13, color: _kMediumGray),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: _kDarkText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _markPickedUp(Donation donation) async {
    setState(() => _completing = true);
    final ok =
        await context.read<DonationProvider>().completeDonation(donation.id);
    if (!mounted) return;
    setState(() => _completing = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DonationProvider>();
    final charityId = widget.charityId;
    final matches = charityId.isEmpty
        ? <Donation>[]
        : prov
            .getDonationsByCharity(charityId)
            .where((d) => d.id == widget.donationId);
    final donation =
        matches.isNotEmpty ? matches.first : widget.fallbackDonation;

    final eventDate = _requestListDate(donation);
    final shortId = _shortId(donation.id);
    final statusLabel = _requestStatusLabel(donation.status);
    final statusColor = _requestStatusColor(donation.status);
    final statusBg = _requestStatusBg(donation.status);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: _kWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _kBorderGray,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    'Request #$shortId',
                    style: GoogleFonts.dmSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _kDarkText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      statusLabel,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _formatDate(eventDate),
                  style: GoogleFonts.dmSans(fontSize: 12, color: _kMediumGray),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: _kBorderGray),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  Text(
                    'Request Details',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _kDarkText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _row('Item', donation.itemName),
                  _row('Business', donation.businessName),
                  _row('Quantity', '${donation.quantity} units'),
                  _row('Area', donation.businessArea),
                  if (donation.status == DonationStatus.completed)
                    _row('Picked up', _pickedUpLabel(donation)),
                  _row('Type', donation.donationTypeText),
                  if (donation.status == DonationStatus.readyForPickup) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _completing
                            ? null
                            : () => _markPickedUp(donation),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kPrimary,
                          foregroundColor: _kWhite,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _completing
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: _kWhite,
                                ),
                              )
                            : Text(
                                'Mark as Picked Up',
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Divider(height: 1, color: _kBorderGray),
                  const SizedBox(height: 14),
                  Text(
                    'Request Status',
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _kDarkText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DonationRequestStatusTracker(donation: donation),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Status tracker (matches customer_orders _StatusTracker) ───────────────────

class _DonationRequestStatusTracker extends StatelessWidget {
  final Donation donation;

  const _DonationRequestStatusTracker({required this.donation});

  static const _steps = [
    'Requested',
    'Accepted',
    'Ready for Pickup',
    'Picked Up',
  ];

  int _currentStep(DonationStatus status) {
    switch (status) {
      case DonationStatus.available:
      case DonationStatus.pending:
        return 0;
      case DonationStatus.accepted:
        return 1;
      case DonationStatus.readyForPickup:
        return 2;
      case DonationStatus.completed:
        return 3;
      case DonationStatus.rejected:
      case DonationStatus.cancelled:
        return -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (donation.status == DonationStatus.cancelled) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _kRed.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_outlined, color: _kRed, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'This pickup was cancelled because the donated item has expired.',
                style: GoogleFonts.dmSans(fontSize: 13, color: _kRed),
              ),
            ),
          ],
        ),
      );
    }

    if (donation.status == DonationStatus.rejected) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _kRed.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_outlined, color: _kRed, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'This pickup request was rejected by the business.',
                style: GoogleFonts.dmSans(fontSize: 13, color: _kRed),
              ),
            ),
          ],
        ),
      );
    }

    final currentStep = _currentStep(donation.status);

    return Column(
      children: List.generate(_steps.length, (i) {
        final done = i <= currentStep;
        final active = i == currentStep;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: done ? _kPrimary : _kBorderGray,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: done ? _kPrimary : _kBorderGray,
                      width: 2,
                    ),
                  ),
                  child: done
                      ? const Icon(Icons.check, color: _kWhite, size: 13)
                      : null,
                ),
                if (i < _steps.length - 1)
                  Container(
                    width: 2,
                    height: 28,
                    color: i < currentStep ? _kPrimary : _kBorderGray,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                _steps[i],
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                  color: done ? _kDarkText : _kMediumGray,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
