import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../services/store.dart';
import '../services/weather.dart';
import '../theme.dart';
import '../widgets/page.dart';
import '../widgets/garden.dart';
import '../widgets/paper.dart';
import '../widgets/plant_visual.dart';
import 'observations_screen.dart';
import 'plant_detail_screen.dart';
import 'plants_screen.dart';
import 'profile_screen.dart';

/// Bahçem: yeşil başlık, sayaçlı sekmeler ve karttan taşan bitkiler.
class HomeScreen extends StatefulWidget {
  final VoidCallback onScan;
  final VoidCallback onOpenCare;
  const HomeScreen({super.key, required this.onScan, required this.onOpenCare});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _filter = 0;

  static String _title(int n) => switch (n) {
        0 => 'Herkes suyunu\niçti',
        1 => 'Bir bitkin\nsu bekliyor',
        2 => 'İki bitkin\nsu bekliyor',
        _ => '$n bitkin\nsu bekliyor',
      };

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final due = store.dueToday;
    final all = [...store.plants]..sort((a, b) => a.daysUntilWater.compareTo(b.daysUntilWater));
    final lists = [all, all.where((p) => p.needsWaterToday).toList(), all.where((p) => !p.needsWaterToday).toList()];
    final shown = lists[_filter];
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        ColoredBox(
          color: GL.sage,
          child: Stack(
            children: [
              const Positioned(right: -56, bottom: -20, child: Rosette(size: 180, turns: .03)),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 14, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('green life',
                                style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                          ),
                          GlassButton(
                            icon: Icons.history_rounded,
                            tooltip: 'Tanımalarım',
                            onTap: () => Navigator.of(context).push(glRoute(const ObservationsScreen())),
                          ),
                          const SizedBox(width: 6),
                          GlassButton(
                            icon: Icons.person_outline_rounded,
                            tooltip: 'Profil',
                            onTap: () => Navigator.of(context).push(glRoute(const SubPage(child: ProfileScreen()))),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(_title(due.length), key: const ValueKey('home-title'), style: GL.title.copyWith(fontSize: 34, color: GL.cream)),
                      const SizedBox(height: 10),
                      Text('${longDate(DateTime.now())}. Merhaba ${store.firstName}.',
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ColoredBox(
          color: GL.sage,
          child: Container(
            decoration: sheetDecoration(),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Expanded(child: _tab(i, const ['Hepsi', 'Susayan', 'Keyifli'][i], lists[i].length)),
                  ],
                ),
                const SizedBox(height: 8),
                if (all.isEmpty)
                  PaperCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        const Text('Bahçen boş', style: GL.heading),
                        const SizedBox(height: 6),
                        const Text('İlk bitkini tarayarak ya da listeden seçerek ekle.', textAlign: TextAlign.center),
                        const SizedBox(height: 14),
                        InkButton(label: 'Bitki tara', icon: Icons.photo_camera_outlined, onTap: widget.onScan),
                      ],
                    ),
                  )
                else if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(_filter == 1 ? 'Şu an su isteyen yok.' : 'Hepsi su bekliyor.', textAlign: TextAlign.center, style: GL.note),
                  ),
                for (final p in shown) _PlantRow(key: ValueKey('row-${p.id}'), plant: p),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: InkButton(
                        key: const ValueKey('home-plants'),
                        label: 'Tüm bitkiler (${store.plants.length})',
                        color: GL.paper,
                        ink: GL.ink,
                        height: 50,
                        onTap: () => Navigator.of(context).push(glRoute(SubPage(child: PlantsScreen(onScan: widget.onScan)))),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkButton(
                        key: const ValueKey('home-add'),
                        label: 'Bitki ekle',
                        icon: Icons.add_rounded,
                        height: 50,
                        onTap: () => showAddPlantSheet(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _WeatherTip(
                  key: ValueKey('${store.cityLat},${store.cityLon}'),
                  city: store.cityName,
                  lat: store.cityLat,
                  lon: store.cityLon,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tab(int i, String label, int count) {
    final on = i == _filter;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        key: ValueKey('filter-$i'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _filter = i),
        child: Column(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: on ? GL.ink : GL.line, shape: BoxShape.circle),
              child: Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: on ? Colors.white : GL.ink)),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: on ? GL.ink : const Color(0xFF6B746D))),
            ),
          ],
        ),
      ),
    );
  }
}

/// Yeşil kart; bitki sol üstten taşar.
class _PlantRow extends StatelessWidget {
  final Plant plant;
  const _PlantRow({super.key, required this.plant});

  @override
  Widget build(BuildContext context) {
    final p = plant;
    final store = StoreScope.of(context);
    final due = p.needsWaterToday;
    return SizedBox(
      height: 136,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 40,
            right: 0,
            top: 14,
            bottom: 8,
            child: Pressable(
              onTap: () => Navigator.of(context).push(glRoute(PlantDetailScreen(plantId: p.id))),
              child: Container(
                padding: const EdgeInsets.fromLTRB(88, 10, 76, 8),
                decoration: BoxDecoration(
                  color: GL.sage,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [BoxShadow(color: Color(0x381E3C28), blurRadius: 18, offset: Offset(0, 10), spreadRadius: -6)],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: GL.cream)),
                    Text('${p.room}, ${p.waterLabel.toLowerCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                    const SizedBox(height: 8),
                    const FittedBox(fit: BoxFit.scaleDown, child: CareIcons()),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: -4,
            top: 0,
            bottom: 4,
            width: 130,
            child: IgnorePointer(
              child: Hero(tag: 'plant-${p.id}', child: PlantVisual(p)),
            ),
          ),
          Positioned(
            right: 12,
            top: 39,
            child: IconButton(
              key: ValueKey('page-water-${p.id}'),
              tooltip: due ? '${p.name} suladım' : '${p.name}: ${p.waterLabel}',
              style: IconButton.styleFrom(
                minimumSize: const Size(56, 56),
                backgroundColor: due ? GL.orange : GL.paper,
                foregroundColor: GL.ink,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              onPressed: () {
                if (!due) {
                  showGLSnack(context, '${p.name}: ${p.waterLabel.toLowerCase()} sulanacak.');
                  return;
                }
                store.water(p);
                showGLSnack(context, '${p.name} sulandı. Sonraki sulama ${p.interval} gün sonra.');
              },
              icon: Icon(due ? Icons.water_drop_outlined : Icons.check_rounded),
            ),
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
