import 'package:flutter_test/flutter_test.dart';
import 'package:sakshi_vani/data/search/hybrid_tracker.dart';

void main() {
  group('normalizeForMatch', () {
    test('normalizes Devanagari matras, sibilants, visarga, and markdown', () {
      expect(
        normalizeForMatch('[cite_start] नाअ: शान्ति की पूजा॥'),
        equals('नाअ सान्ति कि पुजा'),
      );
    });

    test('normalizes English punctuation and case', () {
      expect(
        normalizeForMatch('Psalm 23:1 — "The Lord is my shepherd!"'),
        equals('psalm the lord is my shepherd'),
      );
    });
  });

  group('HybridCorpusMatcher', () {
    final HybridCorpusMatcher matcher = HybridCorpusMatcher(<HybridCorpusDoc>[
      HybridCorpusDoc(
        id: 'SV-1',
        source: 'sakshivani_hi',
        title: 'हल्लेलूयाह धन स्तुति जय',
        lines: const <String>[
          'हल्लेलूयाह धन स्तुति जय',
          'ईश्वर पिता को जो सदैव',
          'राज्य सर्वथा से करता',
        ],
      ),
      HybridCorpusDoc(
        id: 'DP-1',
        source: 'durang_mundari',
        title: 'नाअ:ले हुण्डिअकना',
        lines: const <String>[
          'नाअ:ले हुण्डिअकना',
          'आयुमते कजि अमअ:',
          'हे प्रभु देंगालेमे',
        ],
      ),
      HybridCorpusDoc(
        id: 'CAT-1',
        source: 'catechism',
        title: 'दस आज्ञा',
        lines: const <String>[
          'परमेश्वर तेरा प्रभु मैं हूँ',
          'मेरे सिवाय तेरे और कोई ईश्वर न हों',
        ],
      ),
    ]);

    test('matches noisy Hindi hymn lyric cleanly', () {
      final List<HybridMatch> res = matcher.search('हळलेलुया स्तुती जय ईस्वर');
      expect(res, isNotEmpty);
      expect(res.first.doc.id, equals('SV-1'));
    });

    test('matches noisy Mundari Devanagari lyric cleanly', () {
      final List<HybridMatch> res = matcher.search('नाअले हुंडिअकना हे प्रबु');
      expect(res, isNotEmpty);
      expect(res.first.doc.id, equals('DP-1'));
    });
  });

  group('MonotonicLineTracker', () {
    test('advances forward and holds cursor on cough/noise', () {
      final MonotonicLineTracker tracker = MonotonicLineTracker(const <String>[
        'हल्लेलूयाह धन स्तुति जय',
        'ईश्वर पिता को जो सदैव',
        'राज्य सर्वथा से करता',
        'तू है हमारा जीवन नाथ',
      ]);

      expect(tracker.update('हळलेलुया स्तुति जय'), isTrue);
      expect(tracker.cursor, equals(0));
      expect(tracker.update('ईश्वर पिता को जो सदय'), isTrue);
      expect(tracker.cursor, equals(1));
      // Noise / cough should NOT advance cursor
      expect(tracker.update('हम्म अमीन'), isFalse);
      expect(tracker.cursor, equals(1));
      expect(tracker.update('राज सर्वथा से करता'), isTrue);
      expect(tracker.cursor, equals(2));
    });
  });

  group('ReadAlongAligner', () {
    test('tracks English words fuzzily including minor spelling/ASR slip', () {
      final ReadAlongAligner aligner =
          ReadAlongAligner('The Lord is my shepherd I shall not want');
      expect(aligner.ingest('The Lord'), equals(2));
      expect(aligner.activeIndex, equals(2));
      expect(aligner.ingest('is my sheperd'), equals(3));
      expect(aligner.remainingCount, equals(4));
      expect(aligner.ingest('I shall not want'), equals(4));
      expect(aligner.isComplete, isTrue);
    });

    test('supports manual stepNext fallback for non-ARM64 devices', () {
      final ReadAlongAligner aligner = ReadAlongAligner('धन स्तुति जय');
      aligner.stepNext();
      expect(aligner.matchedCount, equals(1));
      expect(aligner.remainingCount, equals(2));
      aligner.reset();
      expect(aligner.matchedCount, equals(0));
    });
  });
}
