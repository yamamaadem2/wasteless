import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/primary_button.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/item_image_thumbnail.dart';
import 'customer_green_header_card.dart';

// ── Design tokens (aligned with customer_orders / explore) ─────────────────
const _kPageBg = Color(0xFFF9FAFB);
const _kBorderGray = Color(0xFFE5E7EB);
const _kDarkText = Color(0xFF1F2937);
const _kMediumGray = Color(0xFF6B7280);

class CartScreen extends StatelessWidget {
  /// Called when the back button is tapped. When null the button is hidden.
  final VoidCallback? onBack;

  const CartScreen({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final items = cartProvider.items;

    VoidCallback? backAction;
    if (context.canPop()) {
      backAction = () => context.pop();
    } else if (onBack != null) {
      backAction = onBack;
    }

    return Scaffold(
      backgroundColor: _kPageBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CustomerGreenHeader(
              title: 'Your cart',
              leading: backAction != null
                  ? IconButton(
                      onPressed: backAction,
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.only(right: 4),
                        visualDensity: VisualDensity.compact,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.arrow_back, size: 22),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: items.isEmpty
                  ? Center(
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
                              'Add items from businesses',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.dmSans(
                                fontSize: 14,
                                color: _kMediumGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      children: [
                        ...items.map(
                          (cartItem) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ItemImageThumbnail(
                                            imageUrl: cartItem.surplusItem.imageUrl,
                                            size: 52,
                                            borderRadius: 10,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              cartItem.surplusItem.name,
                                              style: GoogleFonts.dmSans(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: _kDarkText,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () => cartProvider
                                                .removeFromCart(
                                              cartItem.surplusItem.id,
                                            ),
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
                                      const SizedBox(height: 4),
                                      Text(
                                        '${cartItem.surplusItem.discountedPrice.toStringAsFixed(2)} JOD each',
                                        style: GoogleFonts.dmSans(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: _kMediumGray,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              _StepperButton(
                                                icon: Icons.remove,
                                                enabled: cartItem.quantity > 1,
                                                onTap: () =>
                                                    cartProvider.updateQuantity(
                                                  cartItem.surplusItem.id,
                                                  cartItem.quantity - 1,
                                                ),
                                              ),
                                              Padding(
                                                padding: const EdgeInsets
                                                    .symmetric(horizontal: 14),
                                                child: Text(
                                                  '${cartItem.quantity}',
                                                  style: GoogleFonts.dmSans(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    color: _kDarkText,
                                                  ),
                                                ),
                                              ),
                                              _StepperButton(
                                                icon: Icons.add,
                                                enabled: cartItem.quantity <
                                                    cartItem.surplusItem
                                                        .quantityAvailable,
                                                onTap: () =>
                                                    cartProvider.updateQuantity(
                                                  cartItem.surplusItem.id,
                                                  cartItem.quantity + 1,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '${cartItem.subtotal.toStringAsFixed(2)} JOD',
                                            style: GoogleFonts.dmSans(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
            if (items.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Subtotal',
                      value:
                          '${cartProvider.subtotal.toStringAsFixed(2)} JOD',
                    ),
                    if (cartProvider.totalSavings > 0) ...[
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: 'You saved',
                        value:
                            '${cartProvider.totalSavings.toStringAsFixed(2)} JOD',
                        valueColor: AppColors.success,
                        labelColor: AppColors.success,
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: _kBorderGray),
                    ),
                    _SummaryRow(
                      label: 'Total',
                      value: '${cartProvider.total.toStringAsFixed(2)} JOD',
                      bold: true,
                      valueColor: AppColors.primary,
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      text: 'Proceed to Checkout',
                      onPressed: () => context.push('/customer/checkout'),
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

// ── Helper widgets ────────────────────────────────────────────────────────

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

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  final Color? labelColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 14,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: labelColor ?? _kMediumGray,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.dmSans(
            fontSize: bold ? 16 : 14,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? _kDarkText,
          ),
        ),
      ],
    );
  }
}
