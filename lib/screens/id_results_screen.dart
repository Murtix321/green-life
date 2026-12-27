import 'package:flutter/material.dart';

import '../data/care_db.dart';
import '../models/observation.dart';
import '../services/plant_id.dart';
import '../services/plant_info.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/garden.dart';
import '../widgets/paper.dart';
import '../widgets/plant_visual.dart';
import 'plant_detail_screen.dart';
import 'scan_screen.dart';
import 'species_screen.dart';

/// Seçilen adayı Bitkilerim'e ekler (bakım bilgisi + sulama alarmı) ve detayına gider.
Future<void> addCandidateToPlants(BuildContext context, Observation obs, IdCandidate c) async {
  final store = StoreScope.read(context);
  final nav = Navigator.of(context);
  final existing = obs.plantId == null ? null : store.byId(obs.plantId!);
  if (existing != null) {
    nav.push(glRoute(PlantDetailScreen(plantId: existing.id)));
    return;
  }
  final care = await PlantIdService.careFor(c);
  final local = CareDb.match(c.scientific, family: c.family);
  PlantInfo? info;
  if (local == null) info = await PlantInfoService.fetch(c.scientific);
  final p = store.addFromCare(
    care,
    name: local == null ? (info?.trName ?? c.commonName ?? c.scientific) : null,
    photo: obs.photos.isEmpty ? null : obs.photos.first.path,
  );
  obs.plantId = p.id;
  obs.chosen = obs.candidates.indexOf(c).clamp(0, obs.candidates.length - 1);
  store.updateObservation(obs);
  if (!context.mounted) return;
  showGLSnack(context, '${p.name} bitkilerine eklendi. Sulama alarmı kuruldu.');
  nav.push(glRoute(PlantDetailScreen(plantId: p.id)));
}

String trDate(DateTime d) {
  const months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
  final hh = d.hour.toString().padLeft(2, '0'), mm = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${months[d.month - 1]} ${d.year} · $hh:$mm';
}

Color confidenceColor(Confidence c) => switch (c) {
      Confidence.high => GL.green,
      Confidence.medium => GL.warnDot,
      Confidence.low => GL.danger,
    };

/// Tanıma sonuçları: en olası tür, diğer olasılıklar, bitkilerime ekle.
class IdResultsScreen extends StatelessWidget {
  final String observationId;
  const IdResultsScreen({super.key, required this.observationId});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final obs = store.observationById(observationId);
    if (obs == null || obs.candidates.isEmpty) {
      return const Scaffold(body: PaperBackground(child: Center(child: Text('Bu tanıma silinmiş.'))));
    }
    final best = obs.best!;
    final others = [for (final c in obs.candidates) if (c != best) c];
    final added = obs.plantId != null && store.byId(obs.plantId!) != null;

    final care = CareDb.match(best.scientific, family: best.family);
    return Scaffold(
      backgroundColor: GL.sage,
      body: LightStatusBar(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 14, 4),
                child: Row(
                  children: [
                    const BackLink(),
                    const Expanded(
                      child: Text('Sonuçlar',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                    const SizedBox(width: 34),
                    GlassButton(icon: Icons.more_horiz_rounded, tooltip: 'Daha fazla', onTap: () => _more(context, obs)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _Hero(obs: obs),
                    Container(
                      decoration: sheetDecoration(),
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _PhotoRow(obs: obs),
                          const SizedBox(height: 14),
                          if (care != null) ...[
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _Fact(Icons.water_drop_outlined, '${care.waterEveryDays} günde', 'su'),
                                  const SizedBox(width: 10),
                                  _Fact(Icons.thermostat_rounded, care.temperature, 'sıcaklık'),
                                  const SizedBox(width: 10),
                                  _Fact(Icons.wb_sunny_outlined, care.light, 'ışık'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                    Rise(child: _BestCard(obs: obs, c: best)),
                    if (best.confidence != Confidence.high) ...[
                      const SizedBox(height: 10),
                      Rise(
                        delay: 80,
                        child: PaperCard(
                          key: const ValueKey('low-confidence'),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              const Icon(Icons.tips_and_updates_outlined, color: GL.warn),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Emin değiliz. Aynı bitkinin çiçeğini ya da yaprağını yakından ekleyip yeniden tanımayı dene.',
                                  style: TextStyle(fontSize: 13, height: 1.4),
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).push(glRoute(ScanScreen(initialPhotos: obs.photos))),
                                child: const Text('Yeniden tanı', style: TextStyle(fontWeight: FontWeight.w800, color: GL.greenDark)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (others.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text('Diğer olasılıklar', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      for (var i = 0; i < others.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Rise(delay: 120 + 60 * i, child: _CandidateRow(obs: obs, c: others[i])),
                        ),
                    ],
                    const SizedBox(height: 6),
                    const Text(
                      'Tanıma: Pl@ntNet · Benzer görseller Pl@ntNet katkıcılarına aittir.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: GL.muted),
                    ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                color: GL.paperDeep,
                padding: EdgeInsets.fromLTRB(16, 8, 16, 14 + MediaQuery.paddingOf(context).bottom),
                child: InkButton(
                  key: const ValueKey('add-identified'),
                  label: added ? 'Bahçemde, aç' : 'Bahçeme ekle',
                  icon: added ? Icons.check_rounded : Icons.add_rounded,
                  height: 56,
                  color: GL.orange,
                  ink: GL.ink,
                  onTap: () => addCandidateToPlants(context, obs, best),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _more(BuildContext context, Observation obs) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => PaperSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              ListTile(
                leading: const Icon(Icons.refresh_rounded),
                title: const Text('Yeniden tanı', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, 'again'),
              ),
              ListTile(
                key: const ValueKey('delete-observation'),
                leading: const Icon(Icons.delete_outline_rounded, color: GL.danger),
                title: const Text('Tanımayı sil', style: TextStyle(fontWeight: FontWeight.w700, color: GL.danger)),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'again') {
      Navigator.of(context).push(glRoute(ScanScreen(initialPhotos: obs.photos)));
    } else if (action == 'delete') {
      StoreScope.read(context).removeObservation(obs);
      Navigator.of(context).pop();
      showGLSnack(context, 'Tanıma silindi.');
    }
  }
}

/// İlk fotoğraf büyük, köşelerde tarama çerçevesi.
class _Hero extends StatelessWidget {
  final Observation obs;
  const _Hero({required this.obs});

  @override
  Widget build(BuildContext context) {
    Widget corner(Alignment a) {
      const side = BorderSide(color: GL.cream, width: 3);
      final top = a.y < 0, left = a.x < 0;
      return Align(
        alignment: a,
        child: SizedBox(
          width: 34,
          height: 34,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: top ? side : BorderSide.none,
                bottom: top ? BorderSide.none : side,
                left: left ? side : BorderSide.none,
                right: left ? BorderSide.none : side,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 290,
      child: Stack(
        children: [
          const Positioned(left: -80, top: 20, child: Rosette(size: 180, turns: .08)),
          const Positioned(right: -50, bottom: -10, child: Rosette(size: 130, turns: -.06, blue: true)),
          Center(
            child: SizedBox(
              width: 244,
              height: 270,
              child: Stack(
                children: [
                  if (obs.photos.isNotEmpty)
                    Center(child: photoOrAsset(obs.photos.first.path, width: 210, height: 240, radius: 28)),
                  corner(Alignment.topLeft),
                  corner(Alignment.topRight),
                  corner(Alignment.bottomLeft),
                  corner(Alignment.bottomRight),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _Fact(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) => Expanded(
        child: PaperCard(
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            children: [
              Icon(icon, color: GL.green, size: 22),
              const SizedBox(height: 4),
              Text(value,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, height: 1.2, fontWeight: FontWeight.w800)),
              Text(label, style: const TextStyle(fontSize: 12, color: GL.muted)),
            ],
          ),
        ),
      );
}

class _PhotoRow extends StatelessWidget {
  final Observation obs;
  const _PhotoRow({required this.obs});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 118,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final p in obs.photos)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Stack(
                children: [
                  photoOrAsset(p.path, width: 104, height: 118, radius: 20),
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: GL.paperDeep, borderRadius: BorderRadius.circular(10)),
                      child: Text(p.organ.label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(trDate(obs.createdAt), style: const TextStyle(fontSize: 12, color: GL.muted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(obs.hasLocation ? Icons.place_rounded : Icons.location_off_outlined, size: 14, color: GL.muted),
                    const SizedBox(width: 4),
                    Text(obs.hasLocation ? 'Konum kaydedildi' : 'Konum yok', style: const TextStyle(fontSize: 12, color: GL.muted)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ScoreBar extends StatelessWidget {
  final IdCandidate c;
  const ScoreBar({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    final col = confidenceColor(c.confidence);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: c.score.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(value: v, minHeight: 7, backgroundColor: GL.line, color: col),
      ),
    );
  }
}

class _BestCard extends StatelessWidget {
  final Observation obs;
  final IdCandidate c;
  const _BestCard({required this.obs, required this.c});

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      key: const ValueKey('best-candidate'),
      padding: const EdgeInsets.all(16),
      onTap: () => Navigator.of(context).push(glRoute(SpeciesScreen(observationId: obs.id, scientific: c.scientific))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: confidenceColor(c.confidence).withOpacity(.14), borderRadius: BorderRadius.circular(10)),
                child: Text(c.confidence.label,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: confidenceColor(c.confidence))),
              ),
              const Spacer(),
              Container(
                width: 66,
                height: 66,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: GL.green, shape: BoxShape.circle),
                child: Text('%${c.percent}', style: const TextStyle(fontSize: 19, color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(c.displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.15)),
          const SizedBox(height: 2),
          Text(c.scientific, style: const TextStyle(fontSize: 13.5, fontStyle: FontStyle.italic, color: GL.muted)),
          if (c.family != null) ...[
            const SizedBox(height: 2),
            Text('Familya: ${c.family}', style: const TextStyle(fontSize: 12.5, color: GL.muted)),
          ],
          const SizedBox(height: 12),
          ScoreBar(c: c),
          if (c.images.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text('Benzer görseller', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: GL.muted)),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (_, box) {
                final size = ((box.maxWidth - 3 * 8) / 4).clamp(40.0, 84.0);
                return Row(
                  children: [
                    for (var i = 0; i < c.images.length && i < 4; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      photoOrAsset(c.images[i].url, width: size, height: size, radius: 14),
                    ],
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          const Row(
            children: [
              Text('Tür sayfasını aç', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: GL.greenDark)),
              Icon(Icons.chevron_right_rounded, color: GL.greenDark),
            ],
          ),
        ],
      ),
    );
  }
}

class _CandidateRow extends StatelessWidget {
  final Observation obs;
  final IdCandidate c;
  const _CandidateRow({required this.obs, required this.c});

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      key: ValueKey('candidate-${c.scientific}'),
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context).push(glRoute(SpeciesScreen(observationId: obs.id, scientific: c.scientific))),
      child: Row(
        children: [
          c.images.isEmpty
              ? leafPlaceholder(width: 56, height: 56, radius: 14)
              : photoOrAsset(c.images.first.url, width: 56, height: 56, radius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                Text(c.scientific,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: GL.muted)),
                const SizedBox(height: 6),
                ScoreBar(c: c),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text('%${c.percent}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
