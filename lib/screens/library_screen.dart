import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/music_provider.dart';
import '../widgets/content_width.dart';
import '../widgets/song_tile.dart';
import '../widgets/state_message.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: SafeArea(
        bottom: false,
        child: ContentWidth(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(Space.m, Space.m, Space.m, Space.s),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Library', style: PulseText.display),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Space.m, vertical: Space.xs),
                child: Container(
                  decoration: BoxDecoration(
                    color: PulseColors.surface,
                    borderRadius: BorderRadius.circular(Radii.m),
                  ),
                  child: TabBar(
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicatorPadding: const EdgeInsets.all(4),
                    indicator: BoxDecoration(
                      color: tint(PulseColors.primary, 0.25),
                      borderRadius: BorderRadius.circular(Radii.s),
                    ),
                    labelColor: PulseColors.primary,
                    unselectedLabelColor: PulseColors.textSecondary,
                    labelStyle: PulseText.body,
                    unselectedLabelStyle: PulseText.body,
                    tabs: const [
                      Tab(height: 48, text: 'Favourites'),
                      Tab(height: 48, text: 'Queue'),
                    ],
                  ),
                ),
              ),
              const Expanded(
                child: TabBarView(
                  children: [_FavouritesTab(), _QueueTab()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavouritesTab extends StatelessWidget {
  const _FavouritesTab();

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final favs = music.favourites;
    if (favs.isEmpty) {
      return const StateMessage(
        icon: Icons.favorite_border_rounded,
        title: 'No favourites yet',
        message: 'Tap the heart on any song to keep it here.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: Space.s, bottom: Space.l),
      itemCount: favs.length,
      itemBuilder: (context, i) {
        final s = favs[i];
        return SongTile(
          key: ValueKey('fav-${s.id}'),
          song: s,
          // Rule 1: the favourites list becomes the queue.
          onTap: () => music.playFromList(favs, s),
        );
      },
    );
  }
}

class _QueueTab extends StatelessWidget {
  const _QueueTab();

  @override
  Widget build(BuildContext context) {
    final music = context.watch<MusicProvider>();
    final cur = music.current;
    final upcoming = music.queue.upcoming;

    if (cur == null && upcoming.isEmpty) {
      return const StateMessage(
        icon: Icons.queue_music_rounded,
        title: 'Your queue is empty',
        message: 'Play a song and it will show up here.',
      );
    }

    final base = music.queue.currentIndex + 1;

    return Column(
      children: [
        if (cur != null) ...[
          const _SectionRow(label: 'Now playing'),
          Dismissible(
            key: ValueKey('current-${cur.id}'),
            direction: DismissDirection.endToStart,
            background: const _DeleteBackground(),
            onDismissed: (_) =>
                music.removeFromQueue(music.queue.currentIndex),
            child: SongTile(song: cur, onTap: music.togglePlay),
          ),
        ],
        _SectionRow(
          label: 'Up next (${upcoming.length})',
          action: TextButton.icon(
            onPressed: upcoming.isEmpty ? null : music.clearUpcoming,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: PulseColors.secondary,
            ),
            icon: const Icon(Icons.clear_all_rounded),
            label: const Text('Clear upcoming'),
          ),
        ),
        Expanded(
          child: upcoming.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(Space.l),
                    child: Text(
                      'Nothing queued after this song.',
                      textAlign: TextAlign.center,
                      style: PulseText.caption,
                    ),
                  ),
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.only(bottom: Space.l),
                  itemCount: upcoming.length,
                  onReorder: music.reorderUpcoming,
                  itemBuilder: (context, i) {
                    final s = upcoming[i];
                    return Dismissible(
                      key: ValueKey('queue-${s.id}'),
                      direction: DismissDirection.endToStart,
                      background: const _DeleteBackground(),
                      onDismissed: (_) => music.removeFromQueue(base + i),
                      child: SongTile(
                        song: s,
                        onTap: () => music.playAt(base + i),
                        trailing: ReorderableDragStartListener(
                          index: i,
                          child: const SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(Icons.drag_handle_rounded,
                                color: PulseColors.textSecondary),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SectionRow extends StatelessWidget {
  const _SectionRow({required this.label, this.action});
  final String label;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.s, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PulseText.caption.copyWith(
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: Space.l),
      margin: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
      decoration: BoxDecoration(
        color: tint(PulseColors.secondary, 0.25),
        borderRadius: BorderRadius.circular(Radii.m),
      ),
      child: const Icon(Icons.delete_outline_rounded,
          color: PulseColors.secondary),
    );
  }
}
