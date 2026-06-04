import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/google_maps_config.dart';

/// Forward geocoding via Google Geocoding API.
///
/// Uses [GoogleMapsConfig.apiKey] (same key as native Maps). Override with:
/// `flutter run --dart-define=GOOGLE_MAPS_API_KEY=your_key`
///
/// Existing business documents without [address.latitude] / [address.longitude]
/// are unchanged until the business saves their profile again or you backfill.
class GeocodingService {
  GeocodingService._();

  static String get _apiKey => GoogleMapsConfig.apiKey;

  /// Returns null if the key is missing, the request fails, or no result.
  static Future<({double latitude, double longitude})?> geocodeJordanAddress({
    required String area,
    required String streetName,
    required String buildingNumber,
  }) async {
    final parts = <String>[
      buildingNumber.trim(),
      streetName.trim(),
      area.trim(),
      'Jordan',
    ].where((s) => s.isNotEmpty).join(', ');

    if (parts == 'Jordan') return null;
    return _geocodeQuery(parts);
  }

  /// Area-only fallback when a full street address cannot be geocoded.
  static Future<({double latitude, double longitude})?> geocodeJordanArea({
    required String area,
  }) async {
    final trimmed = area.trim();
    if (trimmed.isEmpty) return null;

    final lower = trimmed.toLowerCase();
    final queries = lower.contains('amman')
        ? <String>['$trimmed, Jordan']
        : <String>['$trimmed, Amman, Jordan', '$trimmed, Jordan'];

    for (final query in queries) {
      final coords = await _geocodeQuery(query);
      if (coords != null) return coords;
    }
    return null;
  }

  static Future<({double latitude, double longitude})?> _geocodeQuery(
    String address,
  ) async {
    if (!GoogleMapsConfig.isConfigured) {
      debugPrint(
        '[GeocodingService] GOOGLE_MAPS_API_KEY not set; skip geocoding.',
      );
      return null;
    }

    final uri = Uri.https(
      'maps.googleapis.com',
      '/maps/api/geocode/json',
      {
        'address': address,
        'key': _apiKey,
      },
    );

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        debugPrint(
          '[GeocodingService] HTTP ${response.statusCode}: ${response.body}',
        );
        return null;
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final status = json['status'] as String? ?? '';
      if (status != 'OK') {
        debugPrint('[GeocodingService] status=$status for "$address"');
        return null;
      }
      final results = json['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) return null;
      final loc = (results.first as Map<String, dynamic>)['geometry']
          as Map<String, dynamic>?;
      final locInner = loc?['location'] as Map<String, dynamic>?;
      final lat = (locInner?['lat'] as num?)?.toDouble();
      final lng = (locInner?['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return null;
      return (latitude: lat, longitude: lng);
    } catch (e, st) {
      debugPrint('[GeocodingService] error: $e\n$st');
      return null;
    }
  }
}
