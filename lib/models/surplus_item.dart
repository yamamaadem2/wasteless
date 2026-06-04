import 'package:cloud_firestore/cloud_firestore.dart';

enum SurplusItemStatus { available, donated, sold }
enum ListingType { sale, donation }

class SurplusItem {
  final String id;
  final String businessId;
  final String businessName;
  final String businessType;
  final String businessArea;
  final String name;
  final int producedQuantity;
  final int soldQuantity;
  final double originalPrice;
  final int discountPercentage;
  final DateTime expiryDate;
  final String status; // 'available', 'donated', 'sold'
  final String listingType; // 'sale' or 'donation'
  final int quantityAvailable;
  final bool autoDonatePending;
  final String? closingTime; // Format: "HH:mm AM/PM"
  final bool? reservedForApp;
  final DateTime? createdAt;
  final String? imageUrl;

  SurplusItem({
    required this.id,
    required this.businessId,
    required this.businessName,
    required this.businessType,
    required this.businessArea,
    required this.name,
    required this.producedQuantity,
    required this.soldQuantity,
    required this.originalPrice,
    required this.discountPercentage,
    required this.expiryDate,
    required this.status,
    required this.listingType,
    required this.quantityAvailable,
    this.autoDonatePending = false,
    this.closingTime,
    this.reservedForApp = true,
    this.createdAt,
    this.imageUrl,
  });

  /// Create SurplusItem from Firestore document
  factory SurplusItem.fromFirestore(String docId, Map<String, dynamic> data) {
    final expiryDate = (data['expiryDate'] as Timestamp?)?.toDate() ?? DateTime.now();
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    return SurplusItem(
      id: docId,
      businessId: data['businessId'] as String? ?? '',
      businessName: data['businessName'] as String? ?? '',
      businessType: data['businessType'] as String? ?? '',
      businessArea: data['businessArea'] as String? ?? '',
      name: data['name'] as String? ?? '',
      producedQuantity: data['producedQuantity'] as int? ?? 0,
      soldQuantity: data['soldQuantity'] as int? ?? 0,
      originalPrice: (data['originalPrice'] as num?)?.toDouble() ?? 0.0,
      discountPercentage: data['discountPercentage'] as int? ?? 0,
      expiryDate: expiryDate,
      status: data['status'] as String? ?? 'available',
      listingType: data['listingType'] as String? ?? 'sale',
      quantityAvailable: data['quantityAvailable'] as int? ?? 0,
      autoDonatePending: data['autoDonatePending'] as bool? ?? false,
      closingTime: data['closingTime'] as String?,
      reservedForApp: data['reservedForApp'] as bool? ?? true,
      createdAt: createdAt,
      imageUrl: data['imageUrl'] as String?,
    );
  }

  int get surplusQuantity => producedQuantity - soldQuantity;
  
  double get discountedPrice => originalPrice * (1 - discountPercentage / 100);
  
  double get potentialRevenue => discountedPrice * quantityAvailable;
  
  int get daysUntilExpiry {
    final now = DateTime.now();
    final difference = expiryDate.difference(now);
    return difference.inDays;
  }
  
  String get expiryText {
    final days = daysUntilExpiry;
    if (days < 0) return 'Expired';
    if (days == 0) return 'Expires today';
    return 'Expires in $days ${days == 1 ? 'day' : 'days'}';
  }

  String get formattedExpiryDate {
    return '${expiryDate.day.toString().padLeft(2, '0')}/${expiryDate.month.toString().padLeft(2, '0')}/${expiryDate.year}';
  }

  double get savings => originalPrice - discountedPrice;
}
