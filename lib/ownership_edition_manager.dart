import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_core.dart';
import 'details.dart';
import 'music.dart';
import 'screens/personal_discovery_lists_screen.dart';

enum OwnershipEditionStatus {
  owned,
  digital,
  physical,
  both,
  wishlist,
  reference,
  demo,
}

extension OwnershipEditionStatusLabel on OwnershipEditionStatus {
  String get label => switch (this) {
        OwnershipEditionStatus.owned => 'Owned',
        OwnershipEditionStatus.digital => 'Digital',
        OwnershipEditionStatus.physical => 'Physical',
        OwnershipEditionStatus.both => 'Digital + physical',
        OwnershipEditionStatus.wishlist => 'Wishlist',
        OwnershipEditionStatus.reference => 'Reference',
        OwnershipEditionStatus.demo => 'Demo',
      };

  IconData get icon => switch (this) {
        OwnershipEditionStatus.owned => Icons.verified_outlined,
        OwnershipEditionStatus.digital => Icons.cloud_done_outlined,
        OwnershipEditionStatus.physical => Icons.album_outlined,
        OwnershipEditionStatus.both => Icons.library_add_check_outlined,
        OwnershipEditionStatus.wishlist => Icons.bookmark_border_rounded,
        OwnershipEditionStatus.reference => Icons.info_outline_rounded,
        OwnershipEditionStatus.demo => Icons.science_outlined,
      };
}

class OwnershipEditionEntry {
  const OwnershipEditionEntry({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    this.media,
  });

  final String id;
  final String title;
  final String type;
  final OwnershipEditionStatus status;
  final MediaItem? media;
}

abstract final class OwnershipEditionCatalog {
  static OwnershipEditionStatus classify(MediaItem media) {
    if (isNonOwnedMediaSource(media.addedSource)) {
      const referenceSources = <String>{
        'catalog-reference',
        'external-catalog',
        'reference-only',
        'verified-soundtrack-index',
      };
      return referenceSources.contains(media.addedSource.trim().toLowerCase())
          ? OwnershipEditionStatus.reference
          : OwnershipEditionStatus.demo;
    }

    final hasPhysicalCopy = media.discType?.trim().isNotEmpty == true;
    final hasDigitalCopy = media.playbackUrl?.trim().isNotEmpty == true;
    if (hasPhysicalCopy && hasDigitalCopy) {
      return OwnershipEditionStatus.both;
    }
    if (hasPhysicalCopy) return OwnershipEditionStatus.physical;
    if (hasDigitalCopy) return OwnershipEditionStatus.digital;
    return OwnershipEditionStatus.owned;
  }

  static List<OwnershipEditionEntry> entries(
    AppController controller, {
    List<Map<String, dynamic>> wantToOwn = const <Map<String, dynamic>>[],
  }) {
    final accessible = controller.library
        .where((media) => media.isAccessibleTo(controller.currentProfile))
        .toList(growable: false);
    final actualOwned = accessible
        .where((media) =>
            classify(media) != OwnershipEditionStatus.demo &&
            classify(media) != OwnershipEditionStatus.reference)
        .toList(growable: false);
    final ownedIds = actualOwned.map((media) => media.id).toSet();
    String normalize(String value) =>
        value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
    bool isAlreadyOwned(String id, String title, String type) {
      if (ownedIds.contains(id)) return true;
      final normalizedTitle = normalize(title);
      final normalizedType = normalize(type);
      final videoMatch = actualOwned.any((media) =>
          normalize(media.title) == normalizedTitle &&
          normalize(media.type) == normalizedType);
      if (videoMatch) return true;
      final musicMatch = MusicLibraryStore.instance.tracks.any((track) =>
          normalize(track.title) == normalizedTitle ||
          normalize('${track.title} ${track.artist}') == normalizedTitle ||
          normalize(track.album) == normalizedTitle);
      return musicMatch &&
          const <String>{'song', 'album', 'music'}.contains(normalizedType);
    }

    final entries = <OwnershipEditionEntry>[
      for (final media in accessible)
        OwnershipEditionEntry(
          id: media.id,
          title: media.title,
          type: media.type,
          status: classify(media),
          media: media,
        ),
      for (final item in controller.wishlist)
        if (!isAlreadyOwned(item.id, item.title, item.type))
          OwnershipEditionEntry(
            id: item.id,
            title: item.title,
            type: item.type,
            status: OwnershipEditionStatus.wishlist,
          ),
      for (final item in wantToOwn)
        if (item['list']?.toString() == 'Want to Own' &&
            !isAlreadyOwned(
              item['id']?.toString() ?? '',
              item['title']?.toString() ?? '',
              item['type']?.toString() ?? 'unknown',
            ))
          OwnershipEditionEntry(
            id: item['id']?.toString() ?? '',
            title: item['title']?.toString() ?? 'Untitled',
            type: item['type']?.toString() ?? 'unknown',
            status: OwnershipEditionStatus.wishlist,
          ),
    ];
    final seenWishlist = <String>{};
    return entries.where((entry) {
      if (entry.status != OwnershipEditionStatus.wishlist) return true;
      final key = '${normalize(entry.title)}|${normalize(entry.type)}';
      return seenWishlist.add(key);
    }).toList(growable: false);
  }

  static int multipleEditionWorkCount(Iterable<OwnershipEditionEntry> entries) {
    final groups = <String, Set<String>>{};
    for (final entry in entries) {
      final media = entry.media;
      if (media == null ||
          (media.editionName?.trim().isNotEmpty != true &&
              media.editionType?.trim().isNotEmpty != true)) {
        continue;
      }
      final workId = media.canonicalWorkId?.trim();
      final key = workId != null && workId.isNotEmpty
          ? 'work:$workId'
          : 'title:${media.title.trim().toLowerCase()}|${media.type.trim().toLowerCase()}|${media.releaseYear ?? ''}';
      groups.putIfAbsent(key, () => <String>{}).add(media.id);
    }
    return groups.values.where((versions) => versions.length > 1).length;
  }
}

class OwnershipEditionManagerScreen extends StatefulWidget {
  const OwnershipEditionManagerScreen({super.key});

  @override
  State<OwnershipEditionManagerScreen> createState() =>
      _OwnershipEditionManagerScreenState();
}

class _OwnershipEditionManagerScreenState
    extends State<OwnershipEditionManagerScreen> {
  String _filter = 'All';
  String _query = '';
  List<Map<String, dynamic>> _wantToOwn = const <Map<String, dynamic>>[];
  String? _wishlistError;
  String? _loadedProfileId;

  @override
  void initState() {
    super.initState();
    final app = AppController.instance;
    _loadedProfileId = app.currentProfile?.id;
    app.addListener(_onAppChanged);
    unawaited(_loadWantToOwn());
    if (app.backendApi.isAuthenticated) {
      unawaited(app.loadGroupWishlist());
    }
  }

  @override
  void dispose() {
    AppController.instance.removeListener(_onAppChanged);
    super.dispose();
  }

  void _onAppChanged() {
    final app = AppController.instance;
    final profileId = app.currentProfile?.id;
    if (profileId == _loadedProfileId) return;
    _loadedProfileId = profileId;
    setState(() {
      _wantToOwn = const <Map<String, dynamic>>[];
      _wishlistError = null;
    });
    unawaited(_loadWantToOwn());
  }

  Future<void> _loadWantToOwn() async {
    final app = AppController.instance;
    final profileId = app.currentProfile?.id;
    try {
      await MusicLibraryStore.instance.initializeForProfile(profileId);
      final items = await PersonalDiscoveryListsStore.loadForProfile(profileId);
      if (!mounted || app.currentProfile?.id != profileId) return;
      setState(() {
        _wantToOwn = items;
        _wishlistError = null;
      });
    } catch (error) {
      if (!mounted || app.currentProfile?.id != profileId) return;
      setState(() => _wishlistError = 'Could not load Want to Own: $error');
    }
  }

  Future<void> _manageWishlist() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const PersonalDiscoveryListsScreen(),
    ));
    if (mounted) await _loadWantToOwn();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppController.instance;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final entries = OwnershipEditionCatalog.entries(
          app,
          wantToOwn: _wantToOwn,
        );
        final query = _query.trim().toLowerCase();
        final visible = entries.where((entry) {
          if (_filter != 'All' && entry.status.label != _filter) return false;
          if (query.isEmpty) return true;
          final media = entry.media;
          return <String>[
            entry.title,
            entry.type,
            media?.editionName ?? '',
            media?.editionType ?? '',
            media?.discType ?? '',
            media?.canonicalWorkId ?? '',
          ].join(' ').toLowerCase().contains(query);
        }).toList(growable: false)
          ..sort(
              (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        final statusCounts = <OwnershipEditionStatus, int>{
          for (final status in OwnershipEditionStatus.values)
            status: entries.where((entry) => entry.status == status).length,
        };
        final editionCount =
            OwnershipEditionCatalog.multipleEditionWorkCount(entries);

        return Scaffold(
          appBar: AppBar(title: const Text('Ownership & Editions')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entries.length} tracked titles · $editionCount works with multiple editions',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Status is inferred from this profile’s accessible library, source metadata, disc format, playable copy, and Want to Own list. Demo and reference records are not counted as owned.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final status in OwnershipEditionStatus.values)
                    Chip(
                      avatar: Icon(status.icon, size: 16),
                      label: Text('${status.label} ${statusCounts[status]}'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _manageWishlist,
                icon: const Icon(Icons.bookmark_border_rounded),
                label: const Text('Manage Want to Own'),
              ),
              if (_wishlistError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _wishlistError!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Search title, edition, or format',
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _filter,
                decoration: const InputDecoration(labelText: 'Status'),
                items: <String>[
                  'All',
                  for (final status in OwnershipEditionStatus.values)
                    status.label,
                ]
                    .map((status) => DropdownMenuItem(
                          value: status,
                          child: Text(status),
                        ))
                    .toList(growable: false),
                onChanged: (value) => setState(() => _filter = value ?? 'All'),
              ),
              const SizedBox(height: 10),
              if (visible.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No titles match this view. Add a title to your library or wishlist to track it here.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                for (final entry in visible) _entryCard(context, entry),
              if (app.groupWishlistError?.trim().isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Wishlist could not be refreshed: ${app.groupWishlistError}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _entryCard(BuildContext context, OwnershipEditionEntry entry) {
    final media = entry.media;
    final edition = media?.displayEditionLabel;
    final year = media?.editionReleaseYear ?? media?.releaseYear;
    final details = <String>[
      entry.type,
      entry.status.label,
      if (edition != null) edition,
      if (year != null) year.toString(),
      if (media?.discType?.trim().isNotEmpty == true) media!.discType!.trim(),
    ];
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Icon(entry.status.icon)),
        title: Text(entry.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(details.join(' · ')),
        trailing:
            media == null ? null : const Icon(Icons.chevron_right_rounded),
        onTap: media == null
            ? null
            : () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => MediaDetailsScreen(media: media),
                )),
        isThreeLine: details.length > 2,
      ),
    );
  }
}
