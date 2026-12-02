import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_own_streaming_service/all_owned_media.dart';
import 'package:my_own_streaming_service/app_core.dart';
import 'package:my_own_streaming_service/home_streaming_discovery.dart'
    show HomeBrowseNavigation;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows movie, show, and album formats in poster and list views',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final controller = AppController.instance;
    final previousProfile = controller.currentProfile;
    controller.currentProfile = Profile(id: 'format-test', name: 'Test');
    final media = <MediaItem>[
      MediaItem(
          id: 'format-movie',
          title: 'Format Movie',
          type: 'movie',
          discType: 'DVD'),
      MediaItem(
          id: 'format-show',
          title: 'Format Show',
          type: 'tvShow',
          discType: 'Steelbook'),
      MediaItem(
          id: 'format-album',
          title: 'Format Album',
          type: 'album',
          discType: 'Audio CD'),
    ];
    controller.library.addAll(media);

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      controller.library
          .removeWhere((item) => media.any((added) => added.id == item.id));
      controller.currentProfile = previousProfile;
    });

    await tester.pumpWidget(
      const MaterialApp(home: AllOwnedMediaScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Movie • Format: DVD'), findsOneWidget);
    expect(find.text('TV Show • Format: Steelbook'), findsOneWidget);
    expect(find.text('Album • Format: Audio CD'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to list view'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Format: DVD'), findsOneWidget);
    expect(find.textContaining('Format: Steelbook'), findsOneWidget);
    expect(find.textContaining('Format: Audio CD'), findsOneWidget);
  });

  testWidgets('home format tabs count labels and omit empty categories',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final controller = AppController.instance;
    final previousProfile = controller.currentProfile;
    controller.currentProfile = Profile(id: 'home-format-test', name: 'Test');
    final media = <MediaItem>[
      MediaItem(
        id: 'home-format-combo',
        title: 'Format Combo',
        type: 'movie',
        casePresentationFormat: 'Blu-ray + DVD Combo',
      ),
      MediaItem(
        id: 'home-format-steelbook',
        title: 'Format Steelbook',
        type: 'tvShow',
        casePresentationFormat: 'Steelbook',
      ),
      MediaItem(
        id: 'home-format-box-set',
        title: 'Format Box Set',
        type: 'tvShow',
        casePresentationFormat: 'TV Series Box Set',
      ),
      MediaItem(
        id: 'home-format-cd',
        title: 'Format CD',
        type: 'album',
        casePresentationFormat: 'Audio CD',
      ),
    ];
    controller.library.addAll(media);

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      controller.library
          .removeWhere((item) => media.any((added) => added.id == item.id));
      controller.currentProfile = previousProfile;
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeBrowseNavigation(
            onMovies: () {},
            onShows: () {},
            onMusic: () {},
            onMyTv: () {},
            onComingSoon: () {},
            onWrapped: () {},
            onMyMediaHub: () {},
            onDiscFormat: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DVD: 1'), findsOneWidget);
    expect(find.text('Blu-ray: 1'), findsOneWidget);
    expect(find.text('Blu-ray + DVD Combo: 1'), findsOneWidget);
    expect(find.text('Steelbook: 1'), findsOneWidget);
    expect(find.text('Box Set: 1'), findsOneWidget);
    expect(find.text('Audio CD: 1'), findsOneWidget);
    expect(find.text('4K Ultra HD: 0'), findsNothing);
  });
}
