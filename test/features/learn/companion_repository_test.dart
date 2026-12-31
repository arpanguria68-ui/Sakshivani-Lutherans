import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakshi_vani/features/learn/data/companion_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CompanionController & CompanionState', () {
    test('stage thresholds and non-empty goal-gradient floor', () {
      const CompanionState s0 = CompanionState(sparks: 0);
      expect(s0.stage, 1);
      expect(s0.stageProgress, greaterThanOrEqualTo(0.12));

      const CompanionState s2 = CompanionState(sparks: 100);
      expect(s2.stage, 2);
      expect(s2.stageProgress, greaterThanOrEqualTo(0.12));

      const CompanionState s3 = CompanionState(sparks: 350);
      expect(s3.stage, 3);
      expect(s3.stageProgress, greaterThanOrEqualTo(0.12));

      const CompanionState s4 = CompanionState(sparks: 750);
      expect(s4.stage, 4);
      expect(s4.stageProgress, 1.0);
      expect(s4.sparksToNextStage, 0);
    });

    test('weekly Sunday Church check-in awards +50 once per week', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      DateTime now = DateTime(2026, 12, 27, 10, 0); // Sunday
      final CompanionController ctrl = CompanionController(
        prefs: prefs,
        clock: () => now,
      );

      final int first = await ctrl.checkInSundayChurch();
      expect(first, 50);
      expect(ctrl.state.sparks, 50);
      expect(ctrl.state.isSundayCheckedIn(now), isTrue);

      final int secondSameWeek = await ctrl.checkInSundayChurch();
      expect(secondSameWeek, 0);
      expect(ctrl.state.sparks, 50);

      // Next Sunday opens a new check-in window
      now = DateTime(2027, 1, 3, 10, 0);
      final int nextWeek = await ctrl.checkInSundayChurch();
      expect(nextWeek, greaterThanOrEqualTo(50));
      expect(ctrl.state.sparks, greaterThanOrEqualTo(100));
      expect(ctrl.state.stage, 2);
    });

    test('Ethical Butler Gift momentum bonus and Grace Shield 1-day gap protection', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      DateTime now = DateTime(2026, 12, 1, 9, 0);
      final CompanionController ctrl = CompanionController(
        prefs: prefs,
        clock: () => now,
      );

      // Day 1: no prior momentum bonus
      final int d1 = await ctrl.recordPrayerLogged();
      expect(d1, 10);
      expect(ctrl.state.consecutiveActiveDays, 1);
      expect(ctrl.state.momentumTier, 1);

      // Day 2: +2 bonus from Day 1 momentum
      now = now.add(const Duration(days: 1));
      final int d2 = await ctrl.recordPrayerLogged();
      expect(d2, 12);
      expect(ctrl.state.consecutiveActiveDays, 2);
      expect(ctrl.state.momentumTier, 2);

      // Day 3: +3 bonus from Day 2 momentum
      now = now.add(const Duration(days: 1));
      final int d3 = await ctrl.recordPrayerLogged();
      expect(d3, 13);
      expect(ctrl.state.consecutiveActiveDays, 3);
      expect(ctrl.state.momentumTier, 3);

      // Skip Day 4 (gap = 2 days): starter Grace Shield protects streak!
      expect(ctrl.state.graceShields, 1);
      now = now.add(const Duration(days: 2));
      final int d5 = await ctrl.recordPrayerLogged();
      expect(d5, 15); // 10 base + 5 momentum bonus
      expect(ctrl.state.consecutiveActiveDays, 4);
      expect(ctrl.state.graceShields, 0);
    });

    test('Rolling 30-day effort window expires older efforts naturally', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final DateTime oldDate = DateTime(2026, 11, 1);
      final DateTime today = DateTime(2026, 12, 15);
      final CompanionState seed = CompanionState(
        dailyEffortCounts: <String, int>{
          dateIsoFor(oldDate): 12, // 44 days ago -> expired
          dateIsoFor(today.subtract(const Duration(days: 10))): 5,
          dateIsoFor(today): 7,
        },
      );
      expect(seed.rolling30DayEfforts(today), 12);
      expect(seed.rollingEffortTier(today), RollingEffortTier.silver);

      // Ensure controller initializes cleanly too
      final CompanionController ctrl = CompanionController(
        prefs: prefs,
        clock: () => today,
      );
      expect(ctrl.state.rolling30DayEfforts(today), 0);
      expect(ctrl.state.rollingEffortTier(today), RollingEffortTier.none);
    });

    test('Non-punitive nourishment floor never drops below 0.15 after 30 idle days', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'companion.last_active_iso': '2026-10-01',
        'companion.meter.word': 0.22,
        'companion.meter.song': 0.20,
        'companion.meter.prayer': 0.18,
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final CompanionController ctrl = CompanionController(
        prefs: prefs,
        clock: () => DateTime(2026, 11, 15),
      );
      await ctrl.init();

      expect(ctrl.state.wordMeter, greaterThanOrEqualTo(0.15));
      expect(ctrl.state.songMeter, greaterThanOrEqualTo(0.15));
      expect(ctrl.state.prayerMeter, greaterThanOrEqualTo(0.15));
    });

    test('Learning path unlock chain and 0% Goodbye Trap rest closure', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final DateTime now = DateTime(2026, 12, 26, 19, 0);
      final CompanionController ctrl = CompanionController(
        prefs: prefs,
        clock: () => now,
      );

      final String n0 = kLearningPathNodes[0].id;
      final String n1 = kLearningPathNodes[1].id;
      expect(ctrl.state.isNodeUnlocked(n0), isTrue);
      expect(ctrl.state.isNodeUnlocked(n1), isFalse);

      final int reward = await ctrl.completePathNode(n0);
      expect(reward, 30);
      expect(ctrl.state.completedNodeIds.contains(n0), isTrue);
      expect(ctrl.state.isNodeUnlocked(n1), isTrue);
      expect(ctrl.state.activeNodeId, n1);

      // 0% Goodbye Trap finite closure
      await ctrl.restForToday();
      expect(ctrl.state.isRestingToday(now), isTrue);
      await ctrl.wakeUp();
      expect(ctrl.state.isRestingToday(now), isFalse);
    });

    test('Study plan selection and lesson completion award +25 once', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final CompanionController ctrl = CompanionController(
        prefs: prefs,
        clock: () => DateTime(2026, 12, 26, 10, 0),
      );

      await ctrl.selectStudyPlan('kids_faith_5d');
      expect(ctrl.state.activeStudyPlanId, 'kids_faith_5d');

      final int first = await ctrl.completeStudyLesson('kids_faith_5d', 'k1', category: 'word');
      expect(first, 25);
      expect(ctrl.state.completedLessonIds.contains('kids_faith_5d:k1'), isTrue);

      final int dup = await ctrl.completeStudyLesson('kids_faith_5d', 'k1', category: 'word');
      expect(dup, 0);
    });

    test('Tamagotchi care actions nourish rings and cap feed sparks at 2x/day', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final CompanionController ctrl = CompanionController(
        prefs: prefs,
        clock: () => DateTime(2026, 12, 26, 11, 0),
      );

      final int f1 = await ctrl.feedSheep();
      final int f2 = await ctrl.feedSheep();
      final int f3 = await ctrl.feedSheep();
      expect(f1, 5);
      expect(f2, 5);
      expect(f3, 0);
      expect(ctrl.state.lastCareMessage, 'fed');

      await ctrl.petSheep();
      expect(ctrl.state.lastCareMessage, 'loved');
      expect(ctrl.state.sparks, 10); // pet awards 0 farmable sparks

      final int s1 = await ctrl.singWithSheep();
      final int p1 = await ctrl.prayWithSheep();
      expect(s1, 5);
      expect(p1, 5);
      expect(ctrl.state.lastCareMessage, 'praying');
    });

    test('Mid-unit 3D Blessing Chest unlocks after 2 unit stones and awards +35 once', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final CompanionController ctrl = CompanionController(
        prefs: prefs,
        clock: () => DateTime(2026, 12, 27, 10, 0),
      );

      expect(ctrl.state.isUnitChestReady(1), isFalse);
      expect(await ctrl.claimUnitChest(1), 0);

      await ctrl.completePathNode(kLearningPathNodes[0].id);
      expect(ctrl.state.isUnitChestReady(1), isFalse);

      await ctrl.completePathNode(kLearningPathNodes[1].id);
      expect(ctrl.state.isUnitChestReady(1), isTrue);

      final int chestSparks = await ctrl.claimUnitChest(1);
      expect(chestSparks, 35);
      expect(ctrl.state.isUnitChestClaimed(1), isTrue);
      expect(await ctrl.claimUnitChest(1), 0);
    });
  });
}
