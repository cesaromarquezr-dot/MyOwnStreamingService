import 'package:material_ui/material_ui.dart';

/// Shared packaging styles used by Home, owned-media shelves, and details.
///
/// A missing format is deliberately presented as DIGITAL / NOT RECORDED rather
/// than silently pretending every title is a Blu-ray.
enum MediaCaseKind {
  dvd,
  bluRay,
  ultraHd,
  steelbook,
  bluRayDvdCombo,
  ultraHdBluRayCombo,
  collectorEdition,
  premiumBoxSet,
  slipcover,
  cd,
  slimCd,
  digipak,
  deluxeCd,
  doubleCd,
  vinyl,
  tvSeason,
  tvBox,
  multiDiscBox,
  collection,
  digital,
}

@immutable
class MediaCaseStyle {
  const MediaCaseStyle({
    required this.kind,
    required this.label,
    required this.color,
    required this.aspectRatio,
    this.depth = 1,
  });

  final MediaCaseKind kind;
  final String label;
  final Color color;

  /// Width / height ratio of the visible front cover.
  final double aspectRatio;
  final double depth;

  static const List<String> physicalFormatFilters = <String>[
    'DVD',
    'Blu-ray',
    '4K Ultra HD',
    'Blu-ray + DVD Combo',
    '4K Ultra HD + Blu-ray Combo',
    'Steelbook',
    "Collector's Edition",
    'Premium Box Set',
    'Slipcover Edition',
    'Audio CD',
    'Standard Jewel Case',
    'Slim Jewel Case',
    'Digipak',
    'Deluxe CD',
    'Double CD',
    'Multi-disc Box Set',
    'TV Season Box',
    'TV Series Box Set',
    'TV Collection',
    'Collection',
    'Vinyl',
    'Digital / not recorded',
  ];

  /// Normalizes format names recorded by ARM, MakeMKV, manual imports and
  /// older catalog payloads into one stable display/filter value.
  static String canonicalFormat(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return 'Digital / not recorded';

    final text = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if ((text.contains('4k') ||
            text.contains('uhd') ||
            text.contains('ultrahd')) &&
        text.contains('bluray') &&
        (text.contains('combo') || text.contains('plus'))) {
      return '4K Ultra HD + Blu-ray Combo';
    }
    if (text.contains('bluray') &&
        text.contains('dvd') &&
        (text.contains('combo') || text.contains('plus'))) {
      return 'Blu-ray + DVD Combo';
    }
    if (text.contains('steelbook') || text.contains('steelcase')) {
      return 'Steelbook';
    }
    if (text.contains('premiumbox') || text.contains('premiumset')) {
      return 'Premium Box Set';
    }
    if (text.contains('collector')) return "Collector's Edition";
    if (text.contains('slipcover')) return 'Slipcover Edition';
    if (text.contains('multidisc') || text.contains('multiplecd')) {
      return 'Multi-disc Box Set';
    }
    if (text.contains('doublecd') || text.contains('2cd')) return 'Double CD';
    if (text.contains('deluxecd') || text.contains('deluxecase')) {
      return 'Deluxe CD';
    }
    if (text.contains('digipak') || text.contains('digipack')) return 'Digipak';
    if (text.contains('slimjewel') ||
        text.contains('slimcase') ||
        text == 'slimcd') {
      return 'Slim Jewel Case';
    }
    if (text.contains('jewel') || text.contains('standardcdcase')) {
      return 'Standard Jewel Case';
    }
    if (text.contains('tvseason') || text.contains('seasonbox')) {
      return 'TV Season Box';
    }
    if (text.contains('seriesbox') || text.contains('completecollection')) {
      return 'TV Series Box Set';
    }
    if (text == 'tvbox') return 'TV Series Box Set';
    if (text == 'collection') return 'Collection';
    if (text.contains('4k') ||
        text.contains('uhd') ||
        text.contains('ultrahd')) {
      return '4K Ultra HD';
    }
    if (text.contains('bluray') || text == 'bd' || text.contains('blu ray')) {
      return 'Blu-ray';
    }
    if (text.contains('dvd') || text == 'video_ts') return 'DVD';
    if (text.contains('audiocd') ||
        text.contains('compactdisc') ||
        text == 'cd' ||
        text == 'cds' ||
        text.contains('musiccd')) {
      return 'Audio CD';
    }
    if (text.contains('vinyl') || text == 'lp' || text.contains('record')) {
      return 'Vinyl';
    }
    if (text.contains('season')) {
      return 'TV Collection';
    }
    if (text == 'owned' ||
        text == 'library' ||
        text == 'digital' ||
        text == 'unknown' ||
        text == 'other' ||
        text == 'notrecorded') {
      return 'Digital / not recorded';
    }
    return raw;
  }

  static MediaCaseStyle fromFormat(String? value) {
    switch (canonicalFormat(value)) {
      case 'DVD':
        return const MediaCaseStyle(
          kind: MediaCaseKind.dvd,
          label: 'DVD',
          color: Color(0xFF754126),
          aspectRatio: .70,
        );
      case 'Blu-ray':
        return const MediaCaseStyle(
          kind: MediaCaseKind.bluRay,
          label: 'BLU-RAY',
          color: Color(0xFF173E78),
          aspectRatio: .70,
        );
      case '4K Ultra HD':
        return const MediaCaseStyle(
          kind: MediaCaseKind.ultraHd,
          label: '4K ULTRA HD',
          color: Color(0xFF263D2F),
          aspectRatio: .70,
        );
      case 'Steelbook':
        return const MediaCaseStyle(
          kind: MediaCaseKind.steelbook,
          label: 'STEELBOOK',
          color: Color(0xFF394957),
          aspectRatio: .70,
          depth: 1.3,
        );
      case 'Blu-ray + DVD Combo':
        return const MediaCaseStyle(
          kind: MediaCaseKind.bluRayDvdCombo,
          label: 'BLU-RAY + DVD',
          color: Color(0xFF254D79),
          aspectRatio: .70,
          depth: 1.45,
        );
      case '4K Ultra HD + Blu-ray Combo':
        return const MediaCaseStyle(
          kind: MediaCaseKind.ultraHdBluRayCombo,
          label: '4K + BLU-RAY',
          color: Color(0xFF315340),
          aspectRatio: .70,
          depth: 1.5,
        );
      case "Collector's Edition":
        return const MediaCaseStyle(
          kind: MediaCaseKind.collectorEdition,
          label: 'COLLECTOR',
          color: Color(0xFF695333),
          aspectRatio: .70,
          depth: 1.65,
        );
      case 'Premium Box Set':
        return const MediaCaseStyle(
          kind: MediaCaseKind.premiumBoxSet,
          label: 'PREMIUM BOX',
          color: Color(0xFF504369),
          aspectRatio: .76,
          depth: 2,
        );
      case 'Slipcover Edition':
        return const MediaCaseStyle(
          kind: MediaCaseKind.slipcover,
          label: 'SLIP COVER',
          color: Color(0xFF3C5360),
          aspectRatio: .70,
          depth: 1.4,
        );
      case 'Audio CD':
        return const MediaCaseStyle(
          kind: MediaCaseKind.cd,
          label: 'CD',
          color: Color(0xFF59636A),
          aspectRatio: 1,
        );
      case 'Standard Jewel Case':
        return const MediaCaseStyle(
          kind: MediaCaseKind.cd,
          label: 'CD · JEWEL CASE',
          color: Color(0xFF59636A),
          aspectRatio: 1,
        );
      case 'Slim Jewel Case':
        return const MediaCaseStyle(
          kind: MediaCaseKind.slimCd,
          label: 'SLIM CD',
          color: Color(0xFF48606A),
          aspectRatio: 1,
          depth: .65,
        );
      case 'Digipak':
        return const MediaCaseStyle(
          kind: MediaCaseKind.digipak,
          label: 'DIGIPAK',
          color: Color(0xFF6B4D63),
          aspectRatio: 1,
          depth: 1.2,
        );
      case 'Deluxe CD':
        return const MediaCaseStyle(
          kind: MediaCaseKind.deluxeCd,
          label: 'DELUXE CD',
          color: Color(0xFF76613F),
          aspectRatio: 1,
          depth: 1.4,
        );
      case 'Double CD':
        return const MediaCaseStyle(
          kind: MediaCaseKind.doubleCd,
          label: '2 DISC CD',
          color: Color(0xFF485B72),
          aspectRatio: 1,
          depth: 1.5,
        );
      case 'Vinyl':
        return const MediaCaseStyle(
          kind: MediaCaseKind.vinyl,
          label: 'VINYL',
          color: Color(0xFF443B55),
          aspectRatio: 1,
        );
      case 'TV Season Box':
        return const MediaCaseStyle(
          kind: MediaCaseKind.tvSeason,
          label: 'TV SEASON',
          color: Color(0xFF315347),
          aspectRatio: .76,
          depth: 1.45,
        );
      case 'TV Series Box Set':
        return const MediaCaseStyle(
          kind: MediaCaseKind.tvBox,
          label: 'COMPLETE SERIES',
          color: Color(0xFF315347),
          aspectRatio: .76,
          depth: 1.9,
        );
      case 'TV Collection':
        return const MediaCaseStyle(
          kind: MediaCaseKind.tvBox,
          label: 'TV COLLECTION',
          color: Color(0xFF315347),
          aspectRatio: .76,
          depth: 1.6,
        );
      case 'Collection':
        return const MediaCaseStyle(
          kind: MediaCaseKind.collection,
          label: 'COLLECTION',
          color: Color(0xFF45413A),
          aspectRatio: .72,
        );
      case 'Multi-disc Box Set':
        return const MediaCaseStyle(
          kind: MediaCaseKind.multiDiscBox,
          label: 'MULTI-DISC',
          color: Color(0xFF514866),
          aspectRatio: .76,
          depth: 2,
        );
      case 'Digital / not recorded':
        return const MediaCaseStyle(
          kind: MediaCaseKind.digital,
          label: 'OWNED MEDIA',
          color: Color(0xFF3B3B40),
          aspectRatio: .70,
        );
      default:
        return const MediaCaseStyle(
          kind: MediaCaseKind.collection,
          label: 'COLLECTION',
          color: Color(0xFF45413A),
          aspectRatio: .72,
        );
    }
  }
}
