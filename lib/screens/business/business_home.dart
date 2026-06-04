import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/business_order_provider.dart';
import '../../providers/business_catalog_provider.dart';
import '../../providers/donation_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../../services/expired_listing_cleanup_service.dart';
import '../../utils/surplus_expiry.dart';
import '../../models/order.dart';
import '../../models/donation.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/business/business_donation_card.dart';
import '../../widgets/insights_icon_no_stars.dart';
import '../../widgets/item_image_thumbnail.dart';
import 'business_dashboard.dart';
import 'add_surplus_item.dart';
import 'predictions_screen.dart';
import 'business_settings.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kPrimary = Color(0xFF519A66);
const _kLightGreen = Color(0xFFE8F5E9);
const _kMediumGreen = Color(0xFF66BB6A);
const _kDarkText = Color(0xFF1F2937);
const _kMediumGray = Color(0xFF6B7280);
const _kBorderGray = Color(0xFFE5E7EB);
const _kWhite = Color(0xFFFFFFFF);
const _kBg = Color(0xFFF9FAFB);
const _kRed = Color(0xFFEF4444);
const _kRedLight = Color(0xFFFEE2E2);

// ── Shell ─────────────────────────────────────────────────────────────────────

class BusinessHome extends StatefulWidget {
  const BusinessHome({super.key});

  @override
  State<BusinessHome> createState() => _BusinessHomeState();
}

class _BusinessHomeState extends State<BusinessHome> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          _HomeTab(),
          BusinessDashboard(),
          AddSurplusItem(),
          PredictionsScreen(),
          BusinessSettings(),
        ],
      ),
      bottomNavigationBar: SizedBox(
        height: 72,
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: _kPrimary,
          unselectedItemColor: AppColors.textSecondary,
          selectedFontSize: 0,
          unselectedFontSize: 0,
          iconSize: 26,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: '',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart),
              label: '',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.add_circle_outline),
              activeIcon: Icon(Icons.add_circle),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: InsightsIconNoStars(size: 26, outlined: true),
              activeIcon: InsightsIconNoStars(size: 26, outlined: false),
              label: '',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings),
              label: '',
            ),
          ],
        ),
      ),
    );
  }
}

// ── Home tab ──────────────────────────────────────────────────────────────────

class _HomeTab extends StatefulWidget {
  const _HomeTab();

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> with WidgetsBindingObserver {
  String? _lastStreamedId;

  /// Avoids scheduling streams/fetch on every [build] (Provider rebuild spam).
  String? _lastSyncedBusinessId;

  // Scroll controller for the main CustomScrollView
  final ScrollController _scrollCtrl = ScrollController();

  // How many items are currently revealed in each list
  static const _kPageSize = 15;
  int _visibleOrderCount = _kPageSize;

  // Order status filter
  String _orderFilter = 'All';

  // Charity status filter
  String _donationFilter = 'All';

  final GlobalKey _ordersEndKey = GlobalKey();
  double _ordersEndOpacity = 0;
  Timer? _ordersEndTimer;
  double _lastScrollPixels = 0;
  bool _didScrollDown = false;
  bool _ordersEndWasVisible = false;
  bool _hintCheckScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ordersEndTimer?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startStream();
    }
  }

  static bool _rectOverlapsViewport(BuildContext? context) {
    if (context == null) return false;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final offset = box.localToGlobal(Offset.zero);
    final mq = MediaQuery.of(context);
    final top = mq.padding.top;
    final bottom = mq.size.height - mq.padding.bottom;
    final y0 = offset.dy;
    final y1 = offset.dy + box.size.height;
    return y1 > top && y0 < bottom;
  }

  void _flashOrdersHint() {
    _ordersEndTimer?.cancel();
    setState(() => _ordersEndOpacity = 1);
    _ordersEndTimer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) setState(() => _ordersEndOpacity = 0);
    });
  }

  void _checkEndHints({required bool hasMoreOrders}) {
    if (!_didScrollDown) return;

    final ordersVisible =
        !hasMoreOrders && _rectOverlapsViewport(_ordersEndKey.currentContext);

    if (ordersVisible && !_ordersEndWasVisible) {
      _flashOrdersHint();
    }

    _ordersEndWasVisible = ordersVisible;
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    final delta = pos.pixels - _lastScrollPixels;
    if (delta < -40) {
      _ordersEndWasVisible = false;
    }
    if (delta > 2) {
      _didScrollDown = true;
    }
    _lastScrollPixels = pos.pixels;

    if (pos.pixels >= pos.maxScrollExtent - 300) {
      setState(() {
        _visibleOrderCount += _kPageSize;
      });
    }

    if (!_hintCheckScheduled) {
      _hintCheckScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _hintCheckScheduled = false;
        if (!mounted || !_scrollCtrl.hasClients) return;
        final orderProv = Provider.of<BusinessOrderProvider>(
          context,
          listen: false,
        );
        final now = DateTime.now();
        final activeOrders = orderProv.activeOrders
            .where((o) => _isWithinHomeWindow(o.createdAt, now))
            .toList();
        final filteredOrders = activeOrders.where((o) {
          switch (_orderFilter) {
            case 'Pending':
              return o.isPending;
            case 'Accepted':
              return o.isAccepted;
            case 'Ready for Pickup':
              return o.isReady && !o.isDelivery;
            case 'Out for Delivery':
              return o.isReady && o.isDelivery;
            default:
              return true;
          }
        }).toList();
        final hasMoreOrders = filteredOrders.length > _visibleOrderCount;
        _checkEndHints(hasMoreOrders: hasMoreOrders);
      });
    }
  }

  /// Same date line as [charity_home._formatHeaderDate].
  String _formatHeaderDate(DateTime d) {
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
      'Dec',
    ];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }

  static const _kHomeVisibilityWindow = Duration(hours: 24);

  /// Home hub only shows orders and donation requests from the last 24 hours.
  bool _isWithinHomeWindow(DateTime anchor, DateTime now) {
    final age = now.difference(anchor);
    return !age.isNegative && age <= _kHomeVisibilityWindow;
  }

  /// Charity pickup rows and open listings from the last 24 hours.
  List<Donation> _homeDonationItems(
    DonationProvider donationProv,
    String businessId,
    DateTime now,
  ) {
    final pickup = donationProv
        .getCharityPickupRequestsForBusiness(businessId)
        .where(
          (d) => _isWithinHomeWindow(d.pickupRequestedAt ?? d.createdAt, now),
        )
        .toList();
    final pickupIds = pickup.map((d) => d.id).toSet();
    final availableRecent = donationProv
        .getDonationsByBusiness(businessId)
        .where(
          (d) =>
              d.status == DonationStatus.available &&
              _isWithinHomeWindow(d.createdAt, now) &&
              !pickupIds.contains(d.id),
        )
        .toList();

    final merged = [...pickup, ...availableRecent];
    merged.sort((a, b) {
      final ta = a.pickupRequestedAt ?? a.createdAt;
      final tb = b.pickupRequestedAt ?? b.createdAt;
      return tb.compareTo(ta);
    });
    return merged;
  }

  /// Same id chain as [getDonationsByBusiness]: Firebase Auth uid must match
  /// [Donation.businessId] in Firestore (see donation create rules).
  String _businessDonationUserId(AuthProvider auth) {
    return FirebaseAuth.instance.currentUser?.uid ??
        auth.currentUser?.id ??
        auth.currentUserId ??
        '';
  }

  /// Attaches realtime order/donation feeds when the business id first appears or changes.
  void _startStream() {
    if (!mounted) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final orderProv = Provider.of<BusinessOrderProvider>(
      context,
      listen: false,
    );
    final donationProv = Provider.of<DonationProvider>(context, listen: false);
    final id = _businessDonationUserId(auth);
    if (id.isEmpty) return;

    donationProv.ensureBusinessDonationStream(id);
    Provider.of<SurplusItemProvider>(context, listen: false)
        .streamBusinessSurplusItems(id);
    Provider.of<BusinessCatalogProvider>(context, listen: false)
        .streamCatalogItems(id);

    if (id != _lastStreamedId) {
      _lastStreamedId = id;
      orderProv.streamBusinessOrders(id);
    }

    ExpiredListingCleanupService.processBusinessExpirations(id);
  }

  /// Hides hub rows tied to expired surplus even before Firestore cleanup finishes.
  bool _donationLinkedToExpiredSurplus(
    Donation d,
    SurplusItemProvider surplusProv,
    DateTime now,
  ) {
    final sid = d.surplusItemId?.trim();
    if (sid == null || sid.isEmpty) return false;
    final items = surplusProv.items;
    final match = items.where((i) => i.id == sid);
    if (match.isEmpty) return false;
    final item = match.first;
    return item.status == 'expired' || isSurplusItemExpired(item.expiryDate, now);
  }

  bool _orderLinkedToExpiredSurplus(
    AppOrder o,
    SurplusItemProvider surplusProv,
    DateTime now,
  ) {
    for (final line in o.items) {
      if (line.itemId.isEmpty) continue;
      final match = surplusProv.items.where((i) => i.id == line.itemId);
      if (match.isEmpty) continue;
      final item = match.first;
      if (item.status == 'expired' ||
          isSurplusItemExpired(item.expiryDate, now)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final orderProv = Provider.of<BusinessOrderProvider>(context);
    final donationProv = Provider.of<DonationProvider>(context);
    final surplusProv = Provider.of<SurplusItemProvider>(context);

    final businessName = auth.currentUser?.businessName ?? 'Business';
    final businessId = _businessDonationUserId(auth);
    if (businessId.isEmpty) {
      _lastSyncedBusinessId = null;
    } else if (businessId != _lastSyncedBusinessId) {
      _lastSyncedBusinessId = businessId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startStream();
      });
    }
    final now = DateTime.now();
    final activeOrders = orderProv.activeOrders
        .where((o) => _isWithinHomeWindow(o.createdAt, now))
        .where((o) => !o.isCancelled)
        .where((o) => !_orderLinkedToExpiredSurplus(o, surplusProv, now))
        .toList();
    final homeDonations = _homeDonationItems(donationProv, businessId, now)
        .where((d) => d.status != DonationStatus.cancelled)
        .where((d) => !_donationLinkedToExpiredSurplus(d, surplusProv, now))
        .toList();

    final filteredDonations = homeDonations.where((d) {
      switch (_donationFilter) {
        case 'Available':
          return d.status == DonationStatus.available;
        case 'Pending':
          return d.status == DonationStatus.pending;
        case 'Accepted':
          return d.status == DonationStatus.accepted;
        case 'Ready for Pickup':
          return d.status == DonationStatus.readyForPickup;
        default:
          return true;
      }
    }).toList();
    
    // Apply order status filter
    final filteredOrders = activeOrders.where((o) {
      switch (_orderFilter) {
        case 'Pending':
          return o.isPending;
        case 'Accepted':
          return o.isAccepted;
        case 'Ready for Pickup':
          return o.isReady && !o.isDelivery;
        case 'Out for Delivery':
          return o.isReady && o.isDelivery;
        default:
          return true; // 'All'
      }
    }).toList();

    final totalOrders = activeOrders.length;
    final todayDonationsCount = homeDonations.length;

    // Slice to revealed window
    final visibleOrders = filteredOrders.take(_visibleOrderCount).toList();
    final hasMoreOrders = filteredOrders.length > _visibleOrderCount;

    return Scaffold(
      backgroundColor: _kBg,
      body: RefreshIndicator(
        color: _kPrimary,
        onRefresh: () async {
          final auth0 = Provider.of<AuthProvider>(context, listen: false);
          final orderP = Provider.of<BusinessOrderProvider>(
            context,
            listen: false,
          );
          final donP = Provider.of<DonationProvider>(context, listen: false);
          final rid = _businessDonationUserId(auth0);
          if (rid.isEmpty) return;
          donP.ensureBusinessDonationStream(rid);
          orderP.streamBusinessOrders(rid);
          Provider.of<SurplusItemProvider>(context, listen: false)
              .streamBusinessSurplusItems(rid);
          Provider.of<BusinessCatalogProvider>(context, listen: false)
              .streamCatalogItems(rid);
        },
        child: CustomScrollView(
          controller: _scrollCtrl,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── Header ────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: _buildHeader(
                businessName,
                now,
                logoUrl: auth.currentUser?.logoUrl,
              ),
            ),

            // ── Stat cards ────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.receipt_long_outlined,
                        value: '$totalOrders',
                        label: "Today's Orders",
                        active: totalOrders > 0,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.volunteer_activism_outlined,
                        value: '$todayDonationsCount',
                        label: "Today's Donations",
                        active: todayDonationsCount > 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Orders section header ─────────────────────────────────────
            SliverToBoxAdapter(
              child: _sectionHeader(
                icon: Icons.receipt_long_outlined,
                title: 'Orders',
                count: activeOrders.length,
              ),
            ),

            // ── Order status filter chips ─────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _OrderFilterChips(
                  selected: _orderFilter,
                  onSelected: (val) {
                    setState(() {
                      _orderFilter = val;
                      _visibleOrderCount = _kPageSize;
                      _ordersEndOpacity = 0;
                      _ordersEndWasVisible = false;
                    });
                  },
                ),
              ),
            ),

            // ── Orders error ──────────────────────────────────────────────
            if (orderProv.error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _kRed.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: _kRed, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            orderProv.error!,
                            style: GoogleFonts.roboto(
                              fontSize: 12,
                              color: _kRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // ── Orders list ───────────────────────────────────────────────
            if (orderProv.isLoading && activeOrders.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child: CircularProgressIndicator(color: _kPrimary),
                  ),
                ),
              )
            else if (filteredOrders.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: _emptyCard(
                    icon: Icons.receipt_outlined,
                    title: _orderFilter == 'All'
                        ? 'No recent orders'
                        : 'No $_orderFilter orders',
                    subtitle: _orderFilter == 'All'
                        ? 'Orders from the last 24 hours will appear here in real time.'
                        : 'No orders match this filter.',
                  ),
                ),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _OrderCard(
                        order: visibleOrders[i],
                        orderProv: orderProv,
                      ),
                    ),
                    childCount: visibleOrders.length,
                  ),
                ),
              ),
              // ── Load-more footer ─────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: KeyedSubtree(
                      key: _ordersEndKey,
                      child: hasMoreOrders
                          ? const SizedBox(
                              height: 44,
                              child: Center(
                                child: SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: _kPrimary,
                                  ),
                                ),
                              ),
                            )
                          : AnimatedOpacity(
                              opacity: _ordersEndOpacity,
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOut,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: Text(
                                  'No more orders',
                                  style: GoogleFonts.roboto(
                                    fontSize: 12,
                                    color: _kMediumGray,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],

            // ── Donation items posted today ─────────────────────────────────
            SliverToBoxAdapter(
              child: _sectionHeader(
                icon: Icons.volunteer_activism_outlined,
                title: 'Donations',
                count: homeDonations.length,
              ),
            ),

            // ── Donation status filter chips ─────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _DonationFilterChips(
                  selected: _donationFilter,
                  onSelected: (val) {
                    setState(() {
                      _donationFilter = val;
                    });
                  },
                ),
              ),
            ),

            if (donationProv.error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _kRed.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline, color: _kRed, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            donationProv.error!,
                            style: GoogleFonts.roboto(
                              fontSize: 12,
                              color: _kRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (donationProv.isLoading && homeDonations.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Center(
                    child: CircularProgressIndicator(color: _kPrimary),
                  ),
                ),
              )
            else if (filteredDonations.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: _emptyCard(
                    icon: Icons.inbox_outlined,
                    title: _donationFilter == 'All'
                        ? 'No donation requests'
                        : 'No $_donationFilter donation requests',
                    subtitle: _donationFilter == 'All'
                        ? 'Charity pickup requests and surplus items you list for donation will appear here.'
                        : 'No items match this filter.',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: BusinessDonationCard(
                        key: ValueKey<String>('donation_${filteredDonations[i].id}'),
                        donation: filteredDonations[i],
                      ),
                    ),
                    childCount: filteredDonations.length,
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  /// Section header with title and total count badge.
  Widget _sectionHeader({
    required IconData icon,
    required String title,
    required int count,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
      child: Row(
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
          if (count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: _kLightGreen,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _kPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _emptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: _kWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorderGray),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: _kMediumGray.withValues(alpha: 0.35)),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.roboto(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _kMediumGray,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.roboto(
              fontSize: 12,
              color: _kMediumGray.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  /// Matches [charity_home._buildHeader]: greeting + date, same card chrome.
  Widget _buildHeader(String businessName, DateTime now, {String? logoUrl}) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Container(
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OrgLogoAvatar(
                logoUrl: logoUrl,
                fallbackIcon: Icons.store_outlined,
                size: 48,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              Text(
                'Hello, $businessName!',
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _kWhite,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatHeaderDate(now),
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
      ),
    );
  }
}

// ── Order card (StatefulWidget for loading state) ─────────────────────────────

class _OrderCard extends StatefulWidget {
  final AppOrder order;
  final BusinessOrderProvider orderProv;

  const _OrderCard({required this.order, required this.orderProv});

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _isProcessing = false;

  Future<void> _handleAction(Future<bool> Function() action) async {
    setState(() => _isProcessing = true);
    await action();
    if (mounted) setState(() => _isProcessing = false);
  }

  void _confirmReject(BuildContext context) {
    final shortId = _shortId(widget.order.id);
    showAppConfirmDialog(
      context,
      title: 'Reject Order?',
      message:
          'Order #$shortId will be declined and the customer will be notified.',
      confirmLabel: 'Reject',
      onConfirm: () => _handleAction(
        () => widget.orderProv.rejectOrder(widget.order.id),
      ),
    );
  }

  void _confirmAccept(BuildContext context) {
    final shortId = _shortId(widget.order.id);
    showAppConfirmDialog(
      context,
      title: 'Accept Order?',
      message:
          'Order #$shortId\nTotal: ${widget.order.total.toStringAsFixed(2)} JOD',
      confirmLabel: 'Confirm',
      onConfirm: () => _handleAction(
        () => widget.orderProv.acceptOrder(widget.order.id),
      ),
    );
  }

  String _shortId(String id) => id.length >= 6
      ? id.substring(id.length - 6).toUpperCase()
      : id.toUpperCase();

  String _timeLabel(DateTime createdAt) {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final isDelivery = order.isDelivery;
    final shortId = _shortId(order.id);
    final timeLabel = _timeLabel(order.createdAt);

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
            // ── Row 1: order ID + STATUS badge + time ─────────────────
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
                _statusBadge(order),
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

            // ── Items + Total green pill ───────────────────────────────
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${item.name} × ${item.quantity}',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          color: _kDarkText,
                          height: 1.4,
                        ),
                      ),
                    ),
                    Text(
                      '${(item.unitPrice * item.quantity).toStringAsFixed(2)} JOD',
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        color: _kMediumGray,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // ── Details: fulfillment method + payment + total ──────────
            _detailRow(
              icon: isDelivery
                  ? Icons.delivery_dining_outlined
                  : Icons.store_outlined,
              text: isDelivery ? 'Delivery' : 'Pickup',
            ),
            const SizedBox(height: 5),
            // Payment row with total pill on the right
            Row(
              children: [
                Icon(
                  order.paymentMethod == 'cash'
                      ? Icons.payments_outlined
                      : Icons.credit_card_outlined,
                  size: 14,
                  color: _kMediumGray,
                ),
                const SizedBox(width: 5),
                Text(
                  order.paymentMethod == 'cash' ? 'Cash' : 'Card',
                  style: GoogleFonts.roboto(fontSize: 13, color: _kMediumGray),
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
                    'Total: ${order.total.toStringAsFixed(2)} JOD',
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _kPrimary,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: _kBorderGray),
            const SizedBox(height: 10),

            // ── Action area ───────────────────────────────────────────
            if (_isProcessing)
              const Center(
                child: SizedBox(
                  height: 28,
                  width: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: _kPrimary,
                  ),
                ),
              )
            else if (order.isPending)
              Row(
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
              )
            else if (order.isAccepted)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _handleAction(
                    () => order.isDelivery
                        ? widget.orderProv.markCompleted(order.id)
                        : widget.orderProv.markReady(order.id),
                  ),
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
                    order.isDelivery ? 'Mark as Delivered' : 'Mark as Ready',
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _kWhite,
                    ),
                  ),
                ),
              )
            else if (order.isReady)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () =>
                      _handleAction(() => widget.orderProv.markCompleted(order.id)),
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
                    order.isDelivery ? 'Mark as Delivered' : 'Mark as Picked Up',
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _kWhite,
                    ),
                  ),
                ),
              ),
            // completed — status shown in badge, no action needed
          ],
        ),
      ),
    );
  }

  // Status badge — full lifecycle progression
  Widget _statusBadge(AppOrder order) {
    final String label;
    if (order.isPending) {
      label = 'Pending';
    } else if (order.isAccepted) {
      label = 'Accepted';
    } else if (order.isReady) {
      label = order.isDelivery ? 'Out for Delivery' : 'Ready for Pickup';
    } else if (order.isCompleted) {
      label = order.isDelivery ? 'Delivered' : 'Picked Up';
    } else {
      label = order.status;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: _kLightGreen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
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
}

// ── Stat card ─────────────────────────────────────────────────────────────────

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

// ── Order filter chips ────────────────────────────────────────────────────────

class _OrderFilterChips extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const _OrderFilterChips({required this.selected, required this.onSelected});

  static const _filters = [
    'All',
    'Pending',
    'Accepted',
    'Ready for Pickup',
    'Out for Delivery',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final label = _filters[i];
          final active = label == selected;
          return GestureDetector(
            onTap: () => onSelected(label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: active ? _kPrimary : _kBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? _kPrimary : _kBorderGray,
                  width: 1.2,
                ),
              ),
              child: Text(
                label,
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? _kWhite : _kMediumGray,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Donation item filter chips ────────────────────────────────────────────────

class _DonationFilterChips extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const _DonationFilterChips({required this.selected, required this.onSelected});

  static const _filters = [
    'All',
    'Available',
    'Pending',
    'Accepted',
    'Ready for Pickup',
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final label = _filters[i];
          final active = label == selected;
          return GestureDetector(
            onTap: () => onSelected(label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: active ? _kPrimary : _kBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? _kPrimary : _kBorderGray,
                  width: 1.2,
                ),
              ),
              child: Text(
                label,
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? _kWhite : _kMediumGray,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
