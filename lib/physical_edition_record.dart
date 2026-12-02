import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_core.dart';

class PhysicalEditionRecord {
  const PhysicalEditionRecord({
    required this.format,
    required this.ownsPhysicalCopy,
    required this.editionName,
    required this.frontCoverArtworkUrl,
    required this.backCoverArtworkUrl,
    required this.spineArtworkUrl,
    required this.discArtworkUrl,
    required this.discCount,
    required this.regionCode,
    required this.packagingCondition,
    required this.material,
    required this.colorHex,
  });

  factory PhysicalEditionRecord.forMedia(MediaItem media) =>
      PhysicalEditionRecord(
        format: media.discType?.trim().isNotEmpty == true
            ? media.discType!.trim()
            : media.displayCaseFormat ?? 'Digital / not recorded',
        ownsPhysicalCopy: media.discType?.trim().isNotEmpty == true ||
            media.physicalReleaseId?.trim().isNotEmpty == true ||
            media.physicalDiscId?.trim().isNotEmpty == true,
        editionName: media.editionName ?? '',
        frontCoverArtworkUrl: media.imageUrl ?? '',
        backCoverArtworkUrl: '',
        spineArtworkUrl: '',
        discArtworkUrl: '',
        discCount: 1,
        regionCode: media.discRegion ?? '',
        packagingCondition: 'Unknown',
        material: 'Plastic',
        colorHex: 'FF243447',
      );

  PhysicalEditionRecord copyWith({
    String? format,
    bool? ownsPhysicalCopy,
    String? editionName,
    String? frontCoverArtworkUrl,
    String? backCoverArtworkUrl,
    String? spineArtworkUrl,
    String? discArtworkUrl,
    int? discCount,
    String? regionCode,
    String? packagingCondition,
    String? material,
    String? colorHex,
  }) =>
      PhysicalEditionRecord(
        format: format ?? this.format,
        ownsPhysicalCopy: ownsPhysicalCopy ?? this.ownsPhysicalCopy,
        editionName: editionName ?? this.editionName,
        frontCoverArtworkUrl: frontCoverArtworkUrl ?? this.frontCoverArtworkUrl,
        backCoverArtworkUrl: backCoverArtworkUrl ?? this.backCoverArtworkUrl,
        spineArtworkUrl: spineArtworkUrl ?? this.spineArtworkUrl,
        discArtworkUrl: discArtworkUrl ?? this.discArtworkUrl,
        discCount: discCount ?? this.discCount,
        regionCode: regionCode ?? this.regionCode,
        packagingCondition: packagingCondition ?? this.packagingCondition,
        material: material ?? this.material,
        colorHex: colorHex ?? this.colorHex,
      );

  final String format;
  final bool ownsPhysicalCopy;
  final String editionName;
  final String frontCoverArtworkUrl;
  final String backCoverArtworkUrl;
  final String spineArtworkUrl;
  final String discArtworkUrl;
  final int discCount;
  final String regionCode;
  final String packagingCondition;
  final String material;
  final String colorHex;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'format': format,
        'ownsPhysicalCopy': ownsPhysicalCopy,
        'editionName': editionName,
        'frontCoverArtworkUrl': frontCoverArtworkUrl,
        'backCoverArtworkUrl': backCoverArtworkUrl,
        'spineArtworkUrl': spineArtworkUrl,
        'discArtworkUrl': discArtworkUrl,
        'discCount': discCount,
        'regionCode': regionCode,
        'packagingCondition': packagingCondition,
        'material': material,
        'colorHex': colorHex,
      };

  factory PhysicalEditionRecord.fromJson(Map<String, dynamic> json) {
    final discCount = json['discCount'];
    if (discCount is! int || discCount < 1 || discCount > 99) {
      throw const FormatException('Physical edition disc count is invalid.');
    }

    String stringValue(String key) {
      final value = json[key];
      if (value is! String) {
        throw FormatException('Physical edition field "$key" is invalid.');
      }
      return value;
    }

    final physicalOwnership = json['ownsPhysicalCopy'];
    if (physicalOwnership is! bool) {
      throw const FormatException(
        'Physical edition ownership value is invalid.',
      );
    }

    return PhysicalEditionRecord(
      format: stringValue('format'),
      ownsPhysicalCopy: physicalOwnership,
      editionName: stringValue('editionName'),
      frontCoverArtworkUrl: stringValue('frontCoverArtworkUrl'),
      backCoverArtworkUrl: stringValue('backCoverArtworkUrl'),
      spineArtworkUrl: stringValue('spineArtworkUrl'),
      discArtworkUrl: stringValue('discArtworkUrl'),
      discCount: discCount,
      regionCode: stringValue('regionCode'),
      packagingCondition: stringValue('packagingCondition'),
      material: stringValue('material'),
      colorHex: stringValue('colorHex'),
    );
  }
}

abstract final class PhysicalEditionRecordStore {
  static String _key(String accountId, String profileId) =>
      'physical_edition_records:${Uri.encodeComponent(accountId)}:'
      '${Uri.encodeComponent(profileId)}';

  static Future<Map<String, PhysicalEditionRecord>> load({
    required String accountId,
    required String profileId,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_key(accountId, profileId));
    if (raw == null || raw.trim().isEmpty) {
      return <String, PhysicalEditionRecord>{};
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Physical edition records are malformed.');
    }

    final records = <String, PhysicalEditionRecord>{};
    for (final entry in decoded.entries) {
      if (entry.key is! String || entry.value is! Map) {
        throw const FormatException('Physical edition record is malformed.');
      }
      records[entry.key as String] = PhysicalEditionRecord.fromJson(
        Map<String, dynamic>.from(entry.value as Map),
      );
    }
    return records;
  }

  static Future<void> save({
    required String accountId,
    required String profileId,
    required String mediaId,
    required PhysicalEditionRecord record,
  }) async {
    final records = await load(accountId: accountId, profileId: profileId);
    records[mediaId] = record;
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _key(accountId, profileId),
      jsonEncode(<String, dynamic>{
        for (final entry in records.entries) entry.key: entry.value.toJson(),
      }),
    );
    if (!saved) {
      throw StateError('The physical edition record could not be saved.');
    }
  }
}
