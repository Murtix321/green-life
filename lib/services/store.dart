import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/care_db.dart';
import '../models/care.dart';
import '../models/observation.dart';
import '../models/plant.dart';
import 'notifications.dart';

/// Takvimdeki bir görev.
class CareTask {
  final Plant plant;
  final CareKind kind;
  final String title;
  final String sub;
  final DateTime due;
  final bool done;
  final Treatment? treatment;
  const CareTask(this.plant, this.title, this.sub, this.done, {this.kind = CareKind.water, required this.due, this.treatment});

  String get id => '${kind.name}-${treatment?.id ?? plant.id}';
}

/// Deftere basılan damgalar.
enum Stamp {
  sprout('İlk filiz', 'İlk bakımını yap'),
  week('7 gün seri', '7 gün hiç gecikme olmasın'),
  month('30 gün seri', '30 gün hiç gecikme olmasın'),
  doctor('Bitki doktoru', 'İlk teşhisini deftere yaz'),
  light('Işık avcısı', 'Bir yerin ışığını ölç'),
  collector('Koleksiyoncu', '5 bitkin olsun');

  final String label;
  final String hint;
  const Stamp(this.label, this.hint);
}

/// Uygulamanın tüm durumu. Telefonda yerel olarak saklanır.
class AppStore extends ChangeNotifier {
  static const _key = 'green_life_state_v1';
  SharedPreferences? _prefs;

  bool signedIn = false;
  String userName = '';
  String userEmail = '';
  String? photoUrl;
  bool alarmOn = true;
  int alarmHour = 9;
  int alarmMinute = 0;
  String cityName = 'İstanbul';
  double cityLat = 41.01;
  double cityLon = 28.97;
  List<Plant> plants = [];
  List<Observation> observations = [];
  bool saveLocation = true;
  bool seasonal = true;
  List<Treatment> treatments = [];
  List<DiagnosisNote> notes = [];
  final Set<Stamp> stamps = {};

  /// Gecikmesiz serinin başladığı gün.
  DateTime streakStart = dateOnly(DateTime.now());

  /// Bugün tamamlanan görevler (görev id'leri) — yalnızca bugün için tutulur.
  final Set<String> _doneToday = {};

  /// Geri alabilmek için görev tamamlanmadan önceki tarih.
  final Map<String, DateTime?> _before = {};

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    Season.enabled = seasonal;
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      signedIn = j['signedIn'] == true;
      userName = (j['userName'] ?? '') as String;
      userEmail = (j['userEmail'] ?? '') as String;
      photoUrl = j['photoUrl'] as String?;
      alarmOn = j['alarmOn'] != false;
      alarmHour = (j['alarmHour'] ?? 9) as int;
      alarmMinute = (j['alarmMinute'] ?? 0) as int;
      cityName = (j['cityName'] ?? cityName) as String;
      cityLat = ((j['cityLat'] ?? cityLat) as num).toDouble();
      cityLon = ((j['cityLon'] ?? cityLon) as num).toDouble();
      plants = ((j['plants'] ?? []) as List)
          .map((e) => Plant.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      observations = ((j['observations'] ?? []) as List)
          .map((e) => Observation.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      saveLocation = j['saveLocation'] != false;
      seasonal = j['seasonal'] != false;
      Season.enabled = seasonal;
      treatments = ((j['treatments'] ?? []) as List)
          .map((e) => Treatment.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      notes = ((j['notes'] ?? []) as List)
          .map((e) => DiagnosisNote.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      stamps.addAll(Stamp.values.where((x) => ((j['stamps'] ?? []) as List).contains(x.name)));
      streakStart = DateTime.tryParse((j['streakStart'] ?? '') as String) ?? streakStart;
    } catch (e) {
      debugPrint('Kayıt okunamadı: $e');
    }
  }

  Future<void> _save({bool reschedule = false}) async {
    if (streak >= 7) stamps.add(Stamp.week);
    if (streak >= 30) stamps.add(Stamp.month);
    if (plants.length >= 5) stamps.add(Stamp.collector);
    notifyListeners();
    await _prefs?.setString(
      _key,
      jsonEncode({
        'signedIn': signedIn,
        'userName': userName,
        'userEmail': userEmail,
        'photoUrl': photoUrl,
        'alarmOn': alarmOn,
        'alarmHour': alarmHour,
        'alarmMinute': alarmMinute,
        'cityName': cityName,
        'cityLat': cityLat,
        'cityLon': cityLon,
        'plants': plants.map((p) => p.toJson()).toList(),
        'observations': observations.map((o) => o.toJson()).toList(),
        'saveLocation': saveLocation,
        'seasonal': seasonal,
        'treatments': treatments.map((t) => t.toJson()).toList(),
        'notes': notes.map((n) => n.toJson()).toList(),
        'stamps': stamps.map((x) => x.name).toList(),
        'streakStart': streakStart.toIso8601String(),
      }),
    );
    if (reschedule) await _reschedule();
  }

  Future<void> _reschedule() =>
      WaterAlarms.rescheduleAll(plants, enabled: alarmOn, hour: alarmHour, minute: alarmMinute);

  String get alarmTimeText =>
      '${alarmHour.toString().padLeft(2, '0')}:${alarmMinute.toString().padLeft(2, '0')}';

  String get firstName => userName.trim().isEmpty ? 'Bitki Dostu' : userName.trim().split(' ').first;

  // ---------- Hesap ----------

  Future<void> signIn({required String name, required String email, String? photo}) async {
    signedIn = true;
    userName = name;
    userEmail = email;
    photoUrl = photo;
    if (plants.isEmpty) {
      streakStart = dateOnly(DateTime.now());
      _seedExamples();
    }
    await WaterAlarms.requestPermission();
    await _save(reschedule: true);
  }

  Future<void> signOut() async {
    signedIn = false;
    await _save();
  }

  // ---------- Tanımalar (gözlemler) ----------

  Observation addObservation(List<IdPhoto> photos, List<IdCandidate> candidates, {double? lat, double? lon}) {
    final o = Observation(
      id: 'obs-${DateTime.now().microsecondsSinceEpoch}',
      createdAt: DateTime.now(),
      photos: photos.map((p) => IdPhoto(p.path, p.organ)).toList(),
      candidates: candidates,
      lat: lat,
      lon: lon,
    );
    observations.insert(0, o);
    _save();
    return o;
  }

  Observation? observationById(String id) {
    for (final o in observations) {
      if (o.id == id) return o;
    }
    return null;
  }

  void updateObservation(Observation o) => _save();

  void removeObservation(Observation o) {
    observations.removeWhere((x) => x.id == o.id);
    _save();
  }

  void setSaveLocation(bool v) {
    saveLocation = v;
    _save();
  }

  // ---------- Bitkiler ----------

  Plant? byId(String id) {
    for (final p in plants) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<Plant> get dueToday => plants.where((p) => p.needsWaterToday).toList();

  /// Gününde yapılan bakımların serisi: gecikmiş sulama varsa 0.
  int get streak {
    if (plants.any((p) => p.daysUntilWater < 0)) return 0;
    return dateOnly(DateTime.now()).difference(dateOnly(streakStart)).inHours ~/ 24 + 1;
  }

  static int daysFromToday(DateTime d) => (dateOnly(d).difference(dateOnly(DateTime.now())).inHours / 24).round();

  static String dueLabel(DateTime d) {
    final n = daysFromToday(d);
    if (n < 0) return '${-n} gün gecikti';
    if (n == 0) return 'Bugün';
    if (n == 1) return 'Yarın';
    return '$n gün sonra';
  }

  String _title(Plant p, CareKind k) => switch (k) {
        CareKind.water => '${p.name}: sulama',
        CareKind.mist => '${p.name}: nemlendirme',
        CareKind.fertilize => '${p.name}: gübre',
        CareKind.repot => '${p.name}: saksı değişimi',
        CareKind.treat => p.name,
      };

  DateTime _due(Plant p, CareKind k) => switch (k) {
        CareKind.water => p.nextWater,
        CareKind.mist => CareRules.nextMist(p),
        CareKind.fertilize => CareRules.nextFertilize(p),
        CareKind.repot => CareRules.nextRepot(p),
        CareKind.treat => DateTime.now(),
      };

  /// Tüm görevler, gününe göre sıralı.
  List<CareTask> get allTasks {
    final out = <CareTask>[];
    for (final p in plants) {
      for (final k in const [CareKind.water, CareKind.mist, CareKind.fertilize, CareKind.repot]) {
        if (k == CareKind.mist && !CareRules.wantsMist(p)) continue;
        final due = _due(p, k);
        final done = _doneToday.contains('${k.name}-${p.id}');
        out.add(CareTask(p, _title(p, k), done ? 'Bugün yapıldı' : dueLabel(due), done, kind: k, due: due));
      }
    }
    for (final t in treatments) {
      final p = byId(t.plantId);
      if (p == null) continue;
      out.add(CareTask(p, '${p.name}: ${t.title}', dueLabel(t.due), false, kind: CareKind.treat, due: t.due, treatment: t));
    }
    out.sort((a, b) => a.due.compareTo(b.due));
    return out;
  }

  /// Bugün yapılacaklar (gecikenler dahil) ve bugün tamamlananlar.
  List<CareTask> get todayTasks => allTasks.where((t) => t.done || daysFromToday(t.due) <= 0).toList();

  List<CareTask> get upcomingTasks => allTasks.where((t) => !t.done && daysFromToday(t.due) > 0).toList();

  void _noteCare(Plant p) {
    if (p.daysUntilWater < 0) streakStart = dateOnly(DateTime.now());
    stamps.add(Stamp.sprout);
  }

  DateTime? _last(Plant p, CareKind k) => switch (k) {
        CareKind.water => p.lastWatered,
        CareKind.mist => p.lastMisted,
        CareKind.fertilize => p.lastFertilized,
        CareKind.repot => p.lastRepotted,
        CareKind.treat => null,
      };

  void _setLast(Plant p, CareKind k, DateTime? d) {
    switch (k) {
      case CareKind.water:
        p.lastWatered = d ?? DateTime.now();
      case CareKind.mist:
        p.lastMisted = d;
      case CareKind.fertilize:
        p.lastFertilized = d;
      case CareKind.repot:
        p.lastRepotted = d;
      case CareKind.treat:
        break;
    }
  }

  /// Görevi işaretle; bugün işaretlenen tekrar dokununca geri alınır.
  void toggleTask(CareTask t) {
    if (t.treatment != null) {
      treatments.removeWhere((x) => x.id == t.treatment!.id);
      _save(reschedule: true);
      return;
    }
    final key = '${t.kind.name}-${t.plant.id}';
    if (_doneToday.remove(key)) {
      _setLast(t.plant, t.kind, _before.remove(key));
    } else {
      _before[key] = _last(t.plant, t.kind);
      _doneToday.add(key);
      if (t.kind == CareKind.water) _noteCare(t.plant);
      stamps.add(Stamp.sprout);
      _setLast(t.plant, t.kind, DateTime.now());
    }
    _save(reschedule: true);
  }

  Plant addFromCare(CareInfo c, {String? name, String room = 'Salon', String? photo}) {
    final now = DateTime.now();
    final p = Plant(
      id: now.microsecondsSinceEpoch.toString(),
      name: name ?? _shortName(c.trName),
      scientific: c.scientific,
      room: room,
      kind: c.kind,
      waterEveryDays: c.waterDays,
      lastWatered: now,
      addedAt: now,
      light: c.light,
      temperature: c.temperature,
      humidity: c.humidity,
      tip: c.tip,
      image: c.image,
      photo: photo,
      growth: [if (photo != null) GrowthEntry(now, 0, photo: photo)],
    );
    plants.add(p);
    _save(reschedule: true);
    return p;
  }

  void water(Plant p) {
    _noteCare(p);
    _before['water-${p.id}'] = p.lastWatered;
    p.lastWatered = DateTime.now();
    _doneToday.add('water-${p.id}');
    _save(reschedule: true);
  }

  /// Bugünün boyunu ve/veya fotoğrafını kaydet.
  void addGrowth(Plant p, {double? cm, String? photo}) {
    final today = dateOnly(DateTime.now());
    GrowthEntry? old;
    for (final g in p.growth) {
      if (dateOnly(g.date) == today) old = g;
    }
    p.growth.removeWhere((g) => dateOnly(g.date) == today);
    p.growth.add(GrowthEntry(DateTime.now(), cm ?? old?.cm ?? p.currentHeight, photo: photo ?? old?.photo));
    p.growth.sort((a, b) => a.date.compareTo(b.date));
    _save();
  }

  void updatePlant(Plant p, {String? name, String? room, int? waterEveryDays}) {
    if (name != null && name.trim().isNotEmpty) p.name = name.trim();
    if (room != null) p.room = room;
    if (waterEveryDays != null) p.waterEveryDays = waterEveryDays.clamp(1, 60);
    _save(reschedule: true);
  }

  void remove(Plant p) {
    plants.removeWhere((x) => x.id == p.id);
    treatments.removeWhere((x) => x.plantId == p.id);
    notes.removeWhere((x) => x.plantId == p.id);
    _save(reschedule: true);
  }

  // ---------- Teşhis, ışık, mevsim ----------

  /// Teşhis planını takvime ekler. [pauseDays] > 0 ise sulamaya ara verilir.
  void addTreatment(Plant p, List<(int, String)> steps, {int pauseDays = 0}) {
    final today = dateOnly(DateTime.now());
    var i = 0;
    treatments.removeWhere((t) => t.plantId == p.id);
    for (final (day, title) in steps) {
      treatments.add(Treatment('${p.id}-${i++}', p.id, title, DateTime(today.year, today.month, today.day + day)));
    }
    p.snoozeUntil = pauseDays > 0 ? DateTime(today.year, today.month, today.day + pauseDays) : null;
    _save(reschedule: true);
  }

  void addNote(Plant p, String title, {String? photo}) {
    notes.insert(0, DiagnosisNote(p.id, DateTime.now(), title, photo: photo));
    stamps.add(Stamp.doctor);
    _save();
  }

  void earn(Stamp x) {
    if (stamps.add(x)) _save();
  }

  void setSeasonal(bool v) {
    seasonal = v;
    Season.enabled = v;
    _save(reschedule: true);
  }

  // ---------- Alarm & şehir ----------

  void setAlarm(bool on) {
    alarmOn = on;
    _save(reschedule: true);
  }

  void setAlarmTime(int h, int m) {
    alarmHour = h;
    alarmMinute = m;
    _save(reschedule: true);
  }

  void setCity(String name, double lat, double lon) {
    cityName = name;
    cityLat = lat;
    cityLon = lon;
    _save();
  }

  // ---------- Örnek veriler ----------

  static String _shortName(String tr) {
    final i = tr.indexOf(' (');
    return i > 0 ? tr.substring(0, i) : tr;
  }

  void _seedExamples() {
    final now = DateTime.now();
    DateTime ago(int d) => now.subtract(Duration(days: d));
    Plant make(String sci, String id, String room, int wateredAgo, int addedAgo, {List<GrowthEntry>? growth}) {
      final c = CareDb.match(sci)!;
      return Plant(
        id: id,
        name: _shortName(c.trName),
        scientific: c.scientific,
        room: room,
        kind: c.kind,
        waterEveryDays: c.waterDays,
        // wateredAgo: sulama gününe göre; 0 = bugün zamanı geldi.
        lastWatered: ago(Season.waterDays(c.waterDays) - wateredAgo),
        addedAt: ago(addedAgo),
        light: c.light,
        temperature: c.temperature,
        humidity: c.humidity,
        tip: c.tip,
        image: c.image,
        growth: growth,
        lastMisted: ago(1),
        lastFertilized: ago(10),
        lastRepotted: ago(30),
      );
    }

    plants = [
      make('ficus lyrata', 'ornek-incir', 'Salon', 3, 50, growth: [GrowthEntry(ago(50), 62), GrowthEntry(ago(20), 70), GrowthEntry(now, 74)]),
      make('dracaena trifasciata', 'ornek-pasa', 'Yatak odası', 14, 239, growth: [
        GrowthEntry(ago(239), 12, photo: 'assets/plants/pasa1.webp'),
        GrowthEntry(ago(150), 38, photo: 'assets/plants/pasa2.webp'),
        GrowthEntry(now, 55, photo: 'assets/plants/pasa3.webp'),
      ]),
      make('spathiphyllum', 'ornek-baris', 'Mutfak', 0, 30, growth: [GrowthEntry(ago(30), 28), GrowthEntry(now, 33)]),
      make('epipremnum aureum', 'ornek-pothos', 'Çalışma odası', 0, 20),
    ];
  }
}

/// Uygulama durumunu widget ağacına taşır: `StoreScope.of(context)`.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);

  static AppStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  static AppStore read(BuildContext context) => context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
