import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

/// Search result containing location coordinates and address
class SearchResult {
  final double latitude;
  final double longitude;
  final String address;

  SearchResult({
    required this.latitude,
    required this.longitude,
    required this.address,
  });
}

class LocationService {
  LocationService._();

  /// Max distance (km) from the customer to show a business on Explore.
  static const double nearbyBusinessRadiusKm = 10.0;

  /// Default map center for Amman (used when profile area is Amman but GPS/coords are missing).
  static const double ammanCenterLat = 31.9543786;
  static const double ammanCenterLng = 35.9105776;

  /// Approximate Jordan bounding box (same as [LocationPickerScreen]).
  static bool isInJordan(double lat, double lng) {
    return lat >= 29.185 &&
        lat <= 33.375 &&
        lng >= 34.959 &&
        lng <= 39.301;
  }

  static bool isAmmanArea(String? area) {
    if (area == null || area.trim().isEmpty) return false;
    final normalized = area.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    return normalized.contains('amman') || normalized.contains('ammann');
  }

  /// Pick the best customer reference point for nearby-shop filtering.
  ///
  /// Registered home/map-pin coordinates take priority so distance matches the
  /// customer's saved address. Live GPS is used only when home coords are missing
  /// (or outside Jordan on simulators, where GPS defaults are ignored).
  static ({double lat, double lng}) resolveProximityReference({
    required double? gpsLat,
    required double? gpsLng,
    required double? homeLat,
    required double? homeLng,
    String? homeArea,
  }) {
    if (homeLat != null && homeLng != null) {
      return (lat: homeLat, lng: homeLng);
    }
    if (gpsLat != null && gpsLng != null && isInJordan(gpsLat, gpsLng)) {
      return (lat: gpsLat, lng: gpsLng);
    }
    if (isAmmanArea(homeArea)) {
      return (lat: ammanCenterLat, lng: ammanCenterLng);
    }
    if (gpsLat != null && gpsLng != null) {
      return (lat: gpsLat, lng: gpsLng);
    }
    return (lat: ammanCenterLat, lng: ammanCenterLng);
  }

  /// Whether a business should appear on Explore for this customer location.
  static bool isListingVisibleToCustomer({
    required double customerLat,
    required double customerLng,
    required double? businessLat,
    required double? businessLng,
    required String businessArea,
    double radiusKm = nearbyBusinessRadiusKm,
  }) {
    // Amman listings are visible to any customer in Jordan (metro-wide discovery).
    if (isInJordan(customerLat, customerLng) && isAmmanArea(businessArea)) {
      return true;
    }
    if (businessLat != null && businessLng != null) {
      return isListingNearby(
        customerLat: customerLat,
        customerLng: customerLng,
        businessLat: businessLat,
        businessLng: businessLng,
        radiusKm: radiusKm,
      );
    }
    return isInJordan(customerLat, customerLng) && isAmmanArea(businessArea);
  }

  /// Check if location services are enabled and request permissions
  static Future<bool> requestLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint('[LocationService] Location services are disabled.');
      return false;
    }

    // Check location permission
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        debugPrint('[LocationService] Location permissions are denied');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint('[LocationService] Location permissions are permanently denied');
      return false;
    }

    return true;
  }

  /// Get current location of the device
  static Future<Position?> getCurrentLocation() async {
    try {
      final hasPermission = await requestLocationPermission();
      if (!hasPermission) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      );

      debugPrint('[LocationService] Current location: ${position.latitude}, ${position.longitude}');
      return position;
    } catch (e, st) {
      debugPrint('[LocationService] Error getting location: $e\n$st');
      return null;
    }
  }

  /// Calculate distance between two coordinates in kilometers
  static double calculateDistance({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    return Geolocator.distanceBetween(lat1, lon1, lat2, lon2) / 1000; // Convert to km
  }

  /// Format distance for display
  static String formatDistance(double distanceInKm) {
    if (distanceInKm < 1) {
      return '${(distanceInKm * 1000).toStringAsFixed(0)} m';
    } else if (distanceInKm < 10) {
      return '${distanceInKm.toStringAsFixed(1)} km';
    } else {
      return '${distanceInKm.toStringAsFixed(0)} km';
    }
  }

  /// Straight-line distance (km) from customer to a business listing.
  static double? distanceToListingKm({
    required double customerLat,
    required double customerLng,
    required double? businessLat,
    required double? businessLng,
  }) {
    if (businessLat == null || businessLng == null) return null;
    return calculateDistance(
      lat1: customerLat,
      lon1: customerLng,
      lat2: businessLat,
      lon2: businessLng,
    );
  }

  /// Whether a business is within [radiusKm] of the customer (default 10 km).
  static bool isListingNearby({
    required double customerLat,
    required double customerLng,
    required double? businessLat,
    required double? businessLng,
    double radiusKm = nearbyBusinessRadiusKm,
  }) {
    final km = distanceToListingKm(
      customerLat: customerLat,
      customerLng: customerLng,
      businessLat: businessLat,
      businessLng: businessLng,
    );
    if (km == null) return false;
    return km <= radiusKm;
  }

  /// Check if location is within a certain radius (in km)
  static bool isWithinRadius({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
    required double radiusInKm,
  }) {
    final distance = calculateDistance(
      lat1: lat1,
      lon1: lon1,
      lat2: lat2,
      lon2: lon2,
    );
    return distance <= radiusInKm;
  }

  /// Search for locations by address or place name
  /// Appends ", Jordan" to improve search relevance for Jordan-based searches
  static Future<List<SearchResult>> searchLocation(String query) async {
    try {
      if (query.isEmpty) {
        return [];
      }

      // Append Jordan to search query if not already included
      String searchQuery = query;
      if (!query.toLowerCase().contains('jordan')) {
        searchQuery = '$query, Jordan';
      }

      debugPrint('[LocationService] Searching for: $searchQuery');
      final locations = await locationFromAddress(searchQuery);
      
      debugPrint('[LocationService] Found ${locations.length} results');
      
      // Convert to SearchResult with address information
      final results = <SearchResult>[];
      for (final location in locations) {
        final address = await getAddressFromCoordinates(
          latitude: location.latitude,
          longitude: location.longitude,
        );
        results.add(SearchResult(
          latitude: location.latitude,
          longitude: location.longitude,
          address: address ?? 'Lat: ${location.latitude.toStringAsFixed(4)}, Lon: ${location.longitude.toStringAsFixed(4)}',
        ));
      }
      
      return results;
    } catch (e, st) {
      debugPrint('[LocationService] Error searching location: $e\n$st');
      return [];
    }
  }

  /// Get address from coordinates (reverse geocoding)
  static Future<String?> getAddressFromCoordinates({
    required double latitude,
    required double longitude,
  }) async {
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);
      
      if (placemarks.isEmpty) {
        return null;
      }

      final place = placemarks.first;
      final parts = [
        place.street,
        place.locality,
        place.country,
      ].where((part) => part != null && part.isNotEmpty).toList();

      return parts.join(', ');
    } catch (e, st) {
      debugPrint('[LocationService] Error getting address: $e\n$st');
      return null;
    }
  }
}
