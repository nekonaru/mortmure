// Visual effects: particles, floating texts, gibs and coin flyers.
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter;

import '../core.dart';

class Particle {
  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.color,
    this.size = 3,
    this.gravity = 260,
    this.fade = true,
  });
  double x, y, vx, vy, age = 0;
  final double life;
  final Color color;
  final double size;
  final double gravity;
  final bool fade;

  bool get dead => age >= life;

  void update(double dt) {
    age += dt;
    x += vx * dt;
    y += vy * dt;
    vy += gravity * dt;
    // Frame-rate independent drag (0.99 per 60 Hz frame).
    vx *= math.pow(0.99, dt * 60).toDouble();
  }
}

class PopText {
  PopText(this.x, this.y, this.text, this.color, {this.size = 14});
  double x, y, age = 0;
  final String text;
  final Color color;
  final double size;
  final double rot = rand(-0.12, 0.12);
  static const double life = 0.9;
  bool get dead => age >= life;
}

class Gib {
  Gib({required this.x, required this.y, required this.vx, required this.vy, required this.color, required this.size, required this.isHead});
  double x, y, vx, vy, rot = 0, vrot = 0;
  final Color color;
  final double size;
  final bool isHead;
  double age = 0;
  final double life = 1.4;
  bool get dead => age >= life;

  void update(double dt) {
    age += dt;
    x += vx * dt;
    y += vy * dt;
    vy += 420 * dt;
    vx *= 0.98;
    rot += (vrot) * dt;
  }
}

class CoinFlyer {
  CoinFlyer(this.x, this.y);
  double x, y, age = 0;
  final double life = 0.7;
  bool get dead => age >= life;

  void update(double dt, double tx, double ty) {
    age += dt;
    final t = (age / life).clamp(0.0, 1.0);
    final e = t * t * (3 - 2 * t);
    // Frame-rate independent easing: same motion at 60 and 120 Hz.
    final k = 1 - math.pow(1 - (0.08 + e * 0.22), dt * 60).toDouble();
    x = x + (tx - x) * k;
    y = y + (ty - y) * k;
  }
}

class FxSystem {
  final List<Particle> parts = [];
  final List<PopText> texts = [];
  final List<Gib> gibs = [];
  final List<CoinFlyer> flyers = [];

  /// Adaptive quality scale (1.0 full, lower on slow devices). Set by the
  /// battle screen from [FrameBudgetTracker.level].
  double quality = 1.0;

  static const int kMaxParticles = 420;
  static const int kMaxTexts = 24;
  static const int kMaxGibs = 140;

  final Paint _paint = Paint();
  final Map<String, TextPainter> _textCache = {};

  void burst(double x, double y, Color color, {int n = 8, double speed = 90, double size = 3}) {
    final count = math.max(1, (n * quality).round());
    for (var i = 0; i < count; i++) {
      final a = rand(0, math.pi * 2);
      final s = rand(speed * 0.3, speed);
      parts.add(Particle(
        x: x,
        y: y,
        vx: math.cos(a) * s,
        vy: math.sin(a) * s - 40,
        life: rand(0.3, 0.7),
        color: color,
        size: rand(size * 0.5, size * 1.6),
      ));
    }
    // Hard cap so a crowded screen can never blow the frame budget.
    if (parts.length > kMaxParticles) {
      parts.removeRange(0, parts.length - kMaxParticles);
    }
  }

  void pop(double x, double y, String text, Color color, {double size = 14}) {
    texts.add(PopText(x, y, text, color, size: size));
    if (texts.length > kMaxTexts) texts.removeRange(0, texts.length - kMaxTexts);
  }

  void gib(double x, double y, Color color, {int n = 3, bool big = false}) {
    for (var i = 0; i < n; i++) {
      gibs.add(Gib(
        x: x,
        y: y,
        vx: rand(-90, 90),
        vy: rand(-160, -40),
        color: color,
        size: rand(2, big ? 6 : 4),
        isHead: i == 0 && big,
      )..vrot = rand(-8, 8));
    }
    if (gibs.length > kMaxGibs) gibs.removeRange(0, gibs.length - kMaxGibs);
  }

  void coin(double x, double y) => flyers.add(CoinFlyer(x, y));

  void update(double dt, double coinTargetX, double coinTargetY) {
    for (final p in parts) {
      p.update(dt);
    }
    for (final t in texts) {
      t.age += dt;
      t.y -= 26 * dt;
    }
    for (final g in gibs) {
      g.update(dt);
    }
    for (final f in flyers) {
      f.update(dt, coinTargetX, coinTargetY);
    }
    parts.removeWhere((p) => p.dead);
    texts.removeWhere((t) => t.dead);
    gibs.removeWhere((g) => g.dead);
    flyers.removeWhere((f) => f.dead);
  }

  void draw(Canvas c) {
    // One reused Paint for the whole hot loop: no per-item allocation.
    final paint = _paint;
    for (final p in parts) {
      final t = (1 - p.age / p.life).clamp(0.0, 1.0);
      paint
        ..color = p.color.withValues(alpha: t)
        ..style = PaintingStyle.fill
        ..strokeWidth = 0
        ..shader = null;
      final rad = p.size * (0.5 + t * 0.8);
      final spd = math.sqrt(p.vx * p.vx + p.vy * p.vy);
      if (spd > 60) {
        // fast particles stretch into streaks so hits read as direction
        final dx = p.vx / spd, dy = p.vy / spd;
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = rad
          ..strokeCap = StrokeCap.round;
        c.drawLine(
          Offset(p.x - dx * rad * 2.2, p.y - dy * rad * 2.2),
          Offset(p.x, p.y),
          paint,
        );
      } else {
        c.drawCircle(Offset(p.x, p.y), rad, paint);
      }
    }
    paint
      ..style = PaintingStyle.fill
      ..strokeWidth = 0
      ..strokeCap = StrokeCap.butt;
    for (final g in gibs) {
      final t = (1 - g.age / g.life).clamp(0.0, 1.0);
      c.save();
      c.translate(g.x, g.y);
      c.rotate(g.rot);
      paint.color = g.color.withValues(alpha: t);
      if (g.isHead) {
        c.drawCircle(Offset.zero, g.size, paint);
      } else {
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: g.size * 1.4, height: g.size), paint);
      }
      c.restore();
    }
    for (final f in flyers) {
      final t = (1 - f.age / f.life).clamp(0.0, 1.0);
      paint.color = const Color(0xFFFFD60A).withValues(alpha: t);
      c.drawCircle(Offset(f.x, f.y), 4, paint);
      paint.color = const Color(0xFFFFB703).withValues(alpha: t);
      c.drawCircle(Offset(f.x, f.y), 2, paint);
    }
  }

  void drawTexts(Canvas c, TextPainter Function(String, Color, double) make) {
    for (final t in texts) {
      final a = (1 - t.age / PopText.life).clamp(0.0, 1.0);
      // overshoot pop: quick grow, then settle back to normal size
      final pop = t.age < 0.12 ? 0.6 + t.age / 0.12 * 0.55 : 1.15 - math.min(0.15, (t.age - 0.12) * 0.8);
      // Quantize alpha to 1/6 steps so the layout cache actually hits
      // instead of rebuilding a TextPainter every frame for every text.
      final qa = (a * 6).round() / 6;
      final color = t.color.withValues(alpha: qa);
      final key = '${t.text}|${t.size}|${color.toARGB32()}';
      var tp = _textCache[key];
      if (tp == null) {
        if (_textCache.length > 96) _textCache.clear();
        tp = make(t.text, color, t.size);
        _textCache[key] = tp;
      }
      c.save();
      c.translate(t.x, t.y);
      c.rotate(t.rot);
      c.scale(pop);
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      c.restore();
    }
  }

  bool get calm => parts.isEmpty && texts.isEmpty && gibs.isEmpty && flyers.isEmpty;
}

/// Adaptive quality controller for low-end phones.
/// Tracks an exponential moving average of frame time and steps the
/// quality level up or down with hysteresis, so effects come back when
/// the device recovers instead of flickering every frame.
class FrameBudgetTracker {
  static const int kFull = 0;
  static const int kReduced = 1;
  static const int kMinimum = 2;

  double emaMs = 16.7;
  int level = kFull;
  int _samples = 0;
  int _sinceChange = 0;
  // Fastest frame of the recent window approximates the display refresh,
  // so thresholds work on 60 Hz, 90 Hz and 120 Hz panels alike.
  double _windowMinMs = 16.7;
  int _windowSamples = 0;

  static const int _windowLength = 240;

  /// Particle count scale for [level].
  static double particleScaleForLevel(int level) => switch (level) {
        kReduced => 0.6,
        kMinimum => 0.35,
        _ => 1.0,
      };

  /// Weather particles to draw for [level] (fewer on slow devices).
  static int weatherCountForLevel(int level) => switch (level) {
        kReduced => 30,
        kMinimum => 16,
        _ => 46,
      };

  /// Shot trail circles to draw for [level] (0 means no trails).
  static int trailCountForLevel(int level) => switch (level) {
        kReduced => 1,
        kMinimum => 0,
        _ => 3,
      };

  /// Estimated vsync interval: the fastest recent frame, capped at a
  /// 60 Hz frame so an overloaded device still counts as slow.
  double get vsyncMs => _windowMinMs.clamp(6.0, 16.7);

  /// Feeds one frame duration in seconds. Returns the current level.
  int add(double dtSeconds) {
    final ms = dtSeconds * 1000;
    // Ignore absurd spikes (app switch, breakpoint) so they cannot
    // permanently demote a healthy device.
    if (ms > 0 && ms < 100) {
      emaMs = emaMs * 0.92 + ms * 0.08;
      _windowMinMs = math.min(_windowMinMs, ms);
      _windowSamples++;
      if (_windowSamples >= _windowLength) {
        _windowMinMs = emaMs;
        _windowSamples = 0;
      }
    }
    _samples++;
    _sinceChange++;
    if (_samples >= 40 && _sinceChange >= 40) {
      final vsync = vsyncMs;
      if (emaMs > vsync * 1.35 && level < kMinimum) {
        level++;
        _sinceChange = 0;
      } else if (emaMs < vsync * 1.15 && level > kFull) {
        level--;
        _sinceChange = 0;
      }
    }
    return level;
  }

  void reset() {
    emaMs = 16.7;
    level = kFull;
    _samples = 0;
    _sinceChange = 0;
    _windowMinMs = 16.7;
    _windowSamples = 0;
  }
}
