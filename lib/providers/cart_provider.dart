import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/surplus_item.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => _items;

  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _items.fold(0.0, (sum, item) => sum + item.subtotal);

  double get totalSavings => _items.fold(0.0, (sum, item) => sum + item.savings);

  double get total => subtotal; // Add delivery fee if needed

  void addToCart(SurplusItem item, {int quantity = 1}) {
    final existingIndex = _items.indexWhere((cartItem) => cartItem.surplusItem.id == item.id);
    
    if (existingIndex >= 0) {
      _items[existingIndex].quantity += quantity;
    } else {
      _items.add(CartItem(surplusItem: item, quantity: quantity));
    }
    
    notifyListeners();
  }

  void removeFromCart(String itemId) {
    _items.removeWhere((item) => item.surplusItem.id == itemId);
    notifyListeners();
  }

  void updateQuantity(String itemId, int quantity) {
    final index = _items.indexWhere((item) => item.surplusItem.id == itemId);
    if (index >= 0) {
      if (quantity <= 0) {
        _items.removeAt(index);
      } else {
        _items[index].quantity = quantity;
      }
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }

  bool isInCart(String itemId) {
    return _items.any((item) => item.surplusItem.id == itemId);
  }

  int getQuantity(String itemId) {
    final item = _items.firstWhere(
      (item) => item.surplusItem.id == itemId,
      orElse: () => CartItem(surplusItem: SurplusItem(
        id: itemId,
        businessId: '',
        businessName: '',
        businessType: '',
        businessArea: '',
        name: '',
        producedQuantity: 0,
        soldQuantity: 0,
        originalPrice: 0,
        discountPercentage: 0,
        expiryDate: DateTime.now(),
        status: 'available',
        listingType: 'sale',
        quantityAvailable: 0,
      ), quantity: 0),
    );
    return item.quantity;
  }
}
