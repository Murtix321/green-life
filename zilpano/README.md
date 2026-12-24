# Zilpano

Excel dosyasıyla aynı veriyi kullanan apartman yönetim uygulaması. Bilgisayarda çalışır, aynı Wi-Fi'deki iPhone ve Android telefonlardan tarayıcıyla açılır. Üyelik, reklam ve daire sınırı yoktur; veriler kendi bilgisayarınızda kalır.

## Başlatma (Windows)

1. [Node.js LTS](https://nodejs.org/) kurulu olsun (18 veya üstü).
2. `BASLAT.bat` dosyasına çift tıklayın. İlk açılışta `Apartman.xlsx` oluşur ve tarayıcı açılır.
3. Yönetici şifrenizi belirleyin, "Apartmanı kur" ile daireleri oluşturun.
4. Telefon için: Ayarlar > Excel ve telefonlar > QR kod. Windows güvenlik duvarı sorarsa "Özel ağlar" için izin verin.

Örnek veriyle denemek için `ORNEK-DENE.bat`. Mac/Linux: `node sunucu.js`.

## Excel nasıl eşitleniyor?

| Durum | Ne olur |
|---|---|
| Excel'e yazdınız | Dosya kaydedilince uygulama en geç birkaç saniyede güncellenir. Windows'ta program, açık dosyayı sizin yerinize kaydeder. Kapatmak için: `node sunucu.js Apartman.xlsx --otokayit-yok` ve Ctrl+S. |
| Uygulamadan girdiniz, Excel kapalı | Hemen dosyaya yazılır. |
| Uygulamadan girdiniz, Excel açık | Uygulamada hemen görünür, dosyayı kapatınca Excel'e yazılır. |
| Excel'de hatalı satır var | Hesaba katılmaz; panoda sayfa ve satır numarasıyla gösterilir. |

Sayfa ve sütun adlarını değiştirmeyin. Satırları sıralayabilir, silebilir, ekleyebilirsiniz.
Her yazmadan önce eski dosya `zilpano-veri/<dosya>/yedekler` içine kopyalanır (son 30 kopya ve son 60 günün birer kopyası). Fiş fotoğrafları `belgeler` klasöründedir. Yedek almak için Excel dosyasını ve `zilpano-veri` klasörünü kopyalayın.

## Bilinmesi gerekenler

- Bilgisayar kapalıyken veya siz evin dışındayken telefonlar bağlanamaz. Bunun için bir sunucuya kurulum gerekir.
- Ev ağında bağlantı şifresizdir (http). Portu internete açmayın.
- Gecikme tazminatı günlük basit hesapla gösterilir ve siz yazmadıkça borca eklenmez. Devreden borca tarih bilinmediği için işletilmez.
- Yasal oranlar Ayarlar'dadır. Hukuki kararlar için uzmana danışın.

## Geliştirme

`npm install`, `npm run derle`, `npm test`. Excel şablonları: `python3 arac/excel_yap.py cikti.xlsx [--ornek]` (openpyxl).
`src/cekirdek.js` bütün hesapları, `src/xlsx.js` Excel okuma ve yazmayı, `src/sunucu.js` eşitleme ve yetkileri içerir. `src/sema.json` hem Excel'in hem uygulamanın sütun tanımıdır.

Hangi özelliğin hangi kullanıcı yorumundan geldiği: [ARASTIRMA.md](ARASTIRMA.md)
