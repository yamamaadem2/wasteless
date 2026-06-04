import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/primary_button.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/surplus_item_provider.dart';
import '../../constants/app_constants.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _deliveryMethod = 'pickup';
  String _paymentMethod = 'cash';
  bool _useAlternateAddress = false;

  final _altAreaController = TextEditingController();
  final _altStreetController = TextEditingController();
  final _altBuildingController = TextEditingController();

  @override
  void dispose() {
    _altAreaController.dispose();
    _altStreetController.dispose();
    _altBuildingController.dispose();
    super.dispose();
  }

  double get _deliveryFee =>
      _deliveryMethod == 'delivery' ? kDeliveryFee : 0.0;

  Map<String, String> _resolvedDeliveryAddress(AuthProvider auth) {
    if (_useAlternateAddress) {
      return {
        'area': _altAreaController.text.trim(),
        'street': _altStreetController.text.trim(),
        'building': _altBuildingController.text.trim(),
      };
    }
    return {
      'area': auth.currentUser?.area ?? '',
      'street': auth.currentUser?.street ?? '',
      'building': auth.currentUser?.building ?? '',
    };
  }

  void _showConfirmationSheet(CartProvider cartProvider, AuthProvider auth) {
    final subtotal = cartProvider.subtotal;
    final fee = _deliveryFee;
    final total = subtotal + fee;
    final address = _deliveryMethod == 'delivery'
        ? _resolvedDeliveryAddress(auth)
        : null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Order Summary',
                style: GoogleFonts.roboto(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              ...cartProvider.items.map((ci) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${ci.surplusItem.name} × ${ci.quantity}',
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${ci.subtotal.toStringAsFixed(2)} JOD',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  )),
              const Divider(height: 24),
              _SummaryRow(
                  label: 'Subtotal',
                  value: '${subtotal.toStringAsFixed(2)} JOD'),
              if (_deliveryMethod == 'delivery') ...[
                const SizedBox(height: 6),
                _SummaryRow(
                    label: 'Delivery Fee',
                    value: '${fee.toStringAsFixed(2)} JOD'),
              ],
              const SizedBox(height: 6),
              _SummaryRow(
                label: 'Total',
                value: '${total.toStringAsFixed(2)} JOD',
                bold: true,
                valueColor: AppColors.primary,
              ),
              const Divider(height: 24),
              _SummaryRow(
                label: 'Fulfillment',
                value: _deliveryMethod == 'pickup' ? 'Pickup' : 'Delivery',
              ),
              if (address != null &&
                  address.values.any((v) => v.isNotEmpty)) ...[
                const SizedBox(height: 4),
                Text(
                  '${address['area']}, ${address['street']}, ${address['building']}',
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              _SummaryRow(
                label: 'Payment',
                value: _paymentMethod == 'cash' ? 'Cash' : 'Card',
              ),
              const SizedBox(height: 28),
              Consumer<OrderProvider>(
                builder: (ctx, orderProvider, _) => AppDialogActions(
                  onCancel: () => Navigator.pop(sheetCtx),
                  actionButtons: [
                    AppDialogActionButton(
                      label: 'Confirm',
                      isLoading: orderProvider.isLoading,
                      onPressed: orderProvider.isLoading
                          ? null
                          : () async {
                              Navigator.pop(sheetCtx);
                              await _submitOrder(
                                  cartProvider, auth, subtotal, fee);
                            },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitOrder(
    CartProvider cartProvider,
    AuthProvider auth,
    double subtotal,
    double fee,
  ) async {
    final orderProvider = context.read<OrderProvider>();
    final surplusProvider = context.read<SurplusItemProvider>();
    final customerId = auth.currentUserId ?? '';

    final address =
        _deliveryMethod == 'delivery' ? _resolvedDeliveryAddress(auth) : null;

    final success = await orderProvider.placeOrder(
      customerId: customerId,
      cartItems: cartProvider.items,
      fulfillmentMethod: _deliveryMethod,
      deliveryAddress: address,
      paymentMethod: _paymentMethod,
      subtotal: subtotal,
      deliveryFee: fee,
      surplusProvider: surplusProvider,
    );

    if (!mounted) return;

    if (success) {
      cartProvider.clearCart();
      _showOrderSuccess();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            orderProvider.error ?? 'Failed to place order',
            style: GoogleFonts.roboto(fontSize: 14),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showOrderSuccess() {
    showAppInfoDialog(
      context,
      title: 'Order Placed!',
      content:
          'Your order has been confirmed. You will receive a notification when it\'s ready.',
      dismissLabel: 'Back to Home',
      barrierDismissible: false,
      primaryDismiss: true,
      onDismiss: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          context.go('/customer/home');
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final auth = context.watch<AuthProvider>();
    final subtotal = cartProvider.subtotal;
    final fee = _deliveryFee;
    final total = subtotal + fee;

    final savedArea = auth.currentUser?.area ?? '';
    final savedStreet = auth.currentUser?.street ?? '';
    final savedBuilding = auth.currentUser?.building ?? '';
    final hasSavedAddress = savedArea.isNotEmpty ||
        savedStreet.isNotEmpty ||
        savedBuilding.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/customer/home');
            }
          },
        ),
        title: Text(
          'Checkout',
          style: GoogleFonts.roboto(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── Fulfillment Method ───────────────────────────────
              Text(
                'Fulfillment Method',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _OptionCard(
                      icon: Icons.store_outlined,
                      label: 'Pickup',
                      isSelected: _deliveryMethod == 'pickup',
                      onTap: () => setState(() {
                        _deliveryMethod = 'pickup';
                        _useAlternateAddress = false;
                      }),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _OptionCard(
                      icon: Icons.delivery_dining_outlined,
                      label: 'Delivery',
                      isSelected: _deliveryMethod == 'delivery',
                      onTap: () =>
                          setState(() => _deliveryMethod = 'delivery'),
                    ),
                  ),
                ],
              ),

              // Delivery address section
              if (_deliveryMethod == 'delivery') ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Delivery Address',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!_useAlternateAddress) ...[
                        Text(
                          hasSavedAddress
                              ? [savedArea, savedStreet, savedBuilding]
                                  .where((s) => s.isNotEmpty)
                                  .join(', ')
                              : 'No saved address',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _useAlternateAddress = true),
                          child: Text(
                            'Use another address',
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ] else ...[
                        _AddressField(
                          controller: _altAreaController,
                          label: 'Area / City',
                        ),
                        const SizedBox(height: 10),
                        _AddressField(
                          controller: _altStreetController,
                          label: 'Street',
                        ),
                        const SizedBox(height: 10),
                        _AddressField(
                          controller: _altBuildingController,
                          label: 'Building / Apartment',
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _useAlternateAddress = false),
                          child: Text(
                            'Use saved address',
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 32),

              // ─── Payment Method ──────────────────────────────────
              Text(
                'Payment Method',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _OptionCard(
                      icon: Icons.money_outlined,
                      label: 'Cash',
                      isSelected: _paymentMethod == 'cash',
                      onTap: () => setState(() => _paymentMethod = 'cash'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _OptionCard(
                      icon: Icons.credit_card_outlined,
                      label: 'Card',
                      isSelected: false,
                      enabled: false,
                      onTap: () {},
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // ─── Order Summary ───────────────────────────────────
              Text(
                'Order Summary',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _SummaryRow(
                        label: 'Subtotal',
                        value: '${subtotal.toStringAsFixed(2)} JOD'),
                    if (_deliveryMethod == 'delivery') ...[
                      const SizedBox(height: 8),
                      _SummaryRow(
                          label: 'Delivery Fee',
                          value: '${fee.toStringAsFixed(2)} JOD'),
                    ],
                    const Divider(height: 24),
                    _SummaryRow(
                      label: 'Total',
                      value: '${total.toStringAsFixed(2)} JOD',
                      bold: true,
                      valueColor: AppColors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ─── Place Order Button ──────────────────────────────
              Consumer<OrderProvider>(
                builder: (ctx, orderProvider, _) => PrimaryButton(
                  text: 'Place Order',
                  onPressed: orderProvider.isLoading
                      ? null
                      : () => _showConfirmationSheet(cartProvider, auth),
                  isLoading: orderProvider.isLoading,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.roboto(
            fontSize: bold ? 15 : 14,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.roboto(
            fontSize: bold ? 15 : 14,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _AddressField extends StatelessWidget {
  final TextEditingController controller;
  final String label;

  const _AddressField({required this.controller, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      style: GoogleFonts.roboto(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.roboto(fontSize: 14),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool enabled;

  const _OptionCard({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = !enabled;
    final iconColor = disabled
        ? AppColors.textSecondary.withValues(alpha: 0.4)
        : isSelected
            ? AppColors.primary
            : AppColors.textSecondary;
    final textColor = disabled
        ? AppColors.textSecondary.withValues(alpha: 0.4)
        : isSelected
            ? AppColors.primary
            : AppColors.textSecondary;

    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: disabled
            ? AppColors.inputFill.withValues(alpha: 0.6)
            : isSelected
                ? AppColors.primary.withValues(alpha: 0.1)
                : AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: disabled
              ? AppColors.inputBorder.withValues(alpha: 0.5)
              : isSelected
                  ? AppColors.primary
                  : AppColors.inputBorder,
          width: isSelected && !disabled ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 32),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.roboto(
              fontSize: 14,
              fontWeight: isSelected && !disabled
                  ? FontWeight.w600
                  : FontWeight.w400,
              color: textColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    if (disabled) {
      return IgnorePointer(child: Opacity(opacity: 0.55, child: card));
    }

    return GestureDetector(onTap: onTap, child: card);
  }
}
