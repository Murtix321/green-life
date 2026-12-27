import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Süs sukulenti (üstten görünüm, çizim). Dokunmaları engellemez.
class Rosette extends StatelessWidget {
  final double size;
  final double turns;
  final bool blue;
  const Rosette({super.key, required this.size, this.turns = 0, this.blue = false});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: RotationTransition(
            turns: AlwaysStoppedAnimation(turns),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x400A1E0F), blurRadius: 22, spreadRadius: -14, offset: Offset(0, 14))],
              ),
              child: Image.asset('assets/deco/rozet${blue ? 2 : 1}.webp', width: size, height: size),
            ),
          ),
        ),
      );
}

/// Yeşil zemin üstünde "‹ Geri".
class BackLink extends StatelessWidget {
  const BackLink({super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Geri',
        child: TextButton.icon(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(48, 48)),
          icon: const Icon(Icons.chevron_left_rounded),
          label: const Text('Geri', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
      );
}

/// Yeşil zemin üstünde yarı saydam yuvarlak düğme.
class GlassButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const GlassButton({super.key, required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(backgroundColor: const Color(0x2EFFFFFF), foregroundColor: Colors.white),
        icon: Icon(icon, size: 22),
      );
}

/// Yeşil başlıklı ekranlarda durum çubuğu simgeleri açık renk olur.
class LightStatusBar extends StatelessWidget {
  final Widget child;
  const LightStatusBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: child,
      );
}

/// Yeşil kart üstündeki su / sıcaklık / ışık simgeleri.
class CareIcons extends StatelessWidget {
  const CareIcons({super.key});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final i in const [Icons.water_drop_outlined, Icons.thermostat_rounded, Icons.wb_sunny_outlined])
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(right: 7),
              decoration: BoxDecoration(color: const Color(0x24FFFFFF), borderRadius: BorderRadius.circular(11)),
              child: Icon(i, size: 17, color: Colors.white),
            ),
        ],
      );
}

/// Beyaz, üstü yuvarlak panel.
BoxDecoration sheetDecoration([Color color = GL.paperDeep]) =>
    BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(36)));
