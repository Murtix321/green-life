# Zilpano

Excel dosyasıyla aynı veriyi kullanan apartman yönetim uygulaması. Bilgisayarda çalışır, aynı Wi-Fi'deki iPhone ve Android telefonlardan tarayıcıyla açılır. Üyelik, reklam ve daire sınırı yoktur; veriler kendi bilgisayarınızda kalır.

## Başlatma (Windows)

1. [Node.js LTS](https://nodejs.org/) kurulu olsun (18 veya üstü).
2. `BASLAT.bat` dosyasına çift tıklayın. İlk açılışta `Apartman.xlsx` oluşur ve tarayıcı açılır.
3. Yönetici şifrenizi belirleyin, "Apartmanı kur" ile daireleri oluşturun.
4. Telefon için: Ayarlar > Excel ve telefonlar > QR kod. Windows güvenlik duvarı sorarsa "Özel ağlar" için izin verin.

Örnek veriyle denemek için `ORNEK-DENE.bat`. Mac/Linux: `node sunucu.js`.

## İnternete kurma (ücretsiz)

`BULUTA-KUR.bat` uygulamayı **sizin** Cloudflare hesabınıza kurar. Kredi kartı gerekmez, Node.js 22 veya üstü gerekir.

1. Önce `BASLAT.bat` ile yönetici şifrenizi belirleyin.
2. `BULUTA-KUR.bat` dosyasına çift tıklayın. Tarayıcıda hesabınızı açın veya girin, "Allow" deyin.
3. "workers.dev subdomain" sorulursa kısa bir ad yazın. Sonunda `https://zilpano.<ad>.workers.dev` adresiniz yazılır.

Uygulama bilgisayar kapalıyken de çalışır. Excel dosyası, `BASLAT.bat` açıkken bulutla eşitlenir; kapalıyken yapılanlar açınca birleşir. Aynı satır iki yerde değiştiyse buluttaki kalır ve uyarı çıkar. Güncelleme için `BULUTA-KUR.bat` yeniden çalıştırılır, veriler korunur.

- Ücretsiz sınırlar (Aralık 2026): günde 100.000 istek, 5 GB kayıt. Sınır aşılırsa gece yarısına (UTC) kadar hata verir, ücret çıkmaz.
- Bazı Türk internet sağlayıcılarının `workers.dev` adreslerini engellediği bildirilmiştir. Böyle bir durumda Cloudflare panelinden kendi alan adınızı bağlayın.
- Sakinlerin adı, telefonu ve borcu Cloudflare sunucularında durur. KVKK açısından sakinleri bilgilendirin.
- `zilpano-veri` klasöründe eşitleme anahtarı vardır, kimseyle paylaşmayın.

## Excel nasıl eşitleniyor?

| Durum | Ne olur |
|---|---|
| Excel'e yazdınız | Dosya kaydedilince uygulama en geç birkaç saniyede güncellenir. Windows'ta program, açık dosyayı sizin yerinize kaydeder. Kapatmak için: `node sunucu.js Apartman.xlsx --otokayit-yok` ve Ctrl+S. |
| Uygulamadan girdiniz, Excel kapalı | Hemen dosyaya yazılır. |
| Uygulamadan girdiniz, Excel açık | Uygulamada hemen görünür, dosyayı kapatınca Excel'e yazılır. |
| Excel'de hatalı satır var | Hesaba katılmaz; panoda sayfa ve satır numarasıyla gösterilir. |

Sayfa ve sütun adlarını değiştirmeyin. Satırları sıralayabilir, silebilir, ekleyebilirsiniz.
Her yazmadan önce eski dosya `zilpano-veri/<dosya>/yedekler` içine kopyalanır (son 30 kopya ve son 60 günün birer kopyası). Fiş fotoğrafları `belgeler` klasöründedir. Yedek almak için Excel dosyasını ve `zilpano-veri` klasörünü kopyalayın.

## Aidat faturalara göre değişiyorsa

Ayarlar'da "Aidat nasıl belirleniyor" seçeneği **Faturalara göre** iken: Aidat > Fatura tablosu'nda kutuya dokunup faturayı girin (ya da Excel'de Giderler sayfasına yazın). Program toplamı dairelere böler, "Aidatı yaz" deyince borç olur. Fatura sonradan değişirse pano uyarır. Excel'deki Fatura Tablosu sayfası aynı tabloyu formülle gösterir.

## Excel'den çıktı almak

`Yıllık Çıktı` (A4 yatay) ve `Aylık Çıktı` (A4 dikey) sayfaları tek sayfaya ayarlıdır. Sarı hücreden yılı veya ayı seçip Ctrl+P yapın. Aylık çıktıda borçlar varsayılan olarak yazmaz; sarı hücreden "Evet" seçilirse isim ve borçlar eklenir.

## Bilinmesi gerekenler

- Buluta kurmadıysanız, bilgisayar kapalıyken veya evin dışındayken telefonlar bağlanamaz.
- Ev ağında bağlantı şifresizdir (http). Portu internete açmayın.
- Gecikme tazminatı günlük basit hesapla gösterilir ve siz yazmadıkça borca eklenmez. Devreden borca tarih bilinmediği için işletilmez.
- Yasal oranlar Ayarlar'dadır. Hukuki kararlar için uzmana danışın.

## Geliştirme

`npm install`, `npm run derle`, `npm test`. Excel şablonları: `python3 arac/excel_yap.py cikti.xlsx [--ornek]` (openpyxl).
`src/cekirdek.js` bütün hesapları, `src/xlsx.js` Excel okuma ve yazmayı, `src/sunucu.js` yerel sunucuyu, `src/bulut.js` Cloudflare sunucusunu, `src/kopru.js` ikisi arasındaki eşitlemeyi içerir. Bulut testi: `node --test --test-force-exit test/bulut.test.mjs`. `src/sema.json` hem Excel'in hem uygulamanın sütun tanımıdır.

Hangi özelliğin hangi kullanıcı yorumundan geldiği: [ARASTIRMA.md](ARASTIRMA.md)
