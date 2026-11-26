import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
class ArtworkImage extends StatelessWidget {
  const ArtworkImage({
    super.key,
    required this.url,
    this.size,
    this.radius = Radii.s,
    this.circle = false,
    this.cachePx,
  });

  final String? url;
  final double? size;
  final double radius;
  final bool circle;
  final int? cachePx;

  @override
  Widget build(BuildContext context) {
    final u = url;
    final Widget image = (u == null || u.isEmpty)
        ? const _Fallback()
        : CachedNetworkImage(
            imageUrl: u,
            width: size,
            height: size,
            fit: BoxFit.cover,
            memCacheWidth: cachePx,
            fadeInDuration: const Duration(milliseconds: 220),
            placeholder: (_, __) => const _Placeholder(),
            errorWidget: (_, __, ___) => const _Fallback(),
          );
    final sized = size == null ? image : SizedBox(width: size, height: size, child: image);
    if (circle) return ClipOval(child: sized);
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: sized);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: PulseColors.surfaceHigh,
        child: Center(
          child: Icon(Icons.music_note_rounded,
              color: PulseColors.divider, size: 24),
        ),
      );
}

class _Fallback extends StatelessWidget {
  const _Fallback();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              tint(PulseColors.primary, 0.55),
              tint(PulseColors.secondary, 0.45),
            ],
          ),
        ),
        child: const Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.graphic_eq_rounded,
                  color: PulseColors.text, size: 28),
            ),
          ),
        ),
      );
}
