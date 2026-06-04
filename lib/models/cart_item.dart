import 'surplus_item.dart';

class CartItem {
  final SurplusItem surplusItem;
  int quantity;

  CartItem({
    required this.surplusItem,
    this.quantity = 1,
  });

  double get subtotal => surplusItem.discountedPrice * quantity;
  
  double get savings => 
      (surplusItem.originalPrice - surplusItem.discountedPrice) * quantity;
}
