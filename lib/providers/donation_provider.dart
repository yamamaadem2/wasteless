import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/donation.dart';
import '../models/donation_request.dart';
import '../utils/firestore_date_string.dart';

class DonationProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _kDonationRequestsCollection = 'donation_requests';
  
  List<Donation> _donations = [];
  bool _isLoading = false;
  String? _error;

  // Persisted set of donation IDs this charity has declined.
  // Key is per-charity so different charity accounts on the same device
  // don't share the same declined list.
  Set<String> _declinedIds = {};

  StreamSubscription<QuerySnapshot>? _availableStream;
  StreamSubscription<QuerySnapshot>? _charityStream;
  StreamSubscription<QuerySnapshot>? _businessStream;
  StreamSubscription<QuerySnapshot>? _businessStreamRef;
  StreamSubscription<QuerySnapshot>? _businessDonationRequestsStream;

  List<DonationRequest> _donationRequestsForBusiness = [];

  /// Latest snapshots for merged business feed (string id + DocumentReference).
  QuerySnapshot? _businessSnapByString;
  QuerySnapshot? _businessSnapByRef;

  /// Last [businessId] passed to [streamBusinessDonations]; cleared when that
  /// subscription is cancelled (e.g. charity screens take over the provider).
  String? _subscribedBusinessId;

  /// [streamCharityDonations] uid when charity home browse is active (both
  /// available + charity streams). Cleared when switching to business or logout.
  String? _charityHomeFeedCharityId;

  /// In-flight accept/reject for a pending pickup (prevents duplicate taps).
  final Set<String> _businessPickupActionIds = {};

  List<Donation> get donations => _donations;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// True when real-time charity home feeds are running for [charityId]
  /// (global `available` query + this charity's rows).
  bool charityHomeStreamsActiveFor(String charityId) {
    final id = charityId.trim();
    if (id.isEmpty) return false;
    return _availableStream != null &&
        _charityStream != null &&
        _charityHomeFeedCharityId == id;
  }

  bool isPickupDecisionInFlight(String donationId) =>
      _businessPickupActionIds.contains(donationId);

  static String _prefsKey(String charityId) => 'declined_donations_$charityId';

  /// Donations store [businessId] as Firebase Auth uid (see Firestore create rule).
  /// Prefer an explicit [hint] from business UI (surplus hub, dashboard) so the query
  /// matches the same id written on documents; fall back to the signed-in uid.
  static String _resolveBusinessIdForQuery(String? hint) {
    final h = (hint ?? '').trim();
    if (h.isNotEmpty) return h;
    return FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
  }

  static String _normBid(String? v) => (v ?? '').trim();

  static String _donationStatusRaw(dynamic v) {
    if (v == null) return '';
    if (v is String) return v.trim();
    return v.toString().trim();
  }

  /// Firestore row is waiting on the business (pending, or stuck available + charity).
  static bool _businessAwaitingPickupOnServer(Map<String, dynamic> data) {
    final st = _donationStatusRaw(data['status']).toLowerCase();
    if (st == 'pending') return true;
    if (st != 'available') return false;
    final cid = data['charityId'] ?? data['charity_id'];
    if (cid == null) return data['pickupRequestedAt'] != null;
    if (cid is DocumentReference) return cid.id.isNotEmpty;
    return cid.toString().trim().isNotEmpty;
  }

  /// Load persisted declined IDs for this charity from SharedPreferences.
  Future<void> loadDeclinedDonations(String charityId) async {
    if (charityId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_prefsKey(charityId)) ?? [];
    _declinedIds = stored.toSet();
    // Re-filter the current list so UI updates immediately after login.
    _donations.removeWhere((d) => _declinedIds.contains(d.id));
    notifyListeners();
  }

  Future<void> _persistDeclined(String charityId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey(charityId), _declinedIds.toList());
  }

  void _cancelBusinessDonationStream() {
    _businessStream?.cancel();
    _businessStream = null;
    _businessStreamRef?.cancel();
    _businessStreamRef = null;
    _businessDonationRequestsStream?.cancel();
    _businessDonationRequestsStream = null;
    _donationRequestsForBusiness = [];
    _businessSnapByString = null;
    _businessSnapByRef = null;
    _subscribedBusinessId = null;
  }

  void _attachBusinessDonationRequestsStream(String businessId) {
    final id = _normBid(_resolveBusinessIdForQuery(businessId));
    if (id.isEmpty) return;
    _businessDonationRequestsStream?.cancel();
    _businessDonationRequestsStream = _firestore
        .collection(_kDonationRequestsCollection)
        .where('businessId', isEqualTo: id)
        .snapshots()
        .listen(
      (snap) {
        final list = <DonationRequest>[];
        for (final d in snap.docs) {
          try {
            list.add(DonationRequest.fromFirestore(d.id, d.data()));
          } catch (e, st) {
            debugPrint(
                '[DonationProvider] skip donation_request ${d.id}: $e\n$st');
          }
        }
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        _donationRequestsForBusiness = list;
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[DonationProvider] donation_requests stream error: $e');
      },
    );
  }

  /// Firestore may store [businessId] as a string uid or a Reference to
  /// `businesses/{uid}`. Merge both query results so pending pickup rows are not missed.
  void _applyMergedBusinessDonationsFromSnapshots(
    String canonicalIdNorm,
    String logId,
    String sourceLabel,
  ) {
    final byDocId = <String, Donation>{};
    void ingest(QuerySnapshot? snap) {
      if (snap == null) return;
      for (final d in snap.docs) {
        try {
          final data = d.data() as Map<String, dynamic>;
          byDocId[d.id] = Donation.fromFirestore(d.id, data);
        } catch (e, st) {
          debugPrint(
              '[DonationProvider] skip donation ${d.id}: $e\n$st');
        }
      }
    }

    ingest(_businessSnapByString);
    ingest(_businessSnapByRef);

    final incoming = byDocId.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final mergedIds = incoming.map((d) => d.id).toSet();
    _donations.removeWhere((d) =>
        _normBid(d.businessId) == canonicalIdNorm || mergedIds.contains(d.id));
    _donations.addAll(incoming);

    _isLoading = false;
    final pend =
        incoming.where((d) => d.status == DonationStatus.pending).length;
    final nStr = _businessSnapByString?.docs.length ?? -1;
    final nRef = _businessSnapByRef?.docs.length ?? -1;
    debugPrint(
        '[DonationProvider] business donations merged ($sourceLabel): '
        '${incoming.length} unique docs for businessId=$logId '
        '(snap str=$nStr ref=$nRef, $pend pending pickup)');
    notifyListeners();
  }

  /// Start a real-time stream for all available donations (for charity home feed).
  void streamAvailableDonations() {
    _cancelBusinessDonationStream();
    _availableStream?.cancel();
    _isLoading = true;
    notifyListeners();

    _availableStream = _firestore
        .collection('donations')
        .where('status', isEqualTo: 'available')
        .snapshots()
        .listen(
      (snap) {
        final now = DateTime.now();
        final incoming = <Donation>[];
        for (final d in snap.docs) {
          try {
            final donation = Donation.fromFirestore(d.id, d.data());
            if (donation.isPickupOfferStillActiveOnCalendar(now) &&
                !_declinedIds.contains(donation.id)) {
              incoming.add(donation);
            }
          } catch (e, st) {
            debugPrint(
                '[DonationProvider] streamAvailableDonations skip ${d.id}: $e\n$st');
          }
        }

        _donations.removeWhere((d) => d.status == DonationStatus.available);
        _donations.addAll(incoming);
        _isLoading = false;
        debugPrint(
            '[DonationProvider] available donations snapshot: ${snap.docs.length} docs from Firestore, '
            '${incoming.length} after calendar+decline filter');
        notifyListeners();
      },
      onError: (e) {
        // Don't show permission errors during logout/cleanup
        if (!e.toString().contains('permission-denied')) {
          _error = 'Stream error: $e';
        }
        _isLoading = false;
        debugPrint('[DonationProvider] streamAvailableDonations error: $e');
        notifyListeners();
      },
    );
  }

  /// Start a real-time stream for all donations accepted/completed by a charity.
  void streamCharityDonations(String charityId) {
    if (charityId.isEmpty) return;
    _cancelBusinessDonationStream();
    _charityStream?.cancel();
    _charityHomeFeedCharityId = charityId.trim();

    _charityStream = _firestore
        .collection('donations')
        .where('charityId', isEqualTo: charityId)
        .snapshots()
        .listen(
      (snap) {
        final incoming = <Donation>[];
        for (final d in snap.docs) {
          try {
            incoming.add(Donation.fromFirestore(d.id, d.data()));
          } catch (e, st) {
            debugPrint(
                '[DonationProvider] streamCharityDonations skip ${d.id}: $e\n$st');
          }
        }

        for (final d in incoming) {
          final idx = _donations.indexWhere((x) => x.id == d.id);
          if (idx >= 0) {
            _donations[idx] = d;
          } else {
            _donations.add(d);
          }
        }
        notifyListeners();
      },
      onError: (e) {
        debugPrint('[DonationProvider] streamCharityDonations error: $e');
      },
    );
  }

  void cancelCharityStreams() {
    _availableStream?.cancel();
    _availableStream = null;
    _charityStream?.cancel();
    _charityStream = null;
    _charityHomeFeedCharityId = null;
  }

  /// Re-attaches the business donations listener if it was cancelled elsewhere
  /// (charity streams cancel [_businessStream]) or [businessId] changed.
  void ensureBusinessDonationStream([String? businessIdHint]) {
    final businessId = _resolveBusinessIdForQuery(businessIdHint);
    if (businessId.isEmpty) return;
    if (_subscribedBusinessId == businessId &&
        _businessStream != null &&
        _businessStreamRef != null &&
        _businessDonationRequestsStream != null) {
      return;
    }
    streamBusinessDonations(businessId);
  }

  /// Real-time feed of all donations for a business (mirrors charity streams).
  /// Cancels charity streams so [DonationProvider] state stays consistent per role.
  void streamBusinessDonations(String businessId) {
    final id = _resolveBusinessIdForQuery(businessId);
    if (id.isEmpty) {
      _isLoading = false;
      notifyListeners();
      return;
    }
    _availableStream?.cancel();
    _charityStream?.cancel();
    _charityHomeFeedCharityId = null;
    _cancelBusinessDonationStream();

    _error = null;
    _isLoading = true;
    notifyListeners();

    _subscribedBusinessId = id;
    final idNorm = _normBid(id);
    _businessSnapByString = null;
    _businessSnapByRef = null;

    final businessRef = _firestore.collection('businesses').doc(id);

    _businessStream = _firestore
        .collection('donations')
        .where('businessId', isEqualTo: id)
        .snapshots()
        .listen(
      (snap) {
        _businessSnapByString = snap;
        _applyMergedBusinessDonationsFromSnapshots(idNorm, id, 'string');
      },
      onError: (e) {
        // Don't show permission errors during logout/cleanup
        if (!e.toString().contains('permission-denied')) {
          _error = 'Stream error: $e';
        }
        _isLoading = false;
        _subscribedBusinessId = null;
        debugPrint('[DonationProvider] streamBusinessDonations (string) error: $e');
        notifyListeners();
      },
    );

    _businessStreamRef = _firestore
        .collection('donations')
        .where('businessId', isEqualTo: businessRef)
        .snapshots()
        .listen(
      (snap) {
        _businessSnapByRef = snap;
        _applyMergedBusinessDonationsFromSnapshots(idNorm, id, 'ref');
      },
      onError: (e) {
        debugPrint(
            '[DonationProvider] streamBusinessDonations (businessId ref) error: $e '
            '(string query still active)');
      },
    );

    _attachBusinessDonationRequestsStream(id);
  }

  @override
  void dispose() {
    _availableStream?.cancel();
    _charityStream?.cancel();
    _cancelBusinessDonationStream();
    super.dispose();
  }

  /// Cancel all active streams - called when logging out or switching users
  void cancelAllStreams() {
    _availableStream?.cancel();
    _availableStream = null;
    _charityStream?.cancel();
    _charityStream = null;
    _charityHomeFeedCharityId = null;
    _cancelBusinessDonationStream();
    _donations.clear();
    _donationRequestsForBusiness.clear();
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  /// One-shot load of available donations (no [orderBy] — avoids composite index).
  /// Merges into [_donations] like [streamAvailableDonations] so charity + business
  /// rows are not wiped.
  Future<void> fetchAvailableDonations() async {
    try {
      _error = null;

      final querySnapshot = await _firestore
          .collection('donations')
          .where('status', isEqualTo: 'available')
          .get();

      final now = DateTime.now();
      final incoming = <Donation>[];
      for (final doc in querySnapshot.docs) {
        try {
          final d = Donation.fromFirestore(doc.id, doc.data());
          if (d.isPickupOfferStillActiveOnCalendar(now) &&
              !_declinedIds.contains(d.id)) {
            incoming.add(d);
          }
        } catch (e, st) {
          debugPrint(
              '[DonationProvider] fetchAvailableDonations skip ${doc.id}: $e\n$st');
        }
      }

      _donations.removeWhere((d) => d.status == DonationStatus.available);
      _donations.addAll(incoming);
      debugPrint(
          '[DonationProvider] fetchAvailableDonations: merged ${incoming.length} available offers');
      notifyListeners();
    } catch (e) {
      _error = 'Failed to fetch donations: $e';
      debugPrint('Error fetching available donations: $e');
      notifyListeners();
    }
  }

  List<Donation> get availableDonations {
    final now = DateTime.now();
    return _donations.where((d) =>
      d.status == DonationStatus.available &&
      d.isPickupOfferStillActiveOnCalendar(now)
    ).toList();
  }

  List<Donation> get completedDonations {
    return _donations.where((d) => d.status == DonationStatus.completed).toList();
  }

  List<Donation> getDonationsByBusiness(String businessId) {
    final resolved = _normBid(_resolveBusinessIdForQuery(businessId));
    final fb = _normBid(FirebaseAuth.instance.currentUser?.uid ?? '');
    final keys = <String>{};
    if (resolved.isNotEmpty) keys.add(resolved);
    if (fb.isNotEmpty) keys.add(fb);
    if (keys.isEmpty) return [];
    return _donations
        .where((d) => keys.contains(_normBid(d.businessId)))
        .toList();
  }

  /// Pending charity pickup rows for the business hub: prefers [donation_requests]
  /// when present, falls back to legacy [donations] only.
  List<Donation> getCharityPickupRequestsForBusiness(String businessId) {
    final resolved = _normBid(_resolveBusinessIdForQuery(businessId));
    final fb = _normBid(FirebaseAuth.instance.currentUser?.uid ?? '');
    final keys = <String>{};
    if (resolved.isNotEmpty) keys.add(resolved);
    if (fb.isNotEmpty) keys.add(fb);
    if (keys.isEmpty) return [];

    final byId = <String, Donation>{};
    for (final d in getDonationsByBusiness(businessId)) {
      if (d.showsInBusinessCharityPickupHub) {
        byId[d.id] = d;
      }
    }
    for (final r in _donationRequestsForBusiness) {
      if (!r.showsInBusinessPickupHub ||
          !keys.contains(_normBid(r.businessId))) {
        continue;
      }
      byId.putIfAbsent(r.donationId, () => r.toDonation());
    }
    final out = byId.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  /// Total units charities requested for pickup: sums [DonationRequest.quantity]
  /// from the business stream (excluding rejected). If a donation is in the
  /// charity pipeline but has no matching request row (legacy), uses that
  /// donation's [Donation.quantity] once.
  int charityRequestedUnitsForBusiness(String businessId) {
    final resolved = _normBid(_resolveBusinessIdForQuery(businessId));
    final fb = _normBid(FirebaseAuth.instance.currentUser?.uid ?? '');
    final keys = <String>{};
    if (resolved.isNotEmpty) keys.add(resolved);
    if (fb.isNotEmpty) keys.add(fb);
    if (keys.isEmpty) return 0;

    var sum = 0;
    final coveredDonationIds = <String>{};
    for (final r in _donationRequestsForBusiness) {
      if (!keys.contains(_normBid(r.businessId))) continue;
      final rs = r.status.trim().toLowerCase();
      if (rs == 'rejected' || rs == 'cancelled') continue;
      sum += r.quantity;
      coveredDonationIds.add(r.donationId);
    }
    for (final d in _donations) {
      if (!keys.contains(_normBid(d.businessId))) continue;
      if (coveredDonationIds.contains(d.id)) continue;
      if (d.status == DonationStatus.available ||
          d.status == DonationStatus.rejected) {
        continue;
      }
      if (d.charityId == null || d.charityId!.trim().isEmpty) continue;
      sum += d.quantity;
    }
    return sum;
  }

  /// Fetch all donations for a specific business from Firestore
  Future<void> fetchBusinessDonations(String businessId) async {
    final id = _normBid(_resolveBusinessIdForQuery(businessId));
    if (id.isEmpty) return;
    try {
      _error = null;
      notifyListeners();
      final businessRef = _firestore.collection('businesses').doc(id);
      final qStr = await _firestore
          .collection('donations')
          .where('businessId', isEqualTo: id)
          .get();
      final qRef = await _firestore
          .collection('donations')
          .where('businessId', isEqualTo: businessRef)
          .get();

      final byDocId = <String, Donation>{};
      for (final doc in qStr.docs) {
        try {
          byDocId[doc.id] = Donation.fromFirestore(doc.id, doc.data());
        } catch (e, st) {
          debugPrint(
              '[DonationProvider] fetchBusinessDonations skip ${doc.id}: $e\n$st');
        }
      }
      for (final doc in qRef.docs) {
        try {
          byDocId[doc.id] = Donation.fromFirestore(doc.id, doc.data());
        } catch (e, st) {
          debugPrint(
              '[DonationProvider] fetchBusinessDonations skip ${doc.id}: $e\n$st');
        }
      }

      final businessDonations = byDocId.values.toList();

      final pend = businessDonations
          .where((d) => d.status == DonationStatus.pending)
          .length;
      debugPrint(
          '[DonationProvider] fetchBusinessDonations: ${businessDonations.length} docs for $id '
          '(str=${qStr.docs.length} ref=${qRef.docs.length}, $pend pending)');

      // Sort by createdAt descending in Dart
      businessDonations.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final mergedIds = businessDonations.map((d) => d.id).toSet();
      _donations.removeWhere((d) =>
          _normBid(d.businessId) == id || mergedIds.contains(d.id));
      _donations.addAll(businessDonations);

      notifyListeners();
    } catch (e) {
      _error = 'Failed to fetch business donations: $e';
      debugPrint('Error fetching business donations: $e');
      notifyListeners();
    }
  }

  /// Charity requests pickup — donation must be [available] → `pending`.
  Future<bool> requestPickup({
    required String donationId,
    required String charityId,
    required String charityName,
    String? charityPhone,
    String? charityEmail,
  }) async {
    try {
      final donationRef = _firestore.collection('donations').doc(donationId);
      final donationDoc = await donationRef.get();

      if (!donationDoc.exists) {
        throw Exception('Donation not found');
      }

      final current =
          _donationStatusRaw(donationDoc.data()!['status']).toLowerCase();
      if (current != 'available') {
        _error = 'This donation is no longer available.';
        notifyListeners();
        return false;
      }

      // Rules require request.resource.data.charityId == request.auth.uid
      final authUid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
      final effectiveCharityId =
          authUid.isNotEmpty ? authUid : charityId.trim();
      if (effectiveCharityId.isEmpty) {
        _error = 'You must be signed in to request pickup.';
        notifyListeners();
        return false;
      }

      final phone = charityPhone?.trim() ?? '';
      final email = charityEmail?.trim() ?? '';
      
      final prev = donationDoc.data()!;
      final dModel = Donation.fromFirestore(donationId, prev);
      
      // Extract business ID - handle both string and DocumentReference formats
      final businessIdRaw = prev['businessId'] ?? prev['business_id'];
      final businessId = businessIdRaw is DocumentReference 
          ? businessIdRaw.id 
          : (businessIdRaw as String? ?? dModel.businessId);
      
      final update = <String, dynamic>{
        'status': 'pending',
        'businessId': businessId,
        'charityId': effectiveCharityId,
        'charityName': charityName,
        'pickupRequestedAt': FieldValue.serverTimestamp(),
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (phone.isNotEmpty) update['charityPhone'] = phone;
      if (email.isNotEmpty) update['charityEmail'] = email;

      // Write donation first, then donation_requests. A single batch can make
      // donation_requests rules evaluate get(donations) before charityId is
      // visible, causing permission-denied on create.
      await donationRef.update(update);

      final reqRef =
          _firestore.collection(_kDonationRequestsCollection).doc(donationId);
      final reqPayload = <String, dynamic>{
        'donationId': donationId,
        'businessId': dModel.businessId,
        'charityId': effectiveCharityId,
        'charityName': charityName,
        'status': 'pending',
        'itemName': dModel.itemName,
        'quantity': dModel.quantity,
        'businessName': dModel.businessName,
        'businessArea': dModel.businessArea,
        'pickupDeadline': prev['pickupDeadline'],
        'donationType': prev['donationType'] ?? 'manual',
        'pickupRequestedAt': FieldValue.serverTimestamp(),
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (prev['surplusItemId'] != null) {
        reqPayload['surplusItemId'] = prev['surplusItemId'];
      }
      if (phone.isNotEmpty) reqPayload['charityPhone'] = phone;
      if (email.isNotEmpty) reqPayload['charityEmail'] = email;
      await reqRef.set(reqPayload, SetOptions(merge: true));

      final requestedAt = DateTime.now();
      final idx = _donations.indexWhere((d) => d.id == donationId);
      if (idx >= 0) {
        _donations[idx] = _donations[idx].copyWith(
          status: DonationStatus.pending,
          charityId: effectiveCharityId,
          charityName: charityName,
          charityPhone: phone.isNotEmpty ? phone : null,
          charityEmail: email.isNotEmpty ? email : null,
          pickupRequestedAt: requestedAt,
        );
      }

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to request pickup: $e';
      debugPrint('Error requesting pickup: $e');
      notifyListeners();
      return false;
    }
  }

  /// Business accepts a charity pickup request — `pending` → `accepted`.
  Future<bool> acceptDonation(String donationId) async {
    if (_businessPickupActionIds.contains(donationId)) return false;
    _businessPickupActionIds.add(donationId);
    notifyListeners();
    try {
      final donationRef = _firestore.collection('donations').doc(donationId);
      final donationDoc = await donationRef.get();

      if (!donationDoc.exists) {
        throw Exception('Donation not found');
      }

      final donationData = donationDoc.data()!;
      if (!_businessAwaitingPickupOnServer(donationData)) {
        _error = 'This donation is not awaiting your response.';
        notifyListeners();
        return false;
      }

      final surplusItemId = donationData['surplusItemId'] as String?;
      final businessId = FirebaseAuth.instance.currentUser?.uid ?? '';
      
      // Extract charity ID - handle both string and DocumentReference formats
      final charityIdRaw = donationData['charityId'];
      final charityId = charityIdRaw is DocumentReference 
          ? charityIdRaw.id 
          : (charityIdRaw as String? ?? '');

      final reqRef =
          _firestore.collection(_kDonationRequestsCollection).doc(donationId);
      final reqSnap = await reqRef.get();
      final batch = _firestore.batch();
      batch.update(donationRef, {
        'status': 'accepted',
        'businessId': businessId,
        'charityId': charityId,
        'acceptedAt': FieldValue.serverTimestamp(),
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (reqSnap.exists) {
        batch.update(reqRef, {
          'status': 'accepted',
          'acceptedAt': FieldValue.serverTimestamp(),
          'dateString': firestoreDateStringNow(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      final acceptedIdx = _donations.indexWhere((d) => d.id == donationId);
      if (acceptedIdx >= 0) {
        _donations[acceptedIdx] = _donations[acceptedIdx].copyWith(
          status: DonationStatus.accepted,
          acceptedAt: DateTime.now(),
        );
      }

      if (surplusItemId != null) {
        try {
          await _firestore.collection('surplus_items').doc(surplusItemId).update({
            'status': 'donated',
            'dateString': firestoreDateStringNow(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('[DonationProvider] acceptDonation surplus update failed: $e');
        }
      }

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to accept request: $e';
      debugPrint('Error accepting donation request: $e');
      notifyListeners();
      return false;
    } finally {
      _businessPickupActionIds.remove(donationId);
      notifyListeners();
    }
  }

  /// Business rejects a pickup request — `pending` → `rejected`.
  Future<bool> rejectDonationRequest(String donationId) async {
    if (_businessPickupActionIds.contains(donationId)) return false;
    _businessPickupActionIds.add(donationId);
    notifyListeners();
    try {
      final donationRef = _firestore.collection('donations').doc(donationId);
      final donationDoc = await donationRef.get();

      if (!donationDoc.exists) {
        throw Exception('Donation not found');
      }

      final dataMap = donationDoc.data()!;
      if (!_businessAwaitingPickupOnServer(dataMap)) {
        _error = 'This donation is not awaiting your response.';
        notifyListeners();
        return false;
      }

      final businessId = FirebaseAuth.instance.currentUser?.uid ?? '';
      
      // Extract charity ID - handle both string and DocumentReference formats
      final charityIdRaw = dataMap['charityId'];
      final charityId = charityIdRaw is DocumentReference 
          ? charityIdRaw.id 
          : (charityIdRaw as String? ?? '');

      final reqRef =
          _firestore.collection(_kDonationRequestsCollection).doc(donationId);
      final reqSnap = await reqRef.get();
      final batch = _firestore.batch();
      batch.update(donationRef, {
        'status': 'rejected',
        'businessId': businessId,
        'charityId': charityId,
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (reqSnap.exists) {
        batch.update(reqRef, {
          'status': 'rejected',
          'dateString': firestoreDateStringNow(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      final rejIdx = _donations.indexWhere((d) => d.id == donationId);
      if (rejIdx >= 0) {
        _donations[rejIdx] =
            _donations[rejIdx].copyWith(status: DonationStatus.rejected);
      }

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to reject request: $e';
      debugPrint('Error rejecting donation request: $e');
      notifyListeners();
      return false;
    } finally {
      _businessPickupActionIds.remove(donationId);
      notifyListeners();
    }
  }

  /// Business marks donation ready for charity pickup — `accepted` → `ready_for_pickup`.
  Future<bool> markDonationReadyForPickup(String donationId) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final businessId = currentUser?.uid ?? '';
      
      debugPrint('[DonationProvider] markDonationReadyForPickup called');
      debugPrint('[DonationProvider] - donationId: $donationId');
      debugPrint('[DonationProvider] - businessId: $businessId');
      debugPrint('[DonationProvider] - user authenticated: ${currentUser != null}');
      
      final donationRef = _firestore.collection('donations').doc(donationId);
      final donationDoc = await donationRef.get();

      if (!donationDoc.exists) {
        throw Exception('Donation not found');
      }

      final donationData = donationDoc.data()!;
      final st = _donationStatusRaw(donationData['status']).toLowerCase();
      
      debugPrint('[DonationProvider] - current status: $st');
      debugPrint('[DonationProvider] - donation businessId: ${donationData['businessId']}');
      debugPrint('[DonationProvider] - donation charityId: ${donationData['charityId']}');
      
      if (st != 'accepted' && st != 'reserved_for_charity') {
        _error = 'Only accepted donations can be marked ready for pickup.';
        notifyListeners();
        return false;
      }
      
      // Extract charity ID - handle both string and DocumentReference formats
      final charityIdRaw = donationData['charityId'];
      final charityId = charityIdRaw is DocumentReference 
          ? charityIdRaw.id 
          : (charityIdRaw as String? ?? '');

      debugPrint('[DonationProvider] - extracted charityId: $charityId');
      debugPrint('[DonationProvider] - charityId type: ${charityIdRaw.runtimeType}');

      final reqRef =
          _firestore.collection(_kDonationRequestsCollection).doc(donationId);
      final reqSnap = await reqRef.get();
      final batch = _firestore.batch();
      
      final updateData = {
        'status': 'ready_for_pickup',
        'businessId': businessId,
        'charityId': charityId,
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      debugPrint('[DonationProvider] - update data: $updateData');
      
      batch.update(donationRef, updateData);
      if (reqSnap.exists) {
        batch.update(reqRef, {
          'status': 'ready_for_pickup',
          'dateString': firestoreDateStringNow(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      
      debugPrint('[DonationProvider] - committing batch...');
      await batch.commit();
      debugPrint('[DonationProvider] - batch committed successfully!');

      final readyIdx = _donations.indexWhere((d) => d.id == donationId);
      if (readyIdx >= 0) {
        _donations[readyIdx] = _donations[readyIdx]
            .copyWith(status: DonationStatus.readyForPickup);
      }

      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _error = 'Failed to update donation: $e';
      debugPrint('[DonationProvider] ERROR marking donation ready:');
      debugPrint('[DonationProvider] - Error: $e');
      debugPrint('[DonationProvider] - Stack trace: $stackTrace');
      notifyListeners();
      return false;
    }
  }

  /// Decline donation — removes from local list and persists the ID so it
  /// never reappears after logout/login for this charity.
  void declineDonation(String donationId, {String charityId = ''}) {
    _declinedIds.add(donationId);
    _donations.removeWhere((d) => d.id == donationId);
    notifyListeners();
    if (charityId.isNotEmpty) {
      _persistDeclined(charityId);
    }
  }

  /// Charity confirms pickup — `ready_for_pickup` → `completed`.
  Future<bool> completeDonation(String donationId) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      final charityId = currentUser?.uid ?? '';
      
      debugPrint('[DonationProvider] completeDonation called');
      debugPrint('[DonationProvider] - donationId: $donationId');
      debugPrint('[DonationProvider] - charityId: $charityId');
      debugPrint('[DonationProvider] - user authenticated: ${currentUser != null}');
      
      final ref = _firestore.collection('donations').doc(donationId);
      final snap = await ref.get();
      if (!snap.exists) {
        throw Exception('Donation not found');
      }
      
      final donationData = snap.data()!;
      final currentStatus = _donationStatusRaw(donationData['status']).toLowerCase();
      
      debugPrint('[DonationProvider] - current status: $currentStatus');
      debugPrint('[DonationProvider] - donation businessId: ${donationData['businessId']}');
      debugPrint('[DonationProvider] - donation charityId: ${donationData['charityId']}');
      
      if (currentStatus != 'ready_for_pickup') {
        _error = 'Pickup can only be confirmed when the business has marked it ready.';
        notifyListeners();
        return false;
      }
      
      // Extract business ID - handle both string and DocumentReference formats
      final businessIdRaw = donationData['businessId'];
      final businessId = businessIdRaw is DocumentReference 
          ? businessIdRaw.id 
          : (businessIdRaw as String? ?? '');

      debugPrint('[DonationProvider] - extracted businessId: $businessId');
      debugPrint('[DonationProvider] - businessId type: ${businessIdRaw.runtimeType}');

      final index = _donations.indexWhere((d) => d.id == donationId);
      if (index >= 0) {
        final donation = _donations[index];
        _donations[index] = donation.copyWith(
          status: DonationStatus.completed,
          completedAt: DateTime.now(),
        );
        notifyListeners();
      }

      debugPrint('[DonationProvider] - checking donation_requests document...');
      final reqRef =
          _firestore.collection(_kDonationRequestsCollection).doc(donationId);
      final reqSnap = await reqRef.get();
      
      debugPrint('[DonationProvider] - donation_requests exists: ${reqSnap.exists}');
      
      final batch = _firestore.batch();
      
      final updateData = {
        'status': 'completed',
        'charityId': charityId,
        'businessId': businessId,
        'completedAt': FieldValue.serverTimestamp(),
        'dateString': firestoreDateStringNow(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      debugPrint('[DonationProvider] - update data: $updateData');
      
      batch.update(ref, updateData);
      if (reqSnap.exists) {
        batch.update(reqRef, {
          'status': 'completed',
          'completedAt': FieldValue.serverTimestamp(),
          'dateString': firestoreDateStringNow(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      debugPrint('[DonationProvider] - committing batch...');
      await batch.commit();
      debugPrint('[DonationProvider] - batch committed successfully!');

      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _error = 'Failed to complete donation: $e';
      debugPrint('[DonationProvider] ERROR completing donation:');
      debugPrint('[DonationProvider] - Error: $e');
      debugPrint('[DonationProvider] - Stack trace: $stackTrace');
      notifyListeners();
      return false;
    }
  }

  /// Fetch all donations accepted/completed by a specific charity from Firestore.
  Future<void> fetchCharityDonations(String charityId) async {
    if (charityId.isEmpty) return;
    try {
      final querySnapshot = await _firestore
          .collection('donations')
          .where('charityId', isEqualTo: charityId)
          .get();

      final charityDonations = querySnapshot.docs.map((doc) {
        return Donation.fromFirestore(doc.id, doc.data());
      }).toList();

      charityDonations.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      _donations.removeWhere((d) => d.charityId == charityId);
      _donations.addAll(charityDonations);

      notifyListeners();
    } catch (e) {
      _error = 'Failed to fetch charity donations: $e';
      debugPrint('Error fetching charity donations: $e');
      notifyListeners();
    }
  }

  List<Donation> getDonationsByCharity(String charityId) {
    return _donations.where((d) => d.charityId == charityId).toList();
  }

  double getTotalFoodSaved() {
    return completedDonations.fold(0.0, (acc, d) => acc + d.quantity);
  }

  int getMealsEquivalent() {
    // 1 kg ≈ 2 meals (approximate)
    return (getTotalFoodSaved() * 2).round();
  }
}
