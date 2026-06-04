import 'package:cloud_firestore/cloud_firestore.dart';
import 'donation.dart';

/// One row in [donation_requests] — tracks which charity requested pickup for a listing.
/// Document id matches [donationId].
class DonationRequest {
  final String donationId;
  final String businessId;
  final String charityId;
  final String charityName;
  final String? charityPhone;
  final String? charityEmail;
  final String status;
  final String itemName;
  final int quantity;
  final String businessName;
  final String businessArea;
  final DateTime pickupDeadline;
  final DonationType donationType;
  final String? surplusItemId;
  final DateTime? pickupRequestedAt;
  final DateTime? acceptedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DonationRequest({
    required this.donationId,
    required this.businessId,
    required this.charityId,
    required this.charityName,
    this.charityPhone,
    this.charityEmail,
    required this.status,
    required this.itemName,
    required this.quantity,
    required this.businessName,
    required this.businessArea,
    required this.pickupDeadline,
    required this.donationType,
    this.surplusItemId,
    this.pickupRequestedAt,
    this.acceptedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status.trim().toLowerCase() == 'pending';

  /// Shown on the business hub until pickup is completed (or rejected).
  bool get showsInBusinessPickupHub {
    final s = status.trim().toLowerCase();
    return s == 'pending' ||
        s == 'accepted' ||
        s == 'ready_for_pickup';
  }

  factory DonationRequest.fromFirestore(String docId, Map<String, dynamic> data) {
    final typeStr =
        (data['donationType'] as String? ?? 'manual').trim().toLowerCase();
    final donationType = typeStr == 'automatic'
        ? DonationType.automatic
        : DonationType.manual;

    return DonationRequest(
      donationId: data['donationId'] as String? ?? docId,
      businessId: _readId(data['businessId']),
      charityId: _readId(data['charityId']),
      charityName: _readStr(data['charityName']),
      charityPhone: data['charityPhone'] != null ? _readStr(data['charityPhone']) : null,
      charityEmail: data['charityEmail'] != null ? _readStr(data['charityEmail']) : null,
      status: _readStr(data['status']),
      itemName: _readStr(data['itemName']),
      quantity: _readInt(data['quantity']),
      businessName: _readStr(data['businessName']),
      businessArea: _readStr(data['businessArea']),
      pickupDeadline:
          (data['pickupDeadline'] as Timestamp?)?.toDate() ?? DateTime.now(),
      donationType: donationType,
      surplusItemId: data['surplusItemId'] as String?,
      pickupRequestedAt: (data['pickupRequestedAt'] as Timestamp?)?.toDate(),
      acceptedAt: (data['acceptedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  static String _readStr(dynamic v) {
    if (v == null) return '';
    if (v is String) return v;
    return v.toString();
  }

  static int _readInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.round();
    return int.tryParse(v.toString()) ?? 0;
  }

  static String _readId(dynamic v) {
    if (v == null) return '';
    if (v is DocumentReference) return v.id;
    return _readStr(v).trim();
  }

  /// Map to [Donation] for existing business UI (cards, accept/reject by donation id).
  Donation toDonation() {
    final st = status.trim().toLowerCase();
    final DonationStatus ds = switch (st) {
      'pending' => DonationStatus.pending,
      'accepted' => DonationStatus.accepted,
      'rejected' => DonationStatus.rejected,
      'ready_for_pickup' => DonationStatus.readyForPickup,
      'completed' => DonationStatus.completed,
      _ => DonationStatus.pending,
    };

    return Donation(
      id: donationId,
      businessId: businessId,
      businessName: businessName,
      businessArea: businessArea,
      itemName: itemName,
      quantity: quantity,
      pickupDeadline: pickupDeadline,
      status: ds,
      createdAt: createdAt,
      completedAt: null,
      donationType: donationType,
      charityId: charityId,
      charityName: charityName,
      charityPhone: charityPhone,
      charityEmail: charityEmail,
      pickupRequestedAt: pickupRequestedAt,
      acceptedAt: acceptedAt,
    );
  }
}
