import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';

class CustomerLocationProvider extends ChangeNotifier {
  Position? _currentPosition;
  double? _homeLatitude;
  double? _homeLongitude;
  String? _homeArea;
  bool _isLoading = false;
  String? _error;

  Position? get currentPosition => _currentPosition;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasLocation => _currentPosition != null;
  bool get hasHomeCoordinates =>
      _homeLatitude != null && _homeLongitude != null;

  double? get latitude => _currentPosition?.latitude;
  double? get longitude => _currentPosition?.longitude;

  /// Reference for proximity filtering on Explore.
  double? get filterLatitude => _proximityReference.lat;
  double? get filterLongitude => _proximityReference.lng;
  bool get hasProximityReference =>
      filterLatitude != null && filterLongitude != null;

  ({double lat, double lng}) get _proximityReference =>
      LocationService.resolveProximityReference(
        gpsLat: latitude,
        gpsLng: longitude,
        homeLat: _homeLatitude,
        homeLng: _homeLongitude,
        homeArea: _homeArea,
      );

  /// Load lat/lng from the customer's Firestore address (registration map pin).
  Future<void> loadCustomerHomeCoordinates(String? customerId) async {
    if (customerId == null || customerId.isEmpty) return;
    try {
      Map<String, dynamic>? addr;
      final customerDoc = await FirebaseFirestore.instance
          .collection('customers')
          .doc(customerId)
          .get();
      if (customerDoc.exists) {
        addr = customerDoc.data()?['address'] as Map<String, dynamic>?;
      } else {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(customerId)
            .get();
        addr = userDoc.data()?['address'] as Map<String, dynamic>?;
      }

      _homeLatitude = (addr?['latitude'] as num?)?.toDouble();
      _homeLongitude = (addr?['longitude'] as num?)?.toDouble();
      _homeArea = addr?['area'] as String?;

      if (_homeLatitude == null || _homeLongitude == null) {
        final area = _homeArea ?? '';
        final streetName = addr?['streetName'] as String? ?? '';
        final buildingNumber = addr?['buildingNumber'] as String? ?? '';
        final coords = await GeocodingService.geocodeJordanAddress(
          area: area,
          streetName: streetName,
          buildingNumber: buildingNumber,
        ) ?? (area.isNotEmpty
            ? await GeocodingService.geocodeJordanArea(area: area)
            : null);
        if (coords != null) {
          _homeLatitude = coords.latitude;
          _homeLongitude = coords.longitude;
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('[CustomerLocationProvider] loadCustomerHomeCoordinates: $e');
    }
  }

  /// Get the customer's current location
  Future<void> getCurrentLocation() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final position = await LocationService.getCurrentLocation();

      if (position != null) {
        _currentPosition = position;
        _error = null;
      } else {
        _error = 'Could not get your location. Please enable location services.';
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('[CustomerLocationProvider] Error: $e');
      _error = 'Failed to get location';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Calculate distance to a business in kilometers (uses GPS, else home address).
  double? distanceTo({required double latitude, required double longitude}) {
    return distanceToBusiness(latitude: latitude, longitude: longitude);
  }

  /// Whether [latitude]/[longitude] is within [radiusKm] of the customer reference.
  bool isWithinRadiusKm({
    required double latitude,
    required double longitude,
    double radiusKm = LocationService.nearbyBusinessRadiusKm,
  }) {
    final lat = filterLatitude;
    final lng = filterLongitude;
    if (lat == null || lng == null) return false;

    return LocationService.isListingNearby(
      customerLat: lat,
      customerLng: lng,
      businessLat: latitude,
      businessLng: longitude,
      radiusKm: radiusKm,
    );
  }

  /// Distance in km from the proximity reference to a business.
  double? distanceToBusiness({
    required double latitude,
    required double longitude,
  }) {
    final lat = filterLatitude;
    final lng = filterLongitude;
    if (lat == null || lng == null) return null;

    return LocationService.distanceToListingKm(
      customerLat: lat,
      customerLng: lng,
      businessLat: latitude,
      businessLng: longitude,
    );
  }

  /// Clear the current location
  void clearLocation() {
    _currentPosition = null;
    _homeLatitude = null;
    _homeLongitude = null;
    _homeArea = null;
    _error = null;
    notifyListeners();
  }
}
