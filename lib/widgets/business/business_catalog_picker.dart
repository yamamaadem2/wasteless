import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/business_catalog_item.dart';
import '../item_image_thumbnail.dart';
import 'surplus_hub_tokens.dart';

bool catalogItemHasImage(BusinessCatalogItem item) =>
    item.imageUrl != null && item.imageUrl!.trim().isNotEmpty;

/// Dropdown to pick saved menu items when listing surplus.
class BusinessCatalogPicker extends StatelessWidget {
  final List<BusinessCatalogItem> items;
  final String? selectedId;
  final ValueChanged<BusinessCatalogItem?> onSelected;
  final String title;
  final String subtitle;

  const BusinessCatalogPicker({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelected,
    this.title = 'Your menu items',
    this.subtitle = 'Choose an item, then set quantity and expiry below.',
  });

  static const _dark = Color(0xFF1F2937);
  static const _gray = Color(0xFF6B7280);
  static const _border = Color(0xFFE5E7EB);

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.roboto(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _dark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.roboto(fontSize: 13, color: _gray),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: selectedId,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: 'Select menu item',
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item.id,
                  child: _DropdownItemRow(item: item),
                ),
              )
              .toList(),
          onChanged: (id) {
            if (id == null) {
              onSelected(null);
              return;
            }
            for (final item in items) {
              if (item.id == id) {
                onSelected(item);
                return;
              }
            }
          },
        ),
        if (selectedId != null) ...[
          const SizedBox(height: 10),
          _SelectedItemPreview(
            item: items.firstWhere((i) => i.id == selectedId),
          ),
        ],
      ],
    );
  }
}

/// Pick one menu item at a time and add it to a donation listing.
class BusinessCatalogAddDropdown extends StatelessWidget {
  final List<BusinessCatalogItem> items;
  final String? dropdownValue;
  final ValueChanged<String?> onDropdownChanged;
  final VoidCallback onAdd;

  const BusinessCatalogAddDropdown({
    super.key,
    required this.items,
    required this.dropdownValue,
    required this.onDropdownChanged,
    required this.onAdd,
  });

  static const _green = Color(0xFF519A66);
  static const _dark = Color(0xFF1F2937);
  static const _gray = Color(0xFF6B7280);
  static const _border = Color(0xFFE5E7EB);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your menu items',
          style: GoogleFonts.roboto(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _dark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Select an item from the list, add it, then set quantity and expiry.',
          style: GoogleFonts.roboto(fontSize: 13, color: _gray),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: dropdownValue,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: 'Select menu item',
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item.id,
                  child: _DropdownItemRow(item: item),
                ),
              )
              .toList(),
          onChanged: onDropdownChanged,
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: dropdownValue == null ? null : onAdd,
            icon: const Icon(Icons.playlist_add, color: _green, size: 18),
            label: Text(
              'Add to donation list',
              style: GoogleFonts.roboto(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _green,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _green),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }
}

class _DropdownItemRow extends StatelessWidget {
  final BusinessCatalogItem item;

  const _DropdownItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ItemImageThumbnail(imageUrl: item.imageUrl, size: 36, borderRadius: 6),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            item.name,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.roboto(fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class _SelectedItemPreview extends StatelessWidget {
  final BusinessCatalogItem item;

  const _SelectedItemPreview({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          ItemImageThumbnail(imageUrl: item.imageUrl, size: 48, borderRadius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (item.defaultPrice != null)
                  Text(
                    '${item.defaultPrice!.toStringAsFixed(2)} JOD',
                    style: GoogleFonts.roboto(fontSize: 12, color: const Color(0xFF6B7280)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Item name selector backed by saved menu items (replaces free-text name field).
class MenuItemNameDropdown extends StatelessWidget {
  final List<BusinessCatalogItem> items;
  final String? selectedId;
  final ValueChanged<BusinessCatalogItem?> onSelected;
  final String? errorText;
  final String label;

  const MenuItemNameDropdown({
    super.key,
    required this.items,
    required this.selectedId,
    required this.onSelected,
    this.errorText,
    this.label = '',
  });

  static const _border = Color(0xFFE5E7EB);
  static const _errorRed = Color(0xFFEF4444);

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Text(
        'Add items in Settings → Item Catalog first.',
        style: GoogleFonts.roboto(fontSize: 13, color: const Color(0xFF6B7280)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: GoogleFonts.roboto(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 8),
        ],
        DropdownButtonFormField<String>(
          value: selectedId,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: 'Select item',
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            errorText: errorText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: errorText != null ? _errorRed : _border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: errorText != null ? _errorRed : _border),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item.id,
                  child: _DropdownItemRow(item: item),
                ),
              )
              .toList(),
          onChanged: (id) {
            if (id == null) {
              onSelected(null);
              return;
            }
            for (final item in items) {
              if (item.id == id) {
                onSelected(item);
                return;
              }
            }
          },
        ),
      ],
    );
  }
}

/// Category dropdown aligned with surplus hub tokens.
class CatalogCategoryDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  const CatalogCategoryDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    const borderGray = Color(0xFFE5E7EB);
    const errorRed = Color(0xFFEF4444);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category',
          style: GoogleFonts.roboto(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            hintText: 'Select category',
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            errorText: errorText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: errorText != null ? errorRed : borderGray),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: errorText != null ? errorRed : borderGray),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          items: SurplusHubTokens.categories
              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
