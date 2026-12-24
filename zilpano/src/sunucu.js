// Zilpano sunucusu: Excel dosyasını izler, uygulamayı ev ağına açar. Dış bağımlılığı yoktur.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import crypto from 'node:crypto';
import { spawn } from 'node:child_process';
import { kopru } from './kopru.js';
import { coz, uygula, hesapla, denetle, sakinGorunumu, fark, buyuk } from './cekirdek.js';

const KOK = process.env.ZILPANO_KOK || __dirname, arg = process.argv.slice(2);
const EXCEL = path.resolve(KOK, arg.find(a => a.endsWith('.xlsx')) || 'Apartman.xlsx');
const VERI = path.join(path.dirname(EXCEL), 'zilpano-veri', path.basename(EXCEL, '.xlsx'));
const BELGE = path.join(VERI, 'belgeler'), YEDEK = path.join(VERI, 'yedekler');
const PORT = +(process.env.PORT || 4870), WIN = process.platform === 'win32';
for (const d of [BELGE, YEDEK]) fs.mkdirSync(d, { recursive: true });
if (!fs.existsSync(EXCEL)) fs.copyFileSync(path.join(KOK, 'sablon', arg.includes('--ornek') ? 'ornek.xlsx' : 'bos.xlsx'), EXCEL);

const jsonOku = (f, v) => { try { return JSON.parse(fs.readFileSync(path.join(VERI, f), 'utf8')); } catch { return v; } };
const jsonYaz = (f, d) => { const p = path.join(VERI, f); fs.writeFileSync(p + '.tmp', JSON.stringify(d), { mode: 0o600 }); fs.renameSync(p + '.tmp', p); };
const guvenlik = jsonOku('guvenlik.json', { sifre: null, oturum: {} });
const kayit = jsonOku('kuyruk.json', null) || { bekleyen: jsonOku('bekleyen.json', []), bulut: null };
let bekleyen = kayit.bekleyen, bulut = null;
const kuyrukYaz = () => jsonYaz('kuyruk.json', { bekleyen, bulut: kayit.bulut });
let bytes = null, veri = null, rev = Date.now(), imza = '', okumaHatasi = null, sonDegisim = null, sonKayit = null;
const uyarilar = [];
const bugun = () => new Date().toLocaleDateString('sv-SE');
const gunluk = (kim, ne) => { try { fs.appendFileSync(path.join(VERI, 'gunluk.jsonl'), JSON.stringify({ t: new Date().toISOString(), kim, ne }) + '\n'); } catch { } };

// ---- Excel ile eşitleme ----
function excelAcik() {
  if (WIN) { try { fs.closeSync(fs.openSync(EXCEL, 'r+')); return false; } catch (e) { return e.code !== 'ENOENT'; } }
  const d = path.dirname(EXCEL), a = path.basename(EXCEL);
  return fs.existsSync(path.join(d, '~$' + a)) || fs.existsSync(path.join(d, `.~lock.${a}#`));
}
const imzaAl = () => { const s = fs.statSync(EXCEL); return s.mtimeMs + ':' + s.size; };
function yenile(kaynak) {
  let e = bytes, r = [];
  if (bekleyen.length) { const u = uygula(bytes, bekleyen); e = u.bytes; r = u.reddedilen; }
  const y = coz(e), f = fark(veri, y);
  if (r.length) { bekleyen = bekleyen.filter(b => !r.some(x => x.islem === b)); kuyrukYaz(); for (const x of r) uyar(`Bekleyen bir değişiklik Excel'e yazılamadı: ${x.neden}`); }
  veri = y; rev++;
  if (kaynak === 'excel' && f.length) { sonDegisim = { rev, zaman: Date.now(), liste: f }; gunluk('excel', f); }
  if (f.length) bulut?.hemen();
}
const uyar = m => { uyarilar.push({ id: ++rev, m }); if (uyarilar.length > 20) uyarilar.shift(); };
function diskOku() {
  const i = imzaAl(); if (i === imza) return;
  const b = new Uint8Array(fs.readFileSync(EXCEL)), eski = bytes; bytes = b;
  try { yenile('excel'); if (okumaHatasi) { okumaHatasi = null; rev++; } } catch (e) { bytes = eski; if (okumaHatasi !== e.message) { okumaHatasi = e.message; rev++; } if (i !== imzaAl()) return; }
  imza = i;
}
function yedekle() {
  const ad = new Date().toISOString().replace(/[:.]/g, '-') + '.xlsx'; fs.copyFileSync(EXCEL, path.join(YEDEK, ad));
  const l = fs.readdirSync(YEDEK).sort(), gunSonu = new Map(l.map(f => [f.slice(0, 10), f])), koru = new Set([...l.slice(-30), ...[...gunSonu.values()].slice(-60)]);
  for (const f of l) if (!koru.has(f)) fs.unlinkSync(path.join(YEDEK, f));
}
function diskeYaz() {
  if (!bekleyen.length || okumaHatasi || excelAcik()) return;
  diskOku(); if (!bekleyen.length || okumaHatasi) return;
  const u = uygula(bytes, bekleyen); yedekle();
  const t = path.join(path.dirname(EXCEL), `.zilpano-${process.pid}.tmp`);
  try { fs.writeFileSync(t, u.bytes); if (imzaAl() !== imza) { fs.unlinkSync(t); return; } fs.renameSync(t, EXCEL); }
  catch (e) { try { fs.unlinkSync(t); } catch { } if (!['EBUSY', 'EPERM', 'EACCES'].includes(e.code)) throw e; return; }
  bytes = u.bytes; imza = imzaAl(); bekleyen = []; kuyrukYaz(); sonKayit = Date.now(); yenile('uygulama');
}
let oncekiHata = '';
const tik = () => { try { diskOku(); diskeYaz(); oncekiHata = ''; } catch (e) { if (e.message !== oncekiHata) { console.error('Eşitleme:', e.message); oncekiHata = e.message; } } };

/** Windows: dosya Excel'de açıkken yazılanları kullanıcı adına kaydeder. Yalnız bu dosyaya dokunur. */
function otomatikKaydet() {
  if (!WIN || arg.includes('--otokayit-yok')) return;
  const betik = `$p=$env:ZILPANO_EXCEL;$ad=[IO.Path]::GetFileName($p)
while(Get-Process -Id $env:ZILPANO_PID -ErrorAction SilentlyContinue){Start-Sleep -Milliseconds 1500
try{$x=[Runtime.InteropServices.Marshal]::GetActiveObject('Excel.Application')
foreach($w in $x.Workbooks){if((($w.FullName -eq $p) -or (($w.FullName -like 'http*') -and ($w.Name -eq $ad))) -and (-not $w.Saved) -and (-not $w.ReadOnly) -and $x.Ready){$w.Save()}}
}catch{}finally{$w=$null;if($x){[void][Runtime.InteropServices.Marshal]::ReleaseComObject($x);$x=$null}}}`;
  const c = spawn('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', betik], { windowsHide: true, stdio: 'ignore', env: { ...process.env, ZILPANO_EXCEL: EXCEL, ZILPANO_PID: String(process.pid) } });
  c.on('error', () => console.log('Otomatik kaydetme başlatılamadı. Excel\'de Ctrl+S ile kaydedin.')); process.on('exit', () => c.kill());
}

// ---- Oturum ----
const ozet = (s, tuz = crypto.randomBytes(16).toString('hex')) => tuz + ':' + crypto.scryptSync(s, tuz, 32).toString('hex');
const esit = (a, b) => { const x = crypto.createHash('sha256').update(a).digest(), y = crypto.createHash('sha256').update(b).digest(); return crypto.timingSafeEqual(x, y); };
const dogru = (s, k) => !!k && esit(ozet(s, k.split(':')[0]), k);
const sha = s => crypto.createHash('sha256').update(s).digest('hex');
const deneme = new Map();
function sinir(k) { const n = Date.now(), d = (deneme.get(k) || []).filter(t => n - t < 6e4 * 5); if (d.length >= 8) throw hata(429, 'Çok fazla deneme. Beş dakika sonra yeniden deneyin.'); d.push(n); deneme.set(k, d); if (deneme.size > 5000) deneme.clear(); }
const hata = (kod, m) => Object.assign(new Error(m), { kod });
function oturumAc(o) { const t = crypto.randomBytes(32).toString('base64url'), n = Date.now(); for (const [k, x] of Object.entries(guvenlik.oturum)) if (x.son < n) delete guvenlik.oturum[k]; guvenlik.oturum[sha(t)] = { ...o, son: n + 90 * 864e5 }; jsonYaz('guvenlik.json', guvenlik); return t; }
function kim(req) {
  const t = (req.headers.authorization || '').replace(/^Bearer /, ''); if (!t) return null;
  const o = guvenlik.oturum[sha(t)]; if (!o || o.son < Date.now()) return null;
  if (o.rol === 'sakin') { const d = veri?.daireler.find(x => x.daire === o.daire); if (!d || !d.kod || sha(buyuk(d.kod)) !== o.kod) return null; }
  return { ...o, anahtar: sha(t) };
}
const yerel = req => ['127.0.0.1', '::1', '::ffff:127.0.0.1'].includes(req.socket.remoteAddress) && /^(localhost|127\.0\.0\.1)(:\d+)?$/.test(req.headers.host || '');
const govde = (req, sinir) => new Promise((ok, no) => { const p = []; let n = 0; req.on('data', c => { n += c.length; if (n > sinir) { no(hata(413, 'Dosya çok büyük.')); req.destroy(); } else p.push(c); }); req.on('end', () => ok(Buffer.concat(p))); req.on('error', no); });
const TUR = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.woff2': 'font/woff2', '.svg': 'image/svg+xml', '.png': 'image/png', '.webmanifest': 'application/manifest+json', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.pdf': 'application/pdf' };
const dosyaTuru = b => b.subarray(0, 3).equals(Buffer.from([255, 216, 255])) ? '.jpg' : b.subarray(0, 4).equals(Buffer.from([137, 80, 78, 71])) ? '.png' : b.subarray(0, 5).toString() === '%PDF-' ? '.pdf' : b.subarray(8, 12).toString() === 'WEBP' ? '.webp' : null;
const adresler = () => Object.entries(os.networkInterfaces()).flatMap(([ad, l]) => l.filter(a => a.family === 'IPv4' && !a.internal).map(a => ({ ad, ip: a.address }))).filter(a => !/vEthernet|VirtualBox|VMware|WSL|docker|Hyper-V/i.test(a.ad)).map(a => `http://${a.ip}:${PORT}`);

function durum(o) {
  const h = hesapla(veri, bugun());
  if (o.rol === 'sakin') return { rol: 'sakin', rev, ...sakinGorunumu(h, o.daire) };
  return { rol: 'yonetici', rev, ...h, esitleme: { dosya: path.basename(EXCEL), klasor: path.dirname(EXCEL), bekleyen: bekleyen.length, acik: excelAcik(), hata: okumaHatasi, sonDegisim, sonKayit, uyarilar, otomatik: WIN && !arg.includes('--otokayit-yok'), adresler: kayit.bulut ? [kayit.bulut.adres] : adresler(), kopru: kayit.bulut ? { adres: kayit.bulut.adres, ...bulut.durum } : null } };
}
async function api(req, res, url) {
  const p = url.pathname, json = async () => { try { return JSON.parse(await govde(req, 2e6)) || {}; } catch (e) { throw e.kod ? e : hata(400, 'İstek okunamadı.'); } };
  const ver = (d, k = 200) => { res.writeHead(k, { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' }); res.end(JSON.stringify(d)); };
  if (req.method === 'POST' && req.headers.origin && new URL(req.headers.origin).host !== req.headers.host) throw hata(403, 'İzin yok.');
  if (p === '/api/bilgi') return ver({ kurulu: !!guvenlik.sifre, yerel: yerel(req), ad: veri?.ayar.ad || '', hata: veri ? null : okumaHatasi });
  if (p === '/api/kur' && req.method === 'POST') {
    if (guvenlik.sifre) throw hata(409, 'Yönetici şifresi zaten belirlenmiş.'); if (!yerel(req)) throw hata(403, 'İlk kurulumu programın çalıştığı bilgisayarda yapın.');
    const { sifre } = await json(); if (typeof sifre !== 'string' || sifre.length < 6 || sifre.length > 200) throw hata(400, 'Şifre en az 6 karakter olmalı.');
    guvenlik.sifre = ozet(sifre); return ver({ anahtar: oturumAc({ rol: 'yonetici' }) });
  }
  if (!veri) throw hata(503, okumaHatasi || 'Excel dosyası okunamadı.');
  if (p === '/api/giris' && req.method === 'POST') {
    const g = await json(), ip = req.socket.remoteAddress;
    if (g.rol === 'yonetici') { sinir('y' + ip); if (!dogru(String(g.sifre || '').slice(0, 200), guvenlik.sifre)) throw hata(401, 'Şifre yanlış.'); deneme.delete('y' + ip); return ver({ anahtar: oturumAc({ rol: 'yonetici' }) }); }
    const no = buyuk(g.daire), kod = buyuk(g.kod); sinir('s' + ip); sinir('d' + no); const d = veri.daireler.find(x => x.daire === no);
    if (!d || !d.kod || !kod || !esit(buyuk(d.kod), kod)) throw hata(401, 'Daire veya giriş kodu yanlış.');
    deneme.delete('s' + ip); deneme.delete('d' + no); return ver({ anahtar: oturumAc({ rol: 'sakin', daire: no, kod: sha(kod) }) });
  }
  const o = kim(req); if (!o) throw hata(401, 'Oturum açın.');
  const yon = () => { if (o.rol !== 'yonetici') throw hata(403, 'Bu işlem yöneticiye ait.'); };
  const kabul = (l, k) => { const eski = bekleyen; bekleyen = [...bekleyen, ...l]; const u = uygula(bytes, bekleyen); if (u.reddedilen.length) { bekleyen = eski; throw hata(409, u.reddedilen[0].neden); } kuyrukYaz(); gunluk(k, l); yenile('uygulama'); tik(); };
  if (p === '/api/durum') return ver(url.searchParams.get('rev') === rev + bugun() + excelAcik() ? { ayni: true } : { ...durum(o), imza: rev + bugun() + excelAcik() });
  if (p === '/api/cikis' && req.method === 'POST') { delete guvenlik.oturum[o.anahtar]; jsonYaz('guvenlik.json', guvenlik); return ver({}); }
  if (p === '/api/sifre' && req.method === 'POST') { yon(); const g = await json(); sinir('p'); if (!dogru(String(g.eski || ''), guvenlik.sifre)) throw hata(400, 'Eski şifre yanlış.'); if (String(g.yeni || '').length < 6) throw hata(400, 'Yeni şifre en az 6 karakter olmalı.'); guvenlik.sifre = ozet(String(g.yeni)); for (const [k, x] of Object.entries(guvenlik.oturum)) if (x.rol === 'yonetici' && k !== o.anahtar) delete guvenlik.oturum[k]; jsonYaz('guvenlik.json', guvenlik); return ver({}); }
  if (p === '/api/islem' && req.method === 'POST') {
    yon(); const { islemler } = await json(); if (!Array.isArray(islemler) || !islemler.length || islemler.length > 2000) throw hata(400, 'Geçersiz işlem.');
    let l; try { l = islemler.map(i => denetle(i, veri)); } catch (e) { throw hata(400, e.message); } kabul(l, 'yönetici'); return ver({ ...durum(o), imza: '' });
  }
  if (p === '/api/talep' && req.method === 'POST') {
    if (o.rol !== 'sakin') throw hata(403, 'Bu form sakinler içindir.'); const g = await json(); const n = veri.talepler.filter(t => buyuk(t.daire) === o.daire && t.tarih === bugun()).length; if (n >= 10) throw hata(429, 'Bugün için talep sınırına ulaştınız.');
    let i; try { i = denetle({ tip: 'ekle', sayfa: 'talepler', veri: { tarih: bugun(), daire: o.daire, konu: String(g.konu || '').slice(0, 120), aciklama: String(g.aciklama || '').slice(0, 1000), durum: 'Yeni' } }); } catch (e) { throw hata(400, e.message); }
    kabul([i], 'daire ' + o.daire); return ver({ ...durum(o), imza: '' });
  }
  if (p === '/api/bulut-onay' && req.method === 'POST') { yon(); if (!bulut) throw hata(400, 'Bulut bağlı değil.'); await bulut.onayla(); return ver({ ...durum(o), imza: '' }); }
  if (p === '/api/belge' && req.method === 'POST') { yon(); const b = await govde(req, 12e6), t = dosyaTuru(b); if (!t) throw hata(415, 'Yalnız JPG, PNG, WEBP veya PDF yükleyebilirsiniz.'); const ad = bugun() + '-' + crypto.randomBytes(5).toString('hex') + t; fs.writeFileSync(path.join(BELGE, ad), b); return ver({ ad }); }
  if (p.startsWith('/api/belge/')) {
    const ad = path.basename(decodeURIComponent(p.slice(11))), f = path.join(BELGE, ad); if (o.rol === 'sakin' && !(veri.ayar.sakinGider === 'Evet' && veri.giderler.some(g => g.belge === ad))) throw hata(403, 'İzin yok.');
    if (ad.startsWith('.') || !fs.existsSync(f)) throw hata(404, 'Belge bulunamadı.'); res.writeHead(200, { 'content-type': TUR[path.extname(ad)] || 'application/octet-stream', 'cache-control': 'private, no-store', 'x-content-type-options': 'nosniff' }); return fs.createReadStream(f).pipe(res);
  }
  if (p === '/api/excel') { yon(); res.writeHead(200, { 'content-type': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'cache-control': 'no-store' }); return res.end(Buffer.from(bekleyen.length ? uygula(bytes, bekleyen).bytes : bytes)); }
  throw hata(404, 'Bulunamadı.');
}
const sunucu = http.createServer(async (req, res) => {
  res.setHeader('x-content-type-options', 'nosniff'); res.setHeader('referrer-policy', 'no-referrer'); res.setHeader('x-frame-options', 'DENY');
  try {
    const url = new URL(req.url, 'http://x');
    if (url.pathname.startsWith('/api/')) return await api(req, res, url);
    const kok = path.join(KOK, 'uygulama'), f = path.join(kok, path.normalize(url.pathname === '/' ? 'index.html' : decodeURIComponent(url.pathname)));
    if (!f.startsWith(kok + path.sep) || !fs.existsSync(f) || !fs.statSync(f).isFile()) throw hata(404, 'Bulunamadı.');
    res.setHeader('content-security-policy', "default-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; frame-ancestors 'none'; base-uri 'none'");
    res.writeHead(200, { 'content-type': TUR[path.extname(f)] || 'application/octet-stream', 'cache-control': 'no-cache' }); fs.createReadStream(f).pipe(res);
  } catch (e) { if (!e.kod) console.error(e); if (!res.headersSent) { res.writeHead(e.kod && typeof e.kod === 'number' ? e.kod : 500, { 'content-type': 'application/json; charset=utf-8' }); res.end(JSON.stringify({ hata: e.kod ? e.message : 'Beklenmeyen bir hata oldu.' })); } }
});
// ---- Bulut ----
const bagla = () => { if (!kayit.bulut) return; bulut = kopru({
  ayar: () => ({ ...kayit.bulut }), ayarYaz: o => { kayit.bulut = o; kuyrukYaz(); }, etkin: () => { if (!veri) throw new Error('Excel dosyası okunamadı.'); if (okumaHatasi) throw Object.assign(new Error(okumaHatasi), { kod: 1 }); return bekleyen.length ? uygula(bytes, bekleyen).bytes : bytes; },
  kuyrugaEkle: (l, o) => { bekleyen = [...bekleyen, ...l]; kayit.bulut = o; kuyrukYaz(); if (l.length) { gunluk('bulut', l); yenile('uygulama'); tik(); } },
  belgeler: { liste: () => fs.readdirSync(BELGE).filter(f => TUR[path.extname(f)] && !f.startsWith('.')), oku: f => fs.readFileSync(path.join(BELGE, path.basename(f))), yaz: (f, b) => { if (/^[\w-]+\.(jpg|png|webp|pdf)$/.test(f)) fs.writeFileSync(path.join(BELGE, f), b); } },
  sifre: () => guvenlik.sifre, uyar, degisti: () => { rev++; } }); };
const bulutDosya = path.join(VERI, 'bulut-kurulum.json');   // BULUTA-KUR bunu bırakır
const bagla0 = () => { if (!bulut) bagla(); };
const bulutBak = () => { if (!fs.existsSync(bulutDosya)) return; const y = jsonOku('bulut-kurulum.json', null); fs.unlinkSync(bulutDosya); if (!y?.adres) return; if (kayit.bulut?.adres !== y.adres || kayit.bulut?.anahtar !== y.anahtar) kayit.bulut = { ...(kayit.bulut?.adres === y.adres ? kayit.bulut : {}), ...y }; kuyrukYaz(); if (!bulut) bagla(); };
sunucu.on('error', e => { console.error(e.code === 'EADDRINUSE' ? `Zilpano zaten çalışıyor: http://localhost:${PORT}` : e.message); process.exit(1); });
tik(); if (!veri && okumaHatasi) console.error('Excel okunamadı:', okumaHatasi);
setInterval(tik, 700); bulutBak(); bagla0(); setInterval(bulutBak, 3000);
sunucu.listen(PORT, () => {
  console.log(`\n  ZILPANO çalışıyor. Bu pencere açık kaldıkça uygulama da açık kalır.\n\n  Bu bilgisayarda : http://localhost:${PORT}`); if (kayit.bulut) console.log(`  İnternette      : ${kayit.bulut.adres}`); for (const a of adresler()) console.log(`  Evde telefonda  : ${a}`); console.log(`  Excel dosyası   : ${EXCEL}\n`);
  otomatikKaydet(); if (!arg.includes('--tarayici-yok') && WIN) spawn('cmd', ['/c', 'start', '', `http://localhost:${PORT}`], { stdio: 'ignore', windowsHide: true });
});
