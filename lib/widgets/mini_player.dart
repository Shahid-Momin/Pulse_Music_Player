import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/music_provider.dart';
import '../screens/now_playing_screen.dart';
import 'artwork_image.dart';
import 'play_pause_button.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final song = music.current;
    if (song == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.s, Space.s, Space.s, Space.s),
      child: Material(
        color: PulseColors.surfaceHigh,
        borderRadius: BorderRadius.circular(Radii.l),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: true,
              label: 'Open now playing, ${song.title} by ${song.artist}',
              child: InkWell(
                onTap: () => openNowPlaying(context),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      Space.m - 4, Space.s, Space.s, Space.s),
                  child: Row(
                    children: [
                      Hero(
                        tag: AppConstants.heroTag,
                        child: ArtworkImage(
                          url: song.artworkFor(200),
                          size: 44,
                          circle: true,
                          cachePx: 132,
                        ),
                      ),
                      const SizedBox(width: Space.m - 4),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PulseText.body,
                            ),
                            Text(
                              music.errorMessage != null
                                  ? 'Playback problem - tap play to retry'
                                  : song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PulseText.caption.copyWith(
                                color: music.errorMessage != null
                                    ? PulseColors.secondary
                                    : PulseColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PlayPauseButton(
                        isPlaying: music.showPlaying,
                        loading: music.isLoading,
                        onPressed: music.togglePlay,
                        size: 48,
                        iconSize: 28,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _ProgressLine(music: music),
          ],
        ),
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.music});
  final MusicProvider music;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Duration>(
      valueListenable: music.position,
      builder: (context, pos, _) {
        return ValueListenableBuilder<Duration>(
          valueListenable: music.duration,
          builder: (context, dur, _) {
            final total = dur.inMilliseconds;
            final value = total <= 0
                ? 0.0
                : math.max(0.0, math.min(pos.inMilliseconds / total, 1.0));
            return ExcludeSemantics(
              child: LinearProgressIndicator(
                value: value,
                minHeight: 2,
                backgroundColor: PulseColors.divider,
                color: PulseColors.primary,
              ),
            );
          },
        );
      },
    );
  }
}
