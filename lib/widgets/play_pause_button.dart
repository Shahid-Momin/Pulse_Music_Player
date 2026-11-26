import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class PlayPauseButton extends StatefulWidget {
  const PlayPauseButton({
    super.key,
    required this.isPlaying,
    required this.onPressed,
    this.loading = false,
    this.size = 48,
    this.iconSize = 28,
    this.filled = false,
  });

  final bool isPlaying;
  final bool loading;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;
  final bool filled;

  @override
  State<PlayPauseButton> createState() => _PlayPauseButtonState();
}

class _PlayPauseButtonState extends State<PlayPauseButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: widget.isPlaying ? 1 : 0,
  );

  @override
  void didUpdateWidget(covariant PlayPauseButton old) {
    super.didUpdateWidget(old);
    if (widget.isPlaying != old.isPlaying) {
      widget.isPlaying ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = math.max(widget.size, 48.0);
    final fg = widget.filled ? PulseColors.bg : PulseColors.text;
    return Semantics(
      button: true,
      label: widget.isPlaying ? 'Pause' : 'Play',
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: SizedBox(
        width: box,
        height: box,
        child: Center(
          child: Material(
            color: widget.filled ? PulseColors.primary : Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onPressed,
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (widget.loading)
                      SizedBox(
                        width: widget.size - 8,
                        height: widget.size - 8,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: widget.filled
                              ? PulseColors.bg
                              : PulseColors.primary,
                        ),
                      ),
                    AnimatedIcon(
                      icon: AnimatedIcons.play_pause,
                      progress: _c,
                      size: widget.iconSize,
                      color: fg,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
