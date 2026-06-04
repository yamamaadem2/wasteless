import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../utils/image_upload_config.dart';

/// Firebase Storage uploads shared by registration and surplus listings.
class ImageUploadService {
  ImageUploadService._();

  static Future<String> uploadOrganizationLogo({
    required String collection, // 'businesses' | 'charities'
    required String uid,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final error = ImageUploadConfig.validate(
      bytes: bytes,
      allowedExtensions: ImageUploadConfig.logoExtensions,
      mimeType: mimeType,
    );
    if (error != null) throw Exception(error);

    final ext = ImageUploadConfig.extensionFromMime(mimeType) ?? 'jpg';
    final ref = FirebaseStorage.instance
        .ref()
        .child('organization_logos')
        .child(collection)
        .child(uid)
        .child('logo.$ext');
    final contentType =
        ImageUploadConfig.contentTypeForExtension(ext);
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }

  static Future<String> uploadCatalogItemPhoto({
    required String businessId,
    required String itemId,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final error = ImageUploadConfig.validate(
      bytes: bytes,
      allowedExtensions: ImageUploadConfig.itemExtensions,
      mimeType: mimeType,
    );
    if (error != null) throw Exception(error);

    final ext = ImageUploadConfig.extensionFromMime(mimeType) ?? 'jpg';
    final ref = FirebaseStorage.instance
        .ref()
        .child('business_catalog')
        .child(businessId)
        .child('$itemId.$ext');
    final contentType = ImageUploadConfig.contentTypeForExtension(ext);
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }

  static Future<String> uploadSurplusItemPhoto({
    required String businessId,
    required String itemId,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final error = ImageUploadConfig.validate(
      bytes: bytes,
      allowedExtensions: ImageUploadConfig.itemExtensions,
      mimeType: mimeType,
    );
    if (error != null) throw Exception(error);

    final ext = ImageUploadConfig.extensionFromMime(mimeType) ?? 'jpg';
    final ref = FirebaseStorage.instance
        .ref()
        .child('surplus_items')
        .child(businessId)
        .child('$itemId.$ext');
    final contentType =
        ImageUploadConfig.contentTypeForExtension(ext);
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }
}
