// Weapon definitions. One weapon unlocks per area; kinds drive projectile behavior.
import 'dart:ui' show Color;

enum ShotBehavior { straight, returning, pierce, explode, flame, beam, chain, gravity }

class WeaponKind {
  const WeaponKind({
    required this.behavior,
    required this.speed,
    required this.radius,
    this.pierce = 1,
    this.explodeRadius = 0,
    this.rangeMul = 1,
    this.spread = 0.08,
    this.count = 1,
  });
  final ShotBehavior behavior;
  final double speed; // game units per second
  final double radius; // hit radius in game units
  final int pierce;
  final double explodeRadius;
  final double rangeMul;
  final double spread;
  final int count;
}

const Map<String, WeaponKind> kKinds = {
  'rock': WeaponKind(behavior: ShotBehavior.straight, speed: 380, radius: 5),
  'pebble': WeaponKind(behavior: ShotBehavior.straight, speed: 460, radius: 4, spread: 0.14, count: 2),
  'boomerang': WeaponKind(behavior: ShotBehavior.returning, speed: 420, radius: 6, pierce: 3),
  'spear': WeaponKind(behavior: ShotBehavior.pierce, speed: 520, radius: 5, pierce: 3),
  'bolt': WeaponKind(behavior: ShotBehavior.pierce, speed: 640, radius: 4, pierce: 2),
  'flame': WeaponKind(behavior: ShotBehavior.flame, speed: 300, radius: 8, rangeMul: 0.55, spread: 0.2),
  'rocket': WeaponKind(behavior: ShotBehavior.explode, speed: 460, radius: 7, explodeRadius: 42),
  'grenade': WeaponKind(behavior: ShotBehavior.explode, speed: 360, radius: 8, explodeRadius: 58),
  'blackhole': WeaponKind(behavior: ShotBehavior.gravity, speed: 260, radius: 10, rangeMul: 0.7),
  'laser': WeaponKind(behavior: ShotBehavior.beam, speed: 1000, radius: 3, pierce: 9),
  'rail': WeaponKind(behavior: ShotBehavior.pierce, speed: 1300, radius: 3, pierce: 9),
  'ion': WeaponKind(behavior: ShotBehavior.chain, speed: 900, radius: 5),
  'shuriken': WeaponKind(behavior: ShotBehavior.returning, speed: 500, radius: 5, pierce: 2),
  'slug': WeaponKind(behavior: ShotBehavior.straight, speed: 700, radius: 6),
  'acid': WeaponKind(behavior: ShotBehavior.explode, speed: 400, radius: 6, explodeRadius: 34),
};

class Weapon {
  const Weapon({
    required this.name,
    required this.kind,
    required this.color,
    required this.cls,
    this.turretKind = 'rock',
  });
  final String name;
  final String kind;
  final Color color;

  /// 0 thrown, 1 string, 2 gun, 3 launcher, 4 fire, 5 energy.
  final int cls;
  final String turretKind;

  WeaponKind get spec => kKinds[kind]!;
}

/// Per-kind damage scale, tuned from measured kill rates so every projectile
/// kind lands in a similar band instead of some being half as effective.
/// Kinds not listed are neutral.
const Map<String, double> kKindDamageScale = {
  'flame': 1.35, // short range, low kill rate
  'blackhole': 1.3, // slow gravity well
  'shuriken': 1.15, // returning weapons need the extra bit
  'boomerang': 1.15,
};

double kindDamageScale(String kind) => kKindDamageScale[kind] ?? 1.0;

const List<Weapon> kWeapons = [
  Weapon(name: 'RUSTY SLING', kind: 'rock', color: Color(0xFFB08968), cls: 0),
  Weapon(name: 'BONE BOOMERANG', kind: 'boomerang', color: Color(0xFFE9ECEF), cls: 0),
  Weapon(name: 'CAMP SPEAR', kind: 'spear', color: Color(0xFF9C6644), cls: 0),
  Weapon(name: 'SCRAP PISTOL', kind: 'slug', color: Color(0xFFADB5BD), cls: 2),
  Weapon(name: 'MOON PEBBLES', kind: 'pebble', color: Color(0xFF90BE6D), cls: 0),
  Weapon(name: 'OIL FLASK', kind: 'flame', color: Color(0xFFFF9F1C), cls: 4),
  Weapon(name: 'HUNTER BOLT', kind: 'bolt', color: Color(0xFFE9C46A), cls: 1),
  Weapon(name: 'TIN ROCKET', kind: 'rocket', color: Color(0xFFF4A261), cls: 3),
  Weapon(name: 'GRAVE SHURIKEN', kind: 'shuriken', color: Color(0xFF8E9AAF), cls: 0),
  Weapon(name: 'MIRE GRENADE', kind: 'grenade', color: Color(0xFF6A994E), cls: 3),
  Weapon(name: 'VOID ORB', kind: 'blackhole', color: Color(0xFF7B2CBF), cls: 5),
  Weapon(name: 'ASH LASER', kind: 'laser', color: Color(0xFFFF4D6D), cls: 5),
  Weapon(name: 'BONE RAIL', kind: 'rail', color: Color(0xFFDEE2E6), cls: 2),
  Weapon(name: 'STORM COIL', kind: 'ion', color: Color(0xFF3A86FF), cls: 5),
  Weapon(name: 'ROT FLASK', kind: 'acid', color: Color(0xFF80B918), cls: 4),
  Weapon(name: 'TWIN PEBBLES', kind: 'pebble', color: Color(0xFF9D4EDD), cls: 0),
  Weapon(name: 'IRON SPEAR', kind: 'spear', color: Color(0xFF6C757D), cls: 0),
  Weapon(name: 'EMBER ROCKET', kind: 'rocket', color: Color(0xFFFF6B35), cls: 3),
  Weapon(name: 'GLASS BOOMER', kind: 'boomerang', color: Color(0xFF4CC9F0), cls: 0),
  Weapon(name: 'NEEDLE BOLT', kind: 'bolt', color: Color(0xFFB5179E), cls: 1),
  Weapon(name: 'HELLFIRE', kind: 'flame', color: Color(0xFFE63946), cls: 4),
  Weapon(name: 'QUAKE GRENADE', kind: 'grenade', color: Color(0xFFE9D8A6), cls: 3),
  Weapon(name: 'PULSE RIFLE', kind: 'slug', color: Color(0xFF48CAE4), cls: 2),
  Weapon(name: 'DARK STAR', kind: 'blackhole', color: Color(0xFF240046), cls: 5),
  Weapon(name: 'PRISM LASER', kind: 'laser', color: Color(0xFFF72585), cls: 5),
  Weapon(name: 'THUNDER RAIL', kind: 'rail', color: Color(0xFFFFD60A), cls: 2),
  Weapon(name: 'ARC COIL', kind: 'ion', color: Color(0xFF4361EE), cls: 5),
  Weapon(name: 'PLAGUE FLASK', kind: 'acid', color: Color(0xFF55A630), cls: 4),
  Weapon(name: 'GHOST SHURIKEN', kind: 'shuriken', color: Color(0xFFCAF0F8), cls: 0),
  Weapon(name: 'GRAVITY WELL', kind: 'blackhole', color: Color(0xFF5A189A), cls: 5),
  Weapon(name: 'SIEGE ROCKET', kind: 'rocket', color: Color(0xFFBC4749), cls: 3),
  Weapon(name: 'SOLAR SPEAR', kind: 'spear', color: Color(0xFFFFB703), cls: 0),
  Weapon(name: 'WRAITH BOLT', kind: 'bolt', color: Color(0xFFD0BFFF), cls: 1),
  Weapon(name: 'MAGMA FLASK', kind: 'flame', color: Color(0xFFFF5400), cls: 4),
  Weapon(name: 'STARFALL', kind: 'ion', color: Color(0xFF00F5D4), cls: 5),
  Weapon(name: 'OMEGA RAIL', kind: 'rail', color: Color(0xFFFF006E), cls: 2),
  Weapon(name: 'NOVA LASER', kind: 'laser', color: Color(0xFF7BFF00), cls: 5),
  Weapon(name: 'EVENT HORIZON', kind: 'blackhole', color: Color(0xFF10002B), cls: 5),
  Weapon(name: 'FINAL GRENADE', kind: 'grenade', color: Color(0xFFFEE440), cls: 3),
  Weapon(name: 'LAST LIGHT', kind: 'pebble', color: Color(0xFFFFFFFF), cls: 5),
  Weapon(name: 'DAWN BREAKER', kind: 'rail', color: Color(0xFFFFB703), cls: 2),
];

Weapon weaponForArea(int area) => kWeapons[area % kWeapons.length];
