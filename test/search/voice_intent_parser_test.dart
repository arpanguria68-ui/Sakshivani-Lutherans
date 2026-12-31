import 'package:flutter_test/flutter_test.dart';
import 'package:sakshi_vani/data/search/voice_intent_parser.dart';

void main() {
  test('parses spoken English Bible reference with word numbers and homophone', () {
    final intent = VoiceIntentParser.parse('Open some twenty three in the Bible', preferredLanguage: 'en');
    expect(intent.route, '/bible/read/en/18/22');
    expect(intent.actionLabel, 'Open Psalms 23');
  });

  test('parses spoken Hindi Bible reference', () {
    final intent = VoiceIntentParser.parse('भजन संहिता तेईस खोलो', preferredLanguage: 'hi');
    expect(intent.route, '/bible/read/hi/18/22');
  });

  test('parses spoken song number', () {
    final intent = VoiceIntentParser.parse('Play geet 45 please');
    expect(intent.route, '/song/sakshivani/45');
    expect(intent.actionLabel, 'Open Geet 45');
  });

  test('parses direct destination commands', () {
    expect(VoiceIntentParser.parse('show my reading plan').route, '/planner');
    expect(VoiceIntentParser.parse('धर्मशिक्षा खोलो').route, '/catechism');
    expect(VoiceIntentParser.parse('morning prayer').route, '/tab/journey');
  });

  test('strips filler words for plain search queries', () {
    final intent = VoiceIntentParser.parse('search for songs about grace please');
    expect(intent.hasDirectRoute, isFalse);
    expect(intent.cleanQuery, 'songs grace');
  });
}
