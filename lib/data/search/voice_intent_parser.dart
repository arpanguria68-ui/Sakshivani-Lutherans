import '../bible/bible_books.dart';

/// Parsed result from a spoken (or typed) natural-language query.
class VoiceIntent {
  const VoiceIntent({
    required this.raw,
    required this.cleanQuery,
    this.route,
    this.actionLabel,
  });

  final String raw;
  final String cleanQuery;

  /// Direct in-app GoRouter route when the utterance maps to a specific
  /// chapter, song number, or screen (e.g. `/bible/read/hi/18/22`).
  final String? route;

  /// Friendly label for the direct action chip/card (e.g. `Open Psalm 23`).
  final String? actionLabel;

  bool get hasDirectRoute => route != null && route!.isNotEmpty;
}

/// Offline, Siri-style intent parser for Sakshi Vani voice & search queries.
/// Handles natural English, Hindi (Devanagari), and Hinglish phrases like:
/// - "open psalm twenty three" -> `/bible/read/en/18/22`
/// - "भजन संहिता तेईस खोलो" -> `/bible/read/hi/18/22`
/// - "geet 45" / "song 12" -> `/song/sakshivani/45`
/// - "show reading plan" -> `/planner`
/// - "search for grace songs" -> cleanQuery: `grace`
class VoiceIntentParser {
  const VoiceIntentParser._();

  static const Set<String> _fillerWords = <String>{
    'open', 'show', 'read', 'play', 'search', 'find', 'go', 'to', 'me', 'my',
    'the', 'for', 'in', 'a', 'an', 'on', 'about', 'please', 'chapter', 'verse',
    'bible', 'book', 'from', 'of', 'and', 'with',
    'खोलो', 'खोलें', 'दिखाओ', 'दिखाएं', 'पढ़ो', 'पढ़ें', 'सुनाओ', 'खोजो', 'खोजें',
    'गाओ', 'का', 'की', 'के', 'में', 'को', 'से', 'और', 'मुझे', 'आज', 'वाला',
    'अध्याय', 'वचन', 'कृपया', 'लिए',
  };

  static const Map<String, int> _wordNumbers = <String, int>{
    'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
    'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
    'eleven': 11, 'twelve': 12, 'thirteen': 13, 'fourteen': 14, 'fifteen': 15,
    'sixteen': 16, 'seventeen': 17, 'eighteen': 18, 'nineteen': 19,
    'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50,
    'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
    // Common Hindi spoken chapter numbers
    'एक': 1, 'दो': 2, 'तीन': 3, 'चार': 4, 'पांच': 5, 'पाँच': 5,
    'छह': 6, 'सात': 7, 'आठ': 8, 'नौ': 9, 'दस': 10,
    'ग्यारह': 11, 'बारह': 12, 'तेरह': 13, 'चौदह': 14, 'पंद्रह': 15,
    'सोलह': 16, 'सत्रह': 17, 'अठारह': 18, 'उन्नीस': 19, 'बीस': 20,
    'इक्कीस': 21, 'बाईस': 22, 'तेईस': 23, 'चौबीस': 24, 'पच्चीस': 25,
    'तीस': 30, 'चालीस': 40, 'पचास': 50, 'सौ': 100,
    'इक्यानवे': 91, 'एक सौ उन्नीस': 119,
  };

  /// Common ASR homophones / spoken aliases mapped to 0-based Bible book index.
  static const Map<String, int> _bookAliases = <String, int>{
    'some': 18, 'san': 18, 'psalm': 18, 'psalms': 18, 'सन': 18, 'सान': 18, 'भजन संहिता': 18, 'भजन': 18,
    'genesis': 0, 'उत्पत्ति': 0,
    'exodus': 1, 'निर्गमन': 1,
    'matthew': 39, 'मत्ती': 39, 'मैं थ्यू': 39,
    'mark': 40, 'मरकुस': 40,
    'luke': 41, 'लूका': 41,
    'john': 42, 'यूहन्ना': 42, 'यूहान्ना': 42,
    'acts': 43, 'प्रेरितों के काम': 43, 'प्रेरितों': 43,
    'romans': 44, 'romance': 44, 'रोमियों': 44,
    'proverbs': 19, 'नीतिवचन': 19,
    'isaiah': 22, 'यशायाह': 22,
    'hebrews': 57, 'इब्रानियों': 57,
    'james': 58, 'याकूब': 58,
    'revelation': 65, 'प्रकाशितवाक्य': 65,
  };

  static VoiceIntent parse(String input, {String preferredLanguage = 'hi'}) {
    final String raw = input.trim();
    if (raw.isEmpty) {
      return const VoiceIntent(raw: '', cleanQuery: '');
    }

    final String lower = raw.toLowerCase();
    final String normalized = _replaceSpokenNumbers(lower);

    // 1. Direct song number command (e.g. "geet 45", "song 12", "गीत 30").
    final RegExp songMatch = RegExp(
      r'(?:song|geet|hymn|गीत|भजन संख्या)\s+(\d{1,3})\b',
      caseSensitive: false,
    );
    final RegExpMatch? sm = songMatch.firstMatch(normalized);
    if (sm != null) {
      final int id = int.tryParse(sm.group(1)!) ?? 1;
      if (id >= 1 && id <= 353) {
        return VoiceIntent(
          raw: raw,
          cleanQuery: raw,
          route: '/song/sakshivani/$id',
          actionLabel: 'Open Geet $id',
        );
      }
    }

    // 2. Direct Bible book + chapter reference (English, Hindi, or homophone).
    final _BookRef? ref = _matchBibleRef(normalized, preferredLanguage);
    if (ref != null) {
      final String bookName = BibleBooks.name(ref.bookIndex, ref.language);
      final int chNum = ref.chapterIndex + 1;
      return VoiceIntent(
        raw: raw,
        cleanQuery: '$bookName $chNum',
        route: '/bible/read/${ref.language}/${ref.bookIndex}/${ref.chapterIndex}',
        actionLabel: 'Open $bookName $chNum',
      );
    }

    // 3. Direct app destination commands.
    if (_containsAny(lower, <String>['reading plan', 'planner', 'पठन योजना'])) {
      return VoiceIntent(
        raw: raw,
        cleanQuery: _stripFillers(raw),
        route: '/planner',
        actionLabel: 'Open Reading Planner',
      );
    }
    if (_containsAny(lower, <String>['catechism', 'धर्मशिक्षा', 'धर्म शिक्षा', 'luther'])) {
      return VoiceIntent(
        raw: raw,
        cleanQuery: _stripFillers(raw),
        route: '/catechism',
        actionLabel: 'Open Catechism',
      );
    }
    if (_containsAny(lower, <String>['quiz', 'प्रश्नोत्तरी'])) {
      return VoiceIntent(
        raw: raw,
        cleanQuery: _stripFillers(raw),
        route: '/quiz',
        actionLabel: 'Open Bible Quiz',
      );
    }
    if (_containsAny(lower, <String>['morning prayer', 'log prayer', 'prayer log', 'प्रार्थना'])) {
      return VoiceIntent(
        raw: raw,
        cleanQuery: _stripFillers(raw),
        route: '/tab/journey',
        actionLabel: 'Open Prayer Journey',
      );
    }

    final String cleaned = _stripFillers(raw);
    return VoiceIntent(
      raw: raw,
      cleanQuery: cleaned.isEmpty ? raw : cleaned,
    );
  }

  static _BookRef? _matchBibleRef(String normalized, String preferredLanguage) {
    final List<MapEntry<String, int>> candidates = <MapEntry<String, int>>[
      ..._bookAliases.entries,
      for (int i = 0; i < 66; i++)
        MapEntry<String, int>(BibleBooks.name(i, 'en').toLowerCase(), i),
      for (int i = 0; i < 66; i++)
        MapEntry<String, int>(BibleBooks.name(i, 'hi').toLowerCase(), i),
    ]..sort((MapEntry<String, int> a, MapEntry<String, int> b) =>
        b.key.length.compareTo(a.key.length));

    for (final MapEntry<String, int> entry in candidates) {
      final int idx = normalized.indexOf(entry.key);
      if (idx == -1) continue;
      final String after = normalized.substring(idx + entry.key.length);
      final RegExpMatch? ch = RegExp(r'(\d{1,3})').firstMatch(after);
      if (ch == null) continue;
      final int parsedChapter = int.tryParse(ch.group(1)!) ?? 0;
      if (parsedChapter < 1) continue;
      final int maxChapters = BibleBooks.chapterCounts[entry.value];
      final int chapterIndex = (parsedChapter - 1).clamp(0, maxChapters - 1);
      final bool hasDevanagari = RegExp(r'[\u0900-\u097F]').hasMatch(entry.key);
      return _BookRef(
        bookIndex: entry.value,
        chapterIndex: chapterIndex,
        language: hasDevanagari ? 'hi' : preferredLanguage,
      );
    }
    return null;
  }

  static String _replaceSpokenNumbers(String text) {
    String out = text;
    // Handle compound English numbers like "twenty three" -> "23" first.
    const Map<String, int> tens = <String, int>{
      'twenty': 20, 'thirty': 30, 'forty': 40, 'fifty': 50,
      'sixty': 60, 'seventy': 70, 'eighty': 80, 'ninety': 90,
    };
    const Map<String, int> ones = <String, int>{
      'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
      'six': 6, 'seven': 7, 'eight': 8, 'nine': 9,
    };
    tens.forEach((String tWord, int tVal) {
      ones.forEach((String oWord, int oVal) {
        out = out.replaceAll(RegExp('\\b$tWord\\s+$oWord\\b'), '${tVal + oVal}');
      });
    });

    final List<MapEntry<String, int>> entries = _wordNumbers.entries.toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) =>
          b.key.length.compareTo(a.key.length));
    for (final MapEntry<String, int> e in entries) {
      if (RegExp(r'^[\x00-\x7F]+$').hasMatch(e.key)) {
        out = out.replaceAll(RegExp('\\b${RegExp.escape(e.key)}\\b'), '${e.value}');
      } else {
        out = out.replaceAll(e.key, '${e.value}');
      }
    }
    return out;
  }

  static String _stripFillers(String raw) {
    final List<String> kept = raw
        .split(RegExp(r'\s+'))
        .where((String w) => w.isNotEmpty)
        .where((String w) => !_fillerWords.contains(w.toLowerCase()))
        .toList(growable: false);
    return kept.join(' ').trim();
  }

  static bool _containsAny(String haystack, List<String> needles) {
    for (final String n in needles) {
      if (haystack.contains(n)) return true;
    }
    return false;
  }
}

class _BookRef {
  const _BookRef({
    required this.bookIndex,
    required this.chapterIndex,
    required this.language,
  });

  final int bookIndex;
  final int chapterIndex;
  final String language;
}
