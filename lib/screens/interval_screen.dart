import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/care_db.dart';
import '../models/care.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/garden.dart';
import '../widgets/paper.dart';
import '../widgets/plant_visual.dart';

/// Sulama kadranı: bitkinin çevresindeki sayılardan kaç günde bir sulanacağı seçilir.
class IntervalScreen extends StatefulWidget {
  final String plantId;
  const IntervalScreen({super.key, required this.plantId});

  @override
  State<IntervalScreen> createState() => _IntervalScreenState();
}

class _IntervalScreenState extends State<IntervalScreen> {
  static const _count = 11;
  int? _days;
  int _start = 2;

  void _select(int d) => setState(() {
        _days = d.clamp(1, 60);
        if (_days! < _start) _start = _days!;
        if (_days! >= _start + _count) _start = _days! - _count + 1;
      });

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = store.byId(widget.plantId);
    if (p == null) return const Scaffold(body: SizedBox.shrink());
    if (_days == null) {
      _days = p.waterEveryDays;
      _start = math.max(1, p.waterEveryDays - 5);
    }
    final days = _days!;
    final rec = CareDb.match(p.scientific)?.waterEveryDays ?? p.waterEveryDays;
    final presets = [(math.max(1, rec - 3), 'Sık'), (rec, 'Önerilen'), (rec + 4, 'Seyrek')];

    return Scaffold(
      backgroundColor: GL.sage,
      body: LightStatusBar(
        child: Stack(
          children: [
            const Positioned(right: -70, bottom: -40, child: Rosette(size: 210, turns: .05, blue: true)),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                children: [
                  const Align(alignment: Alignment.centerLeft, child: BackLink()),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 24, 18, 20),
                    decoration: BoxDecoration(color: GL.paperDeep, borderRadius: BorderRadius.circular(36)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('${p.name} kaç günde bir su içsin?', style: GL.title.copyWith(fontSize: 28, color: GL.green)),
                        const SizedBox(height: 8),
                        Text('Önerimiz $rec günde bir.', style: const TextStyle(fontSize: 15, color: GL.muted)),
                        const SizedBox(height: 14),
                        LayoutBuilder(builder: (context, box) => _dial(p.name, PlantVisual(p), box.maxWidth, days)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              key: const ValueKey('interval-less'),
                              tooltip: 'Azalt',
                              onPressed: () => _select(days - 1),
                              icon: const Icon(Icons.remove_rounded),
                            ),
                            Text('$days gün', key: const ValueKey('interval-value'), style: GL.heading),
                            IconButton(
                              key: const ValueKey('interval-more'),
                              tooltip: 'Arttır',
                              onPressed: () => _select(days + 1),
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final (d, label) in presets)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: GestureDetector(
                                    onTap: () => _select(d),
                                    child: Column(
                                      children: [
                                        Container(
                                          height: 34,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                              color: days == d ? GL.green : GL.line, borderRadius: BorderRadius.circular(20)),
                                          child: Text('$d gün',
                                              style: TextStyle(fontWeight: FontWeight.w800, color: days == d ? Colors.white : GL.ink)),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(label, maxLines: 1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: GL.muted)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (Season.enabled)
                    const Padding(
                      padding: EdgeInsets.only(left: 12, right: 90),
                      child: Text('Kışın aralığı kendiliğinden uzatırız.',
                          style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                    ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.only(left: 10, right: 80),
                    child: InkButton(
                      key: const ValueKey('interval-save'),
                      label: '$days günü kaydet',
                      height: 58,
                      color: GL.cream,
                      ink: GL.ink,
                      onTap: () {
                        store.updatePlant(p, waterEveryDays: days);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Yarım daireyi biraz aşan yay üzerinde 11 gün seçeneği; ortada bitki.
  Widget _dial(String name, Widget plant, double width, int days) {
    final r = math.min(width / 2 - 24, 140.0);
    final c = Offset(width / 2, r + 28);
    return SizedBox(
      height: r * 1.36 + 60,
      child: Stack(
        children: [
          Positioned(left: c.dx - r * .66, top: c.dy - r * .62, width: r * 1.32, height: r * 1.32, child: plant),
          for (var i = 0; i < _count; i++) _number(_start + i, i, c, r, days),
        ],
      ),
    );
  }

  Widget _number(int n, int i, Offset c, double r, int days) {
    final a = (200 - i * 22) * math.pi / 180;
    final on = n == days;
    final d = on ? 50.0 : 40.0;
    return Positioned(
      left: c.dx + r * math.cos(a) - d / 2,
      top: c.dy - r * math.sin(a) - d / 2,
      width: d,
      height: d,
      child: Semantics(
        button: true,
        selected: on,
        label: '$n gün',
        excludeSemantics: true,
        child: GestureDetector(
          key: ValueKey('dial-$n'),
          onTap: () => _select(n),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? GL.green : GL.paper,
              boxShadow: const [BoxShadow(color: Color(0x2E14321E), blurRadius: 12, offset: Offset(0, 5))],
            ),
            child: Text('$n', style: TextStyle(fontSize: on ? 20 : 16, fontWeight: FontWeight.w800, color: on ? Colors.white : GL.green)),
          ),
        ),
      ),
    );
  }
}
