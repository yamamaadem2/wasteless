import 'donation.dart';

/// Represents a donation item in the charity's cart before submission
class DonationCartItem {
  final Donation donation;
  final int requestedQuantity;

  DonationCartItem({
    required this.donation,
    required this.requestedQuantity,
  });

  /// Create a copy with updated quantity
  DonationCartItem copyWith({int? requestedQuantity}) {
    return DonationCartItem(
      donation: donation,
      requestedQuantity: requestedQuantity ?? this.requestedQuantity,
    );
  }

  /// Validate that requested quantity doesn't exceed available
  bool get isValidQuantity {
    return requestedQuantity > 0 && requestedQuantity <= donation.quantity;
  }

  String get businessName => donation.businessName;
  String get businessArea => donation.businessArea;
  String get businessId => donation.businessId;
  String get itemName => donation.itemName;
  int get availableQuantity => donation.quantity;
  DateTime get pickupDeadline => donation.pickupDeadline;
}
