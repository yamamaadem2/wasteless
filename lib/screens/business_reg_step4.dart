import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/business_catalog_provider.dart';
import '../providers/registration_provider.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/image_upload_field.dart';
import '../widgets/item_image_thumbnail.dart';
import '../widgets/progress_bar.dart';

class BusinessRegStep4 extends StatefulWidget {
  const BusinessRegStep4({super.key});

  @override
  State<BusinessRegStep4> createState() => _BusinessRegStep4State();
}

class _RegMenuItemEntry {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  PickedImageData? photo;
  String? nameError;
  String? priceError;

  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
  }
}

class _BusinessRegStep4State extends State<BusinessRegStep4> {
  final List<_RegMenuItemEntry> _entries = [_RegMenuItemEntry()];
  bool _isSaving = false;

  static const _green = Color(0xFF519A66);
  static const _dark = Color(0xFF1F2937);
  static const _gray = Color(0xFF6B7280);
  static const _border = Color(0xFFE5E7EB);

  @override
  void dispose() {
    for (final e in _entries) {
      e.dispose();
    }
    super.dispose();
  }

  void _addEntry() {
    setState(() => _entries.add(_RegMenuItemEntry()));
  }

  void _removeEntry(int index) {
    if (_entries.length <= 1) return;
    setState(() {
      _entries[index].dispose();
      _entries.removeAt(index);
    });
  }

  List<CatalogItemDraft> _filledDrafts() {
    final drafts = <CatalogItemDraft>[];
    for (final e in _entries) {
      final name = e.nameController.text.trim();
      final priceText = e.priceController.text.trim();
      if (name.isEmpty &&
          e.descriptionController.text.trim().isEmpty &&
          priceText.isEmpty &&
          e.photo == null) {
        continue;
      }
      drafts.add(CatalogItemDraft(
        name: name,
        description: e.descriptionController.text,
        priceText: priceText,
        photo: e.photo,
      ));
    }
    return drafts;
  }

  bool _validateEntries() {
    var ok = true;
    var hasValidItem = false;
    setState(() {
      for (final e in _entries) {
        e.nameError = null;
        e.priceError = null;
        final name = e.nameController.text.trim();
        final priceText = e.priceController.text.trim();
        final hasOther = e.descriptionController.text.trim().isNotEmpty ||
            priceText.isNotEmpty ||
            e.photo != null;
        if (name.isEmpty && !hasOther) continue;
        if (name.isEmpty) {
          e.nameError = 'Item name is required';
          ok = false;
        } else if (name.length < 2) {
          e.nameError = 'Must be at least 2 characters';
          ok = false;
        } else {
          hasValidItem = true;
        }
        if (priceText.isEmpty) {
          e.priceError = 'Price is required';
          ok = false;
        } else {
          final price = double.tryParse(priceText);
          if (price == null || price <= 0) {
            e.priceError = 'Enter a valid price greater than 0';
            ok = false;
          }
        }
      }
      if (!hasValidItem) {
        _entries.first.nameError = 'Add at least one item';
        ok = false;
      }
    });
    return ok;
  }

  Future<void> _finish() async {
    final businessId = Provider.of<AuthProvider>(context, listen: false).currentUserId;
    if (businessId == null || businessId.isEmpty) {
      if (mounted) context.go('/login');
      return;
    }

    if (!_validateEntries()) return;
    final drafts = _filledDrafts().where((d) => d.name.trim().isNotEmpty).toList();
    setState(() => _isSaving = true);
    final catalog = Provider.of<BusinessCatalogProvider>(context, listen: false);
    final saved = await catalog.saveRegistrationItems(
      businessId: businessId,
      drafts: drafts,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(catalog.error ?? 'Could not save items'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
      return;
    }

    Provider.of<RegistrationProvider>(context, listen: false).clearBusinessData();
    if (mounted) context.go('/business/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _dark),
          onPressed: _isSaving ? null : () => context.go('/register/business/3'),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            const ProgressBar(currentStep: 4, totalSteps: 4),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create Your Item Catalog',
                      style: GoogleFonts.roboto(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: _dark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add the items you sell so you can list surplus quickly later.',
                      style: GoogleFonts.roboto(fontSize: 14, color: _gray),
                    ),
                    const SizedBox(height: 24),
                    for (int i = 0; i < _entries.length; i++) ...[
                      _buildEntryCard(i, _entries[i]),
                      const SizedBox(height: 16),
                    ],
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _addEntry,
                        icon: const Icon(Icons.add_circle_outline, color: _green, size: 18),
                        label: Text(
                          'Add Another Item',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _green,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _finish,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Save & Continue',
                                style: GoogleFonts.roboto(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntryCard(int index, _RegMenuItemEntry entry) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Item ${index + 1}',
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _dark,
                ),
              ),
              const Spacer(),
              if (_entries.length > 1)
                IconButton(
                  onPressed: () => _removeEntry(index),
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
                  tooltip: 'Remove',
                ),
            ],
          ),
          const SizedBox(height: 12),
          CustomTextField(
            hint: 'Item name',
            controller: entry.nameController,
            validator: (_) => null,
          ),
          if (entry.nameError != null) ...[
            const SizedBox(height: 4),
            Text(entry.nameError!, style: GoogleFonts.roboto(fontSize: 12, color: Color(0xFFEF4444))),
          ],
          const SizedBox(height: 12),
          CustomTextField(
            hint: 'Description (optional)',
            controller: entry.descriptionController,
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          CustomTextField(
            hint: 'Price (JOD)',
            controller: entry.priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          if (entry.priceError != null) ...[
            const SizedBox(height: 4),
            Text(entry.priceError!, style: GoogleFonts.roboto(fontSize: 12, color: Color(0xFFEF4444))),
          ],
          if (entry.photo != null) ...[
            const SizedBox(height: 12),
            ItemImageThumbnail(memoryBytes: entry.photo!.bytes, size: 72),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => entry.photo = null),
                child: Text(
                  'Remove image',
                  style: GoogleFonts.roboto(fontSize: 13, color: _gray),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            ImageUploadField(
              label: 'Item image (optional)',
              value: entry.photo,
              onChanged: (p) => setState(() => entry.photo = p),
            ),
          ],
        ],
      ),
    );
  }
}
