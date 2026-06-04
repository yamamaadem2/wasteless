/// Google Maps / Geocoding API key.
///
/// Override at build time:
/// `flutter run --dart-define=GOOGLE_MAPS_API_KEY=your_key`
///
/// The default matches the native Android/iOS Maps key so geocoding
/// and nearby-shop distance work without extra flags during local development.
abstract final class GoogleMapsConfig {
  static const String apiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: 'AIzaSyAyhQqP792u-BAYWvAIVaFGiG6cPqgHlcE',
  );

  static bool get isConfigured => apiKey.isNotEmpty;
}
