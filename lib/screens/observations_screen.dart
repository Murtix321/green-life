import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/observation.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/paper.dart';
import '../widgets/plant_visual.dart';
import 'id_results_screen.dart';
import 'scan_screen.dart';

/// Geçmiş tanımalar: liste ve harita.
class ObservationsScreen extends StatefulWidget {
  const ObservationsScreen({super.key});

  @override
  State<ObservationsScreen> createState() => _ObservationsScreenState();
}

class _ObservationsScreenState extends State<ObservationsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.observations;
    return Scaffold(
      body: PaperBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    InkIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Geri', onTap: () => Navigator.pop(context)),
                    const Spacer(),
                    InkIconButton(
                      icon: Icons.center_focus_strong_rounded,
                      tooltip: 'Yeni tanıma',
                      onTap: () => Navigator.of(context).pushReplacement(glRoute(const ScanScreen())),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tanımalarım', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -.4)),
                    Text(
                      list.isEmpty ? 'Henüz tanıma yok' : '${list.length} tanıma · ${list.where((o) => o.hasLocation).length} tanesi haritada',
                      style: const TextStyle(fontSize: 13, color: GL.muted),
                    ),
                    const SizedBox(height: 12),
                    TabStrip(labels: const ['Liste', 'Harita'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: list.isEmpty
                      ? const _Empty()
                      : _tab == 0
                          ? _List(key: const ValueKey('list'), list: list)
                          : _Map(key: const ValueKey('map'), list: list),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 150, child: FloatY(child: Image.asset('assets/plants/zamia.webp'))),
            const SizedBox(height: 16),
            const Text('Tanıdığın bitkiler burada birikir.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('Parkta, bahçede ya da evde gördüğün bir bitkinin fotoğrafını çek; adını, benzerlerini ve bakımını göster.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: GL.muted, height: 1.45)),
            const SizedBox(height: 18),
            InkButton(
              label: 'İlk tanımayı yap',
              icon: Icons.center_focus_strong_rounded,
              onTap: () => Navigator.of(context).pushReplacement(glRoute(const ScanScreen())),
            ),
          ],
        ),
      );
}

class _List extends StatelessWidget {
  final List<Observation> list;
  const _List({super.key, required this.list});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final o = list[i];
        final b = o.best;
        return Rise(
          delay: (i * 50).clamp(0, 400),
          child: PaperCard(
            key: ValueKey('obs-${o.id}'),
            padding: const EdgeInsets.all(10),
            onTap: () => Navigator.of(context).push(glRoute(IdResultsScreen(observationId: o.id))),
            child: Row(
              children: [
                o.photos.isEmpty
                    ? leafPlaceholder(width: 64, height: 64, radius: 16)
                    : photoOrAsset(o.photos.first.path, width: 64, height: 64, radius: 16),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b?.displayName ?? 'Tanınmadı',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                      if (b != null)
                        Text(b.scientific,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: GL.muted)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (o.hasLocation) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.place_rounded, size: 13, color: GL.muted)),
                          Flexible(child: Text(trDate(o.createdAt), style: const TextStyle(fontSize: 11.5, color: GL.muted))),
                          if (o.plantId != null) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.eco_rounded, size: 13, color: GL.green),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (b != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: confidenceColor(b.confidence), borderRadius: BorderRadius.circular(12)),
                    child: Text('%${b.percent}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Map extends StatelessWidget {
  final List<Observation> list;
  const _Map({super.key, required this.list});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final placed = list.where((o) => o.hasLocation).toList();
    final center = placed.isEmpty ? LatLng(store.cityLat, store.cityLon) : LatLng(placed.first.lat!, placed.first.lon!);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: PaperCard(
        radius: 28,
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: placed.isEmpty ? 10 : 13,
                  interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.greenlife.green_life',
                  ),
                  MarkerLayer(
                    markers: [
                      for (final o in placed)
                        Marker(
                          point: LatLng(o.lat!, o.lon!),
                          width: 52,
                          height: 52,
                          child: GestureDetector(
                            onTap: () => Navigator.of(context).push(glRoute(IdResultsScreen(observationId: o.id))),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
                                border: Border.all(color: GL.green, width: 2),
                              ),
                              child: ClipOval(
                                child: o.photos.isEmpty
                                    ? const Icon(Icons.eco_rounded, color: GL.greenDark)
                                    : photoOrAsset(o.photos.first.path, width: 42, height: 42, radius: 21),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  RichAttributionWidget(
                    attributions: const [TextSourceAttribution('© OpenStreetMap katkıcıları')],
                  ),
                ],
              ),
              if (placed.isEmpty)
                const Positioned(
                  left: 12,
                  right: 12,
                  top: 12,
                  child: PaperCard(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Konumlu tanıma yok. Profil > "Tanımalarda konum kaydet" açıkken yaptığın tanımalar burada görünür.',
                      style: TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
