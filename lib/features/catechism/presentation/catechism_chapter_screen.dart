import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../core/utils/clean_markdown.dart';
import '../../../data/models/catechism_chapter.dart';
import '../../../services/tts_service.dart';
import '../../../shared/widgets/app_backdrop.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../reader/controller/reader_settings_controller.dart';
import '../../reader/domain/reader_settings.dart';
import '../../reader/presentation/reader_settings_sheet.dart';
import '../../reader/presentation/tts_feedback.dart';
import 'catechism_screen.dart';
import '../../../shared/widgets/error_boundary.dart';

const Curve _kReaderSettleCurve = Cubic(0.23, 1.0, 0.32, 1.0);

class CatechismChapterScreen extends ConsumerStatefulWidget {
  const CatechismChapterScreen({super.key, required this.chapterId});

  final String chapterId;

  @override
  ConsumerState<CatechismChapterScreen> createState() => _CatechismChapterScreenState();
}

class _CatechismChapterScreenState extends ConsumerState<CatechismChapterScreen> {
  bool _isPlaying = false;
  TtsService? _ttsService;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Capture the service reference while `ref` is still valid — reading a
    // provider from dispose() throws "Cannot use ref after disposed".
    _ttsService = ref.read(ttsServiceProvider);
  }

  @override
  void dispose() {
    _ttsService?.stop();
    super.dispose();
  }

  /// Strip markdown markup to plain lines for read-aloud.
  List<String> _plainLines(String markdown) {
    return markdown
        .split('\n')
        .map((String l) => l
            .replaceAll(RegExp(r'[#>*_`~]'), '')
            .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '')
            .replaceAll(RegExp(r'\[([^\]]*)\]\([^)]*\)'), r'$1')
            .trim())
        .where((String l) => l.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> _togglePlay(String markdown, ReaderSettings settings) async {
    final tts = ref.read(ttsServiceProvider);
    if (_isPlaying) {
      await tts.pause();
      setState(() => _isPlaying = false);
      return;
    }
    final List<String> lines = _plainLines(markdown);
    if (lines.isEmpty) return;
    setState(() => _isPlaying = true);
    await tts.speakLines(
      lines,
      rate: settings.ttsRate,
      pitch: settings.ttsPitch,
      onLine: (_) {},
      onDone: () {
        if (mounted) setState(() => _isPlaying = false);
      },
      onHindiUnavailable: () => warnHindiVoiceMissing(context),
    );
  }

  MarkdownStyleSheet _markdownStyle(ReaderSettings s, ReaderPalette palette) {
    final TextStyle body = TextStyle(
      fontFamily: s.fontFamily,
      fontSize: s.fontSize,
      height: s.lineHeight,
      letterSpacing: s.letterSpacing,
      wordSpacing: s.wordSpacing,
      color: palette.text,
    );
    return MarkdownStyleSheet(
      p: body,
      listBullet: body,
      h1: body.copyWith(fontSize: s.fontSize * 1.6, fontWeight: FontWeight.w700),
      h2: body.copyWith(fontSize: s.fontSize * 1.4, fontWeight: FontWeight.w700),
      h3: body.copyWith(fontSize: s.fontSize * 1.2, fontWeight: FontWeight.w600),
      strong: body.copyWith(fontWeight: FontWeight.w700),
      em: body.copyWith(fontStyle: FontStyle.italic),
      blockquote: body.copyWith(
        color: palette.text.withValues(alpha: 0.88),
        height: s.lineHeight * 1.05,
      ),
      blockquotePadding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      blockquoteDecoration: BoxDecoration(
        color: palette.highlight.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
        border: Border(
          left: BorderSide(
            color: const Color(0xFF93452B).withValues(alpha: 0.62),
            width: 3,
          ),
        ),
      ),
      a: body.copyWith(color: const Color(0xFF93452B), decoration: TextDecoration.underline),
      textAlign: switch (s.align) {
        ReaderAlign.center => WrapAlignment.center,
        ReaderAlign.justify => WrapAlignment.spaceBetween,
        ReaderAlign.start => WrapAlignment.start,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<CatechismChapter>> chapters =
        ref.watch(catechismChaptersProvider);
    final ReaderSettings settings = ref.watch(readerSettingsControllerProvider);
    final AppStrings s = ref.watch(appStringsProvider);
    final ReaderPalette palette =
        ReaderPalette.resolve(settings, Theme.of(context).brightness);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool paper = settings.isPaperSurface;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final List<CatechismChapter>? loadedItems = chapters.value;
    final int activeIndex = loadedItems == null
        ? -1
        : loadedItems.indexWhere((CatechismChapter c) => c.id == widget.chapterId);
    final CatechismChapter? activeChapter =
        activeIndex >= 0 ? loadedItems![activeIndex] : null;
    final String rawForTts = activeChapter == null
        ? ''
        : cleanCatechismMarkdown(activeChapter.content);

    final Widget content = SafeArea(
      child: chapters.when(
        loading: () => const ChapterBodySkeleton(),
        error: (Object e, StackTrace _) => Center(child: Text(friendlyErrorMessage(e, fallback: 'Could not load chapter. Please try again.'))),
        data: (List<CatechismChapter> items) {
          final int index = items.indexWhere((CatechismChapter item) => item.id == widget.chapterId);
          if (index == -1) {
            return Center(child: Text(s.chapterNotFoundMsg));
          }
          final CatechismChapter chapter = items[index];
          final String md = cleanCatechismMarkdown(chapter.content);

          return Column(
            children: <Widget>[
              // Sticky chapter anchor header preserving the tapped card's
              // leading badge + verbatim title (Agora 1129464228 pattern).
              _AnchoredChapterHeader(
                chapter: chapter,
                chapterNumber: index + 1,
                reducedMotion: reduced,
                paper: paper,
                palette: palette,
              ),
              Expanded(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey<String>('body-${chapter.id}'),
                  tween: Tween<double>(begin: reduced ? 1.0 : 0.0, end: 1.0),
                  duration: reduced ? Duration.zero : const Duration(milliseconds: 230),
                  curve: _kReaderSettleCurve,
                  builder: (BuildContext context, double t, Widget? child) {
                    final double dy = reduced ? 0.0 : (1.0 - t) * 10.0;
                    return Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: Transform.translate(offset: Offset(0, dy), child: child),
                    );
                  },
                  child: Markdown(
                    data: md,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    selectable: true,
                    styleSheet: _markdownStyle(settings, palette),
                  ),
                ),
              ),
              _FooterNav(
                index: index,
                total: items.length,
                paper: paper,
                palette: palette,
                strings: s,
                onPrev: index == 0
                    ? null
                    : () => context.pushReplacement('/catechism/${items[index - 1].id}'),
                onNext: index == items.length - 1
                    ? null
                    : () => context.pushReplacement('/catechism/${items[index + 1].id}'),
              ),
            ],
          );
        },
      ),
    );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (context.canPop()) context.pop();
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: paper ? palette.background : colors.surface,
          appBar: AppBar(
            backgroundColor: paper ? palette.background : null,
            foregroundColor: paper ? palette.text : null,
            title: Text(s.catechismStudyTitle),
            actions: <Widget>[
              IconButton(
                tooltip: s.readingSettingsTooltip,
                icon: const Icon(Icons.text_fields),
                onPressed: () => showReaderSettingsSheet(context),
              ),
              IconButton(
                tooltip: _isPlaying ? s.pauseBtn : s.readAloudBtn,
                icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill),
                onPressed: rawForTts.isEmpty ? null : () => _togglePlay(rawForTts, settings),
              ),
            ],
          ),
          body: paper ? content : AppBackdrop(child: content),
        ),
      ),
    );
  }
}

class _AnchoredChapterHeader extends StatelessWidget {
  const _AnchoredChapterHeader({
    required this.chapter,
    required this.chapterNumber,
    required this.reducedMotion,
    required this.paper,
    required this.palette,
  });

  final CatechismChapter chapter;
  final int chapterNumber;
  final bool reducedMotion;
  final bool paper;
  final ReaderPalette palette;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final Color surface = paper
        ? palette.highlight.withValues(alpha: 0.45)
        : colors.surfaceContainerLow;
    final Color border = (paper ? palette.subtle : colors.outlineVariant)
        .withValues(alpha: 0.45);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: surface,
        border: Border(
          top: BorderSide(color: border),
          bottom: BorderSide(color: border),
        ),
      ),
      child: Row(
        children: <Widget>[
          HeroMode(
            enabled: !reducedMotion,
            child: Hero(
              tag: 'catechism-badge-${chapter.id}',
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.primary,
                  ),
                  child: Text(
                    '$chapterNumber',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colors.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: HeroMode(
              enabled: !reducedMotion,
              child: Hero(
                tag: 'catechism-title-${chapter.id}',
                child: Material(
                  type: MaterialType.transparency,
                  child: Text(
                    chapter.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: paper ? palette.text : colors.onSurface,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterNav extends StatelessWidget {
  const _FooterNav({
    required this.index,
    required this.total,
    required this.onPrev,
    required this.onNext,
    required this.paper,
    required this.palette,
    required this.strings,
  });

  final int index;
  final int total;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final bool paper;
  final ReaderPalette palette;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color footerSurface = paper
        ? palette.background
        : colors.surface.withValues(alpha: 0.88);
    final Color footerBorder = (paper ? palette.subtle : colors.outlineVariant)
        .withValues(alpha: 0.5);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      decoration: BoxDecoration(
        color: footerSurface,
        border: Border(top: BorderSide(color: footerBorder)),
      ),
      child: Row(
        children: <Widget>[
          TextButton.icon(
            onPressed: onPrev,
            icon: const Icon(Icons.arrow_back),
            label: Text(strings.catechismPrevious),
          ),
          const Spacer(),
          Text('${index + 1} / $total', style: TextStyle(color: paper ? palette.text : null)),
          const Spacer(),
          TextButton.icon(
            onPressed: onNext,
            icon: const Icon(Icons.arrow_forward),
            label: Text(strings.catechismNext),
          ),
        ],
      ),
    );
  }
}
