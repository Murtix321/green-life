// .xlsx okuyucu/yazıcı. Yalnız istenen hücreleri değiştirir; biçim, formül, grafik ve doğrulamalar olduğu gibi kalır.
import { unzipSync, zipSync, strFromU8, strToU8 } from 'fflate';

const cozKac = s => s.replace(/&(#x?[0-9a-fA-F]+|amp|lt|gt|quot|apos);/g, (_, k) =>
  k[0] === '#' ? String.fromCodePoint(k[1] === 'x' ? parseInt(k.slice(2), 16) : +k.slice(1)) : { amp: '&', lt: '<', gt: '>', quot: '"', apos: "'" }[k]);
const kac = s => String(s).replace(/[\u0000-\u0008\u000b\u000c\u000e-\u001f\ufffe\uffff]/g, '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const oz = (a, ad) => { const m = a.match(new RegExp('(?:^|\\s)' + ad + '="([^"]*)"')); return m ? cozKac(m[1]) : null; };
export const harf = n => { let s = ''; while (n > 0) { n--; s = String.fromCharCode(65 + n % 26) + s; n = Math.floor(n / 26); } return s; };
const sayi = h => { let n = 0; for (const c of h) n = n * 26 + c.charCodeAt(0) - 64; return n; };
const metinler = x => [...x.replace(/<rPh\b[\s\S]*?<\/rPh>/g, '').matchAll(/<t\b[^>]*?(?:\/>|>([\s\S]*?)<\/t>)/g)].map(m => cozKac(m[1] || '')).join('');

const SATIR = /<row\b([^>]*?)(?:\/>|>([\s\S]*?)<\/row>)/g;
const HUCRE = /<c\b([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g;

function ac(bytes) {
  let z;
  try { z = unzipSync(bytes); } catch { throw new Error('Dosya okunamadı. Geçerli bir .xlsx dosyası değil ya da kayıt henüz bitmedi.'); }
  const al = p => z[p] ? strFromU8(z[p]) : '';
  const wb = al('xl/workbook.xml'), rel = al('xl/_rels/workbook.xml.rels');
  if (!wb || !rel) throw new Error('Dosya bir Excel çalışma kitabı değil.');
  const hedef = {};
  for (const m of rel.matchAll(/<Relationship\b([^>]*)>/g)) hedef[oz(m[1], 'Id')] = oz(m[1], 'Target');
  const yol = {};
  for (const m of wb.matchAll(/<sheet\b([^>]*)>/g)) {
    const t = hedef[oz(m[1], 'r:id')]; if (t) yol[oz(m[1], 'name')] = t.startsWith('/') ? t.slice(1) : 'xl/' + t;
  }
  return { z, al, wb, yol };
}

/** Dönüş: { sayfaAdı: Map(satırNo -> {sütunNo: değer}) } */
export function oku(bytes, sayfalar) {
  const { al, yol } = ac(bytes);
  const ss = [...al('xl/sharedStrings.xml').matchAll(/<si\b[^>]*?(?:\/>|>([\s\S]*?)<\/si>)/g)].map(m => metinler(m[1] || ''));
  const cikti = {};
  for (const ad of sayfalar) {
    if (!yol[ad]) { cikti[ad] = null; continue; }
    const satirlar = new Map();
    let no = 0;
    for (const s of al(yol[ad]).matchAll(SATIR)) {
      no = +(oz(s[1], 'r') || no + 1);
      if (!s[2]) continue;
      const satir = {}; let k = 0, dolu = false;
      for (const h of s[2].matchAll(HUCRE)) {
        const r = oz(h[1], 'r'); k = r ? sayi(r.replace(/\d+/g, '')) : k + 1;
        if (!h[2]) continue;
        const t = oz(h[1], 't'), v = h[2].match(/<v\b[^>]*>([\s\S]*?)<\/v>/);
        let d;
        if (t === 'inlineStr') d = metinler(h[2]);
        else if (!v) continue;
        else if (t === 's') d = ss[+v[1]] ?? '';
        else if (t === 'str') d = cozKac(v[1]);
        else if (t === 'e') d = { hata: v[1] };
        else if (t === 'b') d = v[1] === '1' ? 'Evet' : 'Hayır';
        else d = +v[1];
        if (d === '' || d == null) continue;
        satir[k] = d; dolu = true;
      }
      if (dolu) satirlar.set(no, satir);
    }
    cikti[ad] = satirlar;
  }
  return cikti;
}

const hucre = (ref, stil, d) => {
  const s = stil ? ` s="${stil}"` : '';
  if (d === null || d === undefined || d === '') return `<c r="${ref}"${s}/>`;
  if (typeof d === 'number') return `<c r="${ref}"${s}><v>${d}</v></c>`;
  return `<c r="${ref}"${s} t="inlineStr"><is><t xml:space="preserve">${kac(d)}</t></is></c>`;
};

/** degisiklik: { sayfaAdı: Map(satırNo -> {sütunNo: değer|null}) } */
export function yaz(bytes, degisiklik) {
  const { z, al, wb, yol } = ac(bytes);
  for (const [ad, satirlar] of Object.entries(degisiklik)) {
    if (!yol[ad]) throw new Error(`"${ad}" sayfası bulunamadı.`);
    let xml = al(yol[ad]);
    if (/<sheetData\s*\/>/.test(xml)) xml = xml.replace(/<sheetData\s*\/>/, '<sheetData></sheetData>');
    const b = xml.indexOf('<sheetData'), b1 = xml.indexOf('>', b) + 1, son = xml.indexOf('</sheetData>', b1);
    const liste = []; let no = 0; const stil = {};
    for (const m of xml.slice(b1, son).matchAll(SATIR)) { no = +(oz(m[1], 'r') || no + 1); liste.push({ no, a: m[1], ic: m[2] || '', ham: m[0] }); }
    const yer = new Map(liste.map(s => [s.no, s]));
    const stilBul = (satirNo, k) => {   // hücre yoksa üstteki en yakın hücrenin biçimi
      for (let i = liste.length - 1; i >= 0; i--) {
        const s = liste[i]; if (s.no >= satirNo || s.no < 5) continue;
        const m = s.ic.match(new RegExp(`<c\\b[^>]*?\\sr="${harf(k)}${s.no}"[^>]*?>`)) || s.ic.match(new RegExp(`<c\\b[^>]*?r="${harf(k)}${s.no}"[^>]*?>`));
        const st = m && oz(m[0], 's'); if (st) return st;
      }
      return null;
    };
    for (const [satirNo, kolonlar] of satirlar) {
      let s = yer.get(satirNo);
      if (!s) { s = { no: satirNo, a: ` r="${satirNo}"`, ic: '' }; yer.set(satirNo, s); liste.push(s); }
      const mevcut = new Map(); let k = 0;
      for (const h of s.ic.matchAll(HUCRE)) { const r = oz(h[1], 'r'); k = r ? sayi(r.replace(/\d+/g, '')) : k + 1; mevcut.set(k, { ham: h[0], stil: oz(h[1], 's') }); }
      for (const [kk, d] of Object.entries(kolonlar)) {
        const kn = +kk, st = mevcut.get(kn)?.stil ?? stil[kn] ?? (stil[kn] = stilBul(satirNo, kn));
        mevcut.set(kn, { ham: hucre(harf(kn) + satirNo, st, d), stil: st });
      }
      s.ic = [...mevcut].sort((x, y) => x[0] - y[0]).map(x => x[1].ham).join('');
      s.a = s.a.replace(/\sspans="[^"]*"/, ''); s.ham = `<row${s.a}>${s.ic}</row>`;
    }
    liste.sort((x, y) => x.no - y.no);
    z[yol[ad]] = strToU8(xml.slice(0, b1) + liste.map(s => s.ham).join('') + xml.slice(son));
  }
  // Excel açılışta bütün formülleri yeniden hesaplasın
  let w = wb;
  if (/<calcPr\b/.test(w)) w = w.replace(/<calcPr\b([^>]*?)(\/?)>/, (_, a, k) => `<calcPr${a.replace(/\sfullCalcOnLoad="[^"]*"/, '')} fullCalcOnLoad="1"${k}>`);
  else w = w.replace(/<\/sheets>/, '</sheets>').replace(/(<\/definedNames>|<\/sheets>)(?![\s\S]*<\/definedNames>)/, '$1<calcPr calcId="191029" fullCalcOnLoad="1"/>');
  z['xl/workbook.xml'] = strToU8(w);
  return zipSync(z, { level: 6 });
}

/** Sayfa adlarının sıralı listesi; iki dosyanın düzeni aynı mı diye bakmak için. */
export const sayfaAdlari = bytes => Object.keys(ac(bytes).yol).join('|');
