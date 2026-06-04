import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/surplus_item_provider.dart';
import '../../providers/donation_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/business_catalog_provider.dart';
import '../../models/surplus_item.dart';
import '../../models/donation.dart';
import '../../models/business_catalog_item.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/business/business_catalog_picker.dart';
import '../../widgets/item_image_thumbnail.dart';
import '../../widgets/business/business_donation_item_card.dart';

class AddSurplusItem extends StatefulWidget {
  const AddSurplusItem({super.key});

  @override
  State<AddSurplusItem> createState() => _AddSurplusItemState();
}

// ── Per-item state for donate mode ────────────────────────────────────────────

class _DonateItemState {
  final TextEditingController nameCtrl      = TextEditingController();
  final TextEditingController producedCtrl  = TextEditingController();
  final TextEditingController soldCtrl      = TextEditingController();
  final TextEditingController expiryCtrl    = TextEditingController();
  DateTime? expiryDate;

  String? nameError;
  String? producedError;
  String? soldError;
  String? expiryError;
  String? catalogItemId;
  String? catalogImageUrl;
  String? category;
  String? description;

  void dispose() {
    nameCtrl.dispose();
    producedCtrl.dispose();
    soldCtrl.dispose();
    expiryCtrl.dispose();
  }

  int? get producedQty => int.tryParse(producedCtrl.text);
  int? get soldQty     => int.tryParse(soldCtrl.text);

  int get surplus {
    final p = producedQty ?? 0;
    final s = soldQty    ?? 0;
    return p > s ? p - s : 0;
  }

  bool get isValid =>
      catalogItemId != null &&
      catalogItemId!.isNotEmpty &&
      nameCtrl.text.trim().isNotEmpty &&
      producedQty != null && producedQty! > 0 &&
      soldQty     != null && soldQty!     >= 0 && soldQty! < (producedQty ?? 0) &&
      expiryDate  != null &&
      !expiryDate!.isBefore(DateTime.now().subtract(const Duration(days: 1)));
}

// ── Main state ────────────────────────────────────────────────────────────────

class _AddSurplusItemState extends State<AddSurplusItem> {
  // null = not chosen yet, 'list' = list for sale, 'donate' = donate
  String? _listingType;

  // ── Sale-mode controllers ──────────────────────────────────────────────────
  final _producedQtyController     = TextEditingController();
  final _soldQtyController         = TextEditingController();
  final _originalPriceController   = TextEditingController();
  final _discountPercentController = TextEditingController();
  final _expiryDateController      = TextEditingController();
  DateTime? _expiryDate;

  String? _itemNameError;
  String? _producedQtyError;
  String? _soldQtyError;
  String? _originalPriceError;
  String? _discountPercentError;
  String? _expiryDateError;
  String? _saleCatalogItemId;
  String? _saleCatalogImageUrl;
  String? _saleCategory;
  String? _saleDescription;
  bool _salePriceLocked = false;

  // ── Donate-mode: list of items ─────────────────────────────────────────────
  final List<_DonateItemState> _donateItems = [];

  // Color constants
  static const Color primaryGreen    = Color(0xFF519A66);
  static const Color darkText        = Color(0xFF1F2937);
  static const Color mediumGray      = Color(0xFF6B7280);
  static const Color placeholderGray = Color(0xFF9CA3AF);
  static const Color lightBackground = Color(0xFFF9FAFB);
  static const Color borderGray      = Color(0xFFE5E7EB);
  static const Color errorRed        = Color(0xFFEF4444);
  static const Color lightGreenBg    = Color(0xFFE8F5E9);

  @override
  void initState() {
    super.initState();
    _producedQtyController.addListener(() {
      setState(() {
        final text = _producedQtyController.text;
        _producedQtyError = (text.isNotEmpty && int.tryParse(text) == null)
            ? 'This field must contain numbers only'
            : null;
      });
    });
    _soldQtyController.addListener(() {
      setState(() {
        final text = _soldQtyController.text;
        _soldQtyError = (text.isNotEmpty && int.tryParse(text) == null)
            ? 'This field must contain numbers only'
            : null;
      });
    });
    _originalPriceController.addListener(() {
      setState(() {
        final text = _originalPriceController.text;
        _originalPriceError = (text.isNotEmpty && double.tryParse(text) == null)
            ? 'This field must contain numbers only'
            : null;
      });
    });
    _discountPercentController.addListener(() {
      setState(() {
        final text = _discountPercentController.text;
        _discountPercentError = (text.isNotEmpty && int.tryParse(text) == null)
            ? 'This field must contain numbers only'
            : null;
      });
    });

    // Start with one empty donate item
    _donateItems.add(_makeDonateItem());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final id = Provider.of<AuthProvider>(context, listen: false).currentUserId ?? '';
      if (id.isEmpty) return;
      Provider.of<SurplusItemProvider>(context, listen: false).streamBusinessSurplusItems(id);
      Provider.of<DonationProvider>(context, listen: false).streamBusinessDonations(id);
      Provider.of<BusinessCatalogProvider>(context, listen: false).streamCatalogItems(id);
    });
  }

  void _applyCatalogToSale(BusinessCatalogItem item) {
    _saleCatalogItemId = item.id;
    _saleCatalogImageUrl = item.imageUrl;
    _saleCategory = item.category;
    _saleDescription = item.description;
    if (item.defaultPrice != null) {
      _originalPriceController.text = item.defaultPrice!.toStringAsFixed(2);
      _salePriceLocked = true;
    } else {
      _originalPriceController.clear();
      _salePriceLocked = false;
    }
    _clearListingFormErrors();
  }

  void _applyCatalogToDonateItem(_DonateItemState entry, BusinessCatalogItem item) {
    entry.catalogItemId = item.id;
    entry.catalogImageUrl = item.imageUrl;
    entry.category = item.category;
    entry.description = item.description;
    entry.nameCtrl.text = item.name;
    entry.nameError = null;
  }

  String? _catalogItemName(List<BusinessCatalogItem> items, String? id) {
    if (id == null) return null;
    for (final item in items) {
      if (item.id == id) return item.name;
    }
    return null;
  }

  static bool _sameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _clearListingFormErrors() {
    _itemNameError = null;
    _producedQtyError = null;
    _soldQtyError = null;
    _originalPriceError = null;
    _discountPercentError = null;
    _expiryDateError = null;
  }

  void _resetListingForm() {
    _producedQtyController.clear();
    _soldQtyController.clear();
    _originalPriceController.clear();
    _discountPercentController.clear();
    _expiryDateController.clear();
    _expiryDate = null;
    _saleCatalogItemId = null;
    _saleCatalogImageUrl = null;
    _saleCategory = null;
    _saleDescription = null;
    _salePriceLocked = false;
    _clearListingFormErrors();
  }

  void _resetDonateForm() {
    for (final item in _donateItems) {
      item.dispose();
    }
    _donateItems.clear();
    _donateItems.add(_makeDonateItem());
  }

  Widget _addSurplusFeedSectionHeader({
    required IconData icon,
    required String title,
    required int count,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: primaryGreen),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.roboto(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          if (count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: lightGreenBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: primaryGreen,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _addSurplusFeedEmptyCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderGray),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: mediumGray.withValues(alpha: 0.35)),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.roboto(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: mediumGray,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.roboto(
              fontSize: 12,
              color: mediumGray.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildHomeStyleTodayFeed({
    required String businessId,
    required SurplusItemProvider surplusProv,
    required DonationProvider donationProv,
  }) {
    final now = DateTime.now();
    final todayListings = surplusProv.items
        .where((i) =>
            i.businessId == businessId &&
            i.listingType == 'sale' &&
            i.createdAt != null &&
            _sameCalendarDay(i.createdAt!, now))
        .toList()
      ..sort((a, b) => b.createdAt!.compareTo(a.createdAt!));

    final todayDonations = donationProv
        .getDonationsByBusiness(businessId)
        .where((d) => _sameCalendarDay(d.createdAt, now))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return [
      _addSurplusFeedSectionHeader(
        icon: Icons.sell_outlined,
        title: "Today's listings",
        count: todayListings.length,
      ),
      if (surplusProv.isLoading && todayListings.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: primaryGreen,
              ),
            ),
          ),
        )
      else if (todayListings.isEmpty)
        _addSurplusFeedEmptyCard(
          icon: Icons.sell_outlined,
          title: 'No listings today',
          subtitle: 'Sale listings you create today will appear here.',
        )
      else
        ...todayListings.map(
          (i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _TodaySaleListingCard(item: i),
          ),
        ),
      _addSurplusFeedSectionHeader(
        icon: Icons.volunteer_activism_outlined,
        title: "Today's donations",
        count: todayDonations.length,
      ),
      if (donationProv.isLoading && todayDonations.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: primaryGreen,
              ),
            ),
          ),
        )
      else if (todayDonations.isEmpty)
        _addSurplusFeedEmptyCard(
          icon: Icons.volunteer_activism_outlined,
          title: 'No donations today',
          subtitle: 'Donations you submit today will appear here.',
        )
      else
        ...todayDonations.map(
          (d) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: BusinessDonationItemCard(donation: d),
          ),
        ),
    ];
  }

  _DonateItemState _makeDonateItem() {
    final item = _DonateItemState();
    item.nameCtrl.addListener(() => setState(() {}));
    item.producedCtrl.addListener(() {
      setState(() {
        final t = item.producedCtrl.text;
        item.producedError = (t.isNotEmpty && int.tryParse(t) == null)
            ? 'Numbers only'
            : null;
      });
    });
    item.soldCtrl.addListener(() {
      setState(() {
        final t = item.soldCtrl.text;
        item.soldError = (t.isNotEmpty && int.tryParse(t) == null)
            ? 'Numbers only'
            : null;
      });
    });
    return item;
  }

  void _addDonateItem() {
    setState(() => _donateItems.add(_makeDonateItem()));
  }

  void _removeDonateItem(int index) {
    setState(() {
      _donateItems[index].dispose();
      _donateItems.removeAt(index);
    });
  }

  @override
  void dispose() {
    _producedQtyController.dispose();
    _soldQtyController.dispose();
    _originalPriceController.dispose();
    _discountPercentController.dispose();
    _expiryDateController.dispose();
    for (final item in _donateItems) {
      item.dispose();
    }
    super.dispose();
  }

  int? get _producedQty    => int.tryParse(_producedQtyController.text);
  int? get _soldQty        => int.tryParse(_soldQtyController.text);
  double? get _originalPrice  => double.tryParse(_originalPriceController.text);
  int? get _discountPercent => int.tryParse(_discountPercentController.text);

  int get _surplusQuantity {
    final produced = _producedQty ?? 0;
    final sold     = _soldQty    ?? 0;
    return produced > sold ? produced - sold : 0;
  }

  double get _discountedPrice {
    final price    = _originalPrice    ?? 0.0;
    final discount = _discountPercent  ?? 0;
    return price * (1 - discount / 100);
  }

  double get _potentialRevenue => _discountedPrice * _surplusQuantity;

  bool get _soldQtyExceedsProduced =>
      _soldQty != null && _producedQty != null && _soldQty! >= _producedQty!;

  bool get _isFormValid {
    if (_listingType == 'donate') {
      return _donateItems.isNotEmpty && _donateItems.every((i) => i.isValid);
    }
    return _saleCatalogItemId != null &&
        _producedQty != null && _producedQty! > 0 &&
        _soldQty     != null && _soldQty!     >= 0 && _soldQty! < (_producedQty ?? 0) &&
        _originalPrice   != null && _originalPrice!   > 0 &&
        _discountPercent != null && _discountPercent! >= 1 && _discountPercent! <= 100 &&
        _expiryDate != null &&
        !_expiryDate!.isBefore(DateTime.now().subtract(const Duration(days: 1)));
  }

  bool get _isFormValidIgnoringSoldQty {
    if (_listingType == 'donate') {
      return _donateItems.isNotEmpty && _donateItems.every((i) =>
          i.catalogItemId != null &&
          i.producedQty != null && i.producedQty! > 0 &&
          i.soldQty     != null && i.soldQty!     >= 0 &&
          i.expiryDate  != null &&
          !i.expiryDate!.isBefore(DateTime.now().subtract(const Duration(days: 1))));
    }
    return _saleCatalogItemId != null &&
        _producedQty != null && _producedQty! > 0 &&
        _soldQty     != null && _soldQty!     >= 0 &&
        _originalPrice   != null && _originalPrice!   > 0 &&
        _discountPercent != null && _discountPercent! >= 1 && _discountPercent! <= 100 &&
        _expiryDate != null &&
        !_expiryDate!.isBefore(DateTime.now().subtract(const Duration(days: 1)));
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _expiryDate = picked;
        _expiryDateController.text = _formatDate(picked);
        _expiryDateError = null;
      });
    }
  }

  Future<void> _selectDateForItem(_DonateItemState item) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        item.expiryDate = picked;
        item.expiryCtrl.text = _formatDate(picked);
        item.expiryError = null;
      });
    }
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  void _validateForm() {
    setState(() {
      _itemNameError = _producedQtyError = _soldQtyError =
          _originalPriceError = _discountPercentError = _expiryDateError = null;

      if (_saleCatalogItemId == null) {
        _itemNameError = 'Select an item';
      }

      if (_producedQtyController.text.isEmpty)
        _producedQtyError = 'Produced quantity is required';
      else if (int.tryParse(_producedQtyController.text) == null)
        _producedQtyError = 'This field must contain numbers only';
      else if (_producedQty! <= 0)
        _producedQtyError = 'Must be a positive integer';

      if (_soldQtyController.text.isEmpty)
        _soldQtyError = 'Sold quantity is required';
      else if (int.tryParse(_soldQtyController.text) == null)
        _soldQtyError = 'This field must contain numbers only';
      else if (_soldQty! < 0)
        _soldQtyError = 'Must be 0 or greater';
      else if (_soldQty! >= (_producedQty ?? 0))
        _soldQtyError = 'Must be less than produced quantity';

      if (_listingType != 'donate') {
        if (_originalPriceController.text.isEmpty)
          _originalPriceError = 'Original price is required';
        else if (double.tryParse(_originalPriceController.text) == null)
          _originalPriceError = 'This field must contain numbers only';
        else if (_originalPrice! <= 0)
          _originalPriceError = 'Must be a positive number';

        if (_discountPercentController.text.isEmpty)
          _discountPercentError = 'Discount percentage is required';
        else if (int.tryParse(_discountPercentController.text) == null)
          _discountPercentError = 'This field must contain numbers only';
        else if (_discountPercent! < 1 || _discountPercent! > 100)
          _discountPercentError = 'Must be between 1 and 100';
      }

      if (_expiryDate == null) {
        _expiryDateError = 'Expiry date is required';
      } else {
        final today      = DateTime.now();
        final expiryOnly = DateTime(_expiryDate!.year, _expiryDate!.month, _expiryDate!.day);
        final todayOnly  = DateTime(today.year, today.month, today.day);
        if (expiryOnly.isBefore(todayOnly)) _expiryDateError = 'Must be today or a future date';
      }
    });
  }

  bool _validateDonateItems() {
    bool ok = true;
    setState(() {
      for (final item in _donateItems) {
        item.nameError = item.producedError = item.soldError = item.expiryError = null;

        if (item.catalogItemId == null) {
          item.nameError = 'Select an item';
          ok = false;
        }

        if (item.producedCtrl.text.isEmpty) {
          item.producedError = 'Required'; ok = false;
        } else if (item.producedQty == null || item.producedQty! <= 0) {
          item.producedError = 'Positive integer required'; ok = false;
        }

        if (item.soldCtrl.text.isEmpty) {
          item.soldError = 'Required'; ok = false;
        } else if (item.soldQty == null || item.soldQty! < 0) {
          item.soldError = 'Must be 0 or greater'; ok = false;
        } else if (item.soldQty! >= (item.producedQty ?? 0)) {
          item.soldError = 'Must be less than produced'; ok = false;
        }

        if (item.expiryDate == null) {
          item.expiryError = 'Required'; ok = false;
        } else {
          final today      = DateTime.now();
          final expiryOnly = DateTime(item.expiryDate!.year, item.expiryDate!.month, item.expiryDate!.day);
          final todayOnly  = DateTime(today.year, today.month, today.day);
          if (expiryOnly.isBefore(todayOnly)) {
            item.expiryError = 'Must be today or future'; ok = false;
          }
        }
      }
    });
    return ok;
  }

  void _showListForSaleDialog() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => _ListForSaleDialog(
        surplusQty: _surplusQuantity,
        discountedPrice: _discountedPrice,
        onConfirm: () async {
          final surplusProvider = Provider.of<SurplusItemProvider>(context, listen: false);
          final authProvider    = Provider.of<AuthProvider>(context, listen: false);

          final businessId   = authProvider.currentUserId ?? '';
          final businessName = authProvider.currentUser?.businessName ?? 'Business';
          final businessType = authProvider.currentUser?.businessType ?? '';
          final businessArea = authProvider.currentUser?.area          ?? '';

          if (businessId.isEmpty) {
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: const Text('Please login to add surplus items'),
                backgroundColor: errorRed,
              ));
            }
            return;
          }

          final catalogItems = Provider.of<BusinessCatalogProvider>(context, listen: false).items;
          final saleName = _catalogItemName(catalogItems, _saleCatalogItemId) ?? '';

          final itemId = await surplusProvider.addSurplusItem(
            businessId: businessId, businessName: businessName,
            businessType: businessType, businessArea: businessArea,
            name: saleName,
            producedQuantity: _producedQty ?? 0, soldQuantity: _soldQty ?? 0,
            originalPrice: _originalPrice ?? 0.0, discountPercentage: _discountPercent ?? 0,
            expiryDate: _expiryDate!, listingType: 'sale', reservedForApp: true,
            imageUrl: _saleCatalogImageUrl,
            catalogItemId: _saleCatalogItemId,
            category: _saleCategory,
            description: _saleDescription,
          );

          if (context.mounted) {
            Navigator.pop(context);
            if (itemId != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: const Row(children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Items listed successfully!'),
                ]),
                backgroundColor: primaryGreen,
              ));
              if (context.canPop()) {
                context.pop();
              } else if (mounted) {
                setState(_resetListingForm);
              }
            } else {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(surplusProvider.error ?? 'Failed to list items'),
                backgroundColor: errorRed,
              ));
            }
          }
        },
      ),
    );
  }

  /// Submit all donate items at once.
  Future<void> _submitAllDonations() async {
    if (!_validateDonateItems()) return;

    final surplusProvider  = Provider.of<SurplusItemProvider>(context, listen: false);
    final donationProvider = Provider.of<DonationProvider>(context, listen: false);
    final authProvider     = Provider.of<AuthProvider>(context, listen: false);

    final businessId   = authProvider.currentUserId ?? '';
    final businessName = authProvider.currentUser?.businessName ?? 'Business';
    final businessType = authProvider.currentUser?.businessType ?? '';
    final businessArea = authProvider.currentUser?.area          ?? '';

    if (businessId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Please login to add surplus items'),
        backgroundColor: errorRed,
      ));
      return;
    }

    int successCount = 0;
    String? lastError;

    for (final item in _donateItems) {
      final itemId = await surplusProvider.addSurplusItem(
        businessId: businessId, businessName: businessName,
        businessType: businessType, businessArea: businessArea,
        name: item.nameCtrl.text.trim(),
        producedQuantity: item.producedQty ?? 0,
        soldQuantity: item.soldQty ?? 0,
        originalPrice: 0.0, discountPercentage: 0,
        expiryDate: item.expiryDate!, listingType: 'donation', reservedForApp: true,
        imageUrl: item.catalogImageUrl,
        catalogItemId: item.catalogItemId,
        category: item.category,
        description: item.description,
      );
      if (itemId == null) { lastError = surplusProvider.error; continue; }

      final donated = await surplusProvider.donateSurplusItem(
        itemId: itemId, quantity: item.surplus,
        businessId: businessId, businessName: businessName,
        businessArea: businessArea,
        itemName: item.nameCtrl.text.trim(),
        expiryDate: item.expiryDate!,
      );
      if (donated) {
        successCount++;
      } else {
        lastError = surplusProvider.error;
      }
    }

    if (!mounted) return;

    donationProvider.streamBusinessDonations(businessId);

    if (successCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle, color: Colors.white),
          const SizedBox(width: 8),
          Text('$successCount donation${successCount > 1 ? 's' : ''} submitted!'),
        ]),
        backgroundColor: primaryGreen,
      ));
      if (context.canPop()) {
        context.pop();
      } else if (mounted) {
        setState(_resetDonateForm);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lastError ?? 'Failed to submit donations'),
        backgroundColor: errorRed,
      ));
    }
  }

  Widget _buildDonateItemCard(
    int index,
    _DonateItemState item,
    List<BusinessCatalogItem> catalogItems,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderGray),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row: label + remove button ──────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryGreen.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Item ${index + 1}',
                    style: GoogleFonts.roboto(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: primaryGreen,
                    ),
                  ),
                ),
                const Spacer(),
                if (_donateItems.length > 1)
                  GestureDetector(
                    onTap: () => _removeDonateItem(index),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: errorRed.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.close, size: 16, color: errorRed),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            MenuItemNameDropdown(
              items: catalogItems,
              selectedId: item.catalogItemId,
              errorText: item.nameError,
              onSelected: (selected) {
                setState(() {
                  if (selected == null) {
                    item.catalogItemId = null;
                    item.catalogImageUrl = null;
                    item.category = null;
                    item.description = null;
                    item.nameCtrl.clear();
                  } else {
                    final duplicate = _donateItems.any(
                      (d) => d != item && d.catalogItemId == selected.id,
                    );
                    if (duplicate) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${selected.name} is already in this donation'),
                          backgroundColor: mediumGray,
                        ),
                      );
                      return;
                    }
                    _applyCatalogToDonateItem(item, selected);
                  }
                });
              },
            ),
            const SizedBox(height: 12),

            _buildTextField(
              hint: 'Produced Qty',
              controller: item.producedCtrl,
              keyboardType: TextInputType.number,
              errorText: item.producedError,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              hint: 'Sold Qty',
              controller: item.soldCtrl,
              keyboardType: TextInputType.number,
              errorText: item.soldError,
            ),
            const SizedBox(height: 12),

            // ── Expiry date ─────────────────────────────────────────────
            _buildItemExpiryField(item),

            // ── Surplus preview ─────────────────────────────────────────
            if (item.surplus > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: primaryGreen.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 14, color: primaryGreen),
                    const SizedBox(width: 6),
                    Text(
                      'Surplus: ${item.surplus} units will be donated',
                      style: GoogleFonts.roboto(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: primaryGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItemExpiryField(_DonateItemState item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 56,
          child: TextField(
            readOnly: true,
            onTap: () => _selectDateForItem(item),
            controller: item.expiryCtrl,
            style: GoogleFonts.roboto(
              fontSize: 15,
              color: item.expiryDate != null ? darkText : placeholderGray,
            ),
            decoration: InputDecoration(
              hintText: 'Expiry Date',
              hintStyle: GoogleFonts.roboto(fontSize: 15, color: placeholderGray),
              suffixIcon: Icon(Icons.calendar_today_outlined, color: primaryGreen),
              filled: true,
              fillColor: lightBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: item.expiryError != null ? errorRed : borderGray),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: item.expiryError != null ? errorRed : borderGray),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                    color: item.expiryError != null ? errorRed : primaryGreen, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              isDense: true,
            ),
          ),
        ),
        if (item.expiryError != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              item.expiryError!,
              style: GoogleFonts.roboto(fontSize: 12, color: errorRed),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTypeCard({
    required String type,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _listingType == type;
    return GestureDetector(
      onTap: () => setState(() {
        if (_listingType == type) {
          _listingType = null;
        } else {
          _listingType = type;
        }
        _clearListingFormErrors();
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected ? primaryGreen.withValues(alpha: 0.08) : lightBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? primaryGreen : borderGray,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected ? primaryGreen.withValues(alpha: 0.12) : borderGray.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: isSelected ? primaryGreen : mediumGray, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: GoogleFonts.roboto(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSelected ? primaryGreen : darkText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.roboto(
                fontSize: 11,
                color: isSelected ? primaryGreen.withValues(alpha: 0.7) : mediumGray,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpiryDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 56,
          child: TextField(
            readOnly: true,
            onTap: _selectDate,
            controller: _expiryDateController,
            style: GoogleFonts.roboto(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: _expiryDate != null ? darkText : placeholderGray,
            ),
            decoration: InputDecoration(
              hintText: 'Expiry Date',
              hintStyle: GoogleFonts.roboto(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: placeholderGray,
              ),
              suffixIcon: Icon(Icons.calendar_today_outlined, color: primaryGreen),
              filled: true,
              fillColor: lightBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _expiryDateError != null ? errorRed : borderGray, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _expiryDateError != null ? errorRed : borderGray, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _expiryDateError != null ? errorRed : primaryGreen, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              isDense: true,
            ),
          ),
        ),
        if (_expiryDateError != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              _expiryDateError!,
              style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.w400, color: errorRed),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w500, color: darkText)),
        Text(value, style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w400, color: primaryGreen)),
      ],
    );
  }

  Widget _buildTextField({
    required String hint,
    required TextEditingController controller,
    TextInputType? keyboardType,
    String? errorText,
    Widget? suffix,
    VoidCallback? onTap,
    bool readOnly = false,
  }) {
    final hasError = errorText != null && errorText.isNotEmpty;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 56,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            readOnly: readOnly,
            onTap: onTap,
            style: GoogleFonts.roboto(
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: readOnly ? mediumGray : darkText,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.roboto(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: placeholderGray,
              ),
              suffixIcon: suffix != null
                  ? Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: Center(
                        widthFactor: 1.0,
                        child: suffix,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: readOnly ? borderGray.withValues(alpha: 0.35) : lightBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: hasError ? errorRed : borderGray, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: hasError ? errorRed : borderGray, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: hasError ? errorRed : primaryGreen, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              isDense: true,
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorText,
              style: GoogleFonts.roboto(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: errorRed,
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final surplusProv = Provider.of<SurplusItemProvider>(context);
    final donationProv = Provider.of<DonationProvider>(context);
    final catalogProv = Provider.of<BusinessCatalogProvider>(context);
    final catalogItems = catalogProv.items;
    final businessId = auth.currentUserId ?? '';

    return PopScope(
      canPop: _listingType == null,
      onPopInvokedWithResult: (bool didPop, dynamic result) {
        if (didPop) return;
        if (_listingType != null) {
          setState(() => _listingType = null);
        }
      },
      child: Scaffold(
      backgroundColor: lightBackground,
      // ── Fixed action button at bottom ─────────────────────────────────
      bottomNavigationBar: _listingType == null ? null : SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: _listingType == 'list'
              ? ElevatedButton(
                  onPressed: _isFormValid || _isFormValidIgnoringSoldQty
                      ? () {
                          _validateForm();
                          if (_soldQtyExceedsProduced) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: const Text('Sold quantity must be less than produced quantity'),
                              backgroundColor: errorRed,
                            ));
                            return;
                          }
                          if (_isFormValid) _showListForSaleDialog();
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: primaryGreen.withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text('List for Sale', style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                )
              : ElevatedButton(
                  onPressed: _donateItems.isNotEmpty ? _submitAllDonations : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: primaryGreen.withValues(alpha: 0.5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text(
                    _donateItems.length > 1 ? 'Donate All (${_donateItems.length} items)' : 'Donate',
                    style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              // ── Green banner header ────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                decoration: BoxDecoration(
                  color: primaryGreen,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: primaryGreen.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_listingType != null)
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        icon: const Icon(Icons.close, color: Colors.white, size: 22),
                        onPressed: () => setState(() => _listingType = null),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Add Surplus Item',
                            style: GoogleFonts.dmSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _listingType == null
                                ? 'What would you like to do with your surplus?'
                                : (_listingType == 'list'
                                    ? 'Fill in the details to list for sale.'
                                    : 'Fill in the details to donate.'),
                            style: GoogleFonts.dmSans(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Type selector ──────────────────────────────────────────
              Row(
                children: [
                  Expanded(child: _buildTypeCard(
                    type: 'list',
                    icon: Icons.sell_outlined,
                    title: 'List for Sale',
                    subtitle: 'Sell at a discount',
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _buildTypeCard(
                    type: 'donate',
                    icon: Icons.volunteer_activism_outlined,
                    title: 'Donate',
                    subtitle: 'Give to charity',
                  )),
                ],
              ),

              if (_listingType != null) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => _listingType = null),
                    child: Text(
                      "Back to today's listings & donations",
                      style: GoogleFonts.roboto(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: primaryGreen,
                      ),
                    ),
                  ),
                ),
              ],

              if (_listingType == null && businessId.isNotEmpty) ...[
                const SizedBox(height: 24),
                ..._buildHomeStyleTodayFeed(
                  businessId: businessId,
                  surplusProv: surplusProv,
                  donationProv: donationProv,
                ),
                const SizedBox(height: 24),
              ],

              // ── Fields (shown only after type is chosen) ───────────────
              if (_listingType == 'list') ...[
                const SizedBox(height: 28),

                // ── Item fields card ───────────────────────────────────
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderGray),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MenuItemNameDropdown(
                          items: catalogItems,
                          selectedId: _saleCatalogItemId,
                          errorText: _itemNameError,
                          onSelected: (selected) {
                            setState(() {
                              if (selected == null) {
                                _saleCatalogItemId = null;
                                _resetListingForm();
                              } else {
                                _saleCatalogItemId = selected.id;
                                _applyCatalogToSale(selected);
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(hint: 'Produced Quantity', controller: _producedQtyController, keyboardType: TextInputType.number, errorText: _producedQtyError),
                        const SizedBox(height: 16),
                        _buildTextField(hint: 'Sold Quantity', controller: _soldQtyController, keyboardType: TextInputType.number, errorText: _soldQtyError),
                        const SizedBox(height: 16),
                        _buildTextField(
                          hint: 'Original Price', controller: _originalPriceController,
                          keyboardType: TextInputType.number, errorText: _originalPriceError,
                          readOnly: _salePriceLocked,
                          suffix: Text('JOD', style: GoogleFonts.roboto(fontSize: 15, color: placeholderGray)),
                        ),
                        const SizedBox(height: 16),
                        _buildTextField(
                          hint: 'Discount Percentage', controller: _discountPercentController,
                          keyboardType: TextInputType.number, errorText: _discountPercentError,
                          suffix: Text('%', style: GoogleFonts.roboto(fontSize: 15, color: placeholderGray)),
                        ),
                        const SizedBox(height: 16),
                        _buildExpiryDateField(),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Summary card (separate) ────────────────────────────
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderGray),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildSummaryRow('Surplus Quantity:', '$_surplusQuantity units'),
                        const SizedBox(height: 10),
                        _buildSummaryRow('Discounted Price:', '${_discountedPrice.toStringAsFixed(2)} JOD'),
                        const SizedBox(height: 10),
                        _buildSummaryRow('Potential Revenue:', '${_potentialRevenue.toStringAsFixed(2)} JOD'),
                      ],
                    ),
                  ),
                ),

                // Space so content clears the fixed bottom bar
                const SizedBox(height: 100),
              ],

              // ── Donate mode: multi-item ────────────────────────────────
              if (_listingType == 'donate') ...[
                const SizedBox(height: 28),

                // Render each item card
                for (int i = 0; i < _donateItems.length; i++) ...[
                  _buildDonateItemCard(i, _donateItems[i], catalogItems),
                  const SizedBox(height: 4),
                ],

                if (catalogItems.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _addDonateItem,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.add_circle_outline, color: primaryGreen, size: 16),
                      label: Text(
                        'Add another item',
                        style: GoogleFonts.roboto(fontSize: 13, fontWeight: FontWeight.w600, color: primaryGreen),
                      ),
                    ),
                  ),
                // Extra space so content clears the fixed bottom bar
                const SizedBox(height: 100),
              ],
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _TodaySaleListingCard extends StatelessWidget {
  final SurplusItem item;

  const _TodaySaleListingCard({required this.item});

  static const _green = Color(0xFF519A66);
  static const _dark = Color(0xFF1F2937);
  static const _gray = Color(0xFF6B7280);
  static const _border = Color(0xFFE5E7EB);
  static const _lightGreen = Color(0xFFE8F5E9);

  String _statusLabel(String s) {
    switch (s) {
      case 'sold':
        return 'Sold';
      case 'donated':
        return 'Donated';
      case 'available':
      default:
        return 'Available';
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'sold':
        return _gray;
      case 'donated':
        return const Color(0xFFD97706);
      default:
        return _green;
    }
  }

  Color _statusBg(String s) {
    switch (s) {
      case 'sold':
        return const Color(0xFFF3F4F6);
      case 'donated':
        return const Color(0xFFFEF3C7);
      default:
        return _lightGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = item.status;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ItemImageThumbnail(imageUrl: item.imageUrl, size: 56, borderRadius: 10),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              style: GoogleFonts.roboto(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: _dark,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: _statusBg(st),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _statusLabel(st),
                              style: GoogleFonts.roboto(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: _statusColor(st),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 1, color: _border),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.inventory_2_outlined, size: 14, color: _gray),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${item.quantityAvailable} available · Surplus ${item.surplusQuantity}',
                    style: GoogleFonts.roboto(fontSize: 13, color: _gray),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Icon(Icons.payments_outlined, size: 14, color: _gray),
                const SizedBox(width: 5),
                Text(
                  '${item.discountedPrice.toStringAsFixed(2)} JOD',
                  style: GoogleFonts.roboto(fontSize: 13, color: _gray),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Icon(Icons.schedule_outlined, size: 14, color: _gray),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    item.expiryText,
                    style: GoogleFonts.roboto(fontSize: 13, color: _gray),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ListForSaleDialog extends StatelessWidget {
  final int surplusQty;
  final double discountedPrice;
  final VoidCallback onConfirm;

  const _ListForSaleDialog({
    required this.surplusQty,
    required this.discountedPrice,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final adjustedRevenue = discountedPrice * surplusQty;
    final darkText = const Color(0xFF1F2937);
    final mediumGray = const Color(0xFF6B7280);

    return AppDialog(
      maxWidth: 400,
      titleText: 'Confirm Listing',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You are reserving $surplusQty ${surplusQty == 1 ? 'item' : 'items'} to be sold exclusively through the Wasteless app. They will not be available for walk-in customers.',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: mediumGray,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Potential revenue from this surplus: ${adjustedRevenue.toStringAsFixed(2)} JOD',
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ],
      ),
      actions: AppDialogActions(
        onCancel: () => Navigator.pop(context),
        actionButtons: [
          AppDialogActionButton(
            label: 'Confirm',
            onPressed: onConfirm,
          ),
        ],
      ),
    );
  }
}
