import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../utils/image_upload_config.dart';

/// Picked image bytes plus metadata for upload.
class PickedImageData {
  final Uint8List bytes;
  final String mimeType;
  final bool isSvg;

  const PickedImageData({
    required this.bytes,
    required this.mimeType,
    this.isSvg = false,
  });
}

/// Optional image picker with live preview and client-side validation.
class ImageUploadField extends StatefulWidget {
  final String label;
  final String? helperText;
  final bool allowSvg;
  final double previewHeight;
  final PickedImageData? value;
  final ValueChanged<PickedImageData?> onChanged;

  const ImageUploadField({
    super.key,
    required this.label,
    required this.onChanged,
    this.helperText,
    this.allowSvg = false,
    this.previewHeight = 120,
    this.value,
  });

  @override
  State<ImageUploadField> createState() => _ImageUploadFieldState();
}

class _ImageUploadFieldState extends State<ImageUploadField> {
  String? _error;

  Set<String> get _allowedExtensions => widget.allowSvg
      ? ImageUploadConfig.logoExtensions
      : ImageUploadConfig.itemExtensions;

  Future<void> _pick(ImageSource source) async {
    final xFile = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (xFile == null) return;

    final bytes = await xFile.readAsBytes();
    final mime = xFile.mimeType ?? 'image/jpeg';
    final error = ImageUploadConfig.validate(
      bytes: bytes,
      allowedExtensions: _allowedExtensions,
      mimeType: mime,
      filePath: xFile.path,
    );
    if (error != null) {
      if (mounted) setState(() => _error = error);
      return;
    }

    final ext = ImageUploadConfig.extensionFromMime(mime) ??
        ImageUploadConfig.extensionFromPath(xFile.path) ??
        'jpg';
    if (mounted) {
      setState(() => _error = null);
      widget.onChanged(
        PickedImageData(
          bytes: bytes,
          mimeType: mime,
          isSvg: ext == 'svg',
        ),
      );
    }
    if (mounted) Navigator.of(context).maybePop();
  }

  void _showSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => _pick(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => _pick(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
  }

  void _clear() {
    setState(() => _error = null);
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    const borderColor = Color(0xFFE5E7EB);
    const titleColor = Color(0xFF1F2937);
    const hintColor = Color(0xFF6B7280);

    final picked = widget.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: GoogleFonts.roboto(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: titleColor,
          ),
        ),
        if (widget.helperText != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.helperText!,
            style: GoogleFonts.roboto(fontSize: 12, color: hintColor),
          ),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _showSourceSheet,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            side: const BorderSide(color: borderColor),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: Icon(
            picked == null ? Icons.add_photo_alternate_outlined : Icons.edit_outlined,
            color: hintColor,
          ),
          label: Text(
            picked == null ? 'Choose image' : 'Change image',
            style: GoogleFonts.roboto(fontWeight: FontWeight.w600, color: titleColor),
          ),
        ),
        if (picked != null) ...[
          const SizedBox(height: 12),
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: picked.isSvg
                    ? Container(
                        height: widget.previewHeight,
                        width: double.infinity,
                        color: const Color(0xFFF3F4F6),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.image_outlined, size: 40, color: hintColor.withValues(alpha: 0.8)),
                            const SizedBox(height: 8),
                            Text(
                              'SVG selected',
                              style: GoogleFonts.roboto(fontSize: 13, color: hintColor),
                            ),
                          ],
                        ),
                      )
                    : Image.memory(
                        picked.bytes,
                        height: widget.previewHeight,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: _clear,
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(Icons.close, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: GoogleFonts.roboto(fontSize: 12, color: const Color(0xFFEF4444)),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          'Optional · JPG, PNG, WebP${widget.allowSvg ? ', SVG' : ''} · max 5 MB',
          style: GoogleFonts.roboto(fontSize: 11, color: hintColor),
        ),
      ],
    );
  }
}
