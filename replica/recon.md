# Keşif haritası: Pl@ntNet (Android, org.plantnet)

Kapsam: Green Life bakım uygulaması olarak kalır. Pl@ntNet'in **tanıma akışı** ve
**gözlem kaydı** Green Life'a eklenir. Pl@ntNet'in kodu, logosu, metinleri ve
görselleri kullanılmaz; yalnızca herkese açık Pl@ntNet API'si, Green Life'ın
kendi anahtarıyla çağrılır.

## Kaynaklar (3 Aralık 2026'da okundu)

| kaynak | adres | ne verdi |
| --- | --- | --- |
| Google Play sayfası | https://play.google.com/store/apps/details?id=org.plantnet | 4,6 yıldız, ~260 bin yorum, 10 Mn+ indirme; özellik listesi, yenilikler |
| Sürüm notları | https://identify.plantnet.org/release_notes | gözlemler, harita, gruplar, galeriler, oylama, organ türleri, çoklu görsel |
| API: tek tür tanıma | https://my.plantnet.org/doc/api/identify | 5 görsele kadar, organ başına etiket, skorlu sonuçlar, gbif/powo kimlikleri, kalan kota |
| API SSS | https://my.plantnet.org/doc/getting-started/faq | görsel boyutu (≥800px önerilir, toplam 50 MB), JPG/PNG |

## Ekranlar (Pl@ntNet'te gözlenen yapı)

| ID | ekran | nasıl gelinir | amaç | bileşenler | durumlar |
| --- | --- | --- | --- | --- | --- |
| S01 | Tanıma (kamera) | ana buton | fotoğraf çek / galeriden seç | kamera önizleme, galeri butonu, flora seçici | izin yok, kamera yok |
| S02 | Organ etiketleme | foto sonrası | her fotoğrafa organ (yaprak, çiçek, meyve, kabuk, otomatik) | küçük resim şeridi, organ çipleri, "+ foto" | 1–5 foto |
| S03 | Sonuç listesi | tanı | olası türler, yüzde skor | aday kartı (skor çubuğu, bilimsel/yaygın ad, aile, benzer görseller) | yükleniyor, bitki değil (404), kota doldu, çevrimdışı, düşük güven |
| S04 | Tür sayfası | aday seç | galeri, isimler, aile/cins, dış bağlantılar | görsel galerisi, organ filtresi, GBIF/POWO linkleri | görsel yok |
| S05 | Gözlemlerim | menü | geçmiş tanımalar | liste/ızgara, tarih, konum, seçilen tür, skor | boş |
| S06 | Gözlem detayı | S05 | fotoğraflar, tarih, konum, yeniden tanı | foto, mini harita, "yeniden tanı" | konumsuz |
| S07 | Harita | S05 | gözlemleri haritada gör | işaretçiler, yakınlaştırma | konum izni yok, boş |
| S08 | Flora / projeler | ayarlar | bölgesel flora seçimi | liste, favoriler | — |
| S09 | Topluluk / gruplar | hesap | paylaşım, oylama, yorum | — | (kapsam dışı) |

## Akışlar

```
F01 Bitkiyi tanı (çekirdek döngü)
    S01 foto çek -> S02 organ seç (+ en fazla 4 foto daha) -> S03 sonuçlar -> S04 tür -> kaydet
    Pl@ntNet'te mutlu yol: 4 dokunuş (çek, organ, tanı, aday)
    kenar: bitki olmayan foto, düşük skor (<%20), kota bitti, internet yok, konum izni reddi

F02 Gözlemi kaydet ve sonra bul
    S03 aday seç -> gözlem kaydı (foto, tarih, konum, tür, skor) -> S05 listede -> S07 haritada

F03 Yeniden tanı
    S06 gözlem -> "yeniden tanı" -> S03 (aynı fotolar)

F04 Türü bitkilerime ekle (Green Life'a özgü, Pl@ntNet'te yok)
    S03/S04 aday -> bakım bilgisi bulunur -> Bitkilerim + sulama alarmı
```

## Bileşenler

- Organ çipi: yaprak, çiçek, meyve, kabuk, otomatik; seçili / seçilmemiş
- Foto şeridi: küçük resim + sil, "+" ekle (en fazla 5)
- Aday kartı: skor çubuğu + yüzde, yaygın ad, bilimsel ad (italik), aile, 3 benzer görsel
- Güven rozeti: yüksek (≥%50), orta (%20–50), düşük (<%20)
- Gözlem satırı / kartı, harita işaretçisi, boş durum

## Çıkarılan veri modeli

```
Observation  id, createdAt, photos[{path, organ}], lat?, lon?,
             candidates[{scientific, common?, family, genus, score, gbifId?, images[]}],
             chosen (index), plantId? (bitkilerime eklendiyse)
             kanıt: API yanıtı (results[].score/species/gbif), Play sayfası "gözlemler haritada"
             güven: yüksek
Species      scientific, author, genus, family, commonNames[], gbifId, powoId
             kanıt: API dokümanı; güven: yüksek
```

## Kopyalanamayacaklar

- Pl@ntNet'in tanıma modeli ve tür veritabanı: kendi API'si üzerinden kullanılır, kopyalanmaz.
- Topluluk ağı (oylama, gruplar, yorumlar, uzman doğrulaması): onların kullanıcıları ve sunucuları.
- Çevrimdışı tanıma: cihazda çalışan model ve indirilebilir floralar onlara ait.
- Kullanıcı gözlem galerileri: o fotoğraflar katkıda bulunanlara ait.

## Boyut

Eklenecek: 4 ekran (S02, S03, S05/S07, S06), 3 akış, 1 varlık. Zor kısımlar:
çoklu foto yükleme, konum izni, harita (OpenStreetMap karoları). Boyut: **S–M**.
