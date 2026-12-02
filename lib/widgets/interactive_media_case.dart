import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_core.dart';
import '../models/media_case_style.dart';
import 'media_case_3d_view.dart';
import 'media_disc_3d_view.dart';

class InteractiveMediaCase extends StatefulWidget {
  const InteractiveMediaCase({
    super.key,
    required this.media,
    required this.format,
    this.width = 124,
    this.height = 166,
    this.frontArtworkUrl,
    this.backArtworkUrl,
    this.spineArtworkUrl,
    this.discArtworkUrl,
    this.caseColor,
    this.material = 'Plastic',
    this.editionName,
    this.regionCode,
    this.packagingCondition,
    this.discCount = 1,
    this.onOpenMedia,
  });

  final MediaItem media;
  final String format;
  final double width;
  final double height;
  final String? frontArtworkUrl;
  final String? backArtworkUrl;
  final String? spineArtworkUrl;
  final String? discArtworkUrl;
  final int? caseColor;
  final String material;
  final String? editionName;
  final String? regionCode;
  final String? packagingCondition;
  final int discCount;
  final VoidCallback? onOpenMedia;

  @override
  State<InteractiveMediaCase> createState() => _InteractiveMediaCaseState();
}

class _InteractiveMediaCaseState extends State<InteractiveMediaCase>
    with TickerProviderStateMixin {
  late final AnimationController _flipController;
  late final AnimationController _openController;
  int _face = 0;
  int _fromFace = 0;
  int _toFace = 1;
  bool _flipping = false;
  Offset _tilt = Offset.zero;

  MediaCaseStyle get _style => MediaCaseStyle.fromFormat(widget.format);
  Color get _caseColor => Color(widget.caseColor ?? _style.color.toARGB32());

  double get _caseHeight =>
      _style.aspectRatio >= .95 ? widget.width : widget.height;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _openController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    _openController.dispose();
    super.dispose();
  }

  Future<void> _cycleFace() async {
    if (_openController.value > 0) {
      await _openController.reverse();
    }
    if (!mounted || _flipping) return;
    setState(() {
      _fromFace = _face;
      _toFace = (_face + 1) % 3;
      _flipping = true;
    });
    await _flipController.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _face = _toFace;
      _flipping = false;
    });
    _flipController.reset();
  }

  Future<void> _toggleOpen() async {
    if (_openController.isAnimating) return;
    if (_openController.value > 0) {
      await _openController.reverse();
    } else {
      await _openController.forward();
    }
  }

  void _updateTilt(Offset localPosition, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final nextTilt = Offset(
      ((localPosition.dx / size.width) - .5) * .18,
      -((localPosition.dy / size.height) - .5) * .14,
    );
    if ((nextTilt - _tilt).distance < .01) return;
    setState(() => _tilt = nextTilt);
  }

  Widget _buildFace(int face) {
    if (face == 0) {
      return MediaCase3DView(
        title: widget.media.title,
        media: widget.media,
        imageUrl: widget.frontArtworkUrl,
        format: widget.format,
        caseColor: widget.caseColor ?? _style.color.toARGB32(),
        caseMaterial: widget.material,
        year: widget.media.releaseYear,
        width: widget.width,
        height: widget.height,
      );
    }
    if (face == 1) return _buildSpine();
    return _buildBack();
  }

  Widget _buildSpine() {
    final color = _caseColor;
    final spineWidth = (widget.width * .22).clamp(24.0, 38.0).toDouble();
    return SizedBox(
      width: widget.width + 8,
      height: _caseHeight,
      child: Center(
        child: Container(
          width: spineWidth,
          height: _caseHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.white38),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 9,
                offset: Offset(3, 5),
              ),
            ],
            image: _validArtwork(widget.spineArtworkUrl)
                ? DecorationImage(
                    image: NetworkImage(widget.spineArtworkUrl!.trim()),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: RotatedBox(
            quarterTurns: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '${widget.media.title}${widget.editionName?.trim().isNotEmpty == true ? '  ·  ${widget.editionName!.trim()}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBack() => SizedBox(
        width: widget.width + 8,
        height: _caseHeight,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _caseColor,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: Colors.white38),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 9,
                offset: Offset(3, 5),
              ),
            ],
            image: _validArtwork(widget.backArtworkUrl)
                ? DecorationImage(
                    image: NetworkImage(widget.backArtworkUrl!.trim()),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .44),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.media.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Expanded(
                    child: Text(
                      widget.media.description?.trim().isNotEmpty == true
                          ? widget.media.description!.trim()
                          : 'Back cover artwork and edition details can be added to this physical edition.',
                      maxLines: 8,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        height: 1.25,
                      ),
                    ),
                  ),
                  Text(
                    _style.label,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (widget.editionName?.trim().isNotEmpty == true)
                    Text(
                      widget.editionName!.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                      ),
                    ),
                  Text(
                    [
                      '${widget.discCount} ${widget.discCount == 1 ? 'disc' : 'discs'}',
                      widget.material,
                      if (widget.regionCode?.trim().isNotEmpty == true)
                        'Region ${widget.regionCode!.trim()}',
                      if (widget.packagingCondition?.trim().isNotEmpty == true)
                        widget.packagingCondition!.trim(),
                      if (_episodeCount > 0) '$_episodeCount episodes',
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _barcode(),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _barcode() => SizedBox(
        height: 18,
        child: Row(
          children: List<Widget>.generate(25, (index) {
            final thick = index % 4 == 0 || index % 7 == 0;
            return Expanded(
              flex: thick ? 2 : 1,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: .5),
                color: Colors.white,
              ),
            );
          }),
        ),
      );

  Widget _buildOpenCase() {
    final discSize = (widget.width * .72).clamp(76.0, 116.0).toDouble();
    final progress = Curves.easeInOutCubic.transform(_openController.value);
    return SizedBox(
      width: widget.width + discSize + 16,
      height: _caseHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 2,
            child: Container(
              width: widget.width + 8,
              height: _caseHeight - 4,
              decoration: BoxDecoration(
                color: _caseColor.withValues(alpha: .55),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white30),
              ),
            ),
          ),
          Positioned(
            left: 6 + progress * (widget.width * .86),
            top: (_caseHeight - discSize) / 2,
            child: Transform.rotate(
              angle: progress * 1.25,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  MediaDisc3DView(
                    label: widget.discCount > 1
                        ? 'DISC 1 / ${widget.discCount}'
                        : 'DISC 1',
                    size: discSize,
                    color: _caseColor.withValues(alpha: .78),
                  ),
                  if (_validArtwork(widget.discArtworkUrl))
                    ClipOval(
                      child: Image.network(
                        widget.discArtworkUrl!.trim(),
                        width: discSize * .58,
                        height: discSize * .58,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .002)
                ..rotateY(-progress * 1.1),
              child: _buildFace(0),
            ),
          ),
        ],
      ),
    );
  }

  bool _validArtwork(String? value) {
    final uri = Uri.tryParse(value?.trim() ?? '');
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  int get _episodeCount => widget.media.seasons.fold<int>(
        0,
        (total, season) {
          final episodes = season['episodes'];
          return total + (episodes is List ? episodes.length : 0);
        },
      );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_flipController, _openController]),
        builder: (context, _) {
          final isOpen = _openController.value > 0;
          final caseVisual = isOpen ? _buildOpenCase() : _buildClosedCase();
          final openWidth = widget.width +
              (widget.width * .72).clamp(76.0, 116.0).toDouble() +
              16;
          final closedWidth = widget.width + 8;

          return MouseRegion(
            cursor: SystemMouseCursors.click,
            onHover: (event) => _updateTilt(
              event.localPosition,
              Size(isOpen ? openWidth : closedWidth, _caseHeight),
            ),
            onExit: (_) => setState(() => _tilt = Offset.zero),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: isOpen ? openWidth : closedWidth,
                  height: _caseHeight,
                  child: GestureDetector(
                    onTap: _cycleFace,
                    onPanUpdate: (details) => _updateTilt(
                      details.localPosition,
                      Size(closedWidth, _caseHeight),
                    ),
                    child: caseVisual,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Rotate case',
                      visualDensity: VisualDensity.compact,
                      onPressed: _cycleFace,
                      icon: const Icon(Icons.rotate_right_rounded),
                    ),
                    IconButton(
                      tooltip: isOpen
                          ? 'Close case'
                          : 'Open case and slide out disc',
                      visualDensity: VisualDensity.compact,
                      onPressed: _toggleOpen,
                      icon: Icon(isOpen
                          ? Icons.close_fullscreen_rounded
                          : Icons.open_in_full_rounded),
                    ),
                    IconButton(
                      tooltip: 'Open media details',
                      visualDensity: VisualDensity.compact,
                      onPressed: widget.onOpenMedia,
                      icon: const Icon(Icons.info_outline_rounded),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );

  Widget _buildClosedCase() => AnimatedBuilder(
        animation: _flipController,
        builder: (context, _) {
          final progress = _flipController.value;
          final face = !_flipping
              ? _face
              : progress < .5
                  ? _fromFace
                  : _toFace;
          final angle = !_flipping
              ? 0.0
              : progress < .5
                  ? progress * math.pi
                  : (1 - progress) * math.pi;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .002)
              ..rotateX(_tilt.dy)
              ..rotateY(_tilt.dx + angle),
            child: _buildFace(face),
          );
        },
      );
}
