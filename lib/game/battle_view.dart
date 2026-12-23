// Battle screen: game loop, input, HUD and end-of-battle flows.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core.dart';
import '../audio/sound.dart';
import '../data/levels.dart';
import '../data/zombies.dart';
import '../meta/profile.dart';
import '../ui/sheets.dart';
import 'art.dart';
import 'battle.dart';
import 'fx.dart';

/// Star rating from remaining wall health: 3 at 75% or more, 2 at 40% or more.
int starsForWall(double hpFrac) {
  final frac = hpFrac.isNaN ? 0.0 : hpFrac.clamp(0.0, 1.0);
  return frac >= 0.75 ? 3 : (frac >= 0.4 ? 2 : 1);
}

/// HUD label for the live kill combo, or null when there is nothing to show.
String? comboLabel(int combo) => combo >= 2 ? 'x$combo COMBO' : null;

// Wall hit flash: rebuilding the radial gradient every frame was pure
// allocation, so it is cached per quantized alpha and viewport height.
int _flashBucket = -1;
double _flashGameH = -1;
Shader? _flashShader;

Shader _wallFlashShader(double alpha, double gameH) {
  final bucket = (alpha * 20).round().clamp(0, 8);
  if (bucket != _flashBucket || gameH != _flashGameH || _flashShader == null) {
    _flashBucket = bucket;
    _flashGameH = gameH;
    _flashShader = ui.Gradient.radial(
      Offset(kWidth / 2, gameH * 0.6),
      kWidth * 0.8,
      [const Color(0x00FF0000), Color.fromRGBO(255, 45, 61, bucket / 20)],
    );
  }
  return _flashShader!;
}

/// Pays only what has not been paid yet, so a revive cannot double-pay.
class CoinSettlement {
  int paid = 0;

  /// Returns the coins still owed for a run worth [total] so far.
  int due(int total) {
    final d = total - paid;
    if (d <= 0) return 0;
    paid = total;
    return d;
  }

  void reset() => paid = 0;
}

/// Whether the revive button can actually do something.
bool canRevive(int revives, int gems) =>
    revives < 2 && (revives == 0 || gems >= 15);

/// Revive button label: never promise a revive the gems cannot pay for.
String reviveLabel(int revives, int gems) => revives == 0
    ? 'REVIVE FREE'
    : (gems >= 15 ? 'REVIVE - 15 GEMS' : 'NEED 15 GEMS');

class BattleScreen extends StatefulWidget {
  const BattleScreen({
    super.key,
    required this.profile,
    required this.level,
    required this.onExit,
  });
  final Profile profile;
  final int level;
  final VoidCallback onExit;

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  Battle? _battle;
  Duration _last = Duration.zero;
  bool paused = false;
  bool settled = false;
  bool _endShown = false;
  int revives = 0;
  double s = 1;
  double time = 0;
  ZombieType? newCard;
  final CoinSettlement _settlement = CoinSettlement();
  bool _lostThisAttempt = false;
  bool _doublerConsumed = false;
  bool _exiting = false;
  final FrameBudgetTracker _tracker = FrameBudgetTracker();
  // Repaint drivers. The painter listens every frame, the HUD only every
  // fourth frame (15 fps), so a tick no longer rebuilds the whole tree.
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  final ValueNotifier<int> _hudTick = ValueNotifier<int>(0);
  int _tickCount = 0;

  Battle get battle => _battle!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick)..start();
    widget.profile.save();
    Sound.i.music('battle_${levelSpec(widget.level).area % 8}');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Leaving the app pauses the fight, so coming back never drops the
    // player into a live battle blind.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _frame.dispose();
    _hudTick.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // Paused screens do not repaint at all: zero frame cost while open.
    if (paused) return;
    final step = math.min(dt, 0.05);
    time += step;
    _tracker.add(step);
    if (_battle != null) {
      battle.fx.quality = FrameBudgetTracker.particleScaleForLevel(
        _tracker.level,
      );
      battle.update(step);
      if (battle.state != 'play' && !settled) {
        settled = true;
        if (battle.state == 'won') {
          // Only the remainder: a revive after a loss already paid part.
          widget.profile.grantCoins(
            _settlement.due(battle.coinsEarned + battle.winBonus),
          );
          widget.profile.winLevel(widget.level, kills: battle.kills);
          widget.profile.recordStars(
            widget.level,
            starsForWall(battle.wallHp / battle.wallMax),
          );
          var cardAdded = false;
          for (final type in levelSpec(widget.level).typesForCard) {
            if (!widget.profile.seenCards.contains(type)) {
              widget.profile.seenCards.add(type);
              newCard = kZombies[type];
              cardAdded = true;
              break;
            }
          }
          // winLevel saved before the card was added: persist it again.
          if (cardAdded) widget.profile.save();
          if (widget.profile.haptics) HapticFeedback.mediumImpact();
          _consumeDoubler();
        } else {
          widget.profile.grantCoins(_settlement.due(battle.coinsEarned));
          // One retry step per attempt, not one per defeat after a revive.
          if (!_lostThisAttempt) {
            _lostThisAttempt = true;
            widget.profile.loseLevel(kills: battle.kills);
          }
          if (widget.profile.haptics) HapticFeedback.heavyImpact();
          _consumeDoubler();
        }
      }
    }
    // After the battle ends, repaint only while leftover effects settle.
    // Once the effect system is calm the end panel is static, so stop
    // repainting entirely instead of burning frames behind it. The end
    // transition still needs one parent rebuild so the panel appears.
    if (_battle != null && battle.state != 'play') {
      if (!_endShown) {
        _endShown = true;
        _frame.value++;
        if (mounted) setState(() {});
        return;
      }
      if (!battle.fx.calm) _frame.value++;
      return;
    }
    _endShown = false;
    _tickCount++;
    _frame.value++;
    if (_tickCount % 4 == 0) _hudTick.value++;
  }

  // A double tap on an exit button must not pop two routes.
  void _exit() {
    if (_exiting) return;
    _exiting = true;
    // Quitting after earning coins still uses the attempt's doubler charge.
    if (battle.kills > 0) _consumeDoubler();
    widget.onExit();
  }

  // One charge per attempt, whatever ends it (win, loss or quit).
  void _consumeDoubler() {
    if (_doublerConsumed || !battle.doublerActive) return;
    _doublerConsumed = true;
    widget.profile.consumeDoubler();
  }

  void _pauseToggle() {
    setState(() {
      paused = !paused;
      // A muted ticker stops scheduling frames entirely, so a paused
      // battle costs nothing instead of running the callback every frame.
      _ticker.muted = paused;
    });
  }

  void _pause() {
    if (!paused) _pauseToggle();
  }

  void _revive() {
    if (revives >= 2) return;
    if (revives == 1 && widget.profile.gems < 15) return;
    if (revives == 1) widget.profile.grantGems(-15);
    revives++;
    battle.revive();
    settled = false;
    _endShown = false;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // The system back gesture opens the pause panel instead of dropping the
    // whole run (and its unbanked coins) without a word.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF05050F),
        body: LayoutBuilder(
          builder: (context, box) {
            final vp = GameViewport(box.maxWidth, box.maxHeight);
            s = vp.scale;
            final h = vp.gameHeight;
            _battle ??=
                Battle(
                    spec: levelSpec(widget.level),
                    profile: widget.profile,
                    height: h,
                  )
                  ..onSound = (n) {
                    Sound.i.play(n);
                    if (n == 'boss') Sound.i.music('boss');
                  };
            // Split screen or a foldable changing size mid-run must not desync
            // the wall and horizon from the drawn background.
            _battle!.resize(h);
            final top = (box.maxHeight - h * s) / 2;
            return Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // onPanDown fires on touch down, so a plain tap already moves
                  // the soldier instead of waiting for the touch slop.
                  onPanDown: (d) => _aim(d.localPosition),
                  onPanStart: (d) => _aim(d.localPosition),
                  onPanUpdate: (d) => _aim(d.localPosition),
                  child: AnimatedBuilder(
                    animation: _frame,
                    builder: (context, _) => RepaintBoundary(
                      child: CustomPaint(
                        size: Size(box.maxWidth, box.maxHeight),
                        painter: _BattlePainter(
                          battle,
                          widget.profile,
                          time,
                          h,
                          s,
                          top,
                          _tracker.level,
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: _hudTick,
                  builder: (context, _) => _hud(context),
                ),
                if (battle.state == 'won') _victory(context),
                if (battle.state == 'lost') _defeat(context),
                if (paused) _pauseOverlay(context),
              ],
            );
          },
        ),
      ),
    );
  }

  void _aim(Offset p) {
    battle.setAim(p.dx / s);
  }

  Widget _hud(BuildContext context) {
    final p = battle;
    return SafeArea(
      child: IgnorePointer(
        ignoring: p.state != 'play' || paused,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
              child: Row(
                children: [
                  _pill('LV ${widget.level}', const Color(0xFF3A86FF)),
                  const SizedBox(width: 6),
                  if (p.bossSpawned) _pill('BOSS', const Color(0xFFFF4D6D)),
                  // The combo boosts coins, so show it while it lives.
                  if (comboLabel(p.combo) case final label?) ...[
                    const SizedBox(width: 6),
                    _pill(label, const Color(0xFFFF9F1C)),
                  ],
                  const Spacer(),
                  _pill(
                    '${p.coinsEarned}',
                    const Color(0xFFB08900),
                    icon: Icons.monetization_on,
                  ),
                  const SizedBox(width: 6),
                  Semantics(
                    button: true,
                    label: 'Pause',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _pauseToggle,
                      // At least a 48 dp tap target, while the pill itself
                      // keeps its compact look.
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        alignment: Alignment.center,
                        // The glyph is decorative: the label above is the
                        // only thing a screen reader should say.
                        child: ExcludeSemantics(
                          child: _pill('II', const Color(0xFF495057)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (p.wallHp / p.wallMax).clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: const Color(0x55222233),
                      valueColor: AlwaysStoppedAnimation(
                        p.wallHp / p.wallMax > 0.5
                            ? const Color(0xFF06D6A0)
                            : (p.wallHp / p.wallMax > 0.25
                                  ? const Color(0xFFFF9F1C)
                                  : const Color(0xFFFF4D6D)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: p.progress,
                      minHeight: 4,
                      backgroundColor: const Color(0x55222233),
                      valueColor: const AlwaysStoppedAnimation(
                        Color(0xFF7B2CBF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            if (widget.level <= 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  'SLIDE TO AIM - THE GUN FIRES BY ITSELF',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String text, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _victory(BuildContext context) {
    final total = battle.coinsEarned + battle.winBonus;
    final hp = battle.wallHp / battle.wallMax;
    final stars = starsForWall(hp);
    return _endPanel(
      title: 'WALL HELD!',
      color: const Color(0xFF06D6A0),
      lines: [
        'LEVEL ${widget.level} CLEARED',
        '+$total COINS',
        if (newCard != null) 'NEW ZOMBIE: ${newCard!.name}',
      ],
      extra: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              Icons.star_rounded,
              size: 32,
              color: i < stars ? const Color(0xFFFFD60A) : Colors.white12,
            ),
        ],
      ),
      buttons: [
        _button('CONTINUE', const Color(0xFF06D6A0), _exit),
        const SizedBox(height: 8),
        _button(
          'SPIN THE WHEEL',
          const Color(0xFF9D4EDD),
          () => showWheel(context, widget.profile),
        ),
      ],
    );
  }

  Widget _defeat(BuildContext context) {
    return _endPanel(
      title: 'WALL DOWN',
      color: const Color(0xFFFF4D6D),
      lines: [
        '${battle.kills} ZOMBIES DOWN',
        '+${battle.coinsEarned} COINS KEPT',
        if (widget.profile.retry > 0)
          'RETRY BOOST +${math.min(3, widget.profile.retry) * 8}% DAMAGE',
      ],
      buttons: [
        if (revives < 2)
          _button(
            reviveLabel(revives, widget.profile.gems),
            const Color(0xFF06D6A0),
            _revive,
            enabled: canRevive(revives, widget.profile.gems),
          ),
        const SizedBox(height: 8),
        _button('RETRY', const Color(0xFF3A86FF), () {
          setState(() {
            _battle =
                Battle(
                    spec: levelSpec(widget.level),
                    profile: widget.profile,
                    height: battle.height,
                  )
                  ..onSound = (n) {
                    Sound.i.play(n);
                    if (n == 'boss') Sound.i.music('boss');
                  };
            settled = false;
            _endShown = false;
            revives = 0;
            time = 0;
            newCard = null;
            _settlement.reset();
            _lostThisAttempt = false;
            _doublerConsumed = false;
          });
          // Boss music may still be playing: hand it back to the area track.
          Sound.i.music('battle_${levelSpec(widget.level).area % 8}');
        }),
        const SizedBox(height: 8),
        _button('GIVE UP', const Color(0xFF495057), _exit),
      ],
    );
  }

  Widget _pauseOverlay(BuildContext context) {
    return _endPanel(
      title: 'PAUSED',
      color: const Color(0xFFADB5BD),
      // What the player would risk by quitting right now.
      lines: [
        '${battle.kills} ZOMBIES DOWN',
        '+${battle.coinsEarned} COINS THIS RUN',
        'WALL ${(battle.wallHp / battle.wallMax * 100).clamp(0, 100).round()}%',
      ],
      buttons: [
        _button('RESUME', const Color(0xFF06D6A0), _pauseToggle),
        const SizedBox(height: 8),
        _button('QUIT', const Color(0xFF495057), _exit),
      ],
    );
  }

  Widget _endPanel({
    required String title,
    required Color color,
    required List<String> lines,
    required List<Widget> buttons,
    Widget? extra,
  }) {
    return Container(
      color: const Color(0xCC05050F),
      alignment: Alignment.center,
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF15152A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.6), width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Luckiest',
                color: color,
                fontSize: 26,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            for (final l in lines) ...[
              Text(
                l,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
            ],
            if (extra != null) ...[const SizedBox(height: 10), extra],
            const SizedBox(height: 14),
            ...buttons,
          ],
        ),
      ),
    );
  }

  Widget _button(
    String label,
    Color color,
    VoidCallback onTap, {
    bool enabled = true,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: FilledButton(
        onPressed: enabled ? onTap : null,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: const Color(0xFF3A3A4A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            color: enabled ? Colors.white : Colors.white54,
          ),
        ),
      ),
    );
  }
}

// ---------- painter ----------
class _BattlePainter extends CustomPainter {
  _BattlePainter(
    this.b,
    this.profile,
    this.time,
    this.gameH,
    this.scale,
    this.top,
    this.qualityLevel,
  );
  final Battle b;
  final Profile profile;
  final double time;
  final double gameH;
  final double scale;
  final double top;
  final int qualityLevel;

  // One Paint reused for every shot, well, glob and bar in this frame.
  final Paint _paint = Paint();
  Paint _cfg(Color color) => _paint
    ..color = color
    ..style = PaintingStyle.fill
    ..strokeWidth = 0
    ..strokeCap = StrokeCap.butt
    ..shader = null;

  // Reused across frames so sorting zombies never allocates a list.
  static final List<Zombie> _scratchZombies = <Zombie>[];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(0, top);
    canvas.scale(scale);
    if (b.state == 'play') {
      canvas.translate(
        math.sin(time * 60) * b.shake * 0.3,
        math.cos(time * 70) * b.shake * 0.3,
      );
    }
    final th = b.spec.theme;
    drawStaticBackground(canvas, th, b.hz, gameH);
    drawStars(canvas, b.hz, time);

    // gates behind zombies
    for (final g in b.gates) {
      drawGate(canvas, g, (g.hp / g.maxHp).clamp(0.0, 1.0));
    }

    // zombies sorted far to near (scratch list reused every frame)
    final zs = _scratchZombies
      ..clear()
      ..addAll(b.zombies)
      ..sort((a, c) => a.y.compareTo(c.y));
    for (final z in zs) {
      final p = perspective(z.y, b.hz, b.wallY);
      final vis = z.phase ? (0.55 + 0.45 * z.fade) : 1.0;
      canvas.save();
      if (vis < 1) {
        // Bound the layer to the zombie instead of the whole screen:
        // a full-screen saveLayer per phasing zombie is GPU murder.
        canvas.saveLayer(
          Rect.fromCenter(
            center: Offset(z.x, z.y - z.r * 1.5),
            width: z.r * 8,
            height: z.r * 8,
          ),
          _cfg(const Color(0xFFFFFFFF).withValues(alpha: vis)),
        );
      }
      drawZombie(canvas, z, p * (z.isBoss ? 1.0 : 1.3), time, wallY: b.wallY);
      if (vis < 1) canvas.restore();
      canvas.restore();
    }
    zs.clear();

    // wall
    final hpFrac = (b.wallHp / b.wallMax).clamp(0.0, 1.0);
    drawWall(canvas, profile.wallTier, hpFrac, kWidth, kWallH, wallY: b.wallY);

    // turrets
    drawTurret(canvas, 60, time, wallY: b.wallY);
    drawTurret(canvas, kWidth - 60, time, wallY: b.wallY);

    // player
    drawSoldier(
      canvas,
      b.playerX,
      b.playerY,
      profile,
      time,
      dead: b.state == 'lost',
    );
    drawWeather(
      canvas,
      b.weather,
      time,
      gameH,
      b.hz,
      100,
      count: FrameBudgetTracker.weatherCountForLevel(qualityLevel),
    );

    // shots
    for (final s in b.shots) {
      _drawShot(canvas, s);
    }
    // wells
    for (final w in b.wells) {
      final t = (1 - w.age / w.life).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(w.x, w.y),
        26 * (0.6 + t * 0.6),
        _cfg(const Color(0x667B2CBF).withValues(alpha: t * 0.6)),
      );
      canvas.drawCircle(Offset(w.x, w.y), 10, _cfg(const Color(0xCC10002B)));
    }
    // globs
    for (final g in b.globs) {
      canvas.drawCircle(Offset(g.x, g.y), 5, _cfg(const Color(0xFF80B918)));
    }

    // fx
    b.fx.draw(canvas);
    b.fx.drawTexts(canvas, (t, c, s) => textPainter(t, c, s));

    // red edge flash when the wall takes a hit
    if (b.wallFlash > 0) {
      final a = (b.wallFlash * 0.4).clamp(0.0, 0.4);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, kWidth, gameH),
        _cfg(const Color(0xFFFFFFFF))
          ..shader = _wallFlashShader(a, gameH),
      );
    }

    // boss hp bar
    for (final z in b.zombies) {
      if (!z.isBoss) continue;
      final w = 120.0;
      final y = 72.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(kWidth / 2 - w / 2, y, w, 8),
          const Radius.circular(4),
        ),
        _cfg(const Color(0xAA000000)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            kWidth / 2 - w / 2,
            y,
            w * (z.hp / z.maxHp).clamp(0, 1),
            8,
          ),
          const Radius.circular(4),
        ),
        _cfg(const Color(0xFFFF4D6D)),
      );
      final tp = textPainter(z.bossName, const Color(0xFFFFFFFF), 10);
      tp.paint(canvas, Offset(kWidth / 2 - tp.width / 2, y + 10));
    }

    canvas.restore();
  }

  void _drawShot(Canvas canvas, Shot s) {
    // Motion trail. Low-end quality levels draw fewer (or no) trail dots.
    final trails = FrameBudgetTracker.trailCountForLevel(qualityLevel);
    final len = math.sqrt(s.vx * s.vx + s.vy * s.vy);
    if (len > 1 && trails > 0) {
      final dx = s.vx / len, dy = s.vy / len;
      for (var i = 1; i <= trails; i++) {
        canvas.drawCircle(
          Offset(s.x - dx * i * 5, s.y - dy * i * 5),
          math.max(1, s.radius * (1 - i * 0.22)),
          _cfg(s.color.withValues(alpha: 0.3 / i)),
        );
      }
    }
    switch (s.kind) {
      case 'flame':
        canvas.drawCircle(
          Offset(s.x, s.y),
          s.radius * (0.8 + math.sin(s.age * 30) * 0.25),
          _cfg(s.color.withValues(alpha: 0.8)),
        );
      case 'laser':
      case 'rail':
        canvas.drawRect(
          Rect.fromCenter(center: Offset(s.x, s.y), width: 3, height: 26),
          _cfg(s.color),
        );
      case 'rocket':
        canvas.drawRect(
          Rect.fromCenter(center: Offset(s.x, s.y), width: 8, height: 12),
          _cfg(s.color),
        );
        canvas.drawCircle(
          Offset(s.x, s.y + 8),
          3,
          _cfg(const Color(0xAAFF9F1C)),
        );
      case 'grenade':
        canvas.drawCircle(Offset(s.x, s.y), 5, _cfg(s.color));
      case 'blackhole':
        canvas.drawCircle(Offset(s.x, s.y), 7, _cfg(const Color(0xCC10002B)));
        canvas.drawCircle(Offset(s.x, s.y), 4, _cfg(s.color));
      case 'boomerang':
      case 'shuriken':
        canvas.save();
        canvas.translate(s.x, s.y);
        canvas.rotate(s.age * 14);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: 10, height: 3),
          _cfg(s.color),
        );
        canvas.restore();
      case 'spear':
        canvas.save();
        canvas.translate(s.x, s.y);
        canvas.rotate(-math.pi / 2);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: 3, height: 18),
          _cfg(s.color),
        );
        canvas.restore();
      case 'ion':
        canvas.drawCircle(Offset(s.x, s.y), 5, _cfg(s.color));
        canvas.drawCircle(
          Offset(s.x, s.y),
          9,
          _cfg(s.color.withValues(alpha: 0.35)),
        );
      default:
        canvas.drawCircle(Offset(s.x, s.y), s.radius, _cfg(s.color));
    }
  }

  @override
  bool shouldRepaint(covariant _BattlePainter old) => true;
}
