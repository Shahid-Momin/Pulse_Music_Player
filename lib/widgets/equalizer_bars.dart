import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class EqualizerBars extends StatefulWidget {
  const EqualizerBars({
    super.key,
    this.active = true,
    this.color = PulseColors.primary,
    this.size = 20,
    this.barCount = 4,
  });

  final bool active;
  final Color color;
  final double size;
  final int barCount;

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant EqualizerBars old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.active && _c.isAnimating) {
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
    final n = widget.barCount;
    final barWidth = widget.size / (n * 1.8);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < n; i++)
                  Container(
                    width: barWidth,
                    height: widget.size *
                        (widget.active
                            ? 0.25 + 0.75 * (0.5 + 0.5 * math.sin(2 * math.pi * (_c.value + i * 0.23)))
                            : 0.3),
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: BorderRadius.circular(barWidth / 2),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
