import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_streaming_service/app_core.dart';
import 'package:my_own_streaming_service/cinematic_seed_examples.dart';
import 'package:my_own_streaming_service/home_owned_media_showcase.dart';
import 'package:my_own_streaming_service/models/media_case_style.dart';

MediaItem _media({
  required String title,
  required String type,
  String? casePresentationFormat,
  List<String> music = const <String>[],
}) =>
    MediaItem(
      id: title,
      title: title,
      type: type,
      casePresentationFormat: casePresentationFormat,
      music: music,
    );

void main() {
  group('HomeOwnedMediaFormat', () {
    test('uses the requested physical formats for owned titles', () {
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(title: 'The Falcon and the Winter Soldier', type: 'tvShow'),
        ),
        'Steelbook',
      );
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(title: 'Beetlejuice', type: 'movie'),
        ),
        '4K Ultra HD',
      );
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(title: 'Beetlejuice Beetlejuice', type: 'movie'),
        ),
        '4K Ultra HD',
      );
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(title: "Bill & Ted's Excellent Adventure", type: 'movie'),
        ),
        'Blu-ray',
      );
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(title: "Bill & Ted's Bogus Journey", type: 'movie'),
        ),
        'Blu-ray',
      );
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(title: 'Bill & Ted Face the Music', type: 'movie'),
        ),
        'Blu-ray',
      );
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(title: 'Spider-Man: No Way Home', type: 'movie'),
        ),
        'DVD',
      );
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(
            title: 'reputation',
            type: 'album',
            music: const <String>['Taylor Swift'],
          ),
        ),
        'Audio CD',
      );
    });

    test('uses recorded formats and does not guess missing formats', () {
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(
            title: 'Another Movie',
            type: 'movie',
            casePresentationFormat: 'Blu-ray Disc',
          ),
        ),
        'Blu-ray',
      );
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(title: 'Another Movie', type: 'movie'),
        ),
        'Digital / not recorded',
      );
    });

    test('only applies the Reputation label when artist metadata is compatible',
        () {
      expect(
        HomeOwnedMediaFormat.forMedia(
          _media(
            title: 'reputation',
            type: 'album',
            music: const <String>['Another Artist'],
            casePresentationFormat: 'Vinyl',
          ),
        ),
        'Vinyl',
      );
    });
  });

  test('adds the requested French and Chinese catalog previews', () {
    final titlesByCountry = <String, Set<String>>{};
    for (final example in CinematicSeedExamples.all) {
      if (example.countryOfOrigin != null) {
        titlesByCountry
            .putIfAbsent(example.countryOfOrigin!, () => <String>{})
            .add(example.title);
      } else if (CinematicSeedExamples.internationalCatalogCountries
          .contains(example.universe)) {
        titlesByCountry
            .putIfAbsent(example.universe, () => <String>{})
            .add(example.title);
      }
    }

    expect(
        titlesByCountry['China'], containsAll(<String>['Ze Hna', 'Ze Hna 2']));
    expect(titlesByCountry['France'], contains('Neobuczalni'));
  });

  test('assigns stable video formats separately from album formats', () {
    final videoAssignments = CinematicSeedExamples.all
        .map(CinematicSeedExamples.casePresentationFormatFor)
        .toList(growable: false);
    final albumAssignments = CinematicSeedExamples.albums
        .map(CinematicSeedExamples.casePresentationFormatForAlbum)
        .toList(growable: false);

    expect(
      videoAssignments
          .every(CinematicSeedExamples.seededVideoCaseFormats.contains),
      isTrue,
    );
    expect(
      videoAssignments.toSet(),
      containsAll(CinematicSeedExamples.seededVideoCaseFormats),
    );
    expect(
      albumAssignments
          .every(CinematicSeedExamples.seededAlbumCaseFormats.contains),
      isTrue,
    );
    expect(
      albumAssignments
          .toSet()
          .intersection(CinematicSeedExamples.seededVideoCaseFormats.toSet()),
      isEmpty,
    );
    expect(
      videoAssignments,
      CinematicSeedExamples.all
          .map(CinematicSeedExamples.casePresentationFormatFor),
    );
    expect(
      albumAssignments,
      CinematicSeedExamples.albums
          .map(CinematicSeedExamples.casePresentationFormatForAlbum),
    );
  });

  test('includes albums for the requested artists', () {
    final artists = CinematicSeedExamples.albums
        .map((album) => album.artist.toLowerCase())
        .toSet();

    expect(
      artists,
      containsAll(<String>[
        'gorillaz',
        'taylor swift',
        'bruno mars',
        'one direction',
        'maroon 5',
        'selena gomez',
        'ariana grande',
      ]),
    );
  });

  test('normalizes each requested seeded case kind', () {
    const formatsBySeedKind = <String, String>{
      'dvd': 'DVD',
      'bluRay': 'Blu-ray',
      'ultraHd': '4K Ultra HD',
      'steelbook': 'Steelbook',
      'bluRayDvdCombo': 'Blu-ray + DVD Combo',
      'ultraHdBluRayCombo': '4K Ultra HD + Blu-ray Combo',
      'collectorEdition': "Collector's Edition",
      'premiumBoxSet': 'Premium Box Set',
      'slipcover': 'Slipcover Edition',
      'cd': 'Audio CD',
      'slimCd': 'Slim Jewel Case',
      'digipak': 'Digipak',
      'deluxeCd': 'Deluxe CD',
      'doubleCd': 'Double CD',
      'vinyl': 'Vinyl',
      'tvSeason': 'TV Season Box',
      'tvBox': 'TV Series Box Set',
      'multiDiscBox': 'Multi-disc Box Set',
      'collection': 'Collection',
      'digital': 'Digital / not recorded',
    };

    for (final entry in formatsBySeedKind.entries) {
      expect(
        MediaCaseStyle.canonicalFormat(entry.key),
        entry.value,
        reason: entry.key,
      );
    }
  });
}
