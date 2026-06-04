import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../../providers/auth_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../../providers/donation_provider.dart';
import '../../providers/business_order_provider.dart';
import '../../models/surplus_item.dart';
import '../../models/order.dart';

// ── Design tokens (mirrors business_home.dart) ─────────────────────────────
const _kPrimary     = Color(0xFF519A66);
const _kLightGreen  = Color(0xFFE8F5E9);
const _kDarkText    = Color(0xFF1F2937);
const _kMediumGray  = Color(0xFF6B7280);
const _kBorderGray  = Color(0xFFE5E7EB);
const _kWhite       = Color(0xFFFFFFFF);
const _kBg          = Color(0xFFF9FAFB);
const _kRed         = Color(0xFFEF4444);
const _kRedLight    = Color(0xFFFEE2E2);
const _kOrange      = Color(0xFFF59E0B);
const _kOrangeLight = Color(0xFFFEF3C7);
const _kBlue        = Color(0xFF3B82F6);

class BusinessDashboard extends StatefulWidget {
  const BusinessDashboard({super.key});

  @override
  State<BusinessDashboard> createState() => _BusinessDashboardState();
}

class _BusinessDashboardState extends State<BusinessDashboard> {
  bool _secondaryInsightsExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final surplusProvider = Provider.of<SurplusItemProvider>(context, listen: false);
      final donationProvider = Provider.of<DonationProvider>(context, listen: false);
      final orderProvider = Provider.of<BusinessOrderProvider>(context, listen: false);
      final businessId = FirebaseAuth.instance.currentUser?.uid ??
          authProvider.currentUser?.id ??
          '';
      if (businessId.isNotEmpty) {
        surplusProvider.streamBusinessSurplusItems(businessId);
        donationProvider.streamBusinessDonations(businessId);
        orderProvider.streamBusinessOrders(businessId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final surplusProvider = Provider.of<SurplusItemProvider>(context);
    final donationProvider = Provider.of<DonationProvider>(context);
    final orderProv = Provider.of<BusinessOrderProvider>(context);

    final businessId = FirebaseAuth.instance.currentUser?.uid ??
        authProvider.currentUser?.id ??
        '';
    final allItems = surplusProvider.items
        .where((i) => i.businessId == businessId)
        .toList();
    final isLoading = surplusProvider.isLoading ||
        donationProvider.isLoading ||
        orderProv.isLoading;

    // ── Aggregate stats ───────────────────────────────────────────
    // Surplus = produced − walk-in sold (what was available to recover), not soldQuantity alone.
    final totalSurplus = allItems.fold<int>(0, (s, i) {
      final surp = i.producedQuantity - i.soldQuantity;
      return s + (surp > 0 ? surp : 0);
    });
    // Sold = completed only (picked up / delivered), not ready_for_pickup.
    final surplusUnitsRedeemed = orderProv.orders
        .where((o) => o.countsTowardAppSold)
        .fold<int>(
            0, (s, o) => s + o.items.fold<int>(0, (t, i) => t + i.quantity));
    final totalDonated =
        donationProvider.charityRequestedUnitsForBusiness(businessId);
    final totalWasted = allItems
        .where((i) => i.expiryDate.isBefore(DateTime.now()) && i.status != 'donated')
        .fold<int>(0, (s, i) => s + i.quantityAvailable);
    final dispositionTotal =
        surplusUnitsRedeemed + totalDonated + totalWasted;
    final recoveredRate = dispositionTotal == 0
        ? 0.0
        : (surplusUnitsRedeemed + totalDonated) / dispositionTotal * 100;
    final wasteRate =
        dispositionTotal == 0 ? 0.0 : 100.0 - recoveredRate;

    final completedOrders =
        orderProv.orders.where((o) => o.isCompleted).toList();
    final totalRevenue =
        completedOrders.fold<double>(0.0, (s, o) => s + o.total);

    final weekData = _buildWeekData(allItems, orderProv.orders);

    final totalOrdersCount = orderProv.orders.length;
    final completedOrdersCount = completedOrders.length;
    final avgOrderValue = completedOrders.isEmpty
        ? 0.0
        : completedOrders.fold<double>(0, (s, o) => s + o.total) /
            completedOrders.length;
    final activeListingsCount = allItems
        .where((i) =>
            i.status == 'available' &&
            i.quantityAvailable > 0 &&
            i.daysUntilExpiry >= 0)
        .length;

    return Scaffold(
      backgroundColor: _kBg,
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: _kPrimary))
          : CustomScrollView(
              slivers: [
                // ── Header + stat cards (single column = no sliver gap) ──
                SliverToBoxAdapter(
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 18),
                            decoration: BoxDecoration(
                              color: _kPrimary,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: _kPrimary.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Dashboard',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: _kWhite,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'All-time performance overview',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 13,
                                    color: _kWhite.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: EdgeInsets.zero,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.5,
                            children: [
                              _StatCard(
                                icon: Icons.recycling_outlined,
                                value: '${recoveredRate.round()}%',
                                label: 'Recovered Rate',
                                color: _kPrimary,
                                iconBorderColor: _kPrimary,
                                iconBgColor: _kLightGreen,
                              ),
                              _StatCard(
                                icon: Icons.delete_outline,
                                value: '${wasteRate.round()}%',
                                label: 'Waste Rate',
                                color: _kRed,
                                iconBorderColor: _kRed,
                                iconBgColor: _kRedLight,
                              ),
                              _StatCard(
                                icon: Icons.payments_outlined,
                                value:
                                    '${totalRevenue.toStringAsFixed(2)} JOD',
                                label: 'Total Revenue',
                                color: _kPrimary,
                                iconBorderColor: _kPrimary,
                                iconBgColor: _kLightGreen,
                              ),
                              _StatCard(
                                icon: Icons.inventory_2_outlined,
                                value: '$totalSurplus',
                                label: 'Total Surplus',
                                color: _kOrange,
                                iconBorderColor: _kOrange,
                                iconBgColor: _kOrangeLight,
                              ),
                            ],
                          ),
                          Center(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => setState(() =>
                                    _secondaryInsightsExpanded =
                                        !_secondaryInsightsExpanded),
                                borderRadius: BorderRadius.circular(24),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 4, horizontal: 20),
                                  child: Icon(
                                    _secondaryInsightsExpanded
                                        ? Icons.keyboard_arrow_up
                                        : Icons.keyboard_arrow_down,
                                    color: _kPrimary,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeInOut,
                            alignment: Alignment.topCenter,
                            child: _secondaryInsightsExpanded
                                ? GridView.count(
                                    crossAxisCount: 2,
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    padding: EdgeInsets.zero,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 1.5,
                                    children: [
                                      _StatCard(
                                        icon: Icons.shopping_bag_outlined,
                                        value: '$totalOrdersCount',
                                        label: 'Total Orders',
                                        color: _kPrimary,
                                        iconBorderColor: _kPrimary,
                                        iconBgColor: _kLightGreen,
                                      ),
                                      _StatCard(
                                        icon: Icons.check_circle_outline,
                                        value: '$completedOrdersCount',
                                        label: 'Completed Orders',
                                        color: _kBlue,
                                        iconBorderColor: _kBlue,
                                        iconBgColor: const Color(0xFFDBEAFE),
                                      ),
                                      _StatCard(
                                        icon: Icons.receipt_long_outlined,
                                        value:
                                            '${avgOrderValue.toStringAsFixed(2)} JOD',
                                        label: 'Avg Order Value',
                                        color: _kPrimary,
                                        iconBorderColor: _kPrimary,
                                        iconBgColor: _kLightGreen,
                                      ),
                                      _StatCard(
                                        icon: Icons.storefront_outlined,
                                        value: '$activeListingsCount',
                                        label: 'Active Listings',
                                        color: _kOrange,
                                        iconBorderColor: _kOrange,
                                        iconBgColor: _kOrangeLight,
                                      ),
                                    ],
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Weekly bar chart ──────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: _SectionHeader(
                      title: 'Last 7 Days — Items Overview',
                      icon: Icons.bar_chart_outlined,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: _WeeklyBarChart(weekData: weekData),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LegendDot(color: _kPrimary, label: 'Listed'),
                        const SizedBox(width: 20),
                        _LegendDot(color: _kBlue, label: 'Sold'),
                      ],
                    ),
                  ),
                ),

                // ── Pie chart ─────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    child: _SectionHeader(
                      title: 'Item Distribution',
                      icon: Icons.pie_chart_outline,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                    child: dispositionTotal == 0
                        ? _EmptyChart(message: 'No item data yet.')
                        : _DistributionPieChart(
                            sold: surplusUnitsRedeemed,
                            donated: totalDonated,
                            wasted: totalWasted,
                          ),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ),
    );
  }

  /// Build per-day listed / sold counts for the last 7 days.
  ///
  /// Listed = surplus units logged on the app that day (produced − walk-in).
  /// Sold = completed that day (picked up / delivered; by status update time).
  List<_DayData> _buildWeekData(
    List<SurplusItem> items,
    List<AppOrder> orders,
  ) {
    final today = DateTime.now();
    return List.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      final dayStart = DateTime(day.year, day.month, day.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      bool isOnDay(DateTime t) =>
          !t.isBefore(dayStart) && t.isBefore(dayEnd);

      // Surplus items created on this calendar day (by createdAt).
      final dayItems = items.where((item) {
        final created = item.createdAt;
        if (created == null) return false;
        return isOnDay(created);
      }).toList();

      final listed = dayItems.fold<int>(0, (s, item) {
        final surp = item.producedQuantity - item.soldQuantity;
        return s + (surp > 0 ? surp : 0);
      });

      final sold = orders
          .where((o) => o.countsTowardAppSold && isOnDay(o.updatedAt))
          .fold<int>(
            0,
            (s, o) =>
                s + o.items.fold<int>(0, (t, line) => t + line.quantity),
          );

      return _DayData(
        label: _shortDay(day.weekday),
        listed: listed,
        sold: sold,
      );
    });
  }

  String _shortDay(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[weekday - 1];
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _DayData {
  final String label;
  final int listed;
  final int sold;
  const _DayData({
    required this.label,
    required this.listed,
    required this.sold,
  });
}

// ── Widgets ───────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _kPrimary),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.roboto(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _kDarkText,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final Color iconBorderColor;
  final Color iconBgColor;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.iconBorderColor,
    required this.iconBgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
              color: iconBgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconBorderColor, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: color,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: _kMediumGray,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  final List<_DayData> weekData;
  const _WeeklyBarChart({required this.weekData});

  @override
  Widget build(BuildContext context) {
    final maxVal = weekData.fold<int>(0, (m, d) {
      final dayMax = d.listed > d.sold ? d.listed : d.sold;
      return dayMax > m ? dayMax : m;
    });
    final maxY = (maxVal < 5 ? 5 : maxVal + 2).toDouble();

    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(12, 16, 16, 8),
      decoration: BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => _kDarkText,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final labels = ['Listed', 'Sold'];
                return BarTooltipItem(
                  '${labels[rodIndex]}: ${rod.toY.toInt()}',
                  GoogleFonts.roboto(color: _kWhite, fontSize: 11),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= weekData.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      weekData[idx].label,
                      style: GoogleFonts.roboto(
                        fontSize: 11,
                        color: _kMediumGray,
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: maxY / 4,
                getTitlesWidget: (value, _) => Text(
                  value.toInt().toString(),
                  style: GoogleFonts.roboto(
                    fontSize: 10,
                    color: _kMediumGray,
                  ),
                ),
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => FlLine(
              color: _kBorderGray,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(weekData.length, (i) {
            final d = weekData[i];
            return BarChartGroupData(
              x: i,
              barsSpace: 4,
              barRods: [
                BarChartRodData(
                  toY: d.listed.toDouble(),
                  color: _kPrimary,
                  width: 10,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
                BarChartRodData(
                  toY: d.sold.toDouble(),
                  color: _kBlue,
                  width: 10,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _DistributionPieChart extends StatelessWidget {
  final int sold;
  final int donated;
  final int wasted;

  const _DistributionPieChart({
    required this.sold,
    required this.donated,
    required this.wasted,
  });

  int get _segmentTotal => sold + donated + wasted;

  String _pct(int value) {
    final t = _segmentTotal;
    if (t <= 0) return '0%';
    return '${(value / t * 100).round()}%';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 55,
                sections: [
                  if (sold > 0)
                    PieChartSectionData(
                      value: sold.toDouble(),
                      color: _kBlue,
                      title: _pct(sold),
                      radius: 52,
                      titleStyle: GoogleFonts.roboto(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _kWhite,
                      ),
                    ),
                  if (donated > 0)
                    PieChartSectionData(
                      value: donated.toDouble(),
                      color: _kOrange,
                      title: _pct(donated),
                      radius: 52,
                      titleStyle: GoogleFonts.roboto(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _kWhite,
                      ),
                    ),
                  if (wasted > 0)
                    PieChartSectionData(
                      value: wasted.toDouble(),
                      color: _kRed,
                      title: _pct(wasted),
                      radius: 52,
                      titleStyle: GoogleFonts.roboto(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _kWhite,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              _LegendDot(color: _kBlue, label: 'Sold ($sold)'),
              _LegendDot(color: _kOrange, label: 'Donated ($donated)'),
              if (wasted > 0)
                _LegendDot(color: _kRed, label: 'Wasted ($wasted)'),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.roboto(fontSize: 12, color: _kMediumGray),
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  final SurplusItem item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    String statusLabel;
    switch (item.status) {
      case 'donated':
        statusColor = _kOrange;
        statusLabel = 'Donated';
        break;
      case 'sold':
        statusColor = _kBlue;
        statusLabel = 'Sold';
        break;
      default:
        statusColor = _kPrimary;
        statusLabel = 'Active';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _kDarkText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Surplus ${item.surplusQuantity} · Produced ${item.producedQuantity} · '
                  'Walk-in sold ${item.soldQuantity} · '
                  '${item.listingType == 'sale' ? '${item.discountedPrice.toStringAsFixed(2)} JOD' : 'Donation'}',
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: _kMediumGray,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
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

class _EmptyChart extends StatelessWidget {
  final String message;
  const _EmptyChart({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorderGray),
      ),
      child: Column(
        children: [
          Icon(Icons.bar_chart_outlined, size: 40,
              color: _kMediumGray.withValues(alpha: 0.4)),
          const SizedBox(height: 10),
          Text(
            message,
            style: GoogleFonts.roboto(fontSize: 14, color: _kMediumGray),
          ),
        ],
      ),
    );
  }
}
