import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../data/care_db.dart';
import '../models/observation.dart';
import '../models/plant.dart';

export '../models/observation.dart' show IdCandidate, IdPhoto, Organ, OrganText, RefImage, Confidence, ConfidenceText;

/// API anahtarları kodun içine yazılmaz; çalıştırırken verilir:
/// flutter run --dart-define=PLANTNET_KEY=xxx --dart-define=PERENUAL_KEY=yyy
const plantNetKey = String.fromEnvironment('PLANTNET_KEY');
const perenualKey = String.fromEnvironment('PERENUAL_KEY');

class PlantIdException implements Exception {
  final String message;
  PlantIdException(this.message);
  @override
  String toString() => message;
}

class PlantIdService {
  static bool get hasPlantNet => plantNetKey.isNotEmpty || debugOverride != null;

  /// Testlerde gerçek API yerine kullanılır.
  static Future<List<IdCandidate>> Function(List<IdPhoto> photos)? debugOverride;

  /// Pl@ntNet ile tanıma (ücretsiz: günde 500). En fazla 5 fotoğraf, her biri organ etiketli.
  static Future<List<IdCandidate>> identify(List<IdPhoto> photos) async {
    if (photos.isEmpty) throw PlantIdException('En az bir fotoğraf ekle.');
    final o = debugOverride;
    if (o != null) return o(photos);
    if (plantNetKey.isEmpty) {
      throw PlantIdException(
        'Fotoğrafla tanıma için Pl@ntNet anahtarı henüz eklenmemiş. '
        'Şimdilik bitkini "Listeden seç" ile ekleyebilirsin.',
      );
    }
    final uri = Uri.parse(
      'https://my-api.plantnet.org/v2/identify/all'
      '?api-key=$plantNetKey&lang=tr&nb-results=5&include-related-images=true',
    );
    final http.Response res;
    try {
      res = await http.Response.fromStream(await _send(uri, photos.take(5).toList()));
    } on SocketException {
      throw PlantIdException('İnternet bağlantısı yok gibi görünüyor. Bağlanınca tekrar dene.');
    } on PlantIdException {
      rethrow;
    } catch (_) {
      throw PlantIdException('Tanıma servisine ulaşılamadı. Biraz sonra tekrar dene.');
    }

    if (res.statusCode == 404) {
      throw PlantIdException('Bu fotoğrafta bitki bulunamadı. Yaprağı ya da çiçeği yakından, net çekmeyi dene.');
    }
    if (res.statusCode == 429) {
      throw PlantIdException('Bugünkü ücretsiz tanıma hakkı doldu. Yarın tekrar dene.');
    }
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw PlantIdException('Pl@ntNet anahtarı geçersiz görünüyor.');
    }
    if (res.statusCode == 413) {
      throw PlantIdException('Fotoğraflar çok büyük. Daha az fotoğrafla dene.');
    }
    if (res.statusCode != 200) {
      throw PlantIdException('Tanıma başarısız (hata ${res.statusCode}).');
    }
    final out = parse(utf8.decode(res.bodyBytes));
    if (out.isEmpty) throw PlantIdException('Bitki tanınamadı. Başka bir açıdan tekrar dene.');
    return out;
  }

  /// "organs" alanı her fotoğraf için ayrı (tekrar eden alan) gönderilmelidir;
  /// http.MultipartRequest bunu desteklemediği için gövde elle kurulur.
  static Future<http.StreamedResponse> _send(Uri uri, List<IdPhoto> photos) async {
    final boundary = 'greenlife${DateTime.now().microsecondsSinceEpoch}';
    final body = BytesBuilder();
    void text(String t) => body.add(utf8.encode(t));
    for (final p in photos) {
      text('--$boundary\r\nContent-Disposition: form-data; name="organs"\r\n\r\n${p.organ.api}\r\n');
    }
    for (var i = 0; i < photos.length; i++) {
      text('--$boundary\r\nContent-Disposition: form-data; name="images"; filename="foto$i.jpg"\r\n'
          'Content-Type: image/jpeg\r\n\r\n');
      body.add(await File(photos[i].path).readAsBytes());
      text('\r\n');
    }
    text('--$boundary--\r\n');
    final req = http.Request('POST', uri)
      ..headers['content-type'] = 'multipart/form-data; boundary=$boundary'
      ..bodyBytes = body.takeBytes();
    return req.send().timeout(const Duration(seconds: 40));
  }

  /// Pl@ntNet yanıtını adaylara çevirir.
  static List<IdCandidate> parse(String json) {
    final body = jsonDecode(json) as Map<String, dynamic>;
    final results = (body['results'] as List? ?? []);
    final out = <IdCandidate>[];
    for (final r in results) {
      final m = Map<String, dynamic>.from(r as Map);
      final sp = Map<String, dynamic>.from((m['species'] ?? {}) as Map);
      final names = (sp['commonNames'] as List? ?? []).map((e) => e.toString()).toList();
      String? sci(dynamic x) => x is Map ? (x['scientificNameWithoutAuthor'] ?? x['scientificName'])?.toString() : null;
      String? id(dynamic x) => x is Map && x['id'] != null ? x['id'].toString() : null;
      final imgs = <RefImage>[];
      for (final i in (m['images'] as List? ?? [])) {
        final im = Map<String, dynamic>.from(i as Map);
        final url = im['url'] is Map ? Map<String, dynamic>.from(im['url'] as Map) : const <String, dynamic>{};
        final u = (url['m'] ?? url['s'] ?? url['o'])?.toString();
        if (u == null) continue;
        final who = im['author']?.toString();
        final lic = im['license']?.toString();
        imgs.add(RefImage(u,
            organ: im['organ']?.toString(),
            credit: [if (who != null && who.isNotEmpty) who, if (lic != null && lic.isNotEmpty) lic].join(' · ')));
      }
      final name = (sp['scientificNameWithoutAuthor'] ?? '').toString();
      if (name.isEmpty) continue;
      out.add(IdCandidate(
        name,
        names.isEmpty ? null : names.first,
        sci(sp['family']),
        (m['score'] as num?)?.toDouble() ?? 0,
        author: sp['scientificNameAuthorship']?.toString(),
        commonNames: names,
        genus: sci(sp['genus']),
        gbifId: id(m['gbif']),
        powoId: id(m['powo']),
        images: imgs,
      ));
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out;
  }

  /// Bakım bilgisini bulur: önce yerel Türkçe veritabanı, yoksa (anahtar varsa) Perenual,
  /// o da yoksa genel bakım önerisi.
  static Future<CareInfo> careFor(IdCandidate c) async {
    final local = CareDb.match(c.scientific, family: c.family);
    if (local != null) return local;
    final name = c.commonName ?? c.scientific;
    if (perenualKey.isNotEmpty) {
      final remote = await _perenual(c.scientific, name);
      if (remote != null) return remote;
    }
    return CareDb.generic(c.scientific, name);
  }

  static Future<CareInfo?> _perenual(String scientific, String name) async {
    try {
      final q = Uri.encodeQueryComponent(scientific);
      final uri = Uri.parse('https://perenual.com/api/v2/species-list?key=$perenualKey&q=$q');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final data = (body['data'] as List? ?? []);
      if (data.isEmpty) return null;
      final first = Map<String, dynamic>.from(data.first as Map);
      final watering = (first['watering'] ?? '').toString().toLowerCase();
      final sunlight = first['sunlight'];
      final days = switch (watering) {
        'frequent' => 4,
        'average' => 7,
        'minimum' => 14,
        'none' => 21,
        _ => 7,
      };
      final waterText = switch (watering) {
        'frequent' => '3–5 günde bir',
        'average' => 'Haftada bir',
        'minimum' => '2 haftada bir',
        'none' => '3 haftada bir',
        _ => 'Haftada bir (genel öneri)',
      };
      String light = 'Parlak, dolaylı';
      if (sunlight is List && sunlight.isNotEmpty) {
        final s = sunlight.first.toString().toLowerCase();
        if (s.contains('full sun')) {
          light = 'Bol güneş';
        } else if (s.contains('shade')) {
          light = 'Yarı gölge';
        }
      }
      return CareInfo(
        keys: const [],
        trName: name,
        scientific: scientific,
        waterDays: days,
        waterText: waterText,
        light: light,
        temperature: '18–25 °C',
        tip: 'Sulamadan önce toprağı yokla: üst 2–3 cm kuruysa sula.',
        kind: PlantKind.leafy,
      );
    } catch (_) {
      return null;
    }
  }
}

