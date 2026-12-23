// Feature tests: boss collection state, reminder planning, frame budget.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mortmure/audio/sound.dart';
import 'package:mortmure/data/achievements.dart';
import 'package:mortmure/data/weapons.dart';
import 'package:mortmure/data/zombies.dart';
import 'package:mortmure/game/battle_view.dart';
import 'package:mortmure/game/fx.dart';
import 'package:mortmure/main.dart';
import 'package:mortmure/meta/profile.dart';
import 'package:mortmure/meta/reminders.dart';
import 'package:mortmure/ui/sheets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every boss move id has a name and a tip', () {
    for (final boss in kBosses) {
      for (final id in boss.moves) {
        expect(kBossMoves.containsKey(id), isTrue, reason: '${boss.name} move $id is not registered');
        final move = bossMoveById(id);
        expect(move.name, isNotEmpty);
        expect(move.tip, isNotEmpty);
      }
    }
    expect(bossMoveById('strafe').name, 'STRAFE');
  });

  test('boss discovery follows best level', () {
    final p = Profile()..bestLevel = 15;
    expect(p.bossDiscovered(0), isTrue); // finale LV 10 reached
    expect(p.bossDefeated(0), isTrue); // and cleared
    expect(p.bossDiscovered(1), isFalse); // finale LV 20 not reached
    expect(p.bossesDiscovered, 1);
    expect(p.bossesDefeated, 1);

    final atFinale = Profile()..bestLevel = 10;
    expect(atFinale.bossDiscovered(0), isTrue);
    expect(atFinale.bossDefeated(0), isFalse);
  });

  test('particle drag is frame-rate independent', () {
    Particle make() => Particle(x: 0, y: 0, vx: 100, vy: 0, life: 5, color: const Color(0xFFFFFFFF));
    final at60 = make()..update(1 / 60);
    final at120 = make()
      ..update(1 / 120)
      ..update(1 / 120);
    expect(at120.vx, closeTo(at60.vx, 0.5));
  });

  test('one doubler charge is used per attempt, not per win', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    p.doubler = 2;
    p.consumeDoubler();
    expect(p.doubler, 1);
    p.consumeDoubler();
    expect(p.doubler, 0);
    p.consumeDoubler(); // never below zero
    expect(p.doubler, 0);
  });

  test('a corrupt save is kept for recovery', () async {
    const raw = '{"coins": "oops"}';
    SharedPreferences.setMockInitialValues({'mortmure_save_v1': raw});
    final p = Profile();
    await p.load();
    expect(p.coins, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('mortmure_save_v1_corrupt'), raw);
  });

  test('a good save is backed up', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    p.coins = 77;
    p.save();
    final again = Profile();
    await again.load();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('mortmure_save_v1_bak'), isNotNull);
    expect(again.coins, 77);
  });

  test('future timestamps from a clock jump are clamped on load', () async {
    final future = DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'mortmure_save_v1': '{"schema":1,"wheelFreeAt":$future,"lastSeen":$future}',
    });
    final p = Profile();
    await p.load();
    final now = DateTime.now().millisecondsSinceEpoch;
    expect(p.wheelFreeAt, lessThanOrEqualTo(now));
    expect(p.lastSeen, lessThanOrEqualTo(now));
  });

  test('the daily reward cannot be re-claimed by moving the clock back', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    p.maxSeenDay = Profile.daySerial(DateTime.now().add(const Duration(days: 2)));
    expect(p.dailyAvailable, isFalse);
    expect(p.claimDaily(), isNull);
  });

  test('kind damage scales are tuned and neutral by default', () {
    expect(kindDamageScale('rock'), 1.0);
    expect(kindDamageScale('flame'), 1.35);
    expect(kindDamageScale('boomerang'), 1.15);
  });

  test('unknown achievement indexes are dropped, not clamped', () async {
    SharedPreferences.setMockInitialValues({
      // 999 does not exist: clamping would mark the last achievement claimed.
      'mortmure_save_v1': '{"schema":1,"achievementsClaimed":[0,999]}',
    });
    final p = Profile();
    await p.load();
    expect(p.achievementsClaimed, [0]);
    expect(p.achievementClaimed(kAchievements.length - 1), isFalse);
  });

  test('reset clears progress hints', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    p.tutorialDone = true;
    p.lastSeen = 123;
    await p.reset();
    expect(p.tutorialDone, isFalse);
    expect(p.lastSeen, 0);
  });

  test('reminders flag survives a save round trip', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    p.reminders = true;
    p.save();
    final again = Profile();
    await again.load();
    expect(again.reminders, isTrue);
  });

  test('reminder plan is empty when disabled', () {
    final now = DateTime(2026, 12, 15, 10);
    expect(
      planReminders(enabled: false, dailyAvailable: true, wheelFreeAtMs: 0, lastSeenMs: 0, now: now),
      isEmpty,
    );
  });

  test('reminder plan covers daily, wheel and comeback in the future', () {
    final now = DateTime(2026, 12, 15, 10);
    final plans = planReminders(
      enabled: true,
      dailyAvailable: true,
      wheelFreeAtMs: 0,
      lastSeenMs: now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
      now: now,
      level: 12,
    );
    expect(plans.map((p) => p.id), containsAll([kReminderDailyId, kReminderWheelId, kReminderComebackId]));
    for (final plan in plans) {
      expect(plan.when.isAfter(now), isTrue, reason: '${plan.title} must be in the future');
    }
    final daily = plans.firstWhere((p) => p.id == kReminderDailyId);
    expect(daily.when, now.add(const Duration(minutes: 30)));
    // Each reminder carries a deep link and tapping it maps to a screen.
    expect(daily.payload, 'daily');
    expect(reminderRouteForPayload(plans.firstWhere((p) => p.id == kReminderWheelId).payload), 'wheel');
    expect(reminderRouteForPayload(plans.firstWhere((p) => p.id == kReminderComebackId).payload), 'open');
    expect(reminderRouteForPayload(null), 'open');
  });

  test('claimed daily moves to tomorrow 09:00', () {
    final now = DateTime(2026, 12, 15, 10);
    final plans = planReminders(
      enabled: true,
      dailyAvailable: false,
      wheelFreeAtMs: now.millisecondsSinceEpoch,
      lastSeenMs: now.millisecondsSinceEpoch,
      now: now,
    );
    final daily = plans.firstWhere((p) => p.id == kReminderDailyId);
    expect(daily.when, DateTime(2026, 12, 16, 9));
    // Wheel cooldown ends 4 hours after the last free spin.
    final wheel = plans.firstWhere((p) => p.id == kReminderWheelId);
    expect(wheel.when, now.add(const Duration(hours: 4)));
  });

  test('frame budget tracker demotes slow devices and recovers', () {
    final tracker = FrameBudgetTracker();
    for (var i = 0; i < 160; i++) {
      tracker.add(0.030);
    }
    expect(tracker.level, FrameBudgetTracker.kMinimum);
    expect(FrameBudgetTracker.particleScaleForLevel(tracker.level), 0.35);
    expect(FrameBudgetTracker.trailCountForLevel(tracker.level), 0);
    expect(FrameBudgetTracker.weatherCountForLevel(FrameBudgetTracker.kFull), 46);
    expect(FrameBudgetTracker.weatherCountForLevel(FrameBudgetTracker.kReduced), 30);
    expect(FrameBudgetTracker.weatherCountForLevel(FrameBudgetTracker.kMinimum), 16);

    for (var i = 0; i < 240; i++) {
      tracker.add(0.008);
    }
    expect(tracker.level, FrameBudgetTracker.kFull);
  });

  test('quality recovers on a normal 60 Hz device', () {
    // Before the vsync-relative thresholds, a demoted tracker could never
    // promote on a 60 Hz panel (16.7 ms frames vs a 12.5 ms threshold).
    final tracker = FrameBudgetTracker();
    for (var i = 0; i < 160; i++) {
      tracker.add(0.030);
    }
    expect(tracker.level, FrameBudgetTracker.kMinimum);
    for (var i = 0; i < 600; i++) {
      tracker.add(1 / 60);
    }
    expect(tracker.level, FrameBudgetTracker.kFull);
  });

  test('particle bursts respect quality scale and the hard cap', () {
    final fx = FxSystem()..quality = 0.35;
    fx.burst(0, 0, const Color(0xFFFF0000), n: 100);
    expect(fx.parts.length, lessThanOrEqualTo(36));

    final capped = FxSystem();
    capped.burst(0, 0, const Color(0xFFFF0000), n: 1000);
    expect(capped.parts.length, FxSystem.kMaxParticles);
  });

  testWidgets('boss collection shows discovered and locked bosses', (tester) async {
    final p = Profile()
      ..introSeen = true
      ..bestLevel = 25
      ..level = 26;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('BOSSES'), findsOneWidget);
    await tester.tap(find.text('BOSSES'));
    await tester.pumpAndSettle();
    expect(find.text('BOSS COLLECTION'), findsOneWidget);
    expect(find.text('THE WARDEN'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains('STRAFE')),
      findsWidgets,
    );
    expect(find.textContaining('LOCKED - LV 400'), findsOneWidget);
    expect(find.text('THE FEAST'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('settings exposes the reminders switch', (tester) async {
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(find.text('REMINDERS'), findsOneWidget);
    expect(find.textContaining('Daily reward, free wheel spin'), findsOneWidget);
    // Lifetime stats mirror the achievements' counters.
    await tester.drag(find.text('REMINDERS'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('LIFETIME STATS'), findsOneWidget);
    expect(find.textContaining('KILLS '), findsOneWidget);
    expect(find.textContaining('WINS '), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('achievements track stats and pay out once', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    expect(p.achievementClaimable(0), isFalse); // no win yet
    p.wins = 1;
    expect(p.achievementClaimable(0), isTrue);
    expect(p.claimAchievement(0), isTrue);
    expect(p.coins, 50);
    expect(p.claimAchievement(0), isFalse); // only once
    expect(p.coins, 50);
    final again = Profile();
    await again.load();
    expect(again.achievementClaimed(0), isTrue);
  });

  test('achievement stats map to the right counters', () {
    final p = Profile()
      ..totalKills = 120
      ..wins = 3
      ..bestLevel = 30;
    expect(p.statValue('kills'), 120);
    expect(p.statValue('wins'), 3);
    expect(p.statValue('level'), 30);
    expect(p.statValue('unknown'), 0);
    // 30 best level means bosses 1 and 2 are defeated (finales 10 and 20).
    expect(p.statValue('bosses'), 2);
  });

  test('wall health maps to one, two and three stars', () {
    expect(starsForWall(0), 1);
    expect(starsForWall(0.39), 1);
    expect(starsForWall(0.4), 2);
    expect(starsForWall(0.74), 2);
    expect(starsForWall(0.75), 3);
    expect(starsForWall(double.nan), 1);
  });

  testWidgets('the PLAY button never overlaps the current level node', (tester) async {
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final play = tester.getRect(find.text('PLAY'));
    final node = tester.getRect(find.text('1').first);
    expect(play.overlaps(node), isFalse, reason: 'PLAY $play overlaps node $node');
    expect(node.right, lessThanOrEqualTo(play.left));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a cleared level can be replayed from the map', (tester) async {
    final p = Profile()
      ..introSeen = true
      ..level = 3
      ..bestLevel = 3
      ..recordStars(2, 2);
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('2 stars'), findsOneWidget);

    // The LV 2 node shows its stars instead of the level number. Tap one of
    // its star icons: it sits inside the node's replay GestureDetector.
    await tester.tap(find.byIcon(Icons.star_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CustomPaint), findsWidgets);

    // Dispose the battle screen (its ticker would otherwise keep running).
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('lore reveals zombies by their own unlock area', (tester) async {
    // Area 11: GHAST (from 11) is met, TOXIC (from 13) is not, even though
    // TOXIC sits earlier in the list.
    final p = Profile()
      ..introSeen = true
      ..level = 111
      ..bestLevel = 111;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LORE'));
    await tester.pumpAndSettle();
    expect(find.text('GHAST'), findsOneWidget);
    expect(find.text('TOXIC'), findsNothing);
    expect(find.text('???'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the trophy shows a badge only when something is claimable', (tester) async {
    const badge = ValueKey('achievementBadge');
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byKey(badge), findsNothing);
    // Winning a level makes FIRST BLOOD claimable.
    p.winLevel(1, kills: 3);
    await tester.pumpAndSettle();
    expect(find.byKey(badge), findsOneWidget);
    // Claiming it clears the badge.
    p.claimAchievement(0);
    await tester.pumpAndSettle();
    expect(find.byKey(badge), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('achievements sheet claims a reward', (tester) async {
    final p = Profile()
      ..introSeen = true
      ..wins = 1;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.emoji_events));
    await tester.pumpAndSettle();
    expect(find.text('ACHIEVEMENTS'), findsOneWidget);
    expect(find.text('FIRST BLOOD'), findsOneWidget);
    await tester.tap(find.text('CLAIM'));
    await tester.pumpAndSettle();
    expect(p.coins, 50);
    expect(find.text('DONE'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('coins are settled once even after a revive', () {
    final s = CoinSettlement();
    expect(s.due(120), 120); // defeat pays the run so far
    expect(s.due(120), 0); // same run, nothing new
    expect(s.due(250), 130); // victory after revive pays only the rest
    s.reset();
    expect(s.due(80), 80); // a retry starts a fresh run
  });

  test('paid spins do not push back the free wheel spin', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    p.wheelFreeAt = 1000;
    p.spinWheel(forcedIndex: 3);
    expect(p.wheelFreeAt, 1000); // paid spin keeps the cooldown
    p.spinWheel(free: true);
    expect(p.wheelFreeAt, greaterThan(1000)); // free spin restarts it
  });

  test('revive button only offers what the gems can pay for', () {
    expect(canRevive(0, 0), isTrue); // first revive is free
    expect(reviveLabel(0, 0), 'REVIVE FREE');
    expect(canRevive(1, 14), isFalse);
    expect(reviveLabel(1, 14), 'NEED 15 GEMS');
    expect(canRevive(1, 15), isTrue);
    expect(reviveLabel(1, 15), 'REVIVE - 15 GEMS');
    expect(canRevive(2, 999), isFalse); // no third revive
  });

  test('the wheel lands the won prize under the pointer', () {
    final n = Profile.wheelPrizes.length;
    for (var index = 0; index < n; index++) {
      final from = index * 0.7; // arbitrary starting rotations
      final to = wheelTargetAngle(from, index);
      final mid = (index + 0.5) / n * math.pi * 2;
      final pointer = (mid + to) % (math.pi * 2);
      expect(pointer, closeTo(-math.pi / 2 % (math.pi * 2), 1e-9), reason: 'prize $index under the pointer');
      expect(to - from, greaterThanOrEqualTo(math.pi * 6)); // at least three turns
    }
  });

  test('combo label only shows from a x2 combo up', () {
    expect(comboLabel(0), isNull);
    expect(comboLabel(1), isNull);
    expect(comboLabel(2), 'x2 COMBO');
    expect(comboLabel(37), 'x37 COMBO');
  });

  testWidgets('the pause button has a 48 dp tap target', (tester) async {
    final handle = tester.ensureSemantics();
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLAY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final size = tester.getSize(find.bySemanticsLabel('Pause'));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    handle.dispose();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('resuming after hours away still earns offline coins', (tester) async {
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    // Background the app, then pretend two hours passed before resuming.
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/lifecycle',
      const StringCodec().encodeMessage('AppLifecycleState.paused'),
      (_) {},
    );
    await tester.pump();
    p.lastSeen = DateTime.now().subtract(const Duration(hours: 2)).millisecondsSinceEpoch;
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/lifecycle',
      const StringCodec().encodeMessage('AppLifecycleState.resumed'),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('WELCOME BACK'), findsOneWidget);
    final before = p.coins;
    await tester.tap(find.textContaining('CLAIM'));
    await tester.pumpAndSettle();
    expect(p.coins, greaterThan(before));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('leaving the app pauses the battle', (tester) async {
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLAY'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('PAUSED'), findsNothing);
    // Real lifecycle message, like Android sending the app to background.
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/lifecycle',
      const StringCodec().encodeMessage('AppLifecycleState.paused'),
      (_) {},
    );
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    // Coming back resumes only after the player taps RESUME.
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/lifecycle',
      const StringCodec().encodeMessage('AppLifecycleState.resumed'),
      (_) {},
    );
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pausing a battle stops the frame loop', (tester) async {
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PLAY'));
    await tester.pump();
    // Let the route transition finish (pumpAndSettle would never settle
    // while the battle ticker keeps scheduling frames).
    await tester.pump(const Duration(milliseconds: 400));
    // While playing, the ticker keeps scheduling frames.
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.tap(find.text('II'));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    // The pause panel summarizes the run before the player decides.
    expect(find.textContaining('ZOMBIES DOWN'), findsOneWidget);
    expect(find.textContaining('COINS THIS RUN'), findsOneWidget);
    expect(find.textContaining('WALL'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    // Paused: the muted ticker schedules nothing, the screen is static.
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isTrue);
    // Dispose the battle screen (its ticker would otherwise keep running).
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('offline earnings cannot be dismissed unclaimed', (tester) async {
    final p = Profile()..introSeen = true;
    p.lastSeen = DateTime.now().subtract(const Duration(hours: 2)).millisecondsSinceEpoch;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('WELCOME BACK'), findsOneWidget);
    // Tapping the barrier must not throw the reward away.
    await tester.tapAt(const Offset(10, 300));
    await tester.pumpAndSettle();
    expect(find.text('WELCOME BACK'), findsOneWidget);
    final before = p.coins;
    await tester.tap(find.textContaining('CLAIM'));
    await tester.pumpAndSettle();
    expect(find.text('WELCOME BACK'), findsNothing);
    expect(p.coins, greaterThan(before));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('icon-only controls expose screen reader labels', (tester) async {
    final handle = tester.ensureSemantics();
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
    for (final label in ['Store', 'Lucky wheel', 'Daily reward', 'Skins', 'Boss collection', 'Lore']) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: '$label needs a semantic label');
    }
    handle.dispose();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an unaffordable upgrade explains why it did not buy', (tester) async {
    // Fresh profile: no coins, so the cheapest wall upgrade cannot be bought.
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WALL'));
    await tester.pump();
    expect(find.text('Not enough coins'), findsOneWidget);
    expect(p.wallTrack, 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an unaffordable coin pack explains why it did not buy', (tester) async {
    // Fresh profile: no gems, so the cheapest pack (2 gems) cannot be bought.
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('STORE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('POUCH'));
    await tester.pump();
    expect(find.text('Not enough gems'), findsOneWidget);
    expect(p.gems, 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an unaffordable skin explains why it did not buy', (tester) async {
    // Fresh profile: no coins or gems, so SCOUT (40 gems) cannot be bought.
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SKINS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SCOUT'));
    await tester.pump();
    expect(find.text('Not enough coins or gems'), findsOneWidget);
    expect(p.ownedSkins, isNot(contains(1)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a wheel spin lands and shows the prize', (tester) async {
    final p = Profile()..introSeen = true;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WHEEL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FREE SPIN'));
    // Drive the spin controller to the end (1.6 s) frame by frame.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('YOU WON'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('closing the wheel mid-spin does not throw', (tester) async {
    final p = Profile()
      ..introSeen = true
      ..gems = 100;
    await tester.pumpWidget(MortmureApp(profile: p));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WHEEL'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FREE SPIN'));
    await tester.pump(const Duration(milliseconds: 100));
    // Close the sheet while the spin animation is still running.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    // Let every pending animation step fire after dispose.
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('sound remembers the desired track and reacts to the MUSIC toggle', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Profile();
    await p.load();
    await Sound.i.init(p);
    await Sound.i.music('menu_3');
    expect(Sound.i.currentMusicTrack, 'menu_3');
    await Sound.i.music('battle_2');
    expect(Sound.i.currentMusicTrack, 'battle_2');
    // Toggling MUSIC off stops playback but keeps the desired track, and
    // turning it back on resumes that same track instead of silence.
    p.update(() => p.music = false);
    expect(Sound.i.currentMusicTrack, 'battle_2');
    p.update(() => p.music = true);
    expect(Sound.i.currentMusicTrack, 'battle_2');
    await Sound.i.music('menu_1');
    expect(Sound.i.currentMusicTrack, 'menu_1');
  });
}
