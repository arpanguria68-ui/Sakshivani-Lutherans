import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/providers.dart';
import '../../services/tinyasr_stt_service.dart';
import 'error_boundary.dart';

/// Compact microphone button powered by offline **TelegramMessenger/TinyASR**
/// (Apache-2.0, INT4 Zipformer + Silero VAD + `tinylid` auto Hindi/English ID).
///
/// Downloads the Hindi + English + VAD + LID packs (~68 MB total) once on
/// demand, records 16 kHz mono WAV via `record`, transcribes locally in a
/// background isolate, and calls [onTranscript] with the recognized text.
/// Supports both `arm64-v8a` phones and `x86_64` Android emulators.
class VoiceSearchMicButton extends ConsumerStatefulWidget {
  const VoiceSearchMicButton({
    super.key,
    this.language = 'auto',
    this.contextHint,
    required this.onTranscript,
    this.tooltip,
  });

  /// `'auto'` (uses `tinylid`), `'hi'`, or `'en'`.
  final String language;

  /// Optional contextual terms (e.g. hymn title or catechism heading) passed
  /// to TinyASR's BPE biasing decoder.
  final String? contextHint;

  final ValueChanged<String> onTranscript;
  final String? tooltip;

  @override
  ConsumerState<VoiceSearchMicButton> createState() => _VoiceSearchMicButtonState();
}

class _VoiceSearchMicButtonState extends ConsumerState<VoiceSearchMicButton> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  bool _busy = false;
  String? _recordingPath;

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  Future<bool> _ensureModelReady() async {
    final TinyAsrSttService stt = ref.read(tinyAsrSttServiceProvider);
    if (await stt.isDownloaded()) {
      return true;
    }
    if (!mounted) return false;

    final AppStrings s = ref.read(appStringsProvider);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(s.voiceDownloadTitle),
        content: Text(s.voiceDownloadBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.voiceDownloadBtn),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;

    double progress = 0;
    StateSetter? setDialogState;
    bool dialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setState) {
          setDialogState = setState;
          return AlertDialog(
            title: Text(s.voiceDownloadingTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                LinearProgressIndicator(value: progress > 0 ? progress : null),
                const SizedBox(height: 10),
                Text('${(progress * 100).round()}% · ${TinyAsrSttService.downloadSizeLabel}'),
              ],
            ),
          );
        },
      ),
    ).then((_) => dialogOpen = false);

    try {
      await stt.ensureDownloaded(
        onProgress: (double value) {
          progress = value;
          setDialogState?.call(() {});
        },
      );
      if (dialogOpen && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      return true;
    } catch (e) {
      if (dialogOpen && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyErrorMessage(e, fallback: 'Voice model download failed. Please try again.'))),
        );
      }
      return false;
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;

    if (_recording) {
      setState(() {
        _recording = false;
        _busy = true;
      });
      try {
        final String? path = await _recorder.stop() ?? _recordingPath;
        if (path == null || !File(path).existsSync()) return;
        final String text = await ref.read(tinyAsrSttServiceProvider).transcribeFile(
              path,
              language: widget.language,
              contextHint: widget.contextHint,
            );
        try {
          await File(path).delete();
        } catch (_) {}

        if (!mounted) return;
        if (text.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(ref.read(appStringsProvider).voiceNoSpeechMsg)),
          );
        } else {
          widget.onTranscript(text);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(friendlyErrorMessage(e, fallback: 'Could not transcribe audio. Please try again.'))),
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    final TinyAsrSttService stt = ref.read(tinyAsrSttServiceProvider);
    if (!stt.isNativeRuntimeAvailable()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ref.read(appStringsProvider).voiceRuntimeUnavailableMsg),
          ),
        );
      }
      return;
    }

    final bool modelReady = await _ensureModelReady();
    if (!modelReady || !mounted) return;

    final bool hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ref.read(appStringsProvider).voiceMicPermissionMsg),
          ),
        );
      }
      return;
    }

    final Directory tmp = await getTemporaryDirectory();
    final String outPath = p.join(
      tmp.path,
      'tinyasr_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    _recordingPath = outPath;
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: outPath,
    );
    if (mounted) {
      setState(() => _recording = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = ref.watch(appStringsProvider);
    final ColorScheme colors = Theme.of(context).colorScheme;
    if (_busy) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return IconButton(
      tooltip: _recording ? s.voiceStopTooltip : (widget.tooltip ?? s.voiceDefaultTooltip),
      icon: Icon(
        _recording ? Icons.stop_circle : Icons.mic_none_outlined,
        color: _recording ? colors.error : colors.primary,
      ),
      onPressed: _toggle,
    );
  }
}
