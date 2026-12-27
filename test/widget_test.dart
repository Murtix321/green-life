import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:green_life/data/care_db.dart';
import 'package:green_life/main.dart';
import 'package:green_life/data/diagnosis.dart';
import 'package:green_life/models/care.dart';
import 'package:green_life/services/light.dart';
import 'package:green_life/models/observation.dart';
import 'package:green_life/models/plant.dart';
import 'package:green_life/services/location.dart';
import 'package:green_life/services/photos.dart';
import 'package:green_life/services/plant_id.dart';
import 'package:green_life/services/store.dart';
import 'package:green_life/services/weather.dart';
import 'package:shared_preferences/shared_preferences.dart';

Plant _plant({int every = 7, int wateredAgo = 0}) => Plant(
      id: 't',
      name: 'Test',
      scientific: 'x',
      room: '',
      kind: PlantKind.leafy,
      waterEveryDays: every,
      lastWatered: DateTime.now().subtract(Duration(days: wateredAgo)),
      addedAt: DateTime.now().subtract(const Duration(days: 30)),
      light: '',
      temperature: '',
      tip: '',
    );


const _plantNetSample = """
{
  "query": {"project": "all", "organs": ["leaf", "flower"]},
  "predictedOrgans": [{"image": "a", "filename": "foto0.jpg", "organ": "leaf", "score": 0.9}],
  "language": "tr",
  "preferedReferential": "k-world-flora",
  "bestMatch": "Spathiphyllum wallisii Regel",
  "results": [
    {
      "score": 0.12,
      "species": {
        "scientificNameWithoutAuthor": "Anthurium andraeanum",
        "scientificNameAuthorship": "Linden ex André",
        "genus": {"scientificNameWithoutAuthor": "Anthurium"},
        "family": {"scientificNameWithoutAuthor": "Araceae"},
        "commonNames": ["Flamingo çiçeği"]
      },
      "gbif": {"id": "2872557"},
      "images": []
    },
    {
      "score": 0.87,
      "species": {
        "scientificNameWithoutAuthor": "Spathiphyllum wallisii",
        "scientificNameAuthorship": "Regel",
        "genus": {"scientificNameWithoutAuthor": "Spathiphyllum"},
        "family": {"scientificNameWithoutAuthor": "Araceae"},
        "commonNames": ["Barış çiçeği", "Spatifilyum"]
      },
      "gbif": {"id": "2868323"},
      "powo": {"id": "87382-1"},
      "images": [
        {"organ": "flower", "author": "Ayşe K.", "license": "cc-by-sa",
         "url": {"o": "https://x/o.jpg", "m": "https://x/m.jpg", "s": "https://x/s.jpg"}},
        {"organ": "leaf", "url": {"s": "https://x/s2.jpg"}}
      ]
    },
    {"score": 0.01, "species": {"scientificNameWithoutAuthor": ""}}
  ],
  "version": "2025-01-17 (7.3)",
  "remainingIdentificationRequests": 498
}
""";

List<IdCandidate> _fakeCandidates() => [
      const IdCandidate('Spathiphyllum wallisii', 'Barış çiçeği', 'Araceae', .87,
          genus: 'Spathiphyllum', commonNames: ['Barış çiçeği'], gbifId: '2868323',
          images: [RefImage('assets/plants/baris.webp', organ: 'leaf')]),
      const IdCandidate('Anthurium andraeanum', 'Flamingo çiçeği', 'Araceae', .09, genus: 'Anthurium'),
    ];

/// Uygulamayı başlatıp ayarlanmış süre kadar ilerletir (sonsuz animasyonlar yüzünden pumpAndSettle kullanılmaz).
Future<void> _go(WidgetTester t, [int ms = 900]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('Mevsim, teşhis, ışık', () {
    test('kışın aralık uzar, yazın kısalır, kapalıyken aynı', () {
      Season.enabled = true;
      expect(Season.waterDays(10, DateTime(2026, 1, 5)), 13);
      expect(Season.waterDays(10, DateTime(2026, 7, 5)), 9);
      expect(Season.waterDays(10, DateTime(2026, 4, 5)), 10);
      Season.enabled = false;
      expect(Season.waterDays(10, DateTime(2026, 1, 5)), 10);
    });

    test('gübre kışa denk gelirse marta, saksı değişimi bahara kayar', () {
      final p = _plant()..lastFertilized = DateTime(2026, 11, 20);
      expect(CareRules.nextFertilize(p), DateTime(2027, 3, 1));
      p.lastRepotted = DateTime(2025, 12, 10);
      expect(CareRules.nextRepot(p), DateTime(2027, 3, 1));
    });

    test('teşhis en olası nedeni öne alır', () {
      expect(Diagnoser.diagnose({Symptom.yellow, Symptom.wetSoil}).first.title, contains('Fazla sulanmış'));
      expect(Diagnoser.diagnose({Symptom.bugs}).first.title, contains('böcek'));
      expect(Diagnoser.diagnose({Symptom.brownTip}).first.title, contains('kuru'));
      expect(Diagnoser.diagnose({}), isEmpty);
    });

    test('ışık düzeyi ve bitki uygunluğu', () {
      expect(LightLevel.of(100), LightLevel.low);
      expect(LightLevel.of(2400), LightLevel.medium);
      expect(LightLevel.of(20000), LightLevel.high);
      expect(LightLevel.medium.suits('Parlak, dolaylı'), isTrue);
      expect(LightLevel.high.suits('Parlak, doğrudan güneş yok'), isFalse);
      expect(LightLevel.high.suits('Bol güneş'), isTrue);
      expect(LightLevel.low.suits('Az ışığa dayanıklı'), isTrue);
    });
  });

  group('Bakım veritabanı', () {
    test('bilimsel adla eşleşir, en uzun anahtar kazanır', () {
      expect(CareDb.match('Monstera deliciosa')!.waterDays, 8);
      expect(CareDb.match('Dracaena trifasciata')!.trName, 'Paşa Kılıcı');
      expect(CareDb.match('Dracaena marginata')!.trName, 'Ejderha Ağacı');
      expect(CareDb.match('Opuntia ficus-indica', family: 'Cactaceae')!.trName, 'Kaktüs');
      expect(CareDb.match('Bilinmeyen bitki'), isNull);
    });

    test('gerçek fotoğraflı bitkilerin görseli tanımlı', () {
      for (final sci in ['ficus lyrata', 'epipremnum aureum', 'zamioculcas', 'aloe vera', 'spathiphyllum']) {
        expect(CareDb.match(sci)!.image, startsWith('assets/plants/'), reason: sci);
      }
    });

    test('genel bakım önerisi haftada bir sulama verir', () {
      expect(CareDb.generic('Xus yus', 'Xus').waterDays, 7);
    });
  });

  group('Sulama hesapları', () {
    test('zamanı gelen bitki bugün sulanmalı', () {
      final p = _plant(every: 7, wateredAgo: 7);
      expect(p.needsWaterToday, isTrue);
      expect(p.waterLabel, 'Bugün sula');
      expect(p.statusLabel, 'Su istiyor');
    });

    test('gecikme ve sağlık puanı', () {
      final p = _plant(every: 5, wateredAgo: 8);
      expect(p.daysUntilWater, -3);
      expect(p.waterLabel, '3 gün gecikti');
      expect(p.health, lessThan(70));
    });

    test('yarın ve ileri tarih', () {
      expect(_plant(every: 7, wateredAgo: 6).waterLabel, 'Yarın');
      expect(_plant(every: 7, wateredAgo: 2).waterLabel, '5 gün sonra');
    });

    test('JSON kayıt / okuma kayıpsız', () {
      final p = _plant()
        ..image = 'assets/plants/incir.webp'
        ..photo = '/data/foto.jpg'
        ..growth.add(GrowthEntry(DateTime(2026, 1, 1), 12, photo: 'assets/plants/pasa1.webp'));
      final back = Plant.fromJson(p.toJson());
      expect(back.image, p.image);
      expect(back.photo, p.photo);
      expect(back.growth.single.photo, 'assets/plants/pasa1.webp');
      expect(back.growth.single.cm, 12);
    });
  });

  group('Hava durumu ipucu', () {
    test('sıcak, kuru, soğuk ve ideal', () {
      expect(const WeatherNow(28, 33, 50).tip, contains('sıcak'));
      expect(const WeatherNow(20, 22, 25).tip, contains('kuru'));
      expect(const WeatherNow(2, 4, 60).tip, contains('soğuk'));
      expect(const WeatherNow(20, 22, 55).tip, contains('ideal'));
    });
  });

  group('Pl@ntNet tanıma', () {
    test('yanıt adaylara çevrilir, skora göre sıralanır, boş adlar atlanır', () {
      final list = PlantIdService.parse(_plantNetSample);
      expect(list.length, 2);
      final b = list.first;
      expect(b.scientific, 'Spathiphyllum wallisii');
      expect(b.author, 'Regel');
      expect(b.commonName, 'Barış çiçeği');
      expect(b.commonNames, hasLength(2));
      expect(b.genus, 'Spathiphyllum');
      expect(b.family, 'Araceae');
      expect(b.percent, 87);
      expect(b.confidence, Confidence.high);
      expect(b.gbifId, '2868323');
      expect(b.powoId, '87382-1');
      expect(b.images.map((e) => e.url), ['https://x/m.jpg', 'https://x/s2.jpg']);
      expect(b.images.first.organ, 'flower');
      expect(b.images.first.credit, 'Ayşe K. · cc-by-sa');
      expect(list.last.confidence, Confidence.low);
    });

    test('güven seviyeleri', () {
      expect(const IdCandidate('a', null, null, .5).confidence, Confidence.high);
      expect(const IdCandidate('a', null, null, .2).confidence, Confidence.medium);
      expect(const IdCandidate('a', null, null, .19).confidence, Confidence.low);
    });

    test('tanıma kaydı JSON ile kayıpsız saklanır', () {
      final o = Observation(
        id: 'o1',
        createdAt: DateTime(2026, 12, 3, 10, 5),
        photos: [IdPhoto('/a.jpg', Organ.leaf), IdPhoto('/b.jpg', Organ.flower)],
        candidates: PlantIdService.parse(_plantNetSample),
        lat: 41.0,
        lon: 29.0,
        chosen: 1,
        plantId: 'p1',
      );
      final back = Observation.fromJson(o.toJson());
      expect(back.photos.map((p) => p.organ), [Organ.leaf, Organ.flower]);
      expect(back.candidates.first.images.first.credit, 'Ayşe K. · cc-by-sa');
      expect(back.best!.scientific, 'Anthurium andraeanum');
      expect(back.hasLocation, isTrue);
      expect(back.plantId, 'p1');
    });

    test('anahtar yoksa anlaşılır hata verir', () async {
      PlantIdService.debugOverride = null;
      if (PlantIdService.hasPlantNet) return;
      expect(() => PlantIdService.identify([IdPhoto('/x.jpg')]), throwsA(isA<PlantIdException>()));
    });

    test('store: tanıma ekle, seç, sil ve kalıcı', () async {
      SharedPreferences.setMockInitialValues({});
      final s = AppStore();
      await s.load();
      await s.signIn(name: 'Ayşe', email: 'a@b.co');
      final o = s.addObservation([IdPhoto('/a.jpg', Organ.flower)], _fakeCandidates(), lat: 41, lon: 29);
      expect(s.observations.single.best!.percent, 87);
      final s2 = AppStore();
      await s2.load();
      expect(s2.observations.single.photos.single.organ, Organ.flower);
      s.removeObservation(o);
      expect(s.observations, isEmpty);
    });
  });

  group('Uygulama durumu (store)', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('ilk girişte örnek bitkiler eklenir ve kaydedilir', () async {
      final s = AppStore();
      await s.load();
      await s.signIn(name: 'Ayşe Yılmaz', email: 'ayse@ornek.com');
      expect(s.firstName, 'Ayşe');
      expect(s.plants.length, 4);
      expect(s.dueToday.map((p) => p.name), containsAll(['Barış Çiçeği', 'Salon Sarmaşığı']));

      final s2 = AppStore();
      await s2.load();
      expect(s2.signedIn, isTrue);
      expect(s2.plants.length, 4);
      expect(s2.byId('ornek-pasa')!.growth.length, 3);
    });

    test('bakım görevi tikle / geri al', () async {
      final s = AppStore();
      await s.load();
      await s.signIn(name: 'Ayşe', email: 'a@b.co');
      final baris = s.byId('ornek-baris')!;
      CareTask task() => s.todayTasks.firstWhere((t) => t.id == 'water-ornek-baris');
      expect(task().done, isFalse);
      s.toggleTask(task());
      expect(task().done, isTrue);
      expect(baris.needsWaterToday, isFalse);
      expect(s.stamps, contains(Stamp.sprout));
      s.toggleTask(task());
      expect(baris.needsWaterToday, isTrue);
    });

    test('teşhis planı takvime eklenir, sulamaya ara verilir, kalıcıdır', () async {
      final s = AppStore();
      await s.load();
      await s.signIn(name: 'Ayşe', email: 'a@b.co');
      final baris = s.byId('ornek-baris')!;
      final c = Diagnoser.diagnose({Symptom.wetSoil}).first;
      s.addTreatment(baris, c.plan, pauseDays: c.pauseDays);
      s.addNote(baris, c.title);
      expect(baris.needsWaterToday, isFalse);
      expect(s.upcomingTasks.where((t) => t.kind == CareKind.treat), hasLength(2));
      expect(s.stamps, contains(Stamp.doctor));
      final s2 = AppStore();
      await s2.load();
      expect(s2.treatments, hasLength(3));
      expect(s2.notes.single.title, c.title);
      expect(s2.byId('ornek-baris')!.needsWaterToday, isFalse);
    });

    test('gecikme seriyi sıfırlar', () async {
      final s = AppStore();
      await s.load();
      await s.signIn(name: 'Ayşe', email: 'a@b.co');
      expect(s.streak, 1);
      s.streakStart = DateTime.now().subtract(const Duration(days: 9));
      expect(s.streak, 10);
      s.byId('ornek-baris')!.lastWatered = DateTime.now().subtract(const Duration(days: 40));
      expect(s.streak, 0);
    });

    test('bitki ekleme, büyüme kaydı, silme', () async {
      final s = AppStore();
      await s.load();
      await s.signIn(name: 'Ayşe', email: 'a@b.co');
      final p = s.addFromCare(CareDb.match('aloe vera')!);
      expect(p.image, 'assets/plants/aloe.webp');
      expect(p.waterEveryDays, 18);
      s.addGrowth(p, cm: 20);
      s.addGrowth(p, photo: '/x.jpg');
      expect(p.growth.length, 1, reason: 'aynı gün tek kayıt');
      expect(p.growth.single.cm, 20);
      expect(p.growth.single.photo, '/x.jpg');
      s.remove(p);
      expect(s.byId(p.id), isNull);
    });
  });

  group('Ekranlar', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('giriş → e-posta ile kayıt → ana sayfa → bakım → profil', (t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      final store = AppStore();
      await store.load();
      await t.pumpWidget(GreenLifeApp(store: store));
      await _go(t);

      expect(find.text('Google ile devam et'), findsOneWidget);
      expect(find.text('E-posta ile giriş yap'), findsOneWidget);

      // Geçersiz e-posta uyarısı
      await t.tap(find.byKey(const ValueKey('email-login')));
      await _go(t);
      await t.enterText(find.byKey(const ValueKey('name-field')), 'Ayşe');
      await t.enterText(find.byKey(const ValueKey('mail-field')), 'gecersiz');
      await t.tap(find.byKey(const ValueKey('email-continue')));
      await _go(t, 300);
      expect(find.textContaining('geçerli bir e-posta'), findsOneWidget);

      await t.enterText(find.byKey(const ValueKey('mail-field')), 'ayse@ornek.com');
      await t.tap(find.byKey(const ValueKey('email-continue')));
      await _go(t, 1500);

      // Defter
      expect(store.signedIn, isTrue);
      expect(find.byKey(const ValueKey('home-title')), findsOneWidget);
      expect(find.textContaining('İki bitkin'), findsOneWidget);

      // Takvim
      await t.tap(find.byTooltip('Takvim'));
      await _go(t, 1200);
      expect(find.text('Barış Çiçeği: sulama'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('check-water-ornek-baris')));
      await _go(t, 800);
      expect(store.byId('ornek-baris')!.needsWaterToday, isFalse);
      await t.tap(find.text('Yaklaşan'));
      await _go(t, 800);
      expect(find.text('Paşa Kılıcı: sulama'), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const ValueKey('alarm-switch')), 200, scrollable: find.byType(Scrollable).first);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await _go(t, 500);
      await t.tap(find.byKey(const ValueKey('alarm-switch')));
      await _go(t, 400);
      expect(store.alarmOn, isFalse);

      // Profil + çıkış
      await t.tap(find.byTooltip('Bahçem'));
      await _go(t, 1200);
      await t.tap(find.byTooltip('Profil'));
      await _go(t, 1500);
      expect(find.text('ayse@ornek.com'), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const ValueKey('sign-out')), 200, scrollable: find.byType(Scrollable).last);
      await t.drag(find.byType(Scrollable).last, const Offset(0, -400));
      await _go(t, 500);
      await t.tap(find.byKey(const ValueKey('sign-out')));
      await _go(t, 1800);
      expect(store.signedIn, isFalse);
      expect(find.text('Google ile devam et'), findsOneWidget);
      await _go(t, 6000);
    });

    testWidgets('teşhis → takvime plan, ışık ölçer → damga', (t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      LightMeter.debugOverride = () => Stream.value(2400);
      addTearDown(() => LightMeter.debugOverride = null);
      final store = AppStore();
      await store.load();
      await store.signIn(name: 'Ayşe', email: 'a@b.co');
      await t.pumpWidget(GreenLifeApp(store: store));
      await _go(t, 1200);

      await t.tap(find.byTooltip('Teşhis'));
      await _go(t, 1200);
      await t.tap(find.byKey(const ValueKey('symptom-wetSoil')));
      await _go(t, 600);
      await t.scrollUntilVisible(find.byKey(const ValueKey('diag-plan')), 200, scrollable: find.byType(Scrollable).first);
      await t.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await _go(t, 600);
      await t.tap(find.byKey(const ValueKey('diag-plan')));
      await _go(t, 1500);
      expect(store.treatments, hasLength(3));
      expect(find.byKey(const ValueKey('care-title')), findsOneWidget);

      await t.tap(find.byTooltip('Işık'));
      await _go(t, 1500);
      expect(find.text('2400 lüks'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('light-hold')));
      await _go(t, 600);
      expect(store.stamps, contains(Stamp.light));
      await _go(t, 5000);
    });

    testWidgets('bitki detayı: sulamayı kaydet ve büyüme günlüğü', (t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      final store = AppStore();
      await store.load();
      await store.signIn(name: 'Ayşe', email: 'a@b.co');
      await t.pumpWidget(GreenLifeApp(store: store));
      await _go(t, 1200);

      await t.tap(find.byKey(const ValueKey('home-plants')));
      await _go(t, 1500);
      await t.tap(find.text('Barış Çiçeği').first);
      await _go(t, 1200);
      expect(find.byKey(const ValueKey('log-water')), findsOneWidget);
      expect(find.text('Bugün sula'), findsOneWidget);

      await t.ensureVisible(find.byKey(const ValueKey('log-water')));
      await _go(t, 500);
      await t.tap(find.byKey(const ValueKey('log-water')));
      await _go(t, 800);
      expect(store.byId('ornek-baris')!.wateredToday, isTrue);
      expect(find.textContaining('Sulandı'), findsWidgets);

      await t.ensureVisible(find.byKey(const ValueKey('open-growth')));
    await _go(t, 600);
    await t.tap(find.byKey(const ValueKey('open-growth')));
      await _go(t, 2600);
      expect(find.text('Büyüme günlüğü'), findsOneWidget);
      expect(find.text('33 cm'), findsOneWidget);

      // Boy gir
      await t.tap(find.byKey(const ValueKey('add-height')));
      await _go(t, 800);
      await t.enterText(find.byKey(const ValueKey('height-field')), '35');
      await t.tap(find.byKey(const ValueKey('height-save')));
      await _go(t, 1500);
      expect(store.byId('ornek-baris')!.currentHeight, 35);
      await _go(t, 2000);
    });
    testWidgets('sulama kadranı: sayıyı seç ve kaydet', (t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final store = AppStore();
      await store.load();
      await store.signIn(name: 'Ayşe', email: 'a@b.co');
      await t.pumpWidget(GreenLifeApp(store: store));
      await _go(t, 1200);
      await t.tap(find.byKey(const ValueKey('home-plants')));
      await _go(t, 1500);
      await t.tap(find.text('Barış Çiçeği').first);
      await _go(t, 1200);
      await t.ensureVisible(find.byKey(const ValueKey('interval-tile')));
      await _go(t, 500);
      await t.tap(find.byKey(const ValueKey('interval-tile')));
      await _go(t, 1200);
      final now = store.byId('ornek-baris')!.waterEveryDays;
      await t.ensureVisible(find.byKey(ValueKey('dial-${now + 2}')));
      await _go(t, 300);
      await t.tap(find.byKey(ValueKey('dial-${now + 2}')));
      await _go(t, 400);
      await t.ensureVisible(find.byKey(const ValueKey('interval-save')));
      await _go(t, 300);
      await t.tap(find.byKey(const ValueKey('interval-save')));
      await _go(t, 1200);
      expect(store.byId('ornek-baris')!.waterEveryDays, now + 2);

      // Şeritten başka bitkiye geç
      await t.tap(find.byKey(const ValueKey('rail-ornek-pasa')));
      await _go(t, 1200);
      expect(find.byKey(const ValueKey('detail-ornek-pasa')), findsOneWidget);
      await _go(t, 5000);
    });

    testWidgets('tanıma akışı: 2 foto + organ → sonuçlar → tür → bitkilerime ekle → tanımalarım', (t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      List<IdPhoto>? sent;
      PlantIdService.debugOverride = (photos) async {
        sent = photos;
        return _fakeCandidates();
      };
      var n = 0;
      PhotoService.debugPick = (_) async => '/yok/foto${n++}.jpg';
      LocationService.debugOverride = () async => (lat: 41.02, lon: 28.98);
      addTearDown(() {
        PlantIdService.debugOverride = null;
        PhotoService.debugPick = null;
        LocationService.debugOverride = null;
      });

      final store = AppStore();
      await store.load();
      await store.signIn(name: 'Ayşe', email: 'a@b.co');
      await t.pumpWidget(GreenLifeApp(store: store));
      await _go(t, 1200);

      await t.tap(find.byTooltip('Bitki tara'));
      await _go(t, 1200);
      expect(find.text('Bitkini tanıyalım'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('scan-gallery')));
      await _go(t, 800);
      await t.tap(find.byKey(const ValueKey('organ-leaf')));
      await _go(t, 300);
      await t.tap(find.byKey(const ValueKey('add-photo-more')));
      await _go(t, 800);
      await t.tap(find.text('Galeriden seç').last);
      await _go(t, 800);
      await t.tap(find.byKey(const ValueKey('organ-flower')));
      await _go(t, 300);
      expect(find.byKey(const ValueKey('thumb-1')), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('scan-identify')));
      await _go(t, 1800);
      expect(sent!.map((p) => p.organ), [Organ.leaf, Organ.flower]);
      expect(find.text('Sonuçlar'), findsOneWidget);
      expect(find.text('Barış çiçeği'), findsOneWidget);
      expect(find.text('%87'), findsOneWidget);
      expect(find.text('Yüksek güven'), findsOneWidget);
      expect(store.observations.single.hasLocation, isTrue);

      // Diğer olasılık → tür sayfası → "Bu bitki bu"
      await t.scrollUntilVisible(find.byKey(const ValueKey('candidate-Anthurium andraeanum')), 200,
          scrollable: find.byType(Scrollable).first);
      await _go(t, 400);
      await t.tap(find.byKey(const ValueKey('candidate-Anthurium andraeanum')));
      await _go(t, 1500);
      expect(find.text('Flamingo çiçeği'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('choose-candidate')));
      await _go(t, 600);
      expect(store.observations.single.best!.scientific, 'Anthurium andraeanum');
      await t.tap(find.byTooltip('Geri'));
      await _go(t, 1500);
      expect(find.text('Düşük güven'), findsOneWidget);
      expect(find.byKey(const ValueKey('low-confidence')), findsOneWidget);

      // Bitkilerime ekle → bitki detayı
      final before = store.plants.length;
      await t.tap(find.byKey(const ValueKey('add-identified')));
      await _go(t, 2000);
      expect(store.plants.length, before + 1);
      expect(store.observations.single.plantId, isNotNull);
      expect(find.byKey(const ValueKey('log-water')), findsOneWidget);
      await _go(t, 4000);
    });

    testWidgets('tanımalarım: liste ve boş durum', (t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final store = AppStore();
      await store.load();
      await store.signIn(name: 'Ayşe', email: 'a@b.co');
      await t.pumpWidget(GreenLifeApp(store: store));
      await _go(t, 1200);
      await t.tap(find.byTooltip('Tanımalarım'));
      await _go(t, 1200);
      expect(find.text('Tanıdığın bitkiler burada birikir.'), findsOneWidget);
      await t.tap(find.byTooltip('Geri'));
      await _go(t, 1200);

      store.addObservation([IdPhoto('/yok.jpg', Organ.leaf)], _fakeCandidates());
      await _go(t, 300);
      await t.tap(find.byTooltip('Tanımalarım'));
      await _go(t, 1500);
      expect(find.text('1 tanıma · 0 tanesi haritada'), findsOneWidget);
      expect(find.text('Barış çiçeği'), findsOneWidget);
      await t.tap(find.text('Barış çiçeği'));
      await _go(t, 1500);
      expect(find.text('Sonuçlar'), findsOneWidget);
      await _go(t, 2000);
    });
  });
}
