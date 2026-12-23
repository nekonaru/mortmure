// Main map screen: level path, upgrades and currency HUD.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/sound.dart';
import '../data/levels.dart';
import '../data/weapons.dart';
import '../data/world.dart';
import '../game/battle_view.dart';
import '../meta/notifications.dart';
import '../meta/profile.dart';
import 'sheets.dart';
import 'widgets.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.profile});
  final Profile profile;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with WidgetsBindingObserver {
  bool _offlineShown = false;

  Profile get p => widget.profile;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncMusic();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.i.onRoute = _handleReminderRoute;
      final route = NotificationService.i.pendingRoute;
      NotificationService.i.pendingRoute = null;
      if (route == 'daily' || route == 'wheel') {
        _handleReminderRoute(route!);
      } else {
        _checkOffline();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (NotificationService.i.onRoute == _handleReminderRoute) {
      NotificationService.i.onRoute = null;
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // A battle screen can be on top of the map: it owns the music and the
    // pause, so the map must not resync music or pop the offline dialog.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    // Coming back after hours in the background earns offline coins too,
    // not only a cold start. The pause handler already stamped lastSeen.
    _offlineShown = false;
    _checkOffline();
    _syncMusic();
  }

  // A tapped reminder opens the screen it talks about.
  void _handleReminderRoute(String route) {
    if (!mounted) return;
    switch (route) {
      case 'daily':
        showDaily(context, p);
      case 'wheel':
        showWheel(context, p);
      default:
        break;
    }
  }

  // Menu music follows the current area theme. Called on entry and again
  // when returning from battle, where battle or boss music took over.
  void _syncMusic() {
    Sound.i.music('menu_${levelSpec(p.level).area % 8}');
  }

  void _checkOffline() {
    if (_offlineShown) return;
    _offlineShown = true;
    final coins = p.offlineCoinsNow();
    if (coins > 0) {
      showDialog<void>(
        context: context,
        // Dismissing by accident used to lose the whole reward: the only
        // way out is CLAIM, which grants it.
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: kPanel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bedtime, color: kGem, size: 40),
                  const SizedBox(height: 8),
                  const Text(
                    'WELCOME BACK',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'The horde kept coming while you were away.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ChunkyButton(
                    label: 'CLAIM $coins COINS',
                    color: kGold,
                    onTap: () {
                      Sound.i.play('coin');
                      p.grantCoins(coins);
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
  }

  void _play({int? level}) {
    final targetLevel = level ?? p.level;
    p.tutorialDone = true;
    p.save();
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => BattleScreen(
              profile: p,
              level: targetLevel,
              onExit: () => Navigator.of(context).pop(),
            ),
          ),
        )
        .then((_) {
          // Battle music must hand back to the menu track for the (possibly
          // new) area when the player returns to the map.
          if (mounted) _syncMusic();
        });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) {
        final theme = themeForArea(levelSpec(p.level).area);
        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [theme.skyTop, theme.skyBottom, kBg],
                stops: const [0, 0.45, 1],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _topBar(theme),
                  _areaBanner(),
                  Expanded(child: _levelPath(theme)),
                  _upgradeBar(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _topBar(AreaTheme theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          Text(
            'MORTMURE',
            style: TextStyle(
              fontFamily: 'Luckiest',
              color: Colors.white,
              fontSize: 22,
              letterSpacing: 2,
              shadows: [
                Shadow(
                  color: theme.accent.withValues(alpha: 0.8),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          const Spacer(),
          CurrencyChip(
            icon: Icons.monetization_on,
            value: p.coins,
            color: kGold,
          ),
          const SizedBox(width: 6),
          CurrencyChip(icon: Icons.diamond, value: p.gems, color: kGem),
          const SizedBox(width: 6),
          Stack(
            clipBehavior: Clip.none,
            children: [
              _roundBtn(
                Icons.emoji_events,
                () => showAchievements(context, p),
                label: 'Achievements',
              ),
              if (p.hasClaimableAchievements)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    key: const ValueKey('achievementBadge'),
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: kRed,
                      shape: BoxShape.circle,
                      border: Border.all(color: kBg, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
          _roundBtn(
            Icons.settings,
            () => showSettings(context, p),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap, {required String label}) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: kPanel2,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24),
          ),
          child: Icon(icon, color: Colors.white70, size: 18),
        ),
      ),
    );
  }

  Widget _areaBanner() {
    final spec = levelSpec(p.level);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Text(
            'AREA ${spec.area + 1}  ${spec.theme.name}',
            style: TextStyle(
              color: spec.theme.accent,
              fontWeight: FontWeight.w900,
              fontSize: 11,
              letterSpacing: 1.5,
            ),
          ),
          const Spacer(),
          Text(
            'LV ${p.level}',
            style: const TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _levelPath(AreaTheme theme) {
    final start = math.max(1, p.level - 6);
    final end = p.level + 30;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      itemCount: end - start + 1,
      itemBuilder: (context, i) {
        final lvl = start + i;
        final current = lvl == p.level;
        final done = lvl < p.level;
        final locked = lvl > p.level;
        final boss = lvl % 10 == 0;
        final side = i.isEven ? -1.0 : 1.0;
        final offset = side * (i % 3) * 28;
        return SizedBox(
          height: boss ? 92 : 66,
          // Shift the whole row (node and PLAY together) so the zigzag
          // never slides the node under the PLAY button.
          child: Transform.translate(
            offset: Offset(offset, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: current
                      ? _play
                      : (done
                            ? () => _play(level: lvl)
                            : () => ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Clear the levels before it first.',
                                  ),
                                  duration: Duration(seconds: 1),
                                ),
                              )),
                  child: Container(
                    width: boss ? 64 : 46,
                    height: boss ? 64 : 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: done
                          ? kGreen.withValues(alpha: 0.25)
                          : current
                          ? theme.accent
                          : kPanel2.withValues(alpha: locked ? 0.5 : 0.9),
                      border: Border.all(
                        color: done
                            ? kGreen
                            : (current
                                  ? Colors.white
                                  : (boss ? kRed : Colors.white24)),
                        width: current ? 3 : 2,
                      ),
                      boxShadow: current
                          ? [
                              BoxShadow(
                                color: theme.accent.withValues(alpha: 0.7),
                                blurRadius: 16,
                              ),
                            ]
                          : null,
                    ),
                    child: Center(
                      child: done && p.starsFor(lvl) > 0
                          ? _starsRow(p.starsFor(lvl), boss ? 16 : 13)
                          : done
                          ? const Icon(Icons.check, color: kGreen, size: 22)
                          : boss
                          ? const Icon(
                              Icons.warning_rounded,
                              color: kRed,
                              size: 26,
                            )
                          : Text(
                              '$lvl',
                              style: TextStyle(
                                color: locked ? Colors.white38 : Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                    ),
                  ),
                ),
                if (current)
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: GestureDetector(
                      onTap: _play,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: kGreen,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: kGreen.withValues(alpha: 0.5),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: const Text(
                          'PLAY',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _starsRow(int stars, double size) {
    return Semantics(
      label: '$stars star${stars == 1 ? '' : 's'}',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Icon(
                Icons.star_rounded,
                size: size,
                color: i < stars ? kGold : Colors.white24,
              ),
          ],
        ),
      ),
    );
  }

  Widget _upgradeBar() {
    final weapon = weaponForArea(levelSpec(p.level).area);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _toolBtn(Icons.storefront, 'STORE', () => showStore(context, p)),
              _toolBtn(Icons.casino, 'WHEEL', () => showWheel(context, p)),
              _toolBtn(
                Icons.card_giftcard,
                'DAILY',
                () => showDaily(context, p),
              ),
              _toolBtn(Icons.person, 'SKINS', () => showSkins(context, p)),
              _toolBtn(
                Icons.warning_rounded,
                'BOSSES',
                () => showBossCollection(context, p),
              ),
              _toolBtn(Icons.menu_book, 'LORE', () => showLore(context, p)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _upgrade(
                  Track.weapon,
                  weapon.name,
                  Icons.gps_fixed,
                  kRed,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _upgrade(Track.wall, 'WALL', Icons.shield, kBlue),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _upgrade(Track.turret, 'TURRET', Icons.adjust, kPurple),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _toolBtn(IconData icon, String label, VoidCallback onTap) {
    // One merged semantic node per button: the visible caption is the
    // screen reader label, and the decorative icon stays silent.
    return Semantics(
      button: true,
      label: _toolLabel(label),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 44,
              height: 40,
              decoration: BoxDecoration(
                color: kPanel2,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Icon(icon, color: Colors.white70, size: 20),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _toolLabel(String label) => switch (label) {
    'STORE' => 'Store',
    'WHEEL' => 'Lucky wheel',
    'DAILY' => 'Daily reward',
    'SKINS' => 'Skins',
    'BOSSES' => 'Boss collection',
    'LORE' => 'Lore',
    _ => label,
  };

  Widget _upgrade(Track track, String name, IconData icon, Color color) {
    final level = p.trackLevel(track);
    final cost = p.upgradeCost(track);
    final can = p.coins >= cost;
    return GestureDetector(
      onTap: () {
        if (p.buy(track)) {
          Sound.i.play('buy');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$name UPGRADED'),
              duration: const Duration(milliseconds: 700),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Not enough coins'),
              duration: Duration(milliseconds: 900),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: can ? kPanel2 : kPanel2.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: can ? color.withValues(alpha: 0.7) : Colors.white12,
          ),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: can ? color : Colors.white30, size: 14),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: can ? Colors.white : Colors.white38,
                      fontWeight: FontWeight.w900,
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'LV $level',
              style: TextStyle(
                color: Colors.white.withValues(alpha: can ? 0.6 : 0.3),
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.monetization_on,
                  size: 11,
                  color: can ? kGold : Colors.white30,
                ),
                const SizedBox(width: 2),
                Text(
                  '$cost',
                  style: TextStyle(
                    color: can ? kGold : Colors.white30,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
