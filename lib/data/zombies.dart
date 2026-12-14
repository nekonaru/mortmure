// Zombie and boss definitions.
import 'dart:ui' show Color;

class ZombieType {
  const ZombieType({
    required this.name,
    required this.hp,
    required this.speed,
    required this.attack,
    required this.coin,
    required this.skin,
    required this.cloth,
    this.body = 'humanoid',
    this.acc = 'none',
    this.armor = 0,
    this.shield = false,
    this.blast = 0,
    this.fly = false,
    this.phase = false,
    this.spit = false,
    this.r = 13,
    this.from = 1,
  });

  final String name;
  final double hp; // hp units at level 1
  final double speed; // walk speed in units per second
  final double attack; // wall damage per hit
  final double coin; // coin worth
  final Color skin;
  final Color cloth;
  final String body; // humanoid, fat, tall, crawler, flyer
  final String acc; // none, helmet, cone, shield, bomb, horn, cape, crown
  final double armor; // 0..0.7 damage reduction
  final bool shield;
  final double blast; // extra wall damage on death
  final bool fly;
  final bool phase; // fades in and out
  final bool spit; // ranged attack
  final double r;
  final int from; // first area it appears in
}

const List<ZombieType> kZombies = [
  ZombieType(name: 'WALKER', hp: 10, speed: 26, attack: 4, coin: 3, skin: Color(0xFF8DBB8B), cloth: Color(0xFF4A4E69), from: 1),
  ZombieType(name: 'SHAMBLER', hp: 14, speed: 22, attack: 5, coin: 3, skin: Color(0xFF9BBF93), cloth: Color(0xFF6B4F3A), body: 'fat', r: 15, from: 2),
  ZombieType(name: 'RUNNER', hp: 7, speed: 46, attack: 3, coin: 3, skin: Color(0xFFC6D96B), cloth: Color(0xFFB23A48), r: 11, from: 3),
  ZombieType(name: 'CRIPPLER', hp: 9, speed: 34, attack: 3, coin: 3, skin: Color(0xFF9AA57B), cloth: Color(0xFF3D405B), body: 'crawler', r: 11, from: 3),
  ZombieType(name: 'SPITTER', hp: 12, speed: 20, attack: 2, coin: 5, skin: Color(0xFFB5C99A), cloth: Color(0xFF5E548E), spit: true, from: 4),
  ZombieType(name: 'BRUTE', hp: 42, speed: 16, attack: 9, coin: 8, skin: Color(0xFF7FA87F), cloth: Color(0xFF5A3E36), body: 'fat', r: 18, from: 5),
  ZombieType(name: 'HELMET', hp: 18, speed: 24, attack: 5, coin: 4, skin: Color(0xFF8FA98C), cloth: Color(0xFF3B5249), acc: 'helmet', armor: 0.35, from: 6),
  ZombieType(name: 'SHIELDER', hp: 20, speed: 20, attack: 5, coin: 6, skin: Color(0xFF93B58E), cloth: Color(0xFF445069), acc: 'shield', shield: true, from: 7),
  ZombieType(name: 'BOMBER', hp: 14, speed: 26, attack: 3, coin: 6, skin: Color(0xFFA8C686), cloth: Color(0xFFC7522A), acc: 'bomb', blast: 18, from: 8),
  ZombieType(name: 'STILTS', hp: 16, speed: 30, attack: 5, coin: 5, skin: Color(0xFF9BB89A), cloth: Color(0xFF73683B), body: 'tall', r: 14, from: 9),
  ZombieType(name: 'GHAST', hp: 12, speed: 34, attack: 3, coin: 7, skin: Color(0xFFC8E7FF), cloth: Color(0xFF8ECAE6), body: 'flyer', fly: true, phase: true, r: 12, from: 11),
  ZombieType(name: 'TOXIC', hp: 24, speed: 18, attack: 6, coin: 8, skin: Color(0xFFAACC44), cloth: Color(0xFF386641), spit: true, from: 13),
  ZombieType(name: 'CONEHEAD', hp: 30, speed: 22, attack: 6, coin: 7, skin: Color(0xFF8DBB8B), cloth: Color(0xFF495057), acc: 'cone', armor: 0.25, from: 15),
  ZombieType(name: 'JUGGERNAUT', hp: 90, speed: 12, attack: 16, coin: 18, skin: Color(0xFF6E8B6E), cloth: Color(0xFF38291F), body: 'fat', acc: 'helmet', armor: 0.3, r: 20, from: 17),
  ZombieType(name: 'SHRIEKER', hp: 20, speed: 28, attack: 4, coin: 8, skin: Color(0xFFD6A2E8), cloth: Color(0xFF6F2DBD), acc: 'horn', from: 19),
  ZombieType(name: 'WRAITH', hp: 18, speed: 32, attack: 4, coin: 9, skin: Color(0xFFB8C0FF), cloth: Color(0xFF3A0CA3), body: 'flyer', phase: true, fly: true, from: 21),
  ZombieType(name: 'WARDEN', hp: 46, speed: 16, attack: 8, coin: 12, skin: Color(0xFF88A388), cloth: Color(0xFF2B2D42), acc: 'cape', armor: 0.2, from: 23),
  ZombieType(name: 'MUTANT', hp: 60, speed: 20, attack: 10, coin: 14, skin: Color(0xFFB5838D), cloth: Color(0xFF4A4E69), body: 'fat', r: 17, from: 25),
  ZombieType(name: 'REVENANT', hp: 80, speed: 18, attack: 12, coin: 16, skin: Color(0xFF90BE6D), cloth: Color(0xFF1B263B), acc: 'crown', armor: 0.15, from: 27),
  ZombieType(name: 'COLOSSUS', hp: 140, speed: 10, attack: 20, coin: 24, skin: Color(0xFF6B705C), cloth: Color(0xFF2F2D2A), body: 'fat', acc: 'horn', armor: 0.35, r: 22, from: 29),
  ZombieType(name: 'NIGHTMARE', hp: 100, speed: 26, attack: 10, coin: 22, skin: Color(0xFF9D8DF1), cloth: Color(0xFF10002B), body: 'flyer', phase: true, fly: true, r: 14, from: 31),
  ZombieType(name: 'HARBINGER', hp: 180, speed: 14, attack: 24, coin: 30, skin: Color(0xFF9E2A2B), cloth: Color(0xFF1A1423), acc: 'crown', armor: 0.4, r: 20, from: 33),
];

class BossMove {
  const BossMove(this.id, this.name, this.tip);
  final String id;
  final String name;
  final String tip;
}

const Map<String, BossMove> kBossMoves = {
  'charge': BossMove('charge', 'CHARGE', 'Dodge to the side before it slams the wall.'),
  'spit': BossMove('spit', 'ACID SPIT', 'Keep moving: the globs land where you stand.'),
  'summon': BossMove('summon', 'SUMMON', 'Clear the minions fast, the boss heals while they live.'),
  'shell': BossMove('shell', 'ARMOR SHELL', 'Stop firing for a moment and it opens up.'),
  'rage': BossMove('rage', 'RAGE', 'It speeds up when low. Finish it quickly.'),
  'quake': BossMove('quake', 'QUAKE', 'Hop between the cracks, they telegraph first.'),
  'dash': BossMove('dash', 'SIDE DASH', 'Track it with your thumb, it bounces off the edges.'),
  'regen': BossMove('regen', 'REGEN', 'Burst it down, chip damage is healed.'),
};

class BossDesign {
  const BossDesign(this.name, this.moves, this.skin, this.cloth, this.acc);
  final String name;
  final List<String> moves;
  final Color skin;
  final Color cloth;
  final String acc;
}

const List<BossDesign> kBosses = [
  BossDesign('THE WARDEN', ['strafe', 'charge'], Color(0xFF7F9F7F), Color(0xFF2B2D42), 'helmet'),
  BossDesign('BLIGHT MOTHER', ['spit', 'summon'], Color(0xFFB4C77A), Color(0xFF4A3F35), 'horn'),
  BossDesign('IRON JAW', ['shell', 'rage'], Color(0xFF8A9A8A), Color(0xFF3A3A3A), 'cone'),
  BossDesign('GRAVE TITAN', ['quake', 'charge'], Color(0xFF6E7F6E), Color(0xFF231C1C), 'crown'),
  BossDesign('HOLLOW PRIEST', ['summon', 'regen'], Color(0xFFB8A9C9), Color(0xFF3C096C), 'cape'),
  BossDesign('RUST HULK', ['dash', 'shell'], Color(0xFF9C6644), Color(0xFF33311E), 'helmet'),
  BossDesign('FROST WIDOW', ['spit', 'dash'], Color(0xFFA9D6E5), Color(0xFF1B4965), 'horn'),
  BossDesign('THE ROT KING', ['summon', 'rage'], Color(0xFF90A955), Color(0xFF1F2A1F), 'crown'),
  BossDesign('VOID HERALD', ['shell', 'spit'], Color(0xFF9D8DF1), Color(0xFF10002B), 'cape'),
  BossDesign('LAST WITNESS', ['charge', 'quake', 'rage'], Color(0xFFE07A5F), Color(0xFF2B1B17), 'crown'),
];

BossDesign bossForArea(int area) => kBosses[area % kBosses.length];
