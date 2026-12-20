// Achievement definitions: long-run goals paid out once.

class Achievement {
  const Achievement({
    required this.name,
    required this.desc,
    required this.stat,
    required this.target,
    this.coins = 0,
    this.gems = 0,
  });
  final String name;
  final String desc;
  // Which profile stat it counts: kills, wins, level, bosses.
  final String stat;
  final int target;
  final int coins;
  final int gems;
}

const List<Achievement> kAchievements = [
  Achievement(name: 'FIRST BLOOD', desc: 'Win your first level', stat: 'wins', target: 1, coins: 50),
  Achievement(name: 'SLINGER', desc: 'Defeat 100 zombies', stat: 'kills', target: 100, gems: 5),
  Achievement(name: 'EXTERMINATOR', desc: 'Defeat 1000 zombies', stat: 'kills', target: 1000, gems: 15),
  Achievement(name: 'HORDE BREAKER', desc: 'Defeat 5000 zombies', stat: 'kills', target: 5000, gems: 30),
  Achievement(name: 'DEEP DIVER', desc: 'Reach level 25', stat: 'level', target: 25, coins: 300),
  Achievement(name: 'ABYSS WALKER', desc: 'Reach level 50', stat: 'level', target: 50, gems: 25),
  Achievement(name: 'BOSS HUNTER', desc: 'Defeat 10 bosses', stat: 'bosses', target: 10, gems: 10),
  Achievement(name: 'BOSS SLAYER', desc: 'Defeat 40 bosses', stat: 'bosses', target: 40, gems: 40),
];
