import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// In-app notifications stored in Firestore until push messaging is wired up.
class AppNotificationService {
  AppNotificationService._();

  static const _collection = 'app_notifications';

  static Future<void> notifyOrderCancelledExpired({
    required String customerId,
    required String orderId,
    required String itemSummary,
  }) async {
    if (customerId.isEmpty) return;
    await FirebaseFirestore.instance.collection(_collection).add({
      'userId': customerId,
      'type': 'order_cancelled_expired',
      'orderId': orderId,
      'title': 'Order cancelled',
      'body':
          'Your order${itemSummary.isEmpty ? '' : ' for $itemSummary'} was cancelled because the item has expired.',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> notifyDonationCancelledExpired({
    required String charityId,
    required String donationId,
    required String itemName,
  }) async {
    if (charityId.isEmpty) return;
    await FirebaseFirestore.instance.collection(_collection).add({
      'userId': charityId,
      'type': 'donation_cancelled_expired',
      'donationId': donationId,
      'title': 'Pickup cancelled',
      'body':
          'Your pickup request for "$itemName" was cancelled because the donated item has expired.',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Shows one snackbar per unread notification, then marks them read.
  static Future<void> showUnreadSnackBars(
    BuildContext context,
    String userId,
  ) async {
    if (userId.isEmpty || !context.mounted) return;

    final snap = await FirebaseFirestore.instance
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .limit(10)
        .get();

    if (!context.mounted || snap.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snap.docs) {
      final data = doc.data();
      final body = data['body'] as String? ?? 'Update from Wasteless';
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(body),
            duration: const Duration(seconds: 5),
          ),
        );
      }
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }
}
