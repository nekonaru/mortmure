// Battle simulation: spawning, zombie behavior, weapons, turrets, gates, bosses.
import 'dart:math' as math;
import 'dart:ui';

import '../core.dart';
import '../data/levels.dart';
import '../data/weapons.dart';
import '../data/zombies.dart';
import '../meta/profile.dart';
import 'fx.dart';

class Zombie {
  Zombie({
    required this.typeIndex,
    required this.x,
    required this.y,
    required this.hp,
    required this.maxHp,
    required this.speed,
    required this.dps,
    required this.coin,
    required this.r,
    this.isBoss = false,
    this.bossStyle = 0,
    this.bossName = '',
    this.moves = const [],
    this.skin = const Color(0xFF8DBB8B),
    this.cloth = const Color(0xFF4A4E69),
    this.body = 'humanoid',
    this.acc = 'none',
    this.armor = 0,
    this.shield = false,
    this.blast = 0,
    this.fly = false,
    this.phase = false,
    this.spit = false,
  }) : baseSpeed = speed;
  final int typeIndex;
  double x, y, hp, maxHp, speed, dps, coin, r;

  /// Speed before any rage multiplier, so boosts can be capped.
  final double baseSpeed;
  final bool isBoss;
  final int bossStyle;
  final String bossName;
  final List<String> moves;
  final Color skin, cloth;
  final String body, acc;
  double armor;
  final bool shield;
  final double blast;
  final bool fly, phase, spit;
  double hitFlash = 0;
  double slow = 0;
  double wob = rand(0, 6.28);
  double attackT = 0;
  double moveT = 0;
  int moveIdx = 0;
  String moveNow = '';
  double moveDur = 0;
  double moveX = 0;
  bool enraged = false;
  double shellT = 0;
  double invulnT = 0;
  double stun = 0;
  double regenT = 0;
  double fade = 1;
  // Killed by a nuke: no death blast, or the reward would hurt the wall.
  bool nuked = false;

  bool get isDead => hp <= 0;
}

class Shot {
  Shot({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.dmg,
    required this.kind,
    required this.color,
    required this.radius,
    required this.behavior,
    required this.reach,
    required this.pierce,
    required this.explodeRadius,
    this.player = true,
  });
  double x, y;
  final double vx, vy;
  final double dmg;
  final String kind;
  final Color color;
  final double radius;
  final ShotBehavior behavior;
  final double reach;
  int pierce;
  final double explodeRadius;
  final bool player;
  double dist = 0;
  double age = 0;
  bool returning = false;
  final Set<Zombie> hit = {};
  bool dead = false;
}

class Gate {
  Gate({
    required this.x,
    required this.y,
    required this.hp,
    required this.kind,
    required this.w,
    required this.h,
  });
  final double x, y, w, h;
  double hp, maxHp = 0;
  final String kind;
  double jit = 0;
}

class Glob {
  Glob({
    required this.x,
    required this.y,
    required this.tx,
    required this.ty,
    required this.dmg,
  });
  double x, y;
  final double tx, ty;
  final double dmg;
  double t = 0;
  final double dur = 0.9;
}

class Well {
  Well({required this.x, required this.y, required this.dmg});
  final double x, y;
  final double dmg;
  double age = 0;
  final double life = 1.4;
}

class Battle {
  Battle({required this.spec, required this.profile, required this.height})
    : wallMax = profile.wallMaxHp,
      wallHp = profile.wallMaxHp {
    hz = horizonY(height);
    weapon = spec.weapon;
    _wSpec = weapon.spec;
    reach = (playerY - hz) * 0.95 * _wSpec.rangeMul;
    fireInterval = switch (weapon.cls) {
      0 => 0.34,
      1 => 0.3,
      2 => 0.22,
      3 => 0.5,
      4 => 0.16,
      _ => 0.26,
    };
    _buildPlan();
  }

  final LevelSpec spec;
  final Profile profile;

  /// Design height of the play field. Updated by [resize] when the
  /// window changes (split screen, foldables) so geometry stays in sync.
  double height;
  late double hz;

  /// The wall and the soldier are anchored to the bottom edge, so the
  /// zombie lane is the same length on every aspect ratio.
  double get wallY => wallYFor(height);
  double get playerY => playerYFor(height);

  late Weapon weapon;
  late WeaponKind _wSpec;
  late double reach;

  /// Re-lays the geometry for a new viewport height, keeping the run.
  void resize(double newHeight) {
    if ((newHeight - height).abs() < 0.5) return;
    height = newHeight;
    hz = horizonY(height);
    reach = (playerY - hz) * 0.95 * _wSpec.rangeMul;
    for (final z in zombies) {
      z.y = z.y.clamp(hz, wallY - z.r * 0.2);
    }
  }

  late final double fireInterval;

  double wallMax, wallHp;
  double t = 0;
  double playerX = kWidth / 2;
  double aimX = kWidth / 2;
  double fireT = 0;
  double turretT = 0;
  double bossT = 0;
  double gateT = 8;
  double shake = 0;
  double slowmo = 0;
  double curseT = 0;
  double wallFlash = 0;
  double wallSoundT = 0;
  bool hordeSpawned = false;
  bool hordeChecked = false;
  int hordeSize = 0;

  String state = 'play'; // play, won, lost
  double stateT = 0;
  int kills = 0;
  int coinsEarned = 0;
  void Function(String)? onSound;
  int combo = 0;
  double comboT = 0;
  double coinBuffT = 0;
  bool bossSpawned = false;
  bool nuked = false;
  bool revived = false;

  final List<Zombie> zombies = [];
  final List<Shot> shots = [];
  final List<Gate> gates = [];
  final List<Glob> globs = [];
  final List<Well> wells = [];
  final FxSystem fx = FxSystem();

  late List<double> plan;
  int nextSpawn = 0;
  bool bossPending = false;
  double bossAt = 0;

  void _buildPlan() {
    plan = spec.spawnTimes;
    if (spec.boss) {
      // Seconds, from the spawn schedule, not a zombie count.
      bossAt = plan.isEmpty ? 0 : plan.last * 0.6;
    }
  }

  int get totalSpawned => nextSpawn;
  int get totalZombies => plan.length + (spec.boss ? 1 : 0) + hordeSize;
  // The boss spawns outside the normal schedule, so count it explicitly or
  // the bar could never pass 94% on a boss level.
  double get progress =>
      ((totalSpawned + (bossSpawned && spec.boss ? 1 : 0)) /
              math.max(1, totalZombies))
          .clamp(0.0, 1.0);
  bool get done =>
      nextSpawn >= plan.length &&
      zombies.isEmpty &&
      (!spec.boss || bossSpawned);

  /// Coin flyers home in on the coin counter at the top right of the HUD.
  double get coinTargetX => kWidth - 80;
  double get coinTargetY => 40;

  /// Snapshot of the doubler at battle start: the x2 lasts for this whole
  /// attempt even though the charge is used up once it ends.
  late final bool doublerActive = profile.doubler > 0;

  /// A quiet comeback help after a lost try: more damage on the next attempt.
  double get retryBoost =>
      profile.level == spec.level ? 1 + math.min(3, profile.retry) * 0.08 : 1;

  bool get isVip => profile.vipUntil > DateTime.now().millisecondsSinceEpoch;

  /// Weather flavour per theme, drawn by the painter.
  String get weather => switch (spec.theme.scenery) {
    'trees' => 'leaves',
    'graves' => 'fog',
    'town' => 'embers',
    'mountains' => 'ash',
    'crystals' => 'snow',
    'swamp' => 'spores',
    'ruins' => 'rain',
    _ => 'sparks',
  };

  // ---------- input ----------
  void setAim(double x) {
    aimX = clamp(x, 16, kWidth - 16);
  }

  // ---------- update ----------
  /// Advances the battle by [dt]. Long frames are split into sub-steps so a
  /// fast projectile (rail at 1300 u/s) cannot tunnel through a small zombie
  /// on a slow device: at 30 fps a single step would move 43 units while a
  /// small zombie hit box is about 26.
  void update(double dt) {
    if (dt > 1 / 45) {
      final steps = math.min(3, math.max(2, (dt * 60).ceil()));
      for (var i = 0; i < steps; i++) {
        _updateStep(dt / steps);
        if (state != 'play') break;
      }
      return;
    }
    _updateStep(dt);
  }

  void _updateStep(double dt) {
    if (state != 'play') {
      stateT += dt;
      fx.update(dt, coinTargetX, coinTargetY);
      return;
    }
    t += dt;
    playerX += (aimX - playerX) * math.min(1, dt * 12);
    if (comboT > 0) {
      comboT -= dt;
      if (comboT <= 0) combo = 0;
    }
    if (coinBuffT > 0) coinBuffT -= dt;
    if (curseT > 0) curseT -= dt;
    if (wallFlash > 0) wallFlash = math.max(0, wallFlash - dt * 2.5);
    if (wallSoundT > 0) wallSoundT -= dt;
    if (shake > 0) shake = math.max(0, shake - dt * 30);
    if (slowmo > 0) slowmo -= dt;

    _spawn(dt);
    _playerFire(dt);
    _turrets(dt);
    _gates(dt);
    _shots(dt);
    _wells(dt);
    _globs(dt);
    _zombies(dt);
    fx.update(dt, coinTargetX, coinTargetY);

    shots.removeWhere((s) => s.dead);
    globs.removeWhere((g) => g.t >= g.dur);
    wells.removeWhere((w) => w.age >= w.life);

    if (wallHp <= 0 && state == 'play') {
      state = 'lost';
      stateT = 0;
      shake = 20;
      onSound?.call('lose');
      fx.burst(kWidth / 2, wallY, const Color(0xFF8D99AE), n: 40, speed: 220);
    }
    if (done && state == 'play') {
      state = 'won';
      stateT = 0;
      onSound?.call('win');
    }
  }

  void _spawn(double dt) {
    while (nextSpawn < plan.length && plan[nextSpawn] <= t) {
      final spec0 = spec;
      // Hash.unit is deterministic per spawn and allocates nothing,
      // unlike a fresh Random for every zombie.
      final roll = Hash.unit(nextSpawn * 31 + spec.level);
      var acc = 0.0;
      var weightSum = spec0.types.fold<int>(0, (s, e) => s + e[1]);
      var target = roll * weightSum;
      var idx = spec0.types.first[0];
      for (final e in spec0.types) {
        acc += e[1];
        if (target <= acc) {
          idx = e[0];
          break;
        }
      }
      _spawnZombie(
        idx,
        x: 20 + Hash.unit(nextSpawn + spec.level * 7) * (kWidth - 40),
      );
      nextSpawn++;
    }
    if (spec.boss && !bossSpawned && t >= bossAt) {
      bossSpawned = true;
      _spawnBoss();
    }
    // Horde director: an easy first attempt gets a bonus horde, tougher and worth more coins.
    if (!hordeChecked && nextSpawn >= plan.length * 0.6) {
      hordeChecked = true;
      if (profile.level == spec.level && wallHp >= wallMax * 0.995) {
        hordeSize = (4 + spec.level / 10).round().clamp(4, 10);
        for (var i = 0; i < hordeSize; i++) {
          final type = spec.types[i % spec.types.length][0];
          _spawnZombie(type, x: rand(20, kWidth - 20), hpMul: 1.5, coinMul: 2);
        }
        fx.pop(
          kWidth / 2,
          wallY - 180,
          'HORDE!',
          const Color(0xFFFF4D6D),
          size: 20,
        );
      }
    }
  }

  void _spawnZombie(
    int typeIndex, {
    double? x,
    double yOff = 0,
    bool minion = false,
    double hpMul = 1,
    double coinMul = 1,
  }) {
    final z = kZombies[typeIndex];
    final hpM = spec.hpMul * (minion ? 0.5 : 1) * hpMul;
    final zz = Zombie(
      typeIndex: typeIndex,
      x: x ?? rand(20, kWidth - 20),
      y: hz + yOff,
      hp: z.hp * hpM,
      maxHp: z.hp * hpM,
      speed: z.speed,
      dps: z.attack * spec.dpsMul * 0.55,
      coin: z.coin * spec.coinMul * coinMul,
      r: z.r,
      skin: z.skin,
      cloth: z.cloth,
      body: z.body,
      acc: z.acc,
      armor: z.armor,
      shield: z.shield,
      blast: z.blast * spec.dpsMul,
      fly: z.fly,
      phase: z.phase,
      spit: z.spit,
    );
    zombies.add(zz);
  }

  void _spawnBoss() {
    final d = spec.bossDesign;
    onSound?.call('boss');
    final base = kZombies[math.min(5, kZombies.length - 1)];
    final hp = base.hp * 5 * spec.hpMul;
    zombies.add(
      Zombie(
        typeIndex: -1,
        x: kWidth / 2,
        y: hz,
        hp: hp,
        maxHp: hp,
        speed: 18,
        dps: base.attack * spec.dpsMul * 1.1,
        coin: 60 * spec.coinMul,
        r: 26,
        isBoss: true,
        bossStyle: spec.area % kBosses.length,
        bossName: d.name,
        moves: d.moves,
        skin: d.skin,
        cloth: d.cloth,
        acc: d.acc,
      ),
    );
    fx.pop(kWidth / 2, 260, 'BOSS!', const Color(0xFFFF4D6D), size: 22);
  }

  // ---------- player weapon ----------
  void _playerFire(double dt) {
    fireT -= dt;
    if (fireT > 0) return;
    fireT = fireInterval * (curseT > 0 ? 1.8 : 1);
    const soundByClass = [
      'shot_throw',
      'shot_string',
      'shot_gun',
      'shot_launcher',
      'shot_fire',
      'shot_energy',
    ];
    onSound?.call(soundByClass[weapon.cls.clamp(0, 5)]);
    final dmg = profile.weaponDps *
        fireInterval /
        _wSpec.count *
        retryBoost *
        kindDamageScale(weapon.kind);
    final n = _wSpec.count;
    for (var i = 0; i < n; i++) {
      final o = i - (n - 1) / 2;
      final a = -math.pi / 2 + o * _wSpec.spread + rand(-0.02, 0.02);
      final speed = _wSpec.speed;
      shots.add(
        Shot(
          x: playerX,
          y: playerY - 26,
          vx: math.cos(a) * speed,
          vy: math.sin(a) * speed,
          dmg: dmg,
          kind: weapon.kind,
          color: weapon.color,
          radius: _wSpec.radius,
          behavior: _wSpec.behavior,
          reach: reach,
          pierce: _wSpec.pierce,
          explodeRadius: _wSpec.explodeRadius,
        ),
      );
    }
  }

  void _turrets(double dt) {
    turretT -= dt;
    if (turretT > 0) return;
    turretT = 0.45;
    for (final tx in const [60.0, kWidth - 60]) {
      final target = _nearestZombie(tx, fromY: wallY - 40);
      if (target == null) continue;
      final dmg = profile.turretDps * 0.45 / 2;
      // Aim at the target: firing straight up missed everything off-center.
      final dx = target.x - tx;
      final dy = target.y - (wallY - 10);
      final len = math.sqrt(dx * dx + dy * dy);
      const speed = 640.0;
      final vx = len > 1 ? dx / len * speed : 0.0;
      final vy = len > 1 ? dy / len * speed : -speed;
      shots.add(
        Shot(
          x: tx,
          y: wallY - 10,
          vx: vx,
          vy: vy,
          dmg: dmg,
          kind: 'turret',
          color: const Color(0xFFFFD60A),
          radius: 4,
          behavior: ShotBehavior.straight,
          reach: math.max(wallY - hz, len + 40),
          pierce: 1,
          explodeRadius: 0,
          player: false,
        ),
      );
    }
  }

  Zombie? _nearestZombie(double x, {double fromY = 0}) {
    Zombie? best;
    var bd = 1e9;
    for (var zi = zombies.length - 1; zi >= 0; zi--) {
      final z = zombies[zi];
      if (z.isDead) continue;
      final d = (z.x - x).abs() + (z.y - fromY).abs() * 0.1;
      if (d < bd) {
        bd = d;
        best = z;
      }
    }
    return best;
  }

  // ---------- gates ----------
  void _gates(double dt) {
    gateT -= dt;
    if (gateT > 0) return;
    gateT = rand(9, 14);
    if (gates.length >= 2) return;
    const kinds = ['heal', 'coins', 'nuke', 'buff', 'freeze'];
    final kind = pickOne(kinds);
    final w = rand(46, 62);
    gates.add(
      Gate(
        x: rand(60, kWidth - 60 - w),
        y: rand(hz + 70, wallY - 110),
        hp: 26 + spec.level * 1.6,
        kind: kind,
        w: w,
        h: 40,
      )..maxHp = 26 + spec.level * 1.6,
    );
  }

  void _breakGate(Gate g) {
    gates.remove(g);
    onSound?.call('gate');
    final Color c;
    switch (g.kind) {
      case 'heal':
        wallHp = math.min(wallMax, wallHp + wallMax * 0.25);
        c = const Color(0xFF06D6A0);
        fx.pop(g.x + g.w / 2, g.y, 'WALL HEAL', c, size: 16);
      case 'coins':
        final amount = (spec.count * 6 * spec.coinMul).round().clamp(
          15,
          1 << 30,
        );
        coinsEarned += amount;
        c = const Color(0xFFFFD60A);
        fx.pop(g.x + g.w / 2, g.y, '+$amount', c, size: 16);
      case 'nuke':
        c = const Color(0xFFFF4D6D);
        nuked = true;
        for (var zi = zombies.length - 1; zi >= 0; zi--) {
          final z = zombies[zi];
          if (!z.isBoss) {
            z.hp -= z.maxHp * 1.5;
            z.nuked = true;
          }
        }
        fx.pop(kWidth / 2, wallY - 120, 'NUKE!', c, size: 22);
        shake = 14;
      case 'buff':
        coinBuffT = 8;
        c = const Color(0xFFFF9F1C);
        fx.pop(g.x + g.w / 2, g.y, 'COINS x2', c, size: 16);
      default:
        c = const Color(0xFF4CC9F0);
        for (var zi = zombies.length - 1; zi >= 0; zi--) {
          final z = zombies[zi];
          z.slow = math.max(z.slow, 4);
        }
        fx.pop(g.x + g.w / 2, g.y, 'FREEZE', c, size: 16);
    }
    fx.burst(g.x + g.w / 2, g.y, const Color(0xFFBDE0FE), n: 16, speed: 150);
  }

  // ---------- shots ----------
  void _shots(double dt) {
    for (final s in shots) {
      if (s.dead) continue;
      s.age += dt;
      // Returning weapons fly out, turn around, then home in on the player.
      // They can hit the same zombie again on the way back.
      if (s.behavior == ShotBehavior.returning &&
          !s.returning &&
          (s.dist > s.reach * 0.6 || s.y < hz)) {
        s.returning = true;
        s.hit.clear();
      }
      if (s.returning) {
        final tx = playerX - s.x, ty = (playerY - 20) - s.y;
        final d = math.sqrt(tx * tx + ty * ty);
        final step = math.sqrt(s.vx * s.vx + s.vy * s.vy) * dt;
        // Safety net: a shot stuck behind the wall still expires.
        if (d <= math.max(14, step) || s.age > 3) {
          s.dead = true;
          continue;
        }
        s.x += tx / d * step;
        s.y += ty / d * step;
      } else {
        final stepX = s.vx * dt, stepY = s.vy * dt;
        s.x += stepX;
        s.y += stepY;
        s.dist += math.sqrt(stepX * stepX + stepY * stepY);
        if (s.dist >= s.reach ||
            s.y < hz - 20 ||
            s.x < -20 ||
            s.x > kWidth + 20) {
          s.dead = true;
          if (s.explodeRadius > 0) {
            _explode(s.x, s.y, s.explodeRadius, s.dmg * 0.6, s.color);
          }
          continue;
        }
      }

      // gate hit
      for (var gi = gates.length - 1; gi >= 0; gi--) {
        final g = gates[gi];
        if (s.x >= g.x && s.x <= g.x + g.w && s.y >= g.y && s.y <= g.y + g.h) {
          g.hp -= s.dmg;
          fx.burst(s.x, s.y, const Color(0xFFBDE0FE), n: 3, speed: 60, size: 2);
          if (g.hp <= 0) _breakGate(g);
          s.pierce--;
          if (s.pierce <= 0) s.dead = true;
          break;
        }
      }
      if (s.dead) continue;

      // zombie hit
      for (var zi = zombies.length - 1; zi >= 0; zi--) {
        final z = zombies[zi];
        if (z.isDead || s.hit.contains(z)) continue;
        final zy = z.y - z.r * 0.9;
        final dx = s.x - z.x, dy = s.y - zy;
        if (dx * dx + dy * dy < (s.radius + z.r) * (s.radius + z.r)) {
          s.hit.add(z);
          _hitZombie(z, s.dmg, s.color);
          if (s.behavior == ShotBehavior.chain) {
            _chain(z, s.dmg * 0.6, s.color);
          }
          s.pierce--;
          if (s.pierce <= 0) {
            s.dead = true;
            if (s.explodeRadius > 0) {
              _explode(s.x, s.y, s.explodeRadius, s.dmg * 0.7, s.color);
            }
            break;
          }
        }
      }
      if (s.behavior == ShotBehavior.gravity && s.dist > s.reach * 0.5) {
        wells.add(Well(x: s.x, y: s.y, dmg: s.dmg * 0.35));
        s.dead = true;
      }
    }
  }

  void _wells(double dt) {
    for (final w in wells) {
      w.age += dt;
      for (var zi = zombies.length - 1; zi >= 0; zi--) {
        final z = zombies[zi];
        if (z.isDead) continue;
        final dx = w.x - z.x, dy = w.y - z.y;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d < 70) {
          z.x += dx / math.max(1, d) * 90 * dt;
          z.y += dy / math.max(1, d) * 90 * dt;
          z.hp -= w.dmg * dt;
          if (z.hp <= 0) _kill(z);
        }
      }
    }
  }

  void _chain(Zombie from, double dmg, Color color) {
    Zombie? best;
    var bd = 95.0;
    for (var zi = zombies.length - 1; zi >= 0; zi--) {
      final z = zombies[zi];
      if (z.isDead || z == from) continue;
      final d = (z.x - from.x).abs() + (z.y - from.y).abs();
      if (d < bd) {
        bd = d;
        best = z;
      }
    }
    if (best != null) {
      _hitZombie(best, dmg, color);
      fx.burst(best.x, best.y, color, n: 4, speed: 80);
    }
  }

  void _explode(double x, double y, double radius, double dmg, Color color) {
    fx.burst(x, y, color, n: 14, speed: 180, size: 4);
    for (var zi = zombies.length - 1; zi >= 0; zi--) {
      final z = zombies[zi];
      if (z.isDead) continue;
      final d = math.sqrt((z.x - x) * (z.x - x) + (z.y - y) * (z.y - y));
      if (d < radius + z.r) {
        _hitZombie(z, dmg * (1 - d / (radius + z.r)) * 0.7 + dmg * 0.3, color);
      }
    }
  }

  // ---------- damage ----------
  static const double kCritChance = 0.125; // 1 in 8, as the README promises

  /// Damage after armor (clamped to 80%) and an optional critical hit.
  static double effectiveDamage(
    double dmg,
    double armor, {
    required bool crit,
  }) => dmg * (1 - armor.clamp(0.0, 0.8)) * (crit ? 2 : 1);

  void _hitZombie(Zombie z, double dmg, Color color) {
    if (z.invulnT > 0) return;
    if (z.shellT > 0) dmg *= 0.25;
    final crit = rand(0, 1) < kCritChance;
    final actual = Battle.effectiveDamage(dmg, z.armor, crit: crit);
    z.hp -= actual;
    z.hitFlash = 0.12;
    z.stun = math.min(0.08, z.stun + 0.03);
    if (crit) {
      fx.burst(
        z.x,
        z.y - z.r,
        const Color(0xFFFFD60A),
        n: 5,
        speed: 130,
        size: 2.5,
      );
      fx.pop(z.x, z.y - z.r * 2.2, 'CRIT!', const Color(0xFFFFD60A), size: 13);
    }
    if (z.isBoss) {
      fx.burst(z.x, z.y - z.r, color, n: 3, speed: 80, size: 2);
      if (rand(0, 1) < 0.25) {
        fx.pop(
          z.x + rand(-14, 14),
          z.y - z.r * 1.6,
          actual.round().toString(),
          const Color(0xFFFFD60A),
          size: 11,
        );
      }
    } else {
      fx.burst(z.x, z.y - z.r * 0.8, color, n: 3, speed: 70, size: 2);
    }
    if (z.hp <= 0) _kill(z);
  }

  void _kill(Zombie z) {
    if (!zombies.contains(z)) return;
    zombies.remove(z);
    onSound?.call('splat');
    kills++;
    combo++;
    comboT = 2.5;
    var coin =
        z.coin *
        (coinBuffT > 0 ? 2 : 1) *
        (isVip ? 1.5 : 1) *
        (doublerActive ? 2 : 1);
    if (combo >= 10) coin *= 1 + math.min(1.0, combo / 100);
    coinsEarned += coin.round();
    fx.coin(z.x, z.y - z.r);
    fx.gib(z.x, z.y - z.r * 0.5, z.skin, n: z.isBoss ? 14 : 4, big: z.isBoss);
    fx.burst(
      z.x,
      z.y - z.r * 0.6,
      z.skin,
      n: z.isBoss ? 24 : 6,
      speed: z.isBoss ? 220 : 100,
    );
    if (z.isBoss) {
      shake = 12;
      fx.pop(z.x, z.y - 60, 'BOSS DOWN', const Color(0xFFFFD60A), size: 20);
    }
    final milestone = <int, String>{
      10: 'NICE!',
      25: 'GREAT!',
      50: 'AWESOME!',
      100: 'UNSTOPPABLE!',
      200: 'GODLIKE!',
    };
    if (milestone.containsKey(combo)) {
      fx.pop(
        kWidth / 2,
        wallY - 160,
        milestone[combo]!,
        const Color(0xFFFF9F1C),
        size: 20,
      );
    }
    if (rand(0, 1) < 0.3) {
      const words = ['SPLAT!', 'BAM!', 'POW!', 'CRUNCH!', 'WHAM!', 'BONK!'];
      fx.pop(z.x, z.y - 30, pickOne(words), const Color(0xFFFFFFFF), size: 12);
    }
    if (z.blast > 0 && !z.nuked) {
      wallHp -= z.blast;
      fx.burst(z.x, wallY, const Color(0xFFFF6B35), n: 12, speed: 140);
    }
  }

  // ---------- globs ----------
  void _globs(double dt) {
    for (final g in globs) {
      g.t += dt / g.dur;
      g.x = lerp(g.x, g.tx, 0.08);
      g.y = lerp(g.y, g.ty, 0.08);
      if (g.t >= g.dur) {
        wallHp -= g.dmg;
        wallFlash = 0.7;
        fx.burst(g.tx, g.ty, const Color(0xFF80B918), n: 8, speed: 90);
      }
    }
  }

  // ---------- zombies ----------
  void _zombies(double dt) {
    final hz0 = hz;
    for (var zi = zombies.length - 1; zi >= 0; zi--) {
      final z = zombies[zi];
      if (z.hitFlash > 0) z.hitFlash -= dt;
      if (z.slow > 0) z.slow -= dt;
      if (z.shellT > 0) z.shellT -= dt;
      if (z.invulnT > 0) z.invulnT -= dt;
      if (z.stun > 0) z.stun -= dt;
      if (z.regenT > 0) {
        z.regenT -= dt;
        z.hp = math.min(z.maxHp, z.hp + z.maxHp * 0.02 * dt);
      }
      if (z.hp <= 0) {
        _kill(z);
        continue;
      }
      z.wob += dt * 6;
      final slowF = z.slow > 0 ? 0.45 : 1.0;
      var sp = z.speed * slowF;

      if (z.phase) {
        z.fade = 0.5 + 0.5 * math.sin(t * 2.4 + z.wob);
      }

      // spitters lob at the wall while they keep walking in
      if (z.spit) {
        z.attackT -= dt;
        if (z.attackT <= 0) {
          z.attackT = 2.2;
          globs.add(
            Glob(
              x: z.x,
              y: z.y - z.r,
              tx: rand(30, kWidth - 30),
              ty: wallY + rand(-10, 10),
              dmg: z.dps * 0.8,
            ),
          );
        }
      }

      final speedF = z.isBoss ? _bossMove(z, dt) : 1.0;
      if (z.y < wallY - z.r * 0.2) {
        if (z.stun > 0) {
          // hit stun: a burst of fire staggers the walk for a moment
        } else {
          z.y += sp * speedF * perspective(z.y, hz0, wallY) * dt;
        }
        z.x += math.sin(z.wob) * 6 * dt;
        if (z.isBoss && z.moveNow == 'strafe') {
          z.x += math.cos(t * 2) * 60 * dt;
        }
        if (z.isBoss && z.moveNow == 'dash') {
          z.x += z.moveX * dt;
          if (z.x < 30 || z.x > kWidth - 30) z.moveX = -z.moveX;
        }
        z.x = z.x.clamp(16, kWidth - 16);
      } else {
        // at the wall: attack it
        z.attackT -= dt;
        if (z.attackT <= 0) {
          z.attackT = 1.1;
          wallHp -= z.dps;
          wallFlash = 1;
          if (wallSoundT <= 0) {
            onSound?.call('wallhit');
            wallSoundT = 0.35;
          }
          shake = math.max(shake, z.isBoss ? 8 : 3);
          fx.burst(
            z.x,
            wallY,
            const Color(0xFFFF6B35),
            n: z.isBoss ? 10 : 5,
            speed: 110,
          );
        }
      }
    }
  }

  double _bossMove(Zombie b, double dt) {
    if (!b.isBoss) return 1;
    b.moveT -= dt;
    if (b.moveT <= 0) {
      b.moveNow = b.moves.isEmpty
          ? 'strafe'
          : b.moves[b.moveIdx % b.moves.length];
      b.moveIdx++;
      b.moveT = 4.5;
      switch (b.moveNow) {
        case 'shell':
          b.shellT = 2.6;
        case 'spit':
          for (var i = 0; i < 3; i++) {
            globs.add(
              Glob(
                x: b.x + rand(-20, 20),
                y: b.y,
                tx: playerX + rand(-40, 40),
                ty: wallY + rand(-20, 20),
                dmg: b.dps * 0.6,
              ),
            );
          }
        case 'summon':
          for (var i = 0; i < 3; i++) {
            _spawnZombie(
              b.typeIndex < 0 ? 0 : b.typeIndex,
              x: b.x + rand(-50, 50),
              yOff: rand(-10, 30),
              minion: true,
              // Summoned minions are not a coin farm.
              coinMul: 0.25,
            );
          }
          fx.pop(b.x, b.y - 50, 'SUMMON!', const Color(0xFFC77DFF), size: 14);
        case 'quake':
          shake = 16;
          wallHp -= wallMax * 0.06;
          fx.pop(
            kWidth / 2,
            wallY - 100,
            'QUAKE!',
            const Color(0xFFFF9F1C),
            size: 18,
          );
        case 'regen':
          b.regenT = 2.5;
          fx.pop(b.x, b.y - 50, 'REGEN!', const Color(0xFF06D6A0), size: 14);
        case 'rage':
          // Capped: repeated rage cycles used to compound without limit.
          b.speed = math.min(b.baseSpeed * 2, b.speed * 1.35);
          fx.pop(b.x, b.y - 50, 'RAGE!', const Color(0xFFFF4D6D), size: 16);
        case 'charge':
          // Never charge past the wall: a boss that sinks below it can
          // grind the wall forever while every upward shot misses it.
          b.y = math.min(b.y + 40, wallY - b.r * 0.2);
          fx.pop(b.x, b.y - 50, 'CHARGE!', const Color(0xFFFF6B35), size: 16);
        case 'slam':
          shake = 18;
          wallHp -= wallMax * 0.1;
          fx.pop(
            kWidth / 2,
            wallY - 100,
            'SLAM!',
            const Color(0xFFFF6B35),
            size: 18,
          );
        case 'heal':
          b.hp = math.min(b.maxHp, b.hp + b.maxHp * 0.08);
          fx.pop(b.x, b.y - 50, 'HEAL!', const Color(0xFF06D6A0), size: 14);
        case 'shield':
          b.invulnT = 1.4;
          fx.pop(b.x, b.y - 50, 'SHIELD!', const Color(0xFFADB5BD), size: 14);
        case 'curse':
          curseT = 4;
          fx.pop(
            kWidth / 2,
            wallY - 140,
            'CURSED!',
            const Color(0xFF9D4EDD),
            size: 16,
          );
        case 'dash':
          b.moveX = rand(-240, 240);
        default:
          break;
      }
    }
    if (!b.enraged && b.hp < b.maxHp * 0.5 && b.moves.contains('rage')) {
      b.enraged = true;
      b.speed = math.min(b.baseSpeed * 2, b.speed * 1.25);
      b.dps *= 1.3;
    }
    return b.moveNow == 'charge' ? 2.2 : 1.0;
  }

  // ---------- revive ----------
  void revive() {
    if (state != 'lost') return;
    revived = true;
    wallHp = wallMax * 0.5;
    state = 'play';
    stateT = 0;
    for (var zi = zombies.length - 1; zi >= 0; zi--) {
      final z = zombies[zi];
      z.y = math.max(hz + 20, z.y - 120);
    }
    fx.pop(
      kWidth / 2,
      wallY - 160,
      'REVIVED',
      const Color(0xFF06D6A0),
      size: 20,
    );
  }

  int get winBonus => (spec.count * 4 * spec.coinMul).round();
}
