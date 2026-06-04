import 'dart:typed_data';

import '../widgets/image_upload_field.dart';

/// Formats a stored phone value for the local number field (+962 is shown as prefix).
String registrationPhoneForDisplay(String? phone) {
  if (phone == null || phone.isEmpty) return '';
  var cleaned = phone.replaceAll(' ', '');
  if (cleaned.startsWith('+962')) {
    return cleaned.substring(4);
  }
  if (cleaned.startsWith('962')) {
    return cleaned.substring(3);
  }
  return cleaned;
}

/// Rebuilds [PickedImageData] from bytes saved in [RegistrationProvider].
PickedImageData? registrationLogoFromProvider(
  Uint8List? bytes,
  String? mimeType,
) {
  if (bytes == null || mimeType == null) return null;
  return PickedImageData(
    bytes: bytes,
    mimeType: mimeType,
    isSvg: mimeType.toLowerCase().contains('svg'),
  );
}
