import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/providers.dart';
import '../../../data/models/bible_verse.dart';
import '../../../data/models/catechism_chapter.dart';
import '../../../data/models/song.dart';
import '../../../data/search/text_utils.dart';
import '../../../data/search/voice_intent_parser.dart';
import '../../../shared/widgets/ad_banner.dart';
import '../../../shared/widgets/app_backdrop.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/voice_search_mic_button.dart';
import '../../../shared/widgets/error_boundary.dart';

class GlobalSearchScreen extends ConsumerStatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  ConsumerState<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends ConsumerState<GlobalSearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  VoiceIntent? _intent;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyInput(String value, {bool autoNavigate = false}) {
    final VoiceIntent intent = VoiceIntentParser.parse(value);
    setState(() {
      _query = intent.cleanQuery;
      _intent = intent.hasDirectRoute ? intent : null;
    });
    if (autoNavigate && intent.hasDirectRoute) {
      context.push(intent.route!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<GlobalSearchResult> result = ref.watch(globalSearchProvider(_query));
    final AppStrings s = ref.watch(appStringsProvider);
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(s.globalSearchTitle)),
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerWidget()),
      body: AppBackdrop(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: <Widget>[
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.globalSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      VoiceSearchMicButton(
                        language: 'auto',
                        tooltip: 'Voice command or search (TinyASR)',
                        onTranscript: (String spoken) {
                          _controller.text = spoken;
                          _applyInput(spoken, autoNavigate: false);
                        },
                      ),
                      if (_controller.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _controller.clear();
                            setState(() {
                              _query = '';
                              _intent = null;
                            });
                          },
                        ),
                    ],
                  ),
                ),
                onChanged: (String value) => _applyInput(value),
                onSubmitted: (String value) => _applyInput(value, autoNavigate: true),
              ),
              if (_intent != null) ...<Widget>[
                const SizedBox(height: 12),
                GlassCard(
                  onTap: () => context.push(_intent!.route!),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.bolt_outlined, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _intent!.actionLabel!,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'Direct jump from “${_intent!.raw}”',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward_rounded, color: colors.primary),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (_query.trim().isEmpty)
                const Text(
                  'Type or tap the mic to search songs (HI/Mundari), Bible (HI/EN), and catechism — or say commands like “Psalm 23” or “Geet 12”.',
                )
              else
                result.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (Object e, StackTrace _) => Text(friendlyErrorMessage(e, fallback: 'Search failed. Please try again.')),
                  data: (GlobalSearchResult data) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _SectionHeader(title: 'Songs', count: data.songs.length),
                        const SizedBox(height: 8),
                        ...data.songs.map((Song song) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: GlassCard(
                                onTap: () => context.push('/song/${song.book}/${song.id}'),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text('Geet ${song.id} • ${song.title}'),
                                    const SizedBox(height: 4),
                                    Text(song.category, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                            )),
                        const SizedBox(height: 8),
                        _SectionHeader(title: 'Bible', count: data.verses.length),
                        const SizedBox(height: 8),
                        ...data.verses.map((BibleVerse verse) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: GlassCard(
                                onTap: () => context.go('/tab/bible'),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(verse.reference),
                                    const SizedBox(height: 4),
                                    Text(verse.text, maxLines: 3, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                            )),
                        const SizedBox(height: 8),
                        _SectionHeader(title: 'Catechism', count: data.catechism.length),
                        const SizedBox(height: 8),
                        ...data.catechism.map((CatechismChapter chapter) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: GlassCard(
                                onTap: () => context.push('/catechism/${chapter.id}'),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(chapter.title),
                                    const SizedBox(height: 4),
                                    Text(
                                      chapter.content.replaceAll('\n', ' '),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            )),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(width: 6),
        Text('($count)'),
      ],
    );
  }
}

class GlobalSearchResult {
  const GlobalSearchResult({
    required this.songs,
    required this.verses,
    required this.catechism,
  });

  final List<Song> songs;
  final List<BibleVerse> verses;
  final List<CatechismChapter> catechism;
}

final globalSearchProvider = FutureProvider.family<GlobalSearchResult, String>(
  (ref, String query) async {
    final String q = query.trim();
    if (q.isEmpty) {
      return const GlobalSearchResult(
        songs: <Song>[],
        verses: <BibleVerse>[],
        catechism: <CatechismChapter>[],
      );
    }

    final searchRepo = ref.read(searchRepositoryProvider);
    final songHits = await searchRepo.searchAllSongs(q, limit: 20);
    final songs = songHits.map((h) => h.ref).toList(growable: false);
    final verseHits = await searchRepo.searchVersesAllLanguages(q, limit: 20);
    final verses = verseHits.map((h) => h.ref).toList(growable: false);
    final catechism = await ref.read(contentRepositoryProvider).getCatechismChapters();

    // Token + phonetic-folded matching so Hindi/Hinglish voice queries match
    // catechism chapters even with slight vowel/spelling differences.
    final Set<String> qTokens = TextUtils.tokenize(q).toSet();
    final Set<String> qPhon = qTokens.map(TextUtils.phoneticFold).where((s) => s.isNotEmpty).toSet();
    final String lower = q.toLowerCase();
    final List<CatechismChapter> catechismFiltered = catechism.where((CatechismChapter c) {
      final String combined = '${c.title} ${c.content}';
      if (combined.toLowerCase().contains(lower)) return true;
      if (qPhon.isEmpty) return false;
      final Set<String> docPhon = TextUtils.tokenize(combined).map(TextUtils.phoneticFold).toSet();
      return qPhon.any(docPhon.contains);
    }).take(20).toList(growable: false);

    return GlobalSearchResult(
      songs: songs.take(20).toList(growable: false),
      verses: verses,
      catechism: catechismFiltered,
    );
  },
);
