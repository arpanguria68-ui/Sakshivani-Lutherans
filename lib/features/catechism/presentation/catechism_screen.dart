import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../core/utils/clean_markdown.dart';
import '../../../data/models/catechism_chapter.dart';
import '../../../data/search/voice_intent_parser.dart';
import '../../../shared/widgets/app_backdrop.dart';
import '../../../shared/widgets/highlighted_text.dart';
import '../../../shared/widgets/loading_skeleton.dart';
import '../../../shared/widgets/sakshi_openrive_elements.dart';
import '../../../shared/widgets/tactile_button.dart';
import '../../../shared/widgets/voice_search_mic_button.dart';
import '../../../shared/widgets/error_boundary.dart';

/// Shared easing from Sakshi Vani's motion grammar (strong ease-out, no bounce
/// overshoot) so accordions and presses settle crisply.
const Curve _kSettleCurve = Cubic(0.23, 1.0, 0.32, 1.0);

class CatechismScreen extends ConsumerStatefulWidget {
  const CatechismScreen({super.key});

  @override
  ConsumerState<CatechismScreen> createState() => _CatechismScreenState();
}

class _CatechismScreenState extends ConsumerState<CatechismScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final Map<String, FocusNode> _headerFocusNodes = <String, FocusNode>{};
  String _query = '';
  String? _expandedChapterId;
  bool _navigating = false;

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    for (final FocusNode node in _headerFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  FocusNode _focusNodeFor(String chapterId) {
    return _headerFocusNodes.putIfAbsent(
      chapterId,
      () => FocusNode(debugLabel: 'catechism-header-$chapterId'),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
    if (_searchFocusNode.canRequestFocus) {
      _searchFocusNode.requestFocus();
    }
  }

  void _toggleExpanded(String chapterId) {
    setState(() {
      _expandedChapterId = _expandedChapterId == chapterId ? null : chapterId;
    });
  }

  void _collapseChapter(String chapterId, {bool restoreFocus = true}) {
    if (_expandedChapterId != chapterId) return;
    setState(() => _expandedChapterId = null);
    if (restoreFocus) {
      final FocusNode? node = _headerFocusNodes[chapterId];
      if (node != null && node.canRequestFocus) {
        node.requestFocus();
      }
    }
  }

  Future<void> _openChapter(CatechismChapter chapter) async {
    if (_navigating) return;
    _navigating = true;
    try {
      await context.push('/catechism/${chapter.id}');
    } finally {
      _navigating = false;
    }
  }

  KeyEventResult _handleScreenEscape(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (_expandedChapterId != null) {
      _collapseChapter(_expandedChapterId!, restoreFocus: true);
      return KeyEventResult.handled;
    }
    if (_query.isNotEmpty) {
      _clearSearch();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Set<String> _searchTerms(String query) {
    return query
        .trim()
        .split(RegExp(r'\s+'))
        .where((String t) => t.length >= 2)
        .toSet();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<List<CatechismChapter>> chapters = ref.watch(catechismChaptersProvider);
    final AppStrings s = ref.watch(appStringsProvider);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final bool reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Set<String> terms = _searchTerms(_query);

    return Scaffold(
      appBar: AppBar(title: Text(s.catechismTitle)),
      body: AppBackdrop(
        child: SafeArea(
          child: Focus(
            canRequestFocus: false,
            onKeyEvent: _handleScreenEscape,
            child: Column(
              children: <Widget>[
                // Persistent anchor strip: Luther-rose wax seal crest + count
                // stays anchored above the scrollable list during filtering and
                // accordion toggles (adapted from Amie 1317709420).
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Row(
                    children: <Widget>[
                      const OpenRiveCatechismSeal(size: 52),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              s.catechismSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurface.withValues(alpha: 0.72),
                                height: 1.35,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (chapters.value != null) ...<Widget>[
                              const SizedBox(height: 4),
                              _ChapterCountBadge(
                                label: s.catechismChaptersCount(
                                  _filterChapters(chapters.value!).length,
                                  chapters.value!.length,
                                ),
                                isDark: isDark,
                                colors: colors,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Focus(
                    canRequestFocus: false,
                    onKeyEvent: (_, KeyEvent event) {
                      if (event is KeyDownEvent &&
                          event.logicalKey == LogicalKeyboardKey.escape &&
                          _query.isNotEmpty) {
                        _clearSearch();
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: s.catechismSearchHint,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            VoiceSearchMicButton(
                              language: 'hi',
                              tooltip: s.catechismVoiceTooltip,
                              onTranscript: (String spoken) {
                                final VoiceIntent intent = VoiceIntentParser.parse(spoken);
                                _searchController.text = intent.cleanQuery;
                                _searchController.selection = TextSelection.collapsed(
                                  offset: intent.cleanQuery.length,
                                );
                                setState(() {
                                  _query = intent.cleanQuery.trim();
                                  _expandedChapterId = null;
                                });
                              },
                            ),
                            AnimatedSwitcher(
                              duration: reduced
                                  ? Duration.zero
                                  : const Duration(milliseconds: 140),
                              child: _query.isNotEmpty
                                  ? IconButton(
                                      key: const ValueKey<String>('clear-search'),
                                      tooltip: s.catechismClearSearch,
                                      icon: const Icon(Icons.close),
                                      onPressed: _clearSearch,
                                    )
                                  : const SizedBox.shrink(
                                      key: ValueKey<String>('no-clear'),
                                    ),
                            ),
                          ],
                        ),
                      ),
                      onChanged: (String v) {
                        final String next = v.trim();
                        if (next == _query) return;
                        setState(() {
                          _query = next;
                          final List<CatechismChapter>? all = chapters.value;
                          if (all != null && _expandedChapterId != null) {
                            final bool stillVisible = _filterChapters(all)
                                .any((CatechismChapter c) => c.id == _expandedChapterId);
                            if (!stillVisible) {
                              _expandedChapterId = null;
                            }
                          }
                        });
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: chapters.when(
                    loading: () => const CatechismListSkeleton(),
                    error: (Object e, StackTrace _) =>
                        Center(child: Text(friendlyErrorMessage(e, fallback: s.catechismLoadError))),
                    data: (List<CatechismChapter> items) {
                      final List<CatechismChapter> filtered = _filterChapters(items);
                      if (filtered.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  s.catechismNoMatch(_query),
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurface.withValues(alpha: 0.72),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextButton.icon(
                                  onPressed: _clearSearch,
                                  icon: const Icon(Icons.close, size: 18),
                                  label: Text(s.catechismClearSearch),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return FocusTraversalGroup(
                        policy: ReadingOrderTraversalPolicy(),
                        child: ListView.separated(
                        key: const PageStorageKey<String>('catechism_list_scroll'),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (BuildContext context, int index) {
                            final CatechismChapter chapter = filtered[index];
                            final int originalNumber = items.indexOf(chapter) + 1;
                            final bool isExpanded = _expandedChapterId == chapter.id;
                            return _CatechismChapterCard(
                              key: ValueKey<String>(chapter.id),
                              chapter: chapter,
                              chapterNumber: originalNumber > 0 ? originalNumber : index + 1,
                              expanded: isExpanded,
                              reducedMotion: reduced,
                              searchQuery: _query,
                              searchTerms: terms,
                              strings: s,
                              focusNode: _focusNodeFor(chapter.id),
                              onToggle: () => _toggleExpanded(chapter.id),
                              onCollapse: () => _collapseChapter(chapter.id, restoreFocus: true),
                              onOpen: () => _openChapter(chapter),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<CatechismChapter> _filterChapters(List<CatechismChapter> items) {
    final String q = _query.toLowerCase();
    if (q.isEmpty) return items;
    return items.where((CatechismChapter c) {
      return c.title.toLowerCase().contains(q) ||
          c.content.toLowerCase().contains(q);
    }).toList(growable: false);
  }
}

class _ChapterCountBadge extends StatelessWidget {
  const _ChapterCountBadge({
    required this.label,
    required this.isDark,
    required this.colors,
  });

  final String label;
  final bool isDark;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: isDark ? 0.22 : 0.10),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: colors.primary,
        ),
      ),
    );
  }
}

/// Interactive chapter card combining:
/// - Inline accordion preview (`Amie 1317709420`): single persistent anchor
///   (badge + title + rotating chevron) expands a verbatim excerpt and actions
///   inline without replacing the list.
/// - Tactile press + shared-element header continuity (`Agora 1129464228`):
///   badge & title carry `Hero` tags into `CatechismChapterScreen` when motion
///   is enabled; press down cancels safely on scroll/drag.
class _CatechismChapterCard extends StatefulWidget {
  const _CatechismChapterCard({
    super.key,
    required this.chapter,
    required this.chapterNumber,
    required this.expanded,
    required this.reducedMotion,
    required this.searchQuery,
    required this.searchTerms,
    required this.strings,
    required this.focusNode,
    required this.onToggle,
    required this.onCollapse,
    required this.onOpen,
  });

  final CatechismChapter chapter;
  final int chapterNumber;
  final bool expanded;
  final bool reducedMotion;
  final String searchQuery;
  final Set<String> searchTerms;
  final AppStrings strings;
  final FocusNode focusNode;
  final VoidCallback onToggle;
  final VoidCallback onCollapse;
  final VoidCallback onOpen;

  @override
  State<_CatechismChapterCard> createState() => _CatechismChapterCardState();
}

class _CatechismChapterCardState extends State<_CatechismChapterCard> {
  bool _pressed = false;
  bool _focused = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  /// Extracts a short verbatim excerpt from the sacred catechism markdown
  /// without translating or altering any words. When searching, centers the
  /// excerpt around the first matching line.
  String _excerpt() {
    final List<String> lines = cleanCatechismMarkdown(widget.chapter.content)
        .split('\n')
        .map((String l) => l
            .replaceAll(RegExp(r'^#{1,6}\s*'), '')
            .replaceAll(RegExp(r'[*_`>]'), '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim())
        .where((String l) => l.isNotEmpty)
        .toList(growable: false);

    if (lines.isEmpty) return '';

    final String q = widget.searchQuery.toLowerCase();
    int start = 0;
    if (q.isNotEmpty) {
      final int hit = lines.indexWhere((String l) => l.toLowerCase().contains(q));
      if (hit >= 0) {
        start = hit;
      } else if (lines.length > 1 &&
          lines.first.toLowerCase() == widget.chapter.title.trim().toLowerCase()) {
        start = 1;
      }
    } else if (lines.length > 1 &&
        lines.first.toLowerCase().contains(widget.chapter.title.trim().toLowerCase())) {
      start = 1;
    }

    final String joined = lines.skip(start).take(3).join(' ');
    if (joined.length <= 180) return joined;
    return '${joined.substring(0, 179).trimRight()}…';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final bool expanded = widget.expanded;
    final bool reduced = widget.reducedMotion;
    final String excerpt = _excerpt();

    final Color top = expanded
        ? (isDark ? const Color(0xFF3A2720) : const Color(0xFFFFFBF7))
        : (isDark ? const Color(0xFF2E201B) : const Color(0xFFFDF8F3));
    final Color bottom = expanded
        ? (isDark ? const Color(0xFF2A1C17) : const Color(0xFFF8EDE3))
        : (isDark ? const Color(0xFF211713) : const Color(0xFFF3E7DB));

    final Color borderColor = _focused
        ? colors.primary
        : expanded
            ? colors.primary.withValues(alpha: isDark ? 0.55 : 0.38)
            : colors.outlineVariant.withValues(alpha: isDark ? 0.25 : 0.35);

    const BorderRadius cardRadius = BorderRadius.all(Radius.circular(22));
    final double scale = (!reduced && _pressed) ? 0.985 : 1.0;

    final Widget badge = Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: expanded
            ? colors.primary
            : colors.primary.withValues(alpha: isDark ? 0.24 : 0.13),
      ),
      child: Text(
        '${widget.chapterNumber}',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: expanded ? colors.onPrimary : colors.primary,
        ),
      ),
    );

    final Widget titleWidget = HighlightedText(
      text: widget.chapter.title,
      terms: widget.searchTerms,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleMedium?.copyWith(
        color: colors.onSurface,
        height: 1.35,
      ),
    );

    return AnimatedScale(
      scale: scale,
      duration: reduced ? Duration.zero : Duration(milliseconds: _pressed ? 90 : 180),
      curve: _pressed ? Curves.easeOut : _kSettleCurve,
      child: AnimatedContainer(
        duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
        curve: _kSettleCurve,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[top, bottom],
          ),
          borderRadius: cardRadius,
          border: Border.all(
            color: borderColor,
            width: _focused ? 2.0 : 1.0,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: expanded ? 0.42 : 0.28)
                  : colors.primary.withValues(alpha: expanded ? 0.14 : 0.08),
              blurRadius: expanded ? 22 : 16,
              offset: Offset(0, expanded ? 10 : 7),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: cardRadius,
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Persistent anchored header row (badge + title + chevron).
              Semantics(
                button: true,
                expanded: expanded,
                label: '${widget.chapterNumber}. ${widget.chapter.title}',
                hint: expanded
                    ? widget.strings.catechismCollapseHint
                    : widget.strings.catechismExpandHint,
                child: Listener(
                  onPointerDown: (_) => _setPressed(true),
                  onPointerUp: (_) => _setPressed(false),
                  onPointerCancel: (_) => _setPressed(false),
                  child: Focus(
                    focusNode: widget.focusNode,
                    onFocusChange: (bool f) => setState(() => _focused = f),
                    onKeyEvent: (_, KeyEvent event) {
                      if (event is! KeyDownEvent) return KeyEventResult.ignored;
                      final LogicalKeyboardKey key = event.logicalKey;
                      if (key == LogicalKeyboardKey.enter ||
                          key == LogicalKeyboardKey.space) {
                        widget.onToggle();
                        return KeyEventResult.handled;
                      }
                      if (key == LogicalKeyboardKey.escape && expanded) {
                        widget.onCollapse();
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: InkWell(
                      canRequestFocus: false,
                      borderRadius: cardRadius,
                      onTap: widget.onToggle,
                      hoverColor: colors.primary.withValues(alpha: 0.04),
                      splashColor: colors.primary.withValues(alpha: 0.06),
                      highlightColor: colors.primary.withValues(alpha: 0.03),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 62),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: <Widget>[
                              HeroMode(
                                enabled: !reduced,
                                child: Hero(
                                  tag: 'catechism-badge-${widget.chapter.id}',
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: badge,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: HeroMode(
                                  enabled: !reduced,
                                  child: Hero(
                                    tag: 'catechism-title-${widget.chapter.id}',
                                    child: Material(
                                      type: MaterialType.transparency,
                                      child: titleWidget,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              AnimatedRotation(
                                turns: expanded ? 0.5 : 0.0,
                                duration: reduced
                                    ? Duration.zero
                                    : const Duration(milliseconds: 200),
                                curve: _kSettleCurve,
                                child: Icon(
                                  Icons.expand_more_rounded,
                                  color: expanded
                                      ? colors.primary
                                      : colors.onSurface.withValues(alpha: 0.62),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Inline expandable preview panel — closed branch is excluded
              // from semantics, hit-testing, and keyboard tab order. Under
              // reduced motion, swap directly instead of passing Duration.zero
              // to AnimatedSize (which mutates RenderAnimatedSize during layout).
              if (reduced)
                expanded
                    ? _ExpandedPreviewPanel(
                        excerpt: excerpt,
                        searchTerms: widget.searchTerms,
                        reducedMotion: reduced,
                        strings: widget.strings,
                        onOpen: widget.onOpen,
                        onCollapse: widget.onCollapse,
                      )
                    : const SizedBox.shrink()
              else
                AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: _kSettleCurve,
                  alignment: Alignment.topCenter,
                  child: expanded
                      ? _ExpandedPreviewPanel(
                          excerpt: excerpt,
                          searchTerms: widget.searchTerms,
                          reducedMotion: reduced,
                          strings: widget.strings,
                          onOpen: widget.onOpen,
                          onCollapse: widget.onCollapse,
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedPreviewPanel extends StatefulWidget {
  const _ExpandedPreviewPanel({
    required this.excerpt,
    required this.searchTerms,
    required this.reducedMotion,
    required this.strings,
    required this.onOpen,
    required this.onCollapse,
  });

  final String excerpt;
  final Set<String> searchTerms;
  final bool reducedMotion;
  final AppStrings strings;
  final VoidCallback onOpen;
  final VoidCallback onCollapse;

  @override
  State<_ExpandedPreviewPanel> createState() => _ExpandedPreviewPanelState();
}

class _ExpandedPreviewPanelState extends State<_ExpandedPreviewPanel> {
  bool _ctaFocused = false;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool reduced = widget.reducedMotion;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduced ? 1.0 : 0.0, end: 1.0),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 190),
      curve: _kSettleCurve,
      builder: (BuildContext context, double t, Widget? child) {
        final double dy = reduced ? 0.0 : (1.0 - t) * 8.0;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Divider(color: colors.outlineVariant.withValues(alpha: 0.45), height: 1),
            if (widget.excerpt.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              HighlightedText(
                text: widget.excerpt,
                terms: widget.searchTerms,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurface.withValues(alpha: 0.84),
                  height: 1.5,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: Focus(
                    onFocusChange: (bool f) => setState(() => _ctaFocused = f),
                    onKeyEvent: (_, KeyEvent event) {
                      if (event is KeyDownEvent &&
                          (event.logicalKey == LogicalKeyboardKey.enter ||
                              event.logicalKey == LogicalKeyboardKey.space)) {
                        widget.onOpen();
                        return KeyEventResult.handled;
                      }
                      return KeyEventResult.ignored;
                    },
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: _ctaFocused
                            ? Border.all(color: colors.onSurface, width: 2)
                            : null,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(_ctaFocused ? 2 : 0),
                        child: TactileButton(
                          onPressed: widget.onOpen,
                          color: colors.primary,
                          borderRadius: 14,
                          minHeight: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  widget.strings.catechismReadChapter,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 18,
                                color: colors.onPrimary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: widget.onCollapse,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 18),
                  label: Text(widget.strings.catechismCollapse),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final FutureProvider<List<CatechismChapter>> catechismChaptersProvider =
    FutureProvider<List<CatechismChapter>>((Ref ref) async {
  return ref.read(contentRepositoryProvider).getCatechismChapters();
});
