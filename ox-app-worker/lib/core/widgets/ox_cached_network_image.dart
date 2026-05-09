import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'ox_loading.dart';

/// Limites de cache em disco alinhados ao plano de performance (evita bitmaps enormes).
const int kOxImageDiskCacheDimension = 800;

const Duration kOxImageFadeIn = Duration(milliseconds: 150);

/// [CachedNetworkImage] padronizado: cache em disco, shimmer e fade-in.
class OxCachedNetworkImage extends StatelessWidget {
  const OxCachedNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.placeholderBorderRadius = 0,
    this.memCacheWidth,
    this.memCacheHeight,
    this.errorWidget,
  });

  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;
  final double placeholderBorderRadius;
  final int? memCacheWidth;
  final int? memCacheHeight;
  final Widget Function(BuildContext, String, dynamic)? errorWidget;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      maxHeightDiskCache: kOxImageDiskCacheDimension,
      maxWidthDiskCache: kOxImageDiskCacheDimension,
      fadeInDuration: kOxImageFadeIn,
      memCacheWidth: memCacheWidth,
      memCacheHeight: memCacheHeight,
      placeholder: (_, __) => _placeholder(),
      errorWidget:
          errorWidget ?? (_, __, ___) => const SizedBox.shrink(),
    );
  }

  Widget _placeholder() {
    final w = width;
    final h = height;
    if (w != null &&
        h != null &&
        w.isFinite &&
        h.isFinite &&
        w > 0 &&
        h > 0) {
      return OxShimmerBox(
        width: w,
        height: h,
        borderRadius: placeholderBorderRadius,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final cw = constraints.hasBoundedWidth && constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 400.0;
        final ch = constraints.hasBoundedHeight && constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 200.0;
        return OxShimmerBox(
          width: cw,
          height: ch,
          borderRadius: placeholderBorderRadius,
        );
      },
    );
  }
}
