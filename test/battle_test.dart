// Headless battle simulation tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:mortmure/core.dart';
import 'package:mortmure/data/levels.dart';
import 'package:mortmure/game/battle.dart';
import 'package:mortmure/meta/profile.dart';

void main() {
  // Battles use the shared RNG: seed it so every test is reproducible.
  setUp(() => seedRandom(1234));

  Battle makeBattle(int level, {int weaponTrack = 200, int wallTrack = 200, int turretTrack = 200}) {
    final p = Profile()
      ..weaponTrack = weaponTrack
      ..wallTrack = wallTrack
      ..turretTrack = turretTrack;
    return Battle(spec: levelSpec(level), profile: p, height: 720);
  }

  test('a battle spawns zombies and fires shots', () {
    final b = makeBattle(1);
    for (var i = 0; i < 60 * 10; i++) {
      b.update(1 / 60);
    }
    expect(b.nextSpawn, greaterThan(0));
    expect(b.kills, greaterThan(0));
  });

  test('an overpowered player clears level 1', () {
    final b = makeBattle(1, weaponTrack: 400);
    var steps = 0;
    while (b.state == 'play' && steps < 60 * 120) {
      b.update(1 / 60);
      steps++;
    }
    expect(b.state, isNot('lost'));
    expect(b.kills, greaterThan(0));
  });

  test('a bare player eventually loses on a high level', () {
    final b = makeBattle(60, weaponTrack: 0, wallTrack: 0, turretTrack: 0);
    var steps = 0;
    while (b.state == 'play' && steps < 60 * 200) {
      b.update(1 / 60);
      steps++;
    }
    expect(b.state, 'lost');
  });

  test('a boss level is not done before the boss spawns', () {
    final b = makeBattle(10);
    // Simulate every normal zombie spawned and cleared.
    b.nextSpawn = b.plan.length;
    b.zombies.clear();
    expect(b.done, isFalse); // the boss is still pending
    b.bossSpawned = true;
    expect(b.done, isTrue);
  });

  test('critical hits double the damage and armor caps at 80%', () {
    expect(Battle.effectiveDamage(10, 0, crit: false), 10);
    expect(Battle.effectiveDamage(10, 0, crit: true), 20);
    expect(Battle.effectiveDamage(10, 0.5, crit: false), 5);
    // Armor above the cap cannot make zombies invulnerable.
    expect(Battle.effectiveDamage(10, 5, crit: false), closeTo(2, 1e-9));
    expect(Battle.kCritChance, closeTo(1 / 8, 1e-12));
  });

  test('a long frame is split into sub-steps with the same total time', () {
    final b = makeBattle(1);
    b.update(0.05); // one 20 fps frame
    expect(b.t, closeTo(0.05, 1e-9));
    for (var i = 0; i < 60 * 3; i++) {
      b.update(1 / 60);
    }
    expect(b.t, closeTo(0.05 + 3, 1e-6));
  });

  test('turrets aim at their target instead of firing straight up', () {
    final b = makeBattle(1);
    b.zombies.add(Zombie(
      typeIndex: 0,
      x: 200,
      y: b.hz + 120,
      hp: 1000,
      maxHp: 1000,
      speed: 0,
      dps: 0,
      coin: 0,
      r: 12,
    ));
    b.update(0.01);
    final turretShots = b.shots.where((s) => s.kind == 'turret').toList();
    expect(turretShots, isNotEmpty);
    // Target is at the center, turrets sit at the sides: a straight-up shot
    // would have vx == 0.
    expect(turretShots.any((s) => s.vx.abs() > 1), isTrue);
  });

  test('revive brings a lost battle back', () {
    final b = makeBattle(60, weaponTrack: 0, wallTrack: 0, turretTrack: 0);
    var steps = 0;
    while (b.state == 'play' && steps < 60 * 200) {
      b.update(1 / 60);
      steps++;
    }
    expect(b.state, 'lost');
    b.revive();
    expect(b.state, 'play');
    expect(b.wallHp, greaterThan(0));
  });
}
