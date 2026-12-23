// Level specifications: one pure function from level number to a battle plan.
import 'dart:math' as math;

import '../core.dart';
import 'weapons.dart';
import 'world.dart';
import 'zombies.dart';

class LevelSpec {
  LevelSpec({
    required this.level,
    required this.area,
    required this.inArea,
    required this.count,
    required this.hpMul,
    required this.dpsMul,
    required this.coinMul,
    required this.boss,
    required this.duration,
    required this.types,
    required this.spawnTimes,
    required this.pattern,
  });
  final int level;
  final int area;
  final int inArea;
  final int count;
  final double hpMul;
  final double dpsMul;
  final double coinMul;
  final bool boss;
  final double duration;
  final List<List<int>> types; // [zombieIndex, weight]
  final List<double> spawnTimes;
  final String pattern;

  AreaTheme get theme => themeForArea(area);
  Weapon get weapon => weaponForArea(area);
  BossDesign get bossDesign => bossForArea(area);

  /// Zombie types this area introduces (for the "new zombie" card).
  List<int> get typesForCard {
    final out = <int>[];
    for (var i = 0; i < kZombies.length; i++) {
      if (kZombies[i].from == area + 1) out.add(i);
    }
    return out;
  }
}

const List<String> kPatterns = ['steady', 'waves', 'rush', 'flank', 'swarm', 'finale'];

String patternFor(int level) {
  if (level <= 9) return kPatterns[[0, 1, 2, 3, 4, 5, 1, 3, 2][level - 1]];
  final block = level ~/ 6;
  final slot = Hash.mix(block + 101) % 6;
  return kPatterns[(slot + level) % 6];
}

// Specs are pure and immutable, and the map screen asks for the same level
// many times per build: memoize a bounded window of them.
final Map<int, LevelSpec> _specCache = {};

LevelSpec levelSpec(int level) {
  final cached = _specCache[level];
  if (cached != null) return cached;
  if (_specCache.length > 256) _specCache.clear();
  return _specCache[level] = _computeLevelSpec(level);
}

LevelSpec _computeLevelSpec(int level) {
  final n = level - 1;
  final area = n ~/ 10;
  final inArea = n % 10;
  final boss = inArea == 9;
  final pattern = patternFor(level);

  final ease = 1 - 0.55 * math.exp(-n / 6);
  // Early growth stays steep, but after the 48 zombie cap the economy is
  // linear, so the curve tapers instead of outrunning every upgrade:
  // 1.107 until level 25, then 1.075 per level.
  const taperFrom = 24;
  final hpN = math.min(n, taperFrom);
  final overN = math.max(0, n - taperFrom);
  var hpMul = math.pow(1.107, hpN).toDouble() * math.pow(1.075, overN).toDouble() * ease;
  var dpsMul = math.pow(1.09, hpN).toDouble() * math.pow(1.07, overN).toDouble() * ease;
  var coinMul = 1 + n * 0.16;
  var count = math.min(48, (6 + 1.15 * n).round());
  var duration = math.min(170.0, 22 + math.min(n, 14) + 0.45 * math.max(0, n - 14));

  switch (pattern) {
    case 'swarm':
      count = (count * 1.2).round();
      hpMul *= 0.85;
      break;
    case 'rush':
      duration *= 0.85;
      break;
    case 'finale':
      count = (count * 0.92).round();
      hpMul *= 1.15;
      break;
    case 'waves':
      count = (count * 1.05).round();
      break;
  }

  // Zombie mix: everything unlocked in the area, recent types weighted more.
  final types = <List<int>>[];
  for (var i = 0; i < kZombies.length; i++) {
    final z = kZombies[i];
    if (z.from > area + 1) continue;
    var w = 2 + math.min(6, area + 1 - z.from);
    if (z.from == area + 1) w += 5;
    if (pattern == 'rush' && z.speed >= 34) w += 3;
    if (pattern == 'finale' && z.hp >= 30) w += 3;
    types.add([i, w.toInt()]);
  }
  if (types.isEmpty) types.add([0, 1]);

  // Spawn schedule with packs, stable per level.
  final times = <double>[];
  final r = math.Random(level * 7919 + 13);
  var t = 1.2;
  var i = 0;
  while (i < count) {
    final pack = math.min(count - i, 1 + r.nextInt(3));
    for (var k = 0; k < pack; k++) {
      times.add(t + k * 0.18);
      i++;
    }
    var gap = 1.4 + r.nextDouble() * 1.6;
    if (pattern == 'waves') gap = (i % 8 == 0) ? 4.5 : 0.9 + r.nextDouble();
    if (pattern == 'rush') gap *= 0.6;
    if (pattern == 'finale' && i > count * 0.6) gap *= 0.55;
    t += gap;
  }
  final span = math.max(times.last, duration);
  duration = span;

  return LevelSpec(
    level: level,
    area: area,
    inArea: inArea,
    count: count,
    hpMul: hpMul,
    dpsMul: dpsMul,
    coinMul: coinMul,
    boss: boss,
    duration: duration,
    types: types,
    spawnTimes: times,
    pattern: pattern,
  );
}

/// Coins a zombie of [typeIndex] drops at a level.
double zombieCoin(int level, int typeIndex) {
  final spec = levelSpec(level);
  return kZombies[typeIndex].coin * spec.coinMul;
}
