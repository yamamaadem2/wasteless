import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import 'app_dialog.dart';

class DonationConfirmationDialog extends StatefulWidget {
  final String itemName;
  final int surplusQuantity;
  final Function(int) onConfirm;
  final VoidCallback onCancel;

  const DonationConfirmationDialog({
    super.key,
    required this.itemName,
    required this.surplusQuantity,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  State<DonationConfirmationDialog> createState() =>
      _DonationConfirmationDialogState();
}

class _DonationConfirmationDialogState extends State<DonationConfirmationDialog> {
  int _quantity = 1;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _quantity = widget.surplusQuantity;
  }

  void _handleConfirm() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await Future.delayed(const Duration(milliseconds: 100));
      widget.onConfirm(_quantity);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      titleText: 'Confirm Donation',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.itemName,
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Quantity',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: _quantity > 1
                        ? () => setState(() => _quantity--)
                        : null,
                    color: AppColors.primary,
                  ),
                  Text(
                    '$_quantity',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: _quantity < widget.surplusQuantity
                        ? () => setState(() => _quantity++)
                        : null,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'This donation will appear on the charity dashboard immediately after confirmation.',
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
      actions: AppDialogActions(
        onCancel: _isLoading ? null : widget.onCancel,
        actionButtons: [
          AppDialogActionButton(
            label: 'Confirm Donation',
            isLoading: _isLoading,
            onPressed: _isLoading ? null : _handleConfirm,
          ),
        ],
      ),
    );
  }
}
