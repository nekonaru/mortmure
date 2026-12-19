// Procedural art: everything is drawn with paths, no bitmap assets.
import 'dart:math' as math;
import 'dart:ui' hide TextStyle;

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import '../core.dart';
import '../data/world.dart';
import '../meta/profile.dart' show Profile;
import 'battle.dart';

// Reused scratch paints: the battle draws dozens of zombies per frame, so
// allocating a Paint per shape is the main low-end frame-time cost.
// Every helper call fully reconfigures the paint before use, and every
// draw happens immediately, so sharing is safe here.
final Paint _fillScratch = Paint();
final Paint _strokeScratch = Paint();

Paint _fill(Color color) => _fillScratch
  ..color = color
  ..style = PaintingStyle.fill
  ..strokeWidth = 0
  ..strokeCap = StrokeCap.butt
  ..shader = null;

Paint _stroke(Color color, double width, {StrokeCap cap = StrokeCap.butt}) => _strokeScratch
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = cap
  ..shader = null;

final Map<String, TextPainter> _textPainterCache = {};

TextPainter textPainter(String text, Color color, double size, {FontWeight weight = FontWeight.w900, bool outline = false}) {
  final key = '$text|${color.toARGB32()}|$size|$weight|$outline';
  final cached = _textPainterCache[key];
  if (cached != null) return cached;
  if (_textPainterCache.length > 128) _textPainterCache.clear();
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Luckiest',
        color: color,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: 0.5,
        shadows: outline
            ? [Shadow(color: const Color(0xCC000000), blurRadius: 0, offset: const Offset(1.5, 1.5))]
            : null,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  _textPainterCache[key] = tp;
  return tp;
}

// Static background (sky base, scenery and ground) depends only on the
// theme and the viewport height, so it is recorded once into a Picture
// and replayed every frame. Creating gradients and scenery paths per
// frame was a large share of low-end frame time.
Picture? _backgroundPicture;
String _backgroundKey = '';

void drawStaticBackground(Canvas c, AreaTheme th, double hz, double h) {
  final key = '${th.name}|${th.skyTop.toARGB32()}|${th.skyBottom.toARGB32()}|${th.ground.toARGB32()}|${th.fog.toARGB32()}|${th.accent.toARGB32()}|${th.scenery}|$hz|$h';
  if (key != _backgroundKey) {
    _backgroundPicture?.dispose();
    final recorder = PictureRecorder();
    final rc = Canvas(recorder);
    drawSky(rc, th, hz, h, 0, includeStars: false);
    drawScenery(rc, th, hz);
    drawGround(rc, th, hz, h);
    _backgroundPicture = recorder.endRecording();
    _backgroundKey = key;
  }
  final pic = _backgroundPicture;
  if (pic != null) c.drawPicture(pic);
}

void drawStars(Canvas c, double hz, double t) {
  final paint = _fill(const Color(0x88FFFFFF));
  for (var i = 0; i < 24; i++) {
    final x = Hash.unit(i * 7 + 3) * kWidth;
    final y = Hash.unit(i * 13 + 7) * hz * 0.75;
    final tw = 0.5 + 0.5 * math.sin(t * 1.5 + i);
    c.drawCircle(Offset(x, y), 0.8 + tw * 0.7, paint);
  }
}

void drawSky(Canvas c, AreaTheme th, double hz, double h, double t, {bool includeStars = true}) {
  final rect = Rect.fromLTWH(0, 0, kWidth, h);
  c.drawRect(
    rect,
    Paint()
      ..shader = Gradient.linear(Offset.zero, Offset(0, hz + 40), [th.skyTop, th.skyBottom]),
  );
  // moon
  c.drawCircle(Offset(kWidth * 0.78, hz * 0.35), 26, _fill(const Color(0x33FFFFFF)));
  c.drawCircle(Offset(kWidth * 0.78, hz * 0.35), 20, _fill(const Color(0xFFE9ECEF).withValues(alpha: 0.85)));
  c.drawCircle(Offset(kWidth * 0.78 + 7, hz * 0.35 - 5), 17, _fill(th.skyTop.withValues(alpha: 0.9)));
  if (!includeStars) return;
  // stars
  final paint = Paint()..color = const Color(0x88FFFFFF);
  for (var i = 0; i < 24; i++) {
    final x = Hash.unit(i * 7 + 3) * kWidth;
    final y = Hash.unit(i * 13 + 7) * hz * 0.75;
    final tw = 0.5 + 0.5 * math.sin(t * 1.5 + i);
    c.drawCircle(Offset(x, y), 0.8 + tw * 0.7, paint);
  }
}

void drawScenery(Canvas c, AreaTheme th, double hz) {
  final base = hz + 4;
  final dark = Paint()..color = th.skyTop.withValues(alpha: 0.75);
  final mid = Paint()..color = th.fog.withValues(alpha: 0.55);
  switch (th.scenery) {
    case 'trees':
      for (var i = 0; i < 7; i++) {
        final x = 14.0 + i * 57 + Hash.unit(i * 5) * 18;
        final hgt = 30 + Hash.unit(i * 11) * 26;
        _deadTree(c, x, base, hgt, dark);
      }
    case 'graves':
      for (var i = 0; i < 9; i++) {
        final x = 10.0 + i * 43 + Hash.unit(i * 3) * 12;
        final w = 8 + Hash.unit(i * 9) * 6;
        final hgt = 10 + Hash.unit(i * 17) * 14;
        final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, base - hgt, w, hgt), Radius.circular(w / 2));
        c.drawRRect(r, mid);
        if (i % 3 == 0) _cross(c, x + w / 2, base - hgt, mid);
      }
    case 'town':
      for (var i = 0; i < 5; i++) {
        final x = i * 86.0 + 12;
        final w = 54.0;
        final hgt = 34 + Hash.unit(i * 7) * 30;
        final rect = Rect.fromLTWH(x, base - hgt, w, hgt);
        c.drawRect(rect, dark);
        // roof
        final roof = Path()
          ..moveTo(x - 4, base - hgt)
          ..lineTo(x + w / 2, base - hgt - 18)
          ..lineTo(x + w + 4, base - hgt)
          ..close();
        c.drawPath(roof, dark);
        // window glow
        c.drawRect(Rect.fromLTWH(x + w * 0.3, base - hgt * 0.65, 8, 8), _fill(th.accent.withValues(alpha: 0.5)));
      }
    case 'mountains':
      final path = Path()..moveTo(0, base);
      for (var i = 0; i <= 8; i++) {
        final x = i * 52.0;
        final y = base - 30 - Hash.unit(i * 19) * 40;
        path.lineTo(x, y);
        path.lineTo(x + 26, base - 12 - Hash.unit(i * 23) * 18);
      }
      path.lineTo(kWidth, base);
      path.close();
      c.drawPath(path, dark);
    case 'crystals':
      for (var i = 0; i < 8; i++) {
        final x = 16.0 + i * 49;
        final hgt = 14 + Hash.unit(i * 9) * 26;
        final p = Path()
          ..moveTo(x, base)
          ..lineTo(x + 5, base - hgt)
          ..lineTo(x + 10, base);
        c.drawPath(p, _fill(th.accent.withValues(alpha: 0.35)));
      }
    case 'swamp':
      for (var i = 0; i < 10; i++) {
        final x = 8.0 + i * 40;
        c.drawOval(Rect.fromLTWH(x, base - 8, 16, 6), mid);
        c.drawLine(Offset(x + 8, base - 8), Offset(x + 8 + Hash.unit(i) * 6 - 3, base - 22), mid..strokeWidth = 2);
      }
    case 'ruins':
      for (var i = 0; i < 6; i++) {
        final x = 18.0 + i * 66;
        final hgt = 22 + Hash.unit(i * 5) * 30;
        c.drawRect(Rect.fromLTWH(x, base - hgt, 14, hgt), dark);
        c.drawRect(Rect.fromLTWH(x - 4, base - hgt, 22, 5), dark);
      }
    case 'towers':
      for (var i = 0; i < 6; i++) {
        final x = 20.0 + i * 68;
        final hgt = 40 + Hash.unit(i * 13) * 40;
        final p = Path()
          ..moveTo(x, base)
          ..lineTo(x + 9, base - hgt)
          ..lineTo(x + 18, base);
        c.drawPath(p, dark);
        c.drawCircle(Offset(x + 9, base - hgt - 3), 3, _fill(th.accent.withValues(alpha: 0.6)));
      }
  }
  // fog band on the horizon
  c.drawRect(
    Rect.fromLTWH(0, hz - 10, kWidth, 16),
    Paint()..shader = Gradient.linear(Offset(0, hz - 10), Offset(0, hz + 6), [th.fog.withValues(alpha: 0), th.fog.withValues(alpha: 0.5)]),
  );
}

void _deadTree(Canvas c, double x, double base, double h, Paint p) {
  final path = Path()
    ..moveTo(x - 2, base)
    ..lineTo(x - 1, base - h * 0.6)
    ..lineTo(x - h * 0.25, base - h * 0.75)
    ..moveTo(x - 1, base - h * 0.5)
    ..lineTo(x + h * 0.22, base - h * 0.85)
    ..moveTo(x - 1, base - h * 0.6)
    ..lineTo(x + 1, base - h);
  c.drawPath(path, p..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round);
  p.style = PaintingStyle.fill;
}

void _cross(Canvas c, double x, double y, Paint p) {
  c.drawRect(Rect.fromLTWH(x - 1.5, y - 10, 3, 10), p);
  c.drawRect(Rect.fromLTWH(x - 5, y - 8, 10, 3), p);
}

void drawGround(Canvas c, AreaTheme th, double hz, double h) {
  c.drawRect(
    Rect.fromLTWH(0, hz, kWidth, h - hz),
    Paint()..shader = Gradient.linear(Offset(0, hz), Offset(0, h), [th.ground, th.ground.withValues(alpha: 0.92)]),
  );
  // lane lines converging to the horizon
  final line = Paint()
    ..color = th.fog.withValues(alpha: 0.16)
    ..strokeWidth = 1;
  for (var i = 1; i < 5; i++) {
    final xb = i * kWidth / 5;
    final xt = kWidth / 2 + (xb - kWidth / 2) * 0.35;
    c.drawLine(Offset(xt, hz), Offset(xb, h), line);
  }
  for (var i = 0; i < 6; i++) {
    final f = i / 6;
    final y = hz + math.pow(f, 1.7) * (h - hz);
    c.drawLine(Offset(0, y), Offset(kWidth, y), line..color = th.fog.withValues(alpha: 0.08));
  }
  // light pooling near the wall, then a soft vignette toward the edges
  final wallY = wallYFor(h);
  c.drawOval(
    Rect.fromCenter(center: Offset(kWidth / 2, wallY - 40), width: 360, height: 180),
    Paint()..shader = Gradient.radial(Offset(kWidth / 2, wallY - 40), 180, [const Color(0x18FFFFFF), const Color(0x00FFFFFF)]),
  );
  c.drawRect(
    Rect.fromLTWH(0, hz, kWidth, h - hz),
    Paint()..shader = Gradient.radial(Offset(kWidth / 2, h * 0.8), kWidth * 0.85, [const Color(0x00000000), const Color(0x66000000)]),
  );
}

// ---------- weather ----------
void drawWeather(Canvas c, String kind, double t, double h, double hz, int seedBase, {int count = 46}) {
  final bottom = h;
  final top = hz - 20;
  final span = bottom - top;
  final paint = Paint();
  final n = count.clamp(0, 46);
  for (var i = 0; i < n; i++) {
    final ox = Hash.unit(seedBase + i * 7) * kWidth;
    final speed = 0.4 + Hash.unit(seedBase + i * 13) * 0.8;
    final phase = Hash.unit(seedBase + i * 29);
    final y = top + ((phase + t * speed) % 1) * span;
    paint.color = const Color(0x55FFFFFF);
    switch (kind) {
      case 'rain':
        paint.color = const Color(0x449AD8FF);
        c.drawLine(Offset(ox, y), Offset(ox - 6, y + 18), paint..strokeWidth = 1);
        paint.strokeWidth = 0;
      case 'snow':
        paint.color = const Color(0x77FFFFFF);
        c.drawCircle(Offset(ox + math.sin(t * 0.8 + i) * 8, y), 1.4 + phase, paint);
      case 'embers':
        paint.color = Color.fromRGBO(255, 140, 60, 0.5);
        c.drawCircle(Offset(ox + math.sin(t + i) * 10, bottom - ((phase + t * speed) % 1) * span), 1.5, paint);
      case 'leaves':
        paint.color = const Color(0x55C6D96B);
        c.save();
        c.translate(ox + math.sin(t + i) * 14, y);
        c.rotate(t * speed + i);
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: 6, height: 3), paint);
        c.restore();
      case 'fog':
        paint.color = const Color(0x10FFFFFF);
        c.drawOval(Rect.fromCenter(center: Offset((ox + t * 8 * speed) % kWidth, hz + phase * 90), width: 120, height: 26), paint);
      case 'ash':
        paint.color = const Color(0x55B0B0B0);
        c.drawCircle(Offset(ox + math.sin(t * 0.6 + i) * 12, y), 1.6, paint);
      case 'spores':
        paint.color = const Color(0x4480B918);
        c.drawCircle(Offset(ox + math.sin(t + i) * 16, bottom - ((phase + t * speed * 0.6) % 1) * span), 1.8, paint);
      default:
        paint.color = Color.fromRGBO(255, 214, 10, 0.35 + 0.3 * math.sin(t * 3 + i));
        c.drawCircle(Offset(ox, top + phase * span * 0.5), 1.2, paint);
    }
  }
}


void drawZombie(Canvas c, Zombie z, double scale, double t, {required double wallY}) {
  c.save();
  c.translate(z.x, z.y);
  c.scale(scale);
  final r = z.r;
  final walk = math.sin(z.wob);
  final bodyH = z.body == 'fat' ? 0.9 : (z.body == 'tall' ? 1.25 : 1.0);
  final hover = z.fly ? -8 + math.sin(t * 3 + z.wob) * 2 : 0.0;
  final skinCol = z.hitFlash > 0 ? const Color(0xFFFFFFFF) : z.skin;
  final shade = Color.lerp(skinCol, const Color(0xFF000000), 0.35)!;
  final light = Color.lerp(skinCol, const Color(0xFFFFFFFF), 0.25)!;
  final clothShade = Color.lerp(z.cloth, const Color(0xFF000000), 0.35)!;
  // Scratch stroke, reconfigured at every draw site (limbs reuse the
  // same scratch paint in between, so never retain it across calls).
  final outlineW = math.max(1.2, r * 0.07);
  Paint outlinePaint() => _stroke(const Color(0xCC0A0A12), outlineW);

  // soft contact shadow
  c.drawOval(
    Rect.fromCenter(center: Offset(0, r * 0.12), width: r * 1.7, height: r * 0.55),
    _fill(const Color(0x66000000)),
  );

  // press toward the wall when attacking it
  if (z.y > wallY - z.r * 2) {
    c.translate(0, -math.max(0.0, 0.22 - z.attackT) * 16);
  }

  if (z.isBoss) {
    // boss presence: pulsing aura, ground ring and shoulder spikes
    final pulse = 0.85 + 0.15 * math.sin(t * (5 + z.bossStyle % 3));
    c.drawCircle(Offset(0, -r * 1.5), r * 2.3 * pulse, _fill(z.skin.withValues(alpha: 0.12)));
    c.drawCircle(Offset(0, -r * 1.5), r * 1.7, _fill(z.skin.withValues(alpha: 0.1)));
    c.drawOval(
      Rect.fromCenter(center: Offset(0, 0), width: r * 2.4, height: r * 0.6),
      _stroke([const Color(0x88FF4D6D), const Color(0x884CC9F0), const Color(0x889D4EDD), const Color(0x88FFD60A)][z.bossStyle % 4], 2),
    );
    final spike = Path()
      ..moveTo(-r * 0.6, -r * 1.9)
      ..lineTo(-r * 1.0, -r * 2.4)
      ..lineTo(-r * 0.2, -r * 2.1)
      ..close();
    final spike2 = Path()
      ..moveTo(r * 0.6, -r * 1.9)
      ..lineTo(r * 1.0, -r * 2.4)
      ..lineTo(r * 0.2, -r * 2.1)
      ..close();
    final spikePaint = _fill(const Color(0xFF1A1423));
    c.drawPath(spike, spikePaint);
    c.drawPath(spike2, spikePaint);
  }

  c.translate(0, hover);

  if (z.fly) {
    // tattered floating body with trailing wisps
    final body = Path()
      ..moveTo(-r * 0.62, -r * 2.3 * bodyH)
      ..quadraticBezierTo(-r * 1.0, -r * 1.0, -r * 0.45 + walk * 2, r * 0.1)
      ..lineTo(-r * 0.15, -r * 0.3)
      ..lineTo(r * 0.05, r * 0.05)
      ..lineTo(r * 0.35, -r * 0.3)
      ..quadraticBezierTo(r * 0.95, -r * 1.0, r * 0.62, -r * 2.3 * bodyH)
      ..close();
    c.drawPath(body, _fill(z.cloth.withValues(alpha: 0.92)));
    c.drawPath(body, outlinePaint());
    final armPaint = _stroke(skinCol, r * 0.2, cap: StrokeCap.round);
    c.drawLine(Offset(-r * 0.5, -r * 1.6 * bodyH), Offset(-r * 1.0, -r * 1.2 * bodyH + walk * 3), armPaint);
    c.drawLine(Offset(r * 0.5, -r * 1.6 * bodyH), Offset(r * 1.0, -r * 1.2 * bodyH - walk * 3), armPaint);
    _head(c, r, -r * 2.5 * bodyH, skinCol, shade, light, outlineW);
  } else if (z.body == 'crawler') {
    c.translate(0, r * 0.35);
    // dragging lower body
    c.drawOval(
      Rect.fromCenter(center: Offset(0, -r * 0.25), width: r * 1.1, height: r * 0.6),
      _fill(z.cloth),
    );
    final torso = RRect.fromRectAndRadius(
      Rect.fromLTWH(-r * 0.55, -r * 1.7, r * 1.1, r * 1.45),
      Radius.circular(r * 0.3),
    );
    c.drawRRect(torso, _fill(z.cloth));
    c.drawRRect(torso, outlinePaint());
    _limb(c, Offset(-r * 0.4, -r * 1.35), Offset(-r * 1.0, -r * 0.55 + walk * 4), skinCol, r * 0.16, handCol: light);
    _limb(c, Offset(r * 0.4, -r * 1.35), Offset(r * 1.0, -r * 0.55 - walk * 4), skinCol, r * 0.16, handCol: light);
    _head(c, r, -r * 2.0, skinCol, shade, light, outlineW);
    _accessory(c, z, r, -r * 2.0, bodyH);
  } else {
    // legs swinging with the walk cycle
    final swing = walk * r * 0.45;
    _limb(c, Offset(-r * 0.25, -r * 0.75), Offset(-r * 0.3 + swing, 0), z.cloth, r * 0.2, footCol: clothShade);
    _limb(c, Offset(r * 0.2, -r * 0.75), Offset(r * 0.28 - swing, 0), z.cloth, r * 0.2, footCol: clothShade);

    // torso with a tattered hem
    final torsoTop = -r * 2.05 * bodyH;
    final torsoBot = -r * 0.55;
    final torso = Path()
      ..moveTo(-r * 0.55, torsoTop + r * 0.25)
      ..quadraticBezierTo(-r * 0.62, torsoTop, 0, torsoTop)
      ..quadraticBezierTo(r * 0.62, torsoTop, r * 0.55, torsoTop + r * 0.25)
      ..lineTo(r * 0.5, torsoBot)
      ..lineTo(r * 0.25, torsoBot - r * 0.18)
      ..lineTo(0, torsoBot)
      ..lineTo(-r * 0.25, torsoBot - r * 0.18)
      ..lineTo(-r * 0.5, torsoBot)
      ..close();
    c.drawPath(torso, _fill(z.cloth));
    c.drawOval(
      Rect.fromCenter(center: Offset(r * 0.05, (torsoTop + torsoBot) / 2), width: r * 0.7, height: r * 0.9),
      _fill(clothShade.withValues(alpha: 0.5)),
    );
    c.drawPath(torso, outlinePaint());

    // arms reaching for the wall
    _limb(c, Offset(-r * 0.5, torsoTop + r * 0.35), Offset(-r * 1.05, torsoTop + r * 0.15 + walk * 3), skinCol, r * 0.16, handCol: light);
    _limb(c, Offset(r * 0.5, torsoTop + r * 0.35), Offset(r * 1.05, torsoTop + r * 0.15 - walk * 3), skinCol, r * 0.16, handCol: light);

    _head(c, r, -r * 2.35 * bodyH, skinCol, shade, light, outlineW);
    _accessory(c, z, r, -r * 2.35 * bodyH, bodyH);
  }

  if (z.phase) {
    c.drawCircle(Offset.zero, r * 2.6, _fill(const Color(0x2264B4F0)));
  }
  if (z.slow > 0) {
    c.drawCircle(Offset.zero, r * 2.4, _fill(const Color(0x334CC9F0)));
  }
  if (z.invulnT > 0) {
    c.drawCircle(Offset(0, -r * 1.3), r * 1.9, _fill(const Color(0x33DDE5FF)));
  }
  c.restore();
}

void _limb(Canvas c, Offset from, Offset to, Color col, double w, {Color? handCol, Color? footCol}) {
  final mid = Offset((from.dx + to.dx) / 2 + (to.dy - from.dy) * 0.15, (from.dy + to.dy) / 2 - w * 0.2);
  final path = Path()
    ..moveTo(from.dx, from.dy)
    ..quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy);
  c.drawPath(path, _stroke(const Color(0xCC0A0A12), w + 2, cap: StrokeCap.round));
  c.drawPath(path, _stroke(col, w, cap: StrokeCap.round));
  if (handCol != null) {
    c.drawCircle(to, w * 0.9, _fill(handCol));
    c.drawCircle(to, w * 0.9, _stroke(const Color(0xCC0A0A12), 1));
  }
  if (footCol != null) {
    c.drawOval(
      Rect.fromCenter(center: Offset(to.dx + w * 0.3, to.dy - w * 0.3), width: w * 1.6, height: w * 0.9),
      _fill(footCol),
    );
  }
}

void _head(Canvas c, double r, double headY, Color skin, Color shade, Color light, double outlineW) {
  final hr = r * 0.58;
  // jaw
  final jaw = Path()
    ..moveTo(-hr * 0.55, headY + hr * 0.35)
    ..lineTo(-hr * 0.35, headY + hr * 1.05)
    ..lineTo(hr * 0.35, headY + hr * 1.05)
    ..lineTo(hr * 0.55, headY + hr * 0.35)
    ..close();
  c.drawPath(jaw, _fill(shade));
  // skull with a soft highlight
  c.drawCircle(Offset(0, headY), hr, _fill(skin));
  c.drawArc(
    Rect.fromCircle(center: Offset(-hr * 0.2, headY - hr * 0.2), radius: hr * 0.7),
    math.pi * 0.9,
    math.pi * 0.9,
    true,
    _fill(light.withValues(alpha: 0.35)),
  );
  c.drawCircle(Offset(0, headY), hr, _stroke(const Color(0xCC0A0A12), outlineW));
  // glowing eyes
  final glow = _fill(const Color(0x44FF2D2D));
  c.drawCircle(Offset(-hr * 0.3, headY - hr * 0.1), hr * 0.3, glow);
  c.drawCircle(Offset(hr * 0.3, headY - hr * 0.1), hr * 0.3, glow);
  final eye = _fill(const Color(0xFFFF2D2D));
  c.drawCircle(Offset(-hr * 0.3, headY - hr * 0.1), hr * 0.14, eye);
  c.drawCircle(Offset(hr * 0.3, headY - hr * 0.1), hr * 0.14, eye);
  // teeth
  final teeth = _fill(const Color(0xFFE8E2D0));
  for (var i = -1; i <= 1; i++) {
    c.drawRect(Rect.fromLTWH(i * hr * 0.28 - hr * 0.09, headY + hr * 0.45, hr * 0.18, hr * 0.3), teeth);
  }
}

void _accessory(Canvas c, Zombie z, double r, double headY, double bodyH) {
  const darkCol = Color(0xFF2B2D42);
  switch (z.acc) {
    case 'helmet':
      c.drawArc(Rect.fromCircle(center: Offset(0, headY), radius: r * 0.62), math.pi, math.pi, false, _stroke(darkCol, 3));
    case 'cone':
      final p = Path()
        ..moveTo(-r * 0.5, headY - r * 0.3)
        ..lineTo(0, headY - r * 1.3)
        ..lineTo(r * 0.5, headY - r * 0.3)
        ..close();
      c.drawPath(p, _fill(const Color(0xFFF77F00)));
    case 'shield':
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-r * 0.5, -r * 1.8 * bodyH, r * 1.0, r * 1.2), Radius.circular(3)),
        _fill(const Color(0xFF8D99AE)),
      );
      c.drawRect(Rect.fromLTWH(-r * 0.35, -r * 1.6 * bodyH, r * 0.7, r * 0.12), _fill(const Color(0xFF5C677D)));
    case 'bomb':
      c.drawCircle(Offset(r * 0.3, -r * 1.1), r * 0.35, _fill(const Color(0xFFC1121F)));
      c.drawRect(Rect.fromLTWH(r * 0.3, -r * 1.55, r * 0.08, r * 0.2), _fill(darkCol));
    case 'horn':
      final p = Path()
        ..moveTo(-r * 0.4, headY - r * 0.45)
        ..lineTo(-r * 0.8, headY - r * 1.0)
        ..lineTo(-r * 0.2, headY - r * 0.55)
        ..close();
      c.drawPath(p, _fill(darkCol));
      final p2 = Path()
        ..moveTo(r * 0.4, headY - r * 0.45)
        ..lineTo(r * 0.8, headY - r * 1.0)
        ..lineTo(r * 0.2, headY - r * 0.55)
        ..close();
      c.drawPath(p2, _fill(darkCol));
    case 'cape':
      final p = Path()
        ..moveTo(-r * 0.5, -r * 1.9 * bodyH)
        ..lineTo(-r * 0.8, -r * 0.2)
        ..lineTo(r * 0.8, -r * 0.2)
        ..lineTo(r * 0.5, -r * 1.9 * bodyH)
        ..close();
      c.drawPath(p, _fill(const Color(0xFF3C096C)));
    case 'crown':
      final p = Path()
        ..moveTo(-r * 0.45, headY - r * 0.45)
        ..lineTo(-r * 0.45, headY - r * 0.9)
        ..lineTo(-r * 0.22, headY - r * 0.62)
        ..lineTo(0, headY - r * 1.0)
        ..lineTo(r * 0.22, headY - r * 0.62)
        ..lineTo(r * 0.45, headY - r * 0.9)
        ..lineTo(r * 0.45, headY - r * 0.45)
        ..close();
      c.drawPath(p, _fill(const Color(0xFFFFD60A)));
  }
}

// ---------- soldier ----------
void drawSoldier(Canvas c, double x, double y, Profile profile, double t, {bool dead = false}) {
  final skin = profile.skinData;
  c.save();
  c.translate(x, y);
  if (dead) c.rotate(1.4);
  // shadow
  c.drawOval(Rect.fromCenter(center: Offset(0, 6), width: 34, height: 10), _fill(const Color(0x66000000)));
  final bodyPaint = Paint()..color = skin.body;
  final trimPaint = Paint()..color = skin.trim;
  if (skin.aura) {
    c.drawCircle(Offset(0, -20), 26, _fill(skin.trim.withValues(alpha: 0.25)));
  }
  // legs and boots
  c.drawRect(const Rect.fromLTWH(-8, -12, 6, 14), trimPaint);
  c.drawRect(const Rect.fromLTWH(2, -12, 6, 14), trimPaint);
  c.drawRect(const Rect.fromLTWH(-9, -2, 8, 4), _fill(const Color(0xFF1A1A24)));
  c.drawRect(const Rect.fromLTWH(1, -2, 8, 4), _fill(const Color(0xFF1A1A24)));
  // backpack behind the torso
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-8, -30, 16, 13), const Radius.circular(3)), _fill(trimPaint.color.withValues(alpha: 0.85)));
  // torso
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-10, -34, 20, 24), const Radius.circular(4)), bodyPaint);
  // belt
  c.drawRect(const Rect.fromLTWH(-10, -16, 20, 3), _fill(const Color(0xFF1A1A24)));
  // arms holding the gun
  c.drawRect(const Rect.fromLTWH(-13, -30, 6, 12), bodyPaint);
  c.drawRect(const Rect.fromLTWH(7, -30, 6, 12), bodyPaint);
  // head
  c.drawCircle(const Offset(0, -40), 7, _fill(const Color(0xFFC6A27E)));
  // helmet
  c.drawArc(Rect.fromCircle(center: const Offset(0, -41), radius: 8), math.pi, math.pi, true, bodyPaint);
  // gun pointing up, with recoil and a muzzle flash
  final firing = math.sin(t * 20) > 0.6;
  final recoil = firing ? 2.0 : 0.0;
  c.drawRect(Rect.fromLTWH(-1.5, -58 + recoil, 3, 20), _fill(const Color(0xFF343A40)));
  c.drawRect(Rect.fromLTWH(-2.5, -44 + recoil, 5, 6), trimPaint);
  if (firing) {
    c.drawCircle(Offset(0, -60 + recoil), 5, _fill(const Color(0x55FFD60A)));
    final flash = Path()
      ..moveTo(0, -64 + recoil)
      ..lineTo(-4, -58 + recoil)
      ..lineTo(0, -53 + recoil)
      ..lineTo(4, -58 + recoil)
      ..close();
    c.drawPath(flash, _fill(const Color(0xCCFFD60A)));
  }
  c.restore();
}

// ---------- wall ----------
void drawWall(Canvas c, int tier, double hpFrac, double width, double h, {required double wallY}) {
  final wt = wallForTier(tier);
  final x0 = 0.0;
  final y = wallY - h;
  final rect = Rect.fromLTWH(x0, y, width, h);
  c.save();
  // contact shadow so the wall stands off the ground
  c.drawRect(Rect.fromLTWH(0, wallY - 4, width, 22), _fill(const Color(0x77000000)));
  switch (wt.style) {
    case 0: // fence
      for (var i = 0; i < 10; i++) {
        final x = i * width / 10 + 4;
        c.drawRect(Rect.fromLTWH(x, y - 8, 8, h + 8), _fill(i.isEven ? wt.a : wt.b));
        final p = Path()
          ..moveTo(x, y - 8)
          ..lineTo(x + 4, y - 16)
          ..lineTo(x + 8, y - 8)
          ..close();
        c.drawPath(p, _fill(wt.a));
      }
      c.drawRect(Rect.fromLTWH(0, y + h * 0.4, width, 5), _fill(wt.b));
    case 1: // sandbags
      for (var row = 0; row < 3; row++) {
        for (var i = 0; i < 12; i++) {
          final x = i * width / 12 + (row.isOdd ? width / 24 : 0);
          c.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x, y + row * h / 3, width / 12 - 2, h / 3 - 1), const Radius.circular(4)),
            _fill(row.isEven ? wt.a : wt.b),
          );
        }
      }
    case 2: // masonry
      c.drawRect(rect, _fill(wt.b));
      for (var row = 0; row < 4; row++) {
        for (var i = 0; i < 8; i++) {
          final x = i * width / 8 + (row.isOdd ? width / 16 : 0);
          c.drawRect(Rect.fromLTWH(x + 1, y + row * h / 4 + 1, width / 8 - 2, h / 4 - 2), _fill(wt.a));
        }
      }
    case 3: // barrier
      c.drawRect(rect, _fill(wt.b));
      for (var i = 0; i < 5; i++) {
        c.drawRect(Rect.fromLTWH(i * width / 5 + 2, y + 4, width / 5 - 4, h - 8), _fill(wt.a));
      }
      c.drawRect(Rect.fromLTWH(0, y + h * 0.5 - 2, width, 4), _fill(wt.b));
    case 4: // plates
      c.drawRect(rect, _fill(wt.b));
      for (var i = 0; i < 6; i++) {
        final r = RRect.fromRectAndRadius(Rect.fromLTWH(i * width / 6 + 2, y + 2, width / 6 - 4, h - 4), const Radius.circular(3));
        c.drawRRect(r, _fill(wt.a));
        for (var k = 0; k < 2; k++) {
          c.drawCircle(Offset(i * width / 6 + 8, y + 8 + k * (h - 16)), 1.5, _fill(wt.b));
        }
      }
    case 5: // bunker
      c.drawRect(rect, _fill(wt.b));
      c.drawRect(Rect.fromLTWH(0, y, width, 6), _fill(wt.a));
      for (var i = 0; i < 4; i++) {
        c.drawRect(Rect.fromLTWH(i * width / 4 + 4, y + 10, width / 4 - 8, 6), _fill(wt.a.withValues(alpha: 0.7)));
      }
      c.drawRect(Rect.fromLTWH(0, y + h - 5, width, 5), _fill(wt.a));
    case 6: // energy
      c.drawRect(rect, _fill(wt.b.withValues(alpha: 0.35)));
      final glow = Paint()
        ..color = wt.a.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (var i = 0; i < 5; i++) {
        final yy = y + i * h / 5;
        c.drawLine(Offset(0, yy), Offset(width, yy), glow..color = wt.a.withValues(alpha: 0.3 + i * 0.1));
      }
      c.drawRect(rect, glow..strokeWidth = 3);
  }
  // top rim light
  c.drawRect(Rect.fromLTWH(0, y, width, 2), _fill(const Color(0x66FFFFFF)));
  // damage overlay
  if (hpFrac < 0.99) {
    c.drawRect(
      Rect.fromLTWH(0, y, width * (1 - hpFrac), h),
      _fill(const Color(0x66000000)),
    );
    final crackP = Paint()
      ..color = const Color(0xAA000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final n = ((1 - hpFrac) * 10).round();
    for (var i = 0; i < n; i++) {
      final cx = Hash.unit(i * 3 + 1) * width;
      final cy = y + Hash.unit(i * 7 + 2) * h;
      final p = Path()
        ..moveTo(cx, cy)
        ..lineTo(cx + 6, cy + 5)
        ..lineTo(cx + 2, cy + 12)
        ..lineTo(cx + 9, cy + 14);
      c.drawPath(p, crackP);
    }
  }
  c.restore();
}

// ---------- turrets ----------
void drawTurret(Canvas c, double x, double t, {required double wallY}) {
  c.save();
  c.translate(x, wallY);
  c.drawRect(const Rect.fromLTWH(-8, -16, 16, 16), _fill(const Color(0xFF495057)));
  c.drawCircle(Offset.zero, 8, _fill(const Color(0xFF6C757D)));
  c.save();
  c.rotate(math.sin(t * 1.7) * 0.2);
  c.drawRect(const Rect.fromLTWH(-2, -30, 4, 16), _fill(const Color(0xFF343A40)));
  c.restore();
  c.drawCircle(const Offset(0, -18), 3, _fill(const Color(0xFFFFD60A)));
  c.restore();
}

// ---------- gate ----------
void drawGate(Canvas c, Gate g, double hpFrac) {
  final rect = Rect.fromLTWH(g.x, g.y, g.w, g.h);
  c.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), _fill(const Color(0x554CC9F0)));
  c.drawRRect(
    RRect.fromRectAndRadius(rect, const Radius.circular(6)),
    Paint()
      ..color = const Color(0xFFBDE0FE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  // shine
  final shine = Path()
    ..moveTo(g.x + g.w * 0.15, g.y + 6)
    ..lineTo(g.x + g.w * 0.45, g.y + 6)
    ..lineTo(g.x + g.w * 0.2, g.y + g.h - 6)
    ..lineTo(g.x + g.w * 0.05, g.y + g.h - 6)
    ..close();
  c.drawPath(shine, _fill(const Color(0x33FFFFFF)));
  final label = switch (g.kind) {
    'heal' => '+HP',
    'coins' => 'COIN',
    'nuke' => 'NUKE',
    'buff' => 'x2',
    _ => 'ICE',
  };
  final tp = textPainter(label, const Color(0xFFFFFFFF), 11);
  tp.paint(c, Offset(g.x + g.w / 2 - tp.width / 2, g.y + g.h / 2 - tp.height / 2));
  if (hpFrac < 1) {
    c.drawRect(
      Rect.fromLTWH(g.x, g.y + g.h - 3, g.w * hpFrac, 3),
      _fill(const Color(0xFF4CC9F0)),
    );
  }
  final cracks = ((1 - hpFrac) * 5).round();
  final cp = Paint()
    ..color = const Color(0xAAFFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1;
  for (var i = 0; i < cracks; i++) {
    final x = g.x + Hash.unit(i * 11) * g.w;
    final p = Path()
      ..moveTo(x, g.y + 4)
      ..lineTo(x + 4, g.y + g.h * 0.5)
      ..lineTo(x - 2, g.y + g.h - 4);
    c.drawPath(p, cp);
  }
}
