// Shared UI building blocks.
import 'package:flutter/material.dart';

const Color kBg = Color(0xFF0B0B16);
const Color kPanel = Color(0xFF171728);
const Color kPanel2 = Color(0xFF20203A);
const Color kGold = Color(0xFFFFD60A);
const Color kGem = Color(0xFF4CC9F0);
const Color kGreen = Color(0xFF06D6A0);
const Color kRed = Color(0xFFFF4D6D);
const Color kPurple = Color(0xFF9D4EDD);
const Color kBlue = Color(0xFF3A86FF);

class ChunkyButton extends StatelessWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.color,
    this.onTap,
    this.height = 46,
    this.icon,
    this.sub,
    this.enabled = true,
    this.fontSize = 15,
  });
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final double height;
  final IconData? icon;
  final String? sub;
  final bool enabled;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = enabled ? color : const Color(0xFF3A3A4A);
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(12),
          border: Border(bottom: BorderSide(color: _darken(c), width: 4)),
          boxShadow: [BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: fontSize + 4),
              const SizedBox(width: 6),
            ],
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: fontSize, letterSpacing: 0.6),
                ),
                if (sub != null)
                  Text(sub!, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w700, fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _darken(Color c) => Color.lerp(c, Colors.black, 0.35)!;
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.color = kPanel, this.padding = const EdgeInsets.all(14), this.border});
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        border: border == null ? null : Border.all(color: border!, width: 1.5),
      ),
      child: child,
    );
  }
}

class CurrencyChip extends StatelessWidget {
  const CurrencyChip({super.key, required this.icon, required this.value, required this.color, this.onTap});
  final IconData icon;
  final int value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: kPanel2, borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.5))),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(_fmt(value), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  static String _fmt(int v) {
    if (v < 1000) return '$v';
    if (v < 1000000) {
      final x = v / 1000;
      return '${x.toStringAsFixed(x >= 100 ? 0 : 1)}K';
    }
    return '${(v / 1000000).toStringAsFixed(1)}M';
  }
}

class ModalShell extends StatelessWidget {
  const ModalShell({super.key, required this.title, required this.child, this.color = kPurple, this.onClose});
  final String title;
  final Widget child;
  final Color color;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClose,
      child: Container(
        color: Colors.black.withValues(alpha: 0.7),
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            width: 330,
            constraints: const BoxConstraints(maxHeight: 560),
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: kPanel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.6), width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
                      ),
                      IconButton(onPressed: onClose, icon: const Icon(Icons.close, color: Colors.white70)),
                    ],
                  ),
                ),
                Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(14), child: child)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
