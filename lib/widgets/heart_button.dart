import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/song.dart';
import '../providers/music_provider.dart';

class HeartButton extends StatefulWidget {
  const HeartButton({
    super.key,
    required this.isFavourite,
    required this.onPressed,
    this.size = 24,
  });

  final bool isFavourite;
  final VoidCallback onPressed;
  final double size;

  @override
  State<HeartButton> createState() => _HeartButtonState();
}

class _HeartButtonState extends State<HeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.0, end: 1.45)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.45, end: 0.9)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 0.9, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
  ]).animate(_c);

  @override
  void didUpdateWidget(covariant HeartButton old) {
    super.didUpdateWidget(old);
    if (!old.isFavourite && widget.isFavourite) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.isFavourite
        ? 'Remove from favourites'
        : 'Add to favourites';
    return IconButton(
      tooltip: label,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: EdgeInsets.zero,
      onPressed: () {
        HapticFeedback.lightImpact();
        widget.onPressed();
      },
      icon: ScaleTransition(
        scale: _scale,
        child: Icon(
          widget.isFavourite
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          size: widget.size,
          color: widget.isFavourite
              ? PulseColors.secondary
              : PulseColors.textSecondary,
        ),
      ),
    );
  }
}

class FavouriteButton extends StatelessWidget {
  const FavouriteButton({super.key, required this.song, this.size = 24});

  final Song song;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fav = context
        .select<MusicProvider, bool>((m) => m.isFavourite(song.id));
    return HeartButton(
      isFavourite: fav,
      size: size,
      onPressed: () => context.read<MusicProvider>().toggleFavourite(song),
    );
  }
}
