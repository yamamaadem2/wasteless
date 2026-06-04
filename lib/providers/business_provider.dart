import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';

/// A business that has at least one active surplus item for sale.
class BusinessListing {
  final String id;
  final String name;
  final String type;
  final String area;
  final String closingTime;  // e.g. "9:00 PM"
  final String openingTime;  // e.g. "8:00 AM"
  final int activeItemCount;
  /// WGS84 from [address.latitude] / [address.longitude] when geocoded.
  final double? latitude;
  final double? longitude;
  final String? logoUrl;

  const BusinessListing({
    required this.id,
    required this.name,
    required this.type,
    required this.area,
    required this.closingTime,
    required this.openingTime,
    required this.activeItemCount,
    this.latitude,
    this.longitude,
    this.logoUrl,
  });

  /// Returns true when the business is currently closed.
  /// Handles overnight schedules (e.g. opens 9:00 PM, closes 3:00 AM).
  ///
  /// When [closing] parses earlier than [opening] on the same calendar day,
  /// that is usually either (1) real overnight hours, or (2) a data typo where
  /// "9:00 AM" was stored instead of "9:00 PM". If both times fall in typical
  /// morning retail hours (6:00–11:59), we treat closing as 12 hours later.
  bool get isClosed {
    final now = DateTime.now();
    final closingRaw = closingTime.isNotEmpty ? _parseTime(closingTime, now) : null;
    final openingRaw = openingTime.isNotEmpty ? _parseTime(openingTime, now) : null;
    final (opening, closing) = _normalizeOpenClose(openingRaw, closingRaw);

    if (opening != null && closing != null) {
      if (!closing.isBefore(opening)) {
        // Normal same-day window (e.g. 9:00 AM – 9:00 PM)
        // Open if: opening <= now <= closing
        final isOpen = !now.isBefore(opening) && !now.isAfter(closing);
        return !isOpen;
      } else {
        // Overnight window (e.g. 9:00 PM – 3:00 AM next day)
        // Open if: now >= opening OR now <= closing
        final isOpen = !now.isBefore(opening) || !now.isAfter(closing);
        return !isOpen;
      }
    }
    // Only closing known: closed if now > closing
    if (closing != null) return now.isAfter(closing);
    // Only opening known: closed if now < opening
    if (opening != null) return now.isBefore(opening);
    // No hours on file — assume open
    return false;
  }

  /// Human-readable "reopens at …" label shown on closed cards.
  String get reopensLabel {
    final now = DateTime.now();
    // If we haven't opened yet today, show opening time
    if (openingTime.isNotEmpty) {
      final opening = _parseTime(openingTime, now);
      if (opening != null && now.isBefore(opening)) {
        return 'Opens at $openingTime';
      }
    }
    // Past closing — reopen is next day at opening time (or just "tomorrow")
    if (openingTime.isNotEmpty) return 'Reopens at $openingTime';
    return 'Reopens later';
  }

  /// Minutes from local midnight for ordering lists: larger means closes later
  /// in the day. Overnight windows (close after midnight, before opening) add
  /// 24h so they sort after same‑calendar‑evening closes. Null if [closingTime]
  /// is missing or unparsable (those rows sort last among closings).
  int? get closingSortMinutes {
    final ref = DateTime.now();
    final openingRaw =
        openingTime.isNotEmpty ? _parseTime(openingTime, ref) : null;
    final closingRaw =
        closingTime.isNotEmpty ? _parseTime(closingTime, ref) : null;
    if (closingRaw == null) return null;
    final (opening, closing) = _normalizeOpenClose(openingRaw, closingRaw);
    final effective = closing!;
    var minutes = effective.hour * 60 + effective.minute;
    if (opening != null && effective.isBefore(opening)) {
      minutes += 24 * 60;
    }
    return minutes;
  }

  /// Parses time strings like "9:00 PM", "9:00PM", "21:00", "9 PM",
  /// "9pm", "09:00 pm", "9.00 PM", "9:00" (assumed 24-hour if no AM/PM).
  static DateTime? _parseTime(String raw, DateTime ref) {
    try {
      final s = raw.trim().toUpperCase();
      final isPm = s.contains('PM');
      final isAm = s.contains('AM');
      // Strip everything except digits, colon, and dot
      final digits = s.replaceAll(RegExp(r'[^0-9:.]'), '');
      final normalised = digits.replaceAll('.', ':');
      final parts = normalised.split(':');
      int hour = int.parse(parts[0]);
      final int minute = parts.length > 1 && parts[1].isNotEmpty
          ? int.parse(parts[1])
          : 0;

      // Only apply 12-hour conversion if an explicit AM/PM marker is present.
      // If no marker, treat the value as 24-hour (e.g. "21:00" stays 21,
      // "9:00" stays 9 — the business should store "9:00 PM" for 9pm).
      if (isPm && hour != 12) hour += 12;
      if (isAm && hour == 12) hour = 0;

      if (hour > 23 || minute > 59) return null;
      final result = DateTime(ref.year, ref.month, ref.day, hour, minute);
      return result;
    } catch (e) {
      debugPrint('[_parseTime] failed to parse "$raw": $e');
      return null;
    }
  }

  /// See [isClosed] — adjusts parsed times when "closing" before "opening" is
  /// likely a same-day PM typo rather than a true overnight window.
  static (DateTime? opening, DateTime? closing) _normalizeOpenClose(
    DateTime? opening,
    DateTime? closing,
  ) {
    if (opening == null || closing == null) return (opening, closing);
    if (!closing.isBefore(opening)) return (opening, closing);

    final oh = opening.hour;
    final ch = closing.hour;
    final bothMorningRetail = oh >= 6 && oh < 12 && ch >= 6 && ch < 12;
    if (bothMorningRetail) {
      final adjusted = closing.add(const Duration(hours: 12));
      if (!adjusted.isBefore(opening)) {
        return (opening, adjusted);
      }
    }
    return (opening, closing);
  }
}

class BusinessProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Older seeded surplus rows may reference placeholder IDs instead of Auth UIDs.
  /// Must stay aligned with ml_model/business_catalog.py (CRUMB_BUSINESS_ID / DONUT_FACTORY_BUSINESS_ID).
  static const Map<String, String> _legacyBusinessIdToAuthUid = {
    'crumb_bakery_001': '6U1ObXRBzkVN7QdotPFtzFr6t3s2',
    'donut_factory_001': '0b0tEOKHiLflyEXk1eLFgpPwj2q1',
  };

  static String resolveBusinessDocId(String businessId) {
    return _legacyBusinessIdToAuthUid[businessId] ?? businessId;
  }

  /// Placeholder [businessId] on older seeded catalog rows (see ml_model/business_catalog.py).
  static String? legacyBusinessIdForAuthUid(String authUid) {
    for (final entry in _legacyBusinessIdToAuthUid.entries) {
      if (entry.value == authUid) return entry.key;
    }
    return null;
  }

  /// Firestore `businessId` values that should appear in catalog queries for this account.
  static List<String> catalogBusinessIdQueryKeys(String authUid) {
    final legacy = legacyBusinessIdForAuthUid(authUid);
    if (legacy != null) return [authUid, legacy];
    return [authUid];
  }

  static bool catalogRowOwnedByAuthUser(String authUid, String rowBusinessId) {
    return resolveBusinessDocId(rowBusinessId) == authUid;
  }

  /// Prefer map-pin coordinates saved on the business profile; geocode only when missing.
  static Future<({double latitude, double longitude})?> resolveListingCoordinates({
    required String area,
    required String streetName,
    required String buildingNumber,
    double? storedLatitude,
    double? storedLongitude,
  }) async {
    if (storedLatitude != null &&
        storedLongitude != null &&
        LocationService.isInJordan(storedLatitude, storedLongitude)) {
      return (latitude: storedLatitude, longitude: storedLongitude);
    }

    if (storedLatitude != null &&
        storedLongitude != null &&
        !LocationService.isInJordan(storedLatitude, storedLongitude)) {
      debugPrint(
        '[BusinessProvider] ignoring out-of-Jordan coords '
        '($storedLatitude, $storedLongitude) for $area',
      );
    }

    if (area.isNotEmpty &&
        streetName.isNotEmpty &&
        buildingNumber.isNotEmpty) {
      final geocoded = await GeocodingService.geocodeJordanAddress(
        area: area,
        streetName: streetName,
        buildingNumber: buildingNumber,
      );
      if (geocoded != null) return geocoded;
    }

    if (area.isNotEmpty) {
      return GeocodingService.geocodeJordanArea(area: area);
    }

    return null;
  }

  List<BusinessListing> _listings = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _listingsStreamSub;
  final Map<String, BusinessListing> _listingMetaCache = {};
  int _listingsRebuildGeneration = 0;

  List<BusinessListing> get listings => _listings;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Listings within [radiusKm] of the customer reference point.
  static List<BusinessListing> filterNearby({
    required List<BusinessListing> listings,
    required double customerLat,
    required double customerLng,
    double radiusKm = LocationService.nearbyBusinessRadiusKm,
  }) {
    return listings.where((b) {
      return LocationService.isListingNearby(
        customerLat: customerLat,
        customerLng: customerLng,
        businessLat: b.latitude,
        businessLng: b.longitude,
        radiusKm: radiusKm,
      );
    }).toList();
  }

  /// Returns the [BusinessListing] for [businessId], or null if not loaded.
  BusinessListing? getById(String businessId) {
    try {
      return _listings.firstWhere((b) => b.id == businessId);
    } catch (_) {
      return null;
    }
  }

  /// Real-time explore feed: listens to available sale surplus items and rebuilds
  /// business cards when listings change (no pull-to-refresh required).
  void streamBusinessesWithActiveListings() {
    _listingsStreamSub?.cancel();
    _isLoading = true;
    _error = null;
    notifyListeners();

    _listingsStreamSub = _firestore
        .collection('surplus_items')
        .where('status', isEqualTo: 'available')
        .where('listingType', isEqualTo: 'sale')
        .snapshots()
        .listen(
      (snap) {
        unawaited(_applySurplusItemsSnapshot(snap));
      },
      onError: (e) {
        _error = 'Failed to load businesses: $e';
        _isLoading = false;
        debugPrint('[BusinessProvider] listings stream error: $e');
        notifyListeners();
      },
    );
  }

  /// Restarts the listings listener (pull-to-refresh).
  void refreshBusinessesWithActiveListings() {
    streamBusinessesWithActiveListings();
  }

  /// One-shot alias — starts the realtime listener if not already active.
  Future<void> fetchBusinessesWithActiveListings() async {
    if (_listingsStreamSub != null) return;
    streamBusinessesWithActiveListings();
  }

  void cancelListingsStream() {
    _listingsStreamSub?.cancel();
    _listingsStreamSub = null;
    _listingMetaCache.clear();
    _listings = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  Map<String, int> _countsFromSurplusSnapshot(
    QuerySnapshot<Map<String, dynamic>> itemsSnap,
  ) {
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    final countByBusiness = <String, int>{};

    for (final doc in itemsSnap.docs) {
      final data = doc.data();
      final qty = data['quantityAvailable'] as int? ?? 0;
      if (qty <= 0) continue;
      final bid = data['businessId'] as String? ?? '';
      if (bid.isEmpty) continue;
      final resolvedBid = resolveBusinessDocId(bid);
      final expiryTs = data['expiryDate'] as Timestamp?;
      if (expiryTs != null && expiryTs.toDate().isBefore(todayMidnight)) {
        continue;
      }
      countByBusiness[resolvedBid] = (countByBusiness[resolvedBid] ?? 0) + 1;
    }
    return countByBusiness;
  }

  BusinessListing _listingWithCount(BusinessListing base, int count) {
    return BusinessListing(
      id: base.id,
      name: base.name,
      type: base.type,
      area: base.area,
      closingTime: base.closingTime,
      openingTime: base.openingTime,
      activeItemCount: count,
      latitude: base.latitude,
      longitude: base.longitude,
      logoUrl: base.logoUrl,
    );
  }

  BusinessListing _listingFromBusinessDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    int activeItemCount,
  ) {
    final data = doc.data();
    final hours = data['operatingHours'] as Map<String, dynamic>?;
    final closingTime = hours?['closingTime'] as String? ?? '';
    final openingTime = hours?['openingTime'] as String? ?? '';
    final addr = data['address'] as Map<String, dynamic>?;
    final area = addr?['area'] as String? ?? '';
    final storedLat = (addr?['latitude'] as num?)?.toDouble();
    final storedLng = (addr?['longitude'] as num?)?.toDouble();

    double? lat;
    double? lng;
    if (storedLat != null &&
        storedLng != null &&
        LocationService.isInJordan(storedLat, storedLng)) {
      lat = storedLat;
      lng = storedLng;
    }

    return BusinessListing(
      id: doc.id,
      name: data['businessName'] as String? ?? '',
      type: data['businessType'] as String? ?? '',
      area: area,
      closingTime: closingTime,
      openingTime: openingTime,
      activeItemCount: activeItemCount,
      latitude: lat,
      longitude: lng,
      logoUrl: data['logoUrl'] as String?,
    );
  }

  Future<List<BusinessListing>> _fetchBusinessListingsParallel(
    List<String> businessIds,
    Map<String, int> countByBusiness,
  ) async {
    if (businessIds.isEmpty) return [];

    final results = <BusinessListing>[];
    final batchFutures = <Future<void>>[];

    for (var i = 0; i < businessIds.length; i += 10) {
      final batch = businessIds.sublist(
        i,
        i + 10 > businessIds.length ? businessIds.length : i + 10,
      );
      batchFutures.add(
        _firestore
            .collection('businesses')
            .where(FieldPath.documentId, whereIn: batch)
            .get()
            .then((bizSnap) {
          for (final doc in bizSnap.docs) {
            results.add(
              _listingFromBusinessDoc(doc, countByBusiness[doc.id] ?? 0),
            );
          }
        }),
      );
    }

    await Future.wait(batchFutures);
    return results;
  }

  void _publishListings(List<BusinessListing> results) {
    results.sort((a, b) => b.activeItemCount.compareTo(a.activeItemCount));
    _listings = results;
    for (final listing in results) {
      _listingMetaCache[listing.id] = listing;
    }
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  Future<void> _applySurplusItemsSnapshot(
    QuerySnapshot<Map<String, dynamic>> itemsSnap,
  ) async {
    final generation = ++_listingsRebuildGeneration;
    final countByBusiness = _countsFromSurplusSnapshot(itemsSnap);

    if (countByBusiness.isEmpty) {
      if (generation != _listingsRebuildGeneration) return;
      _listings = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    final cached = <BusinessListing>[];
    final missingIds = <String>[];

    for (final entry in countByBusiness.entries) {
      final meta = _listingMetaCache[entry.key];
      if (meta != null) {
        cached.add(_listingWithCount(meta, entry.value));
      } else {
        missingIds.add(entry.key);
      }
    }

    if (missingIds.isEmpty) {
      if (generation != _listingsRebuildGeneration) return;
      _publishListings(cached);
      return;
    }

    if (cached.isNotEmpty) {
      if (generation != _listingsRebuildGeneration) return;
      _publishListings(cached);
    }

    try {
      final fetched =
          await _fetchBusinessListingsParallel(missingIds, countByBusiness);
      if (generation != _listingsRebuildGeneration) return;

      final merged = [...cached, ...fetched];
      _publishListings(merged);
      unawaited(_geocodeListingsInBackground(fetched, generation));
    } catch (e) {
      if (generation != _listingsRebuildGeneration) return;
      _error = 'Failed to load businesses: $e';
      _isLoading = false;
      debugPrint('[BusinessProvider] _applySurplusItemsSnapshot error: $e');
      notifyListeners();
    }
  }

  /// Geocodes missing coordinates without blocking the first paint.
  Future<void> _geocodeListingsInBackground(
    List<BusinessListing> listings,
    int generation,
  ) async {
    for (final listing in listings) {
      if (listing.latitude != null && listing.longitude != null) continue;

      final doc = await _firestore.collection('businesses').doc(listing.id).get();
      if (!doc.exists) continue;
      final data = doc.data();
      if (data == null) continue;

      final addr = data['address'] as Map<String, dynamic>?;
      final area = addr?['area'] as String? ?? listing.area;
      final streetName = addr?['streetName'] as String? ?? '';
      final buildingNumber = addr?['buildingNumber'] as String? ?? '';
      final storedLat = (addr?['latitude'] as num?)?.toDouble();
      final storedLng = (addr?['longitude'] as num?)?.toDouble();

      final coords = await resolveListingCoordinates(
        area: area,
        streetName: streetName,
        buildingNumber: buildingNumber,
        storedLatitude: storedLat,
        storedLongitude: storedLng,
      );
      if (coords == null) continue;
      if (generation != _listingsRebuildGeneration) return;

      final updated = BusinessListing(
        id: listing.id,
        name: listing.name,
        type: listing.type,
        area: listing.area,
        closingTime: listing.closingTime,
        openingTime: listing.openingTime,
        activeItemCount: listing.activeItemCount,
        latitude: coords.latitude,
        longitude: coords.longitude,
        logoUrl: listing.logoUrl,
      );
      _listingMetaCache[listing.id] = updated;

      final idx = _listings.indexWhere((b) => b.id == listing.id);
      if (idx >= 0) {
        _listings[idx] = updated;
        notifyListeners();
      }

      if (storedLat == null && storedLng == null) {
        _firestore.collection('businesses').doc(listing.id).update({
          'address.latitude': coords.latitude,
          'address.longitude': coords.longitude,
          'updatedAt': FieldValue.serverTimestamp(),
        }).catchError((e) {
          debugPrint('[BusinessProvider] backfill coords for ${listing.id}: $e');
        });
      }
    }
  }
}
