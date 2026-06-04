import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../../theme/app_theme.dart';
import '../../widgets/filter_chip.dart';
import '../../providers/cart_provider.dart';
import '../../providers/business_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../../providers/customer_order_provider.dart';
import '../../services/app_notification_service.dart';
import '../../widgets/item_image_thumbnail.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_location_provider.dart';
import '../../services/location_service.dart';
import 'cart_screen.dart';
import 'customer_orders.dart';
import 'customer_settings.dart';
import 'customer_green_header_card.dart';

Future<void> waitForFirebaseAuth() async {
  final auth = firebase_auth.FirebaseAuth.instance;
  if (auth.currentUser != null) return;
  try {
    await auth
        .authStateChanges()
        .firstWhere((user) => user != null)
        .timeout(const Duration(seconds: 8));
  } catch (_) {
    for (var i = 0; i < 15; i++) {
      await Future.delayed(const Duration(milliseconds: 200));
      if (auth.currentUser != null) return;
    }
  }
}

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _currentIndex = 0;
  String _selectedFilter = 'All';
  final TextEditingController _searchController = TextEditingController();
  final List<String> _filters = ['All', 'Restaurants', 'Cafés', 'Bakeries', 'Supermarkets'];
  bool _exploreBootstrapped = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.primaryFocus?.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrapExplore());
  }

  /// Firebase Auth restores the session asynchronously on cold start; wait before
  /// Firestore queries or they fail with permission-denied and Explore stays empty.
  Future<void> _bootstrapExplore() async {
    await waitForFirebaseAuth();
    if (!mounted) return;

    final locationProvider = context.read<CustomerLocationProvider>();
    final auth = context.read<AuthProvider>();
    await locationProvider.loadCustomerHomeCoordinates(auth.currentUserId);
    if (!mounted) return;

    // Fetch businesses in parallel with GPS — don't block listings on location permission.
    context.read<BusinessProvider>().streamBusinessesWithActiveListings();
    context.read<SurplusItemProvider>().streamAvailableSurplusItems();
    final customerId = auth.currentUserId ?? '';
    if (customerId.isNotEmpty) {
      context.read<CustomerOrderProvider>().streamCustomerOrders(customerId);
      if (mounted) {
        AppNotificationService.showUnreadSnackBars(context, customerId);
      }
    }
    await locationProvider.getCurrentLocation();

    if (!mounted) return;
    setState(() => _exploreBootstrapped = true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final itemCount = cartProvider.itemCount;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: _buildCurrentTab(),
      bottomNavigationBar: SizedBox(
        height: 72,
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          selectedFontSize: 0,
          unselectedFontSize: 0,
          iconSize: 26,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore),
              label: '',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                label: Text('$itemCount'),
                isLabelVisible: itemCount > 0,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              activeIcon: Badge(
                label: Text('$itemCount'),
                isLabelVisible: itemCount > 0,
                child: const Icon(Icons.shopping_cart),
              ),
              label: '',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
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

  Widget _buildCurrentTab() {
    switch (_currentIndex) {
      case 0:
        return _ExploreTab(
          isBootstrapped: _exploreBootstrapped,
          searchController: _searchController,
          selectedFilter: _selectedFilter,
          filters: _filters,
          onFilterChanged: (filter) {
            setState(() {
              _selectedFilter = filter;
            });
          },
        );
      case 1:
        return CartScreen(
          onBack: () => setState(() => _currentIndex = 0),
        );
      case 2:
        return const CustomerOrders();
      case 3:
        return const CustomerSettings();
      default:
        return const SizedBox.shrink();
    }
  }
}

class _ExploreTab extends StatefulWidget {
  final bool isBootstrapped;
  final TextEditingController searchController;
  final String selectedFilter;
  final List<String> filters;
  final Function(String) onFilterChanged;

  const _ExploreTab({
    required this.isBootstrapped,
    required this.searchController,
    required this.selectedFilter,
    required this.filters,
    required this.onFilterChanged,
  });

  @override
  State<_ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<_ExploreTab> {
  @override
  void initState() {
    super.initState();
    widget.searchController.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _retryFetchIfEmpty());
  }

  Future<void> _retryFetchIfEmpty() async {
    if (!mounted) return;
    final businessProvider = context.read<BusinessProvider>();
    if (businessProvider.isLoading || businessProvider.listings.isNotEmpty) {
      return;
    }
    await waitForFirebaseAuth();
    if (!mounted) return;
    context.read<BusinessProvider>().streamBusinessesWithActiveListings();
  }

  void _onSearchChanged() => setState(() {});

  @override
  void didUpdateWidget(_ExploreTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Rebuild when the parent pushes a new filter or search controller
    if (oldWidget.selectedFilter != widget.selectedFilter ||
        oldWidget.searchController != widget.searchController) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.searchController.removeListener(_onSearchChanged);
    super.dispose();
  }

  static String _exploreEmptyMessage({
    required BusinessProvider businessProvider,
    required CustomerLocationProvider locationProvider,
    required int typeSearchMatchCount,
  }) {
    if (businessProvider.listings.isEmpty) {
      return 'No shops have active listings right now. Pull down to refresh.';
    }
    if (!locationProvider.hasProximityReference) {
      return locationProvider.error ??
          'Turn on location to see shops near you.';
    }
    if (typeSearchMatchCount == 0) {
      return 'No businesses match your search or filters.';
    }
    final radius = LocationService.nearbyBusinessRadiusKm;
    final radiusLabel = radius == radius.roundToDouble()
        ? '${radius.toInt()}'
        : radius.toStringAsFixed(1);
    return 'No shops within $radiusLabel km. Try a different filter or check back later.';
  }

  Widget _exploreStatusBlock({required Widget child}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
      child: child,
    );
  }

  // Maps filter chip label → lowercase keyword to match against business type
  static const Map<String, String> _filterKeywords = {
    'Restaurants': 'restaurant',
    'Cafés': 'cafe',
    'Bakeries': 'baker',
    'Supermarkets': 'supermarket',
  };

  @override
  Widget build(BuildContext context) {
    final businessProvider = context.watch<BusinessProvider>();
    final locationProvider = context.watch<CustomerLocationProvider>();

    // Client-side filter by type, search query, and proximity
    final query = widget.searchController.text.toLowerCase().trim();
    final keyword = _filterKeywords[widget.selectedFilter];
    bool matchesTypeAndSearch(BusinessListing b) {
      final matchesFilter = widget.selectedFilter == 'All' ||
          (keyword != null && b.type.toLowerCase().contains(keyword));
      final matchesSearch = query.isEmpty ||
          b.name.toLowerCase().contains(query) ||
          b.type.toLowerCase().contains(query) ||
          b.area.toLowerCase().contains(query);
      return matchesFilter && matchesSearch;
    }

    final refLat = locationProvider.filterLatitude;
    final refLng = locationProvider.filterLongitude;

    bool matchesNearby(BusinessListing b) {
      if (refLat == null || refLng == null) return false;
      return LocationService.isListingVisibleToCustomer(
        customerLat: refLat,
        customerLng: refLng,
        businessLat: b.latitude,
        businessLng: b.longitude,
        businessArea: b.area,
      );
    }

    var filtered = businessProvider.listings.where((b) {
      if (!matchesTypeAndSearch(b)) return false;
      return matchesNearby(b);
    }).toList();

    final typeSearchMatches =
        businessProvider.listings.where(matchesTypeAndSearch).length;

    // Sort: later closing time first (earliest closers at bottom). Unknown
    // closing sorts last among timed rows. Tie-break: distance, then listings.
    filtered.sort((a, b) {
      final ca = a.closingSortMinutes;
      final cb = b.closingSortMinutes;
      if (ca != null || cb != null) {
        if (ca == null) return 1;
        if (cb == null) return -1;
        final byClosing = cb.compareTo(ca);
        if (byClosing != 0) return byClosing;
      }

      if (locationProvider.hasProximityReference) {
        if (a.latitude == null || a.longitude == null) return 1;
        if (b.latitude == null || b.longitude == null) return -1;

        final distA = locationProvider.distanceToBusiness(
          latitude: a.latitude!,
          longitude: a.longitude!,
        );
        final distB = locationProvider.distanceToBusiness(
          latitude: b.latitude!,
          longitude: b.longitude!,
        );

        if (distA == null) return 1;
        if (distB == null) return -1;

        final byDist = distA.compareTo(distB);
        if (byDist != 0) return byDist;
      }

      return b.activeItemCount.compareTo(a.activeItemCount);
    });

    final rows = filtered;

    final customerName = context.watch<AuthProvider>().currentUser?.name ?? 'there';
    final now = DateTime.now();

    Future<void> onRefresh() async {
      if (!context.mounted) return;
      final loc = context.read<CustomerLocationProvider>();
      final auth = context.read<AuthProvider>();
      await waitForFirebaseAuth();
      if (!context.mounted) return;
      await loc.loadCustomerHomeCoordinates(auth.currentUserId);
      if (!context.mounted) return;
      context.read<BusinessProvider>().refreshBusinessesWithActiveListings();
      context.read<SurplusItemProvider>().streamAvailableSurplusItems();
      await loc.getCurrentLocation();
    }

    final awaitingBootstrap = !widget.isBootstrapped;
    final awaitingLocation = locationProvider.isLoading &&
        !locationProvider.hasProximityReference;
    final awaitingBusinesses = businessProvider.isLoading;
    final showExploreLoading =
        awaitingBootstrap || awaitingLocation || awaitingBusinesses;

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: bottomInset + 24),
          children: [
            CustomerGreenHeader.withDate(
              title: 'Hello, $customerName!',
              date: now,
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  TextField(
                    controller: widget.searchController,
                    scrollPadding: const EdgeInsets.only(bottom: 160),
                    decoration: InputDecoration(
                      hintText: 'Search food or restaurants...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.primary,
                      ),
                      filled: true,
                      fillColor: AppColors.inputFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 40,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.filters.length,
                      itemBuilder: (context, index) {
                        final filter = widget.filters[index];
                        return Padding(
                          padding: EdgeInsets.only(
                            right: index < widget.filters.length - 1 ? 8 : 0,
                          ),
                          child: AppFilterChip(
                            label: filter,
                            isSelected: widget.selectedFilter == filter,
                            onTap: () => widget.onFilterChanged(filter),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (showExploreLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (businessProvider.error != null)
              _exploreStatusBlock(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: AppColors.error,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load businesses',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body(context).copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () => context
                          .read<BusinessProvider>()
                          .refreshBusinessesWithActiveListings(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (rows.isEmpty)
              _exploreStatusBlock(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      !locationProvider.hasProximityReference
                          ? Icons.location_off_outlined
                          : Icons.storefront_outlined,
                      size: 48,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _exploreEmptyMessage(
                        businessProvider: businessProvider,
                        locationProvider: locationProvider,
                        typeSearchMatchCount: typeSearchMatches,
                      ),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body(context).copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (!locationProvider.hasProximityReference) ...[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => context
                            .read<CustomerLocationProvider>()
                            .getCurrentLocation(),
                        icon: const Icon(Icons.my_location),
                        label: const Text('Enable location'),
                      ),
                    ],
                  ],
                ),
              )
            else
              ...rows.map(
                (listing) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _BusinessListingCard(
                    listing: listing,
                    distance: locationProvider.hasProximityReference &&
                            listing.latitude != null &&
                            listing.longitude != null
                        ? locationProvider.distanceToBusiness(
                            latitude: listing.latitude!,
                            longitude: listing.longitude!,
                          )
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BusinessListingCard extends StatelessWidget {
  final BusinessListing listing;
  final double? distance;

  const _BusinessListingCard({
    required this.listing,
    this.distance,
  });

  @override
  Widget build(BuildContext context) {
    final closed = listing.isClosed;

    // Colours adapt based on open/closed state
    const Color nameColor = Color(0xFF1F2937);
    final Color subtextColor = closed
        ? const Color(0xFFBDBDBD)
        : AppColors.textSecondary;
    final Color iconColor = closed
        ? const Color(0xFFBDBDBD)
        : AppColors.textSecondary;

    return GestureDetector(
      onTap: closed
          ? null
          : () => context.go('/customer/business/${listing.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          // Gray tinted background when closed
          color: closed ? const Color(0xFFF5F5F5) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: closed
                ? const Color(0xFFE0E0E0)
                : const Color(0xFFE5E7EB),
          ),
          boxShadow: closed
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Store logo
              OrgLogoAvatar(
                logoUrl: listing.logoUrl,
                fallbackIcon: Icons.store_outlined,
                size: 52,
                backgroundColor: closed
                    ? const Color(0xFFE0E0E0)
                    : AppColors.primary.withValues(alpha: 0.1),
                iconColor: closed
                    ? const Color(0xFFBDBDBD)
                    : AppColors.primary,
              ),
              const SizedBox(width: 14),

              // Info column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Business name — allow two lines so long titles stay readable
                    Text(
                      listing.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                        color: closed
                            ? const Color(0xFF9E9E9E)
                            : nameColor,
                      ),
                    ),
                    if (distance != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.near_me, size: 13, color: iconColor),
                          const SizedBox(width: 2),
                          Text(
                            LocationService.formatDistance(distance!),
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: subtextColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 4),

                    // Hours / closed row
                    Row(
                      children: [
                        Icon(
                          closed
                              ? Icons.watch_later_outlined
                              : Icons.access_time_outlined,
                          size: 13,
                          color: closed
                              ? const Color(0xFFE57373)
                              : subtextColor,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            closed
                                ? listing.reopensLabel
                                : listing.closingTime.isNotEmpty
                                    ? 'Closes at ${listing.closingTime}'
                                    : 'Hours not listed',
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              height: 1.2,
                              fontWeight: closed
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: closed
                                  ? const Color(0xFFE57373)
                                  : subtextColor,
                            ),
                            maxLines: closed ? 1 : 3,
                            softWrap: !closed,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Right badge + chevron
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (closed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEEEEE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Closed',
                        style: GoogleFonts.dmSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF9E9E9E),
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${listing.activeItemCount} item${listing.activeItemCount == 1 ? '' : 's'}',
                        style: GoogleFonts.dmSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: closed
                        ? const Color(0xFFBDBDBD)
                        : AppColors.textSecondary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
