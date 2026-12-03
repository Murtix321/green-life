/// Pl@ntNet tanımasında fotoğrafın hangi organı gösterdiği.
enum Organ { auto, leaf, flower, fruit, bark }

extension OrganText on Organ {
  /// Pl@ntNet API'sinin beklediği değer.
  String get api => name;

  String get label => switch (this) {
        Organ.auto => 'Otomatik',
        Organ.leaf => 'Yaprak',
        Organ.flower => 'Çiçek',
        Organ.fruit => 'Meyve',
        Organ.bark => 'Gövde',
      };

  static Organ parse(String? s) => Organ.values.firstWhere((o) => o.name == s, orElse: () => Organ.auto);
}

/// Tanımaya gönderilen tek fotoğraf.
class IdPhoto {
  final String path;
  Organ organ;
  IdPhoto(this.path, [this.organ = Organ.auto]);

  Map<String, dynamic> toJson() => {'p': path, 'o': organ.name};
  factory IdPhoto.fromJson(Map<String, dynamic> j) => IdPhoto(j['p'] as String, OrganText.parse(j['o'] as String?));
}

/// Pl@ntNet'in benzer bulduğu, açık lisanslı referans görsel.
class RefImage {
  final String url;
  final String? organ;
  final String? credit;
  const RefImage(this.url, {this.organ, this.credit});

  Map<String, dynamic> toJson() => {'u': url, 'o': organ, 'c': credit};
  factory RefImage.fromJson(Map<String, dynamic> j) =>
      RefImage(j['u'] as String, organ: j['o'] as String?, credit: j['c'] as String?);
}

/// Olası tür.
class IdCandidate {
  final String scientific;
  final String? author;
  final String? commonName;
  final List<String> commonNames;
  final String? genus;
  final String? family;
  final double score; // 0..1
  final String? gbifId;
  final String? powoId;
  final List<RefImage> images;

  const IdCandidate(
    this.scientific,
    this.commonName,
    this.family,
    this.score, {
    this.author,
    this.commonNames = const [],
    this.genus,
    this.gbifId,
    this.powoId,
    this.images = const [],
  });

  int get percent => (score * 100).round();

  /// Kullanıcıya gösterilen güven seviyesi.
  Confidence get confidence => score >= .5
      ? Confidence.high
      : score >= .2
          ? Confidence.medium
          : Confidence.low;

  String get displayName => commonName ?? scientific;

  Map<String, dynamic> toJson() => {
        's': scientific,
        'a': author,
        'c': commonName,
        'cs': commonNames,
        'g': genus,
        'f': family,
        'sc': score,
        'gb': gbifId,
        'pw': powoId,
        'im': images.map((e) => e.toJson()).toList(),
      };

  factory IdCandidate.fromJson(Map<String, dynamic> j) => IdCandidate(
        j['s'] as String,
        j['c'] as String?,
        j['f'] as String?,
        ((j['sc'] ?? 0) as num).toDouble(),
        author: j['a'] as String?,
        commonNames: ((j['cs'] ?? []) as List).map((e) => e.toString()).toList(),
        genus: j['g'] as String?,
        gbifId: j['gb'] as String?,
        powoId: j['pw'] as String?,
        images: ((j['im'] ?? []) as List).map((e) => RefImage.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

enum Confidence { high, medium, low }

extension ConfidenceText on Confidence {
  String get label => switch (this) {
        Confidence.high => 'Yüksek güven',
        Confidence.medium => 'Orta güven',
        Confidence.low => 'Düşük güven',
      };
}

/// Bir tanıma kaydı: fotoğraflar, tarih, isteğe bağlı konum ve adaylar.
class Observation {
  final String id;
  final DateTime createdAt;
  final List<IdPhoto> photos;
  double? lat;
  double? lon;
  List<IdCandidate> candidates;
  int chosen;
  String? plantId;

  Observation({
    required this.id,
    required this.createdAt,
    required this.photos,
    required this.candidates,
    this.lat,
    this.lon,
    this.chosen = 0,
    this.plantId,
  });

  IdCandidate? get best => candidates.isEmpty ? null : candidates[chosen.clamp(0, candidates.length - 1)];
  bool get hasLocation => lat != null && lon != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        't': createdAt.toIso8601String(),
        'ph': photos.map((e) => e.toJson()).toList(),
        'lat': lat,
        'lon': lon,
        'ca': candidates.map((e) => e.toJson()).toList(),
        'ch': chosen,
        'pl': plantId,
      };

  factory Observation.fromJson(Map<String, dynamic> j) => Observation(
        id: j['id'] as String,
        createdAt: DateTime.parse(j['t'] as String),
        photos: ((j['ph'] ?? []) as List).map((e) => IdPhoto.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        lat: (j['lat'] as num?)?.toDouble(),
        lon: (j['lon'] as num?)?.toDouble(),
        candidates:
            ((j['ca'] ?? []) as List).map((e) => IdCandidate.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
        chosen: (j['ch'] ?? 0) as int,
        plantId: j['pl'] as String?,
      );
}
