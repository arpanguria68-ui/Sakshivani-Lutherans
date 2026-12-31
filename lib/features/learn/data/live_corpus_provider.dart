import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers.dart';
import '../../../core/utils/clean_markdown.dart';
import '../../../data/models/catechism_chapter.dart';
import '../../../data/models/song.dart';
import '../../../data/search/hybrid_tracker.dart';

/// Lazily builds an in-memory [HybridCorpusMatcher] across Sakshi Vani's
/// real offline corpus (353 Hindi hymns, 660 Mundari Durang Puthi hymns,
/// and 10 Catechism chapters) — zero extra ML models or packages required.
final FutureProvider<HybridCorpusMatcher> liveHybridMatcherProvider =
    FutureProvider<HybridCorpusMatcher>((Ref ref) async {
  final content = ref.read(contentRepositoryProvider);
  final List<Song> svSongs = await content.getSongs(book: AppConstants.bookSakshivani);
  final List<Song> dpSongs = await content.getSongs(book: AppConstants.bookDurang);
  final List<CatechismChapter> chapters = await content.getCatechismChapters();

  final List<HybridCorpusDoc> docs = <HybridCorpusDoc>[];

  for (final Song s in svSongs) {
    final List<String> lines = s.lyrics
        .split('\n')
        .map((String l) => l.trim())
        .where((String l) => l.length >= 8)
        .toList(growable: false);
    if (lines.isNotEmpty) {
      docs.add(HybridCorpusDoc(
        id: 'SV-${s.id}',
        source: 'sakshivani_hi',
        title: s.title,
        lines: lines,
      ));
    }
  }

  for (final Song s in dpSongs) {
    final List<String> lines = s.lyrics
        .split('\n')
        .map((String l) => l.trim())
        .where((String l) => l.length >= 8)
        .toList(growable: false);
    if (lines.isNotEmpty) {
      docs.add(HybridCorpusDoc(
        id: 'DP-${s.id}',
        source: 'durang_mundari',
        title: s.title,
        lines: lines,
      ));
    }
  }

  for (final CatechismChapter c in chapters) {
    final List<String> lines = cleanCatechismMarkdown(c.content)
        .split('\n')
        .map((String l) => l
            .replaceAll(RegExp(r'^#{1,6}\s*'), '')
            .replaceAll(RegExp(r'^>\s*'), '')
            .replaceAll(RegExp(r'\*\*|\*|_'), '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim())
        .where((String l) => l.length >= 14)
        .toList(growable: false);
    if (lines.isNotEmpty) {
      docs.add(HybridCorpusDoc(
        id: 'CAT-${c.id}',
        source: 'catechism',
        title: c.title,
        lines: lines,
      ));
    }
  }

  return HybridCorpusMatcher(docs);
});
