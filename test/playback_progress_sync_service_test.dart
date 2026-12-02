import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_streaming_service/backend_api.dart';
import 'package:my_own_streaming_service/core/services/playback_progress_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('persists position and duration locally before any cloud sync',
      () async {
    SharedPreferences.setMockInitialValues({});

    await PlaybackProgressSyncService.recordLocalProgress(
      api: BackendApi(baseUrl: 'https://localhost'),
      profileId: 'power-loss-profile',
      mediaId: 'sample-movie',
      progress: 0.417,
      positionSeconds: 250,
      durationSeconds: 600,
    );

    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(
      'moss_playback_progress_sync_v1_power-loss-profile',
    );
    final snapshot = jsonDecode(encoded!) as Map<String, dynamic>;
    final entry = snapshot['sample-movie'] as Map<String, dynamic>;

    expect(entry['progress'], 0.417);
    expect(entry['positionSeconds'], 250);
    expect(entry['durationSeconds'], 600);
    expect(DateTime.tryParse(entry['updatedAt'] as String), isNotNull);
  });
}
