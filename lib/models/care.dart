import 'plant.dart';

/// Takvimdeki bakım türleri.
enum CareKind { water, mist, fertilize, repot, treat }

/// Mevsime göre sulama ayarı (Kuzey yarımküre).
class Season {
  /// Ayar açık mı (Profil'den). Depo yüklenince belirlenir.
  static bool enabled = false;

  static bool isWinter([DateTime? d]) => const [12, 1, 2].contains((d ?? DateTime.now()).month);
  static bool isSummer([DateTime? d]) => const [6, 7, 8].contains((d ?? DateTime.now()).month);

  /// Kışın toprak geç kurur, yazın çabuk.
  static int waterDays(int base, [DateTime? d]) {
    if (!enabled) return base;
    if (isWinter(d)) return (base * 1.3).round();
    if (isSummer(d)) return (base * .85).round().clamp(1, 60);
    return base;
  }

  static String? note([DateTime? d]) {
    if (!enabled) return null;
    if (isWinter(d)) return 'Kış geldi: daha az su, gübre bahara kalsın.';
    if (isSummer(d)) return 'Yaz sıcağı: toprak çabuk kurur, sulama sıklaştı.';
    return null;
  }
}

/// Teşhisten gelen tek seferlik tedavi adımı.
class Treatment {
  final String id;
  final String plantId;
  final String title;
  final DateTime due;
  Treatment(this.id, this.plantId, this.title, this.due);

  Map<String, dynamic> toJson() => {'id': id, 'p': plantId, 't': title, 'd': due.toIso8601String()};
  factory Treatment.fromJson(Map<String, dynamic> j) =>
      Treatment(j['id'] as String, j['p'] as String, j['t'] as String, DateTime.parse(j['d'] as String));
}

/// Deftere yazılan teşhis notu.
class DiagnosisNote {
  final String plantId;
  final DateTime date;
  final String title;
  final String? photo;
  DiagnosisNote(this.plantId, this.date, this.title, {this.photo});

  Map<String, dynamic> toJson() => {'p': plantId, 'd': date.toIso8601String(), 't': title, if (photo != null) 'f': photo};
  factory DiagnosisNote.fromJson(Map<String, dynamic> j) =>
      DiagnosisNote(j['p'] as String, DateTime.parse(j['d'] as String), j['t'] as String, photo: j['f'] as String?);
}

/// Saksı değişimi, gübre ve nemlendirme için sıradaki gün hesapları.
class CareRules {
  /// Kurak sevenler (kaktüs, paşa kılıcı, aloe…) nemlendirme istemez.
  static bool wantsMist(Plant p) => p.waterEveryDays <= 8;

  static DateTime _plus(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

  static DateTime nextMist(Plant p) => _plus(p.lastMisted ?? p.addedAt, 4);

  /// Ayda bir; kışa denk gelirse 1 Mart'a ertelenir.
  static DateTime nextFertilize(Plant p) {
    var d = _plus(p.lastFertilized ?? p.addedAt, 30);
    if (d.month == 12) d = DateTime(d.year + 1, 3, 1);
    if (d.month <= 2) d = DateTime(d.year, 3, 1);
    return d;
  }

  /// Yılda bir; yalnızca mart–eylül arasında önerilir.
  static DateTime nextRepot(Plant p) {
    var d = _plus(p.lastRepotted ?? p.addedAt, 365);
    if (d.month >= 10) d = DateTime(d.year + 1, 3, 1);
    if (d.month <= 2) d = DateTime(d.year, 3, 1);
    return d;
  }
}
