import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/garden.dart';
import '../widgets/paper.dart';
import '../widgets/plant_info_card.dart';
import '../widgets/plant_visual.dart';
import 'growth_screen.dart';
import 'interval_screen.dart';

/// Bitki sayfası: solda çentikli bitki şeridi, sağda büyük bitki ve bakım.
class PlantDetailScreen extends StatefulWidget {
  final String plantId;
  const PlantDetailScreen({super.key, required this.plantId});

  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  late String _id = widget.plantId;

  void _interval(BuildContext context, Plant p) => Navigator.of(context).push(glRoute(IntervalScreen(plantId: p.id)));

  Future<void> _more(BuildContext context, Plant p) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => PaperSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            ListTile(
              leading: const Icon(Icons.schedule_rounded, color: GL.greenDark),
              title: Text('Sulama aralığı: ${p.waterEveryDays} gün'),
              onTap: () => Navigator.pop(ctx, 'interval'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: GL.danger),
              title: const Text('Bitkiyi sil', style: TextStyle(color: GL.danger)),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'delete') {
      StoreScope.read(context).remove(p);
      Navigator.pop(context);
    } else if (action == 'interval') {
      _interval(context, p);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = store.byId(_id);
    if (p == null) return const Scaffold(body: SizedBox.shrink());
    final watered = p.wateredToday;

    return Scaffold(
      backgroundColor: GL.sage,
      body: LightStatusBar(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 14, 8),
                child: Row(
                  children: [
                    const BackLink(),
                    const Spacer(),
                    GlassButton(icon: Icons.more_horiz_rounded, tooltip: 'Diğer', onTap: () => _more(context, p)),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 96, child: _Rail(plants: store.plants, selected: p.id, onPick: (id) => setState(() => _id = id))),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey('detail-${p.id}'),
                        padding: EdgeInsets.fromLTRB(18, 0, 16, 24 + MediaQuery.paddingOf(context).bottom),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                          SizedBox(
                            height: 270,
                            child: FloatY(child: Hero(tag: 'plant-${p.id}', child: PlantVisual(p, preferPhoto: false))),
                          ),
                          const SizedBox(height: 10),
                          Text(p.name, style: GL.title.copyWith(fontSize: 38, color: GL.cream)),
                          const SizedBox(height: 4),
                          Text('${p.scientific}, ${p.room}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                          const SizedBox(height: 14),
                          Text(p.tip, style: const TextStyle(fontSize: 16, height: 1.45, color: Colors.white)),
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(color: const Color(0xFFDCEBDC), borderRadius: BorderRadius.circular(20)),
                              child: Text(p.waterLabel,
                                  key: const ValueKey('water-status'),
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: GL.ink)),
                            ),
                          ),
                          const SizedBox(height: 14),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _Tile(
                                    key: const ValueKey('interval-tile'),
                                    icon: Icons.water_drop_outlined,
                                    value: '${p.interval} gün',
                                    onTap: () => _interval(context, p)),
                                const SizedBox(width: 8),
                                _Tile(icon: Icons.thermostat_rounded, value: p.temperature),
                                const SizedBox(width: 8),
                                _Tile(icon: Icons.wb_sunny_outlined, value: p.light),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          InkButton(
                            key: const ValueKey('log-water'),
                            label: watered ? 'Sulandı' : 'Suladım',
                            icon: watered ? Icons.check_rounded : Icons.water_drop_outlined,
                            height: 58,
                            color: watered ? GL.cream : GL.orange,
                            ink: GL.ink,
                            onTap: watered
                                ? null
                                : () {
                                    store.water(p);
                                    showGLSnack(context, '${p.name} sulandı. Sonraki sulama ${p.interval} gün sonra.');
                                  },
                          ),
                          const SizedBox(height: 10),
                          TextButton.icon(
                            onPressed: () => _interval(context, p),
                            style: TextButton.styleFrom(foregroundColor: Colors.white),
                            icon: const Icon(Icons.tune_rounded, size: 19),
                            label: const Text('Sulama aralığı', style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(height: 8),
                    Rise(
                      delay: 200,
                      child: PaperCard(
                        key: const ValueKey('open-growth'),
                        padding: const EdgeInsets.all(12),
                        onTap: () => Navigator.of(context).push(glRoute(GrowthScreen(plantId: p.id))),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(color: GL.paperDeep, borderRadius: BorderRadius.circular(14)),
                              child: const Icon(Icons.trending_up_rounded, color: GL.greenDark),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Büyüme günlüğü', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                  Text(
                                    p.growth.isEmpty
                                        ? 'Fotoğraf ekleyerek büyümesini gün gün izle'
                                        : p.currentHeight > 0
                                            ? '${p.growth.length} kayıt · şu an ${p.currentHeight.toStringAsFixed(0)} cm'
                                            : '${p.growth.length} kayıt · boy henüz girilmedi',
                                    style: const TextStyle(fontSize: 12, color: GL.muted),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                          Text('Nem ${p.humidity} sever.', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          PlantAboutCard(scientific: p.scientific),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Beyaz bitki şeridi; seçili bitki yeşil zemine "oyulur".
class _Rail extends StatelessWidget {
  final List<Plant> plants;
  final String selected;
  final ValueChanged<String> onPick;
  const _Rail({required this.plants, required this.selected, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final sel = plants.indexWhere((p) => p.id == selected);
    const r = Radius.circular(28);
    return CustomScrollView(
      slivers: [
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, i) {
              final p = plants[i];
              final on = i == sel;
              final thumb = Semantics(
                button: true,
                selected: on,
                label: p.name,
                child: GestureDetector(
                  key: ValueKey('rail-${p.id}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onPick(p.id),
                  child: Padding(padding: const EdgeInsets.all(12), child: PlantVisual(p, radius: 14)),
                ),
              );
              return SizedBox(
                height: 100,
                child: ColoredBox(
                  color: on ? GL.paperDeep : Colors.transparent,
                  child: on
                      ? Container(
                          margin: const EdgeInsets.only(left: 12),
                          decoration: const BoxDecoration(color: GL.sage, borderRadius: BorderRadius.horizontal(left: r)),
                          child: thumb,
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: GL.paperDeep,
                            borderRadius: BorderRadius.only(
                              topRight: i == 0 || i == sel + 1 ? r : Radius.zero,
                              bottomRight: i == sel - 1 ? r : Radius.zero,
                            ),
                          ),
                          child: thumb,
                        ),
                ),
              );
            },
            childCount: plants.length,
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            decoration: BoxDecoration(
              color: GL.paperDeep,
              borderRadius: BorderRadius.only(topRight: sel == plants.length - 1 ? r : Radius.zero),
            ),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String value;
  final VoidCallback? onTap;
  const _Tile({super.key, required this.icon, required this.value, this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0x55FFFFFF), width: 1.5),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Icon(icon, size: 21, color: Colors.white),
                const SizedBox(height: 4),
                Text(value,
                    maxLines: 3,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w800, color: Colors.white)),
              ],
            ),
          ),
        ),
      );
}
