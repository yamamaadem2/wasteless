import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../models/business_catalog_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/business_catalog_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/image_upload_field.dart';
import '../../widgets/item_image_thumbnail.dart';

/// Manage saved menu items used when listing surplus or donations.
class BusinessMenuItemsScreen extends StatefulWidget {
  const BusinessMenuItemsScreen({super.key});

  @override
  State<BusinessMenuItemsScreen> createState() => _BusinessMenuItemsScreenState();
}

class _BusinessMenuItemsScreenState extends State<BusinessMenuItemsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = Provider.of<AuthProvider>(context, listen: false).currentUserId ?? '';
      if (id.isNotEmpty) {
        Provider.of<BusinessCatalogProvider>(context, listen: false).streamCatalogItems(id);
      }
    });
  }

  void _confirmDelete(BusinessCatalogItem item) {
    showAppConfirmDialog(
      context,
      title: 'Remove menu item?',
      message: 'Remove "${item.name}" from your menu?',
      confirmLabel: 'Remove',
      onConfirm: () async {
    final authId = Provider.of<AuthProvider>(context, listen: false).currentUserId ?? '';
    final catalog = Provider.of<BusinessCatalogProvider>(context, listen: false);
    final deleted = await catalog.deleteCatalogItem(
      itemId: item.id,
      authBusinessId: authId,
    );
        if (!mounted) return;
        if (!deleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(catalog.error ?? 'Could not remove item'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
    );
  }

  void _openItemSheet({BusinessCatalogItem? item}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _MenuItemFormSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = Provider.of<BusinessCatalogProvider>(context);
    final items = catalog.items;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Item Catalog',
          style: GoogleFonts.roboto(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F2937),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: catalog.isLoading ? null : () => _openItemSheet(),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'Add menu item',
          style: GoogleFonts.roboto(fontWeight: FontWeight.w600, color: Colors.white),
        ),
      ),
      body: catalog.isLoading && items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.restaurant_menu_outlined, size: 56, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text(
                          'No menu items yet',
                          style: GoogleFonts.roboto(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add items you sell often so you can list surplus faster.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.roboto(fontSize: 14, color: const Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _MenuItemTile(
                      item: item,
                      onEdit: () => _openItemSheet(item: item),
                      onDelete: () => _confirmDelete(item),
                    );
                  },
                ),
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  final BusinessCatalogItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MenuItemTile({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          ItemImageThumbnail(imageUrl: item.imageUrl, size: 52, borderRadius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.roboto(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                if (item.defaultPrice != null)
                  Text(
                    '${item.defaultPrice!.toStringAsFixed(2)} JOD',
                    style: GoogleFonts.roboto(fontSize: 13, color: const Color(0xFF6B7280)),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, color: Color(0xFF519A66)),
            tooltip: 'Edit',
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }
}

class _MenuItemFormSheet extends StatefulWidget {
  final BusinessCatalogItem? item;

  const _MenuItemFormSheet({this.item});

  bool get isEditing => item != null;

  @override
  State<_MenuItemFormSheet> createState() => _MenuItemFormSheetState();
}

class _MenuItemFormSheetState extends State<_MenuItemFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  PickedImageData? _photo;
  String? _existingImageUrl;
  bool _imageRemoved = false;
  String? _nameError;
  String? _priceError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.item;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _descCtrl = TextEditingController(text: existing?.description ?? '');
    _priceCtrl = TextEditingController(
      text: existing?.defaultPrice != null
          ? existing!.defaultPrice!.toStringAsFixed(2)
          : '',
    );
    _existingImageUrl = existing?.imageUrl;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  bool get _showExistingImage =>
      !_imageRemoved &&
      _photo == null &&
      _existingImageUrl != null &&
      _existingImageUrl!.trim().isNotEmpty;

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    var ok = true;
    final priceText = _priceCtrl.text.trim();
    final price = double.tryParse(priceText);

    setState(() {
      _nameError = null;
      _priceError = null;
      if (name.isEmpty) {
        _nameError = 'Item name is required';
        ok = false;
      } else if (name.length < 2) {
        _nameError = 'Must be at least 2 characters';
        ok = false;
      }
      if (priceText.isEmpty) {
        _priceError = 'Price is required';
        ok = false;
      } else if (price == null || price <= 0) {
        _priceError = 'Enter a valid price greater than 0';
        ok = false;
      }
    });
    if (!ok) return;

    final businessId = Provider.of<AuthProvider>(context, listen: false).currentUserId ?? '';
    if (businessId.isEmpty) return;

    final description = _descCtrl.text.trim();

    setState(() => _saving = true);
    final catalog = Provider.of<BusinessCatalogProvider>(context, listen: false);

    final bool success;
    if (widget.isEditing) {
      success = await catalog.updateCatalogItem(
        itemId: widget.item!.id,
        businessId: businessId,
        name: name,
        description: description.isEmpty ? null : description,
        defaultPrice: price!,
        photoBytes: _photo?.bytes,
        photoMimeType: _photo?.mimeType,
        clearImage: _imageRemoved && _photo == null,
      );
    } else {
      final id = await catalog.addCatalogItem(
        businessId: businessId,
        name: name,
        description: description.isEmpty ? null : description,
        defaultPrice: price!,
        photoBytes: _photo?.bytes,
        photoMimeType: _photo?.mimeType,
      );
      success = id != null;
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEditing ? 'Updated $name' : 'Added $name'),
          backgroundColor: AppColors.primary,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(catalog.error ?? 'Could not save item'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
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
                const SizedBox(height: 16),
                Text(
                  widget.isEditing ? 'Edit menu item' : 'Add menu item',
                  style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                CustomTextField(hint: 'Item name', controller: _nameCtrl),
                if (_nameError != null) ...[
                  const SizedBox(height: 4),
                  Text(_nameError!, style: const TextStyle(fontSize: 12, color: Color(0xFFEF4444))),
                ],
                const SizedBox(height: 12),
                CustomTextField(hint: 'Description (optional)', controller: _descCtrl, maxLines: 2),
                const SizedBox(height: 12),
                CustomTextField(
                  hint: 'Price (JOD)',
                  controller: _priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                if (_priceError != null) ...[
                  const SizedBox(height: 4),
                  Text(_priceError!, style: const TextStyle(fontSize: 12, color: Color(0xFFEF4444))),
                ],
                const SizedBox(height: 12),
                if (_photo != null) ...[
                  ItemImageThumbnail(memoryBytes: _photo!.bytes, size: 72),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setState(() => _photo = null),
                      child: const Text('Remove new image'),
                    ),
                  ),
                ] else if (_showExistingImage) ...[
                  ItemImageThumbnail(imageUrl: _existingImageUrl, size: 72),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setState(() {
                        _imageRemoved = true;
                        _existingImageUrl = null;
                      }),
                      child: const Text('Remove image'),
                    ),
                  ),
                ] else
                  ImageUploadField(
                    label: 'Item image (optional)',
                    value: _photo,
                    onChanged: (p) => setState(() {
                      _photo = p;
                      _imageRemoved = false;
                    }),
                  ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(widget.isEditing ? 'Save changes' : 'Save item'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
