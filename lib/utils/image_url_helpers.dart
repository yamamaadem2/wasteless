/// Helpers for organization logo / image URLs from Firebase Storage.
bool isSvgImageUrl(String? url) {
  if (url == null) return false;
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  final uri = Uri.tryParse(trimmed);
  final path = (uri?.path ?? trimmed).toLowerCase();
  return path.endsWith('.svg');
}
