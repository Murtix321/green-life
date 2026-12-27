import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:green_life/main.dart' as app;
import 'package:green_life/services/location.dart';
import 'package:green_life/services/photos.dart';
import 'package:green_life/services/plant_id.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

/// Gerçek Android emülatöründe uçtan uca senaryo + her adımda ekran görüntüsü.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 300);
    await binding.takeScreenshot(name);
  }

  testWidgets('Green Life uçtan uca', (t) async {
    // Emülatörde kamera ve Pl@ntNet anahtarı yok: gerçek fotoğraf dosyası ve örnek sonuç verilir.
    final dir = await getTemporaryDirectory();
    final photos = <String>[];
    for (final name in ['baris', 'pothos']) {
      final data = await rootBundle.load('assets/plants/$name.webp');
      final f = File('${dir.path}/$name.webp')..writeAsBytesSync(data.buffer.asUint8List());
      photos.add(f.path);
    }
    var n = 0;
    PhotoService.debugPick = (_) async => photos[n++ % photos.length];
    LocationService.debugOverride = () async => (lat: 41.0256, lon: 28.9744);
    PlantIdService.debugOverride = (p) async {
      await Future<void>.delayed(const Duration(seconds: 2));
      return const [
        IdCandidate('Spathiphyllum wallisii', 'Barış çiçeği', 'Araceae', .87,
            author: 'Regel',
            genus: 'Spathiphyllum',
            commonNames: ['Barış çiçeği', 'Spatifilyum'],
            gbifId: '2868323',
            powoId: '87382-1',
            images: [
              RefImage('assets/plants/baris.webp', organ: 'leaf'),
              RefImage('assets/plants/kurdele.webp', organ: 'leaf'),
              RefImage('assets/plants/pothos.webp', organ: 'leaf'),
            ]),
        IdCandidate('Anthurium andraeanum', 'Flamingo çiçeği', 'Araceae', .08,
            genus: 'Anthurium', images: [RefImage('assets/plants/orkide.webp', organ: 'flower')]),
        IdCandidate('Aglaonema commutatum', null, 'Araceae', .03, genus: 'Aglaonema'),
      ];
    };

    app.main();
    await wait(t, 4000);
    await binding.convertFlutterSurfaceToImage();
    await wait(t, 800);
    await shot(t, '01-giris');

    // Google ile giriş: emülatörde Google hesabı yok → anlaşılır hata göstermeli, çökmemeli.
    await t.tap(find.text('Google ile devam et'));
    await wait(t, 6000);
    await shot(t, '02-google-giris-sonucu');
    if (find.text('E-posta ile devam et').evaluate().isNotEmpty) {
      await t.tap(find.text('E-posta ile devam et'));
    } else {
      // Hata sayfası açılmadıysa (ör. Google ekranı açıldı) geri dönüp e-posta ile devam et
      final back = find.byTooltip('Back');
      if (back.evaluate().isNotEmpty) await t.tap(back);
      await wait(t, 1000);
      await t.tap(find.byKey(const ValueKey('email-login')));
    }
    await wait(t, 1200);

    await t.enterText(find.byKey(const ValueKey('name-field')), 'Ayşe');
    await t.enterText(find.byKey(const ValueKey('mail-field')), 'ayse@ornek.com');
    await shot(t, '03-eposta');
    await t.tap(find.byKey(const ValueKey('email-continue')));
    await wait(t, 4000);
    await shot(t, '04-defter');
    await t.drag(find.byKey(const ValueKey('home-title')), const Offset(0, -500));
    await wait(t, 1500);
    await shot(t, '05-defter-alt');

    // Tüm bitkiler → detay → büyüme günlüğü
    await t.tap(find.byKey(const ValueKey('home-plants')));
    await wait(t, 2000);
    await shot(t, '06-bitkilerim');
    await t.tap(find.text('Paşa Kılıcı').first);
    await wait(t, 2500);
    await shot(t, '07-detay');
    await t.ensureVisible(find.byKey(const ValueKey('interval-tile')));
    await wait(t, 600);
    await t.tap(find.byKey(const ValueKey('interval-tile')));
    await wait(t, 2000);
    await shot(t, '07b-kadran');
    await t.binding.handlePopRoute();
    await wait(t, 1200);
    await t.ensureVisible(find.byKey(const ValueKey('open-growth')));
    await wait(t, 600);
    await t.tap(find.byKey(const ValueKey('open-growth')));
    await wait(t, 2500);
    await shot(t, '08-buyume');
    await t.binding.handlePopRoute();
    await wait(t, 1200);
    await t.binding.handlePopRoute();
    await wait(t, 1200);

    // İnternetten arama (iNaturalist)
    await t.tap(find.byKey(const ValueKey('plants-add')));
    await wait(t, 1200);
    await t.enterText(find.byKey(const ValueKey('add-search')), 'lavanta');
    await wait(t, 7000);
    await shot(t, '09-arama-lavanta');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t, 600);
    await t.binding.handlePopRoute();
    await wait(t, 1500);
    await t.binding.handlePopRoute();
    await wait(t, 1500);

    // Takvim + damgalar
    await t.tap(find.byTooltip('Takvim'));
    await wait(t, 2000);
    await shot(t, '10-takvim');
    await t.tap(find.byKey(const ValueKey('check-water-ornek-baris')));
    await wait(t, 1200);
    await shot(t, '11-takvim-tik');
    await t.drag(find.byKey(const ValueKey('care-title')), const Offset(0, -700));
    await wait(t, 1500);
    await shot(t, '12-damgalar');

    // Teşhis
    await t.tap(find.byTooltip('Teşhis'));
    await wait(t, 2000);
    await t.tap(find.byKey(const ValueKey('symptom-yellow')));
    await t.tap(find.byKey(const ValueKey('symptom-wetSoil')));
    await wait(t, 800);
    await shot(t, '13-teshis');
    await t.drag(find.text('Ne fark ettin?'), const Offset(0, -500));
    await wait(t, 1200);
    await shot(t, '14-teshis-sonuc');

    // Işık ölçer (emülatörün sanal sensörü)
    await t.tap(find.byTooltip('Işık'));
    await wait(t, 3000);
    await shot(t, '15-isik');

    // Profil
    await t.tap(find.byTooltip('Bahçem'));
    await wait(t, 2000);
    await t.tap(find.byTooltip('Profil'));
    await wait(t, 2000);
    await shot(t, '16-profil');
    await t.binding.handlePopRoute();
    await wait(t, 1500);

    // Tarama ekranı
    await t.tap(find.byTooltip('Bitki tara'));
    await wait(t, 2000);
    await shot(t, '16b-tara');

    // Tanıma: 2 fotoğraf, organ etiketi, sonuçlar, tür sayfası, bitkilerime ekle
    await t.tap(find.byKey(const ValueKey('scan-gallery')));
    await wait(t, 1200);
    await t.tap(find.byKey(const ValueKey('organ-flower')));
    await wait(t, 400);
    await t.tap(find.byKey(const ValueKey('add-photo-more')));
    await wait(t, 1000);
    await t.tap(find.text('Galeriden seç').last);
    await wait(t, 1200);
    await t.tap(find.byKey(const ValueKey('organ-leaf')));
    await wait(t, 600);
    await shot(t, '17-tara-iki-foto');
    await t.tap(find.byKey(const ValueKey('scan-identify')));
    await wait(t, 900);
    await shot(t, '18-taraniyor');
    await wait(t, 3000);
    await shot(t, '19-sonuclar');
    await t.drag(find.byKey(const ValueKey('best-candidate')), const Offset(0, -500));
    await wait(t, 800);
    await shot(t, '20-sonuclar-diger');
    await t.drag(find.text('Diğer olasılıklar'), const Offset(0, 600));
    await wait(t, 600);
    await t.tap(find.byKey(const ValueKey('best-candidate')));
    await wait(t, 2500);
    await shot(t, '21-tur');
    await t.binding.handlePopRoute();
    await wait(t, 1200);
    await t.tap(find.byKey(const ValueKey('add-identified')));
    await wait(t, 3000);
    await shot(t, '22-eklendi');
    await t.binding.handlePopRoute();
    await wait(t, 1200);
    await t.binding.handlePopRoute();
    await wait(t, 1500);
    await t.tap(find.byTooltip('Tanımalarım'));
    await wait(t, 2000);
    await shot(t, '23-tanimalarim');
    await t.tap(find.text('Harita'));
    await wait(t, 6000);
    await shot(t, '24-harita');
  });
}
