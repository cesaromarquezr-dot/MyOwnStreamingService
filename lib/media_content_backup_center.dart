import 'package:material_ui/material_ui.dart';

import 'core/services/media_content_backup_service.dart';
import 'core/services/library_metadata_snapshot_service.dart';

class MediaContentBackupCenterScreen extends StatefulWidget {
  const MediaContentBackupCenterScreen({super.key});

  @override
  State<MediaContentBackupCenterScreen> createState() =>
      _MediaContentBackupCenterScreenState();
}

class _MediaContentBackupCenterScreenState
    extends State<MediaContentBackupCenterScreen> {
  final MediaContentBackupService _service = MediaContentBackupService.instance;
  final TextEditingController _sourceController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final TextEditingController _restoreController = TextEditingController();
  List<MediaBackupSnapshot> _snapshots = const <MediaBackupSnapshot>[];
  bool _loading = true;
  bool _busy = false;
  bool _automaticBackupEnabled = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service.progress.addListener(_refresh);
    _load();
  }

  @override
  void dispose() {
    _service.progress.removeListener(_refresh);
    _sourceController.dispose();
    _destinationController.dispose();
    _restoreController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    try {
      final configuration = await _service.loadConfiguration();
      _sourceController.text = configuration.sourcePath;
      _destinationController.text = configuration.destinationPath;
      _restoreController.text = configuration.restorePath;
      _automaticBackupEnabled = configuration.automaticEnabled;
      final snapshots = configuration.destinationPath.trim().isEmpty
          ? const <MediaBackupSnapshot>[]
          : await _service.listSnapshots(configuration.destinationPath);
      if (!mounted) return;
      setState(() {
        _snapshots = snapshots;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load media backup records: $error';
      });
    }
  }

  Future<void> _saveConfiguration() async {
    try {
      await _service.saveConfiguration(_configuration);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup locations saved on this device.')),
      );
    } catch (error) {
      _showError('Could not save backup locations: $error');
    }
  }

  MediaBackupConfiguration get _configuration => MediaBackupConfiguration(
        sourcePath: _sourceController.text,
        destinationPath: _destinationController.text,
        restorePath: _restoreController.text,
        automaticEnabled: _automaticBackupEnabled,
      );

  Future<void> _backupNow() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _service.saveConfiguration(_configuration);
      final metadataSnapshot =
          await const LibraryMetadataSnapshotService().createSnapshot();
      final snapshot = await _service.backupNow(
        sourcePath: _sourceController.text,
        destinationPath: _destinationController.text,
        additionalFiles: <MediaBackupAdditionalFile>[
          MediaBackupAdditionalFile(
            sourcePath: metadataSnapshot.path,
            relativePath:
                '__moss_metadata__/${metadataSnapshot.uri.pathSegments.last}',
          ),
        ],
      );
      final snapshots =
          await _service.listSnapshots(_destinationController.text);
      if (!mounted) return;
      setState(() => _snapshots = snapshots);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Backed up ${snapshot.files.length} file(s) with SHA-256 verification.'),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Media backup failed: $error');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setAutomaticBackup(bool enabled) async {
    final previous = _automaticBackupEnabled;
    setState(() {
      _automaticBackupEnabled = enabled;
      _error = null;
    });
    try {
      await _service.saveConfiguration(_configuration);
      if (enabled) {
        await _service.runScheduledBackupIfDue();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _automaticBackupEnabled = previous;
        _error = 'Could not update automatic backup: $error';
      });
    }
  }

  Future<void> _verify(MediaBackupSnapshot snapshot) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await _service.verifySnapshot(snapshot);
      final snapshots =
          await _service.listSnapshots(_destinationController.text);
      if (!mounted) return;
      setState(() => _snapshots = snapshots);
      if (result.passed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Verified all ${result.checkedFiles} backed-up file(s).'),
          ),
        );
      } else {
        setState(() => _error =
            'Verification failed for ${result.failedPaths.length} file(s): ${result.failedPaths.take(5).join(', ')}');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Backup verification failed: $error');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore(MediaBackupSnapshot snapshot) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore this media snapshot?'),
        content: const Text(
          'Files will be restored into a new timestamped folder under the selected destination. Existing files are never overwritten. A sanitized library and playback-progress export is included as a JSON file but is not applied to the server automatically. Choose a healthy disk separate from the failed or damaged storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restore files'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _service.saveConfiguration(_configuration);
      final restored = await _service.restoreSnapshot(
        snapshot: snapshot,
        restoreBasePath: _restoreController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restored files to ${restored.path}')),
      );
    } catch (error) {
      if (mounted) setState(() => _error = 'Media restore failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    const units = <String>['KB', 'MB', 'GB', 'TB', 'PB'];
    var value = bytes.toDouble();
    var unit = -1;
    do {
      value /= 1024;
      unit++;
    } while (value >= 1024 && unit < units.length - 1);
    return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${units[unit]}';
  }

  String _timestamp(DateTime value) =>
      value.toLocal().toString().split('.').first;

  @override
  Widget build(BuildContext context) {
    final progress = _service.progress.value;
    final isBusy = _busy || _service.isBusy;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Media Content Backup'),
        actions: [
          IconButton(
            tooltip: 'Refresh snapshots',
            onPressed: _loading || isBusy ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Protect the files, not just the catalog',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Back up the root folder containing your movies, shows, and music to a different physical disk or mounted NAS. Each snapshot stores SHA-256-addressed file copies and a manifest. Older file versions are retained; this tool does not delete or mirror-delete source files.',
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'RAID protects availability, not against pool loss, theft, fire, or ransomware. Keep another copy off-site when possible. This desktop backup runs only while the app is open and does not replace server database backups.',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_error != null)
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.error_outline_rounded,
                          color: Theme.of(context).colorScheme.error),
                      title: Text(_error!),
                    ),
                  ),
                if (progress != null && (isBusy || progress.error != null))
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(progress.error ??
                              '${progress.phase} · ${progress.processedFiles}/${progress.totalFiles} files'),
                          if (isBusy) ...[
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: progress.totalFiles == 0
                                  ? null
                                  : (progress.processedFiles /
                                          progress.totalFiles)
                                      .clamp(0.0, 1.0),
                            ),
                          ],
                          if (progress.currentFile != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              progress.currentFile!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _automaticBackupEnabled,
                  onChanged: isBusy ? null : _setAutomaticBackup,
                  title: const Text('Automatic daily media backup'),
                  subtitle: const Text(
                    'When enabled, checks at app startup and every six hours while open; a backup runs when the latest snapshot is at least 24 hours old. Keep the destination disk or NAS available.',
                  ),
                ),
                _pathField(
                  controller: _sourceController,
                  label: 'Media source folder (RAID/library root)',
                  hint: r'Example: D:\Media',
                ),
                _pathField(
                  controller: _destinationController,
                  label: 'Backup destination (different disk or mounted NAS)',
                  hint: r'Example: E:\MediaBackups',
                ),
                _pathField(
                  controller: _restoreController,
                  label: 'Restore destination base folder',
                  hint: r'Example: F:\RecoveredMedia',
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: isBusy ? null : _saveConfiguration,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save locations'),
                    ),
                    FilledButton.icon(
                      onPressed: isBusy ? null : _backupNow,
                      icon: const Icon(Icons.backup_rounded),
                      label: Text(_busy ? 'Working…' : 'Back up now'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Recovery snapshots (${_snapshots.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                if (_snapshots.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                          'No media snapshots found at the configured destination. Run a backup to create the first recovery point.'),
                    ),
                  ),
                for (final snapshot in _snapshots)
                  Card(
                    child: ExpansionTile(
                      leading: const Icon(Icons.inventory_2_outlined),
                      title: Text(
                          '${snapshot.sourceName} · ${_timestamp(snapshot.createdAt)}'),
                      subtitle: Text(
                        '${snapshot.files.length} files · ${_formatBytes(snapshot.totalBytes)} · ${snapshot.lastVerifiedAt == null ? 'not verified yet' : 'verified ${_timestamp(snapshot.lastVerifiedAt!)}'}',
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed:
                                    isBusy ? null : () => _verify(snapshot),
                                icon: const Icon(Icons.verified_outlined),
                                label: const Text('Verify files'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed:
                                    isBusy ? null : () => _restore(snapshot),
                                icon: const Icon(Icons.restore_rounded),
                                label: const Text('Restore to new folder'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _pathField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: controller,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: const Icon(Icons.folder_open_rounded),
          ),
        ),
      );
}
