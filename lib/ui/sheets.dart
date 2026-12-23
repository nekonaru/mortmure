// Modal sheets: store, lucky wheel, daily rewards, skins, lore and settings.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../data/levels.dart';
import '../data/weapons.dart';
import '../data/world.dart';
import '../audio/sound.dart';
import '../data/achievements.dart';
import '../data/zombies.dart';
import '../game/art.dart';
import '../game/battle.dart';
import '../meta/notifications.dart';
import '../meta/profile.dart';
import 'widgets.dart';

const int kWheelCost = 5;
const Duration kWheelCooldown = Duration(hours: 4);

/// Final wheel rotation (at least three turns from [from]) so prize
/// [index] lands under the pointer at the top. Segment i is drawn from
/// i/n*2pi, so its middle ends at mid + angle; the pointer is at -pi/2.
double wheelTargetAngle(double from, int index) {
  final n = Profile.wheelPrizes.length;
  final mid = (index + 0.5) / n * math.pi * 2;
  final target = -math.pi / 2 - mid;
  final delta = (target - from) % (math.pi * 2);
  return from + math.pi * 6 + delta;
}

bool wheelReady(Profile p) =>
    DateTime.now().millisecondsSinceEpoch - p.wheelFreeAt >
    kWheelCooldown.inMilliseconds;

void showStore(BuildContext context, Profile p) {
  _show(context, (_) => _StoreSheet(p: p));
}

void showWheel(BuildContext context, Profile p) {
  _show(context, (_) => _WheelSheet(p: p));
}

void showDaily(BuildContext context, Profile p) {
  _show(context, (_) => _DailySheet(p: p));
}

void showSkins(BuildContext context, Profile p) {
  _show(context, (_) => _SkinsSheet(p: p));
}

void showSettings(BuildContext context, Profile p) {
  _show(context, (_) => _SettingsSheet(p: p));
}

void showLore(BuildContext context, Profile p) {
  _show(context, (_) => _LoreSheet(p: p));
}

void showBossCollection(BuildContext context, Profile p) {
  _show(context, (_) => _BossCollectionSheet(p: p));
}

void showAchievements(BuildContext context, Profile p) {
  _show(context, (_) => _AchievementsSheet(p: p));
}

void _show(BuildContext context, Widget Function(BuildContext) builder) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: builder,
  );
}

class _SheetBase extends StatelessWidget {
  const _SheetBase({
    required this.title,
    required this.color,
    required this.child,
  });
  final String title;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 60, 10, 10),
      decoration: BoxDecoration(
        color: kPanel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
      ),
      child: SafeArea(
        top: false,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                child: Row(
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- store ----------
class _StoreSheet extends StatefulWidget {
  const _StoreSheet({required this.p});
  final Profile p;

  @override
  State<_StoreSheet> createState() => _StoreSheetState();
}

class _StoreSheetState extends State<_StoreSheet> {
  Profile get p => widget.p;
  String? _notice;
  Timer? _noticeTimer;

  // A SnackBar would be hidden behind the bottom sheet, so say it inline.
  void _showNotice(String text) {
    setState(() => _notice = text);
    _noticeTimer?.cancel();
    _noticeTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coinPacks = [
      ('POUCH', 10, 2),
      ('BAG', 25, 6),
      ('CHEST', 60, 16),
      ('VAULT', 150, 45),
    ];
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) => _SheetBase(
        title: 'STORE',
        color: kGold,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CurrencyChip(
                  icon: Icons.monetization_on,
                  value: p.coins,
                  color: kGold,
                ),
                const SizedBox(width: 8),
                CurrencyChip(icon: Icons.diamond, value: p.gems, color: kGem),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'COINS FOR GEMS',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w800,
                fontSize: 11,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 6),
            if (_notice != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  _notice!,
                  style: const TextStyle(
                    color: kRed,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            Row(
              children: [
                for (final pack in coinPacks) ...[
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (p.gems >= pack.$2) {
                          p.grantGems(-pack.$2);
                          final coins = (Profile.killCoins(p.level) * pack.$3)
                              .round();
                          Sound.i.play('coin');
                          p.grantCoins(coins);
                        } else {
                          _showNotice('Not enough gems');
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: p.gems >= pack.$2
                              ? kPanel2
                              : kPanel2.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: p.gems >= pack.$2
                                ? kGem.withValues(alpha: 0.6)
                                : Colors.white12,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.monetization_on,
                              color: p.gems >= pack.$2 ? kGold : Colors.white30,
                              size: 22,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              pack.$1,
                              style: TextStyle(
                                color: p.gems >= pack.$2
                                    ? Colors.white
                                    : Colors.white38,
                                fontWeight: FontWeight.w900,
                                fontSize: 9,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.diamond,
                                  size: 10,
                                  color: p.gems >= pack.$2
                                      ? kGem
                                      : Colors.white30,
                                ),
                                Text(
                                  ' ${pack.$2}',
                                  style: TextStyle(
                                    color: p.gems >= pack.$2
                                        ? kGem
                                        : Colors.white30,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            ChunkyButton(
              label: p.isVip ? 'VIP PASS ACTIVE' : 'VIP PASS 7 DAYS - 150 GEMS',
              color: kGold,
              enabled: !p.isVip && p.gems >= 150,
              onTap: () => p.buyVip(7, 150),
            ),
            const SizedBox(height: 4),
            const Text(
              'VIP: +50% coins from every zombie. Real subscriptions need a store account, so this build sells it for gems.',
              style: TextStyle(color: Colors.white38, fontSize: 9),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kPanel2,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.white38, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gem purchases are not connected in this build. Earn gems from the wheel, daily reward and achievements.',
                      style: TextStyle(color: Colors.white38, fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- wheel ----------
class _WheelSheet extends StatefulWidget {
  const _WheelSheet({required this.p});
  final Profile p;
  @override
  State<_WheelSheet> createState() => _WheelSheetState();
}

class _WheelSheetState extends State<_WheelSheet>
    with SingleTickerProviderStateMixin {
  bool spinning = false;
  String? result;
  double angle = 0;
  double _from = 0;
  double _to = 0;
  String _prizeLabel = '';
  late final AnimationController _spinCtl;

  Profile get p => widget.p;

  @override
  void initState() {
    super.initState();
    _spinCtl =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 1600),
          )
          ..addListener(() {
            final f = Curves.easeOutCubic.transform(_spinCtl.value);
            setState(() => angle = _from + (_to - _from) * f);
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              setState(() {
                spinning = false;
                result = _prizeLabel;
              });
            }
          });
  }

  @override
  void dispose() {
    _spinCtl.dispose();
    super.dispose();
  }

  void _spin({
    bool ignoreCooldown = false,
    int? forced,
    int gemCost = kWheelCost,
  }) {
    if (spinning) return;
    final free = wheelReady(p) && !ignoreCooldown && forced == null;
    if (!free) {
      if (p.gems < gemCost) return;
      p.grantGems(-gemCost);
    }
    final prize = p.spinWheel(forcedIndex: forced, free: free);
    _prizeLabel = prize['label'] as String;
    _from = angle;
    _to = wheelTargetAngle(_from, Profile.wheelPrizes.indexOf(prize));
    setState(() {
      spinning = true;
      result = null;
    });
    // The controller is disposed with the sheet, so closing it mid-spin
    // is safe by construction.
    _spinCtl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final free = wheelReady(p);
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) => _SheetBase(
        title: 'LUCKY WHEEL',
        color: kPurple,
        child: Column(
          children: [
            SizedBox(
              height: 190,
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: angle,
                      child: CustomPaint(
                        size: const Size(180, 180),
                        painter: _WheelPainter(p),
                      ),
                    ),
                    // The pointer must not rotate with the wheel.
                    Positioned(
                      top: 0,
                      child: CustomPaint(
                        size: const Size(16, 22),
                        painter: _WheelPointerPainter(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (result != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'YOU WON $result',
                  style: const TextStyle(
                    color: kGold,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            ChunkyButton(
              label: spinning
                  ? 'SPINNING...'
                  : free
                  ? 'FREE SPIN'
                  : 'SPIN - $kWheelCost GEMS',
              color: kPurple,
              enabled: !spinning && (free || p.gems >= kWheelCost),
              onTap: _spin,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                // The rewarded ad is a placeholder, so it must never ship:
                // it would hand out unlimited spins (and 25 gem drops).
                if (kDebugMode) ...[
                  Expanded(
                    child: ChunkyButton(
                      label: 'AD +1 SPIN',
                      color: kGreen,
                      height: 38,
                      fontSize: 12,
                      enabled: !spinning,
                      onTap: () => _fakeAd(
                        () => _spin(ignoreCooldown: true, gemCost: 0),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: ChunkyButton(
                    label: 'GOLDEN 10 GEMS',
                    color: kGold,
                    height: 38,
                    fontSize: 12,
                    enabled: !spinning && p.gems >= 10,
                    onTap: () => _spin(forced: 3, gemCost: 10),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              free
                  ? 'One free spin every 4 hours.'
                  : 'Next free spin in ${_cooldownText(p)}.',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  String _cooldownText(Profile p) {
    final left =
        kWheelCooldown.inMilliseconds -
        (DateTime.now().millisecondsSinceEpoch - p.wheelFreeAt);
    if (left <= 0) return 'now';
    final m = (left / 60000).ceil();
    return m >= 60 ? '${(m / 60).ceil()}h' : '${m}m';
  }

  void _fakeAd(VoidCallback onReward) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kPanel,
        title: const Text(
          'REWARDED AD',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Ads are not connected in this build, so the reward is granted directly. Connect AdMob to show a real ad here.',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onReward();
            },
            child: const Text('CLAIM REWARD'),
          ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.p);
  final Profile p;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    const cols = [
      Color(0xFF7B2CBF),
      Color(0xFF3A0CA3),
      Color(0xFF9D4EDD),
      Color(0xFF240046),
      Color(0xFF5A189A),
      Color(0xFF10002B),
    ];
    final n = Profile.wheelPrizes.length;
    for (var i = 0; i < n; i++) {
      final a0 = i / n * math.pi * 2;
      final a1 = (i + 1) / n * math.pi * 2;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..arcTo(Rect.fromCircle(center: c, radius: r), a0, a1 - a0, false)
        ..close();
      canvas.drawPath(path, Paint()..color = cols[i % cols.length]);
      final mid = (a0 + a1) / 2;
      final label = Profile.wheelPrizes[i]['label'] as String;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(
        c.dx + math.cos(mid) * r * 0.62,
        c.dy + math.sin(mid) * r * 0.62,
      );
      canvas.rotate(mid + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(
      c,
      r + 3,
      Paint()
        ..color = kGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(c, 10, Paint()..color = kGold);
  }

  // The wheel face only depends on static prizes: rotation is a Transform,
  // so there is nothing to repaint.
  @override
  bool shouldRepaint(covariant _WheelPainter old) => false;
}

// Fixed pointer drawn above the wheel, outside its rotation.
class _WheelPointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pointer = Path()
      ..moveTo(size.width / 2 - 8, 0)
      ..lineTo(size.width / 2 + 8, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(pointer, Paint()..color = kGold);
  }

  @override
  bool shouldRepaint(covariant _WheelPointerPainter old) => false;
}

// ---------- daily ----------
class _DailySheet extends StatelessWidget {
  const _DailySheet({required this.p});
  final Profile p;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) {
        final available = p.dailyAvailable;
        return _SheetBase(
          title: 'DAILY REWARD',
          color: kGreen,
          child: Column(
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < Profile.dailyRewards.length; i++)
                    Container(
                      width: 90,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: i == p.effectiveDailyStreak && available
                            ? kGreen.withValues(alpha: 0.2)
                            : kPanel2,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: i == p.effectiveDailyStreak && available
                              ? kGreen
                              : Colors.white12,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'DAY ${i + 1}',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (Profile.dailyRewards[i].containsKey('coins'))
                            Text(
                              'x${Profile.dailyRewards[i]['coins']}',
                              style: const TextStyle(
                                color: kGold,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          if (Profile.dailyRewards[i].containsKey('gems'))
                            Text(
                              '${Profile.dailyRewards[i]['gems']} GEMS',
                              style: const TextStyle(
                                color: kGem,
                                fontWeight: FontWeight.w900,
                                fontSize: 10,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            Profile.dailyRewards[i].containsKey('coins')
                                ? 'INCOME'
                                : '',
                            style: const TextStyle(
                              color: Colors.white24,
                              fontSize: 7,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              ChunkyButton(
                label: available
                    ? 'CLAIM DAY ${p.effectiveDailyStreak + 1}'
                    : 'COME BACK TOMORROW',
                color: kGreen,
                enabled: available,
                onTap: () {
                  if (p.claimDaily() != null && context.mounted) {
                    Sound.i.play('coin');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Daily reward claimed')),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------- skins ----------
class _SkinsSheet extends StatefulWidget {
  const _SkinsSheet({required this.p});
  final Profile p;

  @override
  State<_SkinsSheet> createState() => _SkinsSheetState();
}

class _SkinsSheetState extends State<_SkinsSheet> {
  Profile get p => widget.p;
  String? _notice;
  Timer? _noticeTimer;

  // A SnackBar would be hidden behind the bottom sheet, so say it inline.
  void _showNotice(String text) {
    setState(() => _notice = text);
    _noticeTimer?.cancel();
    _noticeTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) => _SheetBase(
        title: 'SOLDIER SKINS',
        color: kBlue,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_notice != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _notice!,
                  style: const TextStyle(
                    color: kRed,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < kSkins.length; i++)
                  GestureDetector(
                    onTap: () {
                      if (p.buySkin(i)) {
                        Sound.i.play('buy');
                      } else {
                        _showNotice('Not enough coins or gems');
                      }
                    },
                    child: Container(
                      width: 96,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: p.skin == i
                            ? kBlue.withValues(alpha: 0.2)
                            : kPanel2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: p.skin == i ? kBlue : Colors.white12,
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 34,
                            height: 46,
                            decoration: BoxDecoration(
                              color: kSkins[i].body,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: kSkins[i].aura
                                  ? [
                                      BoxShadow(
                                        color: kSkins[i].trim,
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Icon(
                              Icons.person,
                              color: kSkins[i].trim,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            kSkins[i].name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (p.ownedSkins.contains(i))
                            Text(
                              p.skin == i ? 'EQUIPPED' : 'TAP TO WEAR',
                              style: const TextStyle(
                                color: kGreen,
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          else
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: kSkins[i].priceGems > 0
                                  ? [
                                      const Icon(
                                        Icons.diamond,
                                        size: 10,
                                        color: kGem,
                                      ),
                                      Text(
                                        ' ${kSkins[i].priceGems}',
                                        style: const TextStyle(
                                          color: kGem,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ]
                                  : [
                                      const Icon(
                                        Icons.monetization_on,
                                        size: 10,
                                        color: kGold,
                                      ),
                                      Text(
                                        ' ${kSkins[i].priceCoins}',
                                        style: const TextStyle(
                                          color: kGold,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                            ),
                        ],
                      ),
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

// ---------- achievements ----------
class _AchievementsSheet extends StatelessWidget {
  const _AchievementsSheet({required this.p});
  final Profile p;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) => _SheetBase(
        title: 'ACHIEVEMENTS',
        color: kGold,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${p.achievementsClaimedCount} of ${kAchievements.length} claimed',
              style: const TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < kAchievements.length; i++) _row(i),
          ],
        ),
      ),
    );
  }

  Widget _row(int i) {
    final a = kAchievements[i];
    final value = p.statValue(a.stat).clamp(0, a.target);
    final claimed = p.achievementClaimed(i);
    final claimable = p.achievementClaimable(i);
    final color = claimed ? kGreen : (claimable ? kGold : Colors.white38);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kPanel2.withValues(alpha: claimed ? 0.55 : 1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: claimed
              ? kGreen.withValues(alpha: 0.5)
              : (claimable ? kGold : Colors.white12),
        ),
      ),
      child: Row(
        children: [
          Icon(
            claimed ? Icons.verified : Icons.emoji_events,
            color: color,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.name,
                  style: TextStyle(
                    color: claimed ? Colors.white70 : Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  a.desc,
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: a.target == 0 ? 1 : value / a.target,
                    minHeight: 5,
                    backgroundColor: const Color(0x55222233),
                    valueColor: AlwaysStoppedAnimation(
                      color == Colors.white38 ? const Color(0xFF9D4EDD) : color,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$value / ${a.target}',
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (claimed)
            const Text(
              'DONE',
              style: TextStyle(
                color: kGreen,
                fontWeight: FontWeight.w900,
                fontSize: 10,
              ),
            )
          else if (claimable)
            SizedBox(
              width: 92,
              child: ChunkyButton(
                label: 'CLAIM',
                color: kGold,
                height: 34,
                fontSize: 11,
                onTap: () {
                  if (p.claimAchievement(i)) Sound.i.play('coin');
                },
              ),
            )
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (a.coins > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.monetization_on, size: 12, color: kGold),
                      Text(
                        ' ${a.coins}',
                        style: const TextStyle(
                          color: kGold,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                if (a.gems > 0)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.diamond, size: 12, color: kGem),
                      Text(
                        ' ${a.gems}',
                        style: const TextStyle(
                          color: kGem,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

// ---------- boss collection ----------
class _BossCollectionSheet extends StatelessWidget {
  const _BossCollectionSheet({required this.p});
  final Profile p;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) => _SheetBase(
        title: 'BOSS COLLECTION',
        color: kRed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CurrencyChip(
                  icon: Icons.warning_rounded,
                  value: p.bossesDiscovered,
                  color: kRed,
                ),
                const SizedBox(width: 6),
                Text(
                  'discovered of ${kBosses.length}',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 10),
                CurrencyChip(
                  icon: Icons.check_circle,
                  value: p.bossesDefeated,
                  color: kGreen,
                ),
                const SizedBox(width: 6),
                Text(
                  'defeated',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'A boss is revealed when you reach its finale level. Beat it to mark it defeated and study every move below.',
              style: TextStyle(color: Colors.white38, fontSize: 10),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < kBosses.length; i++) _bossCard(i),
          ],
        ),
      ),
    );
  }

  Widget _bossCard(int index) {
    final design = kBosses[index];
    final discovered = p.bossDiscovered(index);
    final defeated = p.bossDefeated(index);
    final level = bossLevelForIndex(index);
    final status = defeated
        ? 'DEFEATED'
        : discovered
        ? 'FINALE LV $level'
        : 'LOCKED - LV $level';
    final statusColor = defeated
        ? kGreen
        : (discovered ? kGold : Colors.white38);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kPanel2.withValues(alpha: discovered ? 1 : 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: defeated
              ? kGreen.withValues(alpha: 0.55)
              : (discovered ? kRed.withValues(alpha: 0.55) : Colors.white10),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: discovered
                      ? design.cloth.withValues(alpha: 0.35)
                      : const Color(0xFF101018),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: discovered
                        ? design.skin.withValues(alpha: 0.6)
                        : Colors.white12,
                  ),
                ),
                child: CustomPaint(
                  painter: _BossPortraitPainter(
                    index,
                    design,
                    discovered: discovered,
                  ),
                ),
              ),
              if (!discovered)
                const Positioned(
                  right: 4,
                  bottom: 4,
                  child: Icon(Icons.lock, color: Colors.white54, size: 16),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  discovered ? design.name : '???',
                  style: TextStyle(
                    color: discovered ? Colors.white : Colors.white38,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$status  -  ${themeForArea(index).name}  -  AREA ${index + 1}',
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                if (!discovered)
                  Text(
                    'Clear level $level to reveal this boss.',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  )
                else ...[
                  for (final moveId in design.moves) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: kRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: '${bossMoveById(moveId).name}  ',
                                  style: const TextStyle(
                                    color: kGold,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11,
                                  ),
                                ),
                                TextSpan(
                                  text: bossMoveById(moveId).tip,
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BossPortraitPainter extends CustomPainter {
  _BossPortraitPainter(this.index, this.design, {required this.discovered});
  final int index;
  final BossDesign design;
  final bool discovered;

  @override
  void paint(Canvas canvas, Size size) {
    final zombie = Zombie(
      typeIndex: -1,
      x: size.width / 2,
      y: size.height - 6,
      hp: 1,
      maxHp: 1,
      speed: 0,
      dps: 0,
      coin: 0,
      r: 17,
      isBoss: true,
      bossStyle: index,
      bossName: design.name,
      moves: design.moves,
      skin: discovered ? design.skin : const Color(0xFF3A3A4A),
      cloth: discovered ? design.cloth : const Color(0xFF22222E),
      acc: discovered ? design.acc : 'none',
    );
    drawZombie(canvas, zombie, 0.85, 0, wallY: size.height * 3);
  }

  @override
  bool shouldRepaint(covariant _BossPortraitPainter old) =>
      old.index != index || old.discovered != discovered;
}

// ---------- lore ----------
class _LoreSheet extends StatelessWidget {
  const _LoreSheet({required this.p});
  final Profile p;

  @override
  Widget build(BuildContext context) {
    final area = levelSpec(p.level).area;
    return _SheetBase(
      title: 'THE HORDE FILE',
      color: kRed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ZOMBIES MET',
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w800,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              // kZombies is not ordered by `from`, so check each entry
              // itself instead of comparing its index to a count.
              for (var i = 0; i < kZombies.length; i++)
                Builder(
                  builder: (context) {
                    final met = kZombies[i].from <= area + 1;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: met ? kPanel2 : kPanel2.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: met
                              ? kRed.withValues(alpha: 0.5)
                              : Colors.white10,
                        ),
                      ),
                      child: Text(
                        met ? kZombies[i].name : '???',
                        style: TextStyle(
                          color: met ? Colors.white : Colors.white24,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'WEAPONS FOUND',
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w800,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < kWeapons.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: i <= area ? kPanel2 : kPanel2.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: i <= area
                          ? kWeapons[i].color.withValues(alpha: 0.6)
                          : Colors.white10,
                    ),
                  ),
                  child: Text(
                    i <= area ? kWeapons[i].name : '???',
                    style: TextStyle(
                      color: i <= area ? Colors.white : Colors.white24,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'BOSSES',
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w800,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < kBosses.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_rounded,
                        size: 12,
                        color: p.bossDiscovered(i) ? kRed : Colors.white12,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        p.bossDiscovered(i) ? kBosses[i].name : '???',
                        style: TextStyle(
                          color: p.bossDiscovered(i)
                              ? Colors.white
                              : Colors.white24,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  if (p.bossDiscovered(i))
                    Padding(
                      padding: const EdgeInsets.only(left: 17, top: 1),
                      child: Text(
                        kBosses[i].moves
                            .map((m) => bossMoveById(m).name)
                            .join(' / '),
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 9,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------- settings ----------
class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.p});
  final Profile p;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: p,
      builder: (context, _) => _SheetBase(
        title: 'SETTINGS',
        color: kBlue,
        child: Column(
          children: [
            SwitchListTile(
              value: p.sound,
              onChanged: (v) {
                p.update(() => p.sound = v);
              },
              title: const Text(
                'SOUND EFFECTS',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              activeThumbColor: kGreen,
              contentPadding: EdgeInsets.zero,
            ),
            SwitchListTile(
              value: p.music,
              onChanged: (v) {
                p.update(() => p.music = v);
              },
              title: const Text(
                'MUSIC',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              activeThumbColor: kGreen,
              contentPadding: EdgeInsets.zero,
            ),
            SwitchListTile(
              value: p.haptics,
              onChanged: (v) {
                p.update(() => p.haptics = v);
              },
              title: const Text(
                'HAPTICS',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              activeThumbColor: kGreen,
              contentPadding: EdgeInsets.zero,
            ),
            SwitchListTile(
              value: p.reminders,
              onChanged: (v) async {
                p.update(() => p.reminders = v);
                if (v) {
                  final granted = await NotificationService.i
                      .requestPermission();
                  if (!granted) {
                    p.update(() => p.reminders = false);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Notification permission denied'),
                        ),
                      );
                    }
                    return;
                  }
                  await NotificationService.i.rescheduleForProfile(p);
                } else {
                  await NotificationService.i.cancelAll();
                }
              },
              title: const Text(
                'REMINDERS',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              subtitle: const Text(
                'Daily reward, free wheel spin and comeback nudges. Off by default.',
                style: TextStyle(color: Colors.white38, fontSize: 10),
              ),
              activeThumbColor: kGreen,
              contentPadding: EdgeInsets.zero,
            ),
            const Divider(color: Colors.white12),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'LIFETIME STATS',
                style: TextStyle(
                  color: Colors.white54,
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _stat(Icons.gps_fixed, 'KILLS', p.totalKills, kRed),
                _stat(Icons.flag, 'WINS', p.wins, kGreen),
                _stat(Icons.trending_up, 'BEST LV', p.bestLevel, kBlue),
                _stat(Icons.warning_rounded, 'BOSSES', p.bossesDefeated, kGold),
                _stat(
                  Icons.emoji_events,
                  'CLAIMED',
                  p.achievementsClaimedCount,
                  kPurple,
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(color: Colors.white12),
            ChunkyButton(
              label: 'RESET PROGRESS',
              color: kRed,
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: kPanel,
                    title: const Text(
                      'Reset everything?',
                      style: TextStyle(color: Colors.white),
                    ),
                    content: const Text(
                      'This deletes your level, coins, gems and upgrades.',
                      style: TextStyle(color: Colors.white70),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('CANCEL'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text(
                          'RESET',
                          style: TextStyle(color: kRed),
                        ),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await p.reset();
                  // Scheduled reminders belong to the wiped progress.
                  await NotificationService.i.cancelAll();
                }
              },
            ),
            const SizedBox(height: 10),
            GestureDetector(
              // Developer shortcuts must not exist in a release build.
              onLongPress: kDebugMode ? () => _adminPanel(context) : null,
              child: const Text(
                'MORTMURE v1.5.11',
                style: TextStyle(color: Colors.white38, fontSize: 10),
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Hold the line. Feed the wall.',
              style: TextStyle(color: Colors.white24, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(IconData icon, String label, int value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: kPanel2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            '$label ${value < 1000 ? value : '${(value / 1000).toStringAsFixed(1)}K'}',
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w800,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  void _adminPanel(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kPanel,
        title: const Text('ADMIN', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Developer shortcuts, hidden from players.',
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () {
              p.grantCoins(1000000);
              Navigator.of(ctx).pop();
            },
            child: const Text('+1M COINS'),
          ),
          TextButton(
            onPressed: () {
              p.grantGems(500);
              Navigator.of(ctx).pop();
            },
            child: const Text('+500 GEMS'),
          ),
          TextButton(
            onPressed: () {
              p.update(() {
                p.weaponTrack += 10;
                p.wallTrack += 10;
                p.turretTrack += 10;
              });
              Navigator.of(ctx).pop();
            },
            child: const Text('+10 TRACKS'),
          ),
        ],
      ),
    );
  }
}
