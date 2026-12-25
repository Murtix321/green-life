// Zilpano hesap çekirdeği. Sunucu ve tarayıcı aynı kodu kullanır. Para birimi: tam sayı kuruş. Tarih: 'YYYY-AA-GG'.
import sema from './sema.json';
import { oku, yaz } from './xlsx.js';
export { sema };
export { sayfaAdlari } from './xlsx.js';

export const AYLAR = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
export const GEC = 'Gecikme Tazminatı';
const GUN = 864e5, SIFIR = Date.UTC(1899, 11, 30);
export const seriTarih = n => new Date(SIFIR + Math.floor(n) * GUN).toISOString().slice(0, 10);
export const tarihSeri = t => Math.round((Date.parse(t + 'T00:00:00Z') - SIFIR) / GUN);
export const gunFark = (a, b) => Math.round((Date.parse(b + 'T00:00:00Z') - Date.parse(a + 'T00:00:00Z')) / GUN);
export const ayEkle = (ay, n) => { const [y, m] = ay.split('-').map(Number), t = y * 12 + m - 1 + n; return `${Math.floor(t / 12)}-${String(t % 12 + 1).padStart(2, '0')}`; };
export const ayAdi = ay => `${AYLAR[+ay.slice(5, 7) - 1]} ${ay.slice(0, 4)}`;
export const buyuk = s => String(s ?? '').trim().toLocaleUpperCase('tr');
const gecerli = t => /^\d{4}-\d\d-\d\d$/.test(t) && !isNaN(Date.parse(t + 'T00:00:00Z')) && new Date(t + 'T00:00:00Z').toISOString().slice(0, 10) === t;

/** "1.250,50" / "1250.5" / 1250.5 -> kuruş; okunamazsa null */
export function paraOku(d) {
  if (typeof d === 'number') return isFinite(d) ? Math.round(d * 100) : null;
  let s = String(d ?? '').replace(/[₺\s]|TL/gi, ''); if (!s) return null;
  if (s.includes(',')) s = s.replace(/\./g, '').replace(',', '.');
  else if (/^-?\d{1,3}(\.\d{3})+$/.test(s)) s = s.replace(/\./g, '');
  return /^-?\d+(\.\d+)?$/.test(s) ? Math.round(+s * 100) : null;
}
export function tarihOku(d) {
  if (typeof d === 'number') return d > 20000 && d < 90000 ? seriTarih(d) : null;
  const s = String(d ?? '').trim(); let m = s.match(/^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$/), t = null;
  if (m) t = `${m[3]}-${m[2].padStart(2, '0')}-${m[1].padStart(2, '0')}`; else if (/^\d{4}-\d\d-\d\d$/.test(s)) t = s;
  return t && gecerli(t) ? t : null;
}
const cevir = (tip, d) => {
  if (tip === 'para') return paraOku(d);
  if (tip === 'tarih') return tarihOku(d);
  if (tip === 'sayi') { if (typeof d === 'number') return d; const n = +String(d).replace(',', '.'); return isFinite(n) ? n : null; }
  return typeof d === 'object' ? null : String(d).trim();
};
const hucreye = (tip, d) => d == null || d === '' ? null : tip === 'para' ? d / 100 : tip === 'tarih' ? tarihSeri(d) : tip === 'sayi' ? +d : String(d);
const SAYFA_ADLARI = [sema.ayarlar.sayfa, ...Object.values(sema.sayfalar).map(s => s.sayfa)];
const sirala = (a, b) => String(a).localeCompare(String(b), 'tr', { numeric: true });

/** Excel baytları -> {ayar, daireler, borclar, ..., sorunlar} */
export function coz(bytes) {
  const ham = oku(bytes, SAYFA_ADLARI), v = { ayar: {}, sorunlar: [] };
  const sorun = (sayfa, satir, mesaj) => v.sorunlar.push({ sayfa, satir, mesaj });
  const eksik = SAYFA_ADLARI.filter(a => !ham[a]);
  if (eksik.length === SAYFA_ADLARI.length) throw new Error('Bu dosya Zilpano çalışma kitabı değil.');
  for (const e of eksik) sorun(e, null, 'Sayfa bulunamadı. Adı değişmiş veya silinmiş olabilir.');
  const A = ham[sema.ayarlar.sayfa] || new Map();
  sema.ayarlar.alanlar.forEach(([k, ad, tip, varsayilan, , secenek], i) => {
    const d = A.get(sema.ilkSatir + i)?.[2]; let x = d === undefined ? null : cevir(tip, d);
    if (d !== undefined && x === null) sorun('Ayarlar', sema.ilkSatir + i, `${ad} okunamadı.`);
    if (secenek && x && !secenek.includes(x)) { sorun('Ayarlar', sema.ilkSatir + i, `${ad} için ${secenek.join(' / ')} yazın.`); x = null; }
    v.ayar[k] = x ?? (tip === 'para' ? Math.round((varsayilan || 0) * 100) : varsayilan === '' ? (tip === 'metin' ? '' : null) : varsayilan);
  });
  for (const [k, s] of Object.entries(sema.sayfalar)) {
    v[k] = [];
    const baslik = ham[s.sayfa]?.get(sema.baslikSatiri) || {};
    let kayik = false;
    if (ham[s.sayfa]) s.kolonlar.forEach((c, i) => {
      if (buyuk(String(baslik[i + 1] ?? '').replace('*', '')) !== buyuk(c[1])) { kayik = true; sorun(s.sayfa, sema.baslikSatiri, `${harfAd(i + 1)} sütununun başlığı "${c[1]}" olmalı.`); }
    });
    if (kayik) continue;       // yanlış sütundan para okumaktansa sayfayı atla
    for (const [no, h] of ham[s.sayfa] || []) {
      if (no < sema.ilkSatir) continue;
      if (!s.kolonlar.some((_, i) => h[i + 1] !== undefined)) continue;
      const r = { satir: no }; const hatalar = [];
      s.kolonlar.forEach(([a, ad, tip, , zorunlu, secenek], i) => {
        const d = h[i + 1]; let x = d === undefined ? null : cevir(tip, d);
        if (d !== undefined && x === null) hatalar.push(`${ad} okunamadı`);
        else if (x === null && zorunlu) hatalar.push(`${ad} boş`);
        if (a === 'tutar' && x !== null && x <= 0) hatalar.push('Tutar sıfırdan büyük olmalı');
        if (x && ['yol', 'yon', 'durum'].includes(a)) { const e = secenek.find(o => buyuk(o) === buyuk(x)); if (e) x = e; else hatalar.push(`${ad}: ${secenek.join(', ')} olmalı`); }
        r[a] = x ?? (tip === 'metin' || tip === 'secim' ? '' : null);
      });
      if (k === 'borclar' || k === 'tahsilat') r.daire = buyuk(r.daire);
      if (k === 'daireler') r.daire = buyuk(r.daire);
      if (hatalar.length) { sorun(s.sayfa, no, hatalar.join('; ') + '. Satır hesaba katılmadı.'); (v.bozuk ||= []).push({ sayfa: k, ...r }); continue; }
      v[k].push(r);
    }
  }
  const gorulen = new Set();
  v.daireler = v.daireler.filter(d => { if (gorulen.has(d.daire)) { sorun('Daireler', d.satir, `${d.daire} iki kez yazılmış. İkinci satır hesaba katılmadı.`); return false; } gorulen.add(d.daire); return true; });
  for (const k of ['borclar', 'tahsilat']) v[k] = v[k].filter(r => {
    if (gorulen.has(r.daire) || (k === 'borclar' && r.daire === 'TÜMÜ')) return true;
    sorun(sema.sayfalar[k].sayfa, r.satir, `"${r.daire}" adında daire yok. Satır hesaba katılmadı.`); return false;
  });
  v.daireler.sort((a, b) => sirala(a.daire, b.daire));
  return v;
}
const harfAd = n => String.fromCharCode(64 + n);

export const satirOzeti = (sayfa, r) => JSON.stringify(sema.sayfalar[sayfa].kolonlar.map(([k]) => r[k] ?? null).map(x => x === '' ? null : x));

/** islemler: {tip:'ekle',sayfa,veri} | {tip:'duzenle',sayfa,satir,ozet,veri} | {tip:'sil',sayfa,satir,ozet} | {tip:'ayar',veri} */
export function uygula(bytes, islemler) {
  const v = coz(bytes), ham = oku(bytes, SAYFA_ADLARI), deg = {}, son = {}, reddedilen = [];
  const koy = (sayfa, no, kolonlar) => { const m = deg[sayfa] ||= new Map(); m.set(no, { ...(m.get(no) || {}), ...kolonlar }); };
  const canli = {}; // sayfa -> [{satir,ozet}]
  const liste = k => canli[k] ||= [...v[k], ...(v.bozuk || []).filter(b => b.sayfa === k)].map(r => ({ satir: r.satir, ozet: satirOzeti(k, r) }));
  for (const i of islemler) {
    try {
      if (i.tip === 'ayar') {
        for (const [k, d] of Object.entries(i.veri)) {
          const n = sema.ayarlar.alanlar.findIndex(a => a[0] === k); if (n < 0) throw new Error('Bilinmeyen ayar: ' + k);
          const no = sema.ilkSatir + n; if (ham[sema.ayarlar.sayfa] && !ham[sema.ayarlar.sayfa].get(no)?.[1]) koy(sema.ayarlar.sayfa, no, { 1: sema.ayarlar.alanlar[n][1] });   // eski dosyada bu ayar satırı yok
          koy(sema.ayarlar.sayfa, no, { 2: hucreye(sema.ayarlar.alanlar[n][2], d) });
        }
        continue;
      }
      const s = sema.sayfalar[i.sayfa]; if (!s) throw new Error('Bilinmeyen sayfa');
      const l = liste(i.sayfa); let no;
      if (i.tip === 'ekle') {
        if (son[i.sayfa] === undefined) { son[i.sayfa] = sema.ilkSatir - 1; for (const [n, h] of ham[s.sayfa] || []) if (n > son[i.sayfa] && s.kolonlar.some((_, k) => h[k + 1] !== undefined)) son[i.sayfa] = n; }
        no = ++son[i.sayfa];
        if (no > sema.sonSatir) throw new Error(`${s.sayfa} sayfası doldu (${sema.sonSatir} satır). Yeni yıl dosyası açın.`);
      } else {
        const k = l.find(x => x.satir === i.satir && x.ozet === i.ozet) || l.find(x => x.ozet === i.ozet);
        if (!k) throw new Error('Bu kayıt Excel tarafında değişmiş. Son halini görüp yeniden deneyin.');
        no = k.satir; l.splice(l.indexOf(k), 1);
      }
      if (i.tip === 'sil') { koy(s.sayfa, no, Object.fromEntries(s.kolonlar.map((_, k) => [k + 1, null]))); continue; }
      const kol = {}, tam = {};
      s.kolonlar.forEach(([a, , tip], k) => { const d = i.veri[a]; tam[a] = d ?? null; kol[k + 1] = hucreye(tip, d); });
      koy(s.sayfa, no, kol); l.push({ satir: no, ozet: satirOzeti(i.sayfa, tam) });
    } catch (e) { reddedilen.push({ islem: i, neden: e.message }); }
  }
  return { bytes: Object.keys(deg).length ? yaz(bytes, deg) : bytes, reddedilen };
}

/** Sunucuya gelen işlemi denetler; temizlenmiş kopyasını döndürür veya hata atar. */
export function denetle(i, v) {
  const alan = ([k, ad, tip, , zorunlu, secenek], d) => {
    if (d === undefined || d === null || d === '') { if (zorunlu === 1 || zorunlu === true) throw new Error(`${ad} boş bırakılamaz.`); return null; }
    if (tip === 'para') { if (!Number.isSafeInteger(d) || Math.abs(d) > 1e12) throw new Error(`${ad} geçersiz.`); if (k === 'tutar' && d <= 0) throw new Error('Tutar sıfırdan büyük olmalı.'); return d; }
    if (tip === 'tarih') { if (!gecerli(d) || d < '2000-01-01' || d > '2100-01-01') throw new Error(`${ad} geçersiz.`); return d; }
    if (tip === 'sayi') { if (typeof d !== 'number' || !isFinite(d)) throw new Error(`${ad} geçersiz.`); return d; }
    d = String(d).trim(); if (d.length > 2000) throw new Error(`${ad} çok uzun.`);
    if (['yol', 'yon', 'durum', 'sakinGider', 'sakinCizelge', 'aidatYontemi'].includes(k) && !secenek.includes(d)) throw new Error(`${ad} geçersiz.`);
    return d;
  };
  if (i?.tip === 'ayar') return { tip: 'ayar', veri: Object.fromEntries(Object.entries(i.veri || {}).map(([k, d]) => { const a = sema.ayarlar.alanlar.find(x => x[0] === k); if (!a) throw new Error('Bilinmeyen ayar.'); return [k, alan([a[0], a[1], a[2], 0, 0, a[5]], d)]; })) };
  const s = Object.hasOwn(sema.sayfalar, i?.sayfa) && sema.sayfalar[i.sayfa]; if (!s || !['ekle', 'duzenle', 'sil'].includes(i.tip)) throw new Error('Geçersiz işlem.');
  const c = { tip: i.tip, sayfa: i.sayfa }; if (i.tip !== 'ekle') { c.satir = +i.satir; c.ozet = String(i.ozet); }
  if (i.tip !== 'sil') {
    c.veri = Object.fromEntries(s.kolonlar.map(k => [k[0], alan(k, i.veri?.[k[0]])]));
    if (['borclar', 'tahsilat', 'daireler'].includes(i.sayfa)) c.veri.daire = buyuk(c.veri.daire);
    if (i.sayfa === 'daireler' && c.veri.daire === 'TÜMÜ') throw new Error('Daire adı TÜMÜ olamaz.');
    if (v && ['borclar', 'tahsilat'].includes(i.sayfa) && !v.daireler.some(d => d.daire === c.veri.daire) && !(i.sayfa === 'borclar' && c.veri.daire === 'TÜMÜ')) throw new Error(`"${c.veri.daire}" adında daire yok.`);
    if (v && i.tip === 'ekle' && i.sayfa === 'daireler' && v.daireler.some(d => d.daire === c.veri.daire)) throw new Error(`${c.veri.daire} zaten kayıtlı.`);
  }
  return c;
}

/** Bütün hesaplar. */
export function hesapla(v, bugun) {
  const { ayar } = v, buAy = bugun.slice(0, 7), oran = (ayar.gecikmeOrani || 0) / 100;
  const vadeBul = b => b.vade || (g => { const ay = b.tarih.slice(0, 7), s = `${ay}-${String(g).padStart(2, '0')}`; return s < b.tarih ? b.tarih : s; })(Math.min(28, Math.max(1, Math.round(ayar.sonOdemeGunu) || 10)));
  const cizelge = {};           // ay -> {daire:{borc,kalan,odeme}}
  const daireler = v.daireler.map(d => {
    const kalemler = v.borclar.filter(b => b.daire === d.daire || b.daire === 'TÜMÜ').map(b => ({ ...b, vade: vadeBul(b), kalan: b.tutar, tazminat: 0, sonOdeme: null }))
      .sort((a, b) => a.tarih < b.tarih ? -1 : a.tarih > b.tarih ? 1 : a.vade < b.vade ? -1 : a.vade > b.vade ? 1 : a.satir - b.satir);
    if (d.devir > 0) kalemler.unshift({ satir: null, tarih: ayar.baslangic || kalemler[0]?.tarih || bugun, tur: 'Devir', tutar: d.devir, kalan: d.devir, vade: ayar.baslangic || bugun, aciklama: 'Önceki dönemden devreden borç', tazminat: 0, sonOdeme: null });
    const odemeler = v.tahsilat.filter(t => t.daire === d.daire).sort((a, b) => a.tarih < b.tarih ? -1 : a.tarih > b.tarih ? 1 : a.satir - b.satir);
    const isle = (tutar, tarih) => { for (const k of kalemler) { if (!tutar) break; const p = Math.min(k.kalan, tutar); if (!p) continue; k.kalan -= p; tutar -= p; if (tarih) { k.sonOdeme = tarih; faiz(k, p, tarih); } } return tutar; };
    const faiz = (k, p, t) => { if (k.tur !== GEC && k.tur !== 'Devir' && t > k.vade) k.tazminat += p * oran * gunFark(k.vade, t) / 30; };
    let fazla = isle(d.devir < 0 ? -d.devir : 0, null);
    for (const o of odemeler) fazla += isle(o.tutar, o.tarih);
    for (const k of kalemler) { if (k.kalan) faiz(k, k.kalan, bugun); k.tazminat = Math.round(k.tazminat); }
    const top = f => kalemler.reduce((s, k) => s + f(k), 0);
    const yazilan = top(k => k.tur === GEC ? k.tutar : 0);
    for (const k of kalemler) { const c = (cizelge[k.tarih.slice(0, 7)] ||= {})[d.daire] ||= { borc: 0, kalan: 0, tazminat: 0, son: null }; c.borc += k.tutar; c.kalan += k.kalan; c.tazminat += k.tazminat; if (k.sonOdeme && (!c.son || k.sonOdeme > c.son)) c.son = k.sonOdeme; }
    return { ...d, kalemler, odemeler, borc: top(k => k.kalan) - fazla, vadesiGecen: top(k => k.vade < bugun ? k.kalan : 0), gecikme: Math.max(0, top(k => k.tazminat) - yazilan),
      enEski: kalemler.find(k => k.kalan && k.vade < bugun)?.vade || null };
  });
  // kasa hareketleri
  const har = [];
  for (const t of v.tahsilat) if (t.yol !== 'Mahsup') har.push({ sayfa: 'tahsilat', satir: t.satir, tarih: t.tarih, yol: t.yol, tutar: t.tutar, tur: 'aidat', ad: `Daire ${t.daire}`, not: t.aciklama });
  for (const g of v.gelirler) har.push({ sayfa: 'gelirler', satir: g.satir, tarih: g.tarih, yol: g.yol, tutar: g.tutar, tur: 'gelir', ad: g.kaynak, not: g.aciklama });
  for (const g of v.giderler) if (g.yol !== 'Veresiye') har.push({ sayfa: 'giderler', satir: g.satir, tarih: g.odeme || g.tarih, yol: g.yol, tutar: -g.tutar, tur: 'gider', ad: g.firma || g.kategori, not: g.aciklama || g.kategori });
  for (const t of v.transfer) { const [a, b] = t.yon.split(' > '); har.push({ sayfa: 'transfer', satir: t.satir, tarih: t.tarih, yol: a, tutar: -t.tutar, tur: 'transfer', ad: t.yon, not: t.aciklama }, { sayfa: 'transfer', satir: t.satir, tarih: t.tarih, yol: b, tutar: t.tutar, tur: 'transfer', ad: t.yon, not: t.aciklama }); }
  har.sort((a, b) => a.tarih < b.tarih ? -1 : a.tarih > b.tarih ? 1 : 0);
  const tum = [buAy, ayar.baslangic, har[0]?.tarih, ...v.borclar.map(b => b.tarih), ...v.sayim.map(s => s.ay)].filter(Boolean).map(t => t.slice(0, 7)).sort();
  const sonHar = har.at(-1)?.tarih.slice(0, 7) || buAy;
  let ay = tum[0] < ayEkle(buAy, -600) ? ayEkle(buAy, -600) : tum[0]; const bitis = sonHar > buAy ? sonHar : buAy;
  const aylar = []; let nakit = ayar.devirNakit, banka = ayar.devirBanka, hi = 0;
  for (; ay <= bitis && aylar.length < 1300; ay = ayEkle(ay, 1)) {
    const m = { ay, bas: nakit + banka, aidat: 0, gelir: 0, gider: 0, tahakkuk: 0 };
    while (hi < har.length && har[hi].tarih.slice(0, 7) <= ay) { const h = har[hi++]; if (h.yol === 'Nakit') nakit += h.tutar; else banka += h.tutar; if (h.tur === 'gider') m.gider -= h.tutar; else if (h.tur !== 'transfer') m[h.tur] += h.tutar; }
    m.nakit = nakit; m.banka = banka; m.son = nakit + banka;
    m.tahakkuk = v.borclar.reduce((s, b) => s + (b.tarih.slice(0, 7) === ay ? b.tutar * (b.daire === 'TÜMÜ' ? daireler.length : 1) : 0), 0);
    const s = v.sayim.filter(x => x.ay.slice(0, 7) === ay).at(-1);
    if (s) m.sayim = { satir: s.satir, nakit: s.nakit, banka: s.banka, not: s.not, farkNakit: s.nakit == null ? null : s.nakit - nakit, farkBanka: s.banka == null ? null : s.banka - banka };
    aylar.push(m);
  }
  const kasa = { nakit: ayar.devirNakit, banka: ayar.devirBanka };
  for (const h of har) if (h.tarih <= bugun) kasa[h.yol === 'Nakit' ? 'nakit' : 'banka'] += h.tutar;
  // mutabakat: farkın DEĞİŞTİĞİ ilk ayı ve o aydaki şüpheli kayıtları bul
  const sapmalar = [];
  for (const [alan, yol, ad] of [['farkNakit', 'Nakit', 'Nakit'], ['farkBanka', 'Banka', 'Banka']]) {
    let onceki = 0, oncekiAy = null;
    for (const m of aylar) {
      const f = m.sayim?.[alan]; if (f == null) continue;
      if (f !== onceki) {
        const fark = f - onceki, ara = har.filter(h => h.yol === yol && h.tarih.slice(0, 7) <= m.ay && (!oncekiAy || h.tarih.slice(0, 7) > oncekiAy)), p = Math.abs(fark);
        const supheli = ara.filter(h => h.tur !== 'transfer' && (Math.abs(h.tutar) === p || Math.abs(h.tutar) * 2 === p || ara.some(o => o !== h && o.ad === h.ad && o.tutar === h.tutar && o.tarih === h.tarih)));
        sapmalar.push({ hesap: ad, ay: m.ay, oncekiAy, fark, kayit: ara.length, supheli: supheli.slice(0, 5) });
      }
      onceki = f; oncekiAy = m.ay;
    }
  }
  const bakim = v.bakim.map(b => { let s = null; if (b.son && b.periyot > 0) { const a = ayEkle(b.son.slice(0, 7), Math.round(b.periyot)), [y, mm] = a.split('-').map(Number); s = `${a}-${String(Math.min(+b.son.slice(8), new Date(Date.UTC(y, mm, 0)).getUTCDate())).padStart(2, '0')}`; } return { ...b, sonraki: s, kalanGun: s ? gunFark(bugun, s) : null }; }).sort((a, b) => (a.sonraki || '9') < (b.sonraki || '9') ? -1 : 1);
  const yillar = [...new Set(v.butce.map(b => b.yil))].sort();
  const butce = yillar.map(yil => {
    const kal = v.butce.filter(b => b.yil === yil).map(b => ({ ...b, gercek: v.giderler.filter(g => buyuk(g.kategori) === buyuk(b.kategori) && g.tarih.startsWith(String(yil))).reduce((s, g) => s + g.tutar, 0) }));
    const adlar = new Set(kal.map(b => buyuk(b.kategori)));
    const disi = v.giderler.filter(g => g.tarih.startsWith(String(yil)) && !adlar.has(buyuk(g.kategori))).reduce((s, g) => s + g.tutar, 0);
    const toplam = kal.reduce((s, b) => s + b.tutar, 0), onceki = kal.reduce((s, b) => s + (b.onceki || 0), 0);
    return { yil, kalemler: kal, disi, toplam, onceki, gercek: kal.reduce((s, b) => s + b.gercek, 0), artis: onceki ? toplam / onceki - 1 : null, daireAylik: daireler.length ? Math.ceil(toplam / 12 / daireler.length / 100) * 100 : 0 };
  });
  const T = f => daireler.reduce((s, d) => s + f(d), 0);
  return { bugun, ayar, daireler, borclar: v.borclar.map(b => ({ ...b, vade: b.vade || null })), tahsilat: v.tahsilat, giderler: v.giderler, gelirler: v.gelirler, transfer: v.transfer, sayim: v.sayim,
    cizelge, aylar, kasa, sapmalar, bakim, butce, duyurular: [...v.duyurular].sort((a, b) => a.tarih < b.tarih ? 1 : -1), talepler: [...v.talepler].sort((a, b) => a.tarih < b.tarih ? 1 : -1), sorunlar: v.sorunlar,
    toplam: { alacak: T(d => Math.max(0, d.borc)), vadesiGecen: T(d => d.vadesiGecen), gecikme: T(d => d.gecikme), borcluDaire: daireler.filter(d => d.vadesiGecen > 0).length, veresiye: v.giderler.filter(g => g.yol === 'Veresiye').reduce((s, g) => s + g.tutar, 0) },
    buAyBorclandi: v.borclar.some(b => b.tur === 'Aidat' && b.tarih.startsWith(buAy)) };
}

const maske = s => String(s || '').split(/\s+/).filter(Boolean).map(p => [...p][0] + '***').join(' ');
/** Sakinin görebileceği kadarı. Süzme sunucuda yapılır; başkasının verisi telefona hiç gitmez. */
export function sakinGorunumu(h, daireNo) {
  const d = h.daireler.find(x => x.daire === daireNo); if (!d) return null;
  const { kod, ...ben } = d, a = h.ayar, buAy = h.bugun.slice(0, 7), gider = a.sakinGider === 'Evet';
  const c = h.cizelge[buAy] || {}, liste = h.daireler.filter(x => c[x.daire]);
  const komsu = a.sakinCizelge === 'Hayır' ? null : liste.map(x => a.sakinCizelge === 'Açık' ? { ad: `${x.daire} · ${x.oturan || x.malik}`, odendi: !c[x.daire].kalan } : { ad: maske(x.oturan || x.malik), odendi: !c[x.daire].kalan });
  if (komsu && a.sakinCizelge === 'Maskeli') komsu.sort((x, y) => x.ad.localeCompare(y.ad, 'tr'));
  return { bugun: h.bugun, ben, ayar: { ad: a.ad, adres: a.adres, yonetici: a.yonetici, yoneticiTel: a.yoneticiTel, iban: a.iban, alici: a.alici, gecikmeOrani: a.gecikmeOrani },
    buAy: { odeyen: liste.filter(x => !c[x.daire].kalan).length, toplam: liste.length }, komsu,
    kasa: gider ? h.kasa : null, aylar: gider ? h.aylar.map(({ sayim, ...m }) => m) : [], giderler: gider ? h.giderler.map(({ satir, ...g }) => g) : [],
    duyurular: h.duyurular.map(({ satir, ...x }) => x), talepler: h.talepler.filter(t => buyuk(t.daire) === daireNo).map(({ satir, ...x }) => x) };
}

/** Bir toplamı kuruş kaybetmeden paylaştırır. */
export function paylastir(toplam, agirliklar) {
  const w = agirliklar.reduce((a, b) => a + b, 0); if (!(w > 0)) throw new Error('Arsa payları boş. Daireler sayfasını doldurun.');
  const p = agirliklar.map(a => toplam * a / w), t = p.map(Math.floor); let kalan = toplam - t.reduce((a, b) => a + b, 0);
  p.map((x, i) => [x - t[i], i]).sort((a, b) => b[0] - a[0] || a[1] - b[1]).forEach(([, i]) => { if (kalan > 0) { t[i]++; kalan--; } });
  return t;
}
export function fark(eski, yeni) {
  if (!eski) return [];
  const c = [];
  for (const [k, s] of Object.entries(sema.sayfalar)) {
    const say = l => { const m = new Map(); for (const r of l) { const o = satirOzeti(k, r); m.set(o, (m.get(o) || 0) + 1); } return m; };
    const a = say(eski[k]), b = say(yeni[k]); let arti = 0, eksi = 0;
    for (const [o, n] of b) arti += Math.max(0, n - (a.get(o) || 0)); for (const [o, n] of a) eksi += Math.max(0, n - (b.get(o) || 0));
    if (arti || eksi) c.push({ sayfa: s.sayfa, degisen: Math.min(arti, eksi), yeni: Math.max(0, arti - eksi), silinen: Math.max(0, eksi - arti) });
  }
  if (JSON.stringify(eski.ayar) !== JSON.stringify(yeni.ayar)) c.push({ sayfa: 'Ayarlar', degisen: 1, yeni: 0, silinen: 0 });
  return c;
}

/** a halini b haline getiren işlemler. Sayfası veya başlığı bozuk olan sayfalar atlanır ki yanlışlıkla toplu silme olmasın. */
export function farkIslem(a, b) {
  const l = [], bozukSayfa = v => new Set(v.sorunlar.filter(s => s.satir === null || s.satir === sema.baslikSatiri).map(s => s.sayfa)), A = bozukSayfa(a), B = bozukSayfa(b);
  let silinen = 0, toplam = 0;
  for (const [k, s] of Object.entries(sema.sayfalar)) {
    if (A.has(s.sayfa) || B.has(s.sayfa)) continue;
    const say = new Map(); for (const r of b[k]) { const o = satirOzeti(k, r); (say.get(o) || say.set(o, []).get(o)).push(r); }
    const giden = [], ver = r => Object.fromEntries(s.kolonlar.map(([a]) => [a, r[a] === '' ? null : r[a] ?? null]));
    for (const r of a[k]) { const o = satirOzeti(k, r), y = say.get(o); if (y?.length) y.shift(); else giden.push([r, o]); }
    const gelen = new Set([...say.values()].flat()); toplam += a[k].length;
    for (const [r, o] of giden) { const e = [...gelen].find(x => x.satir === r.satir); if (e) { gelen.delete(e); l.push({ tip: 'duzenle', sayfa: k, satir: r.satir, ozet: o, veri: ver(e) }); } else { silinen++; l.push({ tip: 'sil', sayfa: k, satir: r.satir, ozet: o }); } }
    for (const r of [...gelen].sort((x, y) => x.satir - y.satir)) l.push({ tip: 'ekle', sayfa: k, veri: ver(r) });
  }
  if (!A.has('Ayarlar') && !B.has('Ayarlar')) { const d = {}; for (const [k] of sema.ayarlar.alanlar) if (a.ayar[k] !== b.ayar[k]) d[k] = b.ayar[k] === '' ? null : b.ayar[k]; if (Object.keys(d).length) l.unshift({ tip: 'ayar', veri: d }); }
  return { islemler: l, supheli: silinen >= 8 && silinen > toplam * .3 ? silinen : 0 };
}
