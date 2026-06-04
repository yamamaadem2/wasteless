import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../providers/business_provider.dart';

/// Removes stored ML recommendations when a menu/catalog item is deleted.
class MlPredictionsService {
  MlPredictionsService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Deletes `ml_predictions/{businessId}/items/{catalogItemId}` for this account.
  Future<void> removePredictionForCatalogItem({
    required String authBusinessId,
    required String catalogItemId,
  }) async {
    if (authBusinessId.isEmpty || catalogItemId.isEmpty) return;

    for (final rootId in BusinessProvider.catalogBusinessIdQueryKeys(authBusinessId)) {
      try {
        await _firestore
            .collection('ml_predictions')
            .doc(rootId)
            .collection('items')
            .doc(catalogItemId)
            .delete();
      } catch (e) {
        debugPrint('[MlPredictionsService] delete $rootId/$catalogItemId: $e');
      }
    }
  }
}
