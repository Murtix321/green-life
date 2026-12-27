import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/diagnosis.dart';
import '../models/care.dart';
import '../models/plant.dart';
import '../services/photos.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/page.dart';
import '../widgets/paper.dart';
import 'plant_detail_screen.dart';

/// Belirtileri işaretle, olası nedeni ve tedavi adımlarını gör.
class DiagnosisScreen extends StatefulWidget {
  final VoidCallback onSaved;
  const DiagnosisScreen({super.key, required this.onSaved});

  @override
  State<DiagnosisScreen> createState() => _DiagnosisScreenState();
}

class _DiagnosisScreenState extends State<DiagnosisScreen> {
  String? _plantId;
  final Set<Symptom> _picked = {};
  int _cause = 0;
  String? _photo;

  static const _icons = {
    Symptom.yellow: (Icons.eco_rounded, Color(0xFFC99A14)),
    Symptom.brownTip: (Icons.eco_outlined, Color(0xFF8A5A2B)),
    Symptom.spots: (Icons.blur_on_rounded, Color(0xFF5A3A1E)),
    Symptom.bugs: (Icons.bug_report_rounded, GL.brick),
    Symptom.droop: (Icons.south_rounded, GL.greenDark),
    Symptom.wetSoil: (Icons.water_drop_rounded, GL.water),
    Symptom.drySoil: (Icons.grain_rounded, Color(0xFF8A5A2B)),
    Symptom.pale: (Icons.wb_cloudy_outlined, GL.muted),
    Symptom.mushy: (Icons.waves_rounded, GL.brick),
  };

  Future<void> _pickPhoto() async {
    try {
      final path = await PhotoService.pick(ImageSource.gallery);
      if (path != null && mounted) setState(() => _photo = path);
    } catch (e) {
      if (mounted) showGLSnack(context, 'Fotoğraf alınamadı.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final Plant? plant = store.plants.isEmpty ? null : (store.byId(_plantId ?? '') ?? store.plants.first);
    final results = Diagnoser.diagnose(_picked, droughtLover: plant != null && !CareRules.wantsMist(plant));
    final cause = results.isEmpty ? null : results[_cause.clamp(0, results.length - 1)];
    final past = store.notes.where((n) => n.plantId == plant?.id).take(3).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const PageTitle('Ne fark ettin?', note: 'Belirtileri işaretle, birlikte bakalım.', color: GL.paper),
          const SizedBox(height: 12),
          if (plant == null)
            const PaperCard(child: Text('Teşhis için önce deftere bir bitki ekle.'))
          else ...[
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final p in store.plants)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: ValueKey('diag-plant-${p.id}'),
                        label: Text(p.name),
                        selected: p.id == plant.id,
                        showCheckmark: false,
                        backgroundColor: GL.green,
                        selectedColor: GL.goldLight,
                        side: const BorderSide(color: GL.paper),
                        labelStyle: TextStyle(fontWeight: FontWeight.w800, color: p.id == plant.id ? GL.ink : GL.paper),
                        onSelected: (_) => setState(() => _plantId = p.id),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.1,
              children: [for (final s in Symptom.values) _tile(s)],
            ),
            const SizedBox(height: 22),
            AnimatedSize(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: cause == null
                  ? const PaperCard(tape: true, child: Text('Gördüğün en az bir belirtiyi seç.'))
                  : PaperCard(
                      key: const ValueKey('diag-result'),
                      tape: true,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${plant.name} için not', style: GL.note.copyWith(color: GL.brick)),
                          Text(cause.title, style: GL.heading.copyWith(fontSize: 23)),
                          const SizedBox(height: 6),
                          Text(cause.why, style: const TextStyle(fontSize: 14, height: 1.45, color: GL.muted)),
                          const SizedBox(height: 10),
                          for (var i = 0; i < cause.steps.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text('${i + 1}. ${cause.steps[i]}', style: const TextStyle(fontSize: 15, height: 1.4)),
                            ),
                          const SizedBox(height: 10),
                          InkButton(
                            key: const ValueKey('diag-plan'),
                            label: 'Planı takvime ekle',
                            color: GL.brick,
                            onTap: () {
                              store.addTreatment(plant, cause.plan, pauseDays: cause.pauseDays);
                              store.addNote(plant, cause.title, photo: _photo);
                              showGLSnack(context, 'Plan takvime, not deftere yazıldı.');
                              widget.onSaved();
                            },
                          ),
                          if (results.length > 1)
                            TextButton(
                              onPressed: () => setState(() => _cause = (_cause + 1) % results.length),
                              style: TextButton.styleFrom(foregroundColor: GL.greenDark),
                              child: const Text('Uymuyor mu? Başka olasılığı göster',
                                  style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          const Text('Bu bir rehberdir, kesin tanı değildir.', style: TextStyle(fontSize: 12, color: GL.muted)),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickPhoto,
              style: OutlinedButton.styleFrom(
                foregroundColor: GL.paper,
                side: const BorderSide(color: GL.paper, width: 1.5),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: _photo == null
                  ? const Icon(Icons.add_a_photo_outlined)
                  : Image.file(File(_photo!), width: 32, height: 32, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.check_rounded)),
              label: Text(_photo == null ? 'Fotoğrafını deftere yapıştır' : 'Fotoğraf eklendi'),
            ),
            if (past.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('Eski notlar', style: GL.heading.copyWith(color: GL.paper)),
              for (final n in past)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  textColor: GL.paper,
                  title: Text(n.title),
                  subtitle: Text(longDate(n.date)),
                  onTap: () => Navigator.of(context).push(glRoute(PlantDetailScreen(plantId: plant.id))),
                ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _tile(Symptom s) {
    final on = _picked.contains(s);
    final (icon, color) = _icons[s]!;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        key: ValueKey('symptom-${s.name}'),
        onTap: () => setState(() {
          on ? _picked.remove(s) : _picked.add(s);
          _cause = 0;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: on ? GL.goldLight : GL.paper,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: on ? GL.gold : Colors.transparent, width: 3),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 4),
              Text(s.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, height: 1.15, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}
