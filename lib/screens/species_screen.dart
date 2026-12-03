import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/care_db.dart';
import '../models/observation.dart';
import '../services/plant_id.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/plant_info_card.dart';
import '../widgets/plant_visual.dart';
import 'id_results_screen.dart';

/// Tür sayfası: isimler, sınıflandırma, benzer görseller, bakım özeti, kaynak bağlantıları.
class SpeciesScreen extends StatefulWidget {
  final String observationId;
  final String scientific;
  const SpeciesScreen({super.key, required this.observationId, required this.scientific});

  @override
  State<SpeciesScreen> createState() => _SpeciesScreenState();
}

class _SpeciesScreenState extends State<SpeciesScreen> {
  CareInfo? _care;
  bool _careLoaded = false;

  IdCandidate? _cand(Observation? o) {
    if (o == null) return null;
    for (final c in o.candidates) {
      if (c.scientific == widget.scientific) return c;
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_careLoaded) return;
    _careLoaded = true;
    final c = _cand(StoreScope.read(context).observationById(widget.observationId));
    if (c != null) {
      PlantIdService.careFor(c).then((v) {
        if (mounted) setState(() => _care = v);
      });
    }
  }

  Future<void> _open(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!ok && mounted) showGLSnack(context, 'Bağlantı açılamadı.');
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final obs = store.observationById(widget.observationId);
    final c = _cand(obs);
    if (obs == null || c == null) {
      return const Scaffold(body: LeafBackground(child: Center(child: Text('Tür bulunamadı.'))));
    }
    final isChosen = obs.best == c;
    final care = _care;

    return Scaffold(
      body: LeafBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    GlassIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Geri', onTap: () => Navigator.pop(context)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: confidenceColor(c.confidence), borderRadius: BorderRadius.circular(14)),
                      child: Text('%${c.percent} · ${c.confidence.label}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  children: [
                    Text(c.displayName, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -.4)),
                    const SizedBox(height: 4),
                    Text.rich(TextSpan(children: [
                      TextSpan(text: c.scientific, style: const TextStyle(fontStyle: FontStyle.italic)),
                      if (c.author != null) TextSpan(text: '  ${c.author}'),
                    ]), style: const TextStyle(fontSize: 14, color: GL.muted)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (c.family != null) _Tag('Familya', c.family!),
                        if (c.genus != null) _Tag('Cins', c.genus!),
                      ],
                    ),
                    if (c.commonNames.length > 1) ...[
                      const SizedBox(height: 10),
                      Text('Diğer adları: ${c.commonNames.skip(1).take(5).join(', ')}',
                          style: const TextStyle(fontSize: 13, color: GL.muted, height: 1.4)),
                    ],
                    if (c.images.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const Text('Benzer görseller', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        children: [
                          for (final im in c.images.take(9))
                            GestureDetector(
                              onTap: () => _showImage(context, im),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  photoOrAsset(im.url, radius: 16),
                                  if (im.organ != null)
                                    Positioned(
                                      left: 5,
                                      bottom: 5,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: GL.glassStrong, borderRadius: BorderRadius.circular(8)),
                                        child: Text(OrganText.parse(im.organ).label,
                                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    Glass(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Evde bakımı', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 10),
                          if (care == null)
                            const LinearProgressIndicator(minHeight: 3, color: GL.green)
                          else ...[
                            _CareLine(Icons.water_drop_rounded, 'Sulama', care.waterText),
                            _CareLine(Icons.wb_sunny_rounded, 'Işık', care.light),
                            _CareLine(Icons.thermostat_rounded, 'Sıcaklık', care.temperature),
                            const SizedBox(height: 6),
                            Text(care.tip, style: const TextStyle(fontSize: 13, height: 1.45, color: GL.muted)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    PlantAboutCard(scientific: c.scientific),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (c.gbifId != null)
                          Expanded(
                            child: _LinkButton('GBIF', () => _open('https://www.gbif.org/species/${c.gbifId}')),
                          ),
                        if (c.gbifId != null && c.powoId != null) const SizedBox(width: 10),
                        if (c.powoId != null)
                          Expanded(
                            child: _LinkButton('POWO', () => _open('https://powo.science.kew.org/taxon/urn:lsid:ipni.org:names:${c.powoId}')),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Glass(
                        key: const ValueKey('choose-candidate'),
                        radius: 18,
                        padding: EdgeInsets.zero,
                        onTap: isChosen
                            ? null
                            : () {
                                obs.chosen = obs.candidates.indexOf(c);
                                store.updateObservation(obs);
                              },
                        child: SizedBox(
                          height: 54,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: isChosen
                                ? const Row(
                                    key: ValueKey('chosen'),
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_circle_rounded, color: GL.green, size: 18),
                                      SizedBox(width: 6),
                                      Flexible(
                                        child: Text('Seçili',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontWeight: FontWeight.w800, color: GL.greenDark)),
                                      ),
                                    ],
                                  )
                                : const Center(
                                    key: ValueKey('choose'),
                                    child: Text('Bu bitki bu',
                                        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800)),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: GreenButton(
                        key: const ValueKey('species-add'),
                        label: 'Bitkilerime ekle',
                        icon: Icons.add_rounded,
                        onTap: () => addCandidateToPlants(context, obs, c),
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

  void _showImage(BuildContext context, RefImage im) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.network(im.url, fit: BoxFit.contain)),
              if (im.credit != null && im.credit!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('© ${im.credit}', style: const TextStyle(color: Colors.white, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String k, v;
  const _Tag(this.k, this.v);

  @override
  Widget build(BuildContext context) => Glass(
        radius: 12,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$k  ', style: const TextStyle(color: GL.muted)),
          TextSpan(text: v, style: const TextStyle(fontWeight: FontWeight.w800, fontStyle: FontStyle.italic)),
        ]), style: const TextStyle(fontSize: 12.5)),
      );
}

class _CareLine extends StatelessWidget {
  final IconData icon;
  final String k, v;
  const _CareLine(this.icon, this.k, this.v);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: GL.greenDark),
            const SizedBox(width: 10),
            SizedBox(width: 70, child: Text(k, style: const TextStyle(fontSize: 13, color: GL.muted))),
            Expanded(child: Text(v, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
          ],
        ),
      );
}

class _LinkButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _LinkButton(this.label, this.onTap);

  @override
  Widget build(BuildContext context) => Glass(
        radius: 16,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(width: 6),
              const Icon(Icons.open_in_new_rounded, size: 16),
            ],
          ),
        ),
      );
}
