// Gerçek Workers çalışma ortamında (wrangler dev) köprü testi. Çalıştırma: WRANGLER=/yol/wrangler node --test test/bulut.test.mjs
import test from 'node:test'; import assert from 'node:assert/strict'; import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path'; import { build } from 'esbuild'; import { spawn } from 'node:child_process';
const T = fs.mkdtempSync(path.join(os.tmpdir(), 'zb-')); await build({ entryPoints: ['src/cekirdek.js'], bundle: true, format: 'esm', outfile: T + '/c.mjs' }); const C = await import(T + '/c.mjs');
const B = 'http://127.0.0.1:8799', A = 'test-anahtari-0123456789-0123456789-abcdef', X = path.join(T, 'Apartman.xlsx'), bugun = new Date().toLocaleDateString('sv-SE'), uyu = ms => new Promise(o => setTimeout(o, ms));
const bekle = async (f, m) => { for (let i = 0; i < 160; i++) { try { const r = await f(); if (r) return r; } catch { } await uyu(250); } throw new Error('zaman aşımı: ' + m); };
const Od = (daire, tutar, ek = {}) => ({ tip: 'ekle', sayfa: 'tahsilat', veri: { daire, tutar, tarih: bugun, yol: 'Banka', ...ek } });
const istek = k => async (y, g, a, h = {}) => { const r = await fetch(k + '/api/' + y, { method: g !== undefined && g !== null ? 'POST' : 'GET', headers: { ...(a ? { authorization: 'Bearer ' + a } : {}), ...h }, body: g ? (g instanceof Uint8Array ? g : JSON.stringify(g)) : undefined }); return [r.status, r.headers.get('content-type')?.includes('json') ? await r.json() : new Uint8Array(await r.arrayBuffer())]; };
const bulut = istek(B), pc = istek('http://localhost:4998');
test('bulut ve Excel köprüsü', { timeout: 240000 }, async t => {
  const proc = []; t.after(() => proc.forEach(p => { try { process.kill(-p.pid); } catch { } }));
  const wr = () => { const p = spawn(process.env.WRANGLER || 'npx', [...(process.env.WRANGLER ? [] : ['wrangler@4']), 'dev', '--port', '8799', '--ip', '127.0.0.1', '--persist-to', T + '/d', '--var', 'ZILPANO_ANAHTAR:' + A], { cwd: 'bulut', detached: true, stdio: 'ignore' }); proc.push(p); return p; };
  const yerel = () => { const p = spawn('node', ['sunucu.js', X, '--tarayici-yok'], { env: { ...process.env, PORT: 4998 }, detached: true, stdio: 'ignore' }); proc.push(p); return p; }, dur = async p => { process.kill(-p.pid); await uyu(700); };
  let w = wr(); fs.copyFileSync('sablon/ornek.xlsx', X); let y = yerel(); const oku = () => C.coz(new Uint8Array(fs.readFileSync(X)));
  await bekle(async () => (await bulut('bilgi'))[0] === 200, 'bulut'); assert.equal((await bulut('bilgi'))[1].kurulu, false); assert.equal((await bulut('esitle', { ilk: 'x' }))[0], 401); assert.equal((await bulut('kur', { sifre: 'ele-gecir' }))[0], 503);
  const YP = (await bekle(async () => { const r = await pc('kur', { sifre: 'gizli-123' }); return r[0] === 200 && r; }, 'pc'))[1].anahtar;
  // BULUTA-KUR'un bıraktığı dosya
  fs.writeFileSync(path.join(T, 'zilpano-veri/Apartman/bulut-kurulum.json'), JSON.stringify({ adres: B, anahtar: A }));
  await bekle(async () => (await bulut('bilgi'))[1].kurulu, 'ilk yükleme');
  const Y = (await bulut('giris', { rol: 'yonetici', sifre: 'gizli-123' }))[1].anahtar; assert.ok(Y, 'aynı şifre bulutta geçerli'); assert.equal((await bulut('giris', { rol: 'yonetici', sifre: 'yok' }))[0], 401);
  const d4 = async () => (await bulut('durum', null, Y))[1].daireler.find(x => x.daire === '4').borc; assert.equal(await d4(), 600000);
  await t.test('Excel → bulut', async () => { const z = Date.now(); fs.writeFileSync(X, C.uygula(new Uint8Array(fs.readFileSync(X)), [Od('4', 100000)]).bytes); await bekle(async () => await d4() === 500000, 'excel'); console.log('# Excel → bulut sn', (Date.now() - z) / 1000); });
  await t.test('bulut → Excel', async () => { assert.equal((await bulut('islem', { islemler: [Od('4', 50000)] }, Y))[0], 200); await bekle(() => oku().tahsilat.at(-1).tutar === 50000, 'bulut'); assert.equal(oku().tahsilat.filter(x => x.daire === '4' && x.tutar === 50000).length, 1); });
  await t.test('bilgisayar kapalıyken iki taraf da değişir', async () => {
    await dur(y); await bulut('islem', { islemler: [Od('2', 11100)] }, Y);
    const v = oku(), e = v.giderler[0]; fs.writeFileSync(X, C.uygula(new Uint8Array(fs.readFileSync(X)), [Od('5', 22200), { tip: 'duzenle', sayfa: 'giderler', satir: e.satir, ozet: C.satirOzeti('giderler', e), veri: { ...e, tutar: 432100 } }]).bytes);
    y = yerel(); await bekle(async () => oku().tahsilat.some(x => x.tutar === 11100) && (await bulut('durum', null, Y))[1].tahsilat.some(x => x.tutar === 22200), 'birleşme');
    const b = C.coz((await bulut('excel', null, Y))[1]); for (const v of [oku(), b]) { assert.equal(v.tahsilat.filter(x => x.tutar === 11100).length, 1); assert.equal(v.tahsilat.filter(x => x.tutar === 22200).length, 1); assert.ok(v.giderler.some(x => x.tutar === 432100)); } assert.deepEqual(C.farkIslem(oku(), b).islemler, []);
  });
  await t.test('aynı satır iki yerde değişirse bulut kalır, kopya oluşmaz', async () => {
    await dur(y); const r = oku().tahsilat.find(x => x.tutar === 11100), oz = C.satirOzeti('tahsilat', r), yap = tutar => ({ tip: 'duzenle', sayfa: 'tahsilat', satir: r.satir, ozet: oz, veri: { ...r, tutar } }), bs = (await bulut('durum', null, Y))[1].tahsilat.find(x => x.tutar === 11100);
    assert.equal((await bulut('islem', { islemler: [{ ...yap(33300), satir: bs.satir }] }, Y))[0], 200); fs.writeFileSync(X, C.uygula(new Uint8Array(fs.readFileSync(X)), [yap(44400)]).bytes); y = yerel();
    await bekle(() => oku().tahsilat.some(x => x.tutar === 33300), 'çakışma'); assert.ok(!oku().tahsilat.some(x => x.tutar === 44400 || x.tutar === 11100));
  });
  await t.test('internet kesilince birikir, gelince bir kez gider', async () => { await dur(w); fs.writeFileSync(X, C.uygula(new Uint8Array(fs.readFileSync(X)), [Od('10', 55500)]).bytes); await uyu(4000); fs.writeFileSync(X, C.uygula(new Uint8Array(fs.readFileSync(X)), [Od('10', 66600)]).bytes); w = wr(); await bekle(async () => { const l = (await bulut('durum', null, Y))[1].tahsilat; return l.some(x => x.tutar === 55500) && l.some(x => x.tutar === 66600); }, 'yeniden bağlanma'); const l = (await bulut('durum', null, Y))[1].tahsilat; for (const n of [55500, 66600]) { assert.equal(l.filter(x => x.tutar === n).length, 1); assert.equal(oku().tahsilat.filter(x => x.tutar === n).length, 1); } });
  await t.test('aynı kimlik ikinci kez uygulanmaz', async () => { const g = { kimlik: 'tekrar', islemler: [Od('8', 777)], rev: 0 }, h = { 'x-zilpano': A }; await bulut('esitle', g, null, h); await bulut('esitle', g, null, h); assert.equal((await bulut('durum', null, Y))[1].tahsilat.filter(x => x.tutar === 777).length, 1); });
  await t.test('toplu silme onay bekler', async () => { fs.copyFileSync(X, T + '/iyi.xlsx'); fs.copyFileSync('sablon/bos.xlsx', X); const s = await bekle(async () => { const s = (await pc('durum', null, YP))[1].esitleme.kopru; return s?.supheli > 50 && s; }, 'şüpheli'); assert.ok(s); assert.ok((await bulut('durum', null, Y))[1].tahsilat.length > 100); fs.copyFileSync(T + '/iyi.xlsx', X); await bekle(async () => !(await pc('durum', null, YP))[1].esitleme.kopru.supheli, 'düzelme'); });
  await t.test('sakin: yetki, süzme, kısa kod, deneme sınırı', async () => {
    const d7 = (await bulut('durum', null, Y))[1].daireler.find(x => x.daire === '7'), S = (await bulut('giris', { rol: 'sakin', daire: '7', kod: d7.kod }))[1].anahtar; const [, s] = await bulut('durum', null, S); assert.equal(s.rol, 'sakin'); assert.ok(!JSON.stringify(s).includes('Kadir'));
    for (const y of ['islem', 'belge', 'sifre']) assert.equal((await bulut(y, { islemler: [Od('7', 1)] }, S))[0], 403, y); assert.equal((await bulut('excel', null, S))[0], 403);
    assert.equal((await bulut('talep', { konu: 'Buluttan talep' }, S))[0], 200); await bekle(() => oku().talepler.some(x => x.konu === 'Buluttan talep' && x.daire === '7'), 'talep');
    let k; for (let i = 0; i < 10; i++) k = (await bulut('giris', { rol: 'sakin', daire: '3', kod: '000000' }))[0]; assert.equal(k, 429);
  });
  await t.test('belge iki yöne gider', async () => { const png = new Uint8Array(1500000); png.set([137, 80, 78, 71]); const [k, r] = await bulut('belge', png, Y); assert.equal(k, 200); await bekle(() => fs.existsSync(path.join(T, 'zilpano-veri/Apartman/belgeler', r.ad)), 'belge'); const [, b] = await bulut('belge/' + r.ad, null, Y); assert.equal(b.length, 1500000); assert.equal((await bulut('belge', new TextEncoder().encode('<html>'), Y))[0], 415); });
  const r = await fetch(B + '/'); assert.match(await r.text(), /Zilpano/); assert.match(r.headers.get('content-security-policy') || '', /default-src/);
});
