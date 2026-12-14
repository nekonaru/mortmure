// Headless battle simulation tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:mortmure/data/levels.dart';
import 'package:mortmure/game/battle.dart';
import 'package:mortmure/meta/profile.dart';

void main() {
  Battle makeBattle(int level, {int weaponTrack = 200, int wallTrack = 200}) {
    final p = Profile()
      ..weaponTrack = weaponTrack
      ..wallTrack = wallTrack
      ..turretTrack = 200;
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
    final b = makeBattle(60, weaponTrack: 0, wallTrack: 0);
    var steps = 0;
    while (b.state == 'play' && steps < 60 * 200) {
      b.update(1 / 60);
      steps++;
    }
    expect(b.state, 'lost');
  });

  test('revive brings a lost battle back', () {
    final b = makeBattle(60, weaponTrack: 0, wallTrack: 0);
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
