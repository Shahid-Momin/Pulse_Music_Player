import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/time_formatter.dart';
import '../logic/playback_queue.dart';
import '../models/song.dart';
import '../providers/music_provider.dart';
import '../widgets/artwork_image.dart';
import '../widgets/heart_button.dart';
import '../widgets/play_pause_button.dart';
import '../widgets/song_tile.dart';

bool _nowPlayingOpen = false;

Future<void> openNowPlaying(BuildContext context) async {
  if (_nowPlayingOpen) return;
  _nowPlayingOpen = true;
  try {
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => const NowPlayingScreen(),
        transitionsBuilder: (_, animation, __, child) {
          final curved =
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      ),
    );
  } finally {
    _nowPlayingOpen = false;
  }
}

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  double _dragDy = 0;
  bool _closing = false;

  void _close() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final song = music.current;

    if (song == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _close();
      });
      return const Scaffold(backgroundColor: PulseColors.bg);
    }

    final accent = PulseColors.accentFor(song.id);

    return Scaffold(
      backgroundColor: PulseColors.bg,
      body: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: accent),
        duration: const Duration(milliseconds: 700),
        builder: (context, color, child) {
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tint(color ?? accent, 0.55),
                  PulseColors.bg,
                ],
                stops: const [0.0, 0.75],
              ),
            ),
            child: child,
          );
        },
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) {
              final landscape = c.maxWidth > c.maxHeight;
              return landscape
                  ? _landscape(c, music, song)
                  : _portrait(c, music, song);
            },
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- layouts
  Widget _portrait(BoxConstraints c, MusicProvider music, Song song) {
    final w = math.min(c.maxWidth, 560.0);
    final art = math.max(160.0, math.min(w - 64, c.maxHeight * 0.40));
    return Center(
      child: SizedBox(
        width: w,
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _dismissArea(
                    child: Column(
                      children: [
                        _topBar(music),
                        const SizedBox(height: Space.m),
                        _vinyl(music, song, art),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  _info(music, song),
                  const SizedBox(height: Space.s),
                  _SeekBar(music: music),
                  const SizedBox(height: Space.s),
                  _controls(music),
                  const SizedBox(height: Space.m),
                  _footer(music),
                  const SizedBox(height: Space.s),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _landscape(BoxConstraints c, MusicProvider music, Song song) {
    final art = math.max(120.0, math.min(c.maxHeight - 32, c.maxWidth * 0.38));
    return Row(
      children: [
        Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Center(child: _vinyl(music, song, art)),
        ),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(right: Space.l),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _topBar(music),
                    _info(music, song),
                    const SizedBox(height: Space.s),
                    _SeekBar(music: music),
                    _controls(music),
                    const SizedBox(height: Space.s),
                    _footer(music),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------- components

  Widget _dismissArea({required Widget child}) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragStart: (_) => _dragDy = 0,
      onVerticalDragUpdate: (d) => _dragDy += d.delta.dy,
      onVerticalDragEnd: (d) {
        if (_dragDy > 60 || (d.primaryVelocity ?? 0) > 350) _close();
        _dragDy = 0;
      },
      onVerticalDragCancel: () => _dragDy = 0,
      child: child,
    );
  }

  Widget _topBar(MusicProvider music) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Close player',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: _close,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              size: 32, color: PulseColors.text),
        ),
        const Expanded(
          child: Text(
            'NOW PLAYING',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: PulseColors.textSecondary,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Open queue',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => _showQueue(context),
          icon: const Icon(Icons.queue_music_rounded,
              color: PulseColors.text),
        ),
      ],
    );
  }

  Widget _vinyl(MusicProvider music, Song song, double size) {
    return GestureDetector(
      // Swipe the record left/right to change song.
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -300) {
          HapticFeedback.selectionClick();
          music.next();
        } else if (v > 300) {
          HapticFeedback.selectionClick();
          music.previous();
        }
      },
      child: Semantics(
        label: 'Album artwork for ${song.title}. Swipe sideways to change song.',
        child: _SpinningVinyl(
          url: song.artworkFor(600),
          playing: music.isPlaying && !music.isLoading,
          size: size,
        ),
      ),
    );
  }

  Widget _info(MusicProvider music, Song song) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: SizedBox(
        key: ValueKey(song.id),
        width: double.infinity,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PulseText.title.copyWith(fontSize: 22),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PulseText.body
                        .copyWith(color: PulseColors.primary),
                  ),
                  if (song.album.isNotEmpty)
                    Text(
                      song.album,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PulseText.caption,
                    ),
                ],
              ),
            ),
            FavouriteButton(song: song, size: 28),
          ],
        ),
      ),
    );
  }

  Widget _controls(MusicProvider music) {
    final repeat = music.repeatMode;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: music.shuffle ? 'Shuffle on' : 'Shuffle off',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              HapticFeedback.selectionClick();
              music.toggleShuffle();
            },
            icon: Icon(
              Icons.shuffle_rounded,
              color: music.shuffle
                  ? PulseColors.primary
                  : PulseColors.textSecondary,
            ),
          ),
          IconButton(
            tooltip: 'Previous',
            constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
            onPressed: () {
              HapticFeedback.selectionClick();
              music.previous();
            },
            icon: const Icon(Icons.skip_previous_rounded,
                size: 36, color: PulseColors.text),
          ),
          PlayPauseButton(
            isPlaying: music.showPlaying,
            loading: music.isLoading,
            onPressed: () {
              HapticFeedback.mediumImpact();
              music.togglePlay();
            },
            size: 72,
            iconSize: 40,
            filled: true,
          ),
          IconButton(
            tooltip: 'Next',
            constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
            onPressed: () {
              HapticFeedback.selectionClick();
              music.next();
            },
            icon: const Icon(Icons.skip_next_rounded,
                size: 36, color: PulseColors.text),
          ),
          IconButton(
            tooltip: switch (repeat) {
              RepeatMode.off => 'Repeat off',
              RepeatMode.all => 'Repeat all',
              RepeatMode.one => 'Repeat one',
            },
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              HapticFeedback.selectionClick();
              music.cycleRepeat();
            },
            icon: Icon(
              repeat == RepeatMode.one
                  ? Icons.repeat_one_rounded
                  : Icons.repeat_rounded,
              color: repeat == RepeatMode.off
                  ? PulseColors.textSecondary
                  : PulseColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(MusicProvider music) {
    final String status;
    final Color statusColor;
    if (music.errorMessage != null) {
      status = music.errorMessage!;
      statusColor = PulseColors.secondary;
    } else if (music.isLoading) {
      status = 'Loading preview...';
      statusColor = PulseColors.textSecondary;
    } else {
      status = '30-second preview';
      statusColor = PulseColors.textSecondary;
    }
    return Column(
      children: [
        Text(
          status,
          textAlign: TextAlign.center,
          style: PulseText.caption.copyWith(color: statusColor),
        ),
        const SizedBox(height: Space.xs),
        const Text(
          AppConstants.attribution,
          textAlign: TextAlign.center,
          style: PulseText.caption,
        ),
      ],
    );
  }

  void _showQueue(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: PulseColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.l)),
      ),
      builder: (sheetContext) {
        final maxH = MediaQuery.sizeOf(sheetContext).height * 0.7;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Consumer<MusicProvider>(
            builder: (context, m, _) {
              final songs = m.queue.songs;
              final start = math.max(0, m.queue.currentIndex);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(Space.m),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Up next', style: PulseText.title),
                    ),
                  ),
                  Flexible(
                    child: songs.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(Space.l),
                            child: Text('The queue is empty.',
                                style: PulseText.caption),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: songs.length - start,
                            itemBuilder: (_, i) {
                              final s = songs[start + i];
                              return SongTile(
                                key: ValueKey('sheet-${s.id}'),
                                song: s,
                                onTap: () => m.playAt(start + i),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------ seek bar
class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.music});
  final MusicProvider music;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _dragMs;

  @override
  Widget build(BuildContext context) {
    final music = widget.music;
    return ValueListenableBuilder<Duration>(
      valueListenable: music.duration,
      builder: (context, dur, _) {
        return ValueListenableBuilder<Duration>(
          valueListenable: music.position,
          builder: (context, pos, _) {
            final maxMs = math.max(1, dur.inMilliseconds).toDouble();
            final posMs = math.max(
                0.0, math.min(_dragMs ?? pos.inMilliseconds.toDouble(), maxMs));
            final shown = Duration(milliseconds: posMs.round());
            return Column(
              children: [
                SizedBox(
                  height: 48,
                  child: SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 4,
                      activeTrackColor: PulseColors.primary,
                      inactiveTrackColor: tint(PulseColors.text, 0.18),
                      thumbColor: PulseColors.text,
                      overlayColor: tint(PulseColors.primary, 0.2),
                      thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 22),
                    ),
                    child: Slider(
                      value: posMs,
                      min: 0,
                      max: maxMs,
                      semanticFormatterCallback: (v) =>
                          'Seek, ${formatDuration(Duration(milliseconds: v.round()))} '
                          'of ${formatDuration(dur)}',
                      onChanged: music.isLoading
                          ? null
                          : (v) => setState(() => _dragMs = v),
                      onChangeEnd: (v) {
                        setState(() => _dragMs = null);
                        music.seek(Duration(milliseconds: v.round()));
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.m),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(formatDuration(shown), style: PulseText.caption),
                      Text(formatDuration(dur), style: PulseText.caption),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// -------------------------------------------------------------------- vinyl
class _SpinningVinyl extends StatefulWidget {
  const _SpinningVinyl({
    required this.url,
    required this.playing,
    required this.size,
  });

  final String? url;
  final bool playing;
  final double size;

  @override
  State<_SpinningVinyl> createState() => _SpinningVinylState();
}

class _SpinningVinylState extends State<_SpinningVinyl>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant _SpinningVinyl old) {
    super.didUpdateWidget(old);
    if (widget.playing && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.playing && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: tint(PulseColors.primary, 0.28),
            blurRadius: 40,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Hero(
        tag: AppConstants.heroTag,
        child: RotationTransition(
          turns: _c,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black,
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: ArtworkImage(
                  key: ValueKey(widget.url),
                  url: widget.url,
                  size: size * 0.94,
                  circle: true,
                  cachePx: 700,
                ),
              ),
              CustomPaint(
                size: Size.square(size),
                painter: _GroovePainter(),
              ),
              Container(
                width: size * 0.14,
                height: size * 0.14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PulseColors.bg,
                  border: Border.all(
                      color: tint(PulseColors.text, 0.25), width: 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroovePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = tint(Colors.black, 0.18);
    for (var f = 0.25; f < 0.46; f += 0.045) {
      canvas.drawCircle(center, size.width * f, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
