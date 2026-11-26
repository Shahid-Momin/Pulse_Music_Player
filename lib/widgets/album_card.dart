import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/song.dart';
import '../providers/music_provider.dart';
import 'artwork_image.dart';
import 'equalizer_bars.dart';

class AlbumCard extends StatelessWidget {
  const AlbumCard({
    super.key,
    required this.song,
    required this.onTap,
    this.width = 200,
    this.height = 260,
  });

  final Song song;
  final VoidCallback onTap;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isCurrent =
        context.select<MusicProvider, bool>((m) => m.current?.id == song.id);
    final isPlaying = context.select<MusicProvider, bool>(
        (m) => m.current?.id == song.id && m.showPlaying);
    final enabled = song.hasPreview;

    return Semantics(
      button: true,
      enabled: enabled,
      label: enabled
          ? 'Play ${song.title} by ${song.artist}'
          : '${song.title}. ${AppConstants.previewUnavailable}',
      child: SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.l),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ArtworkImage(url: song.artworkFor(600), cachePx: 600),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.45, 1.0],
                    colors: [Colors.transparent, tint(PulseColors.bg, 0.92)],
                  ),
                ),
              ),
              if (!enabled)
                ColoredBox(color: tint(PulseColors.bg, 0.55)),
              Positioned(
                left: Space.m,
                right: Space.m,
                bottom: Space.m,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: PulseText.body,
                    ),
                    Text(
                      enabled ? song.artist : AppConstants.previewUnavailable,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PulseText.caption.copyWith(
                        color: enabled
                            ? PulseColors.textSecondary
                            : PulseColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCurrent)
                Positioned(
                  top: Space.s + 4,
                  left: Space.s + 4,
                  child: Container(
                    padding: const EdgeInsets.all(Space.s),
                    decoration: BoxDecoration(
                      color: tint(PulseColors.bg, 0.7),
                      borderRadius: BorderRadius.circular(Radii.s),
                    ),
                    child: EqualizerBars(active: isPlaying, size: 18),
                  ),
                ),
              Positioned.fill(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(onTap: enabled ? onTap : null),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
