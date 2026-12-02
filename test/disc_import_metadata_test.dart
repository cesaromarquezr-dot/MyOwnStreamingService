import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_streaming_service/app_core.dart';

void main() {
  test('disc-import metadata survives library serialization', () {
    final imported = MediaItem(
      id: 'disc-import-test',
      title: 'Imported feature',
      type: 'movie',
      discRegion: 'A',
      contentRating: 'PG-13',
      runtimeMinutes: 121,
      rating: 7.8,
      ratingReason: 'TMDB vote average',
      actors: const <String>['Actor One'],
      directors: const <String>['Director One'],
      writers: const <String>['Writer One'],
      music: const <String>['Composer One'],
      genres: const <String>['Drama'],
    );

    final restored = MediaItem.fromJson(imported.toJson());

    expect(restored.discRegion, 'A');
    expect(restored.contentRating, 'PG-13');
    expect(restored.runtimeMinutes, 121);
    expect(restored.rating, 7.8);
    expect(restored.ratingReason, 'TMDB vote average');
    expect(restored.actors, <String>['Actor One']);
    expect(restored.directors, <String>['Director One']);
    expect(restored.writers, <String>['Writer One']);
    expect(restored.music, <String>['Composer One']);
    expect(restored.genres, <String>['Drama']);
  });
}
