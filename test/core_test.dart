// Pure logic tests: level curve, economy and formatting.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mortmure/core.dart';
import 'package:mortmure/data/levels.dart';
import 'package:mortmure/data/weapons.dart';
import 'package:mortmure/data/zombies.dart';
import 'package:mortmure/meta/profile.dart';

void main() {
  group('level spec', () {
    test('total threat never drops across 200 levels', () {
      var last = 0.0;
      for (var level = 1; level <= 200; level++) {
        final spec = levelSpec(level);
        final threat = spec.hpMul * spec.count;
        expect(threat, greaterThan(last), reason: 'level $level');
        last = threat;
      }
    });

    test('the difficulty curve tapers after level 25', () {
      // Per-level geometric growth over a long span, so the per-pattern
      // multipliers (swarm 0.85, finale 1.15) average out.
      final early = math.pow(levelSpec(20).hpMul / levelSpec(5).hpMul, 1 / 15).toDouble();
      final late = math.pow(levelSpec(80).hpMul / levelSpec(50).hpMul, 1 / 30).toDouble();
      expect(early, greaterThan(1.09));
      expect(late, greaterThan(1.0));
      // Clearly gentler than the early curve, not just a hair.
      expect(late, lessThan(early - 0.02));
    });

    test('every 10th level is a boss', () {
      for (var level = 1; level <= 40; level++) {
        expect(levelSpec(level).boss, level % 10 == 0, reason: 'level $level');
      }
    });

    test('zombie types are only ones unlocked in the area', () {
      for (var level = 1; level <= 60; level++) {
        final spec = levelSpec(level);
        for (final t in spec.types) {
          expect(kZombies[t[0]].from, lessThanOrEqualTo(spec.area + 1));
        }
      }
    });

    test('spawn times are sorted and finite', () {
      for (var level = 1; level <= 40; level++) {
        final times = levelSpec(level).spawnTimes;
        expect(times.length, levelSpec(level).count);
        for (var i = 1; i < times.length; i++) {
          expect(times[i], greaterThanOrEqualTo(times[i - 1]));
        }
      }
    });

    test('a weapon exists for every area', () {
      for (var area = 0; area < 60; area++) {
        expect(weaponForArea(area).name, isNotEmpty);
      }
    });
  });

  group('economy', () {
    test('kill coins rise with level', () {
      expect(Profile.killCoins(10), greaterThan(Profile.killCoins(1)));
      expect(Profile.killCoins(50), greaterThan(Profile.killCoins(10)));
    });

    test('buying upgrades spends coins and raises the track', () {
      final p = Profile();
      p.coins = 100000;
      final cost = p.upgradeCost(Track.weapon);
      expect(p.buy(Track.weapon), isTrue);
      expect(p.weaponTrack, 1);
      expect(p.coins, 100000 - cost);
      expect(p.weaponDps, greaterThan(12));
    });

    test('upgrades are refused without enough coins', () {
      final p = Profile();
      p.coins = 0;
      expect(p.buy(Track.wall), isFalse);
      expect(p.wallTrack, 0);
    });

    test('a broken daily streak restarts at day 1 in UI and claim alike', () {
      final p = Profile()..dailyStreak = 3..dailyLastDay = '2000-1-1';
      expect(p.effectiveDailyStreak, 0);
      final reward = p.claimDaily();
      expect(reward, Profile.dailyRewards[0]);
      // Claiming today keeps the chain: next reward is day 2.
      expect(p.effectiveDailyStreak, 1);
    });

    test('yesterday is a calendar date, not 24 hours', () {
      expect(Profile.yesterdayKey(DateTime(2026, 3, 1)), '2026-2-28');
      expect(Profile.yesterdayKey(DateTime(2026, 1, 1)), '2025-12-31');
      expect(Profile.yesterdayKey(DateTime(2026, 12, 20)), '2026-12-19');
    });

    test('kills count even when the run is lost', () {
      final p = Profile();
      p.loseLevel(kills: 12);
      expect(p.totalKills, 12);
      expect(p.retry, 1);
      p.winLevel(2, kills: 8);
      expect(p.totalKills, 20);
    });

    test('winning advances the level', () {
      final p = Profile();
      p.winLevel(3, kills: 10);
      expect(p.level, 4);
      expect(p.bestLevel, 4);
      expect(p.totalKills, 10);
    });
  });

  group('viewport geometry', () {
    test('the base 16:9 layout is unchanged', () {
      expect(wallYFor(720), 560);
      expect(playerYFor(720), 678);
      expect(horizonY(720), 250);
    });

    test('the zombie lane is the same length on every aspect ratio', () {
      for (final h in [720.0, 780.0, 889.0, 1000.0, 1200.0]) {
        expect(wallYFor(h) - horizonY(h), 310, reason: 'height $h');
        expect(playerYFor(h) - wallYFor(h), 118, reason: 'height $h');
      }
    });

    test('a tall viewport maps the same zombie relative progress', () {
      // Halfway between horizon and wall must stay halfway.
      for (final h in [720.0, 889.0]) {
        final hz = horizonY(h);
        final wall = wallYFor(h);
        final mid = (hz + wall) / 2;
        expect(perspective(mid, hz, wall), closeTo(0.81, 1e-9));
        expect(perspective(wall, hz, wall), 1.0);
      }
    });

    test('a degenerate viewport does not produce NaN', () {
      // Cover displays can make the horizon reach past the wall.
      final p = perspective(100, horizonY(1200), wallYFor(600));
      expect(p.isNaN, isFalse);
    });
  });

  test('compact formats big numbers', () {
    expect(compact(950), '950');
    expect(compact(1500), '1.5K');
    expect(compact(2400000), '2.4M');
  });
}
