/// Client-side image validation for uploads (Firebase Storage rules should mirror these).
class ImageUploadConfig {
  ImageUploadConfig._();

  static const int maxBytes = 5 * 1024 * 1024; // 5 MB

  /// Organization logos during registration.
  static const Set<String> logoExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'svg',
  };

  /// Surplus item listing / donation photos.
  static const Set<String> itemExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  static const Map<String, String> _mimeToExt = {
    'image/jpeg': 'jpg',
    'image/jpg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
    'image/svg+xml': 'svg',
  };

  static String? extensionFromMime(String? mime) {
    if (mime == null || mime.isEmpty) return null;
    final normalized = mime.toLowerCase().split(';').first.trim();
    return _mimeToExt[normalized];
  }

  static String? extensionFromPath(String? path) {
    if (path == null || path.isEmpty) return null;
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return null;
    return path.substring(dot + 1).toLowerCase();
  }

  /// Returns an error message when invalid, or `null` when OK.
  static String? validate({
    required List<int> bytes,
    required Set<String> allowedExtensions,
    String? mimeType,
    String? filePath,
  }) {
    if (bytes.isEmpty) {
      return 'Image file is empty.';
    }
    if (bytes.length > maxBytes) {
      return 'Image must be 5 MB or smaller.';
    }

    final ext = extensionFromMime(mimeType) ?? extensionFromPath(filePath);
    if (ext == null || !allowedExtensions.contains(ext)) {
      final allowed = allowedExtensions.map((e) => '.$e').join(', ');
      return 'Allowed formats: $allowed';
    }
    return null;
  }

  static String contentTypeForExtension(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'svg':
        return 'image/svg+xml';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }
}
