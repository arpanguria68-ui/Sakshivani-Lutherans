import 'dart:math' as math;

/// Pure-Dart hybrid recognition & alignment engine tuned for Sakshi Vani's
/// real corpus: English Bible, Hindi Bible & hymns, Mundari Durang Puthi
/// (Devanagari), and Luther's Small Catechism.
///
/// Zero extra ML models or packages required; runs in single-digit ms on
/// mid-tier Android phones (`arm64-v8a` and `x86_64`).
class HybridCorpusDoc {
  HybridCorpusDoc({
    required this.id,
    required this.source,
    required this.title,
    required this.lines,
  })  : normLines = lines.map(normalizeForMatch).toList(growable: false),
        normFull = normalizeForMatch('$title ${lines.join(' ')}');

  final String id;
  final String source; // 'sakshivani_hi' | 'durang_mundari' | 'catechism' | 'bible'
  final String title;
  final List<String> lines;
  final List<String> normLines;
  final String normFull;
}

class HybridMatch {
  const HybridMatch({required this.doc, required this.score});
  final HybridCorpusDoc doc;
  final double score;
}

final RegExp _cleanRe = RegExp(
  r'\[cite_start\]|\[cite:[^\]]*\]|[\(\)\[\]\{\},.!?;:\"'
  '`'
  r'#*_\-–—/\\|0-9०-९]+',
);
final RegExp _spaceRe = RegExp(r'\s+');

const Map<String, String> _charMap = <String, String>{
  '\u093c': '', // nukta
  '\u0901': 'न', // chandrabindu
  '\u0902': 'न', // anusvara
  '\u0903': '', // visarga (common in Mundari e.g. "नाअ:")
  '\u0964': ' ', // danda
  '\u0965': ' ', // double danda
  'ी': 'ि',
  'ू': 'ु',
  'ै': 'े',
  'ौ': 'ो',
  'श': 'स',
  'ष': 'स',
  'ण': 'न',
  'व': 'ब',
  'ऋ': 'रि',
  'ॉ': 'ो',
  'ॅ': 'े',
};

/// Normalizes English, Hindi, and Mundari (Devanagari) text for fuzzy
/// phonetic matching against noisy on-device ASR output.
String normalizeForMatch(String text) {
  String t = text.toLowerCase();
  t = t.replaceAll('ढ़', 'ड').replaceAll('ड़', 'ड');
  t = t.replaceAll(_cleanRe, ' ');
  final StringBuffer sb = StringBuffer();
  for (int i = 0; i < t.length; i++) {
    final String ch = t[i];
    sb.write(_charMap[ch] ?? ch);
  }
  return sb.toString().replaceAll(_spaceRe, ' ').trim();
}

/// Counts character n-grams (default 3) for fast typo/matra-tolerant similarity.
Map<String, int> charNgrams(String text, {int n = 3}) {
  final String compact = text.replaceAll(' ', '_');
  final Map<String, int> counts = <String, int>{};
  if (compact.isEmpty) return counts;
  if (compact.length < n) {
    counts[compact] = 1;
    return counts;
  }
  for (int i = 0; i <= compact.length - n; i++) {
    final String g = compact.substring(i, i + n);
    counts[g] = (counts[g] ?? 0) + 1;
  }
  return counts;
}

/// Overlap ratio `[0..1]` of query n-grams found inside [targetNorm].
double ngramOverlap(String queryNorm, String targetNorm, {int n = 3}) {
  final Map<String, int> qg = charNgrams(queryNorm, n: n);
  final Map<String, int> tg = charNgrams(targetNorm, n: n);
  if (qg.isEmpty || tg.isEmpty) return 0.0;
  int common = 0;
  int total = 0;
  qg.forEach((String g, int qCount) {
    total += qCount;
    final int tCount = tg[g] ?? 0;
    if (tCount > 0) common += qCount < tCount ? qCount : tCount;
  });
  return total == 0 ? 0.0 : common / total;
}

/// Fast in-memory char 3-gram BM25 inverted index with token-overlap reranking.
class HybridCorpusMatcher {
  HybridCorpusMatcher(List<HybridCorpusDoc> documents)
      : docs = List<HybridCorpusDoc>.unmodifiable(documents) {
    _buildIndex();
  }

  final List<HybridCorpusDoc> docs;
  final Map<String, List<_Posting>> _inverted = <String, List<_Posting>>{};
  final List<int> _docLen = <int>[];
  final Map<String, double> _idf = <String, double>{};
  double _avgDocLen = 1.0;

  void _buildIndex() {
    if (docs.isEmpty) return;
    int totalLen = 0;
    for (int idx = 0; idx < docs.length; idx++) {
      final Map<String, int> grams = charNgrams(docs[idx].normFull, n: 3);
      final int len = grams.values.fold<int>(0, (int a, int b) => a + b);
      final int safeLen = len == 0 ? 1 : len;
      _docLen.add(safeLen);
      totalLen += safeLen;
      grams.forEach((String g, int tf) {
        (_inverted[g] ??= <_Posting>[]).add(_Posting(idx, tf));
      });
    }
    final int n = docs.length;
    _avgDocLen = totalLen / n;
    _inverted.forEach((String g, List<_Posting> post) {
      _idf[g] = math.log(1.0 + (n - post.length) / (post.length + 0.5));
    });
  }

  List<HybridMatch> search(String query, {int topK = 3}) {
    final String nq = normalizeForMatch(query);
    if (nq.isEmpty || docs.isEmpty) return const <HybridMatch>[];
    final Map<String, int> qGrams = charNgrams(nq, n: 3);
    final Set<String> qTokens = nq.split(' ').where((String w) => w.isNotEmpty).toSet();
    final Map<int, double> scores = <int, double>{};
    const double k1 = 1.2;
    const double b = 0.75;

    qGrams.forEach((String g, int _) {
      final List<_Posting>? postings = _inverted[g];
      if (postings == null) return;
      final double gIdf = _idf[g] ?? 0.0;
      for (final _Posting p in postings) {
        final double denom = p.tf + k1 * (1.0 - b + b * _docLen[p.docIdx] / _avgDocLen);
        final double inc = gIdf * (p.tf * (k1 + 1.0)) / denom;
        scores[p.docIdx] = (scores[p.docIdx] ?? 0.0) + inc;
      }
    });

    final List<MapEntry<int, double>> top = scores.entries.toList()
      ..sort((MapEntry<int, double> a, MapEntry<int, double> b) => b.value.compareTo(a.value));
    final List<MapEntry<int, double>> candidates =
        top.length > 20 ? top.sublist(0, 20) : top;

    final List<HybridMatch> reranked = <HybridMatch>[];
    for (final MapEntry<int, double> entry in candidates) {
      final Set<String> dTokens =
          docs[entry.key].normFull.split(' ').where((String w) => w.isNotEmpty).toSet();
      int overlapCount = 0;
      for (final String qt in qTokens) {
        if (dTokens.contains(qt)) overlapCount++;
      }
      final double overlap = qTokens.isEmpty ? 0.0 : overlapCount / qTokens.length;
      reranked.add(
        HybridMatch(doc: docs[entry.key], score: entry.value * (1.0 + 0.85 * overlap)),
      );
    }
    reranked.sort((HybridMatch a, HybridMatch b) => b.score.compareTo(a.score));
    return reranked.length > topK ? reranked.sublist(0, topK) : reranked;
  }
}

class _Posting {
  const _Posting(this.docIdx, this.tf);
  final int docIdx;
  final int tf;
}

/// "Church Brain": monotonic line/stanza cursor that resists coughing,
/// silence, and random false-positive jumps while favoring forward progress.
class MonotonicLineTracker {
  MonotonicLineTracker(List<String> lines, {this.minConfidence = 0.22})
      : _normLines = lines.map(normalizeForMatch).toList(growable: false);

  final List<String> _normLines;
  final double minConfidence;
  int _cursor = 0;

  int get cursor => _cursor;

  /// Manual swipe/tap always wins and immediately re-anchors the tracker.
  void jumpTo(int index) {
    if (_normLines.isEmpty) return;
    _cursor = index.clamp(0, _normLines.length - 1);
  }

  /// Processes a noisy ASR chunk. Returns true if the cursor updated.
  bool update(String heardText) {
    if (_normLines.isEmpty) return false;
    final String nh = normalizeForMatch(heardText);
    if (nh.isEmpty) return false;

    int bestIdx = _cursor;
    double bestScore = -999.0;
    double bestRawSim = 0.0;

    for (int i = 0; i < _normLines.length; i++) {
      final double sim = ngramOverlap(nh, _normLines[i]);
      final int delta = i - _cursor;
      final double bias;
      if (delta == 0) {
        bias = 0.08;
      } else if (delta == 1 || delta == 2) {
        bias = 0.14;
      } else if (delta < 0) {
        bias = -0.10;
      } else {
        bias = -0.06;
      }
      final double score = sim + bias;
      if (score > bestScore) {
        bestScore = score;
        bestIdx = i;
        bestRawSim = sim;
      }
    }

    if (bestRawSim < minConfidence) return false;
    _cursor = bestIdx;
    return true;
  }
}

/// "Read With Me": word-by-word monotonic fuzzy aligner for guided aloud
/// reading in English, Hindi, and Mundari Devanagari.
class ReadAlongAligner {
  ReadAlongAligner(String targetLine)
      : words = targetLine.trim().split(_spaceRe).where((String w) => w.isNotEmpty).toList(),
        _normWords = targetLine
            .trim()
            .split(_spaceRe)
            .where((String w) => w.isNotEmpty)
            .map(normalizeForMatch)
            .toList();

  final List<String> words;
  final List<String> _normWords;
  int _matched = 0;

  int get matchedCount => _matched;
  int get activeIndex => _matched < words.length ? _matched : -1;
  int get remainingCount => words.length - _matched;
  bool get isComplete => _matched >= words.length;

  void reset() => _matched = 0;

  /// Advances manually by one word (used for tap-to-read / non-ARM64 fallback).
  void stepNext() {
    if (_matched < words.length) _matched++;
  }

  /// Feeds spoken text from on-device ASR and advances across matched words.
  /// Returns the number of newly matched words.
  int ingest(String spokenChunk, {int lookAhead = 3, double threshold = 0.55}) {
    final int before = _matched;
    final List<String> tokens = normalizeForMatch(spokenChunk)
        .split(' ')
        .where((String w) => w.isNotEmpty)
        .toList();

    for (final String cw in tokens) {
      final int end = math.min(_normWords.length, _matched + lookAhead);
      for (int j = _matched; j < end; j++) {
        final String tw = _normWords[j];
        final bool exact = cw == tw;
        final bool fuzzy = cw.length >= 3 && ngramOverlap(cw, tw) >= threshold;
        if (exact || fuzzy) {
          _matched = j + 1;
          break;
        }
      }
    }
    return _matched - before;
  }
}
