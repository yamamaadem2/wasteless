import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/donation.dart';
import '../models/donation_cart_item.dart';
import '../utils/firestore_date_string.dart';

class DonationCartProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<DonationCartItem> _items = [];
  bool _isSubmitting = false;
  String? _error;

  List<DonationCartItem> get items => _items;
  bool get isSubmitting => _isSubmitting;
  String? get error => _error;

  int get itemCount => _items.length;

  int get totalItems => _items.fold(0, (total, item) => total + item.requestedQuantity);

  /// Group items by business for easier management
  Map<String, List<DonationCartItem>> get itemsByBusiness {
    final Map<String, List<DonationCartItem>> grouped = {};
    for (final item in _items) {
      final businessId = item.businessId;
      if (!grouped.containsKey(businessId)) {
        grouped[businessId] = [];
      }
      grouped[businessId]!.add(item);
    }
    return grouped;
  }

  /// Get number of unique businesses in cart
  int get businessCount => itemsByBusiness.keys.length;

  /// Add donation to cart with specified quantity
  void addToCart(Donation donation, {int quantity = 1}) {
    // Check if item already exists
    final existingIndex = _items.indexWhere(
      (item) => item.donation.id == donation.id,
    );

    if (existingIndex >= 0) {
      // Update quantity if already in cart
      final currentItem = _items[existingIndex];
      final newQuantity = currentItem.requestedQuantity + quantity;
      
      // Don't exceed available quantity
      if (newQuantity <= donation.quantity) {
        _items[existingIndex] = currentItem.copyWith(requestedQuantity: newQuantity);
      }
    } else {
      // Add new item to cart
      _items.add(DonationCartItem(
        donation: donation,
        requestedQuantity: quantity.clamp(1, donation.quantity),
      ));
    }

    _error = null;
    notifyListeners();
  }

  /// Remove item from cart
  void removeFromCart(String donationId) {
    _items.removeWhere((item) => item.donation.id == donationId);
    _error = null;
    notifyListeners();
  }

  /// Update quantity for a specific item
  void updateQuantity(String donationId, int quantity) {
    final index = _items.indexWhere((item) => item.donation.id == donationId);
    if (index >= 0) {
      if (quantity <= 0) {
        _items.removeAt(index);
      } else {
        final item = _items[index];
        // Clamp to available quantity
        final newQuantity = quantity.clamp(1, item.donation.quantity);
        _items[index] = item.copyWith(requestedQuantity: newQuantity);
      }
      _error = null;
      notifyListeners();
    }
  }

  /// Check if donation is in cart
  bool isInCart(String donationId) {
    return _items.any((item) => item.donation.id == donationId);
  }

  /// Get quantity of donation in cart
  int getQuantity(String donationId) {
    final item = _items.firstWhere(
      (item) => item.donation.id == donationId,
      orElse: () => DonationCartItem(
        donation: Donation(
          id: donationId,
          businessId: '',
          businessName: '',
          businessArea: '',
          itemName: '',
          quantity: 0,
          pickupDeadline: DateTime.now(),
          createdAt: DateTime.now(),
        ),
        requestedQuantity: 0,
      ),
    );
    return item.requestedQuantity;
  }

  /// Clear all items from cart
  void clearCart() {
    _items.clear();
    _error = null;
    notifyListeners();
  }

  /// Submit all cart items as donation requests
  Future<bool> submitAllRequests({
    required String charityId,
    required String charityName,
    String? charityPhone,
    String? charityEmail,
  }) async {
    if (_items.isEmpty) {
      _error = 'Cart is empty';
      notifyListeners();
      return false;
    }

    // Validate all items
    for (final item in _items) {
      if (!item.isValidQuantity) {
        _error = 'Invalid quantity for ${item.itemName}';
        notifyListeners();
        return false;
      }
    }

    _isSubmitting = true;
    _error = null;
    notifyListeners();

    try {
      final authUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
      final effectiveCharityId = authUid.isNotEmpty ? authUid : charityId.trim();
      
      if (effectiveCharityId.isEmpty) {
        throw Exception('You must be signed in to request pickup.');
      }

      final phone = charityPhone?.trim() ?? '';
      final email = charityEmail?.trim() ?? '';
      
      final dateString = firestoreDateStringNow();

      final List<String> successfulIds = [];
      final List<String> failedItems = [];

      for (final cartItem in _items) {
        try {
          final donationRef = _firestore.collection('donations').doc(cartItem.donation.id);
          
          // Check if donation is still available
          final donationDoc = await donationRef.get();
          if (!donationDoc.exists) {
            failedItems.add('${cartItem.itemName} (not found)');
            continue;
          }

          final data = donationDoc.data()!;
          final status = (data['status'] as String? ?? '').trim().toLowerCase();
          
          if (status != 'available') {
            failedItems.add('${cartItem.itemName} (no longer available)');
            continue;
          }

          // Extract business ID - handle both string and DocumentReference formats
          final businessIdRaw = data['businessId'] ?? data['business_id'];
          final businessId = businessIdRaw is DocumentReference 
              ? businessIdRaw.id 
              : (businessIdRaw as String? ?? cartItem.donation.businessId);

          // Update donation document
          final donationUpdate = <String, dynamic>{
            'status': 'pending',
            'businessId': businessId,
            'charityId': effectiveCharityId,
            'charityName': charityName,
            'quantity': cartItem.requestedQuantity, // Update to requested quantity
            'pickupRequestedAt': FieldValue.serverTimestamp(),
            'dateString': firestoreDateStringNow(),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          if (phone.isNotEmpty) donationUpdate['charityPhone'] = phone;
          if (email.isNotEmpty) donationUpdate['charityEmail'] = email;

          // Write donation first, then donation_requests. A single batch makes
          // donation_requests rules evaluate get(donations) before charityId is
          // visible, causing permission-denied on create.
          await donationRef.update(donationUpdate);

          final reqRef = _firestore.collection('donation_requests').doc(cartItem.donation.id);
          final reqPayload = <String, dynamic>{
            'donationId': cartItem.donation.id,
            'businessId': businessId,
            'charityId': effectiveCharityId,
            'charityName': charityName,
            'status': 'pending',
            'itemName': cartItem.itemName,
            'quantity': cartItem.requestedQuantity,
            'businessName': cartItem.businessName,
            'businessArea': cartItem.businessArea,
            'pickupDeadline': data['pickupDeadline'],
            'donationType': data['donationType'] ?? 'manual',
            'dateString': dateString,
            'pickupRequestedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
          };
          if (data['surplusItemId'] != null) {
            reqPayload['surplusItemId'] = data['surplusItemId'];
          }
          if (phone.isNotEmpty) reqPayload['charityPhone'] = phone;
          if (email.isNotEmpty) reqPayload['charityEmail'] = email;

          await reqRef.set(reqPayload, SetOptions(merge: true));

          successfulIds.add(cartItem.donation.id);
        } catch (e) {
          debugPrint('[DonationCartProvider] Error processing ${cartItem.itemName}: $e');
          failedItems.add('${cartItem.itemName} ($e)');
        }
      }

      if (successfulIds.isNotEmpty) {
        _items.removeWhere((item) => successfulIds.contains(item.donation.id));
      }

      _isSubmitting = false;

      if (failedItems.isEmpty) {
        // All items succeeded
        _error = null;
        notifyListeners();
        return true;
      } else if (successfulIds.isEmpty) {
        // All items failed
        _error = 'Failed to submit requests: ${failedItems.join(", ")}';
        notifyListeners();
        return false;
      } else {
        // Partial success
        _error = 'Some items failed: ${failedItems.join(", ")}';
        notifyListeners();
        return true; // Return true since some succeeded
      }
    } catch (e) {
      _error = 'Failed to submit requests: $e';
      debugPrint('[DonationCartProvider] Error submitting cart: $e');
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  /// Clear error message
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
