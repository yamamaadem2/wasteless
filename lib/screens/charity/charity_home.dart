import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/donation_provider.dart';
import '../../providers/donation_cart_provider.dart';
import '../../services/app_notification_service.dart';
import '../../models/donation.dart';
import '../../widgets/item_image_thumbnail.dart';
import 'charity_history.dart';
import 'charity_settings.dart';
import 'donation_cart_screen.dart';

// ── Design tokens (mirrors business_home palette) ─────────────────────────────
const _kPrimary     = Color(0xFF519A66);
const _kLightGreen  = Color(0xFFE8F5E9);
const _kDarkText    = Color(0xFF1F2937);
const _kMediumGray  = Color(0xFF6B7280);
const _kBorderGray  = Color(0xFFE5E7EB);
const _kWhite       = Color(0xFFFFFFFF);
const _kBg          = Color(0xFFF9FAFB);
const _kErr         = Color(0xFFEF4444);

// ── Shell ─────────────────────────────────────────────────────────────────────

class CharityHome extends StatefulWidget {
  const CharityHome({super.key});

  @override
  State<CharityHome> createState() => _CharityHomeState();
}

class _CharityHomeState extends State<CharityHome> {
  int _currentIndex = 0;
  static const int _tabCount = 4; // Changed from 3 to 4

  int get _safeTabIndex => _currentIndex.clamp(0, _tabCount - 1);

  @override
  Widget build(BuildContext context) {
    return Consumer<DonationCartProvider>(
      builder: (context, cartProv, _) {
        return Scaffold(
          body: IndexedStack(
            index: _safeTabIndex,
            children: [
              const _HomeTab(),
              DonationCartScreen(
                onBack: () => setState(() => _currentIndex = 0),
              ),
              const CharityHistory(),
              const CharitySettings(),
            ],
          ),
          bottomNavigationBar: SizedBox(
            height: 72,
            child: BottomNavigationBar(
              currentIndex: _safeTabIndex,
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
                    label: ''),
                BottomNavigationBarItem(
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.shopping_cart_outlined),
                        if (cartProv.itemCount > 0)
                          Positioned(
                            right: -6,
                            top: -6,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: _kErr,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              child: Text(
                                '${cartProv.itemCount}',
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: _kWhite,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                    activeIcon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(Icons.shopping_cart),
                        if (cartProv.itemCount > 0)
                          Positioned(
                            right: -6,
                            top: -6,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: _kErr,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              child: Text(
                                '${cartProv.itemCount}',
                                style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: _kWhite,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    ),
                    label: ''),
                const BottomNavigationBarItem(
                    icon: Icon(Icons.history_outlined),
                    activeIcon: Icon(Icons.history),
                    label: ''),
                const BottomNavigationBarItem(
                    icon: Icon(Icons.settings_outlined),
                    activeIcon: Icon(Icons.settings),
                    label: ''),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── Home tab ──────────────────────────────────────────────────────────────────

class _HomeTab extends StatefulWidget {
  const _HomeTab();

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  String? _lastStreamedId;
  /// Start donation streams once when charity id is known (not on every rebuild).
  String? _lastSyncedCharityId;
  bool _charityFeedsStartInFlight = false;
  final ScrollController _scrollCtrl = ScrollController();
  static const _kPageSize = 15;
  int _visibleDonationCount = _kPageSize;
  final GlobalKey _donationsEndKey = GlobalKey();
  double _donationsEndOpacity = 0;
  Timer? _donationsEndTimer;
  double _lastScrollPixels = 0;
  bool _didScrollDown = false;
  bool _donationsEndWasVisible = false;
  bool _hintCheckScheduled = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _donationsEndTimer?.cancel();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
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

  void _flashDonationsHint() {
    _donationsEndTimer?.cancel();
    setState(() => _donationsEndOpacity = 1);
    _donationsEndTimer = Timer(const Duration(milliseconds: 2000), () {
      if (mounted) setState(() => _donationsEndOpacity = 0);
    });
  }

  void _checkDonationsEndHint({required bool hasMoreDonations}) {
    if (!_didScrollDown) return;

    final visible = !hasMoreDonations &&
        _rectOverlapsViewport(_donationsEndKey.currentContext);

    if (visible && !_donationsEndWasVisible) {
      _flashDonationsHint();
    }
    _donationsEndWasVisible = visible;
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    final delta = pos.pixels - _lastScrollPixels;
    if (delta < -40) {
      _donationsEndWasVisible = false;
    }
    if (delta > 2) {
      _didScrollDown = true;
    }
    _lastScrollPixels = pos.pixels;

    if (pos.pixels >= pos.maxScrollExtent - 300) {
      setState(() => _visibleDonationCount += _kPageSize);
    }

    if (!_hintCheckScheduled) {
      _hintCheckScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _hintCheckScheduled = false;
        if (!mounted) return;
        final auth    = Provider.of<AuthProvider>(context, listen: false);
        final donProv = Provider.of<DonationProvider>(context, listen: false);
        final charityId = auth.currentUser?.id ?? '';
        final browseItems = _browseDonationsForHome(donProv.availableDonations);
        final hasMoreDonations = browseItems.length > _visibleDonationCount;
        _checkDonationsEndHint(hasMoreDonations: hasMoreDonations);
      });
    }
  }

  /// Open listings only — after a charity requests pickup, the row moves to
  /// [CharityHistory] (Your requests tab).
  static List<Donation> _browseDonationsForHome(List<Donation> available) {
    final browse = available
        .where((d) => d.status != DonationStatus.cancelled)
        .toList();
    browse.sort((a, b) {
      final byTime = b.createdAt.compareTo(a.createdAt);
      if (byTime != 0) return byTime;
      return a.id.compareTo(b.id);
    });
    return browse;
  }

  /// Matches Firestore charity fields tied to Firebase Auth uid.
  String _charityUserId(AuthProvider auth) {
    return FirebaseAuth.instance.currentUser?.uid ??
        auth.currentUser?.id ??
        '';
  }

  void _startStream() {
    if (!mounted) return;
    final auth    = Provider.of<AuthProvider>(context, listen: false);
    final donProv = Provider.of<DonationProvider>(context, listen: false);
    final id      = _charityUserId(auth);
    if (id.isEmpty) return;

    // Restart when the signed-in charity changes, or when subscriptions were
    // torn down (e.g. cancelAllStreams on auth refresh) while the tab state
    // still holds the previous [_lastStreamedId].
    final needsRestart =
        id != _lastStreamedId || !donProv.charityHomeStreamsActiveFor(id);

    if (!needsRestart) return;
    if (_charityFeedsStartInFlight) return;

    _lastStreamedId = id;
    _charityFeedsStartInFlight = true;
    // Load persisted declined IDs before starting the stream so the
    // filter is in place before the first snapshot arrives.
    donProv.loadDeclinedDonations(id).then((_) {
      if (!mounted) return;
      donProv.streamAvailableDonations();
      donProv.streamCharityDonations(id);
      donProv.fetchAvailableDonations();
      if (mounted) {
        AppNotificationService.showUnreadSnackBars(context, id);
      }
    }).whenComplete(() {
      _charityFeedsStartInFlight = false;
    });
  }

  String _formatHeaderDate(DateTime d) {
    const days   = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final auth    = Provider.of<AuthProvider>(context);
    final donProv = Provider.of<DonationProvider>(context);

    final charityId = _charityUserId(auth);
    if (charityId.isEmpty) {
      _lastSyncedCharityId = null;
    } else if (charityId != _lastSyncedCharityId) {
      _lastSyncedCharityId = charityId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startStream();
      });
    } else if (!donProv.charityHomeStreamsActiveFor(charityId)) {
      // Same user still signed in but feeds were torn down (e.g. cancelAllStreams).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startStream();
      });
    }

    final orgName   = auth.currentUser?.organizationName ?? 'Organization';
    final now       = DateTime.now();

    final browseItems = _browseDonationsForHome(donProv.availableDonations);
    final visibleDonations = browseItems.take(_visibleDonationCount).toList();
    final hasMoreDonations = browseItems.length > _visibleDonationCount;

    return Consumer<DonationCartProvider>(
      builder: (context, cartProv, _) {
        return Scaffold(
          backgroundColor: _kBg,
          body: CustomScrollView(
            controller: _scrollCtrl,
            slivers: [
              // ── Header ──────────────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _buildHeader(
                  orgName,
                  now,
                  logoUrl: auth.currentUser?.logoUrl,
                ),
              ),

              // ── Donations section header ─────────────────────────────────────
              SliverToBoxAdapter(
                child: _sectionHeader(
                  icon: Icons.inventory_2_outlined,
                  title: 'Items',
                  count: browseItems.length,
                ),
              ),

          if (donProv.error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _kErr.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: _kErr, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          donProv.error!,
                          style: GoogleFonts.roboto(
                              fontSize: 12, color: _kErr),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── Loading / empty / list ────────────────────────────────────────
          if (donProv.isLoading && browseItems.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator(color: _kPrimary)),
              ),
            )
          else if (browseItems.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: _emptyCard(
                  icon: Icons.inventory_2_outlined,
                  title: 'No items yet',
                  subtitle:
                      'Items from businesses will appear here in real time.',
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
                    child: _DonationCard(
                      key: ValueKey<String>(visibleDonations[i].id),
                      donation: visibleDonations[i],
                      charityId: charityId,
                      charityName: orgName,
                    ),
                  ),
                  childCount: visibleDonations.length,
                ),
              ),
            ),
            // ── Load-more footer ─────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: KeyedSubtree(
                    key: _donationsEndKey,
                    child: hasMoreDonations
                        ? const SizedBox(
                            height: 44,
                            child: Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: _kPrimary),
                              ),
                            ),
                          )
                        : AnimatedOpacity(
                            opacity: _donationsEndOpacity,
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.easeOut,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                'No more items',
                                style: GoogleFonts.roboto(
                                    fontSize: 12, color: _kMediumGray),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
        );
      },
    );
  }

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
          Text(title,
              style: GoogleFonts.roboto(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _kMediumGray)),
          const SizedBox(height: 4),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.roboto(
                  fontSize: 12, color: _kMediumGray.withValues(alpha: 0.7))),
        ],
      ),
    );
  }

  Widget _buildHeader(String orgName, DateTime now, {String? logoUrl}) {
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
                fallbackIcon: Icons.volunteer_activism_outlined,
                size: 48,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, $orgName!',
                      style: GoogleFonts.dmSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _kWhite),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatHeaderDate(now),
                      style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: _kWhite.withValues(alpha: 0.85)),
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

// ── Donation card ─────────────────────────────────────────────────────────────

class _DonationCard extends StatefulWidget {
  final Donation donation;
  final String charityId;
  final String charityName;

  const _DonationCard({
    super.key,
    required this.donation,
    required this.charityId,
    required this.charityName,
  });

  @override
  State<_DonationCard> createState() => _DonationCardState();
}

class _DonationCardState extends State<_DonationCard> {
  bool _isProcessing = false;

  Future<void> _requestPickup() async {
    setState(() => _isProcessing = true);
    final donProv = context.read<DonationProvider>();
    final cartProv = context.read<DonationCartProvider>();
    final authUser = context.read<AuthProvider>().currentUser;
    final success = await donProv.requestPickup(
      donationId: widget.donation.id,
      charityId: widget.charityId,
      charityName: widget.charityName,
      charityPhone: authUser?.phone,
      charityEmail: authUser?.email,
    );
    if (mounted) {
      setState(() => _isProcessing = false);
      if (success) {
        // Request Now claims the full listing; drop any partial cart quantity.
        if (cartProv.isInCart(widget.donation.id)) {
          cartProv.removeFromCart(widget.donation.id);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: _kWhite),
                SizedBox(width: 8),
                Text('Pickup requested'),
              ],
            ),
            backgroundColor: _kPrimary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _addToCart() {
    final cartProv = context.read<DonationCartProvider>();
    cartProv.addToCart(widget.donation, quantity: 1);
  }

  Future<void> _complete() async {
    setState(() => _isProcessing = true);
    await context.read<DonationProvider>().completeDonation(widget.donation.id);
    if (mounted) setState(() => _isProcessing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DonationCartProvider>(
      builder: (context, cartProv, _) {
        return _buildCard(widget.donation, cartProv);
      },
    );
  }

  Widget _buildCard(Donation d, DonationCartProvider cartProv) {
    final isAvailable = d.status == DonationStatus.available;
    final isAwaitingBusiness = d.status == DonationStatus.pending;
    final isAccepted = d.status == DonationStatus.accepted;
    final isReadyForPickup = d.status == DonationStatus.readyForPickup;
    final isRejected = d.status == DonationStatus.rejected;
    final isCompleted = d.status == DonationStatus.completed;
    final isInCart = cartProv.isInCart(d.id);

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
            // ── Row 1: item name + status badge ──────────────────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    d.itemName,
                    style: GoogleFonts.roboto(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _kDarkText,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _statusBadge(d),
              ],
            ),

            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: _kBorderGray),
            const SizedBox(height: 10),

            // ── Business + qty ────────────────────────────────────────────
            _detailRow(Icons.storefront_outlined,
                '${d.businessName} · ${d.quantity} items'),
            const SizedBox(height: 5),

            // ── Location ──────────────────────────────────────────────────
            _detailRow(Icons.location_on_outlined, d.businessArea),

            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: _kBorderGray),
            const SizedBox(height: 10),

            // ── Action area ───────────────────────────────────────────────
            if (_isProcessing)
              const Center(
                child: SizedBox(
                  height: 28,
                  width: 28,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: _kPrimary),
                ),
              )
            else if (isAvailable)
              Column(
                children: [
                  if (isInCart)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: _kLightGreen,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.shopping_cart, size: 16, color: _kPrimary),
                          const SizedBox(width: 6),
                          Text(
                            'In cart',
                            style: GoogleFonts.roboto(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _kPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isInCart 
                              ? () => cartProv.removeFromCart(d.id)
                              : _addToCart,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: isInCart ? _kErr : _kPrimary),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isInCart ? Icons.remove_shopping_cart : Icons.add_shopping_cart,
                                size: 16,
                                color: isInCart ? _kErr : _kPrimary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isInCart ? 'Remove' : 'Add to Cart',
                                style: GoogleFonts.roboto(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: isInCart ? _kErr : _kPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _requestPickup,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kPrimary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6)),
                          ),
                          child: Text('Request Now',
                              style: GoogleFonts.roboto(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: _kWhite)),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            else if (isAwaitingBusiness)
              Text(
                'Waiting for the business to accept or reject your request.',
                textAlign: TextAlign.center,
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _kMediumGray,
                  height: 1.35,
                ),
              )
            else if (isAccepted)
              Text(
                'Accepted. The business will mark this as ready when you can collect it.',
                textAlign: TextAlign.center,
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _kMediumGray,
                  height: 1.35,
                ),
              )
            else if (isReadyForPickup)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _complete,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kPrimary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                  ),
                  child: Text('Mark as Picked Up',
                      style: GoogleFonts.roboto(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _kWhite)),
                ),
              )
            else if (isRejected)
              Text(
                'The business declined this pickup request.',
                textAlign: TextAlign.center,
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFEF4444),
                  height: 1.35,
                ),
              )
            else if (isCompleted)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle,
                      size: 16, color: _kPrimary),
                  const SizedBox(width: 6),
                  Text(
                    'Picked Up',
                    style: GoogleFonts.roboto(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _kPrimary,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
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

  static Widget _statusBadge(Donation d) {
    final String label;
    final Color  bg;
    final Color  fg;
    switch (d.status) {
      case DonationStatus.available:
        label = 'Available';
        bg    = _kLightGreen;
        fg    = _kPrimary;
        break;
      case DonationStatus.pending:
        label = 'Pending';
        bg    = const Color(0xFFFEF3C7);
        fg    = const Color(0xFFD97706);
        break;
      case DonationStatus.accepted:
        label = 'Accepted';
        bg    = const Color(0xFFE8F5E9);
        fg    = _kPrimary;
        break;
      case DonationStatus.rejected:
        label = 'Rejected';
        bg    = const Color(0xFFFEE2E2);
        fg    = const Color(0xFFDC2626);
        break;
      case DonationStatus.readyForPickup:
        label = 'Ready for Pickup';
        bg    = const Color(0xFFEFF6FF);
        fg    = const Color(0xFF2563EB);
        break;
      case DonationStatus.completed:
        label = 'Completed';
        bg    = const Color(0xFFEFF6FF);
        fg    = const Color(0xFF2563EB);
        break;
      case DonationStatus.cancelled:
        label = 'Cancelled';
        bg    = const Color(0xFFFEE2E2);
        fg    = const Color(0xFFDC2626);
        break;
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
