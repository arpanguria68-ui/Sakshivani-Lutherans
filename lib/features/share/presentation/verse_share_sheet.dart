import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_theme.dart';
import '../../home/domain/verse_background_settings.dart';
import '../../onboarding/presentation/widgets/awassi_sheep_mascot.dart';
import '../../settings/presentation/widgets/supporter_sheet.dart';
import '../domain/share_aspect_rules.dart';
import '../../../shared/widgets/error_boundary.dart';

/// Opens the upgraded Bilingual WhatsApp Status Share Studio.
Future<void> showVerseShareSheet(
  BuildContext context, {
  required String quote,
  String? secondaryQuote,
  required String reference,
  String? backgroundAsset,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext ctx) => _VerseShareSheet(
      quote: quote,
      secondaryQuote: secondaryQuote,
      reference: reference,
      backgroundAsset: backgroundAsset,
    ),
  );
}

enum _ShareTemplate {
  terracotta('Terracotta'),
  cream('Cream'),
  midnight('Midnight'),
  sunrise('Sunrise'),
  photo('Photo'),
  customPhoto('My Photo');

  const _ShareTemplate(this.label);
  final String label;
}

enum _StampKind {
  cross('Cross'),
  dove('Dove'),
  sheep('Sheep'),
  none('None');

  const _StampKind(this.label);
  final String label;
}

enum _OccasionKind {
  verseOfDay('Verse', 'आज का वचन'),
  goodMorning('Morning', 'सुप्रभात · Good Morning'),
  blessedSunday('Sunday', 'शुभ रविवार · Blessed Sunday'),
  inPrayer('Prayer', 'प्रार्थना में याद · In Prayer'),
  birthday('Birthday', 'जन्मदिन आशीष · Birthday'),
  none('No header', '');

  const _OccasionKind(this.chipLabel, this.headerText);
  final String chipLabel;
  final String headerText;
}

enum _LangMode {
  primary('Original'),
  bilingual('Both'),
  secondary('2nd Line');

  const _LangMode(this.label);
  final String label;
}

class _VerseShareSheet extends StatefulWidget {
  const _VerseShareSheet({
    required this.quote,
    this.secondaryQuote,
    required this.reference,
    this.backgroundAsset,
  });

  final String quote;
  final String? secondaryQuote;
  final String reference;
  final String? backgroundAsset;

  @override
  State<_VerseShareSheet> createState() => _VerseShareSheetState();
}

class _VerseShareSheetState extends State<_VerseShareSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  _ShareTemplate _template = _ShareTemplate.terracotta;
  SocialAspectPreset _preset = SocialAspectPreset.story9x16;
  _StampKind _stamp = _StampKind.cross;
  _OccasionKind _occasion = _OccasionKind.verseOfDay;
  _LangMode _langMode = _LangMode.primary;
  late String _primaryText;
  late String _secondaryText;
  late String _referenceText;
  String _noteText = '';
  String _authorName = '';
  String _churchName = '';
  double _fontScale = 1.0;
  bool _showBrand = true;
  bool _isSupporter = false;
  bool _showFrame = true;
  bool _alignLeft = false;
  bool _exporting = false;

  // Custom user photo state + rule-based aspect ratio framing
  late String _selectedBgAsset;
  Uint8List? _customPhotoBytes;
  int _customPhotoWidth = 0;
  int _customPhotoHeight = 0;
  PhotoFitMode _photoFit = PhotoFitMode.cover;
  double _focalX = 0.0;
  double _focalY = 0.0;
  double _photoDimmer = 0.56;

  static const String _kAuthorName = 'share.author_name';
  static const String _kChurchName = 'share.church_name';

  bool get _effectiveShowBrand => !_isSupporter || _showBrand;

  AspectRuleEvaluation? get _photoEvaluation {
    if (_customPhotoBytes == null || _customPhotoWidth <= 0 || _customPhotoHeight <= 0) {
      return null;
    }
    return evaluatePhotoForPreset(
      imageWidth: _customPhotoWidth,
      imageHeight: _customPhotoHeight,
      preset: _preset,
    );
  }

  @override
  void initState() {
    super.initState();
    _selectedBgAsset = widget.backgroundAsset ?? VerseBackgroundSettings.defaultOrder.first;
    _primaryText = widget.quote;
    _secondaryText = widget.secondaryQuote ?? '';
    _referenceText = widget.reference;
    if (_secondaryText.isNotEmpty) {
      _langMode = _LangMode.bilingual;
    }
    _loadPersonalization();
  }

  Future<void> _loadPersonalization() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _authorName = prefs.getString(_kAuthorName) ?? '';
        _churchName = prefs.getString(_kChurchName) ?? '';
        _isSupporter = prefs.getBool('ad_free') ?? false;
      });
    } catch (_) {
      // Ignore gracefully if prefs are unavailable.
    }
  }

  Future<void> _pickCustomPhoto(ImageSource source) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        maxWidth: 2400,
        maxHeight: 2400,
        imageQuality: 92,
      );
      if (picked == null) return;
      final Uint8List bytes = await picked.readAsBytes();
      final ui.Image decoded = await decodeImageFromList(bytes);
      final int w = decoded.width;
      final int h = decoded.height;
      decoded.dispose();
      final AspectRuleEvaluation eval = evaluatePhotoForPreset(
        imageWidth: w,
        imageHeight: h,
        preset: _preset,
      );
      if (!mounted) return;
      setState(() {
        _customPhotoBytes = bytes;
        _customPhotoWidth = w;
        _customPhotoHeight = h;
        _template = _ShareTemplate.customPhoto;
        _photoFit = eval.recommendedFit;
        _focalX = 0.0;
        _focalY = 0.0;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e, fallback: 'Could not open this photo. Please try another image.'))),
        );
      }
    }
  }

  void _showPhotoSourcePicker() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickCustomPhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take a photo'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickCustomPhoto(ImageSource.camera);
                },
              ),
              if (_customPhotoBytes != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: const Text('Remove custom photo'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    setState(() {
                      _customPhotoBytes = null;
                      _customPhotoWidth = 0;
                      _customPhotoHeight = 0;
                      if (_template == _ShareTemplate.customPhoto) {
                        _template = _ShareTemplate.terracotta;
                      }
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPersonalizeDialog() async {
    final TextEditingController nameCtrl = TextEditingController(text: _authorName);
    final TextEditingController churchCtrl = TextEditingController(text: _churchName);
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Personalize Card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Your name (e.g. Arpan)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: churchCtrl,
              decoration: const InputDecoration(
                labelText: 'Church / Parish (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      final String n = nameCtrl.text.trim();
      final String c = churchCtrl.text.trim();
      setState(() {
        _authorName = n;
        _churchName = c;
      });
      try {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kAuthorName, n);
        await prefs.setString(_kChurchName, c);
      } catch (_) {
        // Ignore gracefully.
      }
    }
    nameCtrl.dispose();
    churchCtrl.dispose();
  }

  String get _composedPlainText {
    final List<String> parts = <String>[];
    if (_langMode != _LangMode.secondary && _primaryText.trim().isNotEmpty) {
      parts.add(_primaryText.trim());
    }
    if (_langMode != _LangMode.primary && _secondaryText.trim().isNotEmpty) {
      parts.add(_secondaryText.trim());
    }
    if (_noteText.trim().isNotEmpty) {
      parts.add(_noteText.trim());
    }
    parts.add('— $_referenceText');
    if (_effectiveShowBrand) {
      parts.add('Made with Sakshi Vani');
    }
    return parts.join('\n');
  }

  Future<void> _openEditDialog() async {
    final TextEditingController primaryCtrl = TextEditingController(text: _primaryText);
    final TextEditingController secondaryCtrl = TextEditingController(text: _secondaryText);
    final TextEditingController refCtrl = TextEditingController(text: _referenceText);
    final TextEditingController noteCtrl = TextEditingController(text: _noteText);

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Edit Quote & Note'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: primaryCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Primary quote (HI / EN)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: secondaryCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Second language line (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: refCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reference',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Personal reflection / blessing (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        _primaryText = primaryCtrl.text.trim().isEmpty ? _primaryText : primaryCtrl.text.trim();
        _secondaryText = secondaryCtrl.text.trim();
        _referenceText = refCtrl.text.trim().isEmpty ? _referenceText : refCtrl.text.trim();
        _noteText = noteCtrl.text.trim();
        if (_secondaryText.isNotEmpty && _langMode == _LangMode.primary) {
          _langMode = _LangMode.bilingual;
        }
      });
    }
    primaryCtrl.dispose();
    secondaryCtrl.dispose();
    refCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _shareImage() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    HapticFeedback.lightImpact();

    try {
      final RenderRepaintBoundary? boundary =
          _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Preview not ready yet.');
      }
      final double pr = exportPixelRatio(boundary.size.width, _preset);
      final ui.Image image = await boundary.toImage(pixelRatio: pr);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Could not encode PNG image.');
      }
      final Directory dir = await getTemporaryDirectory();
      final File out = File(
        p.join(dir.path, 'sakshivani_status_${DateTime.now().millisecondsSinceEpoch}.png'),
      );
      await out.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      await Share.shareXFiles(
        <XFile>[XFile(out.path, mimeType: 'image/png')],
        text: _composedPlainText,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e, fallback: 'Could not export image. Please try again.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _shareText() {
    HapticFeedback.selectionClick();
    Share.share(_composedPlainText);
  }

  void _copyText() {
    HapticFeedback.selectionClick();
    Clipboard.setData(ClipboardData(text: _composedPlainText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Quote copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<_ShareTemplate> templates = _ShareTemplate.values.where((_ShareTemplate t) {
      if (t == _ShareTemplate.customPhoto) return _customPhotoBytes != null;
      return true;
    }).toList(growable: false);

    final AspectRuleEvaluation? photoEval =
        _template == _ShareTemplate.customPhoto ? _photoEvaluation : null;
    final bool canPanPhoto = _template == _ShareTemplate.customPhoto &&
        _customPhotoBytes != null &&
        _photoFit == PhotoFitMode.cover;

    final String showPrimary = _langMode == _LangMode.secondary ? '' : _primaryText;
    final String showSecondary = _langMode == _LangMode.primary ? '' : _secondaryText;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Top bar: title + ratio pills + edit
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Status Studio',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Personalize name & church',
                    icon: const Icon(Icons.person_outline_rounded),
                    onPressed: _openPersonalizeDialog,
                  ),
                  IconButton(
                    tooltip: 'Edit quote & note',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: _openEditDialog,
                  ),
                  IconButton(
                    tooltip: 'Copy text',
                    icon: const Icon(Icons.copy_outlined),
                    onPressed: _copyText,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Live preview card (9:16, 4:5, 1:1, or 16:9)
              Center(
                child: GestureDetector(
                  onTap: _openEditDialog,
                  onPanUpdate: canPanPhoto
                      ? (DragUpdateDetails d) {
                          final double w = _preset.previewWidth;
                          setState(() {
                            _focalX = (_focalX - d.delta.dx / (w * 0.5)).clamp(-1.0, 1.0);
                            _focalY = (_focalY - d.delta.dy / (w * 0.5)).clamp(-1.0, 1.0);
                          });
                        }
                      : null,
                  child: SizedBox(
                    width: _preset.previewWidth,
                    child: AspectRatio(
                      aspectRatio: _preset.aspectRatio,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: RepaintBoundary(
                          key: _boundaryKey,
                          child: _StatusPoster(
                            template: _template,
                            primaryQuote: showPrimary,
                            secondaryQuote: showSecondary,
                            note: _noteText,
                            reference: _referenceText,
                            occasionHeader: _occasion.headerText,
                            authorName: _authorName,
                            churchName: _churchName,
                            backgroundAsset: _selectedBgAsset,
                            customPhotoBytes: _customPhotoBytes,
                            photoFit: _photoFit,
                            photoAlignment: Alignment(_focalX, _focalY),
                            photoDimmer: _photoDimmer,
                            stamp: _stamp,
                            fontScale: _fontScale,
                            showBrand: _effectiveShowBrand,
                            showFrame: _showFrame,
                            alignLeft: _alignLeft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (photoEval != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: (photoEval.needsFitAdjustment || photoEval.isLowResolution)
                        ? const Color(0xFFC17D3C).withValues(alpha: 0.16)
                        : const Color(0xFF4B643B).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        photoEval.isMatched
                            ? Icons.check_circle_outline_rounded
                            : Icons.crop_outlined,
                        size: 16,
                        color: photoEval.isMatched
                            ? const Color(0xFF4B643B)
                            : const Color(0xFF93452B),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          photoEval.message,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (photoEval.suggestedPreset != _preset)
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _preset = photoEval.suggestedPreset;
                              final AspectRuleEvaluation? updated = _photoEvaluation;
                              if (updated != null) {
                                _photoFit = updated.recommendedFit;
                              }
                            });
                          },
                          child: Text('Match ${photoEval.suggestedPreset.label}'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    ...PhotoFitMode.values.map((PhotoFitMode m) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(m.label),
                            selected: _photoFit == m,
                            onSelected: (_) => setState(() => _photoFit = m),
                          ),
                        )),
                    const SizedBox(width: 4),
                    const Icon(Icons.brightness_6_outlined, size: 16),
                    Expanded(
                      child: Slider(
                        value: _photoDimmer,
                        min: 0.25,
                        max: 0.85,
                        onChanged: (double v) => setState(() => _photoDimmer = v),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              // Social aspect ratio switcher
              Wrap(
                spacing: 6,
                alignment: WrapAlignment.center,
                children: SocialAspectPreset.values.map((SocialAspectPreset r) {
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(r.label),
                    selected: _preset == r,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _preset = r;
                        final AspectRuleEvaluation? ev = _photoEvaluation;
                        if (ev != null && _template == _ShareTemplate.customPhoto) {
                          _photoFit = ev.recommendedFit;
                        }
                      });
                    },
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 6),
              // Template switcher + Add Photo button
              Wrap(
                spacing: 6,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  ...templates.map((_ShareTemplate t) {
                    return ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(t.label),
                      selected: t == _template,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _template = t);
                      },
                    );
                  }),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      _customPhotoBytes == null
                          ? Icons.add_photo_alternate_outlined
                          : Icons.photo_outlined,
                      size: 16,
                    ),
                    label: Text(_customPhotoBytes == null ? 'Add Photo' : 'Change Photo'),
                    onPressed: _showPhotoSourcePicker,
                  ),
                ],
              ),
              if (_template == _ShareTemplate.photo) ...<Widget>[
                const SizedBox(height: 8),
                SizedBox(
                  height: 58,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: VerseBackgroundSettings.defaultOrder.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (BuildContext context, int i) {
                      final String asset = VerseBackgroundSettings.defaultOrder[i];
                      final bool selected = asset == _selectedBgAsset;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedBgAsset = asset);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF93452B)
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(7.5),
                            child: Image.asset(
                              asset,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 6),
              // Occasion header preset chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _OccasionKind.values.map((_OccasionKind o) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(o.chipLabel),
                        selected: _occasion == o,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _occasion = o);
                        },
                      ),
                    );
                  }).toList(growable: false),
                ),
              ),
              const SizedBox(height: 4),
              // Stamp + Frame + Align + Font size row
              Wrap(
                spacing: 6,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  if (_secondaryText.isNotEmpty)
                    ..._LangMode.values.map((_LangMode m) => ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(m.label),
                          selected: _langMode == m,
                          onSelected: (_) => setState(() => _langMode = m),
                        )),
                  ..._StampKind.values.map((_StampKind s) => ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(s.label),
                        selected: _stamp == s,
                        onSelected: (_) => setState(() => _stamp = s),
                      )),
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Frame'),
                    selected: _showFrame,
                    onSelected: (bool v) => setState(() => _showFrame = v),
                  ),
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(_alignLeft ? 'Left' : 'Center'),
                    selected: _alignLeft,
                    onSelected: (bool v) => setState(() => _alignLeft = v),
                  ),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Personalize'),
                    onPressed: _openPersonalizeDialog,
                  ),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('A-'),
                    onPressed: () => setState(() => _fontScale = (_fontScale - 0.1).clamp(0.8, 1.35)),
                  ),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('A+'),
                    onPressed: () => setState(() => _fontScale = (_fontScale + 0.1).clamp(0.8, 1.35)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (_isSupporter)
                SwitchListTile.adaptive(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Made with Sakshi Vani footer'),
                  value: _showBrand,
                  onChanged: (bool v) => setState(() => _showBrand = v),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(Icons.verified_outlined, size: 15, color: colors.primary),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Free edition includes "Made with Sakshi Vani"',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontSize: 11.5,
                              ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () async {
                          await showSupporterSheet(context);
                          if (mounted) {
                            await _loadPersonalization();
                          }
                        },
                        child: const Text(
                          'Remove',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _shareText,
                      icon: const Icon(Icons.chat_bubble_outline, size: 18),
                      label: const Text('Text'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _exporting ? null : _shareImage,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF93452B),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: _exporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.share_outlined, size: 18),
                      label: Text(_exporting ? 'Creating…' : 'Share Status Image'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${_preset.platformLabel}  ${_preset.targetWidth}×${_preset.targetHeight} PNG',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontSize: 11,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPoster extends StatelessWidget {
  const _StatusPoster({
    required this.template,
    required this.primaryQuote,
    required this.secondaryQuote,
    required this.note,
    required this.reference,
    required this.occasionHeader,
    required this.authorName,
    required this.churchName,
    required this.stamp,
    required this.fontScale,
    required this.showBrand,
    required this.showFrame,
    required this.alignLeft,
    this.backgroundAsset,
    this.customPhotoBytes,
    this.photoFit = PhotoFitMode.cover,
    this.photoAlignment = Alignment.center,
    this.photoDimmer = 0.56,
  });

  final _ShareTemplate template;
  final String primaryQuote;
  final String secondaryQuote;
  final String note;
  final String reference;
  final String occasionHeader;
  final String authorName;
  final String churchName;
  final _StampKind stamp;
  final double fontScale;
  final bool showBrand;
  final bool showFrame;
  final bool alignLeft;
  final String? backgroundAsset;
  final Uint8List? customPhotoBytes;
  final PhotoFitMode photoFit;
  final Alignment photoAlignment;
  final double photoDimmer;

  @override
  Widget build(BuildContext context) {
    final bool isCream = template == _ShareTemplate.cream;
    final bool isAssetPhoto = template == _ShareTemplate.photo && backgroundAsset != null;
    final bool isCustomPhoto =
        template == _ShareTemplate.customPhoto && customPhotoBytes != null;
    final bool isAnyPhoto = isAssetPhoto || isCustomPhoto;

    final Gradient? gradient = isAnyPhoto
        ? null
        : switch (template) {
            _ShareTemplate.terracotta => const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[Color(0xFF9E4B2E), Color(0xFF5D2615)],
              ),
            _ShareTemplate.cream => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0xFFFDF7F2), Color(0xFFEBDBD0)],
              ),
            _ShareTemplate.midnight => const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[Color(0xFF2B1C16), Color(0xFF150E0C)],
              ),
            _ShareTemplate.sunrise => const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[Color(0xFFC17D3C), Color(0xFF93452B)],
              ),
            _ShareTemplate.photo || _ShareTemplate.customPhoto => null,
          };

    final Color ink = isCream ? const Color(0xFF2D1A0E) : const Color(0xFFFDF7F2);
    final Color accent = isCream ? const Color(0xFF93452B) : const Color(0xFFF3C6A5);
    final Color glow = isCream ? const Color(0xFFD98456) : const Color(0xFFE3A95F);
    final int totalLen = primaryQuote.length + secondaryQuote.length;
    final double baseSize = (totalLen > 160 ? 12.2 : (totalLen > 100 ? 13.8 : 15.6)) * fontScale;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        color: isCustomPhoto ? const Color(0xFF1A1210) : null,
        image: isAssetPhoto
            ? DecorationImage(image: AssetImage(backgroundAsset!), fit: BoxFit.cover)
            : null,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (isCustomPhoto) ...<Widget>[
            if (photoFit == PhotoFitMode.blurFit) ...<Widget>[
              ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Image.memory(
                  customPhotoBytes!,
                  fit: BoxFit.cover,
                ),
              ),
              Center(
                child: Image.memory(
                  customPhotoBytes!,
                  fit: BoxFit.contain,
                ),
              ),
            ] else
              Image.memory(
                customPhotoBytes!,
                fit: BoxFit.cover,
                alignment: photoAlignment,
              ),
          ],
          if (isAnyPhoto)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.black.withValues(alpha: (photoDimmer - 0.16).clamp(0.15, 0.85)),
                    Colors.black.withValues(alpha: photoDimmer.clamp(0.25, 0.88)),
                    Colors.black.withValues(alpha: (photoDimmer + 0.18).clamp(0.35, 0.92)),
                  ],
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.06),
                radius: 0.85,
                colors: <Color>[
                  glow.withValues(alpha: isCream ? 0.22 : 0.24),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          if (showFrame)
            Padding(
              padding: const EdgeInsets.all(10),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accent.withValues(alpha: isCream ? 0.34 : 0.32),
                    width: 1.0,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
            child: Column(
              crossAxisAlignment:
                  alignLeft ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: <Widget>[
                if (_stampWidget(accent) != null) ...<Widget>[
                  _stampWidget(accent)!,
                  const SizedBox(height: 6),
                ],
                if (occasionHeader.isNotEmpty)
                  Text(
                    occasionHeader,
                    textAlign: alignLeft ? TextAlign.left : TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.labelFont,
                      fontFamilyFallback: const <String>['NotoSansDevanagari'],
                      fontSize: 10.2,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                const Spacer(),
                if (primaryQuote.isNotEmpty)
                  Text(
                    '“$primaryQuote”',
                    textAlign: alignLeft ? TextAlign.left : TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.headlineFont,
                      fontFamilyFallback: const <String>['NotoSerifDevanagari'],
                      fontStyle: FontStyle.italic,
                      fontSize: baseSize,
                      height: 1.44,
                      color: ink,
                    ),
                  ),
                if (primaryQuote.isNotEmpty && secondaryQuote.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(width: 28, height: 1.2, color: accent.withValues(alpha: 0.65)),
                  const SizedBox(height: 10),
                ],
                if (secondaryQuote.isNotEmpty)
                  Text(
                    '“$secondaryQuote”',
                    textAlign: alignLeft ? TextAlign.left : TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'NotoSerifDevanagari',
                      fontSize: (baseSize - 1.2).clamp(10.5, 18.0),
                      height: 1.46,
                      color: ink.withValues(alpha: 0.94),
                    ),
                  ),
                if (note.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    note,
                    textAlign: alignLeft ? TextAlign.left : TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.labelFont,
                      fontFamilyFallback: const <String>['NotoSansDevanagari'],
                      fontSize: 10.5,
                      color: accent,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  reference,
                  textAlign: alignLeft ? TextAlign.left : TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTheme.labelFont,
                    fontFamilyFallback: const <String>['NotoSansDevanagari'],
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: accent,
                  ),
                ),
                const Spacer(),
                if (authorName.isNotEmpty || churchName.isNotEmpty) ...<Widget>[
                  Text(
                    <String>[
                      if (authorName.isNotEmpty) 'Shared by $authorName',
                      if (churchName.isNotEmpty) churchName,
                    ].join(' · '),
                    textAlign: alignLeft ? TextAlign.left : TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.labelFont,
                      fontFamilyFallback: const <String>['NotoSansDevanagari'],
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: accent.withValues(alpha: 0.92),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                if (showBrand)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment:
                        alignLeft ? MainAxisAlignment.start : MainAxisAlignment.center,
                    children: <Widget>[
                      _LutheranCrossMark(color: accent, size: 12),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Made with Sakshi Vani · साक्षी वाणी',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.labelFont,
                            fontFamilyFallback: const <String>['NotoSansDevanagari'],
                            fontSize: 9.8,
                            letterSpacing: 0.5,
                            fontWeight: FontWeight.w600,
                            color: ink.withValues(alpha: 0.78),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _stampWidget(Color accent) {
    switch (stamp) {
      case _StampKind.cross:
        return _LutheranCrossMark(color: accent, size: 26);
      case _StampKind.dove:
        return Image.asset(
          'assets/3d-icons/dove_bird.webp',
          width: 34,
          height: 34,
          fit: BoxFit.contain,
        );
      case _StampKind.sheep:
        return const IgnorePointer(
          child: AwassiSheepMascot(mood: SheepMood.idle, size: 44),
        );
      case _StampKind.none:
        return null;
    }
  }
}

/// Crisp vector Latin/Lutheran cross emblem for quote card branding.
class _LutheranCrossMark extends StatelessWidget {
  const _LutheranCrossMark({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size * 0.76, size),
      painter: _CrossPainter(color: color),
    );
  }
}

class _CrossPainter extends CustomPainter {
  _CrossPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = (size.height * 0.14).clamp(1.6, 4.0)
      ..strokeCap = StrokeCap.round;
    final double cx = size.width / 2;
    final double barY = size.height * 0.30;
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), paint);
    canvas.drawLine(Offset(0, barY), Offset(size.width, barY), paint);
  }

  @override
  bool shouldRepaint(covariant _CrossPainter oldDelegate) =>
      oldDelegate.color != color;
}
