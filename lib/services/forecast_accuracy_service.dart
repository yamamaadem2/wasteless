import 'package:cloud_firestore/cloud_firestore.dart';

/// Resolves forecast accuracy from Firestore metrics and prediction docs.
class ForecastAccuracyService {
  ForecastAccuracyService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static double? accuracyFromMap(Map<String, dynamic> data) {
    final raw = data['accuracyPct'] ?? data['holdoutAccuracyPct'];
    if (raw is num) return raw.toDouble();
    return double.tryParse('$raw');
  }

  static double? accuracyFromPredictionMap(Map<String, dynamic> data) {
    final raw = data['forecastAccuracyPct'];
    if (raw is num) return raw.toDouble();
    return double.tryParse('$raw');
  }

  static String descriptionFor(Map<String, dynamic> data) {
    final source = data['source'] as String? ?? data['forecastAccuracySource'] as String?;
    switch (source) {
      case 'backtest':
        final days = data['backtestDays'];
        return 'Based on your last ${days ?? 14} days of sales compared to model forecasts.';
      case 'model_holdout':
        return 'Based on overall model training data. Log daily sales for a score specific to your business.';
      case 'holdout':
        return 'Based on held-out training data across all businesses.';
      default:
        return 'How closely recent demand matched what the model predicted.';
    }
  }

  DocumentReference<Map<String, dynamic>> businessMetricsRef(String businessId) =>
      _firestore.collection('ml_model_metrics').doc(businessId);

  DocumentReference<Map<String, dynamic>> globalMetricsRef() =>
      _firestore.collection('ml_model_metrics').doc('global');

  Query<Map<String, dynamic>> predictionItemsQuery(String businessId) =>
      _firestore
          .collection('ml_predictions')
          .doc(businessId)
          .collection('items')
          .limit(5);
}
