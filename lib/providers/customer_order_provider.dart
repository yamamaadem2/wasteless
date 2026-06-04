import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order.dart';

class CustomerOrderProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<AppOrder> _orders = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription<QuerySnapshot>? _subscription;
  String? _currentCustomerId;

  List<AppOrder> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Live updates for a single order (detail sheet, deep links).
  Stream<AppOrder?> streamOrder(String orderId) {
    if (orderId.isEmpty) {
      return Stream<AppOrder?>.value(null);
    }
    return _firestore.collection('orders').doc(orderId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      final order =
          AppOrder.fromFirestore(doc.id, doc.data() as Map<String, dynamic>);
      _syncOrderInList(order);
      return order;
    });
  }

  void _syncOrderInList(AppOrder order) {
    final index = _orders.indexWhere((o) => o.id == order.id);
    if (index < 0) return;
    final existing = _orders[index];
    if (existing.status == order.status &&
        existing.updatedAt == order.updatedAt) {
      return;
    }
    _orders[index] = order;
    notifyListeners();
  }

  /// Stream all orders placed by this customer, newest first.
  void streamCustomerOrders(String customerId) {
    if (customerId.isEmpty) return;
    if (_currentCustomerId == customerId && _subscription != null) return;

    _currentCustomerId = customerId;
    _subscription?.cancel();

    _isLoading = true;
    _error = null;
    notifyListeners();

    debugPrint('[CustomerOrderProvider] ▶ streaming orders for customerId="$customerId"');

    _subscription = _firestore
        .collection('orders')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .listen(
      (snap) {
        debugPrint('[CustomerOrderProvider] ✅ ${snap.docs.length} orders received');
        final docs = snap.docs
            .map((doc) =>
                AppOrder.fromFirestore(doc.id, doc.data() as Map<String, dynamic>))
            .toList();
        docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _orders = docs;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        _isLoading = false;
        debugPrint('[CustomerOrderProvider] ❌ stream error: $e');
        notifyListeners();
      },
    );
  }

  void cancelAllStreams() {
    _subscription?.cancel();
    _subscription = null;
    _currentCustomerId = null;
    _orders.clear();
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    cancelAllStreams();
    super.dispose();
  }
}
