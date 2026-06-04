import 'package:cloud_firestore/cloud_firestore.dart';

class OrderItem {
  final String itemId;
  final String name;
  final int quantity;
  final double unitPrice;
  final double originalUnitPrice;
  final String businessId;
  final String businessName;

  const OrderItem({
    required this.itemId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.originalUnitPrice,
    required this.businessId,
    required this.businessName,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      itemId: map['itemId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      quantity: map['quantity'] as int? ?? 1,
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0.0,
      originalUnitPrice:
          (map['originalUnitPrice'] as num?)?.toDouble() ?? 0.0,
      businessId: map['businessId'] as String? ?? '',
      businessName: map['businessName'] as String? ?? '',
    );
  }
}

class AppOrder {
  final String id;
  final String customerId;
  final List<OrderItem> items;
  final String fulfillmentMethod; // 'pickup' or 'delivery'
  final Map<String, String>? deliveryAddress; // {area, street, building}
  final String paymentMethod; // 'cash' or 'card'
  final double subtotal;
  final double deliveryFee;
  final double total;
  final String status; // pending, accepted, rejected, ready_for_pickup, completed, cancelled
  final String? cancellationReason;
  final bool appSaleRecorded;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AppOrder({
    required this.id,
    required this.customerId,
    required this.items,
    required this.fulfillmentMethod,
    this.deliveryAddress,
    required this.paymentMethod,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.status,
    this.cancellationReason,
    this.appSaleRecorded = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AppOrder.fromFirestore(String docId, Map<String, dynamic> data) {
    final rawItems = data['items'] as List<dynamic>? ?? [];
    final items = rawItems
        .map((e) => OrderItem.fromMap(e as Map<String, dynamic>))
        .toList();

    final rawAddress = data['deliveryAddress'] as Map<String, dynamic>?;
    final deliveryAddress = rawAddress != null
        ? rawAddress.map((k, v) => MapEntry(k, v.toString()))
        : null;

    final createdTs = data['createdAt'] as Timestamp?;
    final updatedTs = data['updatedAt'] as Timestamp?;

    return AppOrder(
      id: docId,
      customerId: _stringField(data['customerId']),
      items: items,
      fulfillmentMethod: _parseFulfillmentMethod(data['fulfillmentMethod']),
      deliveryAddress: deliveryAddress,
      paymentMethod: data['paymentMethod'] as String? ?? 'cash',
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0.0,
      deliveryFee: (data['deliveryFee'] as num?)?.toDouble() ?? 0.0,
      total: (data['total'] as num?)?.toDouble() ?? 0.0,
      status: _parseStatus(data['status']),
      cancellationReason: data['cancellationReason'] as String?,
      appSaleRecorded: data['appSaleRecorded'] == true,
      createdAt: createdTs?.toDate() ?? DateTime.now(),
      updatedAt: updatedTs?.toDate() ?? DateTime.now(),
    );
  }

  bool get isPending    => status == 'pending';
  bool get isAccepted   => status == 'accepted';
  bool get isReady      => status == 'ready_for_pickup';
  bool get isRejected   => status == 'rejected';
  bool get isCancelled  => status == 'cancelled';
  bool get isCompleted  => status == 'completed';
  bool get isCancelledBecauseExpired => isCancelled && cancellationReason == 'item_expired';
  bool get isDelivery => fulfillmentMethod == 'delivery';

  /// Pickup order collected by the customer.
  bool get isPickedUp => !isDelivery && isCompleted;

  /// Delivery order handed off / on the way to the customer.
  bool get isOutForDelivery => isDelivery && isReady;

  /// Sold on dashboard charts only when handoff is finished (`completed`:
  /// picked up or delivered). Pending, accepted, and ready_for_pickup do not count.
  bool get countsTowardAppSold => !isRejected && !isCancelled && isCompleted;

  /// Whether transitioning to [newStatus] should increment surplus `soldQuantity`.
  bool shouldRecordAppSaleForTransition(String newStatus) {
    if (isRejected || isCancelled || appSaleRecorded) return false;
    if (isCompleted) return false;
    return newStatus == 'completed';
  }

  AppOrder copyWith({
    String? status,
    bool? appSaleRecorded,
    DateTime? updatedAt,
  }) {
    return AppOrder(
      id: id,
      customerId: customerId,
      items: items,
      fulfillmentMethod: fulfillmentMethod,
      deliveryAddress: deliveryAddress,
      paymentMethod: paymentMethod,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      total: total,
      status: status ?? this.status,
      appSaleRecorded: appSaleRecorded ?? this.appSaleRecorded,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String _parseFulfillmentMethod(dynamic raw) {
    final normalized = (raw?.toString() ?? 'pickup').toLowerCase().trim();
    return normalized == 'delivery' ? 'delivery' : 'pickup';
  }

  static String _stringField(dynamic value) {
    if (value == null) return '';
    if (value is DocumentReference) return value.id;
    return value.toString();
  }

  /// Normalizes Firestore status values for UI helpers.
  static String _parseStatus(dynamic raw) {
    if (raw == null) return 'pending';
    final normalized = raw.toString().toLowerCase().trim().replaceAll(' ', '_');
    switch (normalized) {
      case 'ready':
      case 'ready_for_pickup':
        return 'ready_for_pickup';
      case 'picked_up':
      case 'pickedup':
        return 'completed';
      case 'delivered':
        return 'completed';
      case 'out_for_delivery':
        return 'ready_for_pickup';
      case 'cancelled':
      case 'canceled':
        return 'cancelled';
      default:
        return normalized;
    }
  }
}
