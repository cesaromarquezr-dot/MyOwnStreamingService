import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_streaming_service/app_core.dart';
import 'package:my_own_streaming_service/ownership_edition_manager.dart';
import 'package:my_own_streaming_service/screens/personal_discovery_lists_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

MediaItem _media({
  String id = 'media',
  String title = 'Sample Movie',
  String addedSource = 'library-import',
  String? playbackUrl,
  String? discType,
  String? editionName,
  String? canonicalWorkId,
}) =>
    MediaItem(
      id: id,
      title: title,
      type: 'Movie',
      addedSource: addedSource,
      playbackUrl: playbackUrl,
      discType: discType,
      editionName: editionName,
      canonicalWorkId: canonicalWorkId,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('OwnershipEditionCatalog', () {
    test('distinguishes ownership formats and non-owned sources', () {
      expect(
        OwnershipEditionCatalog.classify(_media()),
        OwnershipEditionStatus.owned,
      );
      expect(
        OwnershipEditionCatalog.classify(_media(playbackUrl: '/stream')),
        OwnershipEditionStatus.digital,
      );
      expect(
        OwnershipEditionCatalog.classify(_media(discType: 'Blu-ray')),
        OwnershipEditionStatus.physical,
      );
      expect(
        OwnershipEditionCatalog.classify(
          _media(playbackUrl: '/stream', discType: 'Blu-ray'),
        ),
        OwnershipEditionStatus.both,
      );
      expect(
        OwnershipEditionCatalog.classify(
          _media(addedSource: 'arm-mock-placeholder'),
        ),
        OwnershipEditionStatus.demo,
      );
      expect(
        OwnershipEditionCatalog.classify(
          _media(addedSource: 'external-catalog'),
        ),
        OwnershipEditionStatus.reference,
      );
    });

    test('counts multiple editions only for a shared work', () {
      final entries = <OwnershipEditionEntry>[
        for (final (id, name) in <(String, String)>[
          ('theatrical', 'Theatrical Edition'),
          ('extended', 'Extended Edition'),
        ])
          OwnershipEditionEntry(
            id: id,
            title: 'Sample Movie',
            type: 'Movie',
            status: OwnershipEditionStatus.digital,
            media: _media(
              id: id,
              editionName: name,
              canonicalWorkId: 'sample-work',
            ),
          ),
        OwnershipEditionEntry(
          id: 'other',
          title: 'Another Movie',
          type: 'Movie',
          status: OwnershipEditionStatus.owned,
          media: _media(
            id: 'other',
            title: 'Another Movie',
            editionName: 'Collector Edition',
            canonicalWorkId: 'other-work',
          ),
        ),
      ];

      expect(
        OwnershipEditionCatalog.multipleEditionWorkCount(entries),
        1,
      );
    });

    test('loads discovery lists from the matching profile store', () async {
      SharedPreferences.setMockInitialValues({
        PersonalDiscoveryListsStore.keyForProfile('profile-a'): jsonEncode([
          {
            'id': 'wanted-1',
            'title': 'A Wanted Film',
            'type': 'Movie',
            'list': 'Want to Own',
          },
        ]),
        PersonalDiscoveryListsStore.keyForProfile('profile-b'): jsonEncode([
          {
            'id': 'other-profile',
            'title': 'Another Film',
            'type': 'Movie',
            'list': 'Want to Own',
          },
        ]),
      });

      final items =
          await PersonalDiscoveryListsStore.loadForProfile('profile-a');

      expect(items, hasLength(1));
      expect(items.single['id'], 'wanted-1');
      expect(items.single['list'], 'Want to Own');
    });
  });
}
