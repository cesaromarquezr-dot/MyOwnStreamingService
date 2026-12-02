import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MediaBackupConfiguration {
  const MediaBackupConfiguration({
    this.sourcePath = '',
    this.destinationPath = '',
    this.restorePath = '',
    this.automaticEnabled = false,
  });

  final String sourcePath;
  final String destinationPath;
  final String restorePath;
  final bool automaticEnabled;
}

class MediaBackupFile {
  const MediaBackupFile({
    required this.relativePath,
    required this.sizeBytes,
    required this.modifiedAt,
    required this.sha256,
  });

  final String relativePath;
  final int sizeBytes;
  final DateTime modifiedAt;
  final String sha256;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'relativePath': relativePath,
        'sizeBytes': sizeBytes,
        'modifiedAt': modifiedAt.toUtc().toIso8601String(),
        'sha256': sha256,
      };

  factory MediaBackupFile.fromJson(Map<String, dynamic> json) {
    final path = json['relativePath']?.toString() ?? '';
    final size = (json['sizeBytes'] as num?)?.toInt();
    final modifiedAt = DateTime.tryParse(json['modifiedAt']?.toString() ?? '');
    final digest = json['sha256']?.toString() ?? '';
    if (size == null ||
        size < 0 ||
        modifiedAt == null ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
      throw const FormatException('Invalid media backup file record.');
    }
    return MediaBackupFile(
      relativePath: MediaContentBackupService.validateRelativePath(path),
      sizeBytes: size,
      modifiedAt: modifiedAt,
      sha256: digest,
    );
  }
}

class MediaBackupAdditionalFile {
  const MediaBackupAdditionalFile({
    required this.sourcePath,
    required this.relativePath,
  });

  final String sourcePath;
  final String relativePath;
}

class MediaBackupSnapshot {
  const MediaBackupSnapshot({
    required this.id,
    required this.createdAt,
    required this.sourceName,
    required this.files,
    required this.manifestPath,
    required this.backupRoot,
    this.lastVerifiedAt,
  });

  final String id;
  final DateTime createdAt;
  final String sourceName;
  final List<MediaBackupFile> files;
  final String manifestPath;
  final String backupRoot;
  final DateTime? lastVerifiedAt;

  int get totalBytes =>
      files.fold<int>(0, (total, file) => total + file.sizeBytes);
}

class MediaBackupProgress {
  const MediaBackupProgress({
    required this.phase,
    required this.processedFiles,
    required this.totalFiles,
    this.currentFile,
    this.error,
  });

  final String phase;
  final int processedFiles;
  final int totalFiles;
  final String? currentFile;
  final String? error;
}

class MediaBackupVerificationResult {
  const MediaBackupVerificationResult({
    required this.checkedFiles,
    required this.failedPaths,
  });

  final int checkedFiles;
  final List<String> failedPaths;

  bool get passed => failedPaths.isEmpty;
}

class MediaContentBackupService {
  MediaContentBackupService._();

  static final MediaContentBackupService instance =
      MediaContentBackupService._();

  static const int schemaVersion = 1;
  static const String _sourceKey = 'moss_media_backup_source_v1';
  static const String _destinationKey = 'moss_media_backup_destination_v1';
  static const String _restoreKey = 'moss_media_backup_restore_v1';
  static const String _automaticEnabledKey =
      'moss_media_backup_automatic_enabled_v1';
  static const String _verifiedKeyPrefix = 'moss_media_backup_verified_v1_';
  static const String _backupFolderName = 'MyOwnStreamingServiceMediaBackup';
  static const Duration _minimumScheduledInterval = Duration(hours: 24);
  static const Duration _scheduleCheckInterval = Duration(hours: 6);

  final progress = ValueNotifier<MediaBackupProgress?>(null);
  bool _busy = false;
  bool _checkingSchedule = false;
  Timer? _scheduleTimer;

  bool get isBusy => _busy;

  Future<MediaBackupConfiguration> loadConfiguration() async {
    final prefs = await SharedPreferences.getInstance();
    return MediaBackupConfiguration(
      sourcePath: prefs.getString(_sourceKey) ?? '',
      destinationPath: prefs.getString(_destinationKey) ?? '',
      restorePath: prefs.getString(_restoreKey) ?? '',
      automaticEnabled: prefs.getBool(_automaticEnabledKey) ?? false,
    );
  }

  Future<void> saveConfiguration(MediaBackupConfiguration configuration) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sourceKey, configuration.sourcePath.trim());
    await prefs.setString(
        _destinationKey, configuration.destinationPath.trim());
    await prefs.setString(_restoreKey, configuration.restorePath.trim());
    await prefs.setBool(_automaticEnabledKey, configuration.automaticEnabled);
    if (configuration.automaticEnabled) {
      _startScheduleChecks();
    } else {
      _scheduleTimer?.cancel();
      _scheduleTimer = null;
    }
  }

  Future<void> runScheduledBackupIfDue() async {
    if (_busy || _checkingSchedule) return;
    _checkingSchedule = true;
    try {
      final configuration = await loadConfiguration();
      if (!configuration.automaticEnabled) return;
      _startScheduleChecks();
      if (configuration.sourcePath.trim().isEmpty ||
          configuration.destinationPath.trim().isEmpty) {
        throw StateError(
            'Automatic backup is enabled, but its source or destination is not configured.');
      }
      final snapshots = await listSnapshots(configuration.destinationPath);
      if (snapshots.isNotEmpty &&
          DateTime.now().toUtc().difference(snapshots.first.createdAt) <
              _minimumScheduledInterval) {
        return;
      }
      _checkingSchedule = false;
      await backupNow(
        sourcePath: configuration.sourcePath,
        destinationPath: configuration.destinationPath,
      );
    } catch (error) {
      progress.value = MediaBackupProgress(
        phase: 'Scheduled backup failed',
        processedFiles: progress.value?.processedFiles ?? 0,
        totalFiles: progress.value?.totalFiles ?? 0,
        currentFile: progress.value?.currentFile,
        error: error.toString(),
      );
    } finally {
      _checkingSchedule = false;
    }
  }

  Future<MediaBackupSnapshot> backupNow({
    required String sourcePath,
    required String destinationPath,
    List<MediaBackupAdditionalFile> additionalFiles =
        const <MediaBackupAdditionalFile>[],
  }) async {
    _ensureNotBusy();
    _busy = true;
    try {
      final cleanSourcePath = sourcePath.trim();
      final cleanDestinationPath = destinationPath.trim();
      if (cleanSourcePath.isEmpty || cleanDestinationPath.isEmpty) {
        throw ArgumentError(
            'Choose both a media source and a separate backup destination.');
      }
      final source = Directory(cleanSourcePath);
      if (!await source.exists()) {
        throw ArgumentError('The media source folder does not exist.');
      }
      final sourceRoot = await source.resolveSymbolicLinks();
      final destination = Directory(cleanDestinationPath).absolute;
      _ensureSeparateRoots(sourceRoot, destination.path);
      await destination.create(recursive: true);
      final destinationRoot = await destination.resolveSymbolicLinks();
      _ensureSeparateRoots(sourceRoot, destinationRoot);

      final sourceDirectory = Directory(sourceRoot);
      final files = <_BackupInputFile>[];
      await for (final entity
          in sourceDirectory.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          files.add(_BackupInputFile(
            file: entity,
            relativePath: _relativePath(sourceRoot, entity.path),
          ));
        } else if (entity is Link) {
          throw UnsupportedError(
              'Symbolic links are not followed by backups: ${entity.path}');
        }
      }
      for (final additional in additionalFiles) {
        final file = File(additional.sourcePath.trim());
        if (!await file.exists()) {
          throw ArgumentError(
              'An additional backup file does not exist: ${additional.sourcePath}');
        }
        final absolutePath = await file.resolveSymbolicLinks();
        if (_isWithin(sourceRoot, absolutePath)) {
          throw ArgumentError(
              'Additional backup files cannot be inside the media source folder.');
        }
        if (_isWithin(destinationRoot, absolutePath)) {
          throw ArgumentError(
              'Additional backup files cannot be inside the backup destination.');
        }
        files.add(_BackupInputFile(
          file: file,
          relativePath: validateRelativePath(additional.relativePath),
        ));
      }
      files.sort((a, b) => a.relativePath.compareTo(b.relativePath));
      if (files.map((entry) => entry.relativePath).toSet().length !=
          files.length) {
        throw ArgumentError('Backup input paths must be unique.');
      }
      if (files.isEmpty) {
        throw StateError('The selected source folder contains no files.');
      }

      final backupRoot = Directory(_join(destinationRoot, _backupFolderName));
      final objects = Directory(_join(backupRoot.path, 'objects'));
      final snapshots = Directory(_join(backupRoot.path, 'snapshots'));
      await objects.create(recursive: true);
      await snapshots.create(recursive: true);

      final snapshotId =
          DateTime.now().toUtc().microsecondsSinceEpoch.toString();
      final entries = <MediaBackupFile>[];
      progress.value = MediaBackupProgress(
        phase: 'Scanning and verifying source files',
        processedFiles: 0,
        totalFiles: files.length,
      );

      for (var index = 0; index < files.length; index++) {
        final inputFile = files[index];
        final file = inputFile.file;
        final relativePath = inputFile.relativePath;
        final initialStat = await file.stat();
        if (initialStat.type != FileSystemEntityType.file) continue;
        progress.value = MediaBackupProgress(
          phase: 'Backing up',
          processedFiles: index,
          totalFiles: files.length,
          currentFile: _basename(relativePath),
        );
        final digest = await _hashFile(file);
        final latestStat = await file.stat();
        if (initialStat.size != latestStat.size ||
            initialStat.modified != latestStat.modified) {
          throw StateError(
              'The source changed while it was being backed up: $relativePath');
        }

        final object = File(_objectPath(objects.path, digest));
        if (await object.exists()) {
          final objectStat = await object.stat();
          final existingDigest = objectStat.size == initialStat.size
              ? await _hashFile(object)
              : '';
          if (existingDigest != digest) {
            await _quarantineObject(objects.path, object, digest, snapshotId);
          }
        }
        if (!await object.exists()) {
          await _copyAndVerify(
            source: file,
            destination: object,
            expectedSize: initialStat.size,
            expectedDigest: digest,
            temporarySuffix: '$snapshotId.partial',
          );
        }
        entries.add(MediaBackupFile(
          relativePath: relativePath,
          sizeBytes: initialStat.size,
          modifiedAt: initialStat.modified,
          sha256: digest,
        ));
        progress.value = MediaBackupProgress(
          phase: 'Backing up',
          processedFiles: index + 1,
          totalFiles: files.length,
          currentFile: _basename(relativePath),
        );
      }

      if (entries.isEmpty) {
        throw StateError('No regular files were available to back up.');
      }
      final createdAt = DateTime.now().toUtc();
      final manifest = <String, dynamic>{
        'schemaVersion': schemaVersion,
        'id': snapshotId,
        'createdAt': createdAt.toIso8601String(),
        'sourceName': _basename(sourceRoot),
        'files': entries.map((entry) => entry.toJson()).toList(),
      };
      final manifestFile =
          File(_join(snapshots.path, 'snapshot_$snapshotId.json'));
      final temporary = File('${manifestFile.path}.partial');
      await temporary.writeAsString(jsonEncode(manifest), flush: true);
      await temporary.rename(manifestFile.path);
      progress.value = MediaBackupProgress(
        phase: 'Backup complete',
        processedFiles: entries.length,
        totalFiles: entries.length,
      );
      return MediaBackupSnapshot(
        id: snapshotId,
        createdAt: createdAt,
        sourceName: _basename(sourceRoot),
        files: List<MediaBackupFile>.unmodifiable(entries),
        manifestPath: manifestFile.path,
        backupRoot: backupRoot.path,
      );
    } catch (error) {
      progress.value = MediaBackupProgress(
        phase: 'Backup failed',
        processedFiles: progress.value?.processedFiles ?? 0,
        totalFiles: progress.value?.totalFiles ?? 0,
        currentFile: progress.value?.currentFile,
        error: error.toString(),
      );
      rethrow;
    } finally {
      _busy = false;
    }
  }

  Future<List<MediaBackupSnapshot>> listSnapshots(
      String destinationPath) async {
    if (destinationPath.trim().isEmpty) {
      throw ArgumentError('Choose a backup destination folder.');
    }
    final backupRoot = _backupRoot(destinationPath);
    final directory = Directory(_join(backupRoot, 'snapshots'));
    if (!await directory.exists()) return const <MediaBackupSnapshot>[];
    final prefs = await SharedPreferences.getInstance();
    final snapshots = <MediaBackupSnapshot>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File || !entity.path.toLowerCase().endsWith('.json')) {
        continue;
      }
      final decoded = jsonDecode(await entity.readAsString());
      if (decoded is! Map) {
        throw FormatException('Invalid media backup snapshot: ${entity.path}');
      }
      snapshots.add(_snapshotFromJson(
        Map<String, dynamic>.from(decoded),
        manifestPath: entity.path,
        backupRoot: backupRoot,
        lastVerifiedAt: DateTime.tryParse(
          prefs.getString('$_verifiedKeyPrefix${decoded['id']}') ?? '',
        ),
      ));
    }
    snapshots.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List<MediaBackupSnapshot>.unmodifiable(snapshots);
  }

  Future<MediaBackupVerificationResult> verifySnapshot(
      MediaBackupSnapshot snapshot) async {
    _ensureNotBusy();
    _busy = true;
    final failed = <String>[];
    try {
      final currentSnapshot = await _validatedSnapshot(snapshot);
      for (var index = 0; index < currentSnapshot.files.length; index++) {
        final entry = currentSnapshot.files[index];
        progress.value = MediaBackupProgress(
          phase: 'Verifying backup',
          processedFiles: index,
          totalFiles: currentSnapshot.files.length,
          currentFile: _basename(entry.relativePath),
        );
        final object = File(_objectPath(
            _join(currentSnapshot.backupRoot, 'objects'), entry.sha256));
        if (!await object.exists() ||
            await object.length() != entry.sizeBytes ||
            await _hashFile(object) != entry.sha256) {
          failed.add(entry.relativePath);
        }
        progress.value = MediaBackupProgress(
          phase: 'Verifying backup',
          processedFiles: index + 1,
          totalFiles: currentSnapshot.files.length,
          currentFile: _basename(entry.relativePath),
        );
      }
      if (failed.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          '$_verifiedKeyPrefix${currentSnapshot.id}',
          DateTime.now().toUtc().toIso8601String(),
        );
      }
      progress.value = MediaBackupProgress(
        phase: failed.isEmpty ? 'Verification passed' : 'Verification failed',
        processedFiles: currentSnapshot.files.length,
        totalFiles: currentSnapshot.files.length,
        error: failed.isEmpty
            ? null
            : '${failed.length} file(s) failed verification.',
      );
      return MediaBackupVerificationResult(
        checkedFiles: currentSnapshot.files.length,
        failedPaths: List<String>.unmodifiable(failed),
      );
    } finally {
      _busy = false;
    }
  }

  Future<Directory> restoreSnapshot({
    required MediaBackupSnapshot snapshot,
    required String restoreBasePath,
  }) async {
    _ensureNotBusy();
    _busy = true;
    Directory? staging;
    try {
      final currentSnapshot = await _validatedSnapshot(snapshot);
      final cleanRestorePath = restoreBasePath.trim();
      if (cleanRestorePath.isEmpty) {
        throw ArgumentError('Choose a restore destination folder.');
      }
      final base = Directory(cleanRestorePath);
      await base.create(recursive: true);
      final basePath = await base.resolveSymbolicLinks();
      _ensureSeparateRoots(currentSnapshot.backupRoot, basePath);
      final stamp = DateTime.now().toUtc().microsecondsSinceEpoch.toString();
      final output = Directory(
          _join(basePath, 'MOSS_Restored_${currentSnapshot.id}_$stamp'));
      staging = Directory(_join(basePath, '.moss_restore_$stamp.partial'));
      if (await output.exists() || await staging.exists()) {
        throw StateError('A restore operation is already using this folder.');
      }
      await staging.create(recursive: true);

      for (var index = 0; index < currentSnapshot.files.length; index++) {
        final entry = currentSnapshot.files[index];
        progress.value = MediaBackupProgress(
          phase: 'Restoring',
          processedFiles: index,
          totalFiles: currentSnapshot.files.length,
          currentFile: _basename(entry.relativePath),
        );
        final relativePath = validateRelativePath(entry.relativePath);
        final object = File(_objectPath(
            _join(currentSnapshot.backupRoot, 'objects'), entry.sha256));
        final outputFile = File(_join(
          staging.path,
          relativePath.replaceAll('/', Platform.pathSeparator),
        ));
        final resolvedOutput = outputFile.absolute.path;
        if (!_isWithin(staging.path, resolvedOutput)) {
          throw const FormatException('Unsafe path in media backup snapshot.');
        }
        await outputFile.parent.create(recursive: true);
        await _copyAndVerify(
          source: object,
          destination: outputFile,
          expectedSize: entry.sizeBytes,
          expectedDigest: entry.sha256,
          temporarySuffix: '$stamp.partial',
        );
      }

      final restored = await staging.rename(output.path);
      staging = null;
      progress.value = MediaBackupProgress(
        phase: 'Restore complete',
        processedFiles: currentSnapshot.files.length,
        totalFiles: currentSnapshot.files.length,
      );
      return restored;
    } catch (error) {
      progress.value = MediaBackupProgress(
        phase: 'Restore failed',
        processedFiles: progress.value?.processedFiles ?? 0,
        totalFiles: progress.value?.totalFiles ?? snapshot.files.length,
        currentFile: progress.value?.currentFile,
        error: error.toString(),
      );
      rethrow;
    } finally {
      if (staging != null && await staging.exists()) {
        await staging.delete(recursive: true);
      }
      _busy = false;
    }
  }

  static String validateRelativePath(String path) {
    final normalized = path.replaceAll('\\', '/');
    final segments = normalized.split('/');
    if (normalized.isEmpty ||
        normalized.startsWith('/') ||
        RegExp(r'^[a-zA-Z]:').hasMatch(normalized) ||
        normalized.contains('\u0000') ||
        segments.any((segment) =>
            segment.isEmpty || segment == '.' || segment == '..')) {
      throw const FormatException('Unsafe relative path in media backup.');
    }
    return segments.join('/');
  }

  Future<void> _copyAndVerify({
    required File source,
    required File destination,
    required int expectedSize,
    required String expectedDigest,
    required String temporarySuffix,
  }) async {
    final temporary = File('${destination.path}.$temporarySuffix');
    await temporary.parent.create(recursive: true);
    final output = temporary.openWrite();
    final digestSink = _SingleDigestSink();
    final input = sha256.startChunkedConversion(digestSink);
    try {
      await for (final chunk in source.openRead()) {
        input.add(chunk);
        output.add(chunk);
      }
      input.close();
      await output.flush();
      await output.close();
      if (digestSink.value?.toString() != expectedDigest ||
          await temporary.length() != expectedSize) {
        throw StateError('Backup file verification failed for ${source.path}.');
      }
      await temporary.rename(destination.path);
    } catch (_) {
      await output.close();
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    }
  }

  Future<String> _hashFile(File file) async {
    final sink = _SingleDigestSink();
    final input = sha256.startChunkedConversion(sink);
    await for (final chunk in file.openRead()) {
      input.add(chunk);
    }
    input.close();
    final digest = sink.value;
    if (digest == null) throw StateError('The file checksum was not produced.');
    return digest.toString();
  }

  Future<void> _quarantineObject(
    String objectsPath,
    File object,
    String digest,
    String snapshotId,
  ) async {
    final quarantine = Directory(_join(objectsPath, 'quarantine'));
    await quarantine.create(recursive: true);
    await object.rename(
      _join(quarantine.path, '${digest}_$snapshotId.corrupt'),
    );
  }

  Future<Map<String, dynamic>> _readManifest(
      MediaBackupSnapshot snapshot) async {
    final root = Directory(snapshot.backupRoot).absolute.path;
    final expectedSnapshots = Directory(_join(root, 'snapshots')).absolute.path;
    final manifest = File(snapshot.manifestPath).absolute;
    if (!_isWithin(expectedSnapshots, manifest.path) ||
        !await manifest.exists()) {
      throw ArgumentError('The selected snapshot is not in its backup store.');
    }
    final decoded = jsonDecode(await manifest.readAsString());
    if (decoded is! Map) {
      throw FormatException('Invalid media backup snapshot: ${manifest.path}');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<MediaBackupSnapshot> _validatedSnapshot(
      MediaBackupSnapshot snapshot) async {
    final manifest = await _readManifest(snapshot);
    final current = _snapshotFromJson(
      manifest,
      manifestPath: snapshot.manifestPath,
      backupRoot: snapshot.backupRoot,
      lastVerifiedAt: snapshot.lastVerifiedAt,
    );
    if (current.id != snapshot.id) {
      throw StateError('The selected snapshot changed after it was loaded.');
    }
    return current;
  }

  MediaBackupSnapshot _snapshotFromJson(
    Map<String, dynamic> json, {
    required String manifestPath,
    required String backupRoot,
    DateTime? lastVerifiedAt,
  }) {
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException('Unsupported media backup schema in $manifestPath');
    }
    final id = json['id']?.toString() ?? '';
    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    final rawFiles = json['files'];
    if (!RegExp(r'^\d{1,20}$').hasMatch(id) ||
        createdAt == null ||
        rawFiles is! List ||
        rawFiles.isEmpty) {
      throw FormatException('Invalid media backup snapshot: $manifestPath');
    }
    final files = rawFiles
        .whereType<Map>()
        .map((row) => MediaBackupFile.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
    if (files.length != rawFiles.length ||
        files.map((entry) => entry.relativePath).toSet().length !=
            files.length) {
      throw FormatException('Invalid media backup file list: $manifestPath');
    }
    return MediaBackupSnapshot(
      id: id,
      createdAt: createdAt,
      sourceName: json['sourceName']?.toString() ?? 'Media library',
      files: List<MediaBackupFile>.unmodifiable(files),
      manifestPath: manifestPath,
      backupRoot: backupRoot,
      lastVerifiedAt: lastVerifiedAt ??
          DateTime.tryParse(json['lastVerifiedAt']?.toString() ?? ''),
    );
  }

  String _relativePath(String root, String filePath) {
    final rootWithSeparator = root.endsWith(Platform.pathSeparator)
        ? root
        : '$root${Platform.pathSeparator}';
    if (!_normalizePath(filePath)
        .startsWith(_normalizePath(rootWithSeparator))) {
      throw StateError('Source file is outside the selected source folder.');
    }
    return validateRelativePath(
      filePath.substring(rootWithSeparator.length).replaceAll('\\', '/'),
    );
  }

  String _objectPath(String root, String digest) =>
      _join(_join(root, digest.substring(0, 2)), digest);

  String _backupRoot(String destinationPath) {
    final clean = destinationPath.trim();
    if (clean.isEmpty) {
      throw ArgumentError('Choose a backup destination folder.');
    }
    return _join(Directory(clean).absolute.path, _backupFolderName);
  }

  void _ensureNotBusy() {
    if (_busy) throw StateError('A media backup operation is already running.');
  }

  void _startScheduleChecks() {
    _scheduleTimer ??= Timer.periodic(_scheduleCheckInterval, (_) {
      unawaited(runScheduledBackupIfDue());
    });
  }

  void _ensureSeparateRoots(String source, String destination) {
    if (_isWithin(source, destination) || _isWithin(destination, source)) {
      throw ArgumentError(
        'Keep the media source and backup destination in separate folders to avoid recursive backups.',
      );
    }
  }

  bool _isWithin(String root, String child) {
    final normalizedRoot = _normalizePath(root).replaceFirst(RegExp(r'/$'), '');
    final normalizedChild =
        _normalizePath(child).replaceFirst(RegExp(r'/$'), '');
    return normalizedChild == normalizedRoot ||
        normalizedChild.startsWith('$normalizedRoot/');
  }

  String _normalizePath(String value) {
    final path = value.replaceAll('\\', '/').replaceFirst(RegExp(r'/$'), '');
    return Platform.isWindows ? path.toLowerCase() : path;
  }

  String _join(String parent, String child) =>
      '$parent${Platform.pathSeparator}$child';

  String _basename(String path) =>
      path
          .split(RegExp(r'[/\\]'))
          .where((part) => part.isNotEmpty)
          .lastOrNull ??
      path;
}

class _BackupInputFile {
  const _BackupInputFile({
    required this.file,
    required this.relativePath,
  });

  final File file;
  final String relativePath;
}

class _SingleDigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    if (value != null) {
      throw StateError('The checksum stream produced multiple digests.');
    }
    value = data;
  }

  @override
  void close() {}
}
