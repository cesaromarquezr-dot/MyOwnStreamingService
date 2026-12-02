import 'package:material_ui/material_ui.dart';

import 'app_core.dart';
import 'details.dart';
import 'home_browse_experience.dart';
import 'music.dart';
import 'music_catalog_screen.dart';

class FocusGenreResultsScreen extends StatelessWidget {
  const FocusGenreResultsScreen({
    super.key,
    required this.genre,
  });

  final HomeBrowseGenre genre;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(genre.label)),
        body: genre.isMusic
            ? _buildMusicResults(context)
            : _buildVideoResults(context),
      );

  Widget _buildMusicResults(BuildContext context) {
    final store = MusicLibraryStore.instance;
    bool matches(MusicTrack track) =>
        HomeBrowseGenreCatalog.matchesTags(track.allGenreTags, genre.id);
    final owned = store.tracks.where(matches).toList(growable: false);
    final catalog =
        store.catalogTracks.values.where(matches).toList(growable: false);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionTitle('In your library', owned.length),
        if (owned.isEmpty)
          const _EmptyGenreSection(
              message: 'No owned tracks in this genre yet.'),
        ...owned.map((track) => _MusicGenreTile(track: track, owned: true)),
        const SizedBox(height: 16),
        _sectionTitle('Not in your library', catalog.length),
        if (catalog.isEmpty)
          const _EmptyGenreSection(
              message: 'No cached external catalog tracks in this genre yet.'),
        ...catalog.map((track) => _MusicGenreTile(track: track, owned: false)),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              settings: RouteSettings(
                name: '/app/music/catalog/genre/${genre.id}',
              ),
              builder: (_) => MusicCatalogScreen(initialQuery: genre.label),
            ),
          ),
          icon: const Icon(Icons.search_rounded),
          label: Text('Search music catalog for ${genre.label}'),
        ),
      ],
    );
  }

  Widget _buildVideoResults(BuildContext context) {
    final items = AppController.instance.library
        .where((item) =>
            item.isAccessibleTo(AppController.instance.currentProfile) &&
            HomeBrowseGenreCatalog.matches(item, genre.id))
        .toList(growable: false)
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    bool isShow(MediaItem item) {
      final type = item.type.toLowerCase();
      return item.isSeries ||
          type.contains('show') ||
          type.contains('series') ||
          type.contains('tv');
    }

    final movies = items.where((item) => !isShow(item)).toList();
    final shows = items.where(isShow).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionTitle('Movies in your library', movies.length),
        if (movies.isEmpty)
          const _EmptyGenreSection(
              message: 'No matching movies in your library.'),
        ...movies.map((item) => _VideoGenreTile(item: item, genre: genre)),
        const SizedBox(height: 16),
        _sectionTitle('TV shows in your library', shows.length),
        if (shows.isEmpty)
          const _EmptyGenreSection(
              message: 'No matching TV shows in your library.'),
        ...shows.map((item) => _VideoGenreTile(item: item, genre: genre)),
      ],
    );
  }

  Widget _sectionTitle(String title, int count) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          '$title · $count',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
      );
}

class _MusicGenreTile extends StatelessWidget {
  const _MusicGenreTile({required this.track, required this.owned});

  final MusicTrack track;
  final bool owned;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: _GenreArtwork(url: track.artworkUrl, icon: Icons.music_note),
        title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${track.artist}${track.album.isEmpty ? '' : ' · ${track.album}'} · ${owned ? 'In your library' : 'Not in library'}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Icon(
          owned && (track.audioUrl?.trim().isNotEmpty ?? false)
              ? Icons.play_circle_outline_rounded
              : Icons.open_in_new_rounded,
        ),
        onTap: () async {
          if (owned && (track.audioUrl?.trim().isNotEmpty ?? false)) {
            await MusicPlaybackController.instance.play(track);
          } else if (owned) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content:
                    Text('This library item has no playable audio file yet.'),
              ),
            );
          } else {
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => MusicCatalogScreen(initialQuery: track.title),
              ),
            );
          }
        },
      );
}

class _VideoGenreTile extends StatelessWidget {
  const _VideoGenreTile({required this.item, required this.genre});

  final MediaItem item;
  final HomeBrowseGenre genre;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: _GenreArtwork(
          url: item.imageUrl,
          icon: item.isSeries ? Icons.tv_outlined : Icons.movie_outlined,
        ),
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${item.releaseYear ?? ''}${item.genres.isEmpty ? '' : ' · ${item.genres.join(' / ')}'}',
        ),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          settings: RouteSettings(name: '/app/focus-browse/${genre.id}/title'),
          builder: (_) => MediaDetailsScreen(
            media: item,
            wrappedContextType: 'genre',
            wrappedContextId: genre.id,
            wrappedContextTitle: genre.label,
          ),
        )),
      );
}

class _EmptyGenreSection extends StatelessWidget {
  const _EmptyGenreSection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(message, style: const TextStyle(color: Colors.white60)),
      );
}

class _GenreArtwork extends StatelessWidget {
  const _GenreArtwork({required this.url, required this.icon});

  final String? url;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final image = url?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 54,
        height: 54,
        child: image.isEmpty
            ? ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Icon(icon),
              )
            : Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Icon(icon),
                ),
              ),
      ),
    );
  }
}
