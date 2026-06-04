import 'package:cloud_firestore/cloud_firestore.dart';

enum DonationStatus {
  available,
  pending,
  accepted,
  rejected,
  readyForPickup,
  completed,
  cancelled,
}

enum DonationType { manual, automatic }

class Donation {
  final String id;
  final String businessId;
  final String businessName;
  final String businessArea;
  final String itemName;
  final int quantity;
  final DateTime pickupDeadline;
  DonationStatus status;
  final DateTime createdAt;
  DateTime? completedAt;
  final DonationType donationType; // 'manual' or 'automatic'
  final String? charityId;
  final String? charityName;
  /// Filled when the charity requests pickup (optional in older documents).
  final String? charityPhone;
  final String? charityEmail;
  /// When the charity moved this donation to [pending] (server time when available).
  final DateTime? pickupRequestedAt;
  final DateTime? acceptedAt;
  /// Linked [surplus_items] doc when created from business surplus flow.
  final String? surplusItemId;
  final String? catalogItemId;
  final String? imageUrl;

  Donation({
    required this.id,
    required this.businessId,
    required this.businessName,
    required this.businessArea,
    required this.itemName,
    required this.quantity,
    required this.pickupDeadline,
    this.status = DonationStatus.available,
    required this.createdAt,
    this.completedAt,
    this.donationType = DonationType.manual,
    this.charityId,
    this.charityName,
    this.charityPhone,
    this.charityEmail,
    this.pickupRequestedAt,
    this.acceptedAt,
    this.surplusItemId,
    this.catalogItemId,
    this.imageUrl,
  });

  /// Local/stream merge helper (e.g. optimistic Firestore writes).
  Donation copyWith({
    DonationStatus? status,
    DateTime? completedAt,
    String? charityId,
    String? charityName,
    String? charityPhone,
    String? charityEmail,
    DateTime? pickupRequestedAt,
    DateTime? acceptedAt,
  }) {
    return Donation(
      id: id,
      businessId: businessId,
      businessName: businessName,
      businessArea: businessArea,
      itemName: itemName,
      quantity: quantity,
      pickupDeadline: pickupDeadline,
      status: status ?? this.status,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
      donationType: donationType,
      charityId: charityId ?? this.charityId,
      charityName: charityName ?? this.charityName,
      charityPhone: charityPhone ?? this.charityPhone,
      charityEmail: charityEmail ?? this.charityEmail,
      pickupRequestedAt: pickupRequestedAt ?? this.pickupRequestedAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      surplusItemId: this.surplusItemId,
      catalogItemId: this.catalogItemId,
      imageUrl: this.imageUrl,
    );
  }

  static String? _optionalString(dynamic v) {
    if (v == null) return null;
    final s = v is String ? v : v.toString();
    final t = s.trim();
    return t.isEmpty ? null : t;
  }

  static String? _optionalId(dynamic v) {
    if (v == null) return null;
    final id = _readIdField(v);
    return id.isEmpty ? null : id;
  }

  static String _readStringField(dynamic v) {
    if (v == null) return '';
    if (v is String) return v;
    return v.toString();
  }

  static int _readIntField(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.round();
    return int.tryParse(v.toString()) ?? 0;
  }

  /// Firestore may store ids as strings or document references.
  static String _readIdField(dynamic v) {
    if (v == null) return '';
    if (v is DocumentReference) return v.id;
    return _readStringField(v).trim();
  }

  /// Create Donation from Firestore document
  factory Donation.fromFirestore(String docId, Map<String, dynamic> data) {
    final pickupDeadline = (data['pickupDeadline'] as Timestamp?)?.toDate() ?? DateTime.now();
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final completedAt = (data['completedAt'] as Timestamp?)?.toDate();
    final acceptedAt = (data['acceptedAt'] as Timestamp?)?.toDate();

    var statusStr = _readStringField(
      data['status'] ?? data['donationStatus'],
    ).trim().toLowerCase();
    statusStr = statusStr.replaceAll(RegExp(r'[\s-]+'), '_');

    DonationStatus status = switch (statusStr) {
      'pending' ||
      'pending_pickup' ||
      'pickup_requested' ||
      'pickup_pending' ||
      'awaiting_business' ||
      'awaiting_acceptance' =>
        DonationStatus.pending,
      'accepted' => DonationStatus.accepted,
      'reserved_for_charity' => DonationStatus.accepted,
      'rejected' => DonationStatus.rejected,
      'ready_for_pickup' => DonationStatus.readyForPickup,
      'completed' => DonationStatus.completed,
      'cancelled' || 'canceled' => DonationStatus.cancelled,
      _ => DonationStatus.available,
    };

    final charityIdRaw = data['charityId'] != null
        ? _readIdField(data['charityId'])
        : (data['charity_id'] != null ? _readIdField(data['charity_id']) : null);
    final charityIdForModel = (charityIdRaw != null && charityIdRaw.isNotEmpty)
        ? charityIdRaw
        : null;
    final hasCharity = charityIdForModel != null;

    // Charity is linked but status was not flipped to `pending` (partial write / legacy).
    if (completedAt == null && hasCharity && status == DonationStatus.available) {
      status = DonationStatus.pending;
    }

    final donationTypeStr =
        _readStringField(data['donationType']).trim().toLowerCase();
    final donationType = donationTypeStr == 'automatic'
        ? DonationType.automatic
        : DonationType.manual;

    return Donation(
      id: docId,
      businessId: _readIdField(data['businessId'] ?? data['business_id']),
      businessName: _readStringField(data['businessName']),
      businessArea: _readStringField(data['businessArea']),
      itemName: _readStringField(data['itemName']),
      quantity: _readIntField(data['quantity']),
      pickupDeadline: pickupDeadline,
      status: status,
      createdAt: createdAt,
      completedAt: completedAt,
      donationType: donationType,
      charityId: charityIdForModel,
      charityName: data['charityName'] != null
          ? _readStringField(data['charityName'])
          : null,
      charityPhone: data['charityPhone'] != null
          ? _readStringField(data['charityPhone'])
          : null,
      charityEmail: data['charityEmail'] != null
          ? _readStringField(data['charityEmail'])
          : null,
      pickupRequestedAt:
          (data['pickupRequestedAt'] as Timestamp?)?.toDate(),
      acceptedAt: acceptedAt,
      surplusItemId: _optionalId(data['surplusItemId']),
      catalogItemId: _optionalId(data['catalogItemId']),
      imageUrl: _optionalString(data['imageUrl']),
    );
  }

  /// Prefer stored [imageUrl], then linked surplus item, then catalog item.
  String? resolveImageUrl({
    Iterable<({String id, String? imageUrl})> surplusItems = const [],
    Iterable<({String id, String? imageUrl})> catalogItems = const [],
  }) {
    final direct = imageUrl?.trim();
    if (direct != null && direct.isNotEmpty) return direct;

    final sid = surplusItemId?.trim();
    if (sid != null && sid.isNotEmpty) {
      for (final s in surplusItems) {
        if (s.id == sid) {
          final u = s.imageUrl?.trim();
          if (u != null && u.isNotEmpty) return u;
        }
      }
    }

    final cid = catalogItemId?.trim();
    if (cid != null && cid.isNotEmpty) {
      for (final c in catalogItems) {
        if (c.id == cid) {
          final u = c.imageUrl?.trim();
          if (u != null && u.isNotEmpty) return u;
        }
      }
    }
    return null;
  }

  /// Charity has requested pickup; business should accept or reject.
  /// Keeps UI in sync when Firestore still shows `available` but [charityId] is set.
  bool get needsBusinessPickupResponse {
    if (status == DonationStatus.rejected ||
        status == DonationStatus.completed ||
        status == DonationStatus.cancelled) {
      return false;
    }
    if (status == DonationStatus.pending) return true;
    if (status == DonationStatus.available &&
        (charityId?.isNotEmpty == true || pickupRequestedAt != null)) {
      return true;
    }
    return false;
  }

  /// Business hub list: pending decision, accepted (mark ready), or waiting on charity after ready.
  bool get showsInBusinessCharityPickupHub {
    if (status == DonationStatus.rejected ||
        status == DonationStatus.completed ||
        status == DonationStatus.cancelled) {
      return false;
    }
    if (charityId == null || charityId!.isEmpty) return false;
    return needsBusinessPickupResponse ||
        status == DonationStatus.accepted ||
        status == DonationStatus.readyForPickup;
  }

  /// Label for when the charity submitted the pickup request.
  String get pickupRequestDateLabel {
    final d = pickupRequestedAt ?? createdAt;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${months[d.month - 1]} ${d.year}, $h:$m';
  }

  /// Where the charity collects (your business listing area / name).
  String get pickupLocationLabel {
    if (businessArea.isNotEmpty) {
      return '$businessName · $businessArea';
    }
    return businessName.isNotEmpty ? businessName : 'Your location';
  }

  /// Whether the pickup offer is still shown in charity browse (by calendar day).
  /// Same-day offers stay visible after the listed pickup time so charities are
  /// not cut off for listings that expire later the same evening.
  bool isPickupOfferStillActiveOnCalendar(DateTime now) {
    final today =
        DateTime(now.year, now.month, now.day);
    final offerDay = DateTime(
      pickupDeadline.year,
      pickupDeadline.month,
      pickupDeadline.day,
    );
    return !offerDay.isBefore(today);
  }

  String get donationTypeText {
    return donationType == DonationType.automatic ? 'Auto-donated' : 'Business Donated';
  }
}
