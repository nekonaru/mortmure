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
    vx *= 0.99;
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
    x = x + (tx - x) * (0.08 + e * 0.22);
    y = y + (ty - y) * (0.08 + e * 0.22);
  }
}

class FxSystem {
  final List<Particle> parts = [];
  final List<PopText> texts = [];
  final List<Gib> gibs = [];
  final List<CoinFlyer> flyers = [];

  void burst(double x, double y, Color color, {int n = 8, double speed = 90, double size = 3}) {
    for (var i = 0; i < n; i++) {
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
  }

  void pop(double x, double y, String text, Color color, {double size = 14}) {
    texts.add(PopText(x, y, text, color, size: size));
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
    for (final p in parts) {
      final t = (1 - p.age / p.life).clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: t);
      final rad = p.size * (0.5 + t * 0.8);
      final spd = math.sqrt(p.vx * p.vx + p.vy * p.vy);
      if (spd > 60) {
        // fast particles stretch into streaks so hits read as direction
        final dx = p.vx / spd, dy = p.vy / spd;
        c.drawLine(
          Offset(p.x - dx * rad * 2.2, p.y - dy * rad * 2.2),
          Offset(p.x, p.y),
          paint
            ..strokeWidth = rad
            ..strokeCap = StrokeCap.round,
        );
      } else {
        c.drawCircle(Offset(p.x, p.y), rad, paint);
      }
    }
    for (final g in gibs) {
      final t = (1 - g.age / g.life).clamp(0.0, 1.0);
      c.save();
      c.translate(g.x, g.y);
      c.rotate(g.rot);
      final paint = Paint()..color = g.color.withValues(alpha: t);
      if (g.isHead) {
        c.drawCircle(Offset.zero, g.size, paint);
      } else {
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: g.size * 1.4, height: g.size), paint);
      }
      c.restore();
    }
    for (final f in flyers) {
      final t = (1 - f.age / f.life).clamp(0.0, 1.0);
      c.drawCircle(Offset(f.x, f.y), 4, Paint()..color = const Color(0xFFFFD60A).withValues(alpha: t));
      c.drawCircle(Offset(f.x, f.y), 2, Paint()..color = const Color(0xFFFFB703).withValues(alpha: t));
    }
  }

  void drawTexts(Canvas c, TextPainter Function(String, Color, double) make) {
    for (final t in texts) {
      final a = (1 - t.age / PopText.life).clamp(0.0, 1.0);
      // overshoot pop: quick grow, then settle back to normal size
      final pop = t.age < 0.12 ? 0.6 + t.age / 0.12 * 0.55 : 1.15 - math.min(0.15, (t.age - 0.12) * 0.8);
      final tp = make(t.text, t.color.withValues(alpha: a), t.size);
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
