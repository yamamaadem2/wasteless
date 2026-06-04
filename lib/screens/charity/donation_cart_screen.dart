import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/donation_cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/donation_cart_item.dart';
import '../../theme/app_theme.dart';
import '../../widgets/primary_button.dart';

// ── Design tokens (match charity_home / charity_history) ─────────────────────
const _kPrimary = Color(0xFF519A66);
const _kLightGreen = Color(0xFFE8F5E9);
const _kDarkText = Color(0xFF1F2937);
const _kMediumGray = Color(0xFF6B7280);
const _kBorderGray = Color(0xFFE5E7EB);
const _kWhite = Color(0xFFFFFFFF);
const _kBg = Color(0xFFF9FAFB);

class DonationCartScreen extends StatelessWidget {
  /// When shown as a tab, pass this instead of relying on [Navigator.pop].
  final VoidCallback? onBack;

  const DonationCartScreen({super.key, this.onBack});

  void _handleBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  bool _showBack(BuildContext context) =>
      onBack != null || Navigator.of(context).canPop();

  @override
  Widget build(BuildContext context) {
    final orgName =
        context.watch<AuthProvider>().currentUser?.organizationName ??
            'Organization';

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Consumer<DonationCartProvider>(
          builder: (context, cartProvider, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CartHeader(
                  orgName: orgName,
                  itemCount: cartProvider.itemCount,
                  showBack: _showBack(context),
                  onBack: () => _handleBack(context),
                ),
                if (cartProvider.items.isEmpty)
                  Expanded(child: _buildEmptyCart())
                else ...[
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      children: [
                        _buildSectionHeader(cartProvider.itemCount),
                        const SizedBox(height: 12),
                        _buildBusinessGroups(context, cartProvider),
                      ],
                    ),
                  ),
                  _buildBottomBar(context, cartProvider),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 56,
              color: _kMediumGray.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              'Your cart is empty',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _kMediumGray,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Add donations from available listings',
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: _kMediumGray,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(int itemCount) {
    return Row(
      children: [
        const Icon(Icons.storefront_outlined, size: 18, color: _kPrimary),
        const SizedBox(width: 8),
        Text(
          'Items by business',
          style: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _kDarkText,
          ),
        ),
        if (itemCount > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _kLightGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$itemCount',
              style: GoogleFonts.dmSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _kPrimary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBusinessGroups(
    BuildContext context,
    DonationCartProvider cartProvider,
  ) {
    final itemsByBusiness = cartProvider.itemsByBusiness;

    return Column(
      children: itemsByBusiness.entries.map((entry) {
        final businessItems = entry.value;
        if (businessItems.isEmpty) return const SizedBox.shrink();

        final firstItem = businessItems.first;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildBusinessGroup(
            context,
            firstItem.businessName,
            firstItem.businessArea,
            businessItems,
            cartProvider,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBusinessGroup(
    BuildContext context,
    String businessName,
    String businessArea,
    List<DonationCartItem> items,
    DonationCartProvider cartProvider,
  ) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _kLightGreen,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    size: 18,
                    color: _kPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        businessName,
                        style: GoogleFonts.dmSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _kDarkText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        businessArea,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: _kMediumGray,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: _kBorderGray),
          ...items.asMap().entries.map(
            (e) => _buildCartItemCard(
              context,
              e.value,
              cartProvider,
              isLast: e.key == items.length - 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemCard(
    BuildContext context,
    DonationCartItem item,
    DonationCartProvider cartProvider, {
    required bool isLast,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.itemName,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _kDarkText,
                  ),
                ),
              ),
              IconButton(
                onPressed: () =>
                    cartProvider.removeFromCart(item.donation.id),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 36,
                  minHeight: 36,
                ),
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.error,
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available: ${item.availableQuantity}',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: _kMediumGray,
                ),
              ),
              _buildQuantityStepper(item, cartProvider),
            ],
          ),
          if (!isLast)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Divider(height: 1, thickness: 1, color: _kBorderGray),
            ),
        ],
      ),
    );
  }

  Widget _buildQuantityStepper(
    DonationCartItem item,
    DonationCartProvider cartProvider,
  ) {
    final canDecrease = item.requestedQuantity > 1;
    final canIncrease = item.requestedQuantity < item.availableQuantity;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepperButton(
          icon: Icons.remove,
          enabled: canDecrease,
          onTap: () => cartProvider.updateQuantity(
            item.donation.id,
            item.requestedQuantity - 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            '${item.requestedQuantity}',
            style: GoogleFonts.dmSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _kDarkText,
            ),
          ),
        ),
        _StepperButton(
          icon: Icons.add,
          enabled: canIncrease,
          onTap: () => cartProvider.updateQuantity(
            item.donation.id,
            item.requestedQuantity + 1,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    DonationCartProvider cartProvider,
  ) {
    final authProvider = context.read<AuthProvider>();
    final charityId = authProvider.currentUser?.id ?? '';
    final charityName = authProvider.currentUser?.organizationName ?? '';
    final charityPhone = authProvider.currentUser?.phone;
    final charityEmail = authProvider.currentUser?.email;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: BoxDecoration(
        color: _kWhite,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (cartProvider.error != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppColors.error,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cartProvider.error!,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          PrimaryButton(
            text: 'Submit all requests (${cartProvider.itemCount})',
            isLoading: cartProvider.isSubmitting,
            onPressed: cartProvider.isSubmitting
                ? null
                : () => _submitRequests(
                      context,
                      cartProvider,
                      charityId,
                      charityName,
                      charityPhone,
                      charityEmail,
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitRequests(
    BuildContext context,
    DonationCartProvider cartProvider,
    String charityId,
    String charityName,
    String? charityPhone,
    String? charityEmail,
  ) async {
    final success = await cartProvider.submitAllRequests(
      charityId: charityId,
      charityName: charityName,
      charityPhone: charityPhone,
      charityEmail: charityEmail,
    );

    if (context.mounted) {
      if (success && cartProvider.items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: _kWhite),
                const SizedBox(width: 8),
                Text(
                  'All pickup requests submitted!',
                  style: GoogleFonts.dmSans(color: _kWhite),
                ),
              ],
            ),
            backgroundColor: _kPrimary,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _handleBack(context);
      } else if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Some requests submitted. Check errors above.',
              style: GoogleFonts.dmSans(color: _kWhite),
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

class _CartHeader extends StatelessWidget {
  final String orgName;
  final int itemCount;
  final bool showBack;
  final VoidCallback onBack;

  const _CartHeader({
    required this.orgName,
    required this.itemCount,
    required this.showBack,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = itemCount == 0
        ? orgName
        : '$itemCount ${itemCount == 1 ? 'item' : 'items'} · $orgName';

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
                onPressed: onBack,
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Donation cart',
                    style: GoogleFonts.dmSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _kWhite,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: _kWhite.withValues(alpha: 0.85),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _StepperButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.primary.withValues(alpha: 0.12)
                : AppColors.inputFill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppColors.primary : AppColors.disabled,
          ),
        ),
      ),
    );
  }
}
