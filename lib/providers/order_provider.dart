import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cart_item.dart';
import '../utils/firestore_date_string.dart';
import 'surplus_item_provider.dart';

class OrderProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _lastOrderId;
  String? _error;

  bool get isLoading => _isLoading;
  String? get lastOrderId => _lastOrderId;
  String? get error => _error;

  /// Places an order by:
  ///   1. Writing an `orders` document to Firestore.
  ///   2. Reserving each cart item via [SurplusItemProvider.reserveItemForCustomer].
  ///
  /// Returns `true` on success, `false` on failure.
  Future<bool> placeOrder({
    required String customerId,
    required List<CartItem> cartItems,
    required String fulfillmentMethod, // 'pickup' or 'delivery'
    Map<String, String>? deliveryAddress, // {area, street, building}
    required String paymentMethod, // 'cash' or 'card'
    required double subtotal,
    required double deliveryFee,
    required SurplusItemProvider surplusProvider,
  }) async {
    if (cartItems.isEmpty) {
      _error = 'Cart is empty';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final total = subtotal + deliveryFee;
      
      final dateString = firestoreDateStringNow();

      // Build item list for Firestore
      final itemsData = cartItems.map((ci) => {
        'itemId': ci.surplusItem.id,
        'name': ci.surplusItem.name,
        'quantity': ci.quantity,
        'unitPrice': ci.surplusItem.discountedPrice,
        'originalUnitPrice': ci.surplusItem.originalPrice,
        'businessId': ci.surplusItem.businessId,
        'businessName': ci.surplusItem.businessName,
      }).toList();

      // Derive the business id from the first cart item (all items in a cart
      // belong to the same business).
      final businessId = cartItems.first.surplusItem.businessId;
      debugPrint('[OrderProvider] Writing order with businessId="$businessId"  customerId="$customerId"');

      // Write order document — businessId at the top level enables the
      // business to query their orders with a simple where() filter.
      final docRef = await _firestore.collection('orders').add({
        'customerId': customerId,
        'businessId': businessId,
        'items': itemsData,
        'fulfillmentMethod': fulfillmentMethod,
        'deliveryAddress': fulfillmentMethod == 'delivery' ? deliveryAddress : null,
        'paymentMethod': paymentMethod,
        'subtotal': subtotal,
        'deliveryFee': deliveryFee,
        'total': total,
        'status': 'pending',
        'dateString': dateString,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _lastOrderId = docRef.id;
      debugPrint('[OrderProvider] Order placed: ${docRef.id}');

      // Reserve each cart item in Firestore
      for (final ci in cartItems) {
        final reserved = await surplusProvider.reserveItemForCustomer(
          ci.surplusItem.id,
          ci.quantity,
        );
        if (!reserved) {
          debugPrint('[OrderProvider] Warning: could not reserve item ${ci.surplusItem.id}');
        }
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to place order: $e';
      _isLoading = false;
      debugPrint('[OrderProvider] placeOrder error: $e');
      notifyListeners();
      return false;
    }
  }
}
