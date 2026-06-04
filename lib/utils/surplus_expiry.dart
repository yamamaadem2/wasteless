/// Calendar-day expiry for surplus listings (matches customer browse filters).
bool isSurplusItemExpired(DateTime expiryDate, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final expiryDay = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
  return expiryDay.isBefore(today);
}

DateTime surplusExpiryDayStart(DateTime expiryDate) {
  return DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
}
