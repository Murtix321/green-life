// Zilpano bulut sunucusu (Cloudflare Workers + Durable Object). Apartman başına tek "Defter" nesnesi, kalıcı SQLite.
import { DurableObject } from 'cloudflare:workers'; import crypto from 'node:crypto'; import { Buffer } from 'node:buffer';
import { coz, uygula, hesapla, denetle, sakinGorunumu, fark, farkIslem, sayfaAdlari, buyuk } from './cekirdek.js';

const hata = (kod, m) => Object.assign(new Error(m), { kod });
const sha = s => crypto.createHash('sha256').update(s).digest('hex');
const esit = (a, b) => crypto.timingSafeEqual(crypto.createHash('sha256').update(String(a)).digest(), crypto.createHash('sha256').update(String(b)).digest());
const ozet = (s, tuz = crypto.randomBytes(16).toString('hex')) => tuz + ':' + crypto.scryptSync(s, tuz, 32).toString('hex');
const bugun = () => new Date().toLocaleDateString('sv-SE', { timeZone: 'Europe/Istanbul' });
const ver = (d, k = 200) => new Response(JSON.stringify(d), { status: k, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', 'x-content-type-options': 'nosniff' } });
const TUR = { jpg: 'image/jpeg', png: 'image/png', webp: 'image/webp', pdf: 'application/pdf' }, AD = /^[\w-]{1,80}\.(jpg|png|webp|pdf)$/;
const dosyaTuru = b => b[0] === 255 && b[1] === 216 ? 'jpg' : b[0] === 137 && b[1] === 80 ? 'png' : String.fromCharCode(...b.subarray(0, 5)) === '%PDF-' ? 'pdf' : String.fromCharCode(...b.subarray(8, 12)) === 'WEBP' ? 'webp' : null;
const PARCA = 1e6;

export class Defter extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env); const q = this.q = (s, ...p) => ctx.storage.sql.exec(s, ...p).toArray();
    q('CREATE TABLE IF NOT EXISTS ayar(k TEXT PRIMARY KEY, d TEXT)'); q('CREATE TABLE IF NOT EXISTS dosya(ad TEXT, sira INTEGER, veri BLOB, PRIMARY KEY(ad,sira))');
    q('CREATE TABLE IF NOT EXISTS oturum(k TEXT PRIMARY KEY, rol TEXT, daire TEXT, kod TEXT, son INTEGER)'); q('CREATE TABLE IF NOT EXISTS deneme(k TEXT, t INTEGER)'); q('CREATE TABLE IF NOT EXISTS gunluk(t INTEGER, kim TEXT, ne TEXT)');
    this.bytes = this.dosyaOku('excel'); this.veri = this.bytes && coz(this.bytes);
  }
  al(k, v = null) { const r = this.q('SELECT d FROM ayar WHERE k=?', k)[0]; return r ? JSON.parse(r.d) : v; }
  koy(k, d) { this.q('INSERT INTO ayar VALUES(?,?) ON CONFLICT(k) DO UPDATE SET d=excluded.d', k, JSON.stringify(d)); }
  dosyaOku(ad) { const r = this.q('SELECT veri FROM dosya WHERE ad=? ORDER BY sira', ad); if (!r.length) return null; const p = r.map(x => new Uint8Array(x.veri)), b = new Uint8Array(p.reduce((s, x) => s + x.length, 0)); let i = 0; for (const x of p) { b.set(x, i); i += x.length; } return b; }
  dosyaYaz(ad, b) { this.q('DELETE FROM dosya WHERE ad=?', ad); for (let i = 0, n = 0; i < b.length; i += PARCA, n++) this.q('INSERT INTO dosya VALUES(?,?,?)', ad, n, b.slice(i, i + PARCA).buffer); }
  rev() { return this.al('rev', 0); }
  kaydet(b, kim, ne) {   // tek işlemde: önceki günün yedeği + yeni dosya + sürüm
    const y = coz(b), f = fark(this.veri, y);
    this.ctx.storage.transactionSync(() => {
      const yd = 'yedek-' + bugun(); if (this.bytes && !this.q('SELECT 1 FROM dosya WHERE ad=? LIMIT 1', yd).length) { this.dosyaYaz(yd, this.bytes); for (const r of this.q("SELECT DISTINCT ad FROM dosya WHERE ad LIKE 'yedek-%' ORDER BY ad DESC").slice(30)) this.q('DELETE FROM dosya WHERE ad=?', r.ad); }
      this.dosyaYaz('excel', b); this.koy('rev', this.rev() + 1); if (kim === 'excel' && f.length) this.koy('sonDegisim', { rev: this.rev(), zaman: Date.now(), liste: f });
      this.q('INSERT INTO gunluk VALUES(?,?,?)', Date.now(), kim, JSON.stringify(ne).slice(0, 2e4)); this.q('DELETE FROM gunluk WHERE t<?', Date.now() - 400 * 864e5);
    });
    this.bytes = b; this.veri = y;
  }
  sinir(l) { const n = Date.now(); this.q('DELETE FROM deneme WHERE t<?', n - 864e5); for (const [k, adet, ms] of l) if (this.q('SELECT COUNT(*) c FROM deneme WHERE k=? AND t>?', k, n - ms)[0].c >= adet) throw hata(429, 'Çok fazla deneme yapıldı. Bir süre sonra yeniden deneyin.'); for (const k of new Set(l.map(x => x[0]))) this.q('INSERT INTO deneme VALUES(?,?)', k, n); }
  affet(k) { this.q('DELETE FROM deneme WHERE k=?', k); }
  oturumAc(rol, daire = '', kod = '') { const t = crypto.randomBytes(32).toString('base64url'), n = Date.now(); this.q('DELETE FROM oturum WHERE son<?', n); this.q('INSERT INTO oturum VALUES(?,?,?,?,?)', sha(t), rol, daire, kod, n + 90 * 864e5); return t; }
  kim(req) { const t = (req.headers.get('authorization') || '').replace(/^Bearer /, ''); if (!t) return null; const o = this.q('SELECT * FROM oturum WHERE k=? AND son>?', sha(t), Date.now())[0]; if (!o) return null; if (o.rol === 'sakin') { const d = this.veri.daireler.find(x => x.daire === o.daire); if (!d?.kod || sha(buyuk(d.kod)) !== o.kod) return null; } return o; }
  sifreDogru(s) { const k = this.al('sifre'); return !!k && esit(ozet(String(s || '').slice(0, 200), k.split(':')[0]), k); }
  durum(o, adres) {
    const h = hesapla(this.veri, bugun()), rev = this.rev(); if (o.rol === 'sakin') return { rol: 'sakin', rev, ...sakinGorunumu(h, o.daire) };
    return { rol: 'yonetici', rev, ...h, sorunlar: [...h.sorunlar, ...(this.al('pcSorun') || [])], esitleme: { bulut: true, dosya: 'Apartman.xlsx', bekleyen: 0, pcSon: this.al('pcSon'), sonDegisim: this.al('sonDegisim'), uyarilar: [], adresler: [adres] } };
  }
  belgeListe() { return this.q("SELECT DISTINCT ad FROM dosya WHERE ad LIKE 'b/%'").map(r => r.ad.slice(2)); }
  belgeYaz(ad, b) { if (b.length > 5e6) throw hata(413, 'Belge en fazla 5 MB olabilir.'); if (!AD.test(ad) || dosyaTuru(b) !== ad.split('.').pop()) throw hata(415, 'Yalnız JPG, PNG, WEBP veya PDF yükleyebilirsiniz.'); this.dosyaYaz('b/' + ad, b); }
  belgeVer(ad) { const b = AD.test(ad) && this.dosyaOku('b/' + ad); if (!b) throw hata(404, 'Belge bulunamadı.'); return new Response(b, { headers: { 'content-type': TUR[ad.split('.').pop()], 'cache-control': 'private, no-store', 'x-content-type-options': 'nosniff' } }); }

  async fetch(req) { try { return await this.api(req, new URL(req.url)); } catch (e) { if (!e.kod) console.error(e.stack); return ver({ hata: e.kod ? e.message : 'Beklenmeyen bir hata oldu.' }, e.kod || 500); } }
  async api(req, url) {
    const p = url.pathname, post = req.method === 'POST', ip = req.headers.get('cf-connecting-ip') || 'yerel';
    if (+req.headers.get('content-length') > 12e6) throw hata(413, 'Dosya çok büyük.');
    const json = async () => { try { return JSON.parse(await req.text()) || {}; } catch { throw hata(400, 'İstek okunamadı.'); } };
    if (post && req.headers.get('origin') && req.headers.get('origin') !== url.origin) throw hata(403, 'İzin yok.');
    if (p === '/api/esitle' || p.startsWith('/api/esitle/')) return this.esitle(req, p, post, json);
    if (p === '/api/bilgi') return ver({ kurulu: !!this.al('sifre') && !!this.veri, yerel: false, ad: this.veri?.ayar.ad || '' });
    if (!this.veri) throw hata(503, 'Kurulum tamamlanmadı. Bilgisayarda Zilpano’yu açın.');
    if (p === '/api/giris' && post) {
      const g = await json();
      if (g.rol === 'yonetici') { this.sinir([['y' + ip, 8, 3e5], ['y', 60, 36e5]]); if (!this.sifreDogru(g.sifre)) throw hata(401, 'Şifre yanlış.'); this.affet('y' + ip); return ver({ anahtar: this.oturumAc('yonetici') }); }
      const no = buyuk(g.daire).slice(0, 40), kod = buyuk(g.kod); this.sinir([['s' + ip, 8, 3e5], ['d' + no, 8, 3e5], ['d' + no, 40, 864e5]]);
      const d = this.veri.daireler.find(x => x.daire === no); if (!d || !d.kod || !kod || !esit(buyuk(d.kod), kod)) throw hata(401, 'Daire veya giriş kodu yanlış.');
      if (kod.length < 6) throw hata(403, 'Bu giriş kodu internet için çok kısa. Yöneticinizden en az 6 haneli yeni kod isteyin.');
      this.affet('s' + ip); this.affet('d' + no); return ver({ anahtar: this.oturumAc('sakin', no, sha(kod)) });
    }
    const o = this.kim(req); if (!o) throw hata(401, 'Oturum açın.');
    const yon = () => { if (o.rol !== 'yonetici') throw hata(403, 'Bu işlem yöneticiye ait.'); };
    const kabul = (l, k) => { const u = uygula(this.bytes, l); if (u.reddedilen.length) throw hata(409, u.reddedilen[0].neden); this.kaydet(u.bytes, k, l); };
    const pcAcik = Date.now() - (this.al('pcSon') || 0) < 9e4, imza = () => this.rev() + bugun() + pcAcik + JSON.stringify(this.al('pcSorun') || []).length;
    if (p === '/api/durum') return ver(url.searchParams.get('rev') === imza() ? { ayni: true } : { ...this.durum(o, url.origin), imza: imza() });
    if (p === '/api/cikis' && post) { this.q('DELETE FROM oturum WHERE k=?', o.k); return ver({}); }
    if (p === '/api/sifre' && post) { yon(); const g = await json(); this.sinir([['p', 8, 3e5]]); if (!this.sifreDogru(g.eski)) throw hata(400, 'Eski şifre yanlış.'); if (String(g.yeni || '').length < 6) throw hata(400, 'Yeni şifre en az 6 karakter olmalı.'); this.koy('sifre', ozet(String(g.yeni).slice(0, 200))); this.q("DELETE FROM oturum WHERE rol='yonetici' AND k<>?", o.k); return ver({}); }
    if (p === '/api/islem' && post) { yon(); const { islemler } = await json(); if (!Array.isArray(islemler) || !islemler.length || islemler.length > 2000) throw hata(400, 'Geçersiz işlem.'); let l; try { l = islemler.map(i => denetle(i, this.veri)); } catch (e) { throw hata(400, e.message); } kabul(l, 'yönetici'); return ver({ ...this.durum(o, url.origin), imza: '' }); }
    if (p === '/api/talep' && post) { if (o.rol !== 'sakin') throw hata(403, 'Bu form sakinler içindir.'); const g = await json(); if (this.veri.talepler.filter(t => buyuk(t.daire) === o.daire && t.tarih === bugun()).length >= 10) throw hata(429, 'Bugün için talep sınırına ulaştınız.'); let i; try { i = denetle({ tip: 'ekle', sayfa: 'talepler', veri: { tarih: bugun(), daire: o.daire, konu: String(g.konu || '').slice(0, 120), aciklama: String(g.aciklama || '').slice(0, 1000), durum: 'Yeni' } }); } catch (e) { throw hata(400, e.message); } kabul([i], 'daire ' + o.daire); return ver({ ...this.durum(o, url.origin), imza: '' }); }
    if (p === '/api/belge' && post) { yon(); const b = new Uint8Array(await req.arrayBuffer()), t = dosyaTuru(b); if (!t) throw hata(415, 'Yalnız JPG, PNG, WEBP veya PDF yükleyebilirsiniz.'); const ad = `${bugun()}-${crypto.randomBytes(5).toString('hex')}.${t}`; this.belgeYaz(ad, b); return ver({ ad }); }
    if (p.startsWith('/api/belge/')) { const ad = decodeURIComponent(p.slice(11)); if (o.rol === 'sakin' && !(this.veri.ayar.sakinGider === 'Evet' && this.veri.giderler.some(g => g.belge === ad))) throw hata(403, 'İzin yok.'); return this.belgeVer(ad); }
    if (p === '/api/excel') { yon(); return new Response(this.bytes, { headers: { 'content-type': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'cache-control': 'no-store' } }); }
    throw hata(404, 'Bulunamadı.');
  }
  /** Yalnız sahibinin bilgisayarı: gizli anahtarla. */
  async esitle(req, p, post, json) {
    const a = this.env.ZILPANO_ANAHTAR; if (!a || a.length < 32 || !esit(req.headers.get('x-zilpano') || '', a)) throw hata(401, 'Eşitleme anahtarı geçersiz.');
    if (p.startsWith('/api/esitle/belge/')) { const ad = decodeURIComponent(p.slice(18)); if (!post) return this.belgeVer(ad); this.belgeYaz(ad, new Uint8Array(await req.arrayBuffer())); return ver({}); }
    if (!post) throw hata(405, 'Desteklenmiyor.');
    const g = await json(); if (g.sifre && !this.al('sifre')) this.koy('sifre', String(g.sifre));
    if (g.ilk && !this.bytes) { const b = new Uint8Array(Buffer.from(g.ilk, 'base64')); this.kaydet(b, 'kurulum', 'ilk yükleme'); }
    if (!this.bytes) throw hata(409, 'Bulutta dosya yok.');
    const kapat = r => { this.koy('pcSon', Date.now()); this.koy('pcSorun', (g.sorunlar || []).slice(0, 50)); return ver({ ...r, rev: this.rev(), duzen: sayfaAdlari(this.bytes), belgeler: this.belgeListe(), ...(g.ilk || (!g.dosya && g.rev !== this.rev()) ? { bytes: Buffer.from(this.bytes).toString('base64') } : {}) }); };
    if (g.dosya && g.rev === this.rev()) { const b = new Uint8Array(Buffer.from(g.dosya, 'base64')); if (b.length < 8e6 && !farkIslem(this.veri, coz(b)).islemler.length) this.kaydet(b, 'duzen', 'Excel düzeni güncellendi'); }
    if (!g.kimlik) return kapat({});
    const son = this.al('sonGelen'); if (son?.kimlik === g.kimlik) return kapat({ reddedilen: son.reddedilen });
    const l = [], red = []; for (const i of (g.islemler || []).slice(0, 20000)) { try { l.push(denetle(i)); } catch (e) { red.push(e.message); } }
    const u = uygula(this.bytes, l); for (const r of u.reddedilen) red.push(r.neden);
    const sonuc = { kimlik: g.kimlik, reddedilen: red.slice(0, 20) };
    this.ctx.storage.transactionSync(() => { this.kaydet(u.bytes, 'excel', l); this.koy('sonGelen', sonuc); });
    return kapat({ reddedilen: sonuc.reddedilen });
  }
}
export default { fetch(req, env) { const u = new URL(req.url); return u.pathname.startsWith('/api/') ? env.DEFTER.get(env.DEFTER.idFromName('apartman')).fetch(req) : env.ASSETS.fetch(req); } };
