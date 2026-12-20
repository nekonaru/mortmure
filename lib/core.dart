// Core constants and math helpers for Mortmure.
import 'dart:math' as math;

/// The game is laid out in a fixed 400 unit wide design space.
const double kWidth = 400;

/// Base design height (portrait 16:9). Taller phones get extra sky.
const double kBaseHeight = 720;

const double kWallH = 54;

// Vertical layout is anchored to the bottom edge, so the zombie lane is
// exactly 310 design units on every aspect ratio instead of shrinking on
// tall phones. At the base 16:9 height (720) these match the original
// layout: wall 560, player 678, horizon 250.
const double kWallBottomGap = 160;
const double kPlayerBottomGap = 42;
const double kHorizonFromBottom = 470;

double wallYFor(double height) => height - kWallBottomGap;
double playerYFor(double height) => height - kPlayerBottomGap;
double horizonY(double height) => height - kHorizonFromBottom;

double perspective(double y, double hz, double wallY) {
  final span = wallY - hz;
  final t = span <= 0 ? 1.0 : ((y - hz) / span).clamp(0.0, 1.0);
  return 0.62 + 0.38 * t;
}

/// Screen space for a phone: width / height in logical pixels.
class GameViewport {
  const GameViewport(this.width, this.height);
  final double width;
  final double height;

  /// Design height for this aspect ratio.
  double get gameHeight => math.max(kBaseHeight, kWidth * height / width);

  /// Pixels per game unit.
  double get scale => width / kWidth;

  double get horizon => horizonY(gameHeight);
}

/// Deterministic hash based RNG used for level layouts.
class Hash {
  static int mix(int x) {
    x = (x ^ (x >> 16)) * 0x7feb352d & 0x7fffffff;
    x = (x ^ (x >> 15)) * 0x846ca68b & 0x7fffffff;
    return x ^ (x >> 16);
  }

  /// Stable pseudo random number in [0,1) from an integer seed.
  static double unit(int seed) => mix(seed) / 0x80000000;
}

math.Random _rnd = math.Random();

/// Re-seeds the shared RNG. Tests use it to make battles reproducible.
void seedRandom(int seed) => _rnd = math.Random(seed);

double rand(double a, double b) => a + _rnd.nextDouble() * (b - a);

int randInt(int a, int b) => a + _rnd.nextInt(b - a + 1);

T pickOne<T>(List<T> list) => list[_rnd.nextInt(list.length)];

double clamp(double v, double a, double b) => v < a ? a : (v > b ? b : v);

double lerp(double a, double b, double t) => a + (b - a) * t;

/// Compact number formatting: 1250 -> 1.25K, 3.4e6 -> 3.4M.
String compact(num v) {
  final d = v.toDouble();
  if (d < 1000) return d.round().toString();
  if (d < 1000000) {
    final x = d / 1000;
    return '${x >= 100 ? x.round() : _trim(x)}K';
  }
  if (d < 1000000000) return '${_trim(d / 1000000)}M';
  return '${_trim(d / 1000000000)}B';
}

String _trim(double x) {
  final s = x.toStringAsFixed(x >= 10 ? 1 : 2);
  return s.replaceFirst(RegExp(r'\.?0+$'), '');
}

String clock(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
