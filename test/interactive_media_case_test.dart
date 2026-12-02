import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_streaming_service/app_core.dart';
import 'package:my_own_streaming_service/models/media_case_style.dart';
import 'package:my_own_streaming_service/physical_edition_record.dart';
import 'package:my_own_streaming_service/widgets/interactive_media_case.dart';
import 'package:shared_preferences/shared_preferences.dart';

MediaItem _media({
  String title = 'Case Test',
  String type = 'movie',
  String? description,
  String? casePresentationFormat,
  String? discType,
  String? playbackUrl,
}) =>
    MediaItem(
      id: title,
      title: title,
      type: type,
      description: description,
      casePresentationFormat: casePresentationFormat,
      discType: discType,
      playbackUrl: playbackUrl,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('normalizes combo, box-set, and CD package styles', () {
    expect(
      MediaCaseStyle.canonicalFormat('4K UHD + Blu-ray Combo'),
      '4K Ultra HD + Blu-ray Combo',
    );
    expect(
      MediaCaseStyle.canonicalFormat('Blu-ray + DVD Combo'),
      'Blu-ray + DVD Combo',
    );
    expect(
      MediaCaseStyle.canonicalFormat('TV Season Box'),
      'TV Season Box',
    );
    expect(
      MediaCaseStyle.canonicalFormat('Slim Jewel Case'),
      'Slim Jewel Case',
    );
    expect(
      MediaCaseStyle.fromFormat('Premium Box Set').depth,
      greaterThan(MediaCaseStyle.fromFormat('DVD').depth),
    );
  });

  test('case presentation does not imply physical ownership', () {
    final record = PhysicalEditionRecord.forMedia(
      _media(
        casePresentationFormat: 'DVD',
        playbackUrl: 'https://media.example/video',
      ),
    );

    expect(record.format, 'DVD');
    expect(record.ownsPhysicalCopy, isFalse);
    expect(
      PhysicalEditionRecord.forMedia(_media(discType: 'DVD')).ownsPhysicalCopy,
      isTrue,
    );
  });

  test('persists physical edition records by account and profile', () async {
    SharedPreferences.setMockInitialValues({});
    const record = PhysicalEditionRecord(
      format: 'Steelbook',
      ownsPhysicalCopy: false,
      editionName: 'Collector Edition',
      frontCoverArtworkUrl: 'https://example.test/front.jpg',
      backCoverArtworkUrl: '',
      spineArtworkUrl: '',
      discArtworkUrl: '',
      discCount: 2,
      regionCode: 'A',
      packagingCondition: 'Very good',
      material: 'Steel',
      colorHex: 'FF394957',
    );

    await PhysicalEditionRecordStore.save(
      accountId: 'account-a',
      profileId: 'profile-a',
      mediaId: 'media-a',
      record: record,
    );

    final profileA = await PhysicalEditionRecordStore.load(
      accountId: 'account-a',
      profileId: 'profile-a',
    );
    final profileB = await PhysicalEditionRecordStore.load(
      accountId: 'account-a',
      profileId: 'profile-b',
    );

    expect(profileA['media-a']?.toJson(), record.toJson());
    expect(profileA['media-a']?.ownsPhysicalCopy, isFalse);
    expect(profileB, isEmpty);
  });

  testWidgets('rotates, opens, and reveals a disc', (tester) async {
    final media = _media(description: 'Unique back cover description');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: InteractiveMediaCase(
              media: media,
              format: 'DVD',
              width: 110,
              height: 146,
            ),
          ),
        ),
      ),
    );

    final rotateButton = find.byTooltip('Rotate case');
    await tester.tap(rotateButton);
    await tester.pumpAndSettle();
    await tester.tap(rotateButton);
    await tester.pumpAndSettle();
    expect(find.text('Unique back cover description'), findsOneWidget);

    await tester.tap(find.byTooltip('Open case and slide out disc'));
    await tester.pumpAndSettle();
    expect(find.text('DISC 1'), findsOneWidget);
  });
}
