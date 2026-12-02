import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_core.dart';
import 'core/services/profile_pin_service.dart';

/// Cinematic profile chooser inspired by streaming-service profile selectors.
///
/// The backdrop rotates through artwork from media that the account actually
/// owns and the highlighted profile is allowed to access. Preview/demo records
/// are deliberately excluded, and this screen never starts playback.
class CinematicProfileSelectionScreen extends StatefulWidget {
  final ValueChanged<BuildContext> onProfileSelected;
  final VoidCallback onOpened;

  const CinematicProfileSelectionScreen({
    super.key,
    required this.onProfileSelected,
    required this.onOpened,
  });

  @override
  State<CinematicProfileSelectionScreen> createState() =>
      _CinematicProfileSelectionScreenState();
}

class _CinematicProfileSelectionScreenState
    extends State<CinematicProfileSelectionScreen> {
  final AppController _controller = AppController.instance;
  String? _selectedProfileId;
  int _backdropIndex = 0;
  Timer? _backdropTimer;

  List<Profile> get _profiles =>
      _controller.currentAccount?.profiles ?? const <Profile>[];

  Profile? get _selectedProfile {
    final profiles = _profiles;
    if (profiles.isEmpty) return null;
    for (final profile in profiles) {
      if (profile.id == _selectedProfileId) return profile;
    }
    return profiles.first;
  }

  List<MediaItem> _ownedArtworkFor(Profile profile) {
    final items = _controller.library.where((media) {
      if (!_controller.isOwned(media.id) || !media.isAccessibleTo(profile)) {
        return false;
      }
      final source = media.addedSource.trim().toLowerCase();
      if (source == 'demo-preview' || source == 'preview-only') return false;
      final artwork = media.imageUrl?.trim() ?? '';
      if (artwork.isEmpty ||
          !(artwork.startsWith('https://') || artwork.startsWith('http://'))) {
        return false;
      }
      final kind = media.type.toLowerCase();
      return kind.contains('movie') ||
          kind.contains('film') ||
          kind.contains('show') ||
          kind.contains('series') ||
          kind.contains('album');
    }).toList(growable: false);
    return items..sort((a, b) => a.title.compareTo(b.title));
  }

  MediaItem? get _currentBackdropMedia {
    final profile = _selectedProfile;
    if (profile == null) return null;
    final items = _ownedArtworkFor(profile);
    if (items.isEmpty) return null;
    return items[_backdropIndex % items.length];
  }

  @override
  void initState() {
    super.initState();
    _selectedProfileId = _controller.currentProfile?.id ??
        (_profiles.isNotEmpty ? _profiles.first.id : null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onOpened();
    });
    _backdropTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted) return;
      final profile = _selectedProfile;
      if (profile == null || _ownedArtworkFor(profile).length < 2) return;
      setState(() => _backdropIndex++);
    });
  }

  @override
  void dispose() {
    _backdropTimer?.cancel();
    super.dispose();
  }

  void _highlightProfile(Profile profile) {
    if (_selectedProfileId == profile.id) return;
    setState(() {
      _selectedProfileId = profile.id;
      _backdropIndex = 0;
    });
  }

  Future<void> _enterProfile() async {
    final profile = _selectedProfile;
    final account = _controller.currentAccount;
    if (profile == null || account == null) return;

    if (profile.governance.profilePinEnabled) {
      final unlocked = await ProfilePinService.requestUnlock(
        context,
        accountId: account.id,
        profileId: profile.id,
        profileName: profile.name,
      );
      if (!mounted || !unlocked) return;
    }

    _controller.switchProfile(profile.id);
    widget.onProfileSelected(context);
  }

  Future<void> _createProfile() async {
    final account = _controller.currentAccount;
    if (account == null) return;
    if (account.profiles.length >= UserAccount.maxProfiles) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You have reached the profile limit.')),
      );
      return;
    }

    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create a profile'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 32,
          decoration: const InputDecoration(
            labelText: 'Profile name',
            hintText: 'Who will be watching?',
          ),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(nameController.text.trim()),
            child: const Text('Create profile'),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (!mounted || name == null || name.trim().isEmpty) return;

    _controller.addProfile(name.trim());
    final updatedProfiles = _profiles;
    if (updatedProfiles.isEmpty) return;
    Profile? created;
    for (final candidate in updatedProfiles.reversed) {
      if (candidate.name.trim() == name.trim()) {
        created = candidate;
        break;
      }
    }
    created ??= updatedProfiles.last;
    setState(() {
      _selectedProfileId = created!.id;
      _backdropIndex = 0;
    });
  }

  Widget _avatar(Profile profile, {double size = 48}) {
    final avatar = profile.avatarUrl?.trim() ?? '';
    if (avatar.startsWith('https://') || avatar.startsWith('http://')) {
      return ClipOval(
        child: Image.network(
          avatar,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallbackAvatar(profile, size),
        ),
      );
    }
    return _fallbackAvatar(profile, size);
  }

  Widget _fallbackAvatar(Profile profile, double size) {
    final trimmedName = profile.name.trim();
    final initial =
        trimmedName.isEmpty ? '?' : trimmedName.substring(0, 1).toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: .10),
        border: Border.all(color: Colors.white.withValues(alpha: .18)),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: size * .42,
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _profileTile(Profile profile, {bool compact = false}) {
    final selected = profile.id == _selectedProfileId;
    final accent = Theme.of(context).colorScheme.primary;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - progress)),
          child: child,
        ),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        margin: EdgeInsets.only(bottom: compact ? 0 : 10),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white.withValues(alpha: .15)
              : Colors.white.withValues(alpha: .055),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? accent : Colors.white.withValues(alpha: .09),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _highlightProfile(profile),
          child: Padding(
            padding: EdgeInsets.all(compact ? 10 : 12),
            child: Row(
              mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
              children: [
                AnimatedScale(
                  duration: const Duration(milliseconds: 260),
                  scale: selected ? 1.08 : 1,
                  child: _avatar(profile, size: compact ? 42 : 52),
                ),
                const SizedBox(width: 12),
                if (!compact)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15)),
                        const SizedBox(height: 3),
                        Text(selected ? 'Selected profile' : 'Select profile',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: .60),
                                fontSize: 11)),
                      ],
                    ),
                  )
                else
                  Text(profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                if (selected && !compact) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_circle_rounded, color: accent, size: 20),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _backdropLayer(MediaItem? media) {
    final imageUrl = media?.imageUrl?.trim() ?? '';
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 1000),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: imageUrl.isEmpty
          ? Container(
              key: const ValueKey<String>('empty-profile-backdrop'),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF29213B), Color(0xFF08090D)],
                ),
              ),
            )
          : TweenAnimationBuilder<double>(
              key: ValueKey<String>(imageUrl),
              tween: Tween<double>(begin: 1.055, end: 1.0),
              duration: const Duration(seconds: 7),
              curve: Curves.easeOutCubic,
              builder: (context, scale, child) => Transform.scale(
                scale: scale,
                child: child,
              ),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF11131A),
                ),
              ),
            ),
    );
  }

  Widget _selectedMediaCaption(MediaItem? media) {
    if (media == null) {
      return const Text(
        'Your owned movies, shows and albums will bring this screen to life.',
        style: TextStyle(color: Colors.white70, height: 1.4),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('FEATURED FROM YOUR LIBRARY',
            style: TextStyle(
                color: Colors.white70,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4)),
        const SizedBox(height: 6),
        Text(media.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(media.type,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _animatedSelectedMediaCaption(MediaItem? media) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 650),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, .12),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey<String>(media?.id ?? 'empty-owned-media-caption'),
          child: _selectedMediaCaption(media),
        ),
      );

  Widget _createProfileButton({bool compact = false}) {
    return OutlinedButton.icon(
      onPressed: _createProfile,
      icon: const Icon(Icons.add_rounded),
      label: Text(compact ? 'Add' : 'Create profile'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: .28)),
        padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18, vertical: compact ? 10 : 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _continueButton() {
    final profile = _selectedProfile;
    return FilledButton.icon(
      onPressed: profile == null ? null : _enterProfile,
      icon: const Icon(Icons.play_arrow_rounded),
      label: Text(
          profile == null ? 'Choose a profile' : 'Continue as ${profile.name}'),
      style: FilledButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profiles = _profiles;
    final profile = _selectedProfile;
    final media = _currentBackdropMedia;
    final isWide = MediaQuery.sizeOf(context).width >= 820;

    return Scaffold(
      backgroundColor: const Color(0xFF08090D),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: _backdropLayer(media)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    const Color(0xFF050609).withValues(alpha: .98),
                    const Color(0xFF050609).withValues(alpha: .78),
                    const Color(0xFF050609).withValues(alpha: .22),
                  ],
                  stops: const [0, .48, 1],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    const Color(0xFF050609).withValues(alpha: .97),
                    Colors.transparent,
                  ],
                  stops: const [.03, .72],
                ),
              ),
            ),
          ),
          SafeArea(
            child: isWide
                ? _buildWideLayout(profiles, profile, media)
                : _buildCompactLayout(profiles, profile, media),
          ),
        ],
      ),
    );
  }

  Widget _buildWideLayout(
      List<Profile> profiles, Profile? profile, MediaItem? media) {
    return Row(
      children: [
        SizedBox(
          width: 310,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('MY OWN STREAMING SERVICE',
                    style: TextStyle(
                        color: Colors.white60,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5)),
                const SizedBox(height: 34),
                const Text('Who is watching?',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Choose a profile to continue',
                    style: TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 24),
                Expanded(
                  child: profiles.isEmpty
                      ? const Center(
                          child: Text('Create your first profile to begin.',
                              style: TextStyle(color: Colors.white70)))
                      : ListView.builder(
                          itemCount: profiles.length,
                          itemBuilder: (_, index) =>
                              _profileTile(profiles[index]),
                        ),
                ),
                _createProfileButton(),
              ],
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(36, 28, 42, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Spacer(),
                if (profile != null)
                  Row(
                    children: [
                      _avatar(profile, size: 58),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(profile.name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                const SizedBox(height: 18),
                _animatedSelectedMediaCaption(media),
                const SizedBox(height: 22),
                _continueButton(),
                const SizedBox(height: 14),
                Text(
                  profiles.isEmpty
                      ? 'Create a profile to personalize your library.'
                      : '${profiles.length} profile${profiles.length == 1 ? '' : 's'} on this account',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactLayout(
      List<Profile> profiles, Profile? profile, MediaItem? media) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Who is watching?',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('Choose a profile to continue',
              style: TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 16),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: profiles.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) =>
                  _profileTile(profiles[index], compact: true),
            ),
          ),
          const SizedBox(height: 10),
          _createProfileButton(compact: true),
          const Spacer(),
          if (profile != null)
            Text(profile.name,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          _animatedSelectedMediaCaption(media),
          const SizedBox(height: 18),
          _continueButton(),
        ],
      ),
    );
  }
}
