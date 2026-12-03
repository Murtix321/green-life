import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/location.dart';
import '../services/photos.dart';
import '../services/plant_id.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import 'id_results_screen.dart';
import 'observations_screen.dart';
import 'plants_screen.dart';

enum _Phase { compose, scanning, error }

/// Tanıma: 1–5 fotoğraf, her birine organ etiketi, sonra Pl@ntNet ile tanı.
class ScanScreen extends StatefulWidget {
  /// "Yeniden tanı" için önceki fotoğraflar.
  final List<IdPhoto> initialPhotos;
  const ScanScreen({super.key, this.initialPhotos = const []});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with TickerProviderStateMixin {
  static const maxPhotos = 5;
  late final AnimationController _line;
  late final List<IdPhoto> _photos;
  int _current = 0;
  _Phase _phase = _Phase.compose;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _line = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
    _photos = widget.initialPhotos.map((p) => IdPhoto(p.path, p.organ)).toList();
  }

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource src) async {
    try {
      final path = await PhotoService.pick(src);
      if (path == null || !mounted) return;
      setState(() {
        _photos.add(IdPhoto(path));
        _current = _photos.length - 1;
        _phase = _Phase.compose;
      });
    } catch (e) {
      if (mounted) showGLSnack(context, 'Fotoğraf alınamadı. Kamera iznini kontrol et.');
    }
  }

  Future<void> _addMore() async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => GlassSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded),
                title: const Text('Fotoğraf çek', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Galeriden seç', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (src != null) await _pick(src);
  }

  void _remove(int i) {
    setState(() {
      _photos.removeAt(i);
      if (_current >= _photos.length) _current = _photos.isEmpty ? 0 : _photos.length - 1;
    });
  }

  Future<void> _identify() async {
    final store = StoreScope.read(context);
    final nav = Navigator.of(context);
    setState(() => _phase = _Phase.scanning);
    try {
      final photos = List<IdPhoto>.of(_photos);
      final results = await Future.wait<Object?>([
        PlantIdService.identify(photos),
        if (store.saveLocation) LocationService.current() else Future.value(null),
      ]);
      final list = results[0] as List<IdCandidate>;
      final loc = results[1] as ({double lat, double lon})?;
      final obs = store.addObservation(photos, list, lat: loc?.lat, lon: loc?.lon);
      if (!mounted) return;
      nav.pushReplacement(glRoute(IdResultsScreen(observationId: obs.id)));
    } on PlantIdException catch (e) {
      _fail(e.message);
    } catch (e) {
      _fail('Bir şeyler ters gitti. Tekrar dene.');
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    setState(() {
      _error = msg;
      _phase = _Phase.error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LeafBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    GlassIconButton(icon: Icons.close_rounded, tooltip: 'Kapat', onTap: () => Navigator.pop(context)),
                    const Expanded(
                      child: Text('Bitkini tanıyalım',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                    GlassIconButton(
                      icon: Icons.history_rounded,
                      tooltip: 'Tanımalarım',
                      onTap: () => Navigator.of(context).push(glRoute(const ObservationsScreen())),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(child: _frame()),
                if (_photos.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _strip(),
                ],
                const SizedBox(height: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(a), child: child),
                  ),
                  child: KeyedSubtree(key: ValueKey('$_phase-${_photos.isEmpty}'), child: _panel()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame() {
    final img = _photos.isEmpty ? null : _photos[_current].path;
    return Glass(
      radius: 34,
      padding: EdgeInsets.zero,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            child: img == null
                ? Padding(
                    key: const ValueKey('ph'),
                    padding: const EdgeInsets.all(36),
                    child: FloatY(child: Image.asset('assets/plants/pothos.webp', fit: BoxFit.contain)),
                  )
                : ClipRRect(
                    key: ValueKey(img),
                    borderRadius: BorderRadius.circular(33),
                    child: Image.file(File(img),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.eco_rounded, size: 48, color: GL.greenDark))),
                  ),
          ),
          for (final a in const [Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight])
            Align(alignment: a, child: Padding(padding: const EdgeInsets.all(14), child: _Corner(alignment: a))),
          if (_phase == _Phase.scanning)
            AnimatedBuilder(
              animation: _line,
              builder: (_, __) => Align(
                alignment: Alignment(0, -0.85 + 1.7 * Curves.easeInOut.transform(_line.value)),
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: const [BoxShadow(color: Color(0xCCFFFFFF), blurRadius: 16, spreadRadius: 4)],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Fotoğraf şeridi + seçili fotoğrafın organ etiketi.
  Widget _strip() {
    final busy = _phase == _Phase.scanning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 62,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var i = 0; i < _photos.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _Thumb(
                    key: ValueKey('thumb-$i'),
                    path: _photos[i].path,
                    organ: _photos[i].organ,
                    selected: i == _current,
                    onTap: () => setState(() => _current = i),
                    onRemove: busy ? null : () => _remove(i),
                  ),
                ),
              if (_photos.length < maxPhotos && !busy)
                Glass(
                  key: const ValueKey('add-photo-more'),
                  radius: 16,
                  padding: EdgeInsets.zero,
                  onTap: _addMore,
                  child: const SizedBox(
                    width: 62,
                    height: 62,
                    child: Icon(Icons.add_a_photo_rounded, color: GL.greenDark, semanticLabel: 'Fotoğraf ekle'),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final o in Organ.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _OrganChip(
                    organ: o,
                    selected: _photos[_current].organ == o,
                    onTap: busy ? null : () => setState(() => _photos[_current].organ = o),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _panel() {
    switch (_phase) {
      case _Phase.compose:
        if (_photos.isEmpty) {
          return Column(
            children: [
              if (!PlantIdService.hasPlantNet) ...[
                const Glass(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: GL.warn),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('Fotoğrafla tanıma henüz açık değil. Bitkini "Listeden seç" ile ekleyebilirsin.',
                            style: TextStyle(fontSize: 12.5, height: 1.4)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ] else ...[
                const Text('Yaprak, çiçek ya da meyveyi yakından ve net çek.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: GL.muted)),
                const SizedBox(height: 12),
              ],
              GreenButton(
                key: const ValueKey('scan-camera'),
                label: 'Fotoğraf çek',
                icon: Icons.photo_camera_rounded,
                onTap: () => _pick(ImageSource.camera),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _GlassAction(
                      key: const ValueKey('scan-gallery'),
                      icon: Icons.photo_library_rounded,
                      label: 'Galeriden seç',
                      onTap: () => _pick(ImageSource.gallery),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _GlassAction(
                      icon: Icons.format_list_bulleted_rounded,
                      label: 'Listeden seç',
                      onTap: () async {
                        final nav = Navigator.of(context);
                        await showAddPlantSheet(context);
                        if (mounted) nav.pop();
                      },
                    ),
                  ),
                ],
              ),
            ],
          );
        }
        return Column(
          children: [
            Text(
              _photos.length == 1
                  ? 'Aynı bitkinin çiçeğini ya da meyvesini de eklersen sonuç daha isabetli olur.'
                  : '${_photos.length} fotoğraf · en fazla $maxPhotos',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: GL.muted),
            ),
            const SizedBox(height: 10),
            GreenButton(
              key: const ValueKey('scan-identify'),
              label: 'Tanı',
              icon: Icons.center_focus_strong_rounded,
              onTap: _identify,
            ),
          ],
        );
      case _Phase.scanning:
        return const Glass(
          child: Row(
            children: [
              SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: GL.green)),
              SizedBox(width: 12),
              Expanded(child: Text('Fotoğraflar inceleniyor…', style: TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
        );
      case _Phase.error:
        return Column(
          children: [
            Glass(child: Text(_error, key: const ValueKey('scan-error'), style: const TextStyle(fontSize: 14, height: 1.5))),
            const SizedBox(height: 10),
            GreenButton(
              label: 'Tekrar dene',
              onTap: () => setState(() => _phase = _Phase.compose),
            ),
            const SizedBox(height: 10),
            _GlassAction(
              icon: Icons.format_list_bulleted_rounded,
              label: 'Listeden seç',
              onTap: () async {
                final nav = Navigator.of(context);
                await showAddPlantSheet(context);
                if (mounted) nav.pop();
              },
            ),
          ],
        );
    }
  }
}

class _GlassAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _GlassAction({super.key, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Glass(
        radius: 18,
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: SizedBox(
          height: 50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19),
              const SizedBox(width: 8),
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
        ),
      );
}

IconData organIcon(Organ o) => switch (o) {
      Organ.auto => Icons.auto_awesome_rounded,
      Organ.leaf => Icons.eco_rounded,
      Organ.flower => Icons.local_florist_rounded,
      Organ.fruit => Icons.bubble_chart_rounded,
      Organ.bark => Icons.park_rounded,
    };

class _OrganChip extends StatelessWidget {
  final Organ organ;
  final bool selected;
  final VoidCallback? onTap;
  const _OrganChip({required this.organ, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        key: ValueKey('organ-${organ.name}'),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? GL.green : GL.glassStrong,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? GL.green : GL.glassBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(organIcon(organ), size: 16, color: selected ? Colors.white : GL.greenDark),
              const SizedBox(width: 6),
              Text(organ.label,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: selected ? Colors.white : GL.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final String path;
  final Organ organ;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  const _Thumb({super.key, required this.path, required this.organ, required this.selected, required this.onTap, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 62,
        height: 62,
        child: Stack(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: selected ? GL.green : Colors.white, width: selected ? 3 : 1.5),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(File(path),
                    width: 62,
                    height: 62,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: GL.mint, child: const Icon(Icons.eco_rounded, color: GL.greenDark))),
              ),
            ),
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(organIcon(organ), size: 12, color: GL.greenDark),
              ),
            ),
            if (onRemove != null)
              Positioned(
                right: 2,
                top: 2,
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Color(0x99000000), shape: BoxShape.circle),
                    child: const Icon(Icons.close_rounded, size: 13, color: Colors.white, semanticLabel: 'Fotoğrafı kaldır'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  final Alignment alignment;
  const _Corner({required this.alignment});

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: Colors.white, width: 3);
    final top = alignment.y < 0, left = alignment.x < 0;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        border: Border(
          top: top ? side : BorderSide.none,
          bottom: top ? BorderSide.none : side,
          left: left ? side : BorderSide.none,
          right: left ? BorderSide.none : side,
        ),
      ),
    );
  }
}
