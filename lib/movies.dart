// FILE: `lib/movies.dart`.
// Purpose: Implements the movies portion of the streaming service.
// This file is part of the documented Flutter/home-server architecture.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_core.dart';
import 'release_order_grouping.dart';
import 'details.dart';
import 'player.dart';
import 'localization.dart';
import 'widgets/like_toggle_button.dart';
import 'widgets/added_by_profile_label.dart';
import 'page_customization_button.dart';
import 'media_metadata_catalog_screen.dart';
import 'catalog_poster_image.dart';
import 'library_view_modes.dart';
import 'page_hero_banner.dart';
import 'country_origin_style.dart';
import 'home_owned_media_showcase.dart' show HomeOwnedMediaFormat;
import 'user_rating_store.dart';
import 'rating_system.dart';
import 'home_streaming_discovery.dart'
    show HomeHeroCarousel, HomeHoverPreviewStore;

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pageController;
  String _searchQuery = '';
  String _sortMode = 'Default';
  bool _prefetchingTmdbRatings = false;
  LibraryViewMode _viewMode = LibraryViewPreferenceStore.get(
    'movies',
    fallback: LibraryViewMode.grid,
  );
  PageHeroSettings _heroSettings = const PageHeroSettings();

  @override

  /// Performs `initState` for this feature. Update this documentation when its contract changes.
  void initState() {
    super.initState();
    UserMediaRatingStore.changes.addListener(_onUserRatingsChanged);
    TmdbMediaRatingStore.revision.addListener(_onTmdbRatingsChanged);
    unawaited(UserMediaRatingStore.initializeForProfile(
      AppController.instance.currentProfile?.id,
    ).then((_) {
      if (mounted) setState(() {});
    }));
    HomeHoverPreviewStore.clearCurrent();

    // Seed browseable catalog examples when Movies/TV is opened directly.
    AppController.instance.ensureDemoPreviewMedia(notify: false);
    PageHeroSettingsStore.revision.addListener(_onHeroSettingsRevision);
    unawaited(_reloadHeroSettings());

    _pageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _pageController.forward();
      }
    });
  }

  void _onUserRatingsChanged() {
    if (mounted) setState(() {});
  }

  void _onTmdbRatingsChanged() {
    if (mounted && _sortMode.contains('Rated') && !_prefetchingTmdbRatings) {
      setState(() {});
    }
  }

  void _changeSortMode(String? value) {
    if (value == null) return;
    setState(() => _sortMode = value);
    if (!value.contains('Rated')) return;
    final items = AppController.instance.library
        .where((media) => media.type.toLowerCase() == 'movie')
        .toList(growable: false);
    _prefetchingTmdbRatings = true;
    unawaited(
        TmdbMediaRatingStore.prefetch(items, isTv: false).whenComplete(() {
      _prefetchingTmdbRatings = false;
      if (mounted && _sortMode.contains('Rated')) setState(() {});
    }));
  }

  Future<void> _reloadHeroSettings() async {
    final settings = await PageHeroSettingsStore.load('movies');
    if (mounted) setState(() => _heroSettings = settings);
  }

  void _onHeroSettingsRevision() => unawaited(_reloadHeroSettings());

  @override

  /// Performs `dispose` for this feature. Update this documentation when its contract changes.
  void dispose() {
    PageHeroSettingsStore.revision.removeListener(_onHeroSettingsRevision);
    UserMediaRatingStore.changes.removeListener(_onUserRatingsChanged);
    TmdbMediaRatingStore.revision.removeListener(_onTmdbRatingsChanged);
    _pageController.dispose();
    super.dispose();
  }

  void _playHeroMedia(MediaItem media) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/app/player'),
        builder: (_) => PlayerScreen(media: media),
      ),
    );
  }

  /// Performs `_openDetails` for this feature. Update this documentation when its contract changes.
  void _openDetails(BuildContext context, MediaItem movie) {
    Navigator.push(
      context,
      PageRouteBuilder(
        settings: const RouteSettings(name: '/app/details'),
        transitionDuration: const Duration(milliseconds: 180),
        reverseTransitionDuration: const Duration(milliseconds: 140),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return MediaDetailsScreen(
            media: movie,
          );
        },
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(
                begin: 0.965,
                end: 1,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    final library = AppController.instance.library;

    final movies = internationalCatalogFirst(library.where(
      (media) => media.type.toLowerCase() == 'movie',
    ));

    final filteredMovies = _searchQuery.trim().isEmpty
        ? List<MediaItem>.from(movies)
        : movies.where((movie) {
            return movie.title
                .toLowerCase()
                .contains(_searchQuery.toLowerCase());
          }).toList();

    _sortMedia(filteredMovies);

    final viewEntries = filteredMovies
        .map((movie) => LibraryViewEntry(
              title: movie.title,
              subtitle: [
                if (movie.releaseYear != null) movie.releaseYear.toString(),
                if (movie.genres.isNotEmpty) movie.genres.take(2).join(' · '),
                mediaCountryOriginLabel(movie),
                movie.type,
                'Format: ${HomeOwnedMediaFormat.forMedia(movie)}',
                if ((movie.addedByProfileName?.trim().isNotEmpty ?? false))
                  'Added by ${movie.addedByProfileName!.trim()}',
                if ((movie.addedByProfileName?.trim().isNotEmpty != true) &&
                    const <String>{
                      'home-server-scanner',
                      'import/rip',
                      'disc_ingestion_center',
                      'approved-arm-import',
                      'arm-import'
                    }.contains(movie.addedSource.trim().toLowerCase()))
                  'Added by unknown profile',
              ].where((part) => part.trim().isNotEmpty).join(' · '),
              subtitleBuilder: (context) => Wrap(
                spacing: 5,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (movie.releaseYear != null)
                    Text('${movie.releaseYear}',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 11)),
                  if (movie.genres.isNotEmpty)
                    Text(movie.genres.take(2).join(' · '),
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 11)),
                  CountryOriginInline(media: movie, fontSize: 10.5),
                  Text(
                    'Format: ${HomeOwnedMediaFormat.forMedia(movie)}',
                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                  TmdbMediaRatingBadge(
                    title: movie.title,
                    isTv: false,
                    year: movie.releaseYear,
                  ),
                  AddedByProfileLabel.forMedia(movie),
                  if (UserMediaRatingStore.scorePercentFor(
                          AppController.instance.currentProfile?.id,
                          movie.id) !=
                      null)
                    UserScoreBadge(
                      score: UserMediaRatingStore.scoreFor(
                          AppController.instance.currentProfile?.id, movie.id),
                      palette: UserMediaRatingStore.paletteFor(
                          AppController.instance.currentProfile?.id),
                    ),
                ],
              ),
              year: movie.releaseYear,
              artworkBuilder: (context, fit) =>
                  CatalogPosterImage(media: movie, fit: fit),
              fallbackIcon: Icons.movie_outlined,
              onTap: () => _openDetails(context, movie),
              onHover: (hovering) {
                if (_searchQuery.trim().isNotEmpty || !_heroSettings.enabled) {
                  return;
                }
                if (hovering) {
                  HomeHoverPreviewStore.show(movie);
                } else {
                  HomeHoverPreviewStore.clear(movie.id);
                }
              },
            ))
        .toList(growable: false);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          const _MoviesBackground(),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final showHero = _searchQuery.trim().isEmpty &&
                    _heroSettings.enabled &&
                    filteredMovies.isNotEmpty;
                final heroPaneHeight = constraints.maxHeight * 0.54;
                const topBarHeight = 88.0;
                final topBar = SizedBox(
                  height: topBarHeight,
                  child: _buildTopBar(context, movies.length),
                );

                return Column(
                  children: [
                    if (showHero)
                      SizedBox(
                        height: heroPaneHeight,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            HomeHeroCarousel(
                              items: filteredMovies,
                              settingsKey: 'movies',
                              height: heroPaneHeight,
                              pageIndicatorTop: topBarHeight + 8,
                              edgeToEdge: true,
                              onOpen: (media) => _openDetails(context, media),
                              onPlay: _playHeroMedia,
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: topBarHeight,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xB8000000),
                                      Colors.transparent
                                    ],
                                  ),
                                ),
                                child: _buildTopBar(context, movies.length),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      topBar,
                    Expanded(
                      child: CustomScrollView(
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          if (_searchQuery.trim().isNotEmpty)
                            SliverToBoxAdapter(
                              child: _buildSearchSummary(filteredMovies.length),
                            ),
                          if (filteredMovies.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: _buildEmptyState(
                                isSearching: _searchQuery.trim().isNotEmpty,
                              ),
                            )
                          else ...[
                            if (_searchQuery.trim().isEmpty)
                              SliverToBoxAdapter(
                                child: _buildSectionHeader(
                                  title: tr('Your Movies'),
                                  subtitle: '${filteredMovies.length} titles',
                                ),
                              ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: LibraryViewModePicker(
                                  scope: 'movies',
                                  value: _viewMode,
                                  onChanged: (mode) =>
                                      setState(() => _viewMode = mode),
                                  compact: true,
                                ),
                              ),
                            ),
                            if (_viewMode != LibraryViewMode.grid)
                              SliverToBoxAdapter(
                                child: LibraryCollectionView(
                                  entries: viewEntries,
                                  mode: _viewMode,
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 4, 20, 42),
                                ),
                              )
                            else
                              SliverPadding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 4, 20, 42),
                                sliver: SliverGrid(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final movie = filteredMovies[index];
                                      return _MovieCard(
                                        movie: movie,
                                        index: index,
                                        animation: _pageController,
                                        enableHomePreview:
                                            _searchQuery.trim().isEmpty &&
                                                _heroSettings.enabled,
                                        onTap: () =>
                                            _openDetails(context, movie),
                                      );
                                    },
                                    childCount: filteredMovies.length,
                                  ),
                                  gridDelegate:
                                      const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 235,
                                    mainAxisExtent: 370,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 22,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Sorts the visible movie list without changing the underlying library order.
  void _sortMedia(List<MediaItem> items) {
    switch (_sortMode) {
      case 'A-Z':
        items.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case 'Z-A':
        items.sort(
            (a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
        break;
      case 'Oldest to Newest':
        items.sort((a, b) => ReleaseOrderGrouping.compareMediaByReleaseDate(
            a, b,
            newestFirst: false));
        break;
      case 'Newest to Oldest':
        items.sort((a, b) => ReleaseOrderGrouping.compareMediaByReleaseDate(
            a, b,
            newestFirst: true));
        break;
      case 'Countries A-Z':
        items.sort((a, b) {
          final aCountry = (a.countryOfOrigin ?? '').trim().toLowerCase();
          final bCountry = (b.countryOfOrigin ?? '').trim().toLowerCase();
          if (aCountry.isEmpty || bCountry.isEmpty) {
            if (aCountry.isEmpty && bCountry.isEmpty) {
              return a.title.toLowerCase().compareTo(b.title.toLowerCase());
            }
            return aCountry.isEmpty ? 1 : -1;
          }
          final byCountry = aCountry.compareTo(bCountry);
          return byCountry != 0
              ? byCountry
              : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        break;
      case 'Countries Z-A':
        items.sort((a, b) {
          final aCountry = (a.countryOfOrigin ?? '').trim().toLowerCase();
          final bCountry = (b.countryOfOrigin ?? '').trim().toLowerCase();
          if (aCountry.isEmpty || bCountry.isEmpty) {
            if (aCountry.isEmpty && bCountry.isEmpty) {
              return a.title.toLowerCase().compareTo(b.title.toLowerCase());
            }
            return aCountry.isEmpty ? 1 : -1;
          }
          final byCountry = bCountry.compareTo(aCountry);
          return byCountry != 0
              ? byCountry
              : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        break;
      case 'Top Rated':
      case 'Lowest Rated':
        final lowestFirst = _sortMode == 'Lowest Rated';
        items.sort((a, b) {
          final scoreA = TmdbMediaRatingStore.scoreFor(
            title: a.title,
            isTv: false,
            year: a.releaseYear,
          );
          final scoreB = TmdbMediaRatingStore.scoreFor(
            title: b.title,
            isTv: false,
            year: b.releaseYear,
          );
          if (scoreA == null && scoreB == null) {
            return a.title.toLowerCase().compareTo(b.title.toLowerCase());
          }
          if (scoreA == null) return 1;
          if (scoreB == null) return -1;
          final scoreOrder =
              lowestFirst ? scoreA.compareTo(scoreB) : scoreB.compareTo(scoreA);
          return scoreOrder != 0
              ? scoreOrder
              : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        break;
      default:
        final prioritized = internationalCatalogFirst(items);
        items
          ..clear()
          ..addAll(prioritized);
        break;
    }
  }

  /// Displays the movie organization dropdown.
  Widget _sortDropdown() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _sortMode,
            dropdownColor: const Color(0xFF151515),
            icon: const Icon(Icons.unfold_more_rounded,
                color: Colors.white70, size: 18),
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
            items: const [
              DropdownMenuItem(
                  value: 'Default', child: UniversalText('Default')),
              DropdownMenuItem(
                  value: 'A-Z', child: UniversalText('Titles A-Z')),
              DropdownMenuItem(
                  value: 'Z-A', child: UniversalText('Titles Z-A')),
              DropdownMenuItem(
                  value: 'Countries A-Z',
                  child: UniversalText('Countries A-Z')),
              DropdownMenuItem(
                  value: 'Countries Z-A',
                  child: UniversalText('Countries Z-A')),
              DropdownMenuItem(
                  value: 'Oldest to Newest',
                  child: UniversalText('Oldest to Newest')),
              DropdownMenuItem(
                  value: 'Newest to Oldest',
                  child: UniversalText('Newest to Oldest')),
              DropdownMenuItem(
                  value: 'Top Rated', child: UniversalText('Top Rated (TMDB)')),
              DropdownMenuItem(
                  value: 'Lowest Rated',
                  child: UniversalText('Lowest Rated (TMDB)')),
            ],
            onChanged: _changeSortMode,
          ),
        ),
        IconButton(
          tooltip: 'Customize personal rating colors',
          icon: const Icon(Icons.palette_outlined, size: 18),
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => const RatingColorSettingsScreen(),
            ),
          ),
        ),
      ],
    );
  }
  // ============================================================
  // TOP BAR
  // ============================================================

  /// Performs `_buildTopBar` for this feature. Update this documentation when its contract changes.
  Widget _buildTopBar(
    BuildContext context,
    int movieCount,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20,
        6,
        20,
        6,
      ),
      child: Row(
        children: [
          _GlassIconButton(
            icon: Icons.arrow_back_rounded,
            onPressed: () {
              Navigator.of(context).maybePop();
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 9,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const UniversalText(
                      'Movies',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 29,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.9,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: UniversalText(
                        '$movieCount',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  movieCount == 0
                      ? 'Build your movie collection'
                      : 'Your cinematic collection',
                  style: TextStyle(
                    color: Colors.white.withValues(
                      alpha: 0.4,
                    ),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          _GlassIconButton(
            icon: Icons.cloud_sync_rounded,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const MediaMetadataCatalogScreen(initialType: 'movie'),
              ),
            ),
          ),
          _GlassIconButton(
            icon: _searchQuery.isEmpty
                ? Icons.search_rounded
                : Icons.close_rounded,
            onPressed: () {
              if (_searchQuery.isNotEmpty) {
                setState(() {
                  _searchQuery = '';
                });
                return;
              }

              _showSearch(context);
            },
          ),
          const PageCustomizeButton(pageId: 'movies'),
        ],
      ),
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  /// Performs `_showSearch` for this feature. Update this documentation when its contract changes.
  void _showSearch(BuildContext context) {
    final controller = TextEditingController(
      text: _searchQuery,
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              20,
              12,
              20,
              20,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF151515),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: 0.08,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: 0.18,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: UniversalText(
                      'Search movies',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: tr('Search your movie library...'),
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(
                          alpha: 0.32,
                        ),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: Colors.white.withValues(
                          alpha: 0.5,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(
                        alpha: 0.055,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(
                            alpha: 0.14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const UniversalText(
                        'Done',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // SEARCH SUMMARY
  // ============================================================

  /// Performs `_buildSearchSummary` for this feature. Update this documentation when its contract changes.
  Widget _buildSearchSummary(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20,
        4,
        20,
        10,
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: 15,
            color: Colors.white.withValues(
              alpha: 0.4,
            ),
          ),
          const SizedBox(width: 7),
          UniversalText(
            '$count ${count == 1 ? 'result' : 'results'}',
            style: TextStyle(
              color: Colors.white.withValues(
                alpha: 0.45,
              ),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION HEADER
  // ============================================================

  /// Performs `_buildSectionHeader` for this feature. Update this documentation when its contract changes.
  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20,
        3,
        20,
        11,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(
                      alpha: 0.35,
                    ),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (_searchQuery.trim().isEmpty) ...[
            _sortDropdown(),
            const SizedBox(width: 4),
          ],
          Icon(
            Icons.movie_filter_outlined,
            size: 18,
            color: Colors.white.withValues(
              alpha: 0.25,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  /// Performs `_buildEmptyState` for this feature. Update this documentation when its contract changes.
  Widget _buildEmptyState({
    required bool isSearching,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 32,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: Colors.white.withValues(
                  alpha: 0.045,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
              child: Icon(
                isSearching ? Icons.search_off_rounded : Icons.movie_outlined,
                size: 44,
                color: Colors.white.withValues(
                  alpha: 0.48,
                ),
              ),
            ),
            const SizedBox(height: 26),
            Text(
              isSearching ? 'No movies found' : 'Your movie library is empty',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isSearching
                  ? 'Try a different title or clear your search.'
                  : 'Use "Add Movie or Show" to import a movie '
                      'into your library.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(
                  alpha: 0.42,
                ),
                fontSize: 13,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// MOVIE CARD
// ============================================================

class _MovieCard extends StatefulWidget {
  final MediaItem movie;
  final int index;
  final Animation<double> animation;
  final bool enableHomePreview;
  final VoidCallback onTap;

  const _MovieCard({
    required this.movie,
    required this.index,
    required this.animation,
    required this.enableHomePreview,
    required this.onTap,
  });

  @override
  State<_MovieCard> createState() => _MovieCardState();
}

class _MovieCardState extends State<_MovieCard> {
  bool hovering = false;
  bool pressed = false;

  @override
  void dispose() {
    if (hovering && widget.enableHomePreview) {
      HomeHoverPreviewStore.clear(widget.movie.id);
    }
    super.dispose();
  }

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    final movie = widget.movie;

    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, child) {
        final delayedStart = (widget.index * 0.045).clamp(0.0, 0.65);

        final raw =
            ((widget.animation.value - delayedStart) / (1 - delayedStart))
                .clamp(0.0, 1.0);

        final entrance = Curves.easeOutCubic.transform(raw);

        return Opacity(
          opacity: entrance,
          child: Transform.translate(
            offset: Offset(
              0,
              22 * (1 - entrance),
            ),
            child: child,
          ),
        );
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          if (widget.enableHomePreview) HomeHoverPreviewStore.show(movie);
          setState(() {
            hovering = true;
          });
        },
        onExit: (_) {
          if (widget.enableHomePreview) HomeHoverPreviewStore.clear(movie.id);
          setState(() {
            hovering = false;
          });
        },
        child: GestureDetector(
          onTapDown: (_) {
            setState(() {
              pressed = true;
            });
          },
          onTapCancel: () {
            setState(() {
              pressed = false;
            });
          },
          onTap: () {
            setState(() {
              pressed = false;
            });

            widget.onTap();
          },
          child: AnimatedScale(
            scale: pressed
                ? 0.965
                : hovering
                    ? 1.025
                    : 1,
            duration: const Duration(
              milliseconds: 180,
            ),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(
                milliseconds: 220,
              ),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: const Color(0xFF101010),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: hovering
                      ? Colors.white.withValues(
                          alpha: 0.18,
                        )
                      : Colors.white.withValues(
                          alpha: 0.065,
                        ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: hovering ? 0.48 : 0.25,
                    ),
                    blurRadius: hovering ? 28 : 12,
                    offset: Offset(
                      0,
                      hovering ? 14 : 7,
                    ),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CatalogPosterImage(
                          media: movie,
                          fit: BoxFit.cover,
                          placeholder: _ArtworkFallback(title: movie.title),
                          errorPlaceholder:
                              _ArtworkFallback(title: movie.title),
                        ),

                        // Artwork gradient.
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: 125,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(
                                      alpha: 0.94,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Hover dim.
                        AnimatedOpacity(
                          opacity: hovering ? 1 : 0,
                          duration: const Duration(
                            milliseconds: 180,
                          ),
                          child: Container(
                            color: Colors.black.withValues(
                              alpha: 0.24,
                            ),
                          ),
                        ),

                        // Play button.
                        Center(
                          child: AnimatedScale(
                            scale: hovering ? 1 : 0.72,
                            duration: const Duration(
                              milliseconds: 240,
                            ),
                            curve: Curves.easeOutBack,
                            child: AnimatedOpacity(
                              opacity: hovering ? 1 : 0,
                              duration: const Duration(
                                milliseconds: 170,
                              ),
                              child: Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.4,
                                      ),
                                      blurRadius: 22,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.black,
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Favorite / like button.
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.52),
                              shape: BoxShape.circle,
                            ),
                            child: LikeToggleButton(
                              liked: AppController.instance.isLiked(movie.id),
                              compact: true,
                              onPressed: () {
                                setState(() {
                                  if (AppController.instance
                                      .isLiked(movie.id)) {
                                    AppController.instance
                                        .clearReaction(movie.id);
                                  } else {
                                    AppController.instance.likeMedia(movie);
                                  }
                                });
                              },
                            ),
                          ),
                        ),

                        // Movie badge.
                        Positioned(
                          top: 11,
                          left: 11,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(
                                alpha: 0.58,
                              ),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: 0.1,
                                ),
                              ),
                            ),
                            child: const UniversalText(
                              'MOVIE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),

                        if (movie.releaseYear != null)
                          Positioned(
                            top: 11,
                            right: 11,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(
                                  alpha: 0.55,
                                ),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: UniversalText(
                                '${movie.releaseYear}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Card information.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      13,
                      11,
                      10,
                      13,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                movie.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              if (movie.releaseYear != null)
                                Text('${movie.releaseYear}',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.48),
                                      fontSize: 10.5,
                                    )),
                              Text(
                                'Format: ${HomeOwnedMediaFormat.forMedia(movie)}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              TmdbMediaRatingBadge(
                                title: movie.title,
                                isTv: false,
                                year: movie.releaseYear,
                              ),
                              if (UserMediaRatingStore.scorePercentFor(
                                      AppController.instance.currentProfile?.id,
                                      movie.id) !=
                                  null) ...[
                                const SizedBox(height: 5),
                                UserScoreBadge(
                                  score: UserMediaRatingStore.scoreFor(
                                      AppController.instance.currentProfile?.id,
                                      movie.id),
                                  palette: UserMediaRatingStore.paletteFor(
                                    AppController.instance.currentProfile?.id,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              CountryOriginInline(media: movie, fontSize: 10.5),
                              const SizedBox(height: 3),
                              AddedByProfileLabel.forMedia(movie,
                                  compact: true),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedContainer(
                          duration: const Duration(
                            milliseconds: 180,
                          ),
                          width: 35,
                          height: 35,
                          decoration: BoxDecoration(
                            color: hovering
                                ? Colors.white.withValues(
                                    alpha: 0.12,
                                  )
                                : Colors.white.withValues(
                                    alpha: 0.055,
                                  ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white.withValues(
                              alpha: hovering ? 0.95 : 0.65,
                            ),
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ARTWORK FALLBACK
// ============================================================

class _ArtworkFallback extends StatelessWidget {
  final String title;

  const _ArtworkFallback({
    required this.title,
  });

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF292929),
            Color(0xFF0B0B0B),
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -40,
            right: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(
                  alpha: 0.035,
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.movie_rounded,
                    size: 50,
                    color: Colors.white.withValues(
                      alpha: 0.18,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(
                        alpha: 0.32,
                      ),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// BACKGROUND
// ============================================================

class _MoviesBackground extends StatelessWidget {
  const _MoviesBackground();

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -210,
            left: -140,
            child: Container(
              width: 500,
              height: 500,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(
                  alpha: 0.032,
                ),
              ),
            ),
          ),
          Positioned(
            top: 360,
            right: -260,
            child: Container(
              width: 560,
              height: 560,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(
                  alpha: 0.016,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -300,
            left: -230,
            child: Container(
              width: 520,
              height: 520,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(
                  alpha: 0.012,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// GLASS BUTTON
// ============================================================

class _GlassIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _GlassIconButton({
    required this.icon,
    required this.onPressed,
  });

  @override
  State<_GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<_GlassIconButton> {
  bool hovering = false;
  bool pressed = false;

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() {
          hovering = true;
        });
      },
      onExit: (_) {
        setState(() {
          hovering = false;
        });
      },
      child: GestureDetector(
        onTapDown: (_) {
          setState(() {
            pressed = true;
          });
        },
        onTapCancel: () {
          setState(() {
            pressed = false;
          });
        },
        onTap: () {
          setState(() {
            pressed = false;
          });
          widget.onPressed();
        },
        child: AnimatedScale(
          scale: pressed
              ? 0.92
              : hovering
                  ? 1.04
                  : 1,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: hovering
                  ? Colors.white.withValues(
                      alpha: 0.09,
                    )
                  : Colors.white.withValues(
                      alpha: 0.055,
                    ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: hovering
                    ? Colors.white.withValues(
                        alpha: 0.14,
                      )
                    : Colors.white.withValues(
                        alpha: 0.07,
                      ),
              ),
            ),
            child: Icon(
              widget.icon,
              color: Colors.white.withValues(
                alpha: hovering ? 0.95 : 0.78,
              ),
              size: 21,
            ),
          ),
        ),
      ),
    );
  }
}
