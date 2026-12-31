import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../controller/reader_settings_controller.dart';
import '../domain/reader_settings.dart';

Future<void> showReaderSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) => const _ReaderSettingsSheet(),
  );
}

class _ReaderSettingsSheet extends ConsumerWidget {
  const _ReaderSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ReaderSettings s = ref.watch(readerSettingsControllerProvider);
    final ReaderSettingsController c =
        ref.read(readerSettingsControllerProvider.notifier);
    final AppStrings l10n = ref.watch(appStringsProvider);
    final TextTheme text = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l10n.readingSettingsTooltip, style: text.titleLarge),
              const SizedBox(height: 12),

              _sliderRow(
                label: l10n.textSizeLabel,
                value: s.fontSize,
                min: ReaderSettings.minFontSize,
                max: ReaderSettings.maxFontSize,
                display: s.fontSize.toInt().toString(),
                onChanged: c.setFontSize,
              ),
              _sliderRow(
                label: l10n.lineSpacingLabel,
                value: s.lineHeight,
                min: 1.2,
                max: 2.4,
                display: s.lineHeight.toStringAsFixed(2),
                onChanged: c.setLineHeight,
              ),
              _sliderRow(
                label: l10n.letterSpacingLabel,
                value: s.letterSpacing,
                min: 0,
                max: 4,
                display: s.letterSpacing.toStringAsFixed(1),
                onChanged: c.setLetterSpacing,
              ),
              _sliderRow(
                label: l10n.wordSpacingLabel,
                value: s.wordSpacing,
                min: 0,
                max: 10,
                display: s.wordSpacing.toStringAsFixed(0),
                onChanged: c.setWordSpacing,
              ),

              const SizedBox(height: 8),
              _label(l10n.fontLabel),
              SegmentedButton<ReaderFontFamily>(
                segments: <ButtonSegment<ReaderFontFamily>>[
                  ButtonSegment<ReaderFontFamily>(
                      value: ReaderFontFamily.serif, label: Text(l10n.fontSerif)),
                  ButtonSegment<ReaderFontFamily>(
                      value: ReaderFontFamily.sans, label: Text(l10n.fontSans)),
                ],
                selected: <ReaderFontFamily>{s.font},
                onSelectionChanged: (Set<ReaderFontFamily> v) => c.setFont(v.first),
              ),

              const SizedBox(height: 12),
              _label(l10n.alignmentLabel),
              SegmentedButton<ReaderAlign>(
                segments: const <ButtonSegment<ReaderAlign>>[
                  ButtonSegment<ReaderAlign>(
                      value: ReaderAlign.start, icon: Icon(Icons.format_align_left)),
                  ButtonSegment<ReaderAlign>(
                      value: ReaderAlign.center, icon: Icon(Icons.format_align_center)),
                  ButtonSegment<ReaderAlign>(
                      value: ReaderAlign.justify, icon: Icon(Icons.format_align_justify)),
                ],
                selected: <ReaderAlign>{s.align},
                onSelectionChanged: (Set<ReaderAlign> v) => c.setAlign(v.first),
              ),

              const SizedBox(height: 12),
              _label(l10n.readingThemeLabel),
              SegmentedButton<ReaderTheme>(
                segments: <ButtonSegment<ReaderTheme>>[
                  ButtonSegment<ReaderTheme>(
                      value: ReaderTheme.system, label: Text(l10n.themeApp)),
                  ButtonSegment<ReaderTheme>(
                      value: ReaderTheme.sepia, label: Text(l10n.themeSepia)),
                  ButtonSegment<ReaderTheme>(
                      value: ReaderTheme.eink, label: Text(l10n.themeEink)),
                ],
                selected: <ReaderTheme>{s.theme},
                onSelectionChanged: (Set<ReaderTheme> v) => c.setTheme(v.first),
              ),

              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.pageModeTitle),
                subtitle: Text(l10n.pageModeSub),
                value: s.paginated,
                onChanged: c.setPaginated,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.pageFlipTitle),
                subtitle: Text(l10n.pageFlipSub),
                value: s.pageFlip,
                onChanged: c.setPageFlip,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.paperTextureTitle),
                subtitle: Text(l10n.paperTextureSub),
                value: s.paperTexture,
                onChanged: c.setPaperTexture,
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.pageTurnSoundTitle),
                subtitle: Text(l10n.pageTurnSoundSub),
                value: s.pageTurnSound,
                onChanged: c.setPageTurnSound,
              ),

              const SizedBox(height: 4),
              _sliderRow(
                label: l10n.readAloudSpeedLabel,
                value: s.ttsRate,
                min: 0.25,
                max: 0.85,
                display: '${(s.ttsRate / 0.5).toStringAsFixed(1)}x',
                onChanged: c.setTtsRate,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  Widget _sliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    required String display,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(display),
          ],
        ),
        Slider(value: value.clamp(min, max), min: min, max: max, onChanged: onChanged),
      ],
    );
  }
}
