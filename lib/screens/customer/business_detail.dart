import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/surplus_item_card.dart';
import '../../widgets/item_image_thumbnail.dart';
import '../../providers/cart_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../../providers/business_provider.dart';
import '../../providers/customer_location_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/location_service.dart';

class BusinessDetail extends StatefulWidget {
  final String businessId;

  const BusinessDetail({super.key, required this.businessId});

  @override
  State<BusinessDetail> createState() => _BusinessDetailState();
}

class _BusinessDetailState extends State<BusinessDetail> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final loc = context.read<CustomerLocationProvider>();
      final auth = context.read<AuthProvider>();
      await loc.loadCustomerHomeCoordinates(auth.currentUserId);
      await loc.getCurrentLocation();
      if (!mounted) return;
      context.read<SurplusItemProvider>().streamAvailableSurplusItems();
      final bp = context.read<BusinessProvider>();
      if (!bp.isLoading && bp.listings.isEmpty) {
        bp.streamBusinessesWithActiveListings();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final surplusProvider = context.watch<SurplusItemProvider>();
    final cartProvider = context.watch<CartProvider>();
    final businessProvider = context.watch<BusinessProvider>();
    final locationProvider = context.watch<CustomerLocationProvider>();

    final listing = businessProvider.getById(widget.businessId);
    final isClosed = listing?.isClosed ?? false;
    final allItems = surplusProvider.getItemsByBusiness(widget.businessId);
    final cartItemCount = cartProvider.itemCount;

    final refLat = locationProvider.filterLatitude;
    final refLng = locationProvider.filterLongitude;
    final distanceKm = listing != null &&
            refLat != null &&
            refLng != null
        ? LocationService.distanceToListingKm(
            customerLat: refLat,
            customerLng: refLng,
            businessLat: listing.latitude,
            businessLng: listing.longitude,
          )
        : null;
    final isTooFar = distanceKm != null &&
        distanceKm > LocationService.nearbyBusinessRadiusKm;

    if (isTooFar) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_off_outlined,
                  size: 56,
                  color: AppColors.textSecondary.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 16),
                Text(
                  'Too far away',
                  style: GoogleFonts.dmSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${listing?.name ?? 'This shop'} is about '
                  '${LocationService.formatDistance(distanceKm!)} away. '
                  'We only show shops within '
                  '${LocationService.nearbyBusinessRadiusKm.toInt()} km.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => context.go('/customer/home'),
                  child: const Text('Back to nearby shops'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            CustomScrollView(
              slivers: [
                // ── Cover image / hero section ───────────────────────
                SliverToBoxAdapter(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Cover background
                      Container(
                        height: 220,
                        width: double.infinity,
                        color: AppColors.primary,
                        child: _HeroCover(logoUrl: listing?.logoUrl),
                      ),

                      // Business logo card overlapping bottom
                      Positioned(
                        bottom: -36,
                        left: 20,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: OrgLogoAvatar(
                            logoUrl: listing?.logoUrl,
                            fallbackIcon: Icons.store_outlined,
                            size: 72,
                            backgroundColor: Colors.white,
                            iconColor: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Business info section ────────────────────────────
                SliverToBoxAdapter(
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Name
                        Text(
                          listing?.name ?? 'Shop',
                          style: GoogleFonts.dmSans(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Location + closing time row
                        Wrap(
                          spacing: 16,
                          runSpacing: 4,
                          children: [
                            if (listing != null &&
                                listing.area.isNotEmpty)
                              _InfoPill(
                                icon: Icons.location_on_outlined,
                                label: listing.area,
                              ),
                            if (listing != null &&
                                listing.closingTime.isNotEmpty)
                              _InfoPill(
                                icon: Icons.access_time_outlined,
                                label: isClosed
                                    ? 'Closed · was ${listing.closingTime}'
                                    : 'Closes ${listing.closingTime}',
                                color: isClosed ? AppColors.error : null,
                              ),
                            if (!isClosed &&
                                listing != null &&
                                listing.activeItemCount > 0)
                              _InfoPill(
                                icon: Icons.local_offer_outlined,
                                label:
                                    '${listing.activeItemCount} deal${listing.activeItemCount == 1 ? '' : 's'}',
                                highlighted: true,
                              ),
                            if (isClosed)
                              _InfoPill(
                                icon: Icons.block_outlined,
                                label: 'Ordering unavailable',
                                color: AppColors.error,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Divider
                        const Divider(height: 1),
                      ],
                    ),
                  ),
                ),

                // ── Items ────────────────────────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      if (surplusProvider.isLoading && allItems.isEmpty)
                        const Center(
                          child: Padding(
                            padding:
                                EdgeInsets.symmetric(vertical: 48),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (allItems.isEmpty)
                        _EmptyState()
                      else if (isClosed)
                        _ClosedBanner()
                      else
                        ...allItems.map((item) {
                          final quantity =
                              cartProvider.getQuantity(item.id);
                          return SurplusItemCard(
                            item: item,
                            currentQuantity: quantity,
                            onQuantityChanged: (qty) {
                              if (qty <= 0) {
                                cartProvider
                                    .removeFromCart(item.id);
                              } else if (cartProvider
                                  .isInCart(item.id)) {
                                cartProvider.updateQuantity(
                                    item.id, qty);
                              } else {
                                cartProvider.addToCart(item,
                                    quantity: qty);
                              }
                            },
                          );
                        }),
                    ]),
                  ),
                ),
              ],
            ),

            // ── Back button overlaid on cover ────────────────────────
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(left: 12, top: 8),
                child: _CircleButton(
                  icon: Icons.arrow_back,
                  onTap: () => context.canPop()
                      ? context.pop()
                      : context.go('/customer/home'),
                ),
              ),
            ),
          ],
        ),

        // ── Cart FAB — hidden when business is closed ─────────────────
        floatingActionButton: !isClosed && cartItemCount > 0
            ? FloatingActionButton.extended(
                onPressed: () => context.push('/customer/cart'),
                backgroundColor: AppColors.primary,
                elevation: 6,
                icon: const Icon(Icons.shopping_cart_outlined,
                    color: Colors.white, size: 20),
                label: Text(
                  'View Cart  ·  $cartItemCount item${cartItemCount == 1 ? '' : 's'}',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

// ── Small widgets ─────────────────────────────────────────────────────────

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlighted;
  final Color? color;

  const _InfoPill({
    required this.icon,
    required this.label,
    this.highlighted = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ??
        (highlighted ? AppColors.primary : AppColors.textSecondary);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: resolvedColor),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: (highlighted || color != null)
                ? FontWeight.w600
                : FontWeight.w400,
            color: resolvedColor,
          ),
        ),
      ],
    );
  }
}

class _ClosedBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 24),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(Icons.storefront_outlined,
              size: 48,
              color: AppColors.error.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          Text(
            'This business is closed',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ordering is not available right now.\nCheck back when they reopen.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: AppColors.textPrimary),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 52),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(Icons.storefront_outlined,
              size: 52,
              color: AppColors.textSecondary.withValues(alpha: 0.35)),
          const SizedBox(height: 14),
          Text(
            'No items available right now',
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Check back later for new listings',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: AppColors.textSecondary.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-bleed cover: logo fills the hero; green + icon when missing.
class _HeroCover extends StatelessWidget {
  final String? logoUrl;

  const _HeroCover({this.logoUrl});

  @override
  Widget build(BuildContext context) {
    final url = logoUrl?.trim();
    final hasLogo = url != null && url.isNotEmpty;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasLogo)
          NetworkLogoImage(
            url: url,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            fallback: const SizedBox.shrink(),
          ),
        Positioned.fill(
          child: CustomPaint(painter: _DotPatternPainter()),
        ),
        if (!hasLogo)
          Center(
            child: Icon(
              Icons.storefront_outlined,
              size: 100,
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
      ],
    );
  }
}

// ── Dot pattern painter for cover background ─────────────────────────────

class _DotPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;
    const spacing = 24.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotPatternPainter old) => false;
}
