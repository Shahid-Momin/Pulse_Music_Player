import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/greeting.dart';
import '../models/song.dart';
import '../providers/discover_provider.dart';
import '../providers/music_provider.dart';
import '../widgets/album_card.dart';
import '../widgets/content_width.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/song_tile.dart';
import '../widgets/state_message.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(BuildContext context) async {
    final discover = context.read<DiscoverProvider>();
    final messenger = ScaffoldMessenger.of(context);
    await discover.load(refresh: true);
    if (discover.refreshFailed) {
      messenger.showSnackBar(
        SnackBar(content: Text(discover.errorMessage ?? 'Refresh failed.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final discover = context.watch<DiscoverProvider>();
    final music = context.read<MusicProvider>();

    return SafeArea(
      bottom: false,
      child: ContentWidth(
        child: RefreshIndicator(
          color: PulseColors.primary,
          backgroundColor: PulseColors.surfaceHigh,
          onRefresh: () => _refresh(context),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: _Header()),
              ..._body(context, discover, music),
              const SliverToBoxAdapter(child: SizedBox(height: Space.l)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(
      BuildContext context, DiscoverProvider d, MusicProvider music) {
    switch (d.status) {
      case DiscoverStatus.loading:
        return [const SliverToBoxAdapter(child: HomeSkeleton())];
      case DiscoverStatus.error:
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: StateMessage(
              icon: Icons.wifi_off_rounded,
              title: 'Could not load music',
              message: d.errorMessage ?? 'Something went wrong.',
              actionLabel: 'Retry',
              onAction: () => d.load(),
            ),
          ),
        ];
      case DiscoverStatus.empty:
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: StateMessage(
              icon: Icons.library_music_outlined,
              title: 'Nothing to show yet',
              message: 'Pull down to refresh, or try searching for an artist.',
              actionLabel: 'Refresh',
              onAction: () => d.load(refresh: true),
            ),
          ),
        ];
      case DiscoverStatus.ready:
        return [
          if (d.featured.isNotEmpty) ...[
            const SliverToBoxAdapter(child: _SectionTitle('Featured')),
            SliverToBoxAdapter(
              child: _Carousel(songs: d.featured, music: music),
            ),
          ],
          if (d.popular.isNotEmpty) ...[
            const SliverToBoxAdapter(child: _SectionTitle('Popular picks')),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) {
                  final Song s = d.popular[i];
                  return SongTile(
                    key: ValueKey('popular-${s.id}'),
                    song: s,
                    index: i,
                    animate: true,
                    onTap: () => music.playFromList(d.popular, s),
                  );
                },
                childCount: d.popular.length,
              ),
            ),
          ],
        ];
    }
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, Space.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [PulseColors.primary, PulseColors.secondary],
                  ),
                ),
                child: const Icon(Icons.graphic_eq_rounded,
                    size: 18, color: PulseColors.bg),
              ),
              const SizedBox(width: Space.s),
              const Text(
                'PULSE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                  color: PulseColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Text(
            greetingFor(DateTime.now()),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: PulseText.display,
          ),
          const SizedBox(height: Space.xs),
          const Text('Feel every beat.', style: PulseText.caption),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.l, Space.m, Space.s),
      child: Text(text, style: PulseText.title),
    );
  }
}

class _Carousel extends StatelessWidget {
  const _Carousel({required this.songs, required this.music});

  final List<Song> songs;
  final MusicProvider music;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.m),
        itemCount: songs.length,
        separatorBuilder: (_, __) => const SizedBox(width: Space.m),
        itemBuilder: (context, i) {
          final s = songs[i];
          return AlbumCard(
            key: ValueKey('featured-${s.id}'),
            song: s,
            onTap: () => music.playFromList(songs, s),
          );
        },
      ),
    );
  }
}
