// Pure logic tests: level curve, economy and formatting.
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

    test('winning advances the level', () {
      final p = Profile();
      p.winLevel(3, kills: 10);
      expect(p.level, 4);
      expect(p.bestLevel, 4);
      expect(p.totalKills, 10);
    });
  });

  test('compact formats big numbers', () {
    expect(compact(950), '950');
    expect(compact(1500), '1.5K');
    expect(compact(2400000), '2.4M');
  });
}
