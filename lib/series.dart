// FILE: `lib/series.dart`.
// Purpose: Implements the series portion of the streaming service.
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

class SeriesScreen extends StatefulWidget {
  const SeriesScreen({super.key});

  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;

  String _searchQuery = '';
  String _sortMode = 'Default';
  bool _prefetchingTmdbRatings = false;
  LibraryViewMode _viewMode = LibraryViewPreferenceStore.get(
    'shows',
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

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );

    _animationController.forward();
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
        .where((media) => media.isSeries)
        .toList(growable: false);
    _prefetchingTmdbRatings = true;
    unawaited(TmdbMediaRatingStore.prefetch(items, isTv: true).whenComplete(() {
      _prefetchingTmdbRatings = false;
      if (mounted && _sortMode.contains('Rated')) setState(() {});
    }));
  }

  Future<void> _reloadHeroSettings() async {
    final settings = await PageHeroSettingsStore.load('series');
    if (mounted) setState(() => _heroSettings = settings);
  }

  void _onHeroSettingsRevision() => unawaited(_reloadHeroSettings());

  @override

  /// Performs `dispose` for this feature. Update this documentation when its contract changes.
  void dispose() {
    PageHeroSettingsStore.revision.removeListener(_onHeroSettingsRevision);
    UserMediaRatingStore.changes.removeListener(_onUserRatingsChanged);
    TmdbMediaRatingStore.revision.removeListener(_onTmdbRatingsChanged);
    _animationController.dispose();
    super.dispose();
  }

  /// Performs `_getShows` for this feature. Update this documentation when its contract changes.
  List<MediaItem> _getShows() {
    final library = AppController.instance.library;

    // Use the shared type classifier so TV, TV Show, TV_Show, TV Series,
    // and other supported series aliases all follow the same rating path.
    final shows = library.where((media) => media.isSeries).toList();

    final result = _searchQuery.trim().isEmpty
        ? List<MediaItem>.from(shows)
        : shows.where((show) {
            return show.title
                .toLowerCase()
                .contains(_searchQuery.trim().toLowerCase());
          }).toList();

    _sortMedia(result);
    return result;
  }

  /// Sorts the visible TV-show list without changing the underlying library order.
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
            isTv: true,
            year: a.seriesStartYear ?? a.releaseYear,
          );
          final scoreB = TmdbMediaRatingStore.scoreFor(
            title: b.title,
            isTv: true,
            year: b.seriesStartYear ?? b.releaseYear,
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

  /// Displays the TV-show organization dropdown.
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

  /// Performs `_openSearch` for this feature. Update this documentation when its contract changes.
  void _openSearch() {
    final controller = TextEditingController(text: _searchQuery);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            decoration: const BoxDecoration(
              color: Color(0xFF111111),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: UniversalText(
                        'Search TV Shows',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  style: const TextStyle(
                    color: Colors.white,
                  ),
                  cursorColor: Colors.white,
                  decoration: InputDecoration(
                    hintText: tr('Search your shows...'),
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Colors.white54,
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.07),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                  ),
                  onSubmitted: (value) {
                    setState(() {
                      _searchQuery = value;
                    });

                    Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _searchQuery = controller.text;
                      });

                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const UniversalText(
                      'Search',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ).whenComplete(controller.dispose);
  }

  void _playHeroMedia(MediaItem media) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/app/player'),
        builder: (_) => PlayerScreen(media: media),
      ),
    );
  }

  /// Performs `_openShow` for this feature. Update this documentation when its contract changes.
  void _openShow(MediaItem show) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (
          context,
          animation,
          secondaryAnimation,
        ) {
          return MediaDetailsScreen(
            media: show,
          );
        },
        transitionsBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
        ) {
          final curvedAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );

          return FadeTransition(
            opacity: curvedAnimation,
            child: ScaleTransition(
              scale: Tween<double>(
                begin: 0.96,
                end: 1.0,
              ).animate(curvedAnimation),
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
    final shows = _getShows();

    // Keep every show available in the lower scroll pane. The hero is a live
    // preview, not a replacement for the first library item.
    final remainingShows = shows;
    final showHero = _searchQuery.trim().isEmpty &&
        _heroSettings.enabled &&
        shows.isNotEmpty;
    final viewEntries = remainingShows
        .map((show) => LibraryViewEntry(
              title: show.title,
              subtitle: [
                if (show.seriesStartYear != null || show.releaseYear != null)
                  (show.seriesStartYear ?? show.releaseYear).toString(),
                if (show.genres.isNotEmpty) show.genres.take(2).join(' · '),
                mediaCountryOriginLabel(show),
                show.type,
                'Format: ${HomeOwnedMediaFormat.forMedia(show)}',
                if ((show.addedByProfileName?.trim().isNotEmpty ?? false))
                  'Added by ${show.addedByProfileName!.trim()}',
                if ((show.addedByProfileName?.trim().isNotEmpty != true) &&
                    const <String>{
                      'home-server-scanner',
                      'import/rip',
                      'disc_ingestion_center',
                      'approved-arm-import',
                      'arm-import'
                    }.contains(show.addedSource.trim().toLowerCase()))
                  'Added by unknown profile',
              ].where((part) => part.trim().isNotEmpty).join(' · '),
              subtitleBuilder: (context) => Wrap(
                spacing: 5,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (show.seriesStartYear != null || show.releaseYear != null)
                    Text((show.seriesStartYear ?? show.releaseYear).toString(),
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 11)),
                  CountryOriginInline(media: show, fontSize: 10.5),
                  Text(
                    'Format: ${HomeOwnedMediaFormat.forMedia(show)}',
                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                  TmdbMediaRatingBadge(
                    title: show.title,
                    isTv: true,
                    year: show.seriesStartYear ?? show.releaseYear,
                  ),
                  AddedByProfileLabel.forMedia(show),
                  if (UserMediaRatingStore.scorePercentFor(
                          AppController.instance.currentProfile?.id, show.id) !=
                      null)
                    UserScoreBadge(
                      score: UserMediaRatingStore.scoreFor(
                          AppController.instance.currentProfile?.id, show.id),
                      palette: UserMediaRatingStore.paletteFor(
                          AppController.instance.currentProfile?.id),
                    ),
                ],
              ),
              year: show.seriesStartYear ?? show.releaseYear,
              artworkBuilder: (context, fit) =>
                  CatalogPosterImage(media: show, fit: fit),
              fallbackIcon: Icons.live_tv_outlined,
              onTap: () => _openShow(show),
              onHover: (hovering) {
                if (_searchQuery.trim().isNotEmpty || !_heroSettings.enabled) {
                  return;
                }
                if (hovering) {
                  HomeHoverPreviewStore.show(show);
                } else {
                  HomeHoverPreviewStore.clear(show.id);
                }
              },
            ))
        .toList(growable: false);

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        toolbarHeight: 64,
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: _GlassIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
        titleSpacing: 20,
        title: const UniversalText(
          'TV Shows',
          style: TextStyle(
            color: Colors.white,
            fontSize: 25,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Search TMDB movies, shows, and people',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const MediaMetadataCatalogScreen(initialType: 'tv'),
              ),
            ),
            icon: const Icon(Icons.cloud_sync_rounded),
          ),
          const PageCustomizeButton(pageId: 'series'),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: _GlassIconButton(
              icon: Icons.search_rounded,
              onTap: _openSearch,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const _CinematicBackground(),
          SafeArea(
            top: !showHero,
            child: shows.isEmpty
                ? const _EmptyState()
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final heroPaneHeight = constraints.maxHeight * 0.54;

                      return Column(
                        children: [
                          if (showHero)
                            HomeHeroCarousel(
                              items: shows,
                              settingsKey: 'series',
                              height: heroPaneHeight,
                              pageIndicatorTop: 76,
                              edgeToEdge: true,
                              onOpen: _openShow,
                              onPlay: _playHeroMedia,
                            ),
                          Expanded(
                            child: CustomScrollView(
                              physics: const BouncingScrollPhysics(),
                              slivers: [
                                if (_viewMode == LibraryViewMode.grid &&
                                    _searchQuery.trim().isEmpty &&
                                    shows.any(
                                        (show) => show.tvIntros.isNotEmpty))
                                  SliverToBoxAdapter(
                                    child: _TvIntrosSection(
                                      shows: shows
                                          .where((show) =>
                                              show.tvIntros.isNotEmpty)
                                          .toList(),
                                      onTap: _openShow,
                                    ),
                                  ),
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        18, 0, 18, 16),
                                    child: Row(
                                      children: [
                                        const Expanded(
                                          child: UniversalText(
                                            'Your TV Shows',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 21,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                        ),
                                        _sortDropdown(),
                                        const SizedBox(width: 8),
                                        UniversalText(
                                          _searchQuery.trim().isNotEmpty
                                              ? '${shows.length} result${shows.length == 1 ? '' : 's'}'
                                              : '${shows.length} show${shows.length == 1 ? '' : 's'}',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.48),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (_searchQuery.trim().isNotEmpty)
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          18, 0, 18, 12),
                                      child: Text(
                                        'Search results for “${_searchQuery.trim()}”',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 18),
                                    child: LibraryViewModePicker(
                                      scope: 'shows',
                                      value: _viewMode,
                                      onChanged: (mode) =>
                                          setState(() => _viewMode = mode),
                                      compact: true,
                                    ),
                                  ),
                                ),
                                if (remainingShows.isEmpty &&
                                    _searchQuery.trim().isNotEmpty)
                                  const SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 24,
                                        vertical: 70,
                                      ),
                                      child: _NoSearchResults(),
                                    ),
                                  )
                                else if (_viewMode != LibraryViewMode.grid)
                                  SliverToBoxAdapter(
                                    child: LibraryCollectionView(
                                      entries: viewEntries,
                                      mode: _viewMode,
                                      padding: const EdgeInsets.fromLTRB(
                                          18, 0, 18, 32),
                                    ),
                                  )
                                else
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(
                                        18, 0, 18, 32),
                                    sliver: SliverGrid(
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                          final animationStart =
                                              (index * 0.055).clamp(0.0, 0.65);
                                          final animationEnd =
                                              (animationStart + 0.35)
                                                  .clamp(0.0, 1.0);
                                          final animation = CurvedAnimation(
                                            parent: _animationController,
                                            curve: Interval(
                                              animationStart,
                                              animationEnd,
                                              curve: Curves.easeOutCubic,
                                            ),
                                          );
                                          return AnimatedBuilder(
                                            animation: animation,
                                            builder: (context, child) =>
                                                Opacity(
                                              opacity: animation.value,
                                              child: Transform.translate(
                                                offset: Offset(0,
                                                    28 * (1 - animation.value)),
                                                child: child,
                                              ),
                                            ),
                                            child: _ShowCard(
                                              show: remainingShows[index],
                                              enableHomePreview:
                                                  _searchQuery.trim().isEmpty &&
                                                      _heroSettings.enabled,
                                              onTap: () => _openShow(
                                                  remainingShows[index]),
                                            ),
                                          );
                                        },
                                        childCount: remainingShows.length,
                                      ),
                                      gridDelegate:
                                          const SliverGridDelegateWithMaxCrossAxisExtent(
                                        maxCrossAxisExtent: 220,
                                        childAspectRatio: 0.64,
                                        crossAxisSpacing: 15,
                                        mainAxisSpacing: 22,
                                      ),
                                    ),
                                  ),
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
}

class _TvIntrosSection extends StatelessWidget {
  final List<MediaItem> shows;
  final ValueChanged<MediaItem> onTap;

  const _TvIntrosSection({
    required this.shows,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const UniversalText(
            'TV Intros',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 5),
          UniversalText(
            'Opening sequences indexed from your TV library',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 164,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: shows.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final show = shows[index];
                final introCount = show.tvIntros.length;
                return SizedBox(
                  width: 250,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onTap(show),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: Colors.white.withValues(alpha: 0.07),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned.fill(
                            child: CatalogPosterImage(
                              media: show,
                              fit: BoxFit.cover,
                              placeholder: const SizedBox.shrink(),
                              errorPlaceholder: const SizedBox.shrink(),
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.05),
                                  Colors.black.withValues(alpha: 0.9),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 14,
                            right: 14,
                            bottom: 12,
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        show.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '$introCount intro${introCount == 1 ? '' : 's'} indexed',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.65),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturedShow extends StatefulWidget {
  final MediaItem show;
  final VoidCallback onTap;

  const _FeaturedShow({
    required this.show,
    required this.onTap,
  });

  @override
  State<_FeaturedShow> createState() => _FeaturedShowState();
}

class _FeaturedShowState extends State<_FeaturedShow> {
  bool _hovering = false;
  bool _pressed = false;

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    final show = widget.show;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        HomeHoverPreviewStore.show(show);
        setState(() {
          _hovering = true;
        });
      },
      onExit: (_) {
        HomeHoverPreviewStore.clear(show.id);
        setState(() {
          _hovering = false;
        });
      },
      child: GestureDetector(
        onTapDown: (_) {
          setState(() {
            _pressed = true;
          });
        },
        onTapCancel: () {
          setState(() {
            _pressed = false;
          });
        },
        onTapUp: (_) {
          setState(() {
            _pressed = false;
          });
        },
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed
              ? 0.985
              : _hovering
                  ? 1.008
                  : 1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: Container(
            height: 330,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: _hovering ? 0.7 : 0.5,
                  ),
                  blurRadius: _hovering ? 35 : 25,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _ShowImage(media: show),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0x22000000),
                          Color(0xDD000000),
                          Color(0xF5050505),
                        ],
                        stops: [
                          0.0,
                          0.30,
                          0.72,
                          1.0,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 22,
                    right: 22,
                    bottom: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: 0.10,
                                  ),
                                ),
                              ),
                              child: const UniversalText(
                                'TV SHOW',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                            if (show.releaseYear != null) ...[
                              const SizedBox(width: 8),
                              Text(
                                show.releaseYear.toString(),
                                style: TextStyle(
                                  color: Colors.white.withValues(
                                    alpha: 0.65,
                                  ),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 9),
                        Text(
                          show.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.black,
                                    size: 22,
                                  ),
                                  SizedBox(width: 7),
                                  UniversalText(
                                    'Open',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: 0.10,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: 0.12,
                                  ),
                                ),
                              ),
                              child: const Icon(
                                Icons.info_outline_rounded,
                                color: Colors.white,
                                size: 21,
                              ),
                            ),
                          ],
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

class _ShowCard extends StatefulWidget {
  final MediaItem show;
  final bool enableHomePreview;
  final VoidCallback onTap;

  const _ShowCard({
    required this.show,
    required this.enableHomePreview,
    required this.onTap,
  });

  @override
  State<_ShowCard> createState() => _ShowCardState();
}

class _ShowCardState extends State<_ShowCard> {
  bool _hovering = false;
  bool _pressed = false;

  /// Performs `_setHovering` for this feature. Update this documentation when its contract changes.
  void _setHovering(bool value) {
    if (!mounted) return;
    if (widget.enableHomePreview) {
      if (value) {
        HomeHoverPreviewStore.show(widget.show);
      } else {
        HomeHoverPreviewStore.clear(widget.show.id);
      }
    }
    setState(() {
      _hovering = value;
    });
  }

  @override
  void dispose() {
    if (_hovering && widget.enableHomePreview) {
      HomeHoverPreviewStore.clear(widget.show.id);
    }
    super.dispose();
  }

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    final show = widget.show;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _setHovering(true),
      onExit: (_) => _setHovering(false),
      child: GestureDetector(
        onTapDown: (_) {
          setState(() {
            _pressed = true;
          });
        },
        onTapCancel: () {
          setState(() {
            _pressed = false;
          });
        },
        onTapUp: (_) {
          setState(() {
            _pressed = false;
          });
        },
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed
              ? 0.97
              : _hovering
                  ? 1.025
                  : 1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: _hovering ? 0.65 : 0.42,
                  ),
                  blurRadius: _hovering ? 25 : 15,
                  spreadRadius: _hovering ? 1 : 0,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _ShowImage(media: show),
                  ),
                  Positioned.fill(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black.withValues(
                              alpha: _hovering ? 0.88 : 0.78,
                            ),
                          ],
                          stops: const [
                            0.0,
                            0.48,
                            1.0,
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedOpacity(
                    opacity: _hovering ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.18),
                      ),
                      child: Center(
                        child: AnimatedScale(
                          scale: _hovering ? 1 : 0.75,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.94),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 18,
                                  offset: const Offset(0, 7),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.black,
                              size: 31,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.52),
                        shape: BoxShape.circle,
                      ),
                      child: LikeToggleButton(
                        liked: AppController.instance.isLiked(show.id),
                        compact: true,
                        onPressed: () {
                          setState(() {
                            if (AppController.instance.isLiked(show.id)) {
                              AppController.instance.clearReaction(show.id);
                            } else {
                              AppController.instance.likeMedia(show);
                            }
                          });
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                      child: const UniversalText(
                        'TV',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 13,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          show.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${show.seriesStartYear ?? show.releaseYear ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Format: ${HomeOwnedMediaFormat.forMedia(show)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TmdbMediaRatingBadge(
                          title: show.title,
                          isTv: true,
                          year: show.seriesStartYear ?? show.releaseYear,
                        ),
                        if (UserMediaRatingStore.scorePercentFor(
                                AppController.instance.currentProfile?.id,
                                show.id) !=
                            null) ...[
                          const SizedBox(height: 5),
                          UserScoreBadge(
                            score: UserMediaRatingStore.scoreFor(
                                AppController.instance.currentProfile?.id,
                                show.id),
                            palette: UserMediaRatingStore.paletteFor(
                              AppController.instance.currentProfile?.id,
                            ),
                          ),
                        ],
                        const SizedBox(height: 2),
                        CountryOriginInline(media: show, fontSize: 10.5),
                        const SizedBox(height: 3),
                        AddedByProfileLabel.forMedia(show,
                            onArtwork: true, compact: true),
                      ],
                    ),
                  ),
                  if (_hovering)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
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

class _ShowImage extends StatelessWidget {
  final MediaItem media;

  const _ShowImage({required this.media});

  @override
  Widget build(BuildContext context) => CatalogPosterImage(
        media: media,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        placeholder: const _PosterPlaceholder(),
        errorPlaceholder: const _PosterPlaceholder(),
      );
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder();

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF202020),
            Color(0xFF0D0D0D),
          ],
        ),
      ),
      child: Center(
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.tv_rounded,
            color: Colors.white38,
            size: 30,
          ),
        ),
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GlassIconButton({
    required this.icon,
    required this.onTap,
  });

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _CinematicBackground extends StatelessWidget {
  const _CinematicBackground();

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF111111),
                    Color(0xFF050505),
                    Color(0xFF020202),
                  ],
                ),
              ),
            ),
            Positioned(
              top: -180,
              right: -100,
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.045),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -200,
              left: -130,
              child: Container(
                width: 430,
                height: 430,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.025),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: const Icon(
                Icons.tv_rounded,
                color: Colors.white54,
                size: 42,
              ),
            ),
            const SizedBox(height: 24),
            const UniversalText(
              'No TV Shows Yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            UniversalText(
              'Your imported TV shows will appear here.\n\n'
              'Use "Add Movie or Show" to import one.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 15,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  const _NoSearchResults();

  @override

  /// Performs `build` for this feature. Update this documentation when its contract changes.
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.055),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: const Icon(
            Icons.search_off_rounded,
            color: Colors.white54,
            size: 34,
          ),
        ),
        const SizedBox(height: 18),
        const UniversalText(
          'No Shows Found',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        UniversalText(
          'Try searching for a different title.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

/// Compatibility with your old class name.
class Series extends SeriesScreen {
  const Series({super.key});
}
