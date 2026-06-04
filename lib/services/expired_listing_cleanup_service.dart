import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../utils/firestore_date_string.dart';
import '../utils/surplus_expiry.dart';
import 'app_notification_service.dart';

/// When surplus items pass their expiry date, marks them expired and cancels
/// related open orders and charity pickup flows.
class ExpiredListingCleanupService {
  ExpiredListingCleanupService._();

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final Map<String, Future<void>> _inFlightByBusiness = {};

  static const _activeOrderStatuses = {
    'pending',
    'accepted',
    'ready_for_pickup',
  };

  static const _cancellableDonationStatuses = {
    'available',
    'pending',
    'pending_pickup',
    'pickup_requested',
    'pickup_pending',
    'awaiting_business',
    'awaiting_acceptance',
    'accepted',
    'reserved_for_charity',
    'ready_for_pickup',
  };

  /// Runs at most one cleanup per [businessId] at a time (debounced per call site).
  static Future<void> processBusinessExpirations(String businessId) {
    final id = businessId.trim();
    if (id.isEmpty) return Future.value();
    return _inFlightByBusiness.putIfAbsent(
      id,
      () => _runForBusiness(id).whenComplete(() => _inFlightByBusiness.remove(id)),
    );
  }

  static Future<void> _runForBusiness(String businessId) async {
    try {
      final now = DateTime.now();
      final surplusSnap = await _firestore
          .collection('surplus_items')
          .where('businessId', isEqualTo: businessId)
          .get();

      final newlyExpiredIds = <String>{};
      for (final doc in surplusSnap.docs) {
        final data = doc.data();
        final status = (data['status'] as String? ?? '').toLowerCase();
        if (status == 'expired' || status == 'sold' || status == 'donated') {
          continue;
        }
        final expiryTs = data['expiryDate'] as Timestamp?;
        if (expiryTs == null) continue;
        if (!isSurplusItemExpired(expiryTs.toDate(), now)) continue;
        newlyExpiredIds.add(doc.id);
        await _markSurplusExpired(doc.reference, data);
      }

      if (newlyExpiredIds.isEmpty) return;

      await _cancelOrdersForExpiredItems(businessId, newlyExpiredIds);
      await _cancelDonationsForExpiredItems(businessId, newlyExpiredIds);
    } catch (e, st) {
      debugPrint('[ExpiredListingCleanup] $businessId failed: $e\n$st');
    }
  }

  static Future<void> _markSurplusExpired(
    DocumentReference ref,
    Map<String, dynamic> data,
  ) async {
    await ref.update({
      'status': 'expired',
      'quantityAvailable': 0,
      'autoDonatePending': false,
      'dateString': firestoreDateStringNow(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    debugPrint('[ExpiredListingCleanup] surplus ${ref.id} → expired (${data['name']})');
  }

  static Future<void> _cancelOrdersForExpiredItems(
    String businessId,
    Set<String> expiredItemIds,
  ) async {
    final ordersSnap = await _firestore
        .collection('orders')
        .where('businessId', isEqualTo: businessId)
        .get();

    for (final doc in ordersSnap.docs) {
      final data = doc.data();
      final status = (data['status'] as String? ?? '').toLowerCase().replaceAll(' ', '_');
      if (!_activeOrderStatuses.contains(status)) continue;

      final items = data['items'] as List<dynamic>? ?? [];
      final touchesExpired = items.any((raw) {
        final m = raw as Map<String, dynamic>;
        final itemId = m['itemId'] as String? ?? '';
        return expiredItemIds.contains(itemId);
      });
      if (!touchesExpired) continue;

      await doc.reference.update({
        'status': 'cancelled',
        'cancellationReason': 'item_expired',
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final customerId = data['customerId'] as String? ?? '';
      final summary = items
          .map((e) => (e as Map<String, dynamic>)['name'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .take(2)
          .join(', ');
      await AppNotificationService.notifyOrderCancelledExpired(
        customerId: customerId,
        orderId: doc.id,
        itemSummary: summary,
      );
      debugPrint('[ExpiredListingCleanup] order ${doc.id} → cancelled (expired item)');
    }
  }

  static Future<void> _cancelDonationsForExpiredItems(
    String businessId,
    Set<String> expiredItemIds,
  ) async {
    final donationsSnap = await _firestore
        .collection('donations')
        .where('businessId', isEqualTo: businessId)
        .get();

    final businessRef = _firestore.collection('businesses').doc(businessId);
    final donationsRefSnap = await _firestore
        .collection('donations')
        .where('businessId', isEqualTo: businessRef)
        .get();

    final byId = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    for (final doc in donationsSnap.docs) {
      byId[doc.id] = doc;
    }
    for (final doc in donationsRefSnap.docs) {
      byId[doc.id] = doc;
    }

    for (final doc in byId.values) {
      final data = doc.data();
      final surplusId = data['surplusItemId'] as String? ?? '';
      if (!expiredItemIds.contains(surplusId)) continue;

      final status = (data['status'] as String? ?? '')
          .toLowerCase()
          .replaceAll(RegExp(r'[\s-]+'), '_');
      if (!_cancellableDonationStatuses.contains(status)) continue;

      final batch = _firestore.batch();
      batch.update(doc.reference, {
        'status': 'cancelled',
        'cancellationReason': 'item_expired',
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final reqRef =
          _firestore.collection('donation_requests').doc(doc.id);
      final reqSnap = await reqRef.get();
      if (reqSnap.exists) {
        batch.update(reqRef, {
          'status': 'cancelled',
          'cancellationReason': 'item_expired',
          'dateString': firestoreDateStringNow(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      final charityIdRaw = data['charityId'];
      final charityId = charityIdRaw is DocumentReference
          ? charityIdRaw.id
          : (charityIdRaw as String? ?? '');
      if (charityId.isNotEmpty) {
        await AppNotificationService.notifyDonationCancelledExpired(
          charityId: charityId,
          donationId: doc.id,
          itemName: data['itemName'] as String? ?? 'donation',
        );
      }
      debugPrint('[ExpiredListingCleanup] donation ${doc.id} → cancelled (expired surplus)');
    }
  }
}
