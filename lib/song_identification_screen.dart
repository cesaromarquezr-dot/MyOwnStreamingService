import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_core.dart';
import 'backend_api.dart';
import 'core/services/cinematic_title_metadata_service.dart';
import 'player.dart';
import 'song_audio_capture.dart';
import 'xray.dart';

class SongIdentificationScreen extends StatefulWidget {
  const SongIdentificationScreen({super.key});

  @override
  State<SongIdentificationScreen> createState() =>
      _SongIdentificationScreenState();
}

class _SongIdentificationScreenState extends State<SongIdentificationScreen> {
  final SongAudioCapture _capture = SongAudioCapture();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _visualTitleController = TextEditingController();
  Timer? _timer;
  int _secondsLeft = 10;
  bool _recording = false;
  bool _loading = false;
  bool _visualLoading = false;
  bool _cameraMode = false;
  String? _error;
  String? _message;
  Map<String, dynamic>? _identified;
  Uint8List? _capturedFrame;
  CinematicTitleMetadata? _visualMatch;
  MediaItem? _visualLibraryMatch;

  @override
  void dispose() {
    _timer?.cancel();
    _visualTitleController.dispose();
    unawaited(_cleanupRecording());
    super.dispose();
  }

  Future<void> _cleanupRecording() async {
    try {
      await _capture.dispose();
    } catch (_) {}
  }

  Future<void> _startRecognition() async {
    if (_recording || _loading) return;
    if (!AppController.instance.isBackendAuthenticated) {
      setState(() {
        _error = 'Sign in to your MyOwnStreamingService backend first.';
      });
      return;
    }
    try {
      await _capture.start();
      if (!mounted) {
        await _capture.dispose();
        return;
      }
      setState(() {
        _recording = true;
        _secondsLeft = 10;
        _error = null;
        _message =
            'Listening for up to 10 seconds. Keep the music audible near your microphone.';
        _identified = null;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() => _secondsLeft = (10 - timer.tick).clamp(0, 10).toInt());
        if (timer.tick >= 10) unawaited(_finishRecognition());
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not start microphone recording: $error');
      }
    }
  }

  Future<void> _finishRecognition() async {
    if (!_recording || _loading) return;
    _timer?.cancel();
    _timer = null;
    setState(() {
      _recording = false;
      _loading = true;
      _error = null;
      _message =
          'Checking the audio sample against the song-recognition provider…';
    });
    try {
      final sample = await _capture.stop();
      final payload = await AppController.instance.backendApi
          .identifySongFromAudio(sample.bytes, mimeType: sample.mimeType);
      if (payload['matched'] == true) {
        final profileId =
            AppController.instance.currentProfile?.id.trim() ?? '';
        final title = payload['title']?.toString().trim() ?? '';
        final artist = payload['artist']?.toString().trim() ?? '';
        if (profileId.isNotEmpty && title.isNotEmpty && artist.isNotEmpty) {
          try {
            await AppController.instance.backendApi.recordMusicExperience(
              profileId: profileId,
              title: title,
              artist: artist,
              album: payload['album']?.toString(),
              trackId: payload['trackId']?.toString() ??
                  payload['musicBrainzRecordingId']?.toString(),
              source: 'identify-song',
              eventType: 'identified',
              artworkUrl: payload['artworkUrl']?.toString(),
            );
          } catch (_) {
            // Recognition remains successful if the history write is temporarily unavailable.
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _identified = payload['matched'] == true
            ? Map<String, dynamic>.from(payload)
            : null;
        _message = payload['message']?.toString();
        _error = payload['success'] == false
            ? (payload['message']?.toString() ??
                'Song identification is not configured.')
            : null;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString().replaceFirst('BackendApiException: ', '');
        });
      }
    } finally {
      try {
        await _capture.dispose();
      } catch (_) {}
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openProvider(String? raw) async {
    final uri = Uri.tryParse(raw?.trim() ?? '');
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _captureFrame() async {
    if (_loading || _visualLoading) return;
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 82,
      );
      if (image == null || !mounted) return;
      final bytes = await image.readAsBytes();
      setState(() {
        _capturedFrame = bytes;
        _visualMatch = null;
        _visualLibraryMatch = null;
        _error = null;
        _message =
            'Frame captured. Confirm the title shown on the screen, or enter the title for X-Ray details.';
      });
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = 'Could not open the camera: ${error.toString()}');
      }
    }
  }

  Future<void> _lookupCapturedTitle() async {
    final title = _visualTitleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error =
          'Enter the movie or TV show title to look up X-Ray details.');
      return;
    }
    setState(() {
      _visualLoading = true;
      _error = null;
      _message = 'Checking title, cast and scene details…';
    });
    try {
      final movie = await CinematicTitleMetadataService.lookupTitle(
        title: title,
        isTv: false,
      );
      final match = movie ??
          await CinematicTitleMetadataService.lookupTitle(
            title: title,
            isTv: true,
          );
      if (!mounted) return;
      final libraryMatch = _findLibraryMatch(
        match?.title ?? title,
        isTv: match?.isTv,
        releaseYear: int.tryParse((match?.releaseDate ?? '').split('-').first),
      );
      setState(() {
        _visualMatch = match;
        _visualLibraryMatch = libraryMatch;
        _message = match == null
            ? 'No matching movie or TV show was found in the metadata catalog.'
            : libraryMatch == null
                ? 'Title details found. This title is not in your library.'
                : 'Title found in your library. Open Scene Companion or play it.';
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not look up the title: $error');
      }
    } finally {
      if (mounted) setState(() => _visualLoading = false);
    }
  }

  Future<void> _openAmazonSearch(String title) async {
    final uri = Uri.https(
      'www.amazon.com',
      '/s',
      <String, String>{'k': title},
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  MediaItem? _findLibraryMatch(
    String title, {
    bool? isTv,
    int? releaseYear,
  }) {
    final normalizedTitle = title.trim().toLowerCase();
    if (normalizedTitle.isEmpty) return null;
    for (final item in AppController.instance.library) {
      if (item.title.trim().toLowerCase() != normalizedTitle) continue;
      if (isTv != null && item.isSeries != isTv) continue;
      if (releaseYear != null &&
          item.releaseYear != null &&
          item.releaseYear != releaseYear) {
        continue;
      }
      return item;
    }
    return null;
  }

  void _openSceneCompanion(MediaItem media) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/app/scene-companion'),
        builder: (_) => XRayScreen(
          media: media,
          playbackPosition: ValueNotifier<Duration>(Duration.zero),
        ),
      ),
    );
  }

  void _playLibraryMedia(MediaItem media) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/app/firefly/play'),
        builder: (_) => PlayerScreen(media: media),
      ),
    );
  }

  void _openXRayForMedia(String title) {
    final match = _findLibraryMatch(title);
    if (match == null) {
      setState(() => _message =
          'Scene Companion is available when this title is in your library.');
      return;
    }
    _openSceneCompanion(match);
  }

  @override
  Widget build(BuildContext context) {
    final matched = _identified;
    final providerUrl = matched == null
        ? null
        : (matched['spotifyUrl']?.toString().trim().isNotEmpty == true
            ? matched['spotifyUrl']?.toString()
            : matched['songLink']?.toString());
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firefly'),
        actions: [
          IconButton(
            tooltip: 'X-Ray',
            onPressed: matched == null
                ? null
                : () => _openXRayForMedia(
                      matched['title']?.toString() ?? '',
                    ),
            icon: const Icon(Icons.radar_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const Text(
            'Listen to identify a song. For a movie or show, capture a temporary frame, confirm its title, then open Scene Companion or play the match from your library.',
            style: TextStyle(color: Colors.white70, height: 1.45),
          ),
          const SizedBox(height: 18),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(
                value: false,
                icon: Icon(Icons.graphic_eq_rounded),
                label: Text('Listen'),
              ),
              ButtonSegment<bool>(
                value: true,
                icon: Icon(Icons.photo_camera_rounded),
                label: Text('Camera'),
              ),
            ],
            selected: <bool>{_cameraMode},
            onSelectionChanged: (selection) {
              setState(() {
                _cameraMode = selection.first;
                _error = null;
                _message = null;
              });
            },
          ),
          const SizedBox(height: 14),
          if (_cameraMode) ...[
            Container(
              height: 220,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white12),
              ),
              child: _capturedFrame == null
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.center_focus_weak_rounded,
                              size: 52, color: Colors.white38),
                          SizedBox(height: 10),
                          Text('Frame your TV or show',
                              style: TextStyle(color: Colors.white60)),
                        ],
                      ),
                    )
                  : Image.memory(
                      _capturedFrame!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _visualLoading ? null : _captureFrame,
              icon: const Icon(Icons.camera_alt_rounded),
              label: const Text('Capture TV or radio screen'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _visualTitleController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _lookupCapturedTitle(),
              decoration: const InputDecoration(
                labelText: 'Movie or TV show title',
                hintText: 'Confirm or enter the title shown',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'The captured frame stays on this device and is not automatically recognized or uploaded. Confirm the title manually.',
              style:
                  TextStyle(color: Colors.white54, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _visualLoading ? null : _lookupCapturedTitle,
              icon: const Icon(Icons.radar_rounded),
              label: Text(_visualLoading ? 'Looking up…' : 'Open X-Ray'),
            ),
            if (_visualLoading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ],
          ] else
            FilledButton.icon(
              onPressed: _loading
                  ? null
                  : (_recording ? _finishRecognition : _startRecognition),
              icon: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded),
              label: Text(_recording
                  ? 'Identify now · ${_secondsLeft}s left'
                  : 'Listen and identify a song'),
            ),
          if (_recording) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(value: (10 - _secondsLeft) / 10),
          ],
          if (_loading) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(
              _error!,
              style: const TextStyle(
                color: Colors.orangeAccent,
                height: 1.4,
              ),
            ),
          ],
          if ((_message ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _message!,
              style: const TextStyle(color: Colors.white60, height: 1.4),
            ),
          ],
          if (matched != null) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.music_note_rounded),
                ),
                title: Text(
                  matched['title']?.toString() ?? 'Unknown title',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  <String>[
                    matched['artist']?.toString() ?? '',
                    if ((matched['album']?.toString() ?? '').trim().isNotEmpty)
                      matched['album'].toString(),
                    if ((matched['releaseDate']?.toString() ?? '')
                        .trim()
                        .isNotEmpty)
                      matched['releaseDate'].toString(),
                  ].where((value) => value.trim().isNotEmpty).join(' · '),
                ),
                trailing: IconButton(
                  tooltip: 'Open song source',
                  onPressed: () => _openProvider(providerUrl),
                  icon: const Icon(Icons.open_in_new_rounded),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _openXRayForMedia(matched['title']?.toString() ?? ''),
                    icon: const Icon(Icons.radar_rounded),
                    label: const Text('X-Ray'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () =>
                        _openAmazonSearch(matched['title']?.toString() ?? ''),
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text('Watch / Buy'),
                  ),
                ),
              ],
            ),
          ],
          if (_visualMatch != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _visualMatch!.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if ((_visualMatch!.releaseDate ?? '').isNotEmpty)
                      Text(
                        _visualMatch!.releaseDate!,
                        style: const TextStyle(color: Colors.white60),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      _visualMatch!.overview,
                      style:
                          const TextStyle(color: Colors.white70, height: 1.4),
                    ),
                    if (_visualMatch!.cast.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('X-Ray cast',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(
                        _visualMatch!.cast.take(8).join(' · '),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                    if (_visualMatch!.directors.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Directed by ${_visualMatch!.directors.join(', ')}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (_visualLibraryMatch case final libraryMatch?) ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _openSceneCompanion(libraryMatch),
                              icon: const Icon(Icons.radar_rounded),
                              label: const Text('Scene Companion'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _playLibraryMedia(libraryMatch),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Play from library'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Scene bookmarks are available from the player controls while watching.',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ] else
                      FilledButton.icon(
                        onPressed: () => _openAmazonSearch(_visualMatch!.title),
                        icon: const Icon(Icons.shopping_bag_outlined),
                        label: const Text('Search watch / buy options'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
