import 'package:flutter/material.dart';

import '../models/care.dart';
import '../models/plant.dart';
import '../services/store.dart';
import '../services/weather.dart';
import '../theme.dart';
import '../widgets/page.dart';
import '../widgets/paper.dart';
import '../widgets/plant_visual.dart';
import 'observations_screen.dart';
import 'plant_detail_screen.dart';
import 'plants_screen.dart';
import 'profile_screen.dart';

/// Defterin ilk sayfası: yapıştırılmış bitki sayfaları, sıradaki işler, günün notu.
class HomeScreen extends StatelessWidget {
  final VoidCallback onScan;
  final VoidCallback onOpenCare;
  const HomeScreen({super.key, required this.onScan, required this.onOpenCare});

  static String _count(int n) => switch (n) {
        0 => 'Bugün su bekleyen yok.',
        1 => 'Bir bitki su bekliyor.',
        2 => 'İki bitki su bekliyor.',
        _ => '$n bitki su bekliyor.',
      };

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final due = store.dueToday;
    final pages = [...store.plants]..sort((a, b) => a.daysUntilWater.compareTo(b.daysUntilWater));
    final next = store.allTasks.where((t) => !t.done).take(3).toList();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(0, 10, 0, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 14, 0),
            child: PageTitle(
              'Bitki defterim',
              note: '${longDate(DateTime.now())}. ${_count(due.length)}',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkIconButton(
                    icon: Icons.history_rounded,
                    tooltip: 'Tanımalarım',
                    onTap: () => Navigator.of(context).push(glRoute(const ObservationsScreen())),
                  ),
                  const SizedBox(width: 8),
                  InkIconButton(
                    icon: Icons.person_outline_rounded,
                    tooltip: 'Profil',
                    onTap: () => Navigator.of(context).push(glRoute(const SubPage(child: ProfileScreen()))),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (pages.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: PaperCard(
                tape: true,
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const Text('Defterin boş', style: GL.heading),
                    const SizedBox(height: 6),
                    const Text('İlk bitkini tarayarak ya da listeden seçerek ekle.', textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    InkButton(label: 'Bitki tara', icon: Icons.photo_camera_outlined, onTap: onScan),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 442,
              child: PageView.builder(
                controller: PageController(viewportFraction: .9),
                itemCount: pages.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.fromLTRB(5, 10, 5, 10),
                  child: _SpecimenPage(plant: pages[i]),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
            child: Row(
              children: [
                Expanded(
                  child: InkButton(
                    key: const ValueKey('home-plants'),
                    label: 'Tüm bitkiler (${store.plants.length})',
                    color: GL.paper,
                    ink: GL.ink,
                    height: 48,
                    onTap: () => Navigator.of(context).push(glRoute(SubPage(child: PlantsScreen(onScan: onScan)))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkButton(
                    key: const ValueKey('home-add'),
                    label: 'Bitki ekle',
                    icon: Icons.add_rounded,
                    height: 48,
                    onTap: () => showAddPlantSheet(context),
                  ),
                ),
              ],
            ),
          ),
          if (next.isNotEmpty) ...[
            const Padding(padding: EdgeInsets.fromLTRB(20, 20, 20, 10), child: Text('Sırada', style: GL.heading)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: PaperCard(
                key: const ValueKey('home-next'),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                onTap: onOpenCare,
                child: Column(children: [for (final t in next) _NextRow(task: t)]),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: _WeatherTip(
              key: ValueKey('${store.cityLat},${store.cityLon}'),
              city: store.cityName,
              lat: store.cityLat,
              lon: store.cityLon,
            ),
          ),
        ],
      ),
    );
  }
}

class _NextRow extends StatelessWidget {
  final CareTask task;
  const _NextRow({required this.task});

  @override
  Widget build(BuildContext context) {
    final late = AppStore.daysFromToday(task.due) <= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(width: 46, height: 46, child: PlantVisual(task.plant, radius: 6)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(task.sub, style: GL.note.copyWith(fontSize: 18, color: late ? GL.brick : GL.greenDark)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: GL.muted),
        ],
      ),
    );
  }
}

/// Deftere bantlanmış bitki sayfası.
class _SpecimenPage extends StatelessWidget {
  final Plant plant;
  const _SpecimenPage({required this.plant});

  @override
  Widget build(BuildContext context) {
    final p = plant;
    final store = StoreScope.of(context);
    final watered = p.wateredToday;
    final grown = p.growth.length >= 2 ? p.growth.last.cm - p.growth[p.growth.length - 2].cm : 0;
    return PaperCard(
      tape: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).push(glRoute(PlantDetailScreen(plantId: p.id))),
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: GL.line)),
                child: CustomPaint(
                  painter: const RuledPaper(),
                  child: SizedBox.expand(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 10, 8, 2),
                      child: Sway(child: Hero(tag: 'plant-${p.id}', child: PlantVisual(p))),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GL.heading.copyWith(fontSize: 22)),
                    Text(p.scientific,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: GL.serif, fontStyle: FontStyle.italic, fontSize: 13, color: GL.muted)),
                  ],
                ),
              ),
              Transform.rotate(
                angle: -.06,
                child: Text(
                  p.currentHeight > 0
                      ? '${p.currentHeight.toStringAsFixed(0)} cm${grown > 0 ? '\n+${grown.toStringAsFixed(0)} cm' : ''}'
                      : p.room,
                  textAlign: TextAlign.right,
                  style: GL.note.copyWith(fontSize: 19, height: 1, color: GL.brick),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkButton(
            key: ValueKey('page-water-${p.id}'),
            label: watered ? 'Deftere işlendi' : (p.needsWaterToday ? 'Suladım, deftere yaz' : '${p.waterLabel} sulanacak'),
            height: 50,
            color: p.needsWaterToday ? GL.green : GL.greenDark,
            onTap: watered || !p.needsWaterToday
                ? null
                : () {
                    store.water(p);
                    showGLSnack(context, '${p.name} sulandı. Sonraki sulama ${p.interval} gün sonra.');
                  },
          ),
        ],
      ),
    );
  }
}

/// Open-Meteo hava durumuna göre günün bakım ipucu.
class _WeatherTip extends StatefulWidget {
  final String city;
  final double lat;
  final double lon;
  const _WeatherTip({super.key, required this.city, required this.lat, required this.lon});

  @override
  State<_WeatherTip> createState() => _WeatherTipState();
}

class _WeatherTipState extends State<_WeatherTip> {
  late final Future<WeatherNow?> _f = WeatherService.now(widget.lat, widget.lon);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WeatherNow?>(
      future: _f,
      builder: (context, snap) {
        final w = snap.data;
        if (snap.connectionState == ConnectionState.done && w == null) return const SizedBox.shrink();
        return PaperCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(color: GL.paperDeep, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: w == null
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: GL.green))
                    : Text('${w.temp.round()}°', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: GL.greenDark)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${widget.city} · bugünün ipucu',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: GL.greenDark)),
                    const SizedBox(height: 2),
                    Text(w?.tip ?? 'Hava durumu alınıyor…', style: const TextStyle(fontSize: 13, height: 1.4)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
