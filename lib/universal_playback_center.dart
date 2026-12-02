import 'package:material_ui/material_ui.dart';

import 'app_core.dart';
import 'connected_command_center.dart' show PlaybackPreferencesScreen;
import 'device_features.dart';
import 'music.dart';
import 'playback_diagnostics_center.dart';
import 'playback_queue.dart';
import 'screens/my_media_hub_screen.dart';

class UniversalPlaybackCenterScreen extends StatelessWidget {
  const UniversalPlaybackCenterScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppController.instance;
    final playback = MusicPlaybackController.instance;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[app, playback]),
      builder: (context, _) {
        final profile = app.currentProfile;
        final resumableCount = app.library
            .where((media) =>
                media.isAccessibleTo(profile) &&
                app.getPlaybackProgress(media.id) > 0.01 &&
                app.getPlaybackProgress(media.id) < 0.95)
            .length;
        final activeTrack = playback.currentTrack;

        return Scaffold(
          appBar: AppBar(title: const Text('Universal Playback Center')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile?.name ?? 'No active profile',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$resumableCount video titles ready to resume · '
                        '${app.backendApi.isAuthenticated ? 'Profile progress sync is available across signed-in devices' : 'Progress is currently stored on this device'}',
                      ),
                      if (activeTrack != null) ...[
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            playback.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.music_note_rounded,
                          ),
                          title: Text(
                            playback.isPlaying
                                ? 'Listening now'
                                : 'Last selected track',
                          ),
                          subtitle: Text(
                            '${activeTrack.title} · ${activeTrack.artist}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            tooltip: playback.isPlaying
                                ? 'Pause music'
                                : 'Resume music',
                            onPressed: playback.isReady
                                ? () async {
                                    try {
                                      await playback.toggle();
                                    } catch (error) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Could not control music playback: $error',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                : null,
                            icon: Icon(
                              playback.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _action(
                context,
                icon: Icons.play_circle_outline_rounded,
                title: 'Continue Anywhere',
                subtitle:
                    'Resume profile progress and review recent playback across your library.',
                onTap: () => _open(context, const MyMediaHubScreen()),
              ),
              _action(
                context,
                icon: Icons.queue_music_rounded,
                title: 'Universal Queue',
                subtitle:
                    'Manage the current profile’s mixed movie, episode, album, and track queue.',
                onTap: () => _open(context, const PlaybackQueueScreen()),
              ),
              _action(
                context,
                icon: Icons.devices_rounded,
                title: 'Devices & Pairing',
                subtitle:
                    'Open registered-device and TV pairing tools; available controls depend on device support.',
                onTap: () => _open(context, const DeviceCenterScreen()),
              ),
              _action(
                context,
                icon: Icons.tune_rounded,
                title: 'Playback Preferences',
                subtitle:
                    'Set profile defaults for audio, subtitles, and playback behavior.',
                onTap: () => _open(context, const PlaybackPreferencesScreen()),
              ),
              _action(
                context,
                icon: Icons.troubleshoot_rounded,
                title: 'Playback Diagnostics',
                subtitle:
                    'Review guided troubleshooting checks for playback issues.',
                onTap: () =>
                    _open(context, const PlaybackDiagnosticsCenterScreen()),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _action(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      Card(
        child: ListTile(
          leading: CircleAvatar(child: Icon(icon)),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          isThreeLine: true,
          onTap: onTap,
        ),
      );
}
