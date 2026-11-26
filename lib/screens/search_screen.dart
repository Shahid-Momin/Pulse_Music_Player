import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/music_provider.dart';
import '../providers/search_provider.dart';
import '../widgets/content_width.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/song_tile.dart';
import '../widgets/state_message.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _runRecent(SearchProvider search, String term) {
    _controller.text = term;
    _controller.selection = TextSelection.collapsed(offset: term.length);
    _focus.unfocus();
    search.searchNow(term);
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProvider>();

    return SafeArea(
      bottom: false,
      child: ContentWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Space.m, Space.m, Space.m, Space.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Search', style: PulseText.display),
                  const SizedBox(height: Space.m),
                  _field(search),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: KeyedSubtree(
                  key: ValueKey(search.status),
                  child: _body(context, search),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(SearchProvider search) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      textInputAction: TextInputAction.search,
      style: PulseText.body,
      cursorColor: PulseColors.primary,
      onChanged: (v) {
        search.onQueryChanged(v);
        setState(() {}); // refresh the clear button
      },
      onSubmitted: (v) => search.searchNow(v),
      decoration: InputDecoration(
        hintText: 'Songs, artists, albums',
        hintStyle: PulseText.body.copyWith(color: PulseColors.textSecondary),
        filled: true,
        fillColor: PulseColors.surface,
        constraints: const BoxConstraints(minHeight: 52),
        prefixIcon: const Icon(Icons.search_rounded,
            color: PulseColors.textSecondary),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                constraints:
                    const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.close_rounded,
                    color: PulseColors.textSecondary),
                onPressed: () {
                  _controller.clear();
                  search.onQueryChanged('');
                  setState(() {});
                },
              ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.m),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.m),
          borderSide: const BorderSide(color: PulseColors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, SearchProvider search) {
    switch (search.status) {
      case SearchStatus.idle:
        return _idle(search);
      case SearchStatus.loading:
        return const SongListSkeleton();
      case SearchStatus.empty:
        return StateMessage(
          icon: Icons.search_off_rounded,
          title: 'No songs found',
          message: 'Nothing matched "${search.query}". Try another spelling '
              'or a different artist.',
        );
      case SearchStatus.error:
        return StateMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Search failed',
          message: search.errorMessage ?? 'Something went wrong.',
          actionLabel: 'Retry',
          onAction: search.retry,
        );
      case SearchStatus.results:
        final music = context.read<MusicProvider>();
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: Space.l),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: search.results.length,
          itemBuilder: (context, i) {
            final s = search.results[i];
            return SongTile(
              key: ValueKey('result-${s.id}'),
              song: s,
              index: i,
              animate: true,
              onTap: () {
                search.rememberCurrentQuery();
                music.playFromList(search.results, s);
              },
            );
          },
        );
    }
  }

  Widget _idle(SearchProvider search) {
    if (search.recents.isEmpty) {
      return const StateMessage(
        icon: Icons.graphic_eq_rounded,
        title: 'Find your next favourite',
        message: 'Search millions of songs and play 30-second previews.',
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: Space.l),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.xs),
          child: Text('Recent searches', style: PulseText.title),
        ),
        for (final term in search.recents)
          InkWell(
            key: ValueKey('recent-$term'),
            onTap: () => _runRecent(search, term),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.only(left: Space.m),
                child: Row(
                  children: [
                    const Icon(Icons.history_rounded,
                        color: PulseColors.textSecondary),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Text(
                        term,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PulseText.body,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove $term from recent searches',
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      icon: const Icon(Icons.close_rounded,
                          size: 20, color: PulseColors.textSecondary),
                      onPressed: () => search.removeRecent(term),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
