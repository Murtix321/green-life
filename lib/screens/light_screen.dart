import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/care_db.dart';
import '../services/light.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/page.dart';
import '../widgets/paper.dart';
import '../widgets/plant_visual.dart';

/// Telefonun ışık sensörüyle bir yerin aydınlığını ölçer.
class LightScreen extends StatefulWidget {
  const LightScreen({super.key});

  @override
  State<LightScreen> createState() => _LightScreenState();
}

class _LightScreenState extends State<LightScreen> {
  StreamSubscription<double>? _sub;
  double? _lux;
  double? _held;
  bool _failed = false;
  bool _silent = false;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    // Bazı telefonlar ışık değişene kadar değer göndermez.
    _wait = Timer(const Duration(seconds: 4), () {
      if (mounted && _lux == null) setState(() => _silent = true);
    });
    _sub = LightMeter.lux().listen(
      (v) {
        if (mounted) setState(() => _lux = v);
      },
      onError: (_) {
        if (mounted) setState(() => _failed = true);
      },
    );
  }

  @override
  void dispose() {
    _wait?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final lux = _held ?? _lux;
    final level = lux == null ? null : LightLevel.of(lux);
    final mine = level == null ? const [] : store.plants.where((p) => level.suits(p.light)).take(3).toList();
    final ideas = level == null || mine.length >= 3
        ? const <CareInfo>[]
        : CareDb.all
            .where((c) => c.image != null && level.suits(c.light) && !mine.any((p) => p.scientific == c.scientific))
            .take(3 - mine.length)
            .toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const PageTitle('Işık ölçer', note: 'Bitkinin yerinde, ekran pencereye baksın.', color: GL.paper),
          const SizedBox(height: 16),
          PaperCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: _needle(lux ?? 0)),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => CustomPaint(painter: _Gauge(v)),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Loş', style: TextStyle(fontFamily: GL.serif, fontWeight: FontWeight.w700)),
                      Text('Orta', style: TextStyle(fontFamily: GL.serif, fontWeight: FontWeight.w700)),
                      Text('Güneş', style: TextStyle(fontFamily: GL.serif, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (_failed)
                  const Text('Bu telefonda ışık sensörü okunamadı.', key: ValueKey('light-failed'), textAlign: TextAlign.center)
                else ...[
                  Text(lux == null ? 'Ölçülüyor…' : '${lux.round()} lüks', style: GL.title.copyWith(fontSize: 38)),
                  if (lux == null && _silent)
                    const Text('Sensörden henüz değer gelmedi. Telefonu ışığa doğru biraz hareket ettir.', textAlign: TextAlign.center),
                  Text(level == null ? '' : '${level.text} (yaklaşık)', style: GL.note.copyWith(color: GL.greenDark)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          InkButton(
            key: const ValueKey('light-hold'),
            label: _held == null ? 'Ölçümü sabitle' : 'Yeniden ölç',
            color: GL.orange,
            ink: GL.ink,
            onTap: _lux == null
                ? null
                : () {
                    setState(() => _held = _held == null ? _lux : null);
                    if (_held != null) store.earn(Stamp.light);
                  },
          ),
          if (mine.isNotEmpty || ideas.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Buraya yakışanlar', style: GL.heading.copyWith(color: GL.cream)),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final p in mine) _snap(PlantVisual(p), p.name),
                for (final c in ideas) _snap(Image.asset(c.image!, fit: BoxFit.contain), '${c.trName.split(' (').first} (fikir)'),
                for (var i = mine.length + ideas.length; i < 3; i++) const Expanded(child: SizedBox()),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// 10 lüks → 0, 50.000 lüks → 1 (logaritmik).
  static double _needle(double lux) {
    // Loş < 500 lüks ilk üçte bir, 500–5000 orta, üstü güneş.
    if (lux <= 500) return (lux / 500) / 3;
    if (lux <= 5000) return 1 / 3 + (lux - 500) / 4500 / 3;
    return (2 / 3 + math.log(lux / 5000) / math.ln10 / 3).clamp(0, 1).toDouble();
  }

  Widget _snap(Widget image, String name) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: PaperCard(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                SizedBox(height: 84, child: image),
                Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: GL.note.copyWith(fontSize: 17, height: 1)),
              ],
            ),
          ),
        ),
      );
}

class _Gauge extends CustomPainter {
  final double value;
  _Gauge(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height - 12);
    final r = math.min(size.width / 2 - 16, size.height - 30);
    final rect = Rect.fromCircle(center: c, radius: r);
    const colors = [GL.green, Color(0xFF8DB58F), GL.orange];
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
          rect,
          math.pi + i * math.pi / 3 + .02,
          math.pi / 3 - .04,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 24
            ..color = colors[i]);
    }
    final a = math.pi + math.pi * value.clamp(0, 1);
    canvas.drawLine(
        c,
        c + Offset(math.cos(a), math.sin(a)) * (r - 4),
        Paint()
          ..color = GL.ink
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(c, 11, Paint()..color = GL.ink);
  }

  @override
  bool shouldRepaint(covariant _Gauge old) => old.value != value;
}
