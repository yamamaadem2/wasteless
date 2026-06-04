import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../utils/image_url_helpers.dart';

/// Network, memory, or neutral placeholder for surplus item images.
class ItemImageThumbnail extends StatelessWidget {
  final String? imageUrl;
  final Uint8List? memoryBytes;
  final double size;
  final double borderRadius;

  const ItemImageThumbnail({
    super.key,
    this.imageUrl,
    this.memoryBytes,
    this.size = 56,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = _placeholder();

    Widget child;
    if (memoryBytes != null && memoryBytes!.isNotEmpty) {
      child = Image.memory(memoryBytes!, fit: BoxFit.cover);
    } else if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      child = Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Center(
            child: SizedBox(
              width: size * 0.35,
              height: size * 0.35,
              child: const CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    } else {
      child = placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFF3F4F6),
      alignment: Alignment.center,
      child: Icon(
        Icons.fastfood_outlined,
        size: size * 0.45,
        color: const Color(0xFF9CA3AF),
      ),
    );
  }
}

/// Network logo (raster or SVG). [Image.network] cannot decode SVG and shows black.
class NetworkLogoImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget fallback;

  const NetworkLogoImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return fallback;

    if (isSvgImageUrl(trimmed)) {
      return SvgPicture.network(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        placeholderBuilder: (_) => fallback,
      );
    }

    return Image.network(
      trimmed,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return fallback;
      },
    );
  }
}

/// Organization logo for profile headers (network URL or fallback icon).
class OrgLogoAvatar extends StatelessWidget {
  final String? logoUrl;
  final IconData fallbackIcon;
  final double size;
  final Color backgroundColor;
  final Color iconColor;

  const OrgLogoAvatar({
    super.key,
    this.logoUrl,
    this.fallbackIcon = Icons.store_outlined,
    this.size = 52,
    this.backgroundColor = const Color(0x33FFFFFF),
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final url = logoUrl?.trim();
    final hasUrl = url != null && url.isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasUrl
          ? NetworkLogoImage(
              url: url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              fallback: _icon(),
            )
          : _icon(),
    );
  }

  Widget _icon() => Icon(fallbackIcon, color: iconColor, size: size * 0.5);
}
