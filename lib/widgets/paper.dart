import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Yuvarlak köşeli, yumuşak gölgeli beyaz kart.
class PaperCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color fill;
  final VoidCallback? onTap;

  const PaperCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 22,
    this.fill = GL.paper,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    Widget box = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: r,
        boxShadow: const [BoxShadow(color: Color(0x261E3C28), blurRadius: 16, offset: Offset(0, 7), spreadRadius: -5)],
      ),
      child: Material(type: MaterialType.transparency, child: Padding(padding: padding, child: child)),
    );
    if (onTap == null) return box;
    return Pressable(onTap: onTap!, child: box);
  }
}

/// Basınca hafifçe küçülen dokunma efekti.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const Pressable({super.key, required this.child, required this.onTap});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 150),
        child: widget.child,
      ),
    );
  }
}

/// Sayfa zemini.
class PaperBackground extends StatelessWidget {
  final Color color;
  final Widget child;
  const PaperBackground({super.key, this.color = GL.paperDeep, required this.child});

  @override
  Widget build(BuildContext context) => ColoredBox(color: color, child: SizedBox.expand(child: child));
}

/// Yuvarlak kâğıt ikon düğmesi.
class InkIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  const InkIconButton({super.key, required this.icon, required this.tooltip, required this.onTap, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: PaperCard(
          radius: size / 2,
          padding: EdgeInsets.zero,
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: Icon(icon, size: 21, color: GL.ink)),
        ),
      ),
    );
  }
}

/// Orman yeşili ana düğme.
class InkButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? leading;
  final bool busy;
  final double height;
  final Color color;
  final Color ink;

  const InkButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.leading,
    this.busy = false,
    this.height = 52,
    this.color = GL.green,
    this.ink = GL.paper,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: FilledButton(
        onPressed: busy ? null : onTap,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: ink,
          disabledBackgroundColor: color.withOpacity(.75),
          disabledForegroundColor: ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          textStyle: const TextStyle(fontFamily: GL.font, fontWeight: FontWeight.w800, fontSize: 17),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: busy
              ? const SizedBox(
                  key: ValueKey('busy'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
              : Row(
                  key: ValueKey(label),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[leading!, const SizedBox(width: 10)],
                    if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
                    Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Yukarı süzülerek beliren içerik.
class Rise extends StatefulWidget {
  final Widget child;
  final int delay;
  const Rise({super.key, required this.child, this.delay = 0});

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .1), end: Offset.zero).animate(a),
        child: widget.child,
      ),
    );
  }
}

/// Hafifçe yukarı aşağı süzülme (bitki görselleri için).
class FloatY extends StatefulWidget {
  final Widget child;
  final double amount;
  const FloatY({super.key, required this.child, this.amount = 6});

  @override
  State<FloatY> createState() => _FloatYState();
}

class _FloatYState extends State<FloatY> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void initState() {
    super.initState();
    _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -widget.amount * (0.5 - 0.5 * math.cos(_c.value * 2 * math.pi))),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Defter ayraçları gibi sekme seçici.
class TabStrip extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const TabStrip({super.key, required this.labels, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == index,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  height: 44,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == index ? GL.green : GL.paper,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(labels[i],
                      maxLines: 1,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: i == index ? Colors.white : GL.ink)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Animasyonlu tik kutusu (bakım görevleri).
class CheckCircle extends StatelessWidget {
  final bool done;
  final VoidCallback? onTap;
  final String label;
  const CheckCircle({super.key, required this.done, required this.onTap, required this.label});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: done,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 30,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutBack,
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: done ? GL.green : GL.paper,
            boxShadow: const [BoxShadow(color: Color(0x1F14321E), blurRadius: 12, offset: Offset(0, 5))],
          ),
          child: Icon(Icons.check_rounded, size: 24, color: done ? Colors.white : GL.green),
        ),
      ),
    );
  }
}

void showGLSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text, style: const TextStyle(fontFamily: GL.font)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ));
}

/// Alt sayfa (bottom sheet) için kâğıt kap.
class PaperSheet extends StatelessWidget {
  final Widget child;
  const PaperSheet({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: GL.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(top: false, child: child),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.only(top: 10, bottom: 12),
          decoration: BoxDecoration(color: GL.ink.withOpacity(.2), borderRadius: BorderRadius.circular(2)),
        ),
      );
}
