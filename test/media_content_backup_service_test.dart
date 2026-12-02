import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_own_streaming_service/core/services/media_content_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MediaContentBackupService', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('keeps verified versions and restores into a new folder', () async {
      final workspace = await Directory.systemTemp.createTemp('moss_backup_');
      addTearDown(() => workspace.delete(recursive: true));

      final source =
          Directory('${workspace.path}${Platform.pathSeparator}media')
            ..createSync();
      final destination =
          Directory('${workspace.path}${Platform.pathSeparator}backup');
      final metadata =
          File('${workspace.path}${Platform.pathSeparator}library.json')
            ..writeAsStringSync('{"progress":{"movie-1":0.42}}');
      final movie = File(
          '${source.path}${Platform.pathSeparator}Movies${Platform.pathSeparator}Example.mkv')
        ..createSync(recursive: true)
        ..writeAsStringSync('movie bytes v1');
      final service = MediaContentBackupService.instance;

      final first = await service.backupNow(
        sourcePath: source.path,
        destinationPath: destination.path,
        additionalFiles: <MediaBackupAdditionalFile>[
          MediaBackupAdditionalFile(
            sourcePath: metadata.path,
            relativePath: '__moss_metadata__/library.json',
          ),
        ],
      );
      expect(first.files, hasLength(2));
      expect((await service.verifySnapshot(first)).passed, isTrue);
      final firstMovie = first.files
          .singleWhere((entry) => entry.relativePath == 'Movies/Example.mkv');

      await movie.writeAsString('movie bytes v2');
      final second = await service.backupNow(
        sourcePath: source.path,
        destinationPath: destination.path,
      );
      expect(second.files, hasLength(1));
      expect(second.files.single.sha256, isNot(firstMovie.sha256));
      expect((await service.verifySnapshot(first)).passed, isTrue);

      final restored = await service.restoreSnapshot(
        snapshot: first,
        restoreBasePath: '${workspace.path}${Platform.pathSeparator}restore',
      );
      final restoredMovie = File(
          '${restored.path}${Platform.pathSeparator}Movies${Platform.pathSeparator}Example.mkv');
      final restoredMetadata = File(
          '${restored.path}${Platform.pathSeparator}__moss_metadata__${Platform.pathSeparator}library.json');
      expect(await restoredMovie.readAsString(), 'movie bytes v1');
      expect(await restoredMetadata.readAsString(),
          '{"progress":{"movie-1":0.42}}');
    });

    test('detects a corrupted content object during verification', () async {
      final workspace = await Directory.systemTemp.createTemp('moss_backup_');
      addTearDown(() => workspace.delete(recursive: true));
      final source =
          Directory('${workspace.path}${Platform.pathSeparator}media')
            ..createSync();
      final destination =
          Directory('${workspace.path}${Platform.pathSeparator}backup');
      File('${source.path}${Platform.pathSeparator}track.mp3')
          .writeAsStringSync('audio');

      final snapshot = await MediaContentBackupService.instance.backupNow(
        sourcePath: source.path,
        destinationPath: destination.path,
      );
      final digest = snapshot.files.single.sha256;
      final object = File(
        '${destination.path}${Platform.pathSeparator}'
        'MyOwnStreamingServiceMediaBackup${Platform.pathSeparator}'
        'objects${Platform.pathSeparator}${digest.substring(0, 2)}'
        '${Platform.pathSeparator}$digest',
      );
      await object.writeAsString('xxxxx');

      final result =
          await MediaContentBackupService.instance.verifySnapshot(snapshot);

      expect(result.passed, isFalse);
      expect(result.failedPaths, <String>['track.mp3']);
      await expectLater(
        MediaContentBackupService.instance.restoreSnapshot(
          snapshot: snapshot,
          restoreBasePath: '${workspace.path}${Platform.pathSeparator}restore',
        ),
        throwsStateError,
      );
    });

    test('rejects a destination nested inside the media source', () async {
      final workspace = await Directory.systemTemp.createTemp('moss_backup_');
      addTearDown(() => workspace.delete(recursive: true));
      final source =
          Directory('${workspace.path}${Platform.pathSeparator}media')
            ..createSync();
      File('${source.path}${Platform.pathSeparator}movie.mkv')
          .writeAsStringSync('movie');

      await expectLater(
        MediaContentBackupService.instance.backupNow(
          sourcePath: source.path,
          destinationPath: '${source.path}${Platform.pathSeparator}backup',
        ),
        throwsArgumentError,
      );
    });

    test('runs an enabled scheduled backup when no snapshot exists', () async {
      final workspace = await Directory.systemTemp.createTemp('moss_backup_');
      addTearDown(() => workspace.delete(recursive: true));
      final source =
          Directory('${workspace.path}${Platform.pathSeparator}media')
            ..createSync();
      final destination =
          Directory('${workspace.path}${Platform.pathSeparator}backup');
      File('${source.path}${Platform.pathSeparator}movie.mkv')
          .writeAsStringSync('movie');
      final service = MediaContentBackupService.instance;
      final configuration = MediaBackupConfiguration(
        sourcePath: source.path,
        destinationPath: destination.path,
        automaticEnabled: true,
      );

      try {
        await service.saveConfiguration(configuration);
        await service.runScheduledBackupIfDue();

        expect(await service.listSnapshots(destination.path), hasLength(1));
      } finally {
        await service.saveConfiguration(const MediaBackupConfiguration());
      }
    });
  });
}
