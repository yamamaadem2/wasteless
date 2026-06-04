import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/donation.dart';
import '../../providers/donation_provider.dart';
import '../app_dialog.dart';

// Design tokens aligned with business home order cards
const _kPrimary = Color(0xFF519A66);
const _kLightGreen = Color(0xFFE8F5E9);
const _kDarkText = Color(0xFF1F2937);
const _kMediumGray = Color(0xFF6B7280);
const _kBorderGray = Color(0xFFE5E7EB);
const _kWhite = Color(0xFFFFFFFF);
const _kRed = Color(0xFFEF4444);

/// Business-facing card for charity pickup requests — mirrors [_OrderCard] layout.
class BusinessDonationCard extends StatefulWidget {
  final Donation donation;

  const BusinessDonationCard({super.key, required this.donation});

  @override
  State<BusinessDonationCard> createState() => _BusinessDonationCardState();
}

class _BusinessDonationCardState extends State<BusinessDonationCard> {
  bool _busy = false;

  String _shortId(String id) => id.length >= 6
      ? id.substring(id.length - 6).toUpperCase()
      : id.toUpperCase();

  String _timeLabel(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  Future<void> _handleAccept() async {
    setState(() => _busy = true);
    final prov = context.read<DonationProvider>();
    final ok = await prov.acceptDonation(widget.donation.id);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Request accepted. You can mark the donation ready when it is prepared.'
              : (prov.error ?? 'Could not accept'),
        ),
        backgroundColor: ok ? _kPrimary : _kRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleReject() async {
    setState(() => _busy = true);
    final prov = context.read<DonationProvider>();
    final ok = await prov.rejectDonationRequest(widget.donation.id);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Request rejected. The charity will see this donation as rejected.'
              : (prov.error ?? 'Could not reject'),
        ),
        backgroundColor: ok ? _kMediumGray : _kRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _confirmAccept(BuildContext context) {
    final id = _shortId(widget.donation.id);
    final charity = widget.donation.charityName ?? 'Charity';
    showAppConfirmDialog(
      context,
      title: 'Accept pickup request?',
      message:
          'Request #$id · $charity\n'
          '${widget.donation.itemName} × ${widget.donation.quantity}',
      confirmLabel: 'Confirm',
      onConfirm: _handleAccept,
    );
  }

  void _confirmReject(BuildContext context) {
    final id = _shortId(widget.donation.id);
    showAppConfirmDialog(
      context,
      title: 'Reject pickup request?',
      message:
          'Request #$id will be declined. The charity will be notified in the app when they refresh.',
      confirmLabel: 'Reject',
      onConfirm: _handleReject,
    );
  }

  void _confirmMarkReady(BuildContext context) {
    final id = _shortId(widget.donation.id);
    final charity = widget.donation.charityName ?? 'Charity';
    showAppConfirmDialog(
      context,
      title: 'Mark donation as ready?',
      message:
          'Request #$id · $charity\n'
          '${widget.donation.itemName} × ${widget.donation.quantity}\n\n'
          'The charity will be notified that the donation is ready for pickup.',
      confirmLabel: 'Confirm',
      onConfirm: _markReady,
    );
  }

  Future<void> _markReady() async {
    setState(() => _busy = true);
    final prov = context.read<DonationProvider>();
    final ok = await prov.markDonationReadyForPickup(widget.donation.id);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Donation marked as ready for pickup. The charity will be notified.'
              : (prov.error ?? 'Could not mark as ready'),
        ),
        backgroundColor: ok ? _kPrimary : _kRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  DonationStatus _badgeStatus(Donation donation) {
    if (donation.needsBusinessPickupResponse &&
        donation.status != DonationStatus.accepted &&
        donation.status != DonationStatus.readyForPickup) {
      return DonationStatus.pending;
    }
    return donation.status;
  }

  String _statusLabel(DonationStatus s) {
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
        return 'Ready for Pickup';
      case DonationStatus.completed:
        return 'Completed';
      case DonationStatus.cancelled:
        return 'Cancelled';
    }
  }

  Widget _statusBadge(DonationStatus s) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: _kLightGreen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _statusLabel(s),
        style: GoogleFonts.roboto(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: _kPrimary,
        ),
      ),
    );
  }

  Widget _detailRow({required IconData icon, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: _kMediumGray),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.roboto(fontSize: 13, color: _kMediumGray),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final donation = widget.donation;
    final prov = context.watch<DonationProvider>();
    final remoteBusy = prov.isPickupDecisionInFlight(donation.id);
    final locked = _busy || remoteBusy;

    final shortId = _shortId(donation.id);
    final timeLabel = _timeLabel(donation.pickupRequestedAt ?? donation.createdAt);
    final badgeStatus = _badgeStatus(donation);
    final hasCharity =
        donation.charityName != null && donation.charityName!.trim().isNotEmpty;
    final charityLabel = hasCharity
        ? donation.charityName!.trim()
        : donation.status == DonationStatus.available
            ? 'Awaiting charity request'
            : 'Charity pickup';
    final showActions = donation.needsBusinessPickupResponse ||
        donation.status == DonationStatus.accepted ||
        donation.status == DonationStatus.readyForPickup;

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
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Row 1: request ID + status badge + time ─────────────────
            Row(
              children: [
                Text(
                  '#$shortId',
                  style: GoogleFonts.roboto(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _kDarkText,
                  ),
                ),
                const SizedBox(width: 8),
                _statusBadge(badgeStatus),
                const Spacer(),
                Text(
                  timeLabel,
                  style: GoogleFonts.roboto(fontSize: 12, color: _kMediumGray),
                ),
              ],
            ),

            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: _kBorderGray),
            const SizedBox(height: 10),

            // ── Item row (mirrors order items list) ─────────────────────
            Text(
              '${donation.itemName} × ${donation.quantity}',
              style: GoogleFonts.roboto(
                fontSize: 14,
                color: _kDarkText,
                height: 1.4,
              ),
            ),

            const SizedBox(height: 10),

            // ── Pickup at business ────────────────────────────────────────
            _detailRow(
              icon: Icons.store_outlined,
              text: 'Pickup',
            ),
            const SizedBox(height: 5),

            // ── Charity + qty pill (mirrors payment + total row) ──────────
            Row(
              children: [
                const Icon(
                  Icons.volunteer_activism_outlined,
                  size: 14,
                  color: _kMediumGray,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    charityLabel,
                    style: GoogleFonts.roboto(fontSize: 13, color: _kMediumGray),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _kLightGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Qty: ${donation.quantity}',
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _kPrimary,
                    ),
                  ),
                ),
              ],
            ),

            if (showActions) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, thickness: 1, color: _kBorderGray),
              const SizedBox(height: 10),
              _buildActionArea(context, donation, locked),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionArea(
    BuildContext context,
    Donation donation,
    bool locked,
  ) {
    if (locked) {
      return const Center(
        child: SizedBox(
          height: 28,
          width: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: _kPrimary,
          ),
        ),
      );
    }

    if (donation.needsBusinessPickupResponse) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _confirmReject(context),
              style: OutlinedButton.styleFrom(
                backgroundColor: _kWhite,
                side: const BorderSide(color: _kRed, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Text(
                'Reject',
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _kRed,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _confirmAccept(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Text(
                'Accept',
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _kWhite,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (donation.status == DonationStatus.accepted) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => _confirmMarkReady(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: _kPrimary,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 12),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: Text(
            'Mark as Ready',
            style: GoogleFonts.roboto(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _kWhite,
            ),
          ),
        ),
      );
    }

    if (donation.status == DonationStatus.readyForPickup) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: _kLightGreen,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _kPrimary.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline, size: 16, color: _kPrimary),
            const SizedBox(width: 8),
            Text(
              'Waiting for charity pickup',
              style: GoogleFonts.roboto(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _kPrimary,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
