// Sunucusuz deneme sürümü: Excel dosyası sayfanın içinde durur, aynı çekirdek çalışır.
import { coz, uygula, hesapla, denetle, sakinGorunumu, fark, buyuk } from '../src/cekirdek.js';
import ornek from '../sablon/ornek.xlsx'; import simge from '../arayuz/simge.svg';
let bytes = ornek, veri = coz(bytes), rev = 1, rol = 'yonetici', dosya = 'Ornek-Apartman.xlsx', sonDegisim = null; const belgeler = {};
const bugun = () => new Date().toLocaleDateString('sv-SE');
const durum = () => { const h = hesapla(veri, bugun()); return rol === 'sakin' ? { rol, imza: rol + rev, ...sakinGorunumu(h, veri.daireler.some(d => d.daire === '7') ? '7' : veri.daireler[0].daire) } : { rol, imza: rol + rev, ...h, esitleme: { dosya, klasor: 'Deneme sürümü', bekleyen: 0, sonDegisim, uyarilar: [], adresler: [] } }; };
const yap = l => { const u = uygula(bytes, l.map(i => denetle(i, veri))); if (u.reddedilen.length) throw new Error(u.reddedilen[0].neden); bytes = u.bytes; veri = coz(bytes); rev++; };
window.ZDENEME = {
  simge, hazir: Promise.resolve(),
  async api(yol, { govde, ham } = {}) {
    if (yol.startsWith('durum')) return decodeURIComponent(yol.split('rev=')[1] || '') === rol + rev ? { ayni: true } : durum();
    if (yol === 'islem') { yap(govde.islemler); return durum(); }
    if (yol === 'talep') { yap([{ tip: 'ekle', sayfa: 'talepler', veri: { tarih: bugun(), daire: '7', konu: govde.konu, aciklama: govde.aciklama, durum: 'Yeni' } }]); return durum(); }
    if (yol === 'belge') { const ad = 'belge-' + Date.now() + '.jpg'; belgeler[ad] = ham; return { ad }; }
    if (yol.startsWith('belge/')) { const b = belgeler[decodeURIComponent(yol.slice(6))]; if (!b) throw new Error('Belge bulunamadı.'); return b; }
    if (yol === 'excel') return new Blob([bytes], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' });
    if (yol === 'bilgi') return { kurulu: true, yerel: true, ad: veri.ayar.ad };
    if (yol === 'giris') { rol = govde.rol; return { anahtar: rol }; }
    if (yol === 'cikis') return {}; throw new Error('Bu işlem deneme sürümünde kapalı.');
  }
};
addEventListener('DOMContentLoaded', () => {
  const d = document.createElement('div'); d.className = 'demo'; document.body.prepend(d);
  const ciz = () => { d.innerHTML = `<span>Deneme sürümü, isimler uydurma. Değişiklikler sayfa yenilenince silinir.</span><button>${rol === 'yonetici' ? 'Sakin gözüyle gör' : 'Yönetici ekranına dön'}</button><label>Excel yükle<input type="file" accept=".xlsx"></label>`;
    d.querySelector('button').onclick = () => { rol = rol === 'yonetici' ? 'sakin' : 'yonetici'; ciz(); window.ZILPANO.giris(rol); };
    d.querySelector('input').onchange = async ev => { const f = ev.target.files[0]; if (!f) return; try { const b = new Uint8Array(await f.arrayBuffer()), y = coz(b), l = fark(veri, y); bytes = b; veri = y; rev++; dosya = f.name; if (l.length) sonDegisim = { rev, zaman: Date.now(), liste: l }; await window.ZILPANO.yenile(); } catch (x) { d.querySelector('span').textContent = 'Dosya açılamadı: ' + x.message; } ev.target.value = ''; }; };
  ciz();
});
