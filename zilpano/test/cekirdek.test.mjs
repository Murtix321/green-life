import test from 'node:test'; import assert from 'node:assert/strict'; import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path'; import { build } from 'esbuild'; import { spawn } from 'node:child_process';
const T = fs.mkdtempSync(path.join(os.tmpdir(), 'zp-')); await build({ entryPoints: ['src/cekirdek.js'], bundle: true, format: 'esm', outfile: T + '/c.mjs' }); const C = await import(T + '/c.mjs');
const ornek = new Uint8Array(fs.readFileSync('sablon/ornek.xlsx')), bos = new Uint8Array(fs.readFileSync('sablon/bos.xlsx')), B = '2026-12-24';
const kur = (l, b = bos) => { const u = C.uygula(b, l.map(i => C.denetle(i))); assert.deepEqual(u.reddedilen, []); return u.bytes; };
const D = (daire, x = {}) => ({ tip: 'ekle', sayfa: 'daireler', veri: { daire, aidat: 100000, ...x } });
const Br = (daire, tutar, tarih, vade, tur = 'Aidat') => ({ tip: 'ekle', sayfa: 'borclar', veri: { daire, tutar, tarih, vade, tur } });
const Od = (daire, tutar, tarih, yol = 'Banka') => ({ tip: 'ekle', sayfa: 'tahsilat', veri: { daire, tutar, tarih, yol } });

test('örnek dosya: uygulama, Excel formülleriyle aynı sonucu verir', () => {
  const v = C.coz(ornek), h = C.hesapla(v, B); assert.deepEqual(v.sorunlar, []);
  assert.equal(h.kasa.nakit, 665000); assert.equal(h.kasa.banka, 9062000); assert.equal(h.toplam.alacak, 1420000); assert.equal(h.toplam.veresiye, 375000);
  assert.deepEqual(h.aylar.map(m => m.son / 100), [29120, 35410, 35230, 44640, 54190, 63730, 72910, 82350, 90240, 95560, 98920, 97270]);
  assert.equal(h.daireler.find(d => d.daire === '7').borc, 370000); assert.equal(h.cizelge['2026-10']['7'].kalan, 70000);
  assert.deepEqual(h.sapmalar.map(s => [s.hesap, s.ay, s.fark, s.oncekiAy]), [['Nakit', '2026-08', -45000, '2026-07']]);
});
test('ödeme en eski borçtan düşer, tazminat kısmi ödemeyi hesaba katar', () => {
  const h = C.hesapla(C.coz(kur([D('1'), Br('TÜMÜ', 100000, '2026-01-01', '2026-01-10'), Br('TÜMÜ', 100000, '2026-02-01', '2026-02-10'), Od('1', 50000, '2026-02-09')])), '2026-03-12'), d = h.daireler[0];
  assert.equal(d.kalemler[0].kalan, 50000); assert.equal(d.kalemler[1].kalan, 100000);
  // 500 TL 30 gün (25) + 500 TL 61 gün (50,83) + 1000 TL 30 gün (50)
  assert.equal(d.gecikme, 2500 + 5083 + 5000); assert.equal(d.borc, 150000);
});
test('tazminata tazminat işlemez, yazılan tazminat yeniden istenmez', () => {
  const l = [D('1'), Br('1', 100000, '2026-01-01', '2026-01-10')], g = C.hesapla(C.coz(kur(l)), '2026-02-09').daireler[0].gecikme; assert.equal(g, 5000);
  const d = C.hesapla(C.coz(kur([...l, Br('1', g, '2026-02-09', '2026-02-09', C.GEC)])), '2026-03-11').daireler[0]; assert.equal(d.gecikme, 5000); assert.equal(d.borc, 105000);
});
test('fazla ödeme alacak olur; mahsup kasayı etkilemez; veresiye ödenince kasadan çıkar', () => {
  const G = (yol, odeme) => ({ tip: 'ekle', sayfa: 'giderler', veri: { tarih: '2026-01-05', kategori: 'Diğer', tutar: 7000, yol, odeme } });
  let h = C.hesapla(C.coz(kur([D('1'), Od('1', 30000, '2026-01-02'), Od('1', 20000, '2026-01-02', 'Mahsup'), G('Veresiye')])), B); assert.equal(h.daireler[0].borc, -50000); assert.equal(h.kasa.banka, 30000); assert.equal(h.toplam.veresiye, 7000);
  h = C.hesapla(C.coz(kur([D('1'), G('Nakit', '2026-02-03')])), B); assert.equal(h.kasa.nakit, -7000); assert.equal(h.aylar.find(m => m.ay === '2026-02').gider, 7000);
});
test('yazma: özel karakterler, düzenleme, silme, çakışma', () => {
  let b = kur([D('A-1', { malik: 'Çağrı <Ş> & "İ" =1+1' }), D('A-2')]); let v = C.coz(b); assert.equal(v.daireler[0].malik, 'Çağrı <Ş> & "İ" =1+1');
  const r = v.daireler[1], o = C.satirOzeti('daireler', r); b = kur([{ tip: 'duzenle', sayfa: 'daireler', satir: r.satir, ozet: o, veri: { daire: 'A-2', aidat: 5 } }], b); assert.equal(C.coz(b).daireler[1].aidat, 5);
  assert.equal(C.uygula(b, [{ tip: 'sil', sayfa: 'daireler', satir: r.satir, ozet: o }]).reddedilen.length, 1);
  const y = C.coz(b).daireler[1]; b = kur([{ tip: 'sil', sayfa: 'daireler', satir: 99, ozet: C.satirOzeti('daireler', y) }], b); assert.equal(C.coz(b).daireler.length, 1);
});
test('biçimlendirilmiş alanın ötesine de yazar', () => { const b = kur(Array.from({ length: 700 }, (_, i) => Br('TÜMÜ', 100 + i, '2026-01-01'))); assert.equal(C.coz(b).borclar.length, 700); });
test('hatalı satırlar hesaba katılmaz, bildirilir', () => { const v = C.coz(C.uygula(bos, [D('1'), Od('99', 100, '2026-01-01'), Od('1', 100, '2026-01-01', 'Çek')]).bytes); assert.equal(v.tahsilat.length, 0); assert.equal(v.sorunlar.length, 2); });
test('para ve tarih okuma', () => { for (const [a, b] of [['1.250,50', 125050], ['1.250', 125000], ['1250.5', 125050], ['₺ 1.250.000', 125000000], ['12,5', 1250], ['abc', null], ['', null]]) assert.equal(C.paraOku(a), b, a); assert.equal(C.tarihOku('1.12.2026'), '2026-12-01'); assert.equal(C.tarihOku('31.02.2026'), null); assert.equal(C.seriTarih(C.tarihSeri(B)), B); });
test('paylaştırma kuruş kaybetmez', () => { const p = C.paylastir(100000, [90, 100, 110]); assert.equal(p.reduce((a, b) => a + b), 100000); assert.throws(() => C.paylastir(5, [0, 0])); });
test('sakin başkasının verisini görmez', () => { const h = C.hesapla(C.coz(ornek), B), s = JSON.stringify(C.sakinGorunumu(h, '7')); for (const ad of ['Kadir', 'Bulut', 'Nermin', '0500 000 00 04', 'kod"', 'sayim', 'sorunlar']) assert.ok(!s.includes(ad), ad); h.ayar.sakinCizelge = 'Maskeli'; assert.ok(!JSON.stringify(C.sakinGorunumu(h, '7')).includes('Kadir')); });

test('sunucu: kurulum, yetki, iki yönlü eşitleme, Excel açıkken kuyruk', async t => {
  const X = path.join(T, 'Deneme.xlsx'); fs.copyFileSync('sablon/ornek.xlsx', X); const p = spawn('node', ['sunucu.js', X, '--tarayici-yok'], { env: { ...process.env, PORT: 4999 } }); t.after(() => p.kill());
  await new Promise((ok, no) => { p.stdout.once('data', ok); p.stderr.on('data', d => no(new Error(String(d)))); });
  const api = async (y, g, a, ek = {}) => { const r = await fetch('http://localhost:4999/api/' + y, { method: g ? 'POST' : 'GET', headers: { ...(a ? { authorization: 'Bearer ' + a } : {}), ...ek }, body: g ? JSON.stringify(g) : undefined }); return [r.status, await r.json()]; };
  const bekle = async f => { for (let i = 0; i < 40; i++) { const r = await f(); if (r) return r; await new Promise(o => setTimeout(o, 100)); } throw new Error('zaman aşımı'); };
  assert.equal((await api('durum'))[0], 401); assert.equal((await api('kur', { sifre: '123' }))[0], 400);
  const Y = (await api('kur', { sifre: 'gizli-123' }))[1].anahtar; assert.ok(Y); assert.equal((await api('kur', { sifre: 'baska-123' }))[0], 409); assert.equal((await api('giris', { rol: 'yonetici', sifre: 'yanlis' }))[0], 401);
  let [, d] = await api('durum', null, Y); const kod = d.daireler.find(x => x.daire === '7').kod, S = (await api('giris', { rol: 'sakin', daire: '7', kod }))[1].anahtar;
  const oku = () => C.coz(new Uint8Array(fs.readFileSync(X)));
  // uygulama -> Excel
  await api('islem', { islemler: [Od('4', 100000, B, 'Nakit')] }, Y); assert.equal(oku().tahsilat.at(-1).daire, '4');
  // Excel -> uygulama
  fs.writeFileSync(X, C.uygula(new Uint8Array(fs.readFileSync(X)), [Od('4', 200000, B)]).bytes);
  await bekle(async () => (await api('durum', null, Y))[1].daireler.find(x => x.daire === '4').borc === 300000);
  assert.deepEqual((await api('durum', null, Y))[1].esitleme.sonDegisim.liste, [{ sayfa: 'Tahsilat', degisen: 0, yeni: 1, silinen: 0 }]);
  // sakin yetkisi
  assert.equal((await api('islem', { islemler: [Od('7', 999, B)] }, S))[0], 403); assert.equal((await api('excel', null, S))[0], 403); [, d] = await api('durum', null, S); assert.equal(d.rol, 'sakin'); assert.equal(d.daireler, undefined);
  assert.equal((await api('talep', { konu: 'Zil bozuk', daire: '1' }, S))[0], 200); assert.equal(oku().talepler.at(-1).daire, '7');
  assert.equal((await api('islem', { islemler: [Od('4', 1, B)] }, Y, { origin: 'http://kotu.example' }))[0], 403);
  // Excel açık
  fs.writeFileSync(path.join(T, '~$Deneme.xlsx'), ''); const once = fs.statSync(X).mtimeMs; [, d] = await api('islem', { islemler: [Od('4', 50000, B)] }, Y); assert.equal(d.esitleme.bekleyen, 1); assert.equal(d.daireler.find(x => x.daire === '4').borc, 250000); assert.equal(fs.statSync(X).mtimeMs, once);
  fs.writeFileSync(X, C.uygula(new Uint8Array(fs.readFileSync(X)), [Od('10', 150000, B)]).bytes); fs.unlinkSync(path.join(T, '~$Deneme.xlsx'));
  await bekle(async () => { const v = oku(); return v.tahsilat.at(-1).tutar === 50000 && v.tahsilat.at(-2).daire === '10'; });
  // bozuk dosya: son sağlam hal kalır, dosyaya dokunulmaz
  const iyi = fs.readFileSync(X); fs.writeFileSync(X, 'bozuk'); await bekle(async () => (await api('durum', null, Y))[1].esitleme.hata); await api('islem', { islemler: [Od('2', 1000, B)] }, Y); assert.equal(fs.readFileSync(X, 'utf8'), 'bozuk'); fs.writeFileSync(X, iyi); await bekle(async () => oku().tahsilat.at(-1).tutar === 1000);
  // kod değişince sakin oturumu kapanır
  const v = oku(), r7 = v.daireler.find(x => x.daire === '7'); await api('islem', { islemler: [{ tip: 'duzenle', sayfa: 'daireler', satir: r7.satir, ozet: C.satirOzeti('daireler', r7), veri: { ...r7, kod: '111111' } }] }, Y); assert.equal((await api('durum', null, S))[0], 401);
  assert.equal((await fetch('http://localhost:4999/..%2f..%2fpackage.json')).status, 404); assert.ok(fs.readdirSync(path.join(T, 'zilpano-veri', 'Deneme', 'yedekler')).length > 0);
});
