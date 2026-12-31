import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../data/bible/bible_books.dart';
import '../../../data/models/bible_verse.dart';
import '../../reader/controller/reader_settings_controller.dart';
import '../../reader/domain/reader_settings.dart';
import '../../reader/presentation/reader_body.dart';
import '../../reader/presentation/reader_settings_sheet.dart';
import '../../reader/presentation/tts_feedback.dart';
import '../../../services/tts_service.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../learn/data/companion_repository.dart';
import '../../share/presentation/verse_share_sheet.dart';
import 'bible_tab.dart' show bibleVersesProvider, BibleLocation;
import '../../../shared/widgets/error_boundary.dart';

/// Full-screen chapter reader with e-ink/scroll modes, TTS, inline HI/EN
/// toggle, tap-to-jump book/chapter picker, chapter share, and quiet
/// read-completion feedback.
class BibleReaderScreen extends ConsumerStatefulWidget {
  const BibleReaderScreen({
    super.key,
    required this.language,
    required this.bookIndex,
    required this.chapterIndex,
  });

  final String language;
  final int bookIndex;
  final int chapterIndex;

  @override
  ConsumerState<BibleReaderScreen> createState() => _BibleReaderScreenState();
}

class _BibleReaderScreenState extends ConsumerState<BibleReaderScreen> {
  late String _language = widget.language;
  late int _book = widget.bookIndex;
  late int _chapter = widget.chapterIndex;
  bool _isPlaying = false;
  int? _activeLine;
  List<String> _lines = const <String>[];
  List<BibleVerse> _currentVerses = const <BibleVerse>[];
  TtsService? _ttsService;
  bool _markedDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recordPosition());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ttsService = ref.read(ttsServiceProvider);
  }

  @override
  void dispose() {
    _ttsService?.stop();
    super.dispose();
  }

  Future<void> _recordPosition() async {
    final storage = ref.read(localStorageServiceProvider);
    await storage.setBibleLastRead(_language, _book, _chapter);
    await storage.pushBibleHistory(_language, _book, _chapter);
    await ref.read(companionControllerProvider.notifier).recordBibleChapterRead(
          chapterKey: '$_language:$_book:$_chapter',
        );
    await ref.read(analyticsServiceProvider).logBibleChapterRead(
          language: _language,
          bookIndex: _book,
          chapterIndex: _chapter,
        );
  }

  Future<void> _stopTts() async {
    await ref.read(ttsServiceProvider).stop();
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _activeLine = null;
      });
    }
  }

  Future<void> _goChapter(int book, int chapter, {String? language}) async {
    await _stopTts();
    setState(() {
      if (language != null) _language = language;
      _book = book;
      _chapter = chapter;
      _markedDone = false;
    });
    _recordPosition();
  }

  Future<void> _toggleLanguage() async {
    final String next = _language == 'hi' ? 'en' : 'hi';
    await _goChapter(_book, _chapter, language: next);
  }

  Future<void> _prev() async {
    if (_chapter > 0) {
      _goChapter(_book, _chapter - 1);
    } else if (_book > 0) {
      final int prevBook = _book - 1;
      _goChapter(prevBook, BibleBooks.chapterCounts[prevBook] - 1);
    }
  }

  Future<void> _next() async {
    final int count = BibleBooks.chapterCounts[_book];
    if (_chapter + 1 < count) {
      _goChapter(_book, _chapter + 1);
    } else if (_book < 65) {
      _goChapter(_book + 1, 0);
    }
  }

  Future<void> _togglePlay(ReaderSettings settings) async {
    final tts = ref.read(ttsServiceProvider);
    if (_isPlaying) {
      await tts.pause();
      setState(() => _isPlaying = false);
      return;
    }
    if (_lines.isEmpty) return;
    setState(() => _isPlaying = true);
    await tts.speakLines(
      _lines,
      startIndex: _activeLine ?? 0,
      rate: settings.ttsRate,
      pitch: settings.ttsPitch,
      onLine: (int i) {
        if (mounted) setState(() => _activeLine = i);
      },
      onDone: () {
        if (mounted) {
          setState(() {
            _isPlaying = false;
            _activeLine = null;
          });
        }
      },
      onHindiUnavailable: () => warnHindiVoiceMissing(context),
    );
  }

  void _shareChapter(String title) {
    if (_currentVerses.isEmpty) return;
    final String text = '$title\n\n${_currentVerses.map((BibleVerse v) => '${v.verse}. ${v.text}').join('\n')}';
    Share.share(text, subject: title);
  }

  Future<void> _markChapterDone(String title) async {
    if (_markedDone) return;
    await ref.read(progressRepositoryProvider).upsertPrayerLog(
          date: DateTime.now(),
          count: 1,
          notes: 'Read $title',
        );
    await ref.read(analyticsServiceProvider).logPrayerLogged(count: 1);
    await ref.read(notificationServiceProvider).requestPermissionIfNeeded();
    if (!mounted) return;
    setState(() => _markedDone = true);
    final AppStrings s = ref.read(appStringsProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.chapterRecordedMsg(title))),
    );
  }

  Future<void> _openChapterPicker() async {
    final (int book, int chapter)? picked = await showModalBottomSheet<(int, int)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext ctx) => _BookChapterPickerSheet(
        language: _language,
        initialBook: _book,
        initialChapter: _chapter,
      ),
    );
    if (picked != null) {
      await _goChapter(picked.$1, picked.$2);
    }
  }

  Future<void> _openVerseActionsSheet() async {
    if (_currentVerses.isEmpty) return;
    final AppStrings s = ref.read(appStringsProvider);
    final BibleVerse? picked = await showModalBottomSheet<BibleVerse>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text(s.saveOrShareVerse, style: Theme.of(ctx).textTheme.titleLarge),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _currentVerses.length,
                    itemBuilder: (BuildContext context, int i) {
                      final BibleVerse v = _currentVerses[i];
                      return ListTile(
                        title: Text(v.text, maxLines: 2, overflow: TextOverflow.ellipsis),
                        leading: CircleAvatar(
                          radius: 14,
                          child: Text('${v.verse}', style: const TextStyle(fontSize: 12)),
                        ),
                        onTap: () => Navigator.of(ctx).pop(v),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked == null || !mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(picked.reference, style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 8),
              SelectableText(picked.text, style: Theme.of(ctx).textTheme.bodyLarge),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: '${picked.reference}\n${picked.text}'),
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.verseCopiedMsg)),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy),
                    label: Text(s.copyBtn),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      final bgSettings = ref.read(verseBackgroundControllerProvider);
                      final BibleVerse? alt = await ref
                          .read(bibleRepositoryProvider)
                          .getCounterpartVerse(picked);
                      if (!mounted) return;
                      showVerseShareSheet(
                        context,
                        quote: picked.text,
                        secondaryQuote: alt?.text,
                        reference: picked.reference,
                        backgroundAsset: bgSettings.resolve(DateTime.now()),
                      );
                    },
                    icon: const Icon(Icons.share_outlined),
                    label: Text(s.statusImageLabel),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      await ref.read(favoritesRepositoryProvider).toggleFavorite(
                            itemType: 'verse',
                            itemRef: picked.id,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.verseFavoriteUpdatedMsg)),
                        );
                      }
                    },
                    icon: const Icon(Icons.favorite_border),
                    label: Text(s.favoriteTooltip),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = ref.watch(appStringsProvider);
    final ReaderSettings settings = ref.watch(readerSettingsControllerProvider);
    final ReaderPalette palette =
        ReaderPalette.resolve(settings, Theme.of(context).brightness);
    final bool paper = settings.isPaperSurface;
    final AsyncValue<List<BibleVerse>> verses = ref.watch(
      bibleVersesProvider(BibleLocation(
          language: _language, bookIndex: _book, chapterIndex: _chapter)),
    );
    final String title = '${BibleBooks.name(_book, _language)} ${_chapter + 1}';

    return Scaffold(
      backgroundColor: paper ? palette.background : null,
      appBar: AppBar(
        backgroundColor: paper ? palette.background : null,
        foregroundColor: paper ? palette.text : null,
        title: InkWell(
          onTap: _openChapterPicker,
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(title, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.keyboard_arrow_down, size: 20),
                ],
              ),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _toggleLanguage,
            child: Text(
              _language == 'hi' ? 'EN' : 'हिंदी',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: paper ? palette.text : Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          IconButton(
            tooltip: s.versesActionsTooltip,
            icon: const Icon(Icons.bookmark_border),
            onPressed: _openVerseActionsSheet,
          ),
          IconButton(
            tooltip: s.readingSettingsTooltip,
            icon: const Icon(Icons.text_fields),
            onPressed: () => showReaderSettingsSheet(context),
          ),
          IconButton(
            tooltip: _isPlaying ? s.pauseBtn : s.readAloudBtn,
            icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill),
            onPressed: () => _togglePlay(settings),
          ),
        ],
      ),
      body: verses.when(
        loading: () => const ChapterBodySkeleton(),
        error: (Object e, StackTrace _) => Center(child: Text(friendlyErrorMessage(e, fallback: 'Could not load chapter. Please try again.'))),
        data: (List<BibleVerse> chapterVerses) {
          _currentVerses = chapterVerses;
          _lines = chapterVerses
              .map((BibleVerse v) => '${v.verse}  ${v.text}')
              .toList(growable: false);
          return ReaderBody(
            lines: _lines,
            settings: settings,
            palette: palette,
            activeLine: _activeLine,
            scrollKey: 'bible:$_language:$_book:$_chapter',
          );
        },
      ),
      bottomNavigationBar: _ChapterNavBar(
        paper: paper,
        palette: palette,
        onPrev: _prev,
        onNext: _next,
        onShare: () => _shareChapter(title),
        onMarkDone: () => _markChapterDone(title),
        markedDone: _markedDone,
        title: title,
        s: s,
      ),
    );
  }
}

class _ChapterNavBar extends StatelessWidget {
  const _ChapterNavBar({
    required this.paper,
    required this.palette,
    required this.onPrev,
    required this.onNext,
    required this.onShare,
    required this.onMarkDone,
    required this.markedDone,
    required this.title,
    required this.s,
  });

  final bool paper;
  final ReaderPalette palette;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onShare;
  final VoidCallback onMarkDone;
  final bool markedDone;
  final String title;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Color bg = paper ? palette.background : colors.surface;
    final Color fg = paper ? palette.text : colors.onSurface;
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          border: Border(top: BorderSide(color: palette.subtle.withValues(alpha: 0.25))),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: <Widget>[
            IconButton(
              tooltip: s.previousChapterTooltip,
              onPressed: onPrev,
              icon: Icon(Icons.chevron_left, color: fg),
            ),
            IconButton(
              tooltip: s.shareChapterTooltip,
              onPressed: onShare,
              icon: Icon(Icons.share_outlined, size: 20, color: fg),
            ),
            Expanded(
              child: Center(
                heightFactor: 1.0,
                child: TextButton.icon(
                  onPressed: markedDone ? null : onMarkDone,
                  icon: Icon(
                    markedDone ? Icons.check_circle : Icons.check_circle_outline,
                    size: 18,
                    color: markedDone ? colors.primary : fg,
                  ),
                  label: Text(
                    markedDone ? s.markedReadLabel : s.markReadLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: markedDone ? colors.primary : fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: s.nextChapterTooltip,
              onPressed: onNext,
              icon: Icon(Icons.chevron_right, color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookChapterPickerSheet extends StatefulWidget {
  const _BookChapterPickerSheet({
    required this.language,
    required this.initialBook,
    required this.initialChapter,
  });

  final String language;
  final int initialBook;
  final int initialChapter;

  @override
  State<_BookChapterPickerSheet> createState() => _BookChapterPickerSheetState();
}

class _BookChapterPickerSheetState extends State<_BookChapterPickerSheet> {
  late int _selectedBook = widget.initialBook;
  bool _pickingChapter = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final int chapterCount = BibleBooks.chapterCounts[_selectedBook];

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: <Widget>[
                  if (_pickingChapter)
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => setState(() => _pickingChapter = false),
                    ),
                  Expanded(
                    child: Text(
                      _pickingChapter
                          ? BibleBooks.name(_selectedBook, widget.language)
                          : (widget.language == 'hi' ? 'पुस्तक चुनें' : 'Choose a book'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _pickingChapter
                  ? GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 5,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemCount: chapterCount,
                      itemBuilder: (BuildContext context, int i) {
                        final bool isCurrent =
                            _selectedBook == widget.initialBook && i == widget.initialChapter;
                        return FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: isCurrent ? colors.primary : null,
                            foregroundColor: isCurrent ? colors.onPrimary : null,
                          ),
                          onPressed: () => Navigator.of(context).pop((_selectedBook, i)),
                          child: Text('${i + 1}'),
                        );
                      },
                    )
                  : ListView.builder(
                      itemCount: 66,
                      itemBuilder: (BuildContext context, int i) {
                        final bool isCurrent = i == widget.initialBook;
                        return ListTile(
                          title: Text(
                            BibleBooks.name(i, widget.language),
                            style: TextStyle(
                              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                              color: isCurrent ? colors.primary : null,
                            ),
                          ),
                          trailing: Text(
                            '${BibleBooks.chapterCounts[i]} ch',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          onTap: () {
                            setState(() {
                              _selectedBook = i;
                              _pickingChapter = true;
                            });
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
