import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/business_catalog_item.dart';
import '../providers/business_provider.dart';
import '../services/image_upload_service.dart';
import '../services/ml_predictions_service.dart';
import '../widgets/image_upload_field.dart';

/// CRUD and live stream for a business's saved menu/catalog items.
class BusinessCatalogProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<BusinessCatalogItem> _items = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _streamSub;
  String? _streamedBusinessId;

  List<BusinessCatalogItem> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get error => _error;

  void streamCatalogItems(String businessId) {
    if (businessId.isEmpty) return;
    if (_streamedBusinessId == businessId && _streamSub != null) return;

    cancelStream();
    _streamedBusinessId = businessId;

    final queryIds = BusinessProvider.catalogBusinessIdQueryKeys(businessId);
    final query = queryIds.length == 1
        ? _firestore
            .collection('business_catalog_items')
            .where('businessId', isEqualTo: queryIds.first)
        : _firestore
            .collection('business_catalog_items')
            .where('businessId', whereIn: queryIds);

    _streamSub = query.snapshots().listen(
      (snapshot) {
        _items = snapshot.docs
            .map((d) => BusinessCatalogItem.fromFirestore(d.id, d.data()))
            .toList()
          ..sort((a, b) {
            final ac = a.createdAt;
            final bc = b.createdAt;
            if (ac == null && bc == null) return a.name.compareTo(b.name);
            if (ac == null) return 1;
            if (bc == null) return -1;
            return ac.compareTo(bc);
          });
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[BusinessCatalogProvider] stream error: $e');
        _error = 'Failed to load menu items';
        notifyListeners();
      },
    );
  }

  void cancelStream() {
    _streamSub?.cancel();
    _streamSub = null;
    _streamedBusinessId = null;
    _items = [];
    notifyListeners();
  }

  /// Add one catalog item; returns document id or null.
  Future<String?> addCatalogItem({
    required String businessId,
    required String name,
    String? description,
    required double defaultPrice,
    String category = 'Other',
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final docRef = await _firestore.collection('business_catalog_items').add({
        'businessId': businessId,
        'name': name.trim(),
        'category': category,
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        'defaultPrice': defaultPrice,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (photoBytes != null && photoBytes.isNotEmpty) {
        try {
          final url = await ImageUploadService.uploadCatalogItemPhoto(
            businessId: businessId,
            itemId: docRef.id,
            bytes: photoBytes,
            mimeType: photoMimeType ?? 'image/jpeg',
          );
          await docRef.update({
            'imageUrl': url,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('[BusinessCatalogProvider] photo upload failed: $e');
        }
      }

      _isLoading = false;
      notifyListeners();
      return docRef.id;
    } catch (e) {
      _error = 'Failed to save menu item';
      _isLoading = false;
      debugPrint('[BusinessCatalogProvider] add error: $e');
      notifyListeners();
      return null;
    }
  }

  Future<bool> saveRegistrationItems({
    required String businessId,
    required List<CatalogItemDraft> drafts,
  }) async {
    if (drafts.isEmpty) return true;

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      for (final draft in drafts) {
        final name = draft.name.trim();
        if (name.isEmpty) continue;

        final price = double.tryParse(draft.priceText.trim());
        if (price == null || price <= 0) continue;

        await addCatalogItem(
          businessId: businessId,
          name: name,
          description: draft.description.trim().isEmpty ? null : draft.description.trim(),
          defaultPrice: price,
          photoBytes: draft.photo?.bytes,
          photoMimeType: draft.photo?.mimeType,
        );
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to save menu items';
      _isLoading = false;
      debugPrint('[BusinessCatalogProvider] batch save error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCatalogItem({
    required String itemId,
    required String businessId,
    required String name,
    String? description,
    required double defaultPrice,
    Uint8List? photoBytes,
    String? photoMimeType,
    bool clearImage = false,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final updates = <String, dynamic>{
        'name': name.trim(),
        'defaultPrice': defaultPrice,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (description != null && description.trim().isNotEmpty) {
        updates['description'] = description.trim();
      } else {
        updates['description'] = FieldValue.delete();
      }

      if (clearImage) {
        updates['imageUrl'] = FieldValue.delete();
      }

      final docRef = _firestore.collection('business_catalog_items').doc(itemId);

      if (photoBytes != null && photoBytes.isNotEmpty) {
        final url = await ImageUploadService.uploadCatalogItemPhoto(
          businessId: businessId,
          itemId: itemId,
          bytes: photoBytes,
          mimeType: photoMimeType ?? 'image/jpeg',
        );
        updates['imageUrl'] = url;
      }

      await docRef.update(updates);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update menu item';
      _isLoading = false;
      debugPrint('[BusinessCatalogProvider] update error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCatalogItem({
    required String itemId,
    required String authBusinessId,
  }) async {
    if (authBusinessId.isEmpty) {
      _error = 'Not signed in';
      notifyListeners();
      return false;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final docRef = _firestore.collection('business_catalog_items').doc(itemId);
      final snap = await docRef.get();
      if (!snap.exists) {
        _error = 'Menu item not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final rowBusinessId = snap.data()?['businessId']?.toString() ?? '';
      if (!BusinessProvider.catalogRowOwnedByAuthUser(authBusinessId, rowBusinessId)) {
        _error = 'You can only remove your own menu items';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (rowBusinessId != authBusinessId) {
        try {
          await docRef.update({'businessId': authBusinessId});
        } catch (e) {
          debugPrint('[BusinessCatalogProvider] businessId normalize failed: $e');
        }
      }

      await docRef.delete();

      await MlPredictionsService().removePredictionForCatalogItem(
        authBusinessId: authBusinessId,
        catalogItemId: itemId,
      );

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseException catch (e) {
      _error = e.code == 'permission-denied'
          ? 'Permission denied — try again after updating the app'
          : 'Failed to remove menu item';
      _isLoading = false;
      debugPrint('[BusinessCatalogProvider] delete error: ${e.code} ${e.message}');
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Failed to remove menu item';
      _isLoading = false;
      debugPrint('[BusinessCatalogProvider] delete error: $e');
      notifyListeners();
      return false;
    }
  }
}

/// In-memory draft used during registration or custom item entry.
class CatalogItemDraft {
  final String name;
  final String description;
  final String priceText;
  final PickedImageData? photo;

  CatalogItemDraft({
    required this.name,
    this.description = '',
    required this.priceText,
    this.photo,
  });
}
