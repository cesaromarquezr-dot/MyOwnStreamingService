import 'package:flutter_test/flutter_test.dart';

import 'package:my_own_streaming_service/home_browse_experience.dart';

void main() {
  group('Home Focus Browse genres', () {
    test('matches video aliases and separate music genres', () {
      expect(
        HomeBrowseGenreCatalog.matchesTags(['Adventure'], 'adventure'),
        isTrue,
      );
      expect(
        HomeBrowseGenreCatalog.matchesTags(
            ['Science Fiction'], 'scifi-fantasy'),
        isTrue,
      );
      expect(
        HomeBrowseGenreCatalog.matchesTags(['Country'], 'country-music'),
        isTrue,
      );
      expect(
        HomeBrowseGenreCatalog.matchesTags(['Reggaetón'], 'reggaeton-music'),
        isTrue,
      );
      expect(
        HomeBrowseGenreCatalog.matchesTags(['Country'], 'drama'),
        isFalse,
      );
    });

    test('builds music genre counts from owned and catalog track metadata', () {
      final facets = HomeBrowseGenreCatalog.musicFacets([
        ['Country'],
        ['Bluegrass'],
        ['Pop Rock'],
        ['Reggaetón'],
      ]);

      final counts = {
        for (final facet in facets) facet.genre.id: facet.count,
      };
      expect(counts['country-music'], 2);
      expect(counts['pop-music'], 1);
      expect(counts['reggaeton-music'], 1);
    });
  });
}
