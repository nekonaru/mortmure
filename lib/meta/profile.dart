// Player profile: save data, upgrade tracks, currency and meta rewards.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/achievements.dart';
import '../data/levels.dart';
import '../data/world.dart';
import '../data/zombies.dart';

enum Track { weapon, wall, turret }

class Profile extends ChangeNotifier {
  static const _key = 'mortmure_save_v1';

  int coins = 0;
  int gems = 0;
  int level = 1;
  int bestLevel = 1;
  int weaponTrack = 0;
  int wallTrack = 0;
  int turretTrack = 0;
  int skin = 0;
  List<int> ownedSkins = [0];
  bool sound = true;
  bool music = true;
  bool haptics = true;
  bool tutorialDone = false;
  bool reminders = false;
  int dailyStreak = 0;
  String dailyLastDay = '';
  int wheelFreeAt = 0;
  int lastSeen = 0;
  int retry = 0;
  int doubler = 0;
  int vipUntil = 0;
  List<int> seenCards = [];
  bool introSeen = false;
  int totalKills = 0;
  int wins = 0;
  List<int> achievementsClaimed = [];
  /// Best star rating per level (1 to 3), kept across replays.
  Map<int, int> levelStars = {};
  /// Highest civil day ever seen, so moving the clock back cannot re-open
  /// the daily reward.
  int maxSeenDay = 0;

  SharedPreferences? _prefs;

  double get weaponDps => 12 * math.pow(1.115, weaponTrack).toDouble();
  double get wallMaxHp => 100 * math.pow(1.095, wallTrack).toDouble();
  double get turretDps => 5 * math.pow(1.115, turretTrack).toDouble();
  int get wallTier => wallTrack ~/ 10;

  // ---------- boss collection ----------
  bool bossDiscovered(int index) => bestLevel >= bossLevelForIndex(index);
  bool bossDefeated(int index) => bestLevel > bossLevelForIndex(index);
  int get bossesDiscovered =>
      List<int>.generate(kBosses.length, (i) => i).where(bossDiscovered).length;
  int get bossesDefeated =>
      List<int>.generate(kBosses.length, (i) => i).where(bossDefeated).length;
  Skin get skinData => kSkins[skin.clamp(0, kSkins.length - 1)];

  // ---------- achievements ----------
  /// Current value of the stat an achievement counts.
  int statValue(String stat) => switch (stat) {
    'kills' => totalKills,
    'wins' => wins,
    'level' => bestLevel,
    'bosses' => bossesDefeated,
    _ => 0,
  };

  bool achievementDone(int index) =>
      statValue(kAchievements[index].stat) >= kAchievements[index].target;

  bool achievementClaimed(int index) => achievementsClaimed.contains(index);

  bool achievementClaimable(int index) =>
      achievementDone(index) && !achievementClaimed(index);

  /// Claims an achievement once. Returns false when it is not ready.
  bool claimAchievement(int index) {
    if (index < 0 || index >= kAchievements.length) return false;
    if (!achievementClaimable(index)) return false;
    final a = kAchievements[index];
    achievementsClaimed.add(index);
    coins += a.coins;
    gems += a.gems;
    save();
    notifyListeners();
    return true;
  }

  int get achievementsClaimedCount => achievementsClaimed.length;

  // ---------- stars ----------
  int starsFor(int level) => levelStars[level] ?? 0;

  /// Keeps the best rating for a level and saves it.
  void recordStars(int level, int stars) {
    if (stars <= 0 || starsFor(level) >= stars) return;
    levelStars[level] = stars.clamp(1, 3);
    save();
    notifyListeners();
  }

  /// True when at least one achievement is done but not yet claimed,
  /// so the map can show a badge on the trophy.
  bool get hasClaimableAchievements {
    for (var i = 0; i < kAchievements.length; i++) {
      if (achievementClaimable(i)) return true;
    }
    return false;
  }

  int trackLevel(Track t) => switch (t) {
    Track.weapon => weaponTrack,
    Track.wall => wallTrack,
    Track.turret => turretTrack,
  };

  /// Expected coins from clearing a level once (kills only).
  static double killCoins(int level) {
    final spec = levelSpec(level);
    var totalWeight = 0;
    var coinSum = 0.0;
    for (final t in spec.types) {
      totalWeight += t[1];
      coinSum += kZombieCoins(t[0]) * t[1];
    }
    final avg = totalWeight == 0 ? 3.0 : coinSum / totalWeight;
    return avg * spec.count * spec.coinMul * (spec.boss ? 1.35 : 1);
  }

  static double kZombieCoins(int i) => kZombies[i % kZombies.length].coin;

  /// Applies a change, saves it and notifies the UI.
  void update(void Function() change) {
    change();
    save();
    notifyListeners();
  }

  /// Cost of the next level of an upgrade track.
  int upgradeCost(Track t) {
    final lvl = trackLevel(t) + 1;
    final income = killCoins(math.min(level, bestLevel) + lvl - 1);
    return math.max(8, (income * 0.5).round());
  }

  bool canBuy(Track t) => coins >= upgradeCost(t);

  bool buy(Track t) {
    final cost = upgradeCost(t);
    if (coins < cost) return false;
    coins -= cost;
    switch (t) {
      case Track.weapon:
        weaponTrack++;
      case Track.wall:
        wallTrack++;
      case Track.turret:
        turretTrack++;
    }
    save();
    notifyListeners();
    return true;
  }

  bool buySkin(int index) {
    final s = kSkins[index];
    if (ownedSkins.contains(index)) {
      skin = index;
      save();
      notifyListeners();
      return true;
    }
    if (s.priceGems > 0 && gems >= s.priceGems) {
      gems -= s.priceGems;
    } else if (s.priceCoins > 0 && coins >= s.priceCoins) {
      coins -= s.priceCoins;
    } else {
      return false;
    }
    ownedSkins.add(index);
    skin = index;
    save();
    notifyListeners();
    return true;
  }

  void grantCoins(int amount) {
    coins += amount;
    save();
    notifyListeners();
  }

  void grantGems(int amount) {
    gems += amount;
    save();
    notifyListeners();
  }

  void winLevel(int cleared, {required int kills}) {
    wins++;
    totalKills += kills;
    if (cleared >= level) level = cleared + 1;
    if (level > bestLevel) bestLevel = level;
    retry = 0;
    save();
    notifyListeners();
  }

  /// Uses up one coin doubler charge. Called once per attempt that earned
  /// anything (win, loss or quit), not only on wins.
  void consumeDoubler() {
    if (doubler <= 0) return;
    doubler--;
    save();
    notifyListeners();
  }

  void loseLevel({int kills = 0}) {
    retry++;
    // Zombies killed in a lost run still count toward lifetime stats
    // and achievements.
    totalKills += kills;
    save();
    notifyListeners();
  }

  bool get isVip => vipUntil > DateTime.now().millisecondsSinceEpoch;

  bool buyVip(int days, int gemCost) {
    if (gems < gemCost) return false;
    gems -= gemCost;
    final now = DateTime.now().millisecondsSinceEpoch;
    vipUntil = math.max(vipUntil, now) + days * 24 * 3600 * 1000;
    save();
    notifyListeners();
    return true;
  }

  // ---------- daily ----------
  static String todayKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  /// Monotonic civil day number. Ordering is what matters, not the exact
  /// day count, so year dominates.
  static int daySerial(DateTime d) => d.year * 400 + d.month * 31 + d.day;

  bool get dailyAvailable =>
      dailyLastDay != todayKey() && daySerial(DateTime.now()) >= maxSeenDay;

  /// Yesterday as a calendar date. Unlike subtracting 24 hours, this stays
  /// correct across daylight saving transitions.
  static String yesterdayKey(DateTime now) =>
      todayKey(DateTime(now.year, now.month, now.day - 1));

  /// Index of the next daily reward (0..6). The streak only continues when
  /// the last claim was today or yesterday, so the UI and the claim itself
  /// always agree.
  int get effectiveDailyStreak {
    final now = DateTime.now();
    if (dailyLastDay == todayKey(now) || dailyLastDay == yesterdayKey(now)) {
      return dailyStreak % 7;
    }
    return 0;
  }

  static const List<Map<String, int>> dailyRewards = [
    {'coins': 1},
    {'coins': 2},
    {'gems': 5},
    {'coins': 3},
    {'coins': 4},
    {'gems': 10},
    {'coins': 6, 'gems': 15},
  ];

  Map<String, int>? claimDaily() {
    if (!dailyAvailable) return null;
    final today = DateTime.now();
    // Same rule the UI displays: a broken streak restarts at day 1.
    dailyStreak = effectiveDailyStreak;
    final reward = dailyRewards[dailyStreak];
    dailyStreak = (dailyStreak + 1) % 7;
    dailyLastDay = todayKey(today);
    maxSeenDay = math.max(maxSeenDay, daySerial(today));
    final income = killCoins(level).clamp(10, 1e9).round();
    if (reward.containsKey('coins')) coins += income * reward['coins']!;
    if (reward.containsKey('gems')) gems += reward['gems']!;
    save();
    notifyListeners();
    return reward;
  }

  // ---------- lucky wheel ----------
  static const List<Map<String, Object>> wheelPrizes = [
    {'kind': 'coins', 'mult': 1, 'weight': 40, 'label': 'COINS'},
    {'kind': 'coins', 'mult': 2, 'weight': 25, 'label': 'COINS x2'},
    {'kind': 'gems', 'amount': 5, 'weight': 15, 'label': '5 GEMS'},
    {'kind': 'coins', 'mult': 3, 'weight': 12, 'label': 'COINS x3'},
    {'kind': 'doubler', 'amount': 3, 'weight': 8, 'label': '2x COINS x3'},
    {'kind': 'gems', 'amount': 10, 'weight': 6, 'label': '10 GEMS'},
    {'kind': 'gems', 'amount': 25, 'weight': 2, 'label': '25 GEMS'},
    {'kind': 'vip', 'amount': 1, 'weight': 2, 'label': 'VIP DAY'},
  ];

  /// Spins the wheel. [free] marks the natural free spin; only that one
  /// restarts the 4 hour cooldown, so paying gems never delays the next free
  /// spin.
  Map<String, Object> spinWheel({int? forcedIndex, bool free = false}) {
    final total = wheelPrizes.fold<int>(0, (s, p) => s + (p['weight'] as int));
    var r = math.Random().nextInt(total);
    Map<String, Object> picked = wheelPrizes.first;
    if (forcedIndex != null) {
      picked = wheelPrizes[forcedIndex % wheelPrizes.length];
    } else {
      for (final p in wheelPrizes) {
        r -= p['weight'] as int;
        if (r < 0) {
          picked = p;
          break;
        }
      }
    }
    if (picked['kind'] == 'coins') {
      final income = killCoins(level).round();
      coins += income * (picked['mult'] as int);
    } else if (picked['kind'] == 'doubler') {
      doubler += picked['amount'] as int;
    } else if (picked['kind'] == 'vip') {
      final now = DateTime.now().millisecondsSinceEpoch;
      vipUntil = math.max(vipUntil, now) + 24 * 3600 * 1000;
    } else {
      gems += picked['amount'] as int;
    }
    if (free) wheelFreeAt = DateTime.now().millisecondsSinceEpoch;
    save();
    notifyListeners();
    return picked;
  }

  // ---------- offline ----------
  static const int offlineMaxHours = 2;

  int offlineCoinsNow() {
    if (lastSeen == 0) return 0;
    final away = (DateTime.now().millisecondsSinceEpoch - lastSeen) ~/ 1000;
    if (away < 600) return 0;
    final hours = math.min(away / 3600, offlineMaxHours.toDouble());
    return (killCoins(level) * 0.35 * hours).round();
  }

  // ---------- persistence ----------
  /// Current save schema. Bump it when a field changes meaning; older saves
  /// are migrated in [applyJson] (missing fields simply keep defaults).
  static const int schemaVersion = 2;

  Map<String, Object?> toJson() => {
    'schema': schemaVersion,
    'coins': coins,
    'gems': gems,
    'level': level,
    'bestLevel': bestLevel,
    'weaponTrack': weaponTrack,
    'wallTrack': wallTrack,
    'turretTrack': turretTrack,
    'skin': skin,
    'ownedSkins': ownedSkins,
    'sound': sound,
    'music': music,
    'haptics': haptics,
    'tutorialDone': tutorialDone,
    'reminders': reminders,
    'dailyStreak': dailyStreak,
    'dailyLastDay': dailyLastDay,
    'wheelFreeAt': wheelFreeAt,
    'lastSeen': lastSeen,
    'retry': retry,
    'doubler': doubler,
    'vipUntil': vipUntil,
    'seenCards': seenCards,
    'introSeen': introSeen,
    'totalKills': totalKills,
    'wins': wins,
    'achievementsClaimed': achievementsClaimed,
    'levelStars': levelStars.map((k, v) => MapEntry('$k', v)),
    'maxSeenDay': maxSeenDay,
  };

  void applyJson(Map<String, Object?> j) {
    int nonNegative(Object? v) => ((v as num?)?.toInt() ?? 0).clamp(0, 1 << 52);
    // Parse everything first: a bad field throws before anything is applied,
    // so a corrupt save can never leave half state that later overwrites it.
    final nCoins = nonNegative(j['coins']);
    final nGems = nonNegative(j['gems']);
    final nLevel = nonNegative(j['level']).clamp(1, 1 << 30).toInt();
    final nBestLevel = nonNegative(j['bestLevel']).clamp(1, 1 << 30).toInt();
    final nWeaponTrack = nonNegative(j['weaponTrack']);
    final nWallTrack = nonNegative(j['wallTrack']);
    final nTurretTrack = nonNegative(j['turretTrack']);
    var nSkin = nonNegative(j['skin']);
    var nOwnedSkins = ((j['ownedSkins'] as List?) ?? [0])
        .map((e) => ((e as num).toInt()).clamp(0, kSkins.length - 1).toInt())
        .toList();
    if (nOwnedSkins.isEmpty) nOwnedSkins = [0];
    final nSound = j['sound'] as bool? ?? true;
    final nMusic = j['music'] as bool? ?? true;
    final nHaptics = j['haptics'] as bool? ?? true;
    final nTutorialDone = j['tutorialDone'] as bool? ?? false;
    final nReminders = j['reminders'] as bool? ?? false;
    final nDailyStreak = nonNegative(j['dailyStreak']);
    final nDailyLastDay = j['dailyLastDay'] as String? ?? '';
    final nWheelFreeAt = nonNegative(j['wheelFreeAt']);
    final nLastSeen = nonNegative(j['lastSeen']);
    final nRetry = nonNegative(j['retry']);
    final nDoubler = nonNegative(j['doubler']);
    final nVipUntil = nonNegative(j['vipUntil']);
    final nSeenCards = ((j['seenCards'] as List?) ?? [])
        .map((e) => (e as num).toInt())
        .toList();
    final nIntroSeen = j['introSeen'] as bool? ?? false;
    final nTotalKills = nonNegative(j['totalKills']);
    final nWins = nonNegative(j['wins']);
    final nMaxSeenDay = nonNegative(j['maxSeenDay']);
    // Unknown indexes are dropped, never clamped: a clamp would mark the
    // last achievement as claimed by mistake.
    final nAchievements = ((j['achievementsClaimed'] as List?) ?? [])
        .map((e) => (e as num).toInt())
        .where((i) => i >= 0 && i < kAchievements.length)
        .toSet()
        .toList();
    // Schema 2: stars are a new field, so an older save simply has none.
    final nLevelStars = <int, int>{};
    ((j['levelStars'] as Map?) ?? {}).forEach((k, v) {
      final level = int.tryParse('$k');
      if (level == null || level <= 0 || v is! num) return;
      final stars = v.toInt().clamp(1, 3);
      nLevelStars[level] = stars;
    });
    if (nSkin >= kSkins.length || !nOwnedSkins.contains(nSkin)) {
      nSkin = nOwnedSkins.first;
    }

    // Commit only after every field parsed successfully.
    coins = nCoins;
    gems = nGems;
    level = nLevel;
    bestLevel = nBestLevel;
    weaponTrack = nWeaponTrack;
    wallTrack = nWallTrack;
    turretTrack = nTurretTrack;
    skin = nSkin;
    ownedSkins = nOwnedSkins;
    sound = nSound;
    music = nMusic;
    haptics = nHaptics;
    tutorialDone = nTutorialDone;
    reminders = nReminders;
    dailyStreak = nDailyStreak;
    dailyLastDay = nDailyLastDay;
    wheelFreeAt = nWheelFreeAt;
    lastSeen = nLastSeen;
    retry = nRetry;
    doubler = nDoubler;
    vipUntil = nVipUntil;
    seenCards = nSeenCards;
    introSeen = nIntroSeen;
    totalKills = nTotalKills;
    wins = nWins;
    maxSeenDay = nMaxSeenDay;
    achievementsClaimed = nAchievements;
    levelStars = nLevelStars;
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_key);
    if (raw != null) {
      try {
        applyJson(jsonDecode(raw) as Map<String, Object?>);
        // Keep the last good save so a later corruption can be recovered.
        _prefs?.setString('${_key}_bak', raw);
      } catch (_) {
        // A broken save should never block the app: start fresh, but keep
        // the raw string for recovery instead of overwriting it forever.
        _prefs?.setString('${_key}_corrupt', raw);
      }
    }
    // A clock rolled forward can leave future timestamps that would lock
    // the wheel (and offline math) for a long time: pull them back to now.
    final now = DateTime.now().millisecondsSinceEpoch;
    if (wheelFreeAt > now) wheelFreeAt = now;
    if (lastSeen > now) lastSeen = now;
    // Re-claiming the daily reward by moving the clock back is a single
    // player exploit, but a monotonic day marker costs nothing.
    maxSeenDay = math.max(maxSeenDay, daySerial(DateTime.now()));
    notifyListeners();
  }

  void save() {
    lastSeen = DateTime.now().millisecondsSinceEpoch;
    _prefs?.setString(_key, jsonEncode(toJson()));
  }

  void stampSeen() {
    lastSeen = DateTime.now().millisecondsSinceEpoch;
    save();
  }

  Future<void> reset() async {
    coins = 0;
    gems = 0;
    level = 1;
    bestLevel = 1;
    weaponTrack = 0;
    wallTrack = 0;
    turretTrack = 0;
    skin = 0;
    ownedSkins = [0];
    reminders = false;
    dailyStreak = 0;
    dailyLastDay = '';
    wheelFreeAt = 0;
    retry = 0;
    doubler = 0;
    vipUntil = 0;
    seenCards = [];
    introSeen = false;
    tutorialDone = false;
    lastSeen = 0;
    totalKills = 0;
    wins = 0;
    achievementsClaimed = [];
    levelStars = {};
    maxSeenDay = 0;
    await _prefs?.remove(_key);
    notifyListeners();
  }
}
