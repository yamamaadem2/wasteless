import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_order_provider.dart';
import '../../services/app_notification_service.dart';
import '../../models/order.dart';
import '../../theme/app_theme.dart';
import 'customer_green_header_card.dart';

// ── Design tokens (exact match to customer_home.dart) ─────────────────────
const _kPrimary    = Color(0xFF519A66);
const _kLightGreen = Color(0xFFE8F5E9);
const _kDarkText   = Color(0xFF1F2937);
const _kMediumGray = Color(0xFF6B7280);
const _kBorderGray = Color(0xFFE5E7EB);
const _kWhite      = Color(0xFFFFFFFF);
const _kBg         = Color(0xFFF9FAFB);
const _kRed        = Color(0xFFEF4444);

String _customerOrderStatusLabel(AppOrder o) {
  if (o.isPending) return 'Pending';
  if (o.isAccepted) return 'Accepted';
  if (o.isCancelledBecauseExpired) return 'Cancelled';
  if (o.isCancelled) return 'Cancelled';
  if (o.isRejected) return 'Rejected';
  if (o.isReady) return o.isDelivery ? 'Out for Delivery' : 'Ready for Pickup';
  if (o.isCompleted) return o.isDelivery ? 'Delivered' : 'Picked Up';
  return o.status;
}

Color _customerOrderStatusColor(AppOrder o) {
  if (o.isCancelled || o.isRejected) return _kRed;
  if (o.isCompleted) return _kPrimary;
  return _kPrimary;
}

Color _customerOrderStatusBg(AppOrder o) {
  if (o.isCancelled || o.isRejected) return const Color(0xFFFEE2E2);
  return _kLightGreen;
}

class CustomerOrders extends StatefulWidget {
  const CustomerOrders({super.key});

  @override
  State<CustomerOrders> createState() => _CustomerOrdersState();
}

class _CustomerOrdersState extends State<CustomerOrders> {
  String? _lastStreamedId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startStream());
  }

  void _startStream() {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final prov = context.read<CustomerOrderProvider>();
    final id = auth.currentUserId ?? auth.currentUser?.id ?? '';
    if (id.isNotEmpty && id != _lastStreamedId) {
      _lastStreamedId = id;
      prov.streamCustomerOrders(id);
      AppNotificationService.showUnreadSnackBars(context, id);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  /// Groups orders by a human-readable date heading (Today / Yesterday / date).
  Map<String, List<AppOrder>> _groupByDate(List<AppOrder> orders) {
    final now = DateTime.now();
    final today     = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    const days   = ['Monday','Tuesday','Wednesday','Thursday',
                    'Friday','Saturday','Sunday'];

    final Map<String, List<AppOrder>> grouped = {};

    for (final o in orders) {
      final d = o.createdAt;
      final day = DateTime(d.year, d.month, d.day);
      final String label;
      if (day == today) {
        label = 'Today';
      } else if (day == yesterday) {
        label = 'Yesterday';
      } else {
        label = '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
      }
      grouped.putIfAbsent(label, () => []).add(o);
    }
    return grouped;
  }

  String _itemsSummary(AppOrder o) {
    final names = o.items.map((i) => i.name).toList();
    if (names.length <= 2) return names.join(', ');
    return '${names.take(2).join(', ')}…';
  }

  // ── Detail bottom sheet ───────────────────────────────────────────────────

  void _showDetail(BuildContext context, AppOrder order) {
    final orderProv = context.read<CustomerOrderProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider<CustomerOrderProvider>.value(
        value: orderProv,
        child: _OrderDetailSheet(
          orderId: order.id,
          fallbackOrder: order,
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<CustomerOrderProvider>();

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CustomerGreenHeader(title: 'Your orders'),
            const SizedBox(height: 16),

            // ── Body ─────────────────────────────────────────────────
            Expanded(
              child: _buildBody(prov),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(CustomerOrderProvider prov) {
    if (prov.isLoading && prov.orders.isEmpty) {
      return const Center(
          child: CircularProgressIndicator(color: _kPrimary));
    }

    if (prov.orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 56, color: _kMediumGray.withValues(alpha: 0.4)),
            const SizedBox(height: 16),
            Text('No orders yet',
                style: GoogleFonts.dmSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _kMediumGray)),
            const SizedBox(height: 6),
            Text('Your order history will appear here.',
                style: GoogleFonts.dmSans(
                    fontSize: 13, color: _kMediumGray)),
          ],
        ),
      );
    }

    final grouped = _groupByDate(prov.orders);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      itemCount: grouped.length,
      itemBuilder: (context, gi) {
        final dateLabel = grouped.keys.elementAt(gi);
        final dayOrders = grouped[dateLabel]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date heading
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

            // Orders for this date
            ...dayOrders.map((order) => _OrderRow(
                  order: order,
                  statusLabel: _customerOrderStatusLabel(order),
                  statusColor: _customerOrderStatusColor(order),
                  statusBg: _customerOrderStatusBg(order),
                  summary: _itemsSummary(order),
                  onTap: () => _showDetail(context, order),
                )),

            const SizedBox(height: 4),
          ],
        );
      },
    );
  }
}

// ── Order row widget ──────────────────────────────────────────────────────────

class _OrderRow extends StatelessWidget {
  final AppOrder order;
  final String statusLabel;
  final Color statusColor;
  final Color statusBg;
  final String summary;
  final VoidCallback onTap;

  const _OrderRow({
    required this.order,
    required this.statusLabel,
    required this.statusColor,
    required this.statusBg,
    required this.summary,
    required this.onTap,
  });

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
                    // Store icon box — matches business listing card
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: _kLightGreen,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.storefront_outlined,
                          color: _kPrimary, size: 26),
                    ),
                    const SizedBox(width: 14),

                    // Middle — name + price row, summary, compact status
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  order.items.isNotEmpty
                                      ? order.items.first.businessName
                                      : 'Order',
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
                                'JOD ${order.total.toStringAsFixed(2)}',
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
                            summary,
                            style: GoogleFonts.dmSans(
                                fontSize: 12, color: _kMediumGray),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Transform.translate(
                            offset: const Offset(-4, 0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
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
              Positioned(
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

// ── Detail bottom sheet ───────────────────────────────────────────────────────

class _OrderDetailSheet extends StatelessWidget {
  final String orderId;
  final AppOrder fallbackOrder;

  const _OrderDetailSheet({
    required this.orderId,
    required this.fallbackOrder,
  });

  String _shortId(String id) =>
      id.length >= 6 ? id.substring(id.length - 6).toUpperCase() : id.toUpperCase();

  String _formatDate(DateTime dt) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    const days   = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour < 12 ? 'AM' : 'PM';
    return '${days[dt.weekday - 1]}, ${dt.day} ${months[dt.month - 1]} · $h:$m $ampm';
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: GoogleFonts.dmSans(
                    fontSize: 13, color: _kMediumGray)),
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

  @override
  Widget build(BuildContext context) {
    final orderProv = context.read<CustomerOrderProvider>();

    return StreamBuilder<AppOrder?>(
      stream: orderProv.streamOrder(orderId),
      initialData: () {
        final matches =
            orderProv.orders.where((o) => o.id == orderId).toList();
        return matches.isNotEmpty ? matches.first : fallbackOrder;
      }(),
      builder: (context, snapshot) {
        final order = snapshot.data ?? fallbackOrder;
        return _buildSheet(context, order);
      },
    );
  }

  Widget _buildSheet(BuildContext context, AppOrder order) {
    final statusLabel = _customerOrderStatusLabel(order);
    final statusColor = _customerOrderStatusColor(order);
    final statusBg = _customerOrderStatusBg(order);

    final isDelivery = order.isDelivery;
    final shortId = _shortId(order.id);

    final addressParts = [
      order.deliveryAddress?['building'],
      order.deliveryAddress?['street'],
      order.deliveryAddress?['area'],
    ].where((s) => s != null && s.isNotEmpty).join(', ');

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          color: _kWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Drag handle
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

            // Header row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    'Order #$shortId',
                    style: GoogleFonts.dmSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _kDarkText,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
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
                  _formatDate(order.createdAt),
                  style: GoogleFonts.dmSans(
                      fontSize: 12, color: _kMediumGray),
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
                  // ── Items ────────────────────────────────────────────
                  Text('Items',
                      style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _kDarkText)),
                  const SizedBox(height: 10),
                  ...order.items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.name} × ${item.quantity}',
                                style: GoogleFonts.dmSans(
                                    fontSize: 13, color: _kDarkText),
                              ),
                            ),
                            Text(
                              'JOD ${(item.unitPrice * item.quantity).toStringAsFixed(2)}',
                              style: GoogleFonts.dmSans(
                                  fontSize: 13, color: _kMediumGray),
                            ),
                          ],
                        ),
                      )),

                  const SizedBox(height: 6),
                  const Divider(height: 1, color: _kBorderGray),
                  const SizedBox(height: 14),

                  // ── Order details ────────────────────────────────────
                  Text('Order Details',
                      style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _kDarkText)),
                  const SizedBox(height: 10),
                  _row('Fulfillment',
                      isDelivery ? 'Delivery' : 'Pickup'),
                  _row('Payment',
                      order.paymentMethod == 'cash' ? 'Cash' : 'Card'),
                  if (isDelivery && addressParts.isNotEmpty)
                    _row('Address', addressParts),
                  if (order.subtotal > 0)
                    _row('Subtotal',
                        'JOD ${order.subtotal.toStringAsFixed(2)}'),
                  if (isDelivery && order.deliveryFee > 0)
                    _row('Delivery fee',
                        'JOD ${order.deliveryFee.toStringAsFixed(2)}'),

                  const SizedBox(height: 4),
                  const Divider(height: 1, color: _kBorderGray),
                  const SizedBox(height: 12),

                  // ── Total ────────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total',
                          style: GoogleFonts.dmSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kDarkText)),
                      Text(
                        'JOD ${order.total.toStringAsFixed(2)}',
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _kPrimary,
                        ),
                      ),
                    ],
                  ),

                  // ── Status tracker ───────────────────────────────────
                  const SizedBox(height: 20),
                  const Divider(height: 1, color: _kBorderGray),
                  const SizedBox(height: 14),
                  Text('Order Status',
                      style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _kDarkText)),
                  const SizedBox(height: 14),
                  _StatusTracker(order: order),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Status tracker ────────────────────────────────────────────────────────────

class _StatusTracker extends StatefulWidget {
  final AppOrder order;

  const _StatusTracker({required this.order});

  @override
  State<_StatusTracker> createState() => _StatusTrackerState();
}

class _StatusTrackerState extends State<_StatusTracker> {
  /// While animating a delivery order that jumped `accepted` → `completed` on
  /// the server, temporarily show step 2 ("Out for Delivery") then 3 ("Delivered").
  int? _deliveryCompleteAnimStep;
  Timer? _animTimer;

  @override
  void dispose() {
    _animTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _StatusTracker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final o = widget.order;
    if (!o.isDelivery || !o.isCompleted) {
      _animTimer?.cancel();
      _animTimer = null;
      if (_deliveryCompleteAnimStep != null) {
        _deliveryCompleteAnimStep = null;
      }
      return;
    }
    if (oldWidget.order.isAccepted && o.isCompleted) {
      _animTimer?.cancel();
      setState(() => _deliveryCompleteAnimStep = 2);
      _animTimer = Timer(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() => _deliveryCompleteAnimStep = 3);
        _animTimer = Timer(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          setState(() {
            _deliveryCompleteAnimStep = null;
            _animTimer = null;
          });
        });
      });
    }
  }

  int _currentStep(AppOrder order) {
    if (order.isRejected) {
      return -1;
    }
    if (order.isDelivery &&
        order.isCompleted &&
        _deliveryCompleteAnimStep != null) {
      return _deliveryCompleteAnimStep!;
    }
    if (order.isPending) {
      return 0;
    }
    if (order.isAccepted) {
      return 1;
    }
    if (order.isReady) {
      return 2;
    }
    if (order.isCompleted) {
      return 3;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final steps = order.isDelivery
        ? const ['Placed', 'Accepted', 'Out for Delivery', 'Delivered']
        : const ['Placed', 'Accepted', 'Ready for Pickup', 'Picked Up'];

    final currentStep = _currentStep(order);

    if (order.isCancelledBecauseExpired) {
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
                'This order was cancelled because the item has expired.',
                style: GoogleFonts.dmSans(fontSize: 13, color: _kRed),
              ),
            ),
          ],
        ),
      );
    }

    if (order.isRejected) {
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
            Text('Order was rejected by the business.',
                style: GoogleFonts.dmSans(
                    fontSize: 13, color: _kRed)),
          ],
        ),
      );
    }

    return Column(
      children: List.generate(steps.length, (i) {
        final done    = i <= currentStep;
        final active  = i == currentStep;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Circle + line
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
                if (i < steps.length - 1)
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
                steps[i],
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  fontWeight: active
                      ? FontWeight.w700
                      : FontWeight.w400,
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
