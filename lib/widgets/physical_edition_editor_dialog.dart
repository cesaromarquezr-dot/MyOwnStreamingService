import 'package:material_ui/material_ui.dart';

import '../models/media_case_style.dart';
import '../physical_edition_record.dart';

class PhysicalEditionEditorDialog extends StatefulWidget {
  const PhysicalEditionEditorDialog({
    super.key,
    required this.title,
    required this.initialRecord,
  });

  final String title;
  final PhysicalEditionRecord initialRecord;

  @override
  State<PhysicalEditionEditorDialog> createState() =>
      _PhysicalEditionEditorDialogState();
}

class _PhysicalEditionEditorDialogState
    extends State<PhysicalEditionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _editionController;
  late final TextEditingController _frontArtworkController;
  late final TextEditingController _backArtworkController;
  late final TextEditingController _spineArtworkController;
  late final TextEditingController _discArtworkController;
  late final TextEditingController _discCountController;
  late final TextEditingController _regionController;
  late final TextEditingController _colorController;
  late String _format;
  late String _condition;
  late String _material;
  late bool _ownsPhysicalCopy;

  static const _conditions = <String>[
    'Unknown',
    'Sealed',
    'Like new',
    'Very good',
    'Good',
    'Fair',
    'Damaged',
  ];

  static const _materials = <String>[
    'Plastic',
    'Steel',
    'Cardboard',
    'Paperboard',
    'Custom',
  ];

  @override
  void initState() {
    super.initState();
    final record = widget.initialRecord;
    final canonicalFormat = MediaCaseStyle.canonicalFormat(record.format);
    _format = MediaCaseStyle.physicalFormatFilters.contains(canonicalFormat)
        ? canonicalFormat
        : 'Digital / not recorded';
    _condition = record.packagingCondition;
    _material = record.material;
    _ownsPhysicalCopy = record.ownsPhysicalCopy;
    _editionController = TextEditingController(text: record.editionName);
    _frontArtworkController =
        TextEditingController(text: record.frontCoverArtworkUrl);
    _backArtworkController =
        TextEditingController(text: record.backCoverArtworkUrl);
    _spineArtworkController =
        TextEditingController(text: record.spineArtworkUrl);
    _discArtworkController = TextEditingController(text: record.discArtworkUrl);
    _discCountController =
        TextEditingController(text: record.discCount.toString());
    _regionController = TextEditingController(text: record.regionCode);
    _colorController = TextEditingController(text: record.colorHex);
  }

  @override
  void dispose() {
    _editionController.dispose();
    _frontArtworkController.dispose();
    _backArtworkController.dispose();
    _spineArtworkController.dispose();
    _discArtworkController.dispose();
    _discCountController.dispose();
    _regionController.dispose();
    _colorController.dispose();
    super.dispose();
  }

  String? _validateArtworkUrl(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return 'Enter an HTTP or HTTPS artwork URL.';
    }
    return null;
  }

  String? _validateDiscCount(String? value) {
    final count = int.tryParse(value?.trim() ?? '');
    if (count == null || count < 1 || count > 99) {
      return 'Enter a disc count from 1 to 99.';
    }
    return null;
  }

  String? _validateColor(String? value) {
    final hex = value?.trim() ?? '';
    if (!RegExp(r'^(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').hasMatch(hex)) {
      return 'Use 6 or 8 hexadecimal digits.';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_ownsPhysicalCopy && _format == 'Digital / not recorded') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Choose a physical package format for a physical copy.'),
        ),
      );
      return;
    }
    Navigator.of(context).pop(
      PhysicalEditionRecord(
        format: _format,
        ownsPhysicalCopy: _ownsPhysicalCopy,
        editionName: _editionController.text.trim(),
        frontCoverArtworkUrl: _frontArtworkController.text.trim(),
        backCoverArtworkUrl: _backArtworkController.text.trim(),
        spineArtworkUrl: _spineArtworkController.text.trim(),
        discArtworkUrl: _discArtworkController.text.trim(),
        discCount: int.parse(_discCountController.text.trim()),
        regionCode: _regionController.text.trim(),
        packagingCondition: _condition,
        material: _material,
        colorHex: _colorController.text.trim().toUpperCase(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Physical edition · ${widget.title}'),
        content: SizedBox(
          width: 520,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('I own this physical copy'),
                    subtitle: const Text(
                      'This is separate from digital playback access.',
                    ),
                    value: _ownsPhysicalCopy,
                    onChanged: (value) =>
                        setState(() => _ownsPhysicalCopy = value),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _format,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Package format',
                    ),
                    items: MediaCaseStyle.physicalFormatFilters
                        .map((format) => DropdownMenuItem(
                              value: format,
                              child: Text(format),
                            ))
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) setState(() => _format = value);
                    },
                  ),
                  TextFormField(
                    controller: _editionController,
                    decoration:
                        const InputDecoration(labelText: 'Edition name'),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _discCountController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Disc count'),
                          validator: _validateDiscCount,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _regionController,
                          decoration:
                              const InputDecoration(labelText: 'Region code'),
                        ),
                      ),
                    ],
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _condition,
                    decoration:
                        const InputDecoration(labelText: 'Packaging condition'),
                    items: _conditions
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ))
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) setState(() => _condition = value);
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue:
                        _materials.contains(_material) ? _material : 'Custom',
                    decoration: const InputDecoration(labelText: 'Material'),
                    items: _materials
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ))
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) setState(() => _material = value);
                    },
                  ),
                  TextFormField(
                    controller: _colorController,
                    decoration: const InputDecoration(
                      labelText: 'Case color (hex)',
                      hintText: 'FF243447',
                    ),
                    validator: _validateColor,
                  ),
                  for (final entry in <(String, TextEditingController)>[
                    ('Front cover artwork URL', _frontArtworkController),
                    ('Back cover artwork URL', _backArtworkController),
                    ('Spine artwork URL', _spineArtworkController),
                    ('Disc artwork URL', _discArtworkController),
                  ])
                    TextFormField(
                      controller: entry.$2,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(labelText: entry.$1),
                      validator: _validateArtworkUrl,
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _save,
            child: const Text('Save edition'),
          ),
        ],
      );
}
