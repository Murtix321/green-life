import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/store.dart';
import '../theme.dart';

/// Kazanılan damgalar mürekkeple basılı, kazanılmayanlar kesik çizgili.
class StampBoard extends StatelessWidget {
  final Set<Stamp> earned;
  const StampBoard({super.key, required this.earned});

  static const _icons = [
    Icons.eco_rounded,
    Icons.looks_one_rounded,
    Icons.calendar_month_rounded,
    Icons.healing_rounded,
    Icons.wb_sunny_rounded,
    Icons.yard_rounded,
  ];
  static const _inks = [GL.brick, GL.green, GL.brick, GL.green, GL.brick, GL.green];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = (c.maxWidth - 20) / 3;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < Stamp.values.length; i++)
              SizedBox(width: w, child: _StampMark(Stamp.values[i], earned.contains(Stamp.values[i]), _icons[i], _inks[i], i)),
          ],
        );
      },
    );
  }
}

class _StampMark extends StatelessWidget {
  final Stamp stamp;
  final bool on;
  final IconData icon;
  final Color ink;
  final int i;
  const _StampMark(this.stamp, this.on, this.icon, this.ink, this.i);

  @override
  Widget build(BuildContext context) {
    final color = on ? ink : const Color(0xFF7A6A48);
    return Semantics(
      label: '${stamp.label}: ${on ? 'kazanıldı' : stamp.hint}',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        // Damga basılır gibi büyükten küçülür.
        tween: Tween(begin: on ? 1.35 : 1, end: 1),
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
        child: Transform.rotate(
          angle: on ? (i.isEven ? -.12 : .1) : 0,
          child: AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _Ring(color, on),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(on ? icon : Icons.lock_outline_rounded, color: color, size: 30),
                      const SizedBox(height: 2),
                      Text(stamp.label, style: TextStyle(fontFamily: GL.serif, fontWeight: FontWeight.w700, fontSize: 13, color: color)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  final Color color;
  final bool solid;
  _Ring(this.color, this.solid);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 2;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = solid ? 3 : 1.6;
    if (solid) {
      canvas.drawCircle(c, r, p);
      canvas.drawCircle(c, r - 6, p..strokeWidth = 1);
    } else {
      const n = 26;
      for (var i = 0; i < n; i++) {
        canvas.drawArc(Rect.fromCircle(center: c, radius: r), i * 2 * math.pi / n, math.pi / n, false, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Ring old) => old.color != color || old.solid != solid;
}
