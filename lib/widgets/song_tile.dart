import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/song.dart';
import '../providers/music_provider.dart';
import 'artwork_image.dart';
import 'equalizer_bars.dart';
import 'heart_button.dart';


class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.index = 0,
    this.trailing,
    this.animate = false,
  });

  final Song song;
  final VoidCallback onTap;
  final int index;
  final Widget? trailing;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final isCurrent =
        context.select<MusicProvider, bool>((m) => m.current?.id == song.id);
    final isPlaying = context.select<MusicProvider, bool>(
        (m) => m.current?.id == song.id && m.showPlaying);
    final enabled = song.hasPreview;
    final dim = enabled ? 1.0 : 0.5;

    Widget tile = Material(
      color: isCurrent ? tint(PulseColors.primary, 0.10) : Colors.transparent,
      borderRadius: BorderRadius.circular(Radii.m),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.m),
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Space.s, vertical: Space.s),
            child: Row(
              children: [
                Opacity(
                  opacity: dim,
                  child: Stack(
                    children: [
                      ArtworkImage(
                        url: song.artworkFor(200),
                        size: 56,
                        radius: Radii.s,
                        cachePx: 168,
                      ),
                      if (isCurrent)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tint(PulseColors.bg, 0.55),
                              borderRadius: BorderRadius.circular(Radii.s),
                            ),
                            child: Center(
                              child: EqualizerBars(
                                active: isPlaying,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: Space.m - 4),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Opacity(
                        opacity: dim,
                        child: Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PulseText.body.copyWith(
                            color: isCurrent
                                ? PulseColors.primary
                                : PulseColors.text,
                          ),
                        ),
                      ),
                      Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PulseText.caption,
                      ),
                      if (!enabled)
                        Text(
                          AppConstants.previewUnavailable,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PulseText.caption
                              .copyWith(color: PulseColors.secondary),
                        ),
                    ],
                  ),
                ),
                trailing ?? FavouriteButton(song: song),
              ],
            ),
          ),
        ),
      ),
    );

    tile = Semantics(
      enabled: enabled,
      label: enabled
          ? '${song.title} by ${song.artist}'
          : '${song.title} by ${song.artist}. ${AppConstants.previewUnavailable}',
      child: tile,
    );

    if (animate) {
      tile = tile
          .animate(delay: Duration(milliseconds: math.min(index, 8) * 50))
          .fadeIn(duration: const Duration(milliseconds: 300))
          .slideY(
            begin: 0.12,
            end: 0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
      child: tile,
    );
  }
}
