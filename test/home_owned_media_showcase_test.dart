import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_streaming_service/app_core.dart';
import 'package:my_own_streaming_service/cinematic_seed_examples.dart';
import 'package:my_own_streaming_service/home_owned_media_showcase.dart';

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
}
