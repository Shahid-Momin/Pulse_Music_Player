import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../core/theme/app_theme.dart';

class _Box extends StatelessWidget {
  const _Box({this.width, required this.height, this.radius = Radii.s});
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: PulseColors.surface,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

Widget _shimmer(Widget child) => Shimmer.fromColors(
      baseColor: PulseColors.surface,
      highlightColor: PulseColors.surfaceHigh,
      child: child,
    );

class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
      child: Row(
        children: [
          _Box(width: 56, height: 56),
          SizedBox(width: Space.m - 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Box(height: 16),
                SizedBox(height: Space.s),
                _Box(width: 120, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shimmer placeholder for a list of tracks.
class SongListSkeleton extends StatelessWidget {
  const SongListSkeleton({super.key, this.count = 8});
  final int count;

  @override
  Widget build(BuildContext context) {
    return _shimmer(
      ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        itemBuilder: (_, __) => const _RowSkeleton(),
      ),
    );
  }
}

class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return _shimmer(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(Space.m),
            child: _Box(width: 120, height: 20),
          ),
          SizedBox(
            height: 260,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: Space.m),
              itemCount: 3,
              separatorBuilder: (_, __) => const SizedBox(width: Space.m),
              itemBuilder: (_, __) =>
                  const _Box(width: 200, height: 260, radius: Radii.l),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(Space.m),
            child: _Box(width: 140, height: 20),
          ),
          for (var i = 0; i < 4; i++) const _RowSkeleton(),
        ],
      ),
    );
  }
}
