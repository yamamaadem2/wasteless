import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order.dart';
import '../utils/firestore_date_string.dart';
import 'surplus_item_provider.dart';

class BusinessOrderProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<AppOrder> _orders = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription<QuerySnapshot>? _subscription;
  String? _currentBusinessId;

  List<AppOrder> get orders => _orders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Orders created today (any status).
  List<AppOrder> get todayOrders {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _orders
        .where((o) => o.createdAt.isAfter(todayStart))
        .toList();
  }

  /// Active orders: pending, accepted, ready (need business attention or final confirmation).
  List<AppOrder> get activeOrders => _orders
      .where((o) =>
          (o.isPending || o.isAccepted || o.isReady) && !o.isCancelled)
      .toList();

  /// Orders waiting for accept/reject.
  List<AppOrder> get pendingOrders =>
      _orders.where((o) => o.isPending).toList();

  /// Start listening to all orders that belong to this business.
  /// Queries the top-level `businessId` field written by [OrderProvider.placeOrder].
  void streamBusinessOrders(String businessId) {
    if (businessId.isEmpty) {
      debugPrint('[BusinessOrderProvider] streamBusinessOrders called with empty businessId — aborting');
      return;
    }

    if (_currentBusinessId == businessId && _subscription != null) {
      return;
    }

    _currentBusinessId = businessId;
    _subscription?.cancel();
    _subscription = null;

    _isLoading = true;
    _error = null;
    notifyListeners();

    debugPrint('[BusinessOrderProvider] ▶ Starting stream for businessId="$businessId"');

    _subscription = _firestore
        .collection('orders')
        .where('businessId', isEqualTo: businessId)
        .snapshots()
        .listen(
      (snap) {
        debugPrint('[BusinessOrderProvider] ✅ snapshot: ${snap.docs.length} docs for businessId="$businessId"');
        for (final doc in snap.docs) {
          final data = doc.data() as Map<String, dynamic>;
          debugPrint('  • ${doc.id}  businessId=${data['businessId']}  status=${data['status']}  createdAt=${data['createdAt']}');
        }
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
        debugPrint('[BusinessOrderProvider] ❌ stream error: $e');
        notifyListeners();
      },
    );
  }

  /// Accept a pending order.
  Future<bool> acceptOrder(String orderId) =>
      _updateStatus(orderId, 'accepted');

  /// Reject a pending order.
  Future<bool> rejectOrder(String orderId) =>
      _updateStatus(orderId, 'rejected');

  /// Mark an accepted order as ready (for pickup or delivery driver).
  Future<bool> markReady(String orderId) =>
      _updateStatus(orderId, 'ready_for_pickup');

  /// Marks the order completed. Pickup: from `ready_for_pickup`. Delivery: from
  /// `accepted` or `ready_for_pickup` in one step from the business app.
  Future<bool> markCompleted(String orderId) =>
      _updateStatus(orderId, 'completed');

  Future<bool> _updateStatus(String orderId, String status) async {
    final index = _orders.indexWhere((o) => o.id == orderId);
    AppOrder? previous;
    final recordSale = index >= 0 &&
        _orders[index].shouldRecordAppSaleForTransition(status);

    if (index >= 0) {
      previous = _orders[index];
      _orders[index] = previous.copyWith(
        status: status,
        updatedAt: DateTime.now(),
        appSaleRecorded: recordSale || previous.appSaleRecorded,
      );
      notifyListeners();
    }

    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': status,
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      debugPrint('[BusinessOrderProvider] Order $orderId → $status');

      if (recordSale && previous != null) {
        await recordAppSalesForOrder(
          orderId: orderId,
          lines: previous.items,
        );
      }

      return true;
    } catch (e) {
      if (index >= 0 && previous != null) {
        _orders[index] = previous;
        notifyListeners();
      }
      _error = 'Could not update order: $e';
      debugPrint('[BusinessOrderProvider] update error: $e');
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  /// Cancel all active streams - called when logging out or switching users
  void cancelAllStreams() {
    _subscription?.cancel();
    _subscription = null;
    _orders.clear();
    notifyListeners();
  }
}
