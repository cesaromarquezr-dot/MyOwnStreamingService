import 'package:material_ui/material_ui.dart';

import 'app_core.dart';
import 'details.dart';
import 'models/media_case_style.dart';
import 'widgets/media_case_3d_view.dart';

abstract final class HomeOwnedMediaFormat {
  static String forMedia(MediaItem media) {
    final title = _normalize(media.title);
    final type = media.type.toLowerCase();

    if ((type.contains('show') || type.contains('series') || media.isSeries) &&
        const <String>{
          'the falcon and the winter soldier',
          'falcon and the winter soldier',
        }.contains(title)) {
      return 'Steelbook';
    }

    if ((type.contains('movie') || type.contains('film')) &&
        const <String>{
          'beetlejuice',
          'beetlejuice beetlejuice',
        }.contains(title)) {
      return '4K Ultra HD';
    }

    if ((type.contains('movie') || type.contains('film')) &&
        const <String>{
          'bill ted s excellent adventure',
          'bill ted s bogus journey',
          'bill ted face the music',
          'bill and teds excellent adventure',
          'bill and teds bogus journey',
          'bill and ted face the music',
        }.contains(title)) {
      return 'Blu-ray';
    }

    if ((type.contains('movie') || type.contains('film')) &&
        title == 'spider man no way home') {
      return 'DVD';
    }

    final albumArtists = media.music.map(_normalize).toList(growable: false);
    final identifiesTaylorSwift = albumArtists.isEmpty ||
        albumArtists.any((artist) => artist.contains('taylor swift'));
    if ((type.contains('album') || type.contains('music')) &&
        title == 'reputation' &&
        identifiesTaylorSwift) {
      return 'Audio CD';
    }

    return MediaCaseStyle.canonicalFormat(media.displayCaseFormat);
  }

  static bool matchesFormat(MediaItem media, String expected) {
    final actual = MediaCaseStyle.canonicalFormat(forMedia(media));
    final wanted = MediaCaseStyle.canonicalFormat(expected);
    if (actual == wanted) return true;

    if (wanted == 'DVD') return actual == 'Blu-ray + DVD Combo';
    if (wanted == 'Blu-ray') {
      return actual == 'Blu-ray + DVD Combo' ||
          actual == '4K Ultra HD + Blu-ray Combo';
    }
    if (wanted == '4K Ultra HD') {
      return actual == '4K Ultra HD + Blu-ray Combo';
    }
    if (wanted == 'Box Set') {
      return actual.contains('Box Set') ||
          actual == 'TV Season Box' ||
          actual == 'TV Collection' ||
          actual == 'Collection';
    }
    return false;
  }

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

class HomeOwnedMediaCaseShelf extends StatelessWidget {
  const HomeOwnedMediaCaseShelf({super.key});

  bool _isShowcaseMedia(MediaItem media) {
    final type = media.type.toLowerCase();
    return media.isSeries ||
        type.contains('movie') ||
        type.contains('film') ||
        type.contains('album') ||
        type.contains('music');
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppController.instance;
    final profile = controller.currentProfile;
    final items = controller.library
        .where((media) =>
            media.isAccessibleTo(profile) &&
            controller.isOwned(media.id) &&
            _isShowcaseMedia(media))
        .toList(growable: false)
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your 3D Media Cases',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Digital access and physical ownership are tracked separately.',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 224,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final media = items[index];
                final format = HomeOwnedMediaFormat.forMedia(media);
                final hasPhysicalCopy =
                    media.discType?.trim().isNotEmpty == true ||
                        media.physicalReleaseId?.trim().isNotEmpty == true ||
                        media.physicalDiscId?.trim().isNotEmpty == true;
                return TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: Duration(
                    milliseconds: 360 + index.clamp(0, 8).toInt() * 45,
                  ),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, child) => Opacity(
                    opacity: progress,
                    child: Transform.translate(
                      offset: Offset(0, 14 * (1 - progress)),
                      child: child,
                    ),
                  ),
                  child: SizedBox(
                    width: 124,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          settings: const RouteSettings(name: '/app/details'),
                          builder: (_) => MediaDetailsScreen(media: media),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          MediaCase3DView(
                            title: media.title,
                            media: media,
                            format: format,
                            year: media.releaseYear,
                            width: 112,
                            height: 150,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            media.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '$format · ${hasPhysicalCopy ? 'Physical copy' : 'Case preview'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 10,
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
