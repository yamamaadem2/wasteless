import 'package:cloud_firestore/cloud_firestore.dart';

/// Reusable menu/inventory template saved by a business (not a live listing).
class BusinessCatalogItem {
  final String id;
  final String businessId;
  final String name;
  final String category;
  final String? description;
  final double? defaultPrice;
  final String? imageUrl;
  final DateTime? createdAt;

  const BusinessCatalogItem({
    required this.id,
    required this.businessId,
    required this.name,
    required this.category,
    this.description,
    this.defaultPrice,
    this.imageUrl,
    this.createdAt,
  });

  factory BusinessCatalogItem.fromFirestore(String docId, Map<String, dynamic> data) {
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    return BusinessCatalogItem(
      id: docId,
      businessId: data['businessId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      category: data['category'] as String? ?? 'Other',
      description: data['description'] as String?,
      defaultPrice: (data['defaultPrice'] as num?)?.toDouble(),
      imageUrl: data['imageUrl'] as String?,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    final map = <String, dynamic>{
      'businessId': businessId,
      'name': name,
      'category': category,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (description != null && description!.isNotEmpty) {
      map['description'] = description;
    }
    if (defaultPrice != null) {
      map['defaultPrice'] = defaultPrice;
    }
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      map['imageUrl'] = imageUrl;
    }
    return map;
  }
}
