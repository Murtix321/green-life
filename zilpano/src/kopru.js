// Bilgisayardaki Excel ile bulut arasındaki köprü. Dosya değil, değişen satırlar gider gelir.
import crypto from 'node:crypto';
import { coz, uygula, farkIslem, sayfaAdlari } from './cekirdek.js';

/** y: { ayar(), ayarYaz(o), etkin() -> baytlar, kuyrugaEkle(islemler, ekAyar), belgeler:{liste,oku,yaz}, sifre(), uyar(m), degisti() } */
export function kopru(y) {
  const d = { durum: 'basliyor', son: null, hata: null, supheli: 0 }; let mesgul = false, sonGonderim = 0, elle = false;
  const cagri = async (yol, o = {}) => {
    const { adres, anahtar } = y.ayar(), r = await fetch(adres + '/api/esitle' + yol, { ...o, headers: { 'x-zilpano': anahtar, ...(o.headers || {}) }, signal: AbortSignal.timeout(30000) });
    if (!r.ok) throw Object.assign(new Error((await r.json().catch(() => ({}))).hata || `Bulut yanıt vermedi (${r.status}).`), { kod: r.status }); return r;
  };
  const json = async (yol, g) => (await cagri(yol, g && { method: 'POST', body: JSON.stringify(g), headers: { 'content-type': 'application/json' } })).json();
  const b64 = u => Buffer.from(u).toString('base64'), coz64 = s => new Uint8Array(Buffer.from(s, 'base64'));
  async function tur() {
    let a = y.ayar();
    if (!a.temel) { const once = y.etkin(), r = await json('', { ilk: b64(once), sifre: y.sifre() }); esle(once, r.bytes, { ...y.ayar(), rev: r.rev }); a = y.ayar(); }
    // Yarım kalan gönderim aynı kimlikle tekrarlanır; bulut ikinci kez uygulamaz.
    let g = a.giden, bay = g ? coz64(g.yerel) : y.etkin(); const yerel = coz(bay);
    if (!g) {
      const f = farkIslem(coz(coz64(a.temel)), yerel); d.supheli = 0; if (f.supheli && !elle) { d.supheli = f.supheli; return; } elle = false;
      if (f.islemler.length) { g = { kimlik: crypto.randomUUID(), islemler: f.islemler, yerel: b64(bay) }; y.ayarYaz({ ...a, giden: g }); }
    }
    const r = await json('', { rev: a.rev, ...(g ? { kimlik: g.kimlik, islemler: g.islemler } : {}), sifre: y.sifre(), sorunlar: coz(y.etkin()).sorunlar.slice(0, 50) });
    for (const x of r.reddedilen || []) y.uyar(`Bir satır bulutta da değişmiş, buluttaki hali korundu: ${x}`);
    // Veri aynı ama Excel'in düzeni değişmişse (yeni çıktı sayfaları gibi) dosyanın kendisi de buluta gider.
    if (!g && !r.bytes && r.duzen !== undefined && r.duzen !== sayfaAdlari(bay)) { const s = await json('', { rev: r.rev, dosya: b64(bay), sifre: y.sifre() }); y.ayarYaz({ ...y.ayar(), rev: s.rev }); }
    if (r.bytes) { const n = { ...y.ayar(), rev: r.rev }; delete n.giden; esle(bay, r.bytes, n); }
    await belgeler(r.belgeler || []);
    d.son = Date.now();
  }
  // Gönderilen hal ile bulut arasındaki farkı yerele uygular. Arada Excel'e yazılanlar korunur, sonraki turda gider.
  // Temel, bulutla aynı veriyi yereldeki satır numaralarıyla tutar; böylece bir satırın düzeltilmesi "sil + ekle" diye görünmez.
  function esle(bay, uzak, n) { const l = farkIslem(coz(bay), coz(coz64(uzak))).islemler; n.temel = b64(l.length ? uygula(bay, l).bytes : bay); y.kuyrugaEkle(l, n); }
  async function belgeler(uzak) {
    const yerel = y.belgeler.liste(); for (const ad of uzak) if (!yerel.includes(ad)) y.belgeler.yaz(ad, Buffer.from(await (await cagri('/belge/' + encodeURIComponent(ad))).arrayBuffer()));
    const u = new Set(uzak); for (const ad of yerel) if (!u.has(ad)) { const b = y.belgeler.oku(ad); if (b.length <= 5e6) await cagri('/belge/' + encodeURIComponent(ad), { method: 'POST', body: b }); }
  }
  const calis = async () => { if (mesgul) return; mesgul = true; sonGonderim = Date.now(); const o = d.durum + d.hata + d.supheli; try { await tur(); d.durum = 'bagli'; d.hata = null; } catch (e) { d.durum = 'kopuk'; d.hata = e.kod ? e.message : 'Buluta ulaşılamadı. İnternet gelince kendiliğinden devam eder.'; } mesgul = false; if (o !== d.durum + d.hata + d.supheli) y.degisti(); };
  setInterval(() => { if (Date.now() - sonGonderim > 20000) calis(); }, 1000); calis();
  return { durum: d, hemen: () => { sonGonderim = Math.min(sonGonderim, Date.now() - 19000); }, onayla: () => { elle = true; return calis(); } };
}
