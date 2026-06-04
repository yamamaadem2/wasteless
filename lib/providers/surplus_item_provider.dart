import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/image_upload_service.dart';
import 'package:flutter/foundation.dart';
import '../models/order.dart';
import '../models/surplus_item.dart';
import '../utils/firestore_date_string.dart';

/// Increments walk-in/app [soldQuantity] once per order when it qualifies as sold.
Future<void> recordAppSalesForOrder({
  required String orderId,
  required List<OrderItem> lines,
}) async {
  final firestore = FirebaseFirestore.instance;
  final orderRef = firestore.collection('orders').doc(orderId);

  try {
    await firestore.runTransaction((transaction) async {
      final orderSnap = await transaction.get(orderRef);
      if (!orderSnap.exists) return;

      final orderData = orderSnap.data()!;
      if (orderData['appSaleRecorded'] == true) return;

      for (final line in lines) {
        if (line.itemId.isEmpty || line.quantity <= 0) continue;

        final itemRef = firestore.collection('surplus_items').doc(line.itemId);
        final itemSnap = await transaction.get(itemRef);
        if (!itemSnap.exists) continue;

        final itemData = itemSnap.data()!;
        final currentSold = itemData['soldQuantity'] as int? ?? 0;
        transaction.update(itemRef, {
          'soldQuantity': currentSold + line.quantity,
          'dateString': firestoreDateStringNow(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      transaction.update(orderRef, {
        'appSaleRecorded': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  } catch (e) {
    debugPrint('[recordAppSalesForOrder] failed for $orderId: $e');
  }
}

class SurplusItemProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Donation and surplus queries use Firebase Auth uid; prefer it whenever signed in.
  static String _businessIdForWrites(String passed) {
    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isNotEmpty) return uid;
    return passed.trim();
  }

  List<SurplusItem> _items = [];
  bool _isLoading = false;
  String? _error;

  StreamSubscription<QuerySnapshot>? _businessSurplusStream;
  StreamSubscription<QuerySnapshot>? _customerSurplusStream;

  List<SurplusItem> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void _cancelBusinessSurplusStream() {
    _businessSurplusStream?.cancel();
    _businessSurplusStream = null;
  }

  void _cancelCustomerSurplusStream() {
    _customerSurplusStream?.cancel();
    _customerSurplusStream = null;
  }

  List<SurplusItem> _parseAvailableSaleItems(Iterable<QueryDocumentSnapshot> docs) {
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);

    return docs
        .map((doc) => SurplusItem.fromFirestore(
              doc.id,
              doc.data() as Map<String, dynamic>,
            ))
        .where(
          (item) =>
              item.quantityAvailable > 0 &&
              (item.reservedForApp ?? true) &&
              !item.expiryDate.isBefore(todayMidnight),
        )
        .toList();
  }

  /// Real-time feed of all surplus rows for a business (listings + donation sources).
  void streamBusinessSurplusItems(String businessId) {
    _cancelCustomerSurplusStream();
    _cancelBusinessSurplusStream();
    if (businessId.isEmpty) {
      _isLoading = false;
      _error = null;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    _businessSurplusStream = _firestore
        .collection('surplus_items')
        .where('businessId', isEqualTo: businessId)
        .snapshots()
        .listen(
      (snap) {
        _items = snap.docs.map((doc) {
          return SurplusItem.fromFirestore(doc.id, doc.data());
        }).toList();
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Stream error: $e';
        _isLoading = false;
        debugPrint('[SurplusItemProvider] streamBusinessSurplusItems error: $e');
        notifyListeners();
      },
    );
  }

  /// Real-time feed of all customer-visible sale listings.
  void streamAvailableSurplusItems() {
    _cancelBusinessSurplusStream();
    _cancelCustomerSurplusStream();

    _isLoading = true;
    _error = null;
    notifyListeners();

    _customerSurplusStream = _firestore
        .collection('surplus_items')
        .where('status', isEqualTo: 'available')
        .where('listingType', isEqualTo: 'sale')
        .snapshots()
        .listen(
      (snap) {
        _items = _parseAvailableSaleItems(snap.docs);
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _error = 'Failed to fetch available surplus items: $e';
        _isLoading = false;
        debugPrint('[SurplusItemProvider] streamAvailableSurplusItems error: $e');
        notifyListeners();
      },
    );
  }

  /// One-shot fetch (cancels [streamBusinessSurplusItems] first).
  Future<void> fetchBusinessSurplusItems(String businessId) async {
    _cancelCustomerSurplusStream();
    _cancelBusinessSurplusStream();
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final querySnapshot = await _firestore
          .collection('surplus_items')
          .where('businessId', isEqualTo: businessId)
          .get();

      _items = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return SurplusItem.fromFirestore(doc.id, data);
      }).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to fetch surplus items: $e';
      _isLoading = false;
      debugPrint('Error fetching business surplus items: $e');
      notifyListeners();
    }
  }

  /// Fetch available surplus items for customers (status == 'available', listingType == 'sale', quantityAvailable > 0)
  Future<void> fetchAvailableSurplusItems() async {
    if (_customerSurplusStream != null) return;
    streamAvailableSurplusItems();
  }

  /// Get active listings for a business
  List<SurplusItem> getActiveListings(String businessId) {
    return _items.where((item) => 
      item.businessId == businessId && 
      item.status == 'available' &&
      item.quantityAvailable > 0
    ).toList();
  }

  /// Get items by business ID (for backward compatibility)
  List<SurplusItem> getItemsByBusiness(String businessId) {
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    return _items.where((item) =>
      item.businessId == businessId &&
      item.status == 'available' &&
      item.listingType == 'sale' &&
      item.quantityAvailable > 0 &&
      (item.reservedForApp ?? true) &&
      !item.expiryDate.isBefore(todayMidnight)
    ).toList();
  }

  /// Reserve item for customer (decrements quantityAvailable in Firestore)
  Future<bool> reserveItemForCustomer(String itemId, int quantity) async {
    try {
      final docRef = _firestore.collection('surplus_items').doc(itemId);
      
      // Use transaction to ensure atomic update
      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(docRef);
        if (!doc.exists) {
          throw Exception('Item not found');
        }
        
        final data = doc.data()!;
        final currentQuantity = data['quantityAvailable'] as int? ?? 0;
        
        if (currentQuantity < quantity) {
          throw Exception('Insufficient quantity available');
        }
        
        transaction.update(docRef, {
          'quantityAvailable': currentQuantity - quantity,
          'dateString': firestoreDateStringNow(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // Update local state
      final index = _items.indexWhere((item) => item.id == itemId);
      if (index >= 0) {
        final item = _items[index];
        _items[index] = SurplusItem(
          id: item.id,
          businessId: item.businessId,
          businessName: item.businessName,
          businessType: item.businessType,
          businessArea: item.businessArea,
          name: item.name,
          producedQuantity: item.producedQuantity,
          soldQuantity: item.soldQuantity,
          originalPrice: item.originalPrice,
          discountPercentage: item.discountPercentage,
          expiryDate: item.expiryDate,
          status: item.status,
          listingType: item.listingType,
          quantityAvailable: item.quantityAvailable - quantity,
          autoDonatePending: item.autoDonatePending,
          closingTime: item.closingTime,
          reservedForApp: item.reservedForApp,
          createdAt: item.createdAt,
          imageUrl: item.imageUrl,
        );
        notifyListeners();
      }

      return true;
    } catch (e) {
      _error = 'Failed to reserve item: $e';
      debugPrint('Error reserving item: $e');
      notifyListeners();
      return false;
    }
  }

  /// Donate surplus item directly
  Future<bool> donateSurplusItem({
    required String itemId,
    required int quantity,
    required String businessId,
    required String businessName,
    required String businessArea,
    required String itemName,
    required DateTime expiryDate,
    DateTime? closingTime,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final dateString = firestoreDateStringNow();
      
      final surplusRef = _firestore.collection('surplus_items').doc(itemId);
      final surplusSnap = await surplusRef.get();
      final surplusData = surplusSnap.data();

      // Update surplus_items doc: status = 'donated', autoDonatePending = false
      await surplusRef.update({
        'status': 'donated',
        'autoDonatePending': false,
        'dateString': dateString,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Create new donation doc
      final bid = _businessIdForWrites(businessId);
      final donationData = <String, dynamic>{
        'surplusItemId': itemId,
        'businessId': bid,
        'businessName': businessName,
        'businessArea': businessArea,
        'itemName': itemName,
        'quantity': quantity,
        'donationType': 'manual', // 'manual' or 'automatic'
        'status': 'available',
        'pickupDeadline': Timestamp.fromDate(closingTime ?? expiryDate),
        'dateString': dateString,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      final imageUrl = surplusData?['imageUrl'] as String?;
      if (imageUrl != null && imageUrl.trim().isNotEmpty) {
        donationData['imageUrl'] = imageUrl.trim();
      }
      final catalogItemId = surplusData?['catalogItemId'] as String?;
      if (catalogItemId != null && catalogItemId.trim().isNotEmpty) {
        donationData['catalogItemId'] = catalogItemId.trim();
      }

      await _firestore.collection('donations').add(donationData);

      // TODO: Send push notification to nearby charities

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to donate item: $e';
      _isLoading = false;
      debugPrint('Error donating surplus item: $e');
      notifyListeners();
      return false;
    }
  }

  /// Process auto-donations (called daily at midnight or on app resume)
  /// Only processes items for the current business user
  Future<void> processAutoDonations({String? businessId}) async {
    try {
      debugPrint('[AutoDonation] Starting auto-donation processing...');
      
      // If no businessId provided, skip processing
      if (businessId == null || businessId.isEmpty) {
        debugPrint('[AutoDonation] No businessId provided, skipping');
        return;
      }
      
      debugPrint('[AutoDonation] Processing for businessId: $businessId');
      
      // Query Firestore: surplus_items where businessId == current business AND status == 'available' AND autoDonatePending == true
      final querySnapshot = await _firestore
          .collection('surplus_items')
          .where('businessId', isEqualTo: businessId)
          .where('status', isEqualTo: 'available')
          .where('autoDonatePending', isEqualTo: true)
          .get();

      debugPrint('[AutoDonation] Found ${querySnapshot.size} items with autoDonatePending=true');

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      debugPrint('[AutoDonation] Current time: $now');

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final itemName = data['name'] as String? ?? 'Unknown';
        final closingTimeStr = data['closingTime'] as String?;
        final expiryDate = (data['expiryDate'] as Timestamp?)?.toDate();
        
        debugPrint('[AutoDonation] Checking item: $itemName (${doc.id})');
        debugPrint('[AutoDonation]   - closingTime: $closingTimeStr');
        debugPrint('[AutoDonation]   - expiryDate: $expiryDate');
        
        if (closingTimeStr == null || expiryDate == null) {
          debugPrint('[AutoDonation]   ❌ Skipping: missing closingTime or expiryDate');
          continue;
        }

        // Parse closingTime string to TimeOfDay
        final closingTimeParts = closingTimeStr.split(' ');
        if (closingTimeParts.length < 2) {
          debugPrint('[AutoDonation]   ❌ Skipping: invalid closingTime format');
          continue;
        }
        
        final timePart = closingTimeParts[0].split(':');
        if (timePart.length < 2) {
          debugPrint('[AutoDonation]   ❌ Skipping: invalid time part');
          continue;
        }
        
        final hour = int.tryParse(timePart[0]);
        final minute = int.tryParse(timePart[1]);
        if (hour == null || minute == null) {
          debugPrint('[AutoDonation]   ❌ Skipping: invalid hour or minute');
          continue;
        }
        
        // Adjust hour for PM if needed
        int adjustedHour = hour;
        if (closingTimeParts[1].toUpperCase() == 'PM' && hour != 12) {
          adjustedHour = hour + 12;
        } else if (closingTimeParts[1].toUpperCase() == 'AM' && hour == 12) {
          adjustedHour = 0;
        }
        
        // Construct closingDateTime = today's date + closingTime
        final closingDateTime = DateTime(today.year, today.month, today.day, adjustedHour, minute);
        
        debugPrint('[AutoDonation]   - Parsed closing time: $closingDateTime');
        debugPrint('[AutoDonation]   - Now > Closing? ${now.isAfter(closingDateTime)}');
        debugPrint('[AutoDonation]   - Expiry <= Today? ${expiryDate.isBefore(today) || expiryDate.isAtSameMomentAs(today)}');
        
        // If DateTime.now() is after closingDateTime OR expiryDate <= today
        if (now.isAfter(closingDateTime) || expiryDate.isBefore(today) || expiryDate.isAtSameMomentAs(today)) {
          final itemId = doc.id;
          final businessId = data['businessId'] as String? ?? '';
          final businessName = data['businessName'] as String? ?? '';
          final businessArea = data['businessArea'] as String? ?? '';
          final itemName = data['name'] as String? ?? '';
          final quantityAvailable = data['quantityAvailable'] as int? ?? 0;
          
          if (quantityAvailable <= 0) {
            debugPrint('[AutoDonation]   ❌ Skipping: no quantity available');
            continue;
          }

          debugPrint('[AutoDonation]   ✅ AUTO-DONATING: $itemName (qty: $quantityAvailable)');

          final dateString = firestoreDateStringNow();
          
          // Update surplus_items doc: status = 'donated', autoDonatePending = false
          await _firestore.collection('surplus_items').doc(itemId).update({
            'status': 'donated',
            'autoDonatePending': false,
            'dateString': dateString,
            'updatedAt': FieldValue.serverTimestamp(),
          });

          // Create new donation doc with donationType = 'automatic'
          final bid = _businessIdForWrites(businessId);
          final autoDonationData = <String, dynamic>{
            'surplusItemId': itemId,
            'businessId': bid,
            'businessName': businessName,
            'businessArea': businessArea,
            'itemName': itemName,
            'quantity': quantityAvailable,
            'donationType': 'automatic',
            'status': 'available',
            'pickupDeadline': Timestamp.fromDate(closingDateTime),
            'dateString': dateString,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          final imageUrl = data['imageUrl'] as String?;
          if (imageUrl != null && imageUrl.trim().isNotEmpty) {
            autoDonationData['imageUrl'] = imageUrl.trim();
          }
          final catalogItemId = data['catalogItemId'] as String?;
          if (catalogItemId != null && catalogItemId.trim().isNotEmpty) {
            autoDonationData['catalogItemId'] = catalogItemId.trim();
          }
          await _firestore.collection('donations').add(autoDonationData);

          // TODO: Send push notification to nearby charities
          
          debugPrint('[AutoDonation]   ✅ Successfully auto-donated: $itemName');
        } else {
          debugPrint('[AutoDonation]   ⏰ Not yet time to donate');
        }
      }
      
      debugPrint('[AutoDonation] Auto-donation processing completed');
    } catch (e) {
      debugPrint('[AutoDonation] ❌ Error processing auto-donations: $e');
    }
  }

  /// Add surplus item to Firestore
  /// Returns the document ID if successful, null otherwise
  Future<String?> addSurplusItem({
    required String businessId, // TODO: Replace with authenticated user UID
    required String businessName,
    required String businessType,
    required String businessArea,
    required String name,
    required int producedQuantity,
    required int soldQuantity,
    required double originalPrice,
    required int discountPercentage,
    required DateTime expiryDate,
    required String listingType, // 'sale' or 'donation'
    String? closingTime, // Format: "HH:mm AM/PM" (pickup window end)
    String? pickupWindowStart,
    String? category,
    String? unit,
    String? description,
    bool autoDonatePending = false,
    bool reservedForApp = true,
    Uint8List? photoBytes,
    String? photoMimeType,
    String? imageUrl,
    String? catalogItemId,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final surplusQuantity = producedQuantity - soldQuantity;
      if (surplusQuantity <= 0) {
        throw Exception('Surplus quantity must be greater than 0');
      }

      final dateString = firestoreDateStringNow();
      
      final data = <String, dynamic>{
        'businessId': businessId,
        'businessName': businessName,
        'businessType': businessType,
        'businessArea': businessArea,
        'name': name,
        'producedQuantity': producedQuantity,
        'soldQuantity': soldQuantity,
        'originalPrice': originalPrice,
        'discountPercentage': discountPercentage,
        'expiryDate': Timestamp.fromDate(expiryDate),
        'listingType': listingType,
        'status': 'available',
        'quantityAvailable': surplusQuantity,
        'autoDonatePending': autoDonatePending,
        'reservedForApp': reservedForApp,
        'closingTime': closingTime,
        'dateString': dateString,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (pickupWindowStart != null && pickupWindowStart.isNotEmpty) {
        data['pickupWindowStart'] = pickupWindowStart;
      }
      if (category != null && category.isNotEmpty) {
        data['category'] = category;
      }
      if (unit != null && unit.isNotEmpty) {
        data['unit'] = unit;
      }
      if (description != null && description.isNotEmpty) {
        data['description'] = description;
      }
      if (catalogItemId != null && catalogItemId.isNotEmpty) {
        data['catalogItemId'] = catalogItemId;
      }

      final docRef = await _firestore.collection('surplus_items').add(data);

      if (photoBytes != null && photoBytes.isNotEmpty) {
        try {
          final mime = photoMimeType ?? 'image/jpeg';
          final url = await ImageUploadService.uploadSurplusItemPhoto(
            businessId: businessId,
            itemId: docRef.id,
            bytes: photoBytes,
            mimeType: mime,
          );
          await docRef.update({
            'imageUrl': url,
            'dateString': firestoreDateStringNow(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('[SurplusItemProvider] Listing photo upload failed: $e');
        }
      } else if (imageUrl != null && imageUrl.isNotEmpty) {
        await docRef.update({
          'imageUrl': imageUrl,
          'dateString': firestoreDateStringNow(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      _isLoading = false;
      notifyListeners();
      return docRef.id;
    } catch (e) {
      _error = 'Failed to add surplus item: $e';
      _isLoading = false;
      debugPrint('Error adding surplus item: $e');
      notifyListeners();
      return null;
    }
  }

  @override
  void dispose() {
    _cancelBusinessSurplusStream();
    super.dispose();
  }

  /// Cancel all active streams - called when logging out or switching users
  void cancelAllStreams() {
    _cancelBusinessSurplusStream();
    _cancelCustomerSurplusStream();
    _items.clear();
    notifyListeners();
  }
}
