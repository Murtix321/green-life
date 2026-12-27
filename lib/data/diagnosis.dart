/// Belirtiden olası nedene: internet ve ücret gerektirmeyen basit kural rehberi.
/// Kesin tanı değil, ilk bakılacak yeri gösterir.
enum Symptom {
  yellow('Sararma'),
  brownTip('Kuru uç'),
  spots('Leke'),
  bugs('Böcek'),
  droop('Sarkma'),
  wetSoil('Islak toprak'),
  drySoil('Kupkuru toprak'),
  pale('Solgun, uzamış'),
  mushy('Yumuşak gövde');

  final String label;
  const Symptom(this.label);
}

class Cause {
  final String title;
  final String why;
  final Map<Symptom, int> weights;

  /// (kaç gün sonra, takvimdeki adım)
  final List<(int, String)> plan;
  final List<String> steps;

  /// Sulamaya verilecek ara (gün).
  final int pauseDays;

  const Cause(this.title, this.why, this.weights, this.steps, this.plan, {this.pauseDays = 0});
}

class Diagnoser {
  static const causes = [
    Cause(
      'Fazla sulanmış olabilir',
      'Kökler havasız kalınca yapraklar sararır ve gövde yumuşar.',
      {Symptom.wetSoil: 4, Symptom.yellow: 2, Symptom.mushy: 3, Symptom.droop: 1},
      ['Bir hafta su verme.', 'Saksı altındaki deliği kontrol et.', 'Kökler yumuşaksa toprağı değiştir.'],
      [(0, 'saksı deliğini kontrol et'), (3, 'toprak kurudu mu bak'), (7, 'kökleri kontrol et')],
      pauseDays: 7,
    ),
    Cause(
      'Susuz kalmış olabilir',
      'Toprak tamamen kurursa bitki yapraklarını sarkıtır, uçlar kurur.',
      {Symptom.drySoil: 4, Symptom.droop: 2, Symptom.brownTip: 1, Symptom.yellow: 1},
      ['Saksıyı 20 dakika su dolu kaba koy.', 'Fazla suyu süzdür.', 'Sonraki sulamayı geciktirme.'],
      [(0, 'alttan sula'), (2, 'yapraklar toparlandı mı bak')],
    ),
    Cause(
      'Hava çok kuru',
      'Kalorifer ve klima nemi düşürür; uçlar kahverengileşir.',
      {Symptom.brownTip: 4, Symptom.drySoil: 1},
      ['Peteğin yanından uzaklaştır.', 'Yapraklarını sisle.', 'Altına çakıllı su tabağı koy.'],
      [(0, 'peteğin yanından al'), (1, 'yaprakları sisle'), (4, 'yaprakları sisle')],
    ),
    Cause(
      'Işık yetersiz olabilir',
      'Az ışıkta bitki ışığa doğru uzar, rengi solar.',
      {Symptom.pale: 4, Symptom.yellow: 1},
      ['Pencereye yaklaştır.', 'Saksıyı haftada bir çevir.', 'Işık ölçerle yeni yeri kontrol et.'],
      [(0, 'aydınlık bir yere al'), (7, 'saksıyı çevir')],
    ),
    Cause(
      'Mantar ya da yaprak lekesi',
      'Islak kalan yapraklarda lekeler oluşup yayılabilir.',
      {Symptom.spots: 4, Symptom.yellow: 1, Symptom.wetSoil: 1},
      ['Lekeli yaprakları kes.', 'Yapraklara su püskürtme.', 'Havadar bir yerde tut.'],
      [(0, 'lekeli yaprakları kes'), (7, 'yeni leke var mı bak')],
    ),
    Cause(
      'Zararlı böcek var',
      'Kırmızı örümcek, unlu bit ya da kabuklu bit öz suyunu emer.',
      {Symptom.bugs: 6, Symptom.spots: 1, Symptom.yellow: 1},
      ['Diğer bitkilerden ayır.', 'Yaprakların iki yüzünü arap sabunlu suyla sil.', '5 gün arayla üç kez tekrarla.'],
      [(0, 'sabunlu suyla sil'), (5, 'sabunlu suyla sil'), (10, 'sabunlu suyla sil')],
    ),
  ];

  /// En olasıdan başlayarak eşleşen nedenler. [droughtLover]: az su isteyen bitki.
  static List<Cause> diagnose(Set<Symptom> s, {bool droughtLover = false}) {
    final scored = <(Cause, int)>[];
    for (var i = 0; i < causes.length; i++) {
      final c = causes[i];
      var score = 0;
      for (final x in s) {
        score += c.weights[x] ?? 0;
      }
      if (score > 0 && droughtLover && i == 0) score += 2;
      if (score > 0) scored.add((c, score));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.map((e) => e.$1).toList();
  }
}
