var __create = Object.create;
var __defProp = Object.defineProperty;
var __getOwnPropDesc = Object.getOwnPropertyDescriptor;
var __getOwnPropNames = Object.getOwnPropertyNames;
var __getProtoOf = Object.getPrototypeOf;
var __hasOwnProp = Object.prototype.hasOwnProperty;
var __copyProps = (to, from, except, desc) => {
  if (from && typeof from === "object" || typeof from === "function") {
    for (let key of __getOwnPropNames(from))
      if (!__hasOwnProp.call(to, key) && key !== except)
        __defProp(to, key, { get: () => from[key], enumerable: !(desc = __getOwnPropDesc(from, key)) || desc.enumerable });
  }
  return to;
};
var __toESM = (mod, isNodeMode, target) => (target = mod != null ? __create(__getProtoOf(mod)) : {}, __copyProps(
  // If the importer is in node compatibility mode or this is not an ESM
  // file that has been converted to a CommonJS file using a Babel-
  // compatible transform (i.e. "__esModule" has not been set), then set
  // "default" to the CommonJS "module.exports" for node compatibility.
  isNodeMode || !mod || !mod.__esModule ? __defProp(target, "default", { value: mod, enumerable: true }) : target,
  mod
));

// src/sunucu.js
var import_node_http = __toESM(require("node:http"));
var import_node_fs = __toESM(require("node:fs"));
var import_node_path = __toESM(require("node:path"));
var import_node_os = __toESM(require("node:os"));
var import_node_crypto2 = __toESM(require("node:crypto"));
var import_node_child_process = require("node:child_process");

// src/kopru.js
var import_node_crypto = __toESM(require("node:crypto"));

// src/sema.json
var sema_default = {
  ilkSatir: 5,
  baslikSatiri: 4,
  sonSatir: 3e3,
  ayarlar: {
    sayfa: "Ayarlar",
    alanlar: [
      ["ad", "Apartman ad\u0131", "metin", "", "Raporlarda ve giri\u015F ekran\u0131nda g\xF6r\xFCn\xFCr."],
      ["adres", "Adres", "metin", "", ""],
      ["yonetici", "Y\xF6netici", "metin", "", "Makbuz ve raporlarda imza yeri. Y\xF6netim devrinde buray\u0131 de\u011Fi\u015Ftirin."],
      ["yoneticiTel", "Y\xF6netici telefonu", "metin", "", ""],
      ["iban", "IBAN", "metin", "", "Sakin ekran\u0131nda ve hat\u0131rlatma mesaj\u0131nda g\xF6r\xFCn\xFCr."],
      ["alici", "Hesap ad\u0131 (al\u0131c\u0131)", "metin", "", ""],
      ["baslangic", "Ba\u015Flang\u0131\xE7 tarihi", "tarih", "", "Defterin a\xE7\u0131ld\u0131\u011F\u0131 ay\u0131n ilk g\xFCn\xFC. Devir tutarlar\u0131 bu tarihe aittir."],
      ["devirNakit", "Devreden nakit kasa", "para", 0, "Ba\u015Flang\u0131\xE7 tarihinde elde olan nakit."],
      ["devirBanka", "Devreden banka bakiyesi", "para", 0, "Ba\u015Flang\u0131\xE7 tarihinde bankadaki para."],
      ["sonOdemeGunu", "Aidat son \xF6deme g\xFCn\xFC", "sayi", 10, "Ay\u0131n ka\xE7\u0131nda? 1 ile 28 aras\u0131."],
      ["gecikmeOrani", "Ayl\u0131k gecikme tazminat\u0131 (%)", "sayi", 5, "KMK m. 20: ayl\u0131k y\xFCzde 5. Kullanm\u0131yorsan\u0131z 0 yaz\u0131n."],
      ["yenidenDegerleme", "Yeniden de\u011Ferleme oran\u0131 (%)", "sayi", 27.83, "2026 y\u0131l\u0131 oran\u0131 (VUK Genel Tebli\u011Fi 599, RG 24.11.2026). Her y\u0131l g\xFCncelleyin."],
      ["projeOnay", "\u0130\u015Fletme projesi onay tarihi", "tarih", "", "Kat malikleri kurulunun onay tarihi."],
      ["sakinGider", "Sakinler giderleri g\xF6rs\xFCn", "secim", "Evet", "Evet / Hay\u0131r", ["Evet", "Hay\u0131r"]],
      ["sakinCizelge", "Sakinler aidat \xE7izelgesini g\xF6rs\xFCn", "secim", "Hay\u0131r", "Hay\u0131r: yaln\u0131z ka\xE7 dairenin \xF6dedi\u011Fi. Maskeli: A*** Y***. A\xE7\u0131k: ad ve daire.", ["Hay\u0131r", "Maskeli", "A\xE7\u0131k"]],
      ["aidatYontemi", "Aidat nas\u0131l belirleniyor", "secim", "Faturalara g\xF6re", "Faturalara g\xF6re: ay\u0131n giderleri dairelere b\xF6l\xFCn\xFCr. Sabit tutar: Daireler sayfas\u0131ndaki ayl\u0131k aidat.", ["Faturalara g\xF6re", "Sabit tutar"]],
      ["aidatHaric", "Aidata kat\u0131lmayan gider kalemleri", "metin", "Y\u0131ll\u0131k \xD6deme, Demirba\u015F, \xC7at\u0131", "Virg\xFClle ay\u0131r\u0131n. Bu kalemler ayl\u0131k aidat hesab\u0131na girmez, kasadan d\xFC\u015Fer."]
    ]
  },
  sayfalar: {
    daireler: { sayfa: "Daireler", ipucu: "Her daire bir sat\u0131r. Blok varsa daireyi A-1, B-3 gibi yaz\u0131n.", kolonlar: [
      ["daire", "Daire", "metin", 9, 1],
      ["malik", "Malik", "metin", 24],
      ["malikTel", "Malik Telefon", "metin", 17],
      ["oturan", "Oturan (kirac\u0131)", "metin", 24],
      ["oturanTel", "Oturan Telefon", "metin", 17],
      ["aidat", "Ayl\u0131k Aidat", "para", 14],
      ["arsa", "Arsa Pay\u0131", "sayi", 11],
      ["devir", "Devreden Bor\xE7", "para", 15],
      ["kod", "Giri\u015F Kodu", "metin", 12]
    ] },
    borclar: { sayfa: "Bor\xE7lar", ipucu: "Herkese bor\xE7 yazmak i\xE7in Daire s\xFCtununa T\xDCM\xDC yaz\u0131n. Tutar daire ba\u015F\u0131nad\u0131r.", kolonlar: [
      ["tarih", "Tarih", "tarih", 13, 1],
      ["daire", "Daire", "metin", 10, 1],
      ["tur", "T\xFCr", "secim", 20, 1, ["Aidat", "Yak\u0131t", "Ek B\xFCt\xE7e", "Demirba\u015F", "Su", "Gecikme Tazminat\u0131", "Di\u011Fer"]],
      ["tutar", "Tutar", "para", 14, 1],
      ["vade", "Son \xD6deme", "tarih", 13],
      ["aciklama", "A\xE7\u0131klama", "metin", 44]
    ] },
    tahsilat: { sayfa: "Tahsilat", ipucu: "Gelen her \xF6deme bir sat\u0131r. K\u0131smi \xF6deme de yaz\u0131labilir; en eski bor\xE7tan d\xFC\u015F\xFCl\xFCr. Mahsup kasay\u0131 etkilemez.", kolonlar: [
      ["tarih", "Tarih", "tarih", 13, 1],
      ["daire", "Daire", "metin", 10, 1],
      ["tutar", "Tutar", "para", 14, 1],
      ["yol", "\xD6deme Yolu", "secim", 13, 1, ["Nakit", "Banka", "Mahsup"]],
      ["makbuz", "Makbuz No", "metin", 14],
      ["aciklama", "A\xE7\u0131klama", "metin", 44]
    ] },
    giderler: { sayfa: "Giderler", ipucu: "Veresiye ald\u0131ysan\u0131z \xD6deme Yolu'na Veresiye yaz\u0131n. \xD6deyince Nakit/Banka yap\u0131p \xD6deme Tarihi'ni girin.", kolonlar: [
      ["tarih", "Tarih", "tarih", 13, 1],
      ["kategori", "Kategori", "secim", 20, 1, ["Bah\xE7e Suyu", "Asans\xF6r Bak\u0131m", "Asans\xF6r Elektrik", "Asans\xF6r Telefon", "Bina Ayd\u0131nlatma", "Temizlik", "Masraf", "Y\u0131ll\u0131k \xD6deme", "Elektrik", "Su", "Do\u011Falgaz / Yak\u0131t", "Asans\xF6r", "Bak\u0131m Onar\u0131m", "Personel", "Sigorta", "Bah\xE7e", "K\u0131rtasiye / Banka", "Demirba\u015F", "Di\u011Fer"]],
      ["firma", "Firma / Ki\u015Fi", "metin", 24],
      ["tutar", "Tutar", "para", 14, 1],
      ["yol", "\xD6deme Yolu", "secim", 13, 1, ["Nakit", "Banka", "Veresiye"]],
      ["vade", "Vade", "tarih", 13],
      ["odeme", "\xD6deme Tarihi", "tarih", 14],
      ["belge", "Belge", "metin", 22],
      ["aciklama", "A\xE7\u0131klama", "metin", 40]
    ] },
    gelirler: { sayfa: "Gelirler", ipucu: "Aidat d\u0131\u015F\u0131ndaki gelirler: kira, faiz, ba\u011F\u0131\u015F gibi.", kolonlar: [
      ["tarih", "Tarih", "tarih", 13, 1],
      ["kaynak", "Kaynak", "metin", 28, 1],
      ["tutar", "Tutar", "para", 14, 1],
      ["yol", "Hesap", "secim", 13, 1, ["Nakit", "Banka"]],
      ["aciklama", "A\xE7\u0131klama", "metin", 44]
    ] },
    transfer: { sayfa: "Transfer", ipucu: "Kasadaki paray\u0131 bankaya yat\u0131rd\u0131\u011F\u0131n\u0131zda veya bankadan \xE7ekti\u011Finizde yaz\u0131n. Gelir ya da gider say\u0131lmaz.", kolonlar: [
      ["tarih", "Tarih", "tarih", 13, 1],
      ["yon", "Y\xF6n", "secim", 18, 1, ["Nakit > Banka", "Banka > Nakit"]],
      ["tutar", "Tutar", "para", 14, 1],
      ["aciklama", "A\xE7\u0131klama", "metin", 44]
    ] },
    sayim: { sayfa: "Kasa Say\u0131m\u0131", ipucu: "Ay sonunda elinizdeki paray\u0131 say\u0131p yaz\u0131n. Fark s\xFCtunu hatan\u0131n hangi ayda ba\u015Flad\u0131\u011F\u0131n\u0131 g\xF6sterir.", kolonlar: [
      ["ay", "Ay (o aydan bir tarih)", "tarih", 22, 1],
      ["nakit", "Say\u0131lan Nakit", "para", 16],
      ["banka", "Banka Bakiyesi", "para", 16],
      ["not", "Not", "metin", 36]
    ] },
    butce: { sayfa: "B\xFCt\xE7e", ipucu: "\u0130\u015Fletme projesi: kategori ba\u015F\u0131na y\u0131ll\u0131k tahmini gider. Kategori adlar\u0131 Giderler ile ayn\u0131 olmal\u0131.", kolonlar: [
      ["yil", "Y\u0131l", "sayi", 9, 1],
      ["kategori", "Kategori", "metin", 22, 1],
      ["tutar", "Y\u0131ll\u0131k B\xFCt\xE7e", "para", 16, 1],
      ["onceki", "\xD6nceki Y\u0131l", "para", 16],
      ["aciklama", "A\xE7\u0131klama", "metin", 36]
    ] },
    duyurular: { sayfa: "Duyurular", ipucu: "Sakinler bu metinleri uygulamada g\xF6r\xFCr.", kolonlar: [
      ["tarih", "Tarih", "tarih", 13, 1],
      ["baslik", "Ba\u015Fl\u0131k", "metin", 34, 1],
      ["metin", "Metin", "metin", 80],
      ["onemli", "\xD6nemli", "secim", 10, 0, ["Evet", "Hay\u0131r"]]
    ] },
    talepler: { sayfa: "Talepler", ipucu: "Sakinlerin uygulamadan g\xF6nderdi\u011Fi ar\u0131za ve istekler buraya d\xFC\u015Fer.", kolonlar: [
      ["tarih", "Tarih", "tarih", 13, 1],
      ["daire", "Daire", "metin", 10],
      ["konu", "Konu", "metin", 30, 1],
      ["aciklama", "A\xE7\u0131klama", "metin", 54],
      ["durum", "Durum", "secim", 13, 0, ["Yeni", "\u0130\u015Flemde", "\xC7\xF6z\xFCld\xFC"]],
      ["yanit", "Yan\u0131t", "metin", 44]
    ] },
    bakim: { sayfa: "Bak\u0131m", ipucu: "Asans\xF6r bak\u0131m\u0131, sigorta, yang\u0131n t\xFCp\xFC gibi tekrarlayan i\u015Fler. Sonraki tarih kendili\u011Finden hesaplan\u0131r.", kolonlar: [
      ["is", "\u0130\u015F", "metin", 30, 1],
      ["son", "Son Yap\u0131lan", "tarih", 14],
      ["periyot", "Ka\xE7 Ayda Bir", "sayi", 13],
      ["firma", "Firma", "metin", 24],
      ["tel", "Telefon", "metin", 17],
      ["not", "Not", "metin", 36]
    ] }
  }
};

// node_modules/fflate/esm/index.mjs
var import_module = require("module");
var require2 = (0, import_module.createRequire)("/");
var _a;
var Worker;
var isMarkedAsUntransferable;
try {
  _a = require2("worker_threads"), Worker = _a.Worker, isMarkedAsUntransferable = _a.isMarkedAsUntransferable;
} catch (e) {
}
var u8 = Uint8Array;
var u16 = Uint16Array;
var i32 = Int32Array;
var fleb = new u8([
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  1,
  1,
  1,
  1,
  2,
  2,
  2,
  2,
  3,
  3,
  3,
  3,
  4,
  4,
  4,
  4,
  5,
  5,
  5,
  5,
  0,
  /* unused */
  0,
  0,
  /* impossible */
  0
]);
var fdeb = new u8([
  0,
  0,
  0,
  0,
  1,
  1,
  2,
  2,
  3,
  3,
  4,
  4,
  5,
  5,
  6,
  6,
  7,
  7,
  8,
  8,
  9,
  9,
  10,
  10,
  11,
  11,
  12,
  12,
  13,
  13,
  /* unused */
  0,
  0
]);
var clim = new u8([16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]);
var freb = function(eb, start) {
  var b = new u16(31);
  for (var i2 = 0; i2 < 31; ++i2) {
    b[i2] = start += 1 << eb[i2 - 1];
  }
  var r = new i32(b[30]);
  for (var i2 = 1; i2 < 30; ++i2) {
    for (var j = b[i2]; j < b[i2 + 1]; ++j) {
      r[j] = j - b[i2] << 5 | i2;
    }
  }
  return { b, r };
};
var _a = freb(fleb, 2);
var fl = _a.b;
var revfl = _a.r;
fl[28] = 258, revfl[258] = 28;
var _b = freb(fdeb, 0);
var fd = _b.b;
var revfd = _b.r;
var rev = new u16(32768);
for (i = 0; i < 32768; ++i) {
  x = (i & 43690) >> 1 | (i & 21845) << 1;
  x = (x & 52428) >> 2 | (x & 13107) << 2;
  x = (x & 61680) >> 4 | (x & 3855) << 4;
  rev[i] = ((x & 65280) >> 8 | (x & 255) << 8) >> 1;
}
var x;
var i;
var hMap = (function(cd, mb, r) {
  var s = cd.length;
  var i2 = 0;
  var l = new u16(mb);
  for (; i2 < s; ++i2) {
    if (cd[i2])
      ++l[cd[i2] - 1];
  }
  var le = new u16(mb);
  for (i2 = 1; i2 < mb; ++i2) {
    le[i2] = le[i2 - 1] + l[i2 - 1] << 1;
  }
  var co;
  if (r) {
    co = new u16(1 << mb);
    var rvb = 15 - mb;
    for (i2 = 0; i2 < s; ++i2) {
      if (cd[i2]) {
        var sv = i2 << 4 | cd[i2];
        var r_1 = mb - cd[i2];
        var v = le[cd[i2] - 1]++ << r_1;
        for (var m = v | (1 << r_1) - 1; v <= m; ++v) {
          co[rev[v] >> rvb] = sv;
        }
      }
    }
  } else {
    co = new u16(s);
    for (i2 = 0; i2 < s; ++i2) {
      if (cd[i2]) {
        co[i2] = rev[le[cd[i2] - 1]++] >> 15 - cd[i2];
      }
    }
  }
  return co;
});
var flt = new u8(288);
for (i = 0; i < 144; ++i)
  flt[i] = 8;
var i;
for (i = 144; i < 256; ++i)
  flt[i] = 9;
var i;
for (i = 256; i < 280; ++i)
  flt[i] = 7;
var i;
for (i = 280; i < 288; ++i)
  flt[i] = 8;
var i;
var fdt = new u8(32);
for (i = 0; i < 32; ++i)
  fdt[i] = 5;
var i;
var flm = /* @__PURE__ */ hMap(flt, 9, 0);
var flrm = /* @__PURE__ */ hMap(flt, 9, 1);
var fdm = /* @__PURE__ */ hMap(fdt, 5, 0);
var fdrm = /* @__PURE__ */ hMap(fdt, 5, 1);
var max = function(a) {
  var m = a[0];
  for (var i2 = 1; i2 < a.length; ++i2) {
    if (a[i2] > m)
      m = a[i2];
  }
  return m;
};
var bits = function(d, p, m) {
  var o = p / 8 | 0;
  return (d[o] | d[o + 1] << 8) >> (p & 7) & m;
};
var bits16 = function(d, p) {
  var o = p / 8 | 0;
  return (d[o] | d[o + 1] << 8 | d[o + 2] << 16) >> (p & 7);
};
var shft = function(p) {
  return (p + 7) / 8 | 0;
};
var slc = function(v, s, e) {
  if (s == null || s < 0)
    s = 0;
  if (e == null || e > v.length)
    e = v.length;
  return new u8(v.subarray(s, e));
};
var ec = [
  "unexpected EOF",
  "invalid block type",
  "invalid length/literal",
  "invalid distance",
  "stream finished",
  "no stream handler",
  ,
  // determined by compression function
  "no callback",
  "invalid UTF-8 data",
  "invalid extra field",
  "date not in range 1980-2099",
  "filename too long",
  "stream finishing",
  "invalid zip data",
  // determined by unknown compression method
  "comment too long"
];
var err = function(ind, msg, nt) {
  var e = new Error(msg || ec[ind]);
  e.code = ind;
  if (Error.captureStackTrace)
    Error.captureStackTrace(e, err);
  if (!nt)
    throw e;
  return e;
};
var inflt = function(dat, st, buf, dict) {
  var sl = dat.length, dl = dict ? dict.length : 0, tbts = sl * 8;
  var noBuf = !buf, fst = st.i;
  var resize = noBuf || fst != 2;
  var final = st.f || 0, pos = st.p || 0, bt = st.b || 0, lm = st.l, dm = st.d, lbt = st.m, dbt = st.n;
  if (!sl || final && !lm)
    return noBuf ? new u8(0) : buf.subarray(0, st.b || 0);
  if (noBuf)
    buf = new u8(sl * 3);
  var cbuf = function(l2) {
    var bl = buf.length;
    if (l2 > bl) {
      var nbuf = new u8(Math.max(bl * 2, l2));
      nbuf.set(buf);
      buf = nbuf;
    }
  };
  do {
    if (!lm) {
      final = bits(dat, pos, 1);
      var type = bits(dat, pos + 1, 3);
      pos += 3;
      if (!type) {
        var s = shft(pos) + 4, l = dat[s - 4] | dat[s - 3] << 8, t = s + l;
        if (t > sl) {
          if (fst)
            err(0);
          break;
        }
        if (resize)
          cbuf(bt + l);
        buf.set(dat.subarray(s, Math.min(t, s + buf.length - bt)), bt);
        st.b = bt += l, st.p = pos = t * 8, st.f = final;
        continue;
      } else if (type == 1)
        lm = flrm, dm = fdrm, lbt = 9, dbt = 5;
      else if (type == 2) {
        var hLit = bits(dat, pos, 31) + 257, hcLen = bits(dat, pos + 10, 15) + 4;
        var tl = hLit + bits(dat, pos + 5, 31) + 1;
        pos += 14;
        var ldt = new u8(tl);
        var clt = new u8(19);
        for (var i2 = 0; i2 < hcLen; ++i2) {
          clt[clim[i2]] = bits(dat, pos + i2 * 3, 7);
        }
        pos += hcLen * 3;
        var clb = max(clt), clbmsk = (1 << clb) - 1;
        var clm = hMap(clt, clb, 1);
        for (var i2 = 0; i2 < tl; ) {
          var r = clm[bits(dat, pos, clbmsk)];
          pos += r & 15;
          var s = r >> 4;
          if (s < 16) {
            ldt[i2++] = s;
          } else {
            var c = 0, n = 0;
            if (s == 16)
              n = 3 + bits(dat, pos, 3), pos += 2, c = ldt[i2 - 1];
            else if (s == 17)
              n = 3 + bits(dat, pos, 7), pos += 3;
            else if (s == 18)
              n = 11 + bits(dat, pos, 127), pos += 7;
            while (n--)
              ldt[i2++] = c;
          }
        }
        var lt = ldt.subarray(0, hLit), dt = ldt.subarray(hLit);
        lbt = max(lt);
        dbt = max(dt);
        lm = hMap(lt, lbt, 1);
        dm = hMap(dt, dbt, 1);
      } else
        err(1);
      if (pos > tbts) {
        if (fst)
          err(0);
        break;
      }
    }
    if (resize)
      cbuf(bt + 131072);
    var lms = (1 << lbt) - 1, dms = (1 << dbt) - 1;
    var lpos = pos;
    for (; ; lpos = pos) {
      var c = lm[bits16(dat, pos) & lms], sym = c >> 4;
      pos += c & 15;
      if (pos > tbts) {
        if (fst)
          err(0);
        break;
      }
      if (!c)
        err(2);
      if (sym < 256)
        buf[bt++] = sym;
      else if (sym == 256) {
        lpos = pos, lm = null;
        break;
      } else {
        var add = sym - 254;
        if (sym > 264) {
          var i2 = sym - 257, b = fleb[i2];
          add = bits(dat, pos, (1 << b) - 1) + fl[i2];
          pos += b;
        }
        var d = dm[bits16(dat, pos) & dms], dsym = d >> 4;
        if (!d)
          err(3);
        pos += d & 15;
        var dt = fd[dsym];
        if (dsym > 3) {
          var b = fdeb[dsym];
          dt += bits16(dat, pos) & (1 << b) - 1, pos += b;
        }
        if (pos > tbts) {
          if (fst)
            err(0);
          break;
        }
        if (resize)
          cbuf(bt + 131072);
        var end = bt + add;
        if (bt < dt) {
          var shift = dl - dt, dend = Math.min(dt, end);
          if (shift + bt < 0)
            err(3);
          for (; bt < dend; ++bt)
            buf[bt] = dict[shift + bt];
        }
        for (; bt < end; ++bt)
          buf[bt] = buf[bt - dt];
      }
    }
    st.l = lm, st.p = lpos, st.b = bt, st.f = final;
    if (lm)
      final = 1, st.m = lbt, st.d = dm, st.n = dbt;
  } while (!final && (resize || bt < buf.length));
  return bt != buf.length && noBuf ? slc(buf, 0, bt) : buf.subarray(0, bt);
};
var wbits = function(d, p, v) {
  v <<= p & 7;
  var o = p / 8 | 0;
  d[o] |= v;
  d[o + 1] |= v >> 8;
};
var wbits16 = function(d, p, v) {
  v <<= p & 7;
  var o = p / 8 | 0;
  d[o] |= v;
  d[o + 1] |= v >> 8;
  d[o + 2] |= v >> 16;
};
var hTree = function(d, mb) {
  var t = [];
  for (var i2 = 0; i2 < d.length; ++i2) {
    if (d[i2])
      t.push({ s: i2, f: d[i2] });
  }
  var s = t.length;
  var t2 = t.slice();
  if (s <= 1) {
    var c = s && t[0].s;
    var v = new u8(c + 1);
    v[c] = 1;
    return { t: v, l: 1 };
  }
  t.sort(function(a, b) {
    return a.f - b.f;
  });
  t.push({ s: -1, f: 25001 });
  var l = t[0], r = t[1], i0 = 0, i1 = 1, i22 = 2;
  t[0] = { s: -1, f: l.f + r.f, l, r };
  while (i1 != s - 1) {
    l = t[t[i0].f < t[i22].f ? i0++ : i22++];
    r = t[i0 != i1 && t[i0].f < t[i22].f ? i0++ : i22++];
    t[i1++] = { s: -1, f: l.f + r.f, l, r };
  }
  var maxSym = t2[0].s;
  for (var i2 = 1; i2 < s; ++i2) {
    if (t2[i2].s > maxSym)
      maxSym = t2[i2].s;
  }
  var tr = new u16(maxSym + 1);
  var mbt = ln(t[i1 - 1], tr, 0);
  if (mbt > mb) {
    var i2 = 0, dt = 0;
    var lft = mbt - mb, cst = 1 << lft;
    t2.sort(function(a, b) {
      return tr[b.s] - tr[a.s] || a.f - b.f;
    });
    for (; i2 < s; ++i2) {
      var i2_1 = t2[i2].s;
      if (tr[i2_1] > mb) {
        dt += cst - (1 << mbt - tr[i2_1]);
        tr[i2_1] = mb;
      } else
        break;
    }
    dt >>= lft;
    while (dt > 0) {
      var i2_2 = t2[i2].s;
      if (tr[i2_2] < mb)
        dt -= 1 << mb - tr[i2_2]++ - 1;
      else
        ++i2;
    }
    for (; i2 >= 0 && dt; --i2) {
      var i2_3 = t2[i2].s;
      if (tr[i2_3] == mb) {
        --tr[i2_3];
        ++dt;
      }
    }
    mbt = mb;
  }
  return { t: new u8(tr), l: mbt };
};
var ln = function(n, l, d) {
  return n.s == -1 ? Math.max(ln(n.l, l, d + 1), ln(n.r, l, d + 1)) : l[n.s] = d;
};
var lc = function(c) {
  var s = c.length;
  while (s && !c[--s])
    ;
  var cl = new u16(++s);
  var cli = 0, cln = c[0], cls = 1;
  var w = function(v) {
    cl[cli++] = v;
  };
  for (var i2 = 1; i2 <= s; ++i2) {
    if (c[i2] == cln && i2 != s)
      ++cls;
    else {
      if (!cln && cls > 2) {
        for (; cls > 138; cls -= 138)
          w(32754);
        if (cls > 2) {
          w(cls > 10 ? cls - 11 << 5 | 28690 : cls - 3 << 5 | 12305);
          cls = 0;
        }
      } else if (cls > 3) {
        w(cln), --cls;
        for (; cls > 6; cls -= 6)
          w(8304);
        if (cls > 2)
          w(cls - 3 << 5 | 8208), cls = 0;
      }
      while (cls--)
        w(cln);
      cls = 1;
      cln = c[i2];
    }
  }
  return { c: cl.subarray(0, cli), n: s };
};
var clen = function(cf, cl) {
  var l = 0;
  for (var i2 = 0; i2 < cl.length; ++i2)
    l += cf[i2] * cl[i2];
  return l;
};
var wfblk = function(out, pos, dat) {
  var s = dat.length;
  var o = shft(pos + 2);
  out[o] = s;
  out[o + 1] = s >> 8;
  out[o + 2] = out[o] ^ 255;
  out[o + 3] = out[o + 1] ^ 255;
  for (var i2 = 0; i2 < s; ++i2)
    out[o + i2 + 4] = dat[i2];
  return (o + 4 + s) * 8;
};
var wblk = function(dat, out, final, syms, lf, df, eb, li, bs, bl, p) {
  wbits(out, p++, final);
  ++lf[256];
  var _a2 = hTree(lf, 15), dlt = _a2.t, mlb = _a2.l;
  var _b2 = hTree(df, 15), ddt = _b2.t, mdb = _b2.l;
  var _c = lc(dlt), lclt = _c.c, nlc = _c.n;
  var _d = lc(ddt), lcdt = _d.c, ndc = _d.n;
  var lcfreq = new u16(19);
  for (var i2 = 0; i2 < lclt.length; ++i2)
    ++lcfreq[lclt[i2] & 31];
  for (var i2 = 0; i2 < lcdt.length; ++i2)
    ++lcfreq[lcdt[i2] & 31];
  var _e = hTree(lcfreq, 7), lct = _e.t, mlcb = _e.l;
  var nlcc = 19;
  for (; nlcc > 4 && !lct[clim[nlcc - 1]]; --nlcc)
    ;
  var flen = bl + 5 << 3;
  var ftlen = clen(lf, flt) + clen(df, fdt) + eb;
  var dtlen = clen(lf, dlt) + clen(df, ddt) + eb + 14 + 3 * nlcc + clen(lcfreq, lct) + 2 * lcfreq[16] + 3 * lcfreq[17] + 7 * lcfreq[18];
  if (bs >= 0 && flen <= ftlen && flen <= dtlen)
    return wfblk(out, p, dat.subarray(bs, bs + bl));
  var lm, ll, dm, dl;
  wbits(out, p, 1 + (dtlen < ftlen)), p += 2;
  if (dtlen < ftlen) {
    lm = hMap(dlt, mlb, 0), ll = dlt, dm = hMap(ddt, mdb, 0), dl = ddt;
    var llm = hMap(lct, mlcb, 0);
    wbits(out, p, nlc - 257);
    wbits(out, p + 5, ndc - 1);
    wbits(out, p + 10, nlcc - 4);
    p += 14;
    for (var i2 = 0; i2 < nlcc; ++i2)
      wbits(out, p + 3 * i2, lct[clim[i2]]);
    p += 3 * nlcc;
    var lcts = [lclt, lcdt];
    for (var it = 0; it < 2; ++it) {
      var clct = lcts[it];
      for (var i2 = 0; i2 < clct.length; ++i2) {
        var len = clct[i2] & 31;
        wbits(out, p, llm[len]), p += lct[len];
        if (len > 15)
          wbits(out, p, clct[i2] >> 5 & 127), p += clct[i2] >> 12;
      }
    }
  } else {
    lm = flm, ll = flt, dm = fdm, dl = fdt;
  }
  for (var i2 = 0; i2 < li; ++i2) {
    var sym = syms[i2];
    if (sym > 255) {
      var len = sym >> 18 & 31;
      wbits16(out, p, lm[len + 257]), p += ll[len + 257];
      if (len > 7)
        wbits(out, p, sym >> 23 & 31), p += fleb[len];
      var dst = sym & 31;
      wbits16(out, p, dm[dst]), p += dl[dst];
      if (dst > 3)
        wbits16(out, p, sym >> 5 & 8191), p += fdeb[dst];
    } else {
      wbits16(out, p, lm[sym]), p += ll[sym];
    }
  }
  wbits16(out, p, lm[256]);
  return p + ll[256];
};
var deo = /* @__PURE__ */ new i32([65540, 131080, 131088, 131104, 262176, 1048704, 1048832, 2114560, 2117632]);
var et = /* @__PURE__ */ new u8(0);
var dflt = function(dat, lvl, plvl, pre, post, st) {
  var s = st.z == null ? dat.length : st.z;
  var o = new u8(pre + s + 5 * (1 + Math.ceil(s / 7e3)) + post);
  var w = o.subarray(pre, o.length - post);
  var lst = st.l;
  var pos = (st.r || 0) & 7, wi = st.w || 0;
  if (lvl) {
    if (pos)
      w[0] = st.r >> 3;
    var opt = deo[lvl - 1];
    var n = opt >> 13, c = opt & 8191;
    var msk_1 = (1 << plvl) - 1;
    var prev = st.p || new u16(32768), head = st.h || new u16(msk_1 + 1);
    var bs1_1 = Math.ceil(plvl / 3), bs2_1 = 2 * bs1_1;
    var hsh = function(i3) {
      return (dat[i3] ^ dat[i3 + 1] << bs1_1 ^ dat[i3 + 2] << bs2_1) & msk_1;
    };
    var syms = new i32(25e3);
    var lf = new u16(288), df = new u16(32);
    var lc_1 = 0, eb = 0, i2 = st.i || 0, li = 0, bs = wi;
    for (; i2 + 2 < s; ++i2) {
      var hv = hsh(i2);
      var imod = i2 & 32767, pimod = head[hv];
      prev[imod] = pimod;
      head[hv] = imod;
      if (wi <= i2) {
        var rem = s - i2;
        if ((lc_1 > 7e3 || li > 24576) && (rem > 423 || !lst)) {
          pos = wblk(dat, w, 0, syms, lf, df, eb, li, bs, i2 - bs, pos);
          li = lc_1 = eb = 0, bs = i2;
          for (var j = 0; j < 286; ++j)
            lf[j] = 0;
          for (var j = 0; j < 30; ++j)
            df[j] = 0;
        }
        var l = 2, d = 0, ch_1 = c, dif = imod - pimod & 32767;
        if (rem > 2 && hv == hsh(i2 - dif)) {
          var maxn = Math.min(n, rem) - 1;
          var maxd = Math.min(32767, i2);
          var ml = Math.min(258, rem);
          while (dif <= maxd && --ch_1 && imod != pimod) {
            if (dat[i2 + l] == dat[i2 + l - dif]) {
              var nl = 0;
              for (; nl < ml && dat[i2 + nl] == dat[i2 + nl - dif]; ++nl)
                ;
              if (nl > l) {
                l = nl, d = dif;
                if (nl > maxn)
                  break;
                var mmd = Math.min(dif, nl - 2);
                var md = 0;
                for (var j = 0; j < mmd; ++j) {
                  var ti = i2 - dif + j & 32767;
                  var pti = prev[ti];
                  var cd = ti - pti & 32767;
                  if (cd > md)
                    md = cd, pimod = ti;
                }
              }
            }
            imod = pimod, pimod = prev[imod];
            dif += imod - pimod & 32767;
          }
        }
        if (d) {
          syms[li++] = 268435456 | revfl[l] << 18 | revfd[d];
          var lin = revfl[l] & 31, din = revfd[d] & 31;
          eb += fleb[lin] + fdeb[din];
          ++lf[257 + lin];
          ++df[din];
          wi = i2 + l;
          ++lc_1;
        } else {
          syms[li++] = dat[i2];
          ++lf[dat[i2]];
        }
      }
    }
    for (i2 = Math.max(i2, wi); i2 < s; ++i2) {
      syms[li++] = dat[i2];
      ++lf[dat[i2]];
    }
    pos = wblk(dat, w, lst, syms, lf, df, eb, li, bs, i2 - bs, pos);
    if (!lst) {
      st.r = pos & 7 | w[pos / 8 | 0] << 3;
      pos -= 7;
      st.h = head, st.p = prev, st.i = i2;
    }
  } else {
    var z = Math.max(s, wi + lst);
    for (var i2 = wi; i2 < z; i2 += 65535) {
      var e = i2 + 65535;
      if (e >= s) {
        w[pos / 8 | 0] = lst;
        e = s;
      }
      pos = wfblk(w, pos + 1, dat.subarray(i2, e));
    }
    st.i = s;
  }
  return slc(o, 0, pre + shft(pos) + post);
};
var crct = /* @__PURE__ */ (function() {
  var t = new Int32Array(256);
  for (var i2 = 0; i2 < 256; ++i2) {
    var c = i2, k = 9;
    while (--k)
      c = (c & 1 && -306674912) ^ c >>> 1;
    t[i2] = c;
  }
  return t;
})();
var crc = function() {
  var c = -1;
  return {
    p: function(d) {
      var cr = c;
      for (var i2 = 0; i2 < d.length; ++i2)
        cr = crct[cr & 255 ^ d[i2]] ^ cr >>> 8;
      c = cr;
    },
    d: function() {
      return ~c;
    }
  };
};
var dopt = function(dat, opt, pre, post, st) {
  if (!st) {
    st = { l: 1 };
    if (opt.dictionary) {
      var dict = opt.dictionary.subarray(-32768);
      var newDat = new u8(dict.length + dat.length);
      newDat.set(dict);
      newDat.set(dat, dict.length);
      dat = newDat;
      st.w = dict.length;
    }
  }
  return dflt(dat, opt.level == null ? 6 : opt.level, opt.mem == null ? st.l ? Math.ceil(Math.max(8, Math.min(13, Math.log(dat.length))) * 1.5) : 20 : 12 + opt.mem, pre, post, st);
};
var mrg = function(a, b) {
  var o = {};
  for (var k in a)
    o[k] = a[k];
  for (var k in b)
    o[k] = b[k];
  return o;
};
var b2 = function(d, b) {
  return d[b] | d[b + 1] << 8;
};
var b4 = function(d, b) {
  return (d[b] | d[b + 1] << 8 | d[b + 2] << 16 | d[b + 3] << 24) >>> 0;
};
var b8 = function(d, b) {
  return b4(d, b) + b4(d, b + 4) * 4294967296;
};
var wbytes = function(d, b, v) {
  for (; v; ++b)
    d[b] = v, v >>>= 8;
};
var wbytes8 = function(d, b, v) {
  for (; v; ++b)
    v -= d[b] = v % 256, v /= 256;
};
function deflateSync(data, opts) {
  return dopt(data, opts || {}, 0, 0);
}
function inflateSync(data, opts) {
  return inflt(data, { i: 2 }, opts && opts.out, opts && opts.dictionary);
}
var fltn = function(d, p, t, o) {
  for (var k in d) {
    var val = d[k], n = p + k, op = o;
    if (Array.isArray(val))
      op = mrg(o, val[1]), val = val[0];
    if (ArrayBuffer.isView(val))
      t[n] = [val, op];
    else {
      t[n += "/"] = [new u8(0), op];
      fltn(val, n, t, o);
    }
  }
};
var te = typeof TextEncoder != "undefined" && /* @__PURE__ */ new TextEncoder();
var td = typeof TextDecoder != "undefined" && /* @__PURE__ */ new TextDecoder();
var tds = 0;
try {
  td.decode(et, { stream: true });
  tds = 1;
} catch (e) {
}
var dutf8 = function(d) {
  for (var r = "", i2 = 0; ; ) {
    var c = d[i2++];
    var eb = (c > 127) + (c > 223) + (c > 239);
    if (i2 + eb > d.length)
      return { s: r, r: slc(d, i2 - 1) };
    if (!eb)
      r += String.fromCharCode(c);
    else if (eb == 3) {
      c = ((c & 15) << 18 | (d[i2++] & 63) << 12 | (d[i2++] & 63) << 6 | d[i2++] & 63) - 65536, r += String.fromCharCode(55296 | c >> 10, 56320 | c & 1023);
    } else if (eb & 1)
      r += String.fromCharCode((c & 31) << 6 | d[i2++] & 63);
    else
      r += String.fromCharCode((c & 15) << 12 | (d[i2++] & 63) << 6 | d[i2++] & 63);
  }
};
function strToU8(str, latin1) {
  if (latin1) {
    var ar_1 = new u8(str.length);
    for (var i2 = 0; i2 < str.length; ++i2)
      ar_1[i2] = str.charCodeAt(i2);
    return ar_1;
  }
  if (te)
    return te.encode(str);
  var l = str.length;
  var ar = new u8(str.length + (str.length >> 1));
  var ai = 0;
  var w = function(v) {
    ar[ai++] = v;
  };
  for (var i2 = 0; i2 < l; ++i2) {
    if (ai + 5 > ar.length) {
      var n = new u8(ai + 8 + (l - i2 << 1));
      n.set(ar);
      ar = n;
    }
    var c = str.charCodeAt(i2);
    if (c < 128 || latin1)
      w(c);
    else if (c < 2048)
      w(192 | c >> 6), w(128 | c & 63);
    else if (c > 55295 && c < 57344)
      c = 65536 + ((c & 1023) << 10) | str.charCodeAt(++i2) & 1023, w(240 | c >> 18), w(128 | c >> 12 & 63), w(128 | c >> 6 & 63), w(128 | c & 63);
    else
      w(224 | c >> 12), w(128 | c >> 6 & 63), w(128 | c & 63);
  }
  return slc(ar, 0, ai);
}
function strFromU8(dat, latin1) {
  if (latin1) {
    var r = "";
    for (var i2 = 0; i2 < dat.length; i2 += 16384)
      r += String.fromCharCode.apply(null, dat.subarray(i2, i2 + 16384));
    return r;
  } else if (td) {
    return td.decode(dat);
  } else {
    var _a2 = dutf8(dat), s = _a2.s, r = _a2.r;
    if (r.length)
      err(8);
    return s;
  }
}
var slzh = function(d, b) {
  return b + 30 + b2(d, b + 26) + b2(d, b + 28);
};
var dzs = function(d, u, c) {
  return u ? strFromU8(d) : c ? c(d) : strFromU8(d, true);
};
var rzd = function(e) {
  return new Date((e >> 25) + 1980, (e >> 21 & 15) - 1, e >> 16 & 31, e >> 11 & 31, e >> 5 & 63, (e & 31) << 1);
};
var zh = function(d, b, c) {
  var fnl = b2(d, b + 28), efl = b2(d, b + 30), fn = dzs(d.subarray(b + 46, b + 46 + fnl), b2(d, b + 8) & 2048, c), es = b + 46 + fnl;
  var _a2 = z64hs(d, es, efl, b4(d, b + 20), b4(d, b + 24), b4(d, b + 42)), sc = _a2[0], su = _a2[1], off = _a2[2];
  return [b2(d, b + 10), rzd(b4(d, b + 12)), sc, su, fn, es + efl + b2(d, b + 32), b4(d, b + 38), off];
};
var z64hs = function(d, b, l, sc, su, off) {
  var nsc = sc == 4294967295, nsu = su == 4294967295, noff = off == 4294967295, e = b + l;
  var nf = nsc + nsu + noff;
  if (nf) {
    for (; b + 4 < e; b += 4 + b2(d, b + 2)) {
      if (b2(d, b) == 1) {
        return [
          nsc ? b8(d, b + 4 + 8 * nsu) : sc,
          nsu ? b8(d, b + 4) : su,
          noff ? b8(d, b + 4 + 8 * (nsu + nsc)) : off,
          1
        ];
      }
    }
  }
  return [sc, su, off, 0];
};
var exfl = function(ex) {
  var le = 0;
  if (ex) {
    for (var k in ex) {
      var l = ex[k].length;
      le += l + 4;
    }
  }
  if (le > 65535)
    err(9);
  return le;
};
var z64es = function(su, sc, lh) {
  return Math.max(su, sc, lh) > 4294967295 ? lh < 0 ? 20 : 28 : 0;
};
var wzh = function(d, b, f, fn, u, c, ce, co) {
  var fl2 = fn.length, col = co && co.length;
  var ex = f.extra, su = f.size;
  if (ex && ex[1])
    err(9);
  wbytes(d, b, ce >= 0 ? 33639248 : 67324752), b += 4;
  if (ce >= 0)
    d[b++] = 20, d[b++] = f.os;
  d[b] = 20, b += 2;
  d[b++] = f.flag << 1 | (c < 0 && 8), d[b++] = u && 8;
  d[b++] = f.compression, d[b++] = f.compression >> 8;
  var dt = new Date(f.mtime == null ? Date.now() : f.mtime), y = dt.getFullYear() - 1980;
  if (y < 0 || y > 119)
    err(10);
  wbytes(d, b, y << 25 | dt.getMonth() + 1 << 21 | dt.getDate() << 16 | dt.getHours() << 11 | dt.getMinutes() << 5 | dt.getSeconds() >> 1), b += 4;
  if (c >= 0) {
    var z64s = z64es(su, c, ce);
    if (z64s) {
      var z64e = new u8(z64s - 4);
      ex = mrg(ex || {}, { 1: z64e });
      wbytes8(z64e, 0, su);
      wbytes8(z64e, 8, c);
      if (ce >= 0) {
        wbytes8(z64e, 16, ce);
        ce = 4294967295;
      }
      su = c = 4294967295;
    }
    wbytes(d, b, f.crc);
    wbytes(d, b + 4, c);
    wbytes(d, b + 8, su);
  }
  wbytes(d, b + 12, fl2);
  wbytes(d, b + 14, exfl(ex)), b += 16;
  if (ce >= 0) {
    wbytes(d, b, col);
    wbytes(d, b + 6, f.attrs);
    wbytes(d, b + 10, ce), b += 14;
  }
  d.set(fn, b);
  b += fl2;
  for (var k in ex) {
    var exf = ex[k], l = exf.length;
    wbytes(d, b, +k);
    wbytes(d, b + 2, l);
    d.set(exf, b + 4), b += 4 + l;
  }
  if (col)
    d.set(co, b), b += col;
  return b;
};
var zfl = function(c, e) {
  return c > 65535 || e > 4294967295 ? 98 : 22;
};
var wzf = function(o, b, p, c, d, e) {
  if (c > 65535 || e > 4294967295) {
    wbytes(o, b, 101075792);
    o[b + 4] = 44;
    o[b + 12] = o[b + 14] = 45;
    wbytes8(o, b + 24, c);
    wbytes8(o, b + 32, c);
    wbytes8(o, b + 40, d);
    wbytes8(o, b + 48, e);
    wbytes(o, b + 56, 117853008);
    wbytes8(o, b + 64, b + p);
    o[b + 72] = 1;
    c = 65535, d = e = 4294967295, b += 76;
  }
  wbytes(o, b, 101010256);
  wbytes(o, b + 8, c);
  wbytes(o, b + 10, c);
  wbytes(o, b + 12, d);
  wbytes(o, b + 16, e);
};
function zipSync(data, opts) {
  if (!opts)
    opts = {};
  var r = /* @__PURE__ */ Object.create(null);
  var files = [];
  fltn(data, "", r, opts);
  var o = 0;
  var tot = 0;
  for (var fn in r) {
    var _a2 = r[fn], file = _a2[0], p = _a2[1];
    var compression = p.level == 0 ? 0 : 8;
    var f = strToU8(fn), s = f.length;
    var com = p.comment, m = com && strToU8(com), ms = m ? m.length : 0;
    var exl = exfl(p.extra);
    if (s > 65535)
      err(11);
    if (ms > 65535)
      err(15);
    var d = compression ? deflateSync(file, p) : file, l = d.length;
    var c = crc();
    c.p(file);
    files.push(mrg(p, {
      size: file.length,
      crc: c.d(),
      c: d,
      f,
      m,
      u: s != fn.length || m && com.length != ms,
      o,
      compression
    }));
    var linc = 30 + s + exl + z64es(file.length, l, -1) + l;
    tot += linc + 46 + s + exl + z64es(file.length, l, o) + ms;
    o += linc;
  }
  var out = new u8(tot + zfl(files.length, o)), oe = o, cdl = tot - o;
  for (var i2 = 0; i2 < files.length; ++i2) {
    var f = files[i2];
    out.set(f.c, wzh(out, f.o, f, f.f, f.u, f.c.length, -1));
    o = wzh(out, o, f, f.f, f.u, f.c.length, f.o, f.m);
  }
  wzf(out, o, 0, files.length, cdl, oe);
  return out;
}
function unzipSync(data, opts) {
  var files = /* @__PURE__ */ Object.create(null);
  var l = data.length;
  var e = l - 22;
  for (; b4(data, e) != 101010256; --e) {
    if (e < 0 || l - e > 65558)
      err(13);
  }
  ;
  var c = b2(data, e + 8);
  var o = b4(data, e + 16);
  if (b4(data, e - 20) == 117853008) {
    var ze = b8(data, e - 12);
    if (b4(data, ze) == 101075792) {
      c = b4(data, ze + 32);
      o = b8(data, ze + 48);
    }
  }
  if (!c)
    return files;
  var fltr = opts && opts.filter;
  var fnd = opts && opts.filenameDecoder;
  for (var i2 = 0; i2 < c; ++i2) {
    var _a2 = zh(data, o, fnd), c_1 = _a2[0], mtm = _a2[1], sc = _a2[2], su = _a2[3], fn = _a2[4], no = _a2[5], ea = _a2[6], off = _a2[7], b = slzh(data, off);
    o = no;
    if (o > l || b + sc > l || c_1 == 8 && su > sc * 1032)
      err(13);
    if (!fltr || fltr({
      name: fn,
      compression: c_1,
      mtime: mtm,
      attrs: ea,
      size: sc,
      originalSize: su
    })) {
      if (!c_1)
        files[fn] = slc(data, b, b + sc);
      else if (c_1 == 8)
        files[fn] = inflateSync(data.subarray(b, b + sc), { out: new u8(su) });
      else
        err(14, "unknown compression type " + c_1);
    }
  }
  return files;
}

// src/xlsx.js
var cozKac = (s) => s.replace(/&(#x?[0-9a-fA-F]+|amp|lt|gt|quot|apos);/g, (_, k) => k[0] === "#" ? String.fromCodePoint(k[1] === "x" ? parseInt(k.slice(2), 16) : +k.slice(1)) : { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'" }[k]);
var kac = (s) => String(s).replace(/[\u0000-\u0008\u000b\u000c\u000e-\u001f\ufffe\uffff]/g, "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
var oz = (a, ad) => {
  const m = a.match(new RegExp("(?:^|\\s)" + ad + '="([^"]*)"'));
  return m ? cozKac(m[1]) : null;
};
var harf = (n) => {
  let s = "";
  while (n > 0) {
    n--;
    s = String.fromCharCode(65 + n % 26) + s;
    n = Math.floor(n / 26);
  }
  return s;
};
var sayi = (h) => {
  let n = 0;
  for (const c of h) n = n * 26 + c.charCodeAt(0) - 64;
  return n;
};
var metinler = (x2) => [...x2.replace(/<rPh\b[\s\S]*?<\/rPh>/g, "").matchAll(/<t\b[^>]*?(?:\/>|>([\s\S]*?)<\/t>)/g)].map((m) => cozKac(m[1] || "")).join("");
var SATIR = /<row\b([^>]*?)(?:\/>|>([\s\S]*?)<\/row>)/g;
var HUCRE = /<c\b([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g;
function ac(bytes2) {
  let z;
  try {
    z = unzipSync(bytes2);
  } catch {
    throw new Error("Dosya okunamad\u0131. Ge\xE7erli bir .xlsx dosyas\u0131 de\u011Fil ya da kay\u0131t hen\xFCz bitmedi.");
  }
  const al = (p) => z[p] ? strFromU8(z[p]) : "";
  const wb = al("xl/workbook.xml"), rel = al("xl/_rels/workbook.xml.rels");
  if (!wb || !rel) throw new Error("Dosya bir Excel \xE7al\u0131\u015Fma kitab\u0131 de\u011Fil.");
  const hedef = {};
  for (const m of rel.matchAll(/<Relationship\b([^>]*)>/g)) hedef[oz(m[1], "Id")] = oz(m[1], "Target");
  const yol = {};
  for (const m of wb.matchAll(/<sheet\b([^>]*)>/g)) {
    const t = hedef[oz(m[1], "r:id")];
    if (t) yol[oz(m[1], "name")] = t.startsWith("/") ? t.slice(1) : "xl/" + t;
  }
  return { z, al, wb, yol };
}
function oku(bytes2, sayfalar) {
  const { al, yol } = ac(bytes2);
  const ss = [...al("xl/sharedStrings.xml").matchAll(/<si\b[^>]*?(?:\/>|>([\s\S]*?)<\/si>)/g)].map((m) => metinler(m[1] || ""));
  const cikti = {};
  for (const ad of sayfalar) {
    if (!yol[ad]) {
      cikti[ad] = null;
      continue;
    }
    const satirlar = /* @__PURE__ */ new Map();
    let no = 0;
    for (const s of al(yol[ad]).matchAll(SATIR)) {
      no = +(oz(s[1], "r") || no + 1);
      if (!s[2]) continue;
      const satir = {};
      let k = 0, dolu = false;
      for (const h of s[2].matchAll(HUCRE)) {
        const r = oz(h[1], "r");
        k = r ? sayi(r.replace(/\d+/g, "")) : k + 1;
        if (!h[2]) continue;
        const t = oz(h[1], "t"), v = h[2].match(/<v\b[^>]*>([\s\S]*?)<\/v>/);
        let d;
        if (t === "inlineStr") d = metinler(h[2]);
        else if (!v) continue;
        else if (t === "s") d = ss[+v[1]] ?? "";
        else if (t === "str") d = cozKac(v[1]);
        else if (t === "e") d = { hata: v[1] };
        else if (t === "b") d = v[1] === "1" ? "Evet" : "Hay\u0131r";
        else d = +v[1];
        if (d === "" || d == null) continue;
        satir[k] = d;
        dolu = true;
      }
      if (dolu) satirlar.set(no, satir);
    }
    cikti[ad] = satirlar;
  }
  return cikti;
}
var hucre = (ref, stil, d) => {
  const s = stil ? ` s="${stil}"` : "";
  if (d === null || d === void 0 || d === "") return `<c r="${ref}"${s}/>`;
  if (typeof d === "number") return `<c r="${ref}"${s}><v>${d}</v></c>`;
  return `<c r="${ref}"${s} t="inlineStr"><is><t xml:space="preserve">${kac(d)}</t></is></c>`;
};
function yaz(bytes2, degisiklik) {
  const { z, al, wb, yol } = ac(bytes2);
  for (const [ad, satirlar] of Object.entries(degisiklik)) {
    if (!yol[ad]) throw new Error(`"${ad}" sayfas\u0131 bulunamad\u0131.`);
    let xml = al(yol[ad]);
    if (/<sheetData\s*\/>/.test(xml)) xml = xml.replace(/<sheetData\s*\/>/, "<sheetData></sheetData>");
    const b = xml.indexOf("<sheetData"), b1 = xml.indexOf(">", b) + 1, son = xml.indexOf("</sheetData>", b1);
    const liste = [];
    let no = 0;
    const stil = {};
    for (const m of xml.slice(b1, son).matchAll(SATIR)) {
      no = +(oz(m[1], "r") || no + 1);
      liste.push({ no, a: m[1], ic: m[2] || "", ham: m[0] });
    }
    const yer = new Map(liste.map((s) => [s.no, s]));
    const stilBul = (satirNo, k) => {
      for (let i2 = liste.length - 1; i2 >= 0; i2--) {
        const s = liste[i2];
        if (s.no >= satirNo || s.no < 5) continue;
        const m = s.ic.match(new RegExp(`<c\\b[^>]*?\\sr="${harf(k)}${s.no}"[^>]*?>`)) || s.ic.match(new RegExp(`<c\\b[^>]*?r="${harf(k)}${s.no}"[^>]*?>`));
        const st = m && oz(m[0], "s");
        if (st) return st;
      }
      return null;
    };
    for (const [satirNo, kolonlar] of satirlar) {
      let s = yer.get(satirNo);
      if (!s) {
        s = { no: satirNo, a: ` r="${satirNo}"`, ic: "" };
        yer.set(satirNo, s);
        liste.push(s);
      }
      const mevcut = /* @__PURE__ */ new Map();
      let k = 0;
      for (const h of s.ic.matchAll(HUCRE)) {
        const r = oz(h[1], "r");
        k = r ? sayi(r.replace(/\d+/g, "")) : k + 1;
        mevcut.set(k, { ham: h[0], stil: oz(h[1], "s") });
      }
      for (const [kk, d] of Object.entries(kolonlar)) {
        const kn = +kk, st = mevcut.get(kn)?.stil ?? stil[kn] ?? (stil[kn] = stilBul(satirNo, kn));
        mevcut.set(kn, { ham: hucre(harf(kn) + satirNo, st, d), stil: st });
      }
      s.ic = [...mevcut].sort((x2, y) => x2[0] - y[0]).map((x2) => x2[1].ham).join("");
      s.a = s.a.replace(/\sspans="[^"]*"/, "");
      s.ham = `<row${s.a}>${s.ic}</row>`;
    }
    liste.sort((x2, y) => x2.no - y.no);
    z[yol[ad]] = strToU8(xml.slice(0, b1) + liste.map((s) => s.ham).join("") + xml.slice(son));
  }
  let w = wb;
  if (/<calcPr\b/.test(w)) w = w.replace(/<calcPr\b([^>]*?)(\/?)>/, (_, a, k) => `<calcPr${a.replace(/\sfullCalcOnLoad="[^"]*"/, "")} fullCalcOnLoad="1"${k}>`);
  else w = w.replace(/<\/sheets>/, "</sheets>").replace(/(<\/definedNames>|<\/sheets>)(?![\s\S]*<\/definedNames>)/, '$1<calcPr calcId="191029" fullCalcOnLoad="1"/>');
  z["xl/workbook.xml"] = strToU8(w);
  return zipSync(z, { level: 6 });
}
var sayfaAdlari = (bytes2) => Object.keys(ac(bytes2).yol).join("|");

// src/cekirdek.js
var GEC = "Gecikme Tazminat\u0131";
var GUN = 864e5;
var SIFIR = Date.UTC(1899, 11, 30);
var seriTarih = (n) => new Date(SIFIR + Math.floor(n) * GUN).toISOString().slice(0, 10);
var tarihSeri = (t) => Math.round((Date.parse(t + "T00:00:00Z") - SIFIR) / GUN);
var gunFark = (a, b) => Math.round((Date.parse(b + "T00:00:00Z") - Date.parse(a + "T00:00:00Z")) / GUN);
var ayEkle = (ay, n) => {
  const [y, m] = ay.split("-").map(Number), t = y * 12 + m - 1 + n;
  return `${Math.floor(t / 12)}-${String(t % 12 + 1).padStart(2, "0")}`;
};
var buyuk = (s) => String(s ?? "").trim().toLocaleUpperCase("tr");
var gecerli = (t) => /^\d{4}-\d\d-\d\d$/.test(t) && !isNaN(Date.parse(t + "T00:00:00Z")) && (/* @__PURE__ */ new Date(t + "T00:00:00Z")).toISOString().slice(0, 10) === t;
function paraOku(d) {
  if (typeof d === "number") return isFinite(d) ? Math.round(d * 100) : null;
  let s = String(d ?? "").replace(/[₺\s]|TL/gi, "");
  if (!s) return null;
  if (s.includes(",")) s = s.replace(/\./g, "").replace(",", ".");
  else if (/^-?\d{1,3}(\.\d{3})+$/.test(s)) s = s.replace(/\./g, "");
  return /^-?\d+(\.\d+)?$/.test(s) ? Math.round(+s * 100) : null;
}
function tarihOku(d) {
  if (typeof d === "number") return d > 2e4 && d < 9e4 ? seriTarih(d) : null;
  const s = String(d ?? "").trim();
  let m = s.match(/^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$/), t = null;
  if (m) t = `${m[3]}-${m[2].padStart(2, "0")}-${m[1].padStart(2, "0")}`;
  else if (/^\d{4}-\d\d-\d\d$/.test(s)) t = s;
  return t && gecerli(t) ? t : null;
}
var cevir = (tip, d) => {
  if (tip === "para") return paraOku(d);
  if (tip === "tarih") return tarihOku(d);
  if (tip === "sayi") {
    if (typeof d === "number") return d;
    const n = +String(d).replace(",", ".");
    return isFinite(n) ? n : null;
  }
  return typeof d === "object" ? null : String(d).trim();
};
var hucreye = (tip, d) => d == null || d === "" ? null : tip === "para" ? d / 100 : tip === "tarih" ? tarihSeri(d) : tip === "sayi" ? +d : String(d);
var SAYFA_ADLARI = [sema_default.ayarlar.sayfa, ...Object.values(sema_default.sayfalar).map((s) => s.sayfa)];
var sirala = (a, b) => String(a).localeCompare(String(b), "tr", { numeric: true });
function coz(bytes2) {
  const ham = oku(bytes2, SAYFA_ADLARI), v = { ayar: {}, sorunlar: [] };
  const sorun = (sayfa, satir, mesaj) => v.sorunlar.push({ sayfa, satir, mesaj });
  const eksik = SAYFA_ADLARI.filter((a) => !ham[a]);
  if (eksik.length === SAYFA_ADLARI.length) throw new Error("Bu dosya Zilpano \xE7al\u0131\u015Fma kitab\u0131 de\u011Fil.");
  for (const e of eksik) sorun(e, null, "Sayfa bulunamad\u0131. Ad\u0131 de\u011Fi\u015Fmi\u015F veya silinmi\u015F olabilir.");
  const A = ham[sema_default.ayarlar.sayfa] || /* @__PURE__ */ new Map();
  sema_default.ayarlar.alanlar.forEach(([k, ad, tip, varsayilan, , secenek], i2) => {
    const d = A.get(sema_default.ilkSatir + i2)?.[2];
    let x2 = d === void 0 ? null : cevir(tip, d);
    if (d !== void 0 && x2 === null) sorun("Ayarlar", sema_default.ilkSatir + i2, `${ad} okunamad\u0131.`);
    if (secenek && x2 && !secenek.includes(x2)) {
      sorun("Ayarlar", sema_default.ilkSatir + i2, `${ad} i\xE7in ${secenek.join(" / ")} yaz\u0131n.`);
      x2 = null;
    }
    v.ayar[k] = x2 ?? (tip === "para" ? Math.round((varsayilan || 0) * 100) : varsayilan === "" ? tip === "metin" ? "" : null : varsayilan);
  });
  for (const [k, s] of Object.entries(sema_default.sayfalar)) {
    v[k] = [];
    const baslik = ham[s.sayfa]?.get(sema_default.baslikSatiri) || {};
    let kayik = false;
    if (ham[s.sayfa]) s.kolonlar.forEach((c, i2) => {
      if (buyuk(String(baslik[i2 + 1] ?? "").replace("*", "")) !== buyuk(c[1])) {
        kayik = true;
        sorun(s.sayfa, sema_default.baslikSatiri, `${harfAd(i2 + 1)} s\xFCtununun ba\u015Fl\u0131\u011F\u0131 "${c[1]}" olmal\u0131.`);
      }
    });
    if (kayik) continue;
    for (const [no, h] of ham[s.sayfa] || []) {
      if (no < sema_default.ilkSatir) continue;
      if (!s.kolonlar.some((_, i2) => h[i2 + 1] !== void 0)) continue;
      const r = { satir: no };
      const hatalar = [];
      s.kolonlar.forEach(([a, ad, tip, , zorunlu, secenek], i2) => {
        const d = h[i2 + 1];
        let x2 = d === void 0 ? null : cevir(tip, d);
        if (d !== void 0 && x2 === null) hatalar.push(`${ad} okunamad\u0131`);
        else if (x2 === null && zorunlu) hatalar.push(`${ad} bo\u015F`);
        if (a === "tutar" && x2 !== null && x2 <= 0) hatalar.push("Tutar s\u0131f\u0131rdan b\xFCy\xFCk olmal\u0131");
        if (x2 && ["yol", "yon", "durum"].includes(a)) {
          const e = secenek.find((o) => buyuk(o) === buyuk(x2));
          if (e) x2 = e;
          else hatalar.push(`${ad}: ${secenek.join(", ")} olmal\u0131`);
        }
        r[a] = x2 ?? (tip === "metin" || tip === "secim" ? "" : null);
      });
      if (k === "borclar" || k === "tahsilat") r.daire = buyuk(r.daire);
      if (k === "daireler") r.daire = buyuk(r.daire);
      if (hatalar.length) {
        sorun(s.sayfa, no, hatalar.join("; ") + ". Sat\u0131r hesaba kat\u0131lmad\u0131.");
        (v.bozuk ||= []).push({ sayfa: k, ...r });
        continue;
      }
      v[k].push(r);
    }
  }
  const gorulen = /* @__PURE__ */ new Set();
  v.daireler = v.daireler.filter((d) => {
    if (gorulen.has(d.daire)) {
      sorun("Daireler", d.satir, `${d.daire} iki kez yaz\u0131lm\u0131\u015F. \u0130kinci sat\u0131r hesaba kat\u0131lmad\u0131.`);
      return false;
    }
    gorulen.add(d.daire);
    return true;
  });
  for (const k of ["borclar", "tahsilat"]) v[k] = v[k].filter((r) => {
    if (gorulen.has(r.daire) || k === "borclar" && r.daire === "T\xDCM\xDC") return true;
    sorun(sema_default.sayfalar[k].sayfa, r.satir, `"${r.daire}" ad\u0131nda daire yok. Sat\u0131r hesaba kat\u0131lmad\u0131.`);
    return false;
  });
  v.daireler.sort((a, b) => sirala(a.daire, b.daire));
  return v;
}
var harfAd = (n) => String.fromCharCode(64 + n);
var satirOzeti = (sayfa, r) => JSON.stringify(sema_default.sayfalar[sayfa].kolonlar.map(([k]) => r[k] ?? null).map((x2) => x2 === "" ? null : x2));
function uygula(bytes2, islemler) {
  const v = coz(bytes2), ham = oku(bytes2, SAYFA_ADLARI), deg = {}, son = {}, reddedilen = [];
  const koy = (sayfa, no, kolonlar) => {
    const m = deg[sayfa] ||= /* @__PURE__ */ new Map();
    m.set(no, { ...m.get(no) || {}, ...kolonlar });
  };
  const canli = {};
  const liste = (k) => canli[k] ||= [...v[k], ...(v.bozuk || []).filter((b) => b.sayfa === k)].map((r) => ({ satir: r.satir, ozet: satirOzeti(k, r) }));
  for (const i2 of islemler) {
    try {
      if (i2.tip === "ayar") {
        for (const [k, d] of Object.entries(i2.veri)) {
          const n = sema_default.ayarlar.alanlar.findIndex((a) => a[0] === k);
          if (n < 0) throw new Error("Bilinmeyen ayar: " + k);
          const no2 = sema_default.ilkSatir + n;
          if (ham[sema_default.ayarlar.sayfa] && !ham[sema_default.ayarlar.sayfa].get(no2)?.[1]) koy(sema_default.ayarlar.sayfa, no2, { 1: sema_default.ayarlar.alanlar[n][1] });
          koy(sema_default.ayarlar.sayfa, no2, { 2: hucreye(sema_default.ayarlar.alanlar[n][2], d) });
        }
        continue;
      }
      const s = sema_default.sayfalar[i2.sayfa];
      if (!s) throw new Error("Bilinmeyen sayfa");
      const l = liste(i2.sayfa);
      let no;
      if (i2.tip === "ekle") {
        if (son[i2.sayfa] === void 0) {
          son[i2.sayfa] = sema_default.ilkSatir - 1;
          for (const [n, h] of ham[s.sayfa] || []) if (n > son[i2.sayfa] && s.kolonlar.some((_, k) => h[k + 1] !== void 0)) son[i2.sayfa] = n;
        }
        no = ++son[i2.sayfa];
        if (no > sema_default.sonSatir) throw new Error(`${s.sayfa} sayfas\u0131 doldu (${sema_default.sonSatir} sat\u0131r). Yeni y\u0131l dosyas\u0131 a\xE7\u0131n.`);
      } else {
        const k = l.find((x2) => x2.satir === i2.satir && x2.ozet === i2.ozet) || l.find((x2) => x2.ozet === i2.ozet);
        if (!k) throw new Error("Bu kay\u0131t Excel taraf\u0131nda de\u011Fi\u015Fmi\u015F. Son halini g\xF6r\xFCp yeniden deneyin.");
        no = k.satir;
        l.splice(l.indexOf(k), 1);
      }
      if (i2.tip === "sil") {
        koy(s.sayfa, no, Object.fromEntries(s.kolonlar.map((_, k) => [k + 1, null])));
        continue;
      }
      const kol = {}, tam = {};
      s.kolonlar.forEach(([a, , tip], k) => {
        const d = i2.veri[a];
        tam[a] = d ?? null;
        kol[k + 1] = hucreye(tip, d);
      });
      koy(s.sayfa, no, kol);
      l.push({ satir: no, ozet: satirOzeti(i2.sayfa, tam) });
    } catch (e) {
      reddedilen.push({ islem: i2, neden: e.message });
    }
  }
  return { bytes: Object.keys(deg).length ? yaz(bytes2, deg) : bytes2, reddedilen };
}
function denetle(i2, v) {
  const alan = ([k, ad, tip, , zorunlu, secenek], d) => {
    if (d === void 0 || d === null || d === "") {
      if (zorunlu === 1 || zorunlu === true) throw new Error(`${ad} bo\u015F b\u0131rak\u0131lamaz.`);
      return null;
    }
    if (tip === "para") {
      if (!Number.isSafeInteger(d) || Math.abs(d) > 1e12) throw new Error(`${ad} ge\xE7ersiz.`);
      if (k === "tutar" && d <= 0) throw new Error("Tutar s\u0131f\u0131rdan b\xFCy\xFCk olmal\u0131.");
      return d;
    }
    if (tip === "tarih") {
      if (!gecerli(d) || d < "2000-01-01" || d > "2100-01-01") throw new Error(`${ad} ge\xE7ersiz.`);
      return d;
    }
    if (tip === "sayi") {
      if (typeof d !== "number" || !isFinite(d)) throw new Error(`${ad} ge\xE7ersiz.`);
      return d;
    }
    d = String(d).trim();
    if (d.length > 2e3) throw new Error(`${ad} \xE7ok uzun.`);
    if (["yol", "yon", "durum", "sakinGider", "sakinCizelge", "aidatYontemi"].includes(k) && !secenek.includes(d)) throw new Error(`${ad} ge\xE7ersiz.`);
    return d;
  };
  if (i2?.tip === "ayar") return { tip: "ayar", veri: Object.fromEntries(Object.entries(i2.veri || {}).map(([k, d]) => {
    const a = sema_default.ayarlar.alanlar.find((x2) => x2[0] === k);
    if (!a) throw new Error("Bilinmeyen ayar.");
    return [k, alan([a[0], a[1], a[2], 0, 0, a[5]], d)];
  })) };
  const s = Object.hasOwn(sema_default.sayfalar, i2?.sayfa) && sema_default.sayfalar[i2.sayfa];
  if (!s || !["ekle", "duzenle", "sil"].includes(i2.tip)) throw new Error("Ge\xE7ersiz i\u015Flem.");
  const c = { tip: i2.tip, sayfa: i2.sayfa };
  if (i2.tip !== "ekle") {
    c.satir = +i2.satir;
    c.ozet = String(i2.ozet);
  }
  if (i2.tip !== "sil") {
    c.veri = Object.fromEntries(s.kolonlar.map((k) => [k[0], alan(k, i2.veri?.[k[0]])]));
    if (["borclar", "tahsilat", "daireler"].includes(i2.sayfa)) c.veri.daire = buyuk(c.veri.daire);
    if (i2.sayfa === "daireler" && c.veri.daire === "T\xDCM\xDC") throw new Error("Daire ad\u0131 T\xDCM\xDC olamaz.");
    if (v && ["borclar", "tahsilat"].includes(i2.sayfa) && !v.daireler.some((d) => d.daire === c.veri.daire) && !(i2.sayfa === "borclar" && c.veri.daire === "T\xDCM\xDC")) throw new Error(`"${c.veri.daire}" ad\u0131nda daire yok.`);
    if (v && i2.tip === "ekle" && i2.sayfa === "daireler" && v.daireler.some((d) => d.daire === c.veri.daire)) throw new Error(`${c.veri.daire} zaten kay\u0131tl\u0131.`);
  }
  return c;
}
function hesapla(v, bugun2) {
  const { ayar } = v, buAy = bugun2.slice(0, 7), oran = (ayar.gecikmeOrani || 0) / 100;
  const vadeBul = (b) => b.vade || ((g) => {
    const ay2 = b.tarih.slice(0, 7), s = `${ay2}-${String(g).padStart(2, "0")}`;
    return s < b.tarih ? b.tarih : s;
  })(Math.min(28, Math.max(1, Math.round(ayar.sonOdemeGunu) || 10)));
  const cizelge = {};
  const daireler = v.daireler.map((d) => {
    const kalemler = v.borclar.filter((b) => b.daire === d.daire || b.daire === "T\xDCM\xDC").map((b) => ({ ...b, vade: vadeBul(b), kalan: b.tutar, tazminat: 0, sonOdeme: null })).sort((a, b) => a.tarih < b.tarih ? -1 : a.tarih > b.tarih ? 1 : a.vade < b.vade ? -1 : a.vade > b.vade ? 1 : a.satir - b.satir);
    if (d.devir > 0) kalemler.unshift({ satir: null, tarih: ayar.baslangic || kalemler[0]?.tarih || bugun2, tur: "Devir", tutar: d.devir, kalan: d.devir, vade: ayar.baslangic || bugun2, aciklama: "\xD6nceki d\xF6nemden devreden bor\xE7", tazminat: 0, sonOdeme: null });
    const odemeler = v.tahsilat.filter((t) => t.daire === d.daire).sort((a, b) => a.tarih < b.tarih ? -1 : a.tarih > b.tarih ? 1 : a.satir - b.satir);
    const isle = (tutar, tarih) => {
      for (const k of kalemler) {
        if (!tutar) break;
        const p = Math.min(k.kalan, tutar);
        if (!p) continue;
        k.kalan -= p;
        tutar -= p;
        if (tarih) {
          k.sonOdeme = tarih;
          faiz(k, p, tarih);
        }
      }
      return tutar;
    };
    const faiz = (k, p, t) => {
      if (k.tur !== GEC && k.tur !== "Devir" && t > k.vade) k.tazminat += p * oran * gunFark(k.vade, t) / 30;
    };
    let fazla = isle(d.devir < 0 ? -d.devir : 0, null);
    for (const o of odemeler) fazla += isle(o.tutar, o.tarih);
    for (const k of kalemler) {
      if (k.kalan) faiz(k, k.kalan, bugun2);
      k.tazminat = Math.round(k.tazminat);
    }
    const top = (f) => kalemler.reduce((s, k) => s + f(k), 0);
    const yazilan = top((k) => k.tur === GEC ? k.tutar : 0);
    for (const k of kalemler) {
      const c = (cizelge[k.tarih.slice(0, 7)] ||= {})[d.daire] ||= { borc: 0, kalan: 0, tazminat: 0, son: null };
      c.borc += k.tutar;
      c.kalan += k.kalan;
      c.tazminat += k.tazminat;
      if (k.sonOdeme && (!c.son || k.sonOdeme > c.son)) c.son = k.sonOdeme;
    }
    return {
      ...d,
      kalemler,
      odemeler,
      borc: top((k) => k.kalan) - fazla,
      vadesiGecen: top((k) => k.vade < bugun2 ? k.kalan : 0),
      gecikme: Math.max(0, top((k) => k.tazminat) - yazilan),
      enEski: kalemler.find((k) => k.kalan && k.vade < bugun2)?.vade || null
    };
  });
  const har = [];
  for (const t of v.tahsilat) if (t.yol !== "Mahsup") har.push({ sayfa: "tahsilat", satir: t.satir, tarih: t.tarih, yol: t.yol, tutar: t.tutar, tur: "aidat", ad: `Daire ${t.daire}`, not: t.aciklama });
  for (const g of v.gelirler) har.push({ sayfa: "gelirler", satir: g.satir, tarih: g.tarih, yol: g.yol, tutar: g.tutar, tur: "gelir", ad: g.kaynak, not: g.aciklama });
  for (const g of v.giderler) if (g.yol !== "Veresiye") har.push({ sayfa: "giderler", satir: g.satir, tarih: g.odeme || g.tarih, yol: g.yol, tutar: -g.tutar, tur: "gider", ad: g.firma || g.kategori, not: g.aciklama || g.kategori });
  for (const t of v.transfer) {
    const [a, b] = t.yon.split(" > ");
    har.push({ sayfa: "transfer", satir: t.satir, tarih: t.tarih, yol: a, tutar: -t.tutar, tur: "transfer", ad: t.yon, not: t.aciklama }, { sayfa: "transfer", satir: t.satir, tarih: t.tarih, yol: b, tutar: t.tutar, tur: "transfer", ad: t.yon, not: t.aciklama });
  }
  har.sort((a, b) => a.tarih < b.tarih ? -1 : a.tarih > b.tarih ? 1 : 0);
  const tum = [buAy, ayar.baslangic, har[0]?.tarih, ...v.borclar.map((b) => b.tarih), ...v.sayim.map((s) => s.ay)].filter(Boolean).map((t) => t.slice(0, 7)).sort();
  const sonHar = har.at(-1)?.tarih.slice(0, 7) || buAy;
  let ay = tum[0] < ayEkle(buAy, -600) ? ayEkle(buAy, -600) : tum[0];
  const bitis = sonHar > buAy ? sonHar : buAy;
  const aylar = [];
  let nakit = ayar.devirNakit, banka = ayar.devirBanka, hi = 0;
  for (; ay <= bitis && aylar.length < 1300; ay = ayEkle(ay, 1)) {
    const m = { ay, bas: nakit + banka, aidat: 0, gelir: 0, gider: 0, tahakkuk: 0 };
    while (hi < har.length && har[hi].tarih.slice(0, 7) <= ay) {
      const h = har[hi++];
      if (h.yol === "Nakit") nakit += h.tutar;
      else banka += h.tutar;
      if (h.tur === "gider") m.gider -= h.tutar;
      else if (h.tur !== "transfer") m[h.tur] += h.tutar;
    }
    m.nakit = nakit;
    m.banka = banka;
    m.son = nakit + banka;
    m.tahakkuk = v.borclar.reduce((s2, b) => s2 + (b.tarih.slice(0, 7) === ay ? b.tutar * (b.daire === "T\xDCM\xDC" ? daireler.length : 1) : 0), 0);
    const s = v.sayim.filter((x2) => x2.ay.slice(0, 7) === ay).at(-1);
    if (s) m.sayim = { satir: s.satir, nakit: s.nakit, banka: s.banka, not: s.not, farkNakit: s.nakit == null ? null : s.nakit - nakit, farkBanka: s.banka == null ? null : s.banka - banka };
    aylar.push(m);
  }
  const kasa = { nakit: ayar.devirNakit, banka: ayar.devirBanka };
  for (const h of har) if (h.tarih <= bugun2) kasa[h.yol === "Nakit" ? "nakit" : "banka"] += h.tutar;
  const sapmalar = [];
  for (const [alan, yol, ad] of [["farkNakit", "Nakit", "Nakit"], ["farkBanka", "Banka", "Banka"]]) {
    let onceki = 0, oncekiAy = null;
    for (const m of aylar) {
      const f = m.sayim?.[alan];
      if (f == null) continue;
      if (f !== onceki) {
        const fark2 = f - onceki, ara = har.filter((h) => h.yol === yol && h.tarih.slice(0, 7) <= m.ay && (!oncekiAy || h.tarih.slice(0, 7) > oncekiAy)), p = Math.abs(fark2);
        const supheli = ara.filter((h) => h.tur !== "transfer" && (Math.abs(h.tutar) === p || Math.abs(h.tutar) * 2 === p || ara.some((o) => o !== h && o.ad === h.ad && o.tutar === h.tutar && o.tarih === h.tarih)));
        sapmalar.push({ hesap: ad, ay: m.ay, oncekiAy, fark: fark2, kayit: ara.length, supheli: supheli.slice(0, 5) });
      }
      onceki = f;
      oncekiAy = m.ay;
    }
  }
  const bakim = v.bakim.map((b) => {
    let s = null;
    if (b.son && b.periyot > 0) {
      const a = ayEkle(b.son.slice(0, 7), Math.round(b.periyot)), [y, mm] = a.split("-").map(Number);
      s = `${a}-${String(Math.min(+b.son.slice(8), new Date(Date.UTC(y, mm, 0)).getUTCDate())).padStart(2, "0")}`;
    }
    return { ...b, sonraki: s, kalanGun: s ? gunFark(bugun2, s) : null };
  }).sort((a, b) => (a.sonraki || "9") < (b.sonraki || "9") ? -1 : 1);
  const yillar = [...new Set(v.butce.map((b) => b.yil))].sort();
  const butce = yillar.map((yil) => {
    const kal = v.butce.filter((b) => b.yil === yil).map((b) => ({ ...b, gercek: v.giderler.filter((g) => buyuk(g.kategori) === buyuk(b.kategori) && g.tarih.startsWith(String(yil))).reduce((s, g) => s + g.tutar, 0) }));
    const adlar = new Set(kal.map((b) => buyuk(b.kategori)));
    const disi = v.giderler.filter((g) => g.tarih.startsWith(String(yil)) && !adlar.has(buyuk(g.kategori))).reduce((s, g) => s + g.tutar, 0);
    const toplam = kal.reduce((s, b) => s + b.tutar, 0), onceki = kal.reduce((s, b) => s + (b.onceki || 0), 0);
    return { yil, kalemler: kal, disi, toplam, onceki, gercek: kal.reduce((s, b) => s + b.gercek, 0), artis: onceki ? toplam / onceki - 1 : null, daireAylik: daireler.length ? Math.ceil(toplam / 12 / daireler.length / 100) * 100 : 0 };
  });
  const T = (f) => daireler.reduce((s, d) => s + f(d), 0);
  return {
    bugun: bugun2,
    ayar,
    daireler,
    borclar: v.borclar.map((b) => ({ ...b, vade: b.vade || null })),
    tahsilat: v.tahsilat,
    giderler: v.giderler,
    gelirler: v.gelirler,
    transfer: v.transfer,
    sayim: v.sayim,
    cizelge,
    aylar,
    kasa,
    sapmalar,
    bakim,
    butce,
    duyurular: [...v.duyurular].sort((a, b) => a.tarih < b.tarih ? 1 : -1),
    talepler: [...v.talepler].sort((a, b) => a.tarih < b.tarih ? 1 : -1),
    sorunlar: v.sorunlar,
    toplam: { alacak: T((d) => Math.max(0, d.borc)), vadesiGecen: T((d) => d.vadesiGecen), gecikme: T((d) => d.gecikme), borcluDaire: daireler.filter((d) => d.vadesiGecen > 0).length, veresiye: v.giderler.filter((g) => g.yol === "Veresiye").reduce((s, g) => s + g.tutar, 0) },
    buAyBorclandi: v.borclar.some((b) => b.tur === "Aidat" && b.tarih.startsWith(buAy))
  };
}
var maske = (s) => String(s || "").split(/\s+/).filter(Boolean).map((p) => [...p][0] + "***").join(" ");
function sakinGorunumu(h, daireNo) {
  const d = h.daireler.find((x2) => x2.daire === daireNo);
  if (!d) return null;
  const { kod, ...ben } = d, a = h.ayar, buAy = h.bugun.slice(0, 7), gider = a.sakinGider === "Evet";
  const c = h.cizelge[buAy] || {}, liste = h.daireler.filter((x2) => c[x2.daire]);
  const komsu = a.sakinCizelge === "Hay\u0131r" ? null : liste.map((x2) => a.sakinCizelge === "A\xE7\u0131k" ? { ad: `${x2.daire} \xB7 ${x2.oturan || x2.malik}`, odendi: !c[x2.daire].kalan } : { ad: maske(x2.oturan || x2.malik), odendi: !c[x2.daire].kalan });
  if (komsu && a.sakinCizelge === "Maskeli") komsu.sort((x2, y) => x2.ad.localeCompare(y.ad, "tr"));
  return {
    bugun: h.bugun,
    ben,
    ayar: { ad: a.ad, adres: a.adres, yonetici: a.yonetici, yoneticiTel: a.yoneticiTel, iban: a.iban, alici: a.alici, gecikmeOrani: a.gecikmeOrani },
    buAy: { odeyen: liste.filter((x2) => !c[x2.daire].kalan).length, toplam: liste.length },
    komsu,
    kasa: gider ? h.kasa : null,
    aylar: gider ? h.aylar.map(({ sayim, ...m }) => m) : [],
    giderler: gider ? h.giderler.map(({ satir, ...g }) => g) : [],
    duyurular: h.duyurular.map(({ satir, ...x2 }) => x2),
    talepler: h.talepler.filter((t) => buyuk(t.daire) === daireNo).map(({ satir, ...x2 }) => x2)
  };
}
function fark(eski, yeni) {
  if (!eski) return [];
  const c = [];
  for (const [k, s] of Object.entries(sema_default.sayfalar)) {
    const say = (l) => {
      const m = /* @__PURE__ */ new Map();
      for (const r of l) {
        const o = satirOzeti(k, r);
        m.set(o, (m.get(o) || 0) + 1);
      }
      return m;
    };
    const a = say(eski[k]), b = say(yeni[k]);
    let arti = 0, eksi = 0;
    for (const [o, n] of b) arti += Math.max(0, n - (a.get(o) || 0));
    for (const [o, n] of a) eksi += Math.max(0, n - (b.get(o) || 0));
    if (arti || eksi) c.push({ sayfa: s.sayfa, degisen: Math.min(arti, eksi), yeni: Math.max(0, arti - eksi), silinen: Math.max(0, eksi - arti) });
  }
  if (JSON.stringify(eski.ayar) !== JSON.stringify(yeni.ayar)) c.push({ sayfa: "Ayarlar", degisen: 1, yeni: 0, silinen: 0 });
  return c;
}
function farkIslem(a, b) {
  const l = [], bozukSayfa = (v) => new Set(v.sorunlar.filter((s) => s.satir === null || s.satir === sema_default.baslikSatiri).map((s) => s.sayfa)), A = bozukSayfa(a), B = bozukSayfa(b);
  let silinen = 0, toplam = 0;
  for (const [k, s] of Object.entries(sema_default.sayfalar)) {
    if (A.has(s.sayfa) || B.has(s.sayfa)) continue;
    const say = /* @__PURE__ */ new Map();
    for (const r of b[k]) {
      const o = satirOzeti(k, r);
      (say.get(o) || say.set(o, []).get(o)).push(r);
    }
    const giden = [], ver = (r) => Object.fromEntries(s.kolonlar.map(([a2]) => [a2, r[a2] === "" ? null : r[a2] ?? null]));
    for (const r of a[k]) {
      const o = satirOzeti(k, r), y = say.get(o);
      if (y?.length) y.shift();
      else giden.push([r, o]);
    }
    const gelen = new Set([...say.values()].flat());
    toplam += a[k].length;
    for (const [r, o] of giden) {
      const e = [...gelen].find((x2) => x2.satir === r.satir);
      if (e) {
        gelen.delete(e);
        l.push({ tip: "duzenle", sayfa: k, satir: r.satir, ozet: o, veri: ver(e) });
      } else {
        silinen++;
        l.push({ tip: "sil", sayfa: k, satir: r.satir, ozet: o });
      }
    }
    for (const r of [...gelen].sort((x2, y) => x2.satir - y.satir)) l.push({ tip: "ekle", sayfa: k, veri: ver(r) });
  }
  if (!A.has("Ayarlar") && !B.has("Ayarlar")) {
    const d = {};
    for (const [k] of sema_default.ayarlar.alanlar) if (a.ayar[k] !== b.ayar[k]) d[k] = b.ayar[k] === "" ? null : b.ayar[k];
    if (Object.keys(d).length) l.unshift({ tip: "ayar", veri: d });
  }
  return { islemler: l, supheli: silinen >= 8 && silinen > toplam * 0.3 ? silinen : 0 };
}

// src/kopru.js
function kopru(y) {
  const d = { durum: "basliyor", son: null, hata: null, supheli: 0 };
  let mesgul = false, sonGonderim = 0, elle = false;
  const cagri = async (yol, o = {}) => {
    const { adres, anahtar } = y.ayar(), r = await fetch(adres + "/api/esitle" + yol, { ...o, headers: { "x-zilpano": anahtar, ...o.headers || {} }, signal: AbortSignal.timeout(3e4) });
    if (!r.ok) throw Object.assign(new Error((await r.json().catch(() => ({}))).hata || `Bulut yan\u0131t vermedi (${r.status}).`), { kod: r.status });
    return r;
  };
  const json = async (yol, g) => (await cagri(yol, g && { method: "POST", body: JSON.stringify(g), headers: { "content-type": "application/json" } })).json();
  const b64 = (u) => Buffer.from(u).toString("base64"), coz64 = (s) => new Uint8Array(Buffer.from(s, "base64"));
  async function tur() {
    let a = y.ayar();
    if (!a.temel) {
      const once = y.etkin(), r2 = await json("", { ilk: b64(once), sifre: y.sifre() });
      esle(once, r2.bytes, { ...y.ayar(), rev: r2.rev });
      a = y.ayar();
    }
    let g = a.giden, bay = g ? coz64(g.yerel) : y.etkin();
    const yerel2 = coz(bay);
    if (!g) {
      const f = farkIslem(coz(coz64(a.temel)), yerel2);
      d.supheli = 0;
      if (f.supheli && !elle) {
        d.supheli = f.supheli;
        return;
      }
      elle = false;
      if (f.islemler.length) {
        g = { kimlik: import_node_crypto.default.randomUUID(), islemler: f.islemler, yerel: b64(bay) };
        y.ayarYaz({ ...a, giden: g });
      }
    }
    const r = await json("", { rev: a.rev, ...g ? { kimlik: g.kimlik, islemler: g.islemler } : {}, sifre: y.sifre(), sorunlar: coz(y.etkin()).sorunlar.slice(0, 50) });
    for (const x2 of r.reddedilen || []) y.uyar(`Bir sat\u0131r bulutta da de\u011Fi\u015Fmi\u015F, buluttaki hali korundu: ${x2}`);
    if (!g && !r.bytes && r.duzen !== void 0 && r.duzen !== sayfaAdlari(bay)) {
      const s = await json("", { rev: r.rev, dosya: b64(bay), sifre: y.sifre() });
      y.ayarYaz({ ...y.ayar(), rev: s.rev });
    }
    if (r.bytes) {
      const n = { ...y.ayar(), rev: r.rev };
      delete n.giden;
      esle(bay, r.bytes, n);
    }
    await belgeler(r.belgeler || []);
    d.son = Date.now();
  }
  function esle(bay, uzak, n) {
    const l = farkIslem(coz(bay), coz(coz64(uzak))).islemler;
    n.temel = b64(l.length ? uygula(bay, l).bytes : bay);
    y.kuyrugaEkle(l, n);
  }
  async function belgeler(uzak) {
    const yerel2 = y.belgeler.liste();
    for (const ad of uzak) if (!yerel2.includes(ad)) y.belgeler.yaz(ad, Buffer.from(await (await cagri("/belge/" + encodeURIComponent(ad))).arrayBuffer()));
    const u = new Set(uzak);
    for (const ad of yerel2) if (!u.has(ad)) {
      const b = y.belgeler.oku(ad);
      if (b.length <= 5e6) await cagri("/belge/" + encodeURIComponent(ad), { method: "POST", body: b });
    }
  }
  const calis = async () => {
    if (mesgul) return;
    mesgul = true;
    sonGonderim = Date.now();
    const o = d.durum + d.hata + d.supheli;
    try {
      await tur();
      d.durum = "bagli";
      d.hata = null;
    } catch (e) {
      d.durum = "kopuk";
      d.hata = e.kod ? e.message : "Buluta ula\u015F\u0131lamad\u0131. \u0130nternet gelince kendili\u011Finden devam eder.";
    }
    mesgul = false;
    if (o !== d.durum + d.hata + d.supheli) y.degisti();
  };
  setInterval(() => {
    if (Date.now() - sonGonderim > 2e4) calis();
  }, 1e3);
  calis();
  return { durum: d, hemen: () => {
    sonGonderim = Math.min(sonGonderim, Date.now() - 19e3);
  }, onayla: () => {
    elle = true;
    return calis();
  } };
}

// src/sunucu.js
var KOK = process.env.ZILPANO_KOK || __dirname;
var arg = process.argv.slice(2);
var EXCEL = import_node_path.default.resolve(KOK, arg.find((a) => a.endsWith(".xlsx")) || "Apartman.xlsx");
var VERI = import_node_path.default.join(import_node_path.default.dirname(EXCEL), "zilpano-veri", import_node_path.default.basename(EXCEL, ".xlsx"));
var BELGE = import_node_path.default.join(VERI, "belgeler");
var YEDEK = import_node_path.default.join(VERI, "yedekler");
var PORT = +(process.env.PORT || 4870);
var WIN = process.platform === "win32";
for (const d of [BELGE, YEDEK]) import_node_fs.default.mkdirSync(d, { recursive: true });
if (!import_node_fs.default.existsSync(EXCEL)) import_node_fs.default.copyFileSync(import_node_path.default.join(KOK, "sablon", arg.includes("--ornek") ? "ornek.xlsx" : "bos.xlsx"), EXCEL);
var jsonOku = (f, v) => {
  try {
    return JSON.parse(import_node_fs.default.readFileSync(import_node_path.default.join(VERI, f), "utf8"));
  } catch {
    return v;
  }
};
var jsonYaz = (f, d) => {
  const p = import_node_path.default.join(VERI, f);
  import_node_fs.default.writeFileSync(p + ".tmp", JSON.stringify(d), { mode: 384 });
  import_node_fs.default.renameSync(p + ".tmp", p);
};
var guvenlik = jsonOku("guvenlik.json", { sifre: null, oturum: {} });
var kayit = jsonOku("kuyruk.json", null) || { bekleyen: jsonOku("bekleyen.json", []), bulut: null };
var bekleyen = kayit.bekleyen;
var bulut = null;
var kuyrukYaz = () => jsonYaz("kuyruk.json", { bekleyen, bulut: kayit.bulut });
var bytes = null;
var veri = null;
var rev2 = Date.now();
var imza = "";
var okumaHatasi = null;
var sonDegisim = null;
var sonKayit = null;
var uyarilar = [];
var bugun = () => (/* @__PURE__ */ new Date()).toLocaleDateString("sv-SE");
var gunluk = (kim2, ne) => {
  try {
    import_node_fs.default.appendFileSync(import_node_path.default.join(VERI, "gunluk.jsonl"), JSON.stringify({ t: (/* @__PURE__ */ new Date()).toISOString(), kim: kim2, ne }) + "\n");
  } catch {
  }
};
function excelAcik() {
  if (WIN) {
    try {
      import_node_fs.default.closeSync(import_node_fs.default.openSync(EXCEL, "r+"));
      return false;
    } catch (e) {
      return e.code !== "ENOENT";
    }
  }
  const d = import_node_path.default.dirname(EXCEL), a = import_node_path.default.basename(EXCEL);
  return import_node_fs.default.existsSync(import_node_path.default.join(d, "~$" + a)) || import_node_fs.default.existsSync(import_node_path.default.join(d, `.~lock.${a}#`));
}
var imzaAl = () => {
  const s = import_node_fs.default.statSync(EXCEL);
  return s.mtimeMs + ":" + s.size;
};
function yenile(kaynak) {
  let e = bytes, r = [];
  if (bekleyen.length) {
    const u = uygula(bytes, bekleyen);
    e = u.bytes;
    r = u.reddedilen;
  }
  const y = coz(e), f = fark(veri, y);
  if (r.length) {
    bekleyen = bekleyen.filter((b) => !r.some((x2) => x2.islem === b));
    kuyrukYaz();
    for (const x2 of r) uyar(`Bekleyen bir de\u011Fi\u015Fiklik Excel'e yaz\u0131lamad\u0131: ${x2.neden}`);
  }
  veri = y;
  rev2++;
  if (kaynak === "excel" && f.length) {
    sonDegisim = { rev: rev2, zaman: Date.now(), liste: f };
    gunluk("excel", f);
  }
  if (f.length) bulut?.hemen();
}
var uyar = (m) => {
  uyarilar.push({ id: ++rev2, m });
  if (uyarilar.length > 20) uyarilar.shift();
};
function diskOku() {
  const i2 = imzaAl();
  if (i2 === imza) return;
  const b = new Uint8Array(import_node_fs.default.readFileSync(EXCEL)), eski = bytes;
  bytes = b;
  try {
    yenile("excel");
    if (okumaHatasi) {
      okumaHatasi = null;
      rev2++;
    }
  } catch (e) {
    bytes = eski;
    if (okumaHatasi !== e.message) {
      okumaHatasi = e.message;
      rev2++;
    }
    if (i2 !== imzaAl()) return;
  }
  imza = i2;
}
function yedekle() {
  const ad = (/* @__PURE__ */ new Date()).toISOString().replace(/[:.]/g, "-") + ".xlsx";
  import_node_fs.default.copyFileSync(EXCEL, import_node_path.default.join(YEDEK, ad));
  const l = import_node_fs.default.readdirSync(YEDEK).sort(), gunSonu = new Map(l.map((f) => [f.slice(0, 10), f])), koru = /* @__PURE__ */ new Set([...l.slice(-30), ...[...gunSonu.values()].slice(-60)]);
  for (const f of l) if (!koru.has(f)) import_node_fs.default.unlinkSync(import_node_path.default.join(YEDEK, f));
}
function diskeYaz() {
  if (!bekleyen.length || okumaHatasi || excelAcik()) return;
  diskOku();
  if (!bekleyen.length || okumaHatasi) return;
  const u = uygula(bytes, bekleyen);
  yedekle();
  const t = import_node_path.default.join(import_node_path.default.dirname(EXCEL), `.zilpano-${process.pid}.tmp`);
  try {
    import_node_fs.default.writeFileSync(t, u.bytes);
    if (imzaAl() !== imza) {
      import_node_fs.default.unlinkSync(t);
      return;
    }
    import_node_fs.default.renameSync(t, EXCEL);
  } catch (e) {
    try {
      import_node_fs.default.unlinkSync(t);
    } catch {
    }
    if (!["EBUSY", "EPERM", "EACCES"].includes(e.code)) throw e;
    return;
  }
  bytes = u.bytes;
  imza = imzaAl();
  bekleyen = [];
  kuyrukYaz();
  sonKayit = Date.now();
  yenile("uygulama");
}
var oncekiHata = "";
var tik = () => {
  try {
    diskOku();
    diskeYaz();
    oncekiHata = "";
  } catch (e) {
    if (e.message !== oncekiHata) {
      console.error("E\u015Fitleme:", e.message);
      oncekiHata = e.message;
    }
  }
};
function otomatikKaydet() {
  if (!WIN || arg.includes("--otokayit-yok")) return;
  const betik = `$p=$env:ZILPANO_EXCEL;$ad=[IO.Path]::GetFileName($p)
while(Get-Process -Id $env:ZILPANO_PID -ErrorAction SilentlyContinue){Start-Sleep -Milliseconds 1500
try{$x=[Runtime.InteropServices.Marshal]::GetActiveObject('Excel.Application')
foreach($w in $x.Workbooks){if((($w.FullName -eq $p) -or (($w.FullName -like 'http*') -and ($w.Name -eq $ad))) -and (-not $w.Saved) -and (-not $w.ReadOnly) -and $x.Ready){$w.Save()}}
}catch{}finally{$w=$null;if($x){[void][Runtime.InteropServices.Marshal]::ReleaseComObject($x);$x=$null}}}`;
  const c = (0, import_node_child_process.spawn)("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", betik], { windowsHide: true, stdio: "ignore", env: { ...process.env, ZILPANO_EXCEL: EXCEL, ZILPANO_PID: String(process.pid) } });
  c.on("error", () => console.log("Otomatik kaydetme ba\u015Flat\u0131lamad\u0131. Excel'de Ctrl+S ile kaydedin."));
  process.on("exit", () => c.kill());
}
var ozet = (s, tuz = import_node_crypto2.default.randomBytes(16).toString("hex")) => tuz + ":" + import_node_crypto2.default.scryptSync(s, tuz, 32).toString("hex");
var esit = (a, b) => {
  const x2 = import_node_crypto2.default.createHash("sha256").update(a).digest(), y = import_node_crypto2.default.createHash("sha256").update(b).digest();
  return import_node_crypto2.default.timingSafeEqual(x2, y);
};
var dogru = (s, k) => !!k && esit(ozet(s, k.split(":")[0]), k);
var sha = (s) => import_node_crypto2.default.createHash("sha256").update(s).digest("hex");
var deneme = /* @__PURE__ */ new Map();
function sinir(k) {
  const n = Date.now(), d = (deneme.get(k) || []).filter((t) => n - t < 6e4 * 5);
  if (d.length >= 8) throw hata(429, "\xC7ok fazla deneme. Be\u015F dakika sonra yeniden deneyin.");
  d.push(n);
  deneme.set(k, d);
  if (deneme.size > 5e3) deneme.clear();
}
var hata = (kod, m) => Object.assign(new Error(m), { kod });
function oturumAc(o) {
  const t = import_node_crypto2.default.randomBytes(32).toString("base64url"), n = Date.now();
  for (const [k, x2] of Object.entries(guvenlik.oturum)) if (x2.son < n) delete guvenlik.oturum[k];
  guvenlik.oturum[sha(t)] = { ...o, son: n + 90 * 864e5 };
  jsonYaz("guvenlik.json", guvenlik);
  return t;
}
function kim(req) {
  const t = (req.headers.authorization || "").replace(/^Bearer /, "");
  if (!t) return null;
  const o = guvenlik.oturum[sha(t)];
  if (!o || o.son < Date.now()) return null;
  if (o.rol === "sakin") {
    const d = veri?.daireler.find((x2) => x2.daire === o.daire);
    if (!d || !d.kod || sha(buyuk(d.kod)) !== o.kod) return null;
  }
  return { ...o, anahtar: sha(t) };
}
var yerel = (req) => ["127.0.0.1", "::1", "::ffff:127.0.0.1"].includes(req.socket.remoteAddress) && /^(localhost|127\.0\.0\.1)(:\d+)?$/.test(req.headers.host || "");
var govde = (req, sinir2) => new Promise((ok, no) => {
  const p = [];
  let n = 0;
  req.on("data", (c) => {
    n += c.length;
    if (n > sinir2) {
      no(hata(413, "Dosya \xE7ok b\xFCy\xFCk."));
      req.destroy();
    } else p.push(c);
  });
  req.on("end", () => ok(Buffer.concat(p)));
  req.on("error", no);
});
var TUR = { ".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8", ".woff2": "font/woff2", ".svg": "image/svg+xml", ".png": "image/png", ".webmanifest": "application/manifest+json", ".jpg": "image/jpeg", ".webp": "image/webp", ".pdf": "application/pdf" };
var dosyaTuru = (b) => b.subarray(0, 3).equals(Buffer.from([255, 216, 255])) ? ".jpg" : b.subarray(0, 4).equals(Buffer.from([137, 80, 78, 71])) ? ".png" : b.subarray(0, 5).toString() === "%PDF-" ? ".pdf" : b.subarray(8, 12).toString() === "WEBP" ? ".webp" : null;
var adresler = () => Object.entries(import_node_os.default.networkInterfaces()).flatMap(([ad, l]) => l.filter((a) => a.family === "IPv4" && !a.internal).map((a) => ({ ad, ip: a.address }))).filter((a) => !/vEthernet|VirtualBox|VMware|WSL|docker|Hyper-V/i.test(a.ad)).map((a) => `http://${a.ip}:${PORT}`);
function durum(o) {
  const h = hesapla(veri, bugun());
  if (o.rol === "sakin") return { rol: "sakin", rev: rev2, ...sakinGorunumu(h, o.daire) };
  return { rol: "yonetici", rev: rev2, ...h, esitleme: { dosya: import_node_path.default.basename(EXCEL), klasor: import_node_path.default.dirname(EXCEL), bekleyen: bekleyen.length, acik: excelAcik(), hata: okumaHatasi, sonDegisim, sonKayit, uyarilar, otomatik: WIN && !arg.includes("--otokayit-yok"), adresler: kayit.bulut ? [kayit.bulut.adres] : adresler(), kopru: kayit.bulut ? { adres: kayit.bulut.adres, ...bulut.durum } : null } };
}
async function api(req, res, url) {
  const p = url.pathname, json = async () => {
    try {
      return JSON.parse(await govde(req, 2e6)) || {};
    } catch (e) {
      throw e.kod ? e : hata(400, "\u0130stek okunamad\u0131.");
    }
  };
  const ver = (d, k = 200) => {
    res.writeHead(k, { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" });
    res.end(JSON.stringify(d));
  };
  if (req.method === "POST" && req.headers.origin && new URL(req.headers.origin).host !== req.headers.host) throw hata(403, "\u0130zin yok.");
  if (p === "/api/bilgi") return ver({ kurulu: !!guvenlik.sifre, yerel: yerel(req), ad: veri?.ayar.ad || "", hata: veri ? null : okumaHatasi });
  if (p === "/api/kur" && req.method === "POST") {
    if (guvenlik.sifre) throw hata(409, "Y\xF6netici \u015Fifresi zaten belirlenmi\u015F.");
    if (!yerel(req)) throw hata(403, "\u0130lk kurulumu program\u0131n \xE7al\u0131\u015Ft\u0131\u011F\u0131 bilgisayarda yap\u0131n.");
    const { sifre } = await json();
    if (typeof sifre !== "string" || sifre.length < 6 || sifre.length > 200) throw hata(400, "\u015Eifre en az 6 karakter olmal\u0131.");
    guvenlik.sifre = ozet(sifre);
    return ver({ anahtar: oturumAc({ rol: "yonetici" }) });
  }
  if (!veri) throw hata(503, okumaHatasi || "Excel dosyas\u0131 okunamad\u0131.");
  if (p === "/api/giris" && req.method === "POST") {
    const g = await json(), ip = req.socket.remoteAddress;
    if (g.rol === "yonetici") {
      sinir("y" + ip);
      if (!dogru(String(g.sifre || "").slice(0, 200), guvenlik.sifre)) throw hata(401, "\u015Eifre yanl\u0131\u015F.");
      deneme.delete("y" + ip);
      return ver({ anahtar: oturumAc({ rol: "yonetici" }) });
    }
    const no = buyuk(g.daire), kod = buyuk(g.kod);
    sinir("s" + ip);
    sinir("d" + no);
    const d = veri.daireler.find((x2) => x2.daire === no);
    if (!d || !d.kod || !kod || !esit(buyuk(d.kod), kod)) throw hata(401, "Daire veya giri\u015F kodu yanl\u0131\u015F.");
    deneme.delete("s" + ip);
    deneme.delete("d" + no);
    return ver({ anahtar: oturumAc({ rol: "sakin", daire: no, kod: sha(kod) }) });
  }
  const o = kim(req);
  if (!o) throw hata(401, "Oturum a\xE7\u0131n.");
  const yon = () => {
    if (o.rol !== "yonetici") throw hata(403, "Bu i\u015Flem y\xF6neticiye ait.");
  };
  const kabul = (l, k) => {
    const eski = bekleyen;
    bekleyen = [...bekleyen, ...l];
    const u = uygula(bytes, bekleyen);
    if (u.reddedilen.length) {
      bekleyen = eski;
      throw hata(409, u.reddedilen[0].neden);
    }
    kuyrukYaz();
    gunluk(k, l);
    yenile("uygulama");
    tik();
  };
  if (p === "/api/durum") return ver(url.searchParams.get("rev") === rev2 + bugun() + excelAcik() ? { ayni: true } : { ...durum(o), imza: rev2 + bugun() + excelAcik() });
  if (p === "/api/cikis" && req.method === "POST") {
    delete guvenlik.oturum[o.anahtar];
    jsonYaz("guvenlik.json", guvenlik);
    return ver({});
  }
  if (p === "/api/sifre" && req.method === "POST") {
    yon();
    const g = await json();
    sinir("p");
    if (!dogru(String(g.eski || ""), guvenlik.sifre)) throw hata(400, "Eski \u015Fifre yanl\u0131\u015F.");
    if (String(g.yeni || "").length < 6) throw hata(400, "Yeni \u015Fifre en az 6 karakter olmal\u0131.");
    guvenlik.sifre = ozet(String(g.yeni));
    for (const [k, x2] of Object.entries(guvenlik.oturum)) if (x2.rol === "yonetici" && k !== o.anahtar) delete guvenlik.oturum[k];
    jsonYaz("guvenlik.json", guvenlik);
    return ver({});
  }
  if (p === "/api/islem" && req.method === "POST") {
    yon();
    const { islemler } = await json();
    if (!Array.isArray(islemler) || !islemler.length || islemler.length > 2e3) throw hata(400, "Ge\xE7ersiz i\u015Flem.");
    let l;
    try {
      l = islemler.map((i2) => denetle(i2, veri));
    } catch (e) {
      throw hata(400, e.message);
    }
    kabul(l, "y\xF6netici");
    return ver({ ...durum(o), imza: "" });
  }
  if (p === "/api/talep" && req.method === "POST") {
    if (o.rol !== "sakin") throw hata(403, "Bu form sakinler i\xE7indir.");
    const g = await json();
    const n = veri.talepler.filter((t) => buyuk(t.daire) === o.daire && t.tarih === bugun()).length;
    if (n >= 10) throw hata(429, "Bug\xFCn i\xE7in talep s\u0131n\u0131r\u0131na ula\u015Ft\u0131n\u0131z.");
    let i2;
    try {
      i2 = denetle({ tip: "ekle", sayfa: "talepler", veri: { tarih: bugun(), daire: o.daire, konu: String(g.konu || "").slice(0, 120), aciklama: String(g.aciklama || "").slice(0, 1e3), durum: "Yeni" } });
    } catch (e) {
      throw hata(400, e.message);
    }
    kabul([i2], "daire " + o.daire);
    return ver({ ...durum(o), imza: "" });
  }
  if (p === "/api/bulut-onay" && req.method === "POST") {
    yon();
    if (!bulut) throw hata(400, "Bulut ba\u011Fl\u0131 de\u011Fil.");
    await bulut.onayla();
    return ver({ ...durum(o), imza: "" });
  }
  if (p === "/api/belge" && req.method === "POST") {
    yon();
    const b = await govde(req, 12e6), t = dosyaTuru(b);
    if (!t) throw hata(415, "Yaln\u0131z JPG, PNG, WEBP veya PDF y\xFCkleyebilirsiniz.");
    const ad = bugun() + "-" + import_node_crypto2.default.randomBytes(5).toString("hex") + t;
    import_node_fs.default.writeFileSync(import_node_path.default.join(BELGE, ad), b);
    return ver({ ad });
  }
  if (p.startsWith("/api/belge/")) {
    const ad = import_node_path.default.basename(decodeURIComponent(p.slice(11))), f = import_node_path.default.join(BELGE, ad);
    if (o.rol === "sakin" && !(veri.ayar.sakinGider === "Evet" && veri.giderler.some((g) => g.belge === ad))) throw hata(403, "\u0130zin yok.");
    if (ad.startsWith(".") || !import_node_fs.default.existsSync(f)) throw hata(404, "Belge bulunamad\u0131.");
    res.writeHead(200, { "content-type": TUR[import_node_path.default.extname(ad)] || "application/octet-stream", "cache-control": "private, no-store", "x-content-type-options": "nosniff" });
    return import_node_fs.default.createReadStream(f).pipe(res);
  }
  if (p === "/api/excel") {
    yon();
    res.writeHead(200, { "content-type": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "cache-control": "no-store" });
    return res.end(Buffer.from(bekleyen.length ? uygula(bytes, bekleyen).bytes : bytes));
  }
  throw hata(404, "Bulunamad\u0131.");
}
var sunucu = import_node_http.default.createServer(async (req, res) => {
  res.setHeader("x-content-type-options", "nosniff");
  res.setHeader("referrer-policy", "no-referrer");
  res.setHeader("x-frame-options", "DENY");
  try {
    const url = new URL(req.url, "http://x");
    if (url.pathname.startsWith("/api/")) return await api(req, res, url);
    const kok = import_node_path.default.join(KOK, "uygulama"), f = import_node_path.default.join(kok, import_node_path.default.normalize(url.pathname === "/" ? "index.html" : decodeURIComponent(url.pathname)));
    if (!f.startsWith(kok + import_node_path.default.sep) || !import_node_fs.default.existsSync(f) || !import_node_fs.default.statSync(f).isFile()) throw hata(404, "Bulunamad\u0131.");
    res.setHeader("content-security-policy", "default-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; frame-ancestors 'none'; base-uri 'none'");
    res.writeHead(200, { "content-type": TUR[import_node_path.default.extname(f)] || "application/octet-stream", "cache-control": "no-cache" });
    import_node_fs.default.createReadStream(f).pipe(res);
  } catch (e) {
    if (!e.kod) console.error(e);
    if (!res.headersSent) {
      res.writeHead(e.kod && typeof e.kod === "number" ? e.kod : 500, { "content-type": "application/json; charset=utf-8" });
      res.end(JSON.stringify({ hata: e.kod ? e.message : "Beklenmeyen bir hata oldu." }));
    }
  }
});
var bagla = () => {
  if (!kayit.bulut) return;
  bulut = kopru({
    ayar: () => ({ ...kayit.bulut }),
    ayarYaz: (o) => {
      kayit.bulut = o;
      kuyrukYaz();
    },
    etkin: () => {
      if (!veri) throw new Error("Excel dosyas\u0131 okunamad\u0131.");
      if (okumaHatasi) throw Object.assign(new Error(okumaHatasi), { kod: 1 });
      return bekleyen.length ? uygula(bytes, bekleyen).bytes : bytes;
    },
    kuyrugaEkle: (l, o) => {
      bekleyen = [...bekleyen, ...l];
      kayit.bulut = o;
      kuyrukYaz();
      if (l.length) {
        gunluk("bulut", l);
        yenile("uygulama");
        tik();
      }
    },
    belgeler: { liste: () => import_node_fs.default.readdirSync(BELGE).filter((f) => TUR[import_node_path.default.extname(f)] && !f.startsWith(".")), oku: (f) => import_node_fs.default.readFileSync(import_node_path.default.join(BELGE, import_node_path.default.basename(f))), yaz: (f, b) => {
      if (/^[\w-]+\.(jpg|png|webp|pdf)$/.test(f)) import_node_fs.default.writeFileSync(import_node_path.default.join(BELGE, f), b);
    } },
    sifre: () => guvenlik.sifre,
    uyar,
    degisti: () => {
      rev2++;
    }
  });
};
var bulutDosya = import_node_path.default.join(VERI, "bulut-kurulum.json");
var bagla0 = () => {
  if (!bulut) bagla();
};
var bulutBak = () => {
  if (!import_node_fs.default.existsSync(bulutDosya)) return;
  const y = jsonOku("bulut-kurulum.json", null);
  import_node_fs.default.unlinkSync(bulutDosya);
  if (!y?.adres) return;
  if (kayit.bulut?.adres !== y.adres || kayit.bulut?.anahtar !== y.anahtar) kayit.bulut = { ...kayit.bulut?.adres === y.adres ? kayit.bulut : {}, ...y };
  kuyrukYaz();
  if (!bulut) bagla();
};
sunucu.on("error", (e) => {
  console.error(e.code === "EADDRINUSE" ? `Zilpano zaten \xE7al\u0131\u015F\u0131yor: http://localhost:${PORT}` : e.message);
  process.exit(1);
});
tik();
if (!veri && okumaHatasi) console.error("Excel okunamad\u0131:", okumaHatasi);
setInterval(tik, 700);
bulutBak();
bagla0();
setInterval(bulutBak, 3e3);
sunucu.listen(PORT, () => {
  console.log(`
  ZILPANO \xE7al\u0131\u015F\u0131yor. Bu pencere a\xE7\u0131k kald\u0131k\xE7a uygulama da a\xE7\u0131k kal\u0131r.

  Bu bilgisayarda : http://localhost:${PORT}`);
  if (kayit.bulut) console.log(`  \u0130nternette      : ${kayit.bulut.adres}`);
  for (const a of adresler()) console.log(`  Evde telefonda  : ${a}`);
  console.log(`  Excel dosyas\u0131   : ${EXCEL}
`);
  otomatikKaydet();
  if (!arg.includes("--tarayici-yok") && WIN) (0, import_node_child_process.spawn)("cmd", ["/c", "start", "", `http://localhost:${PORT}`], { stdio: "ignore", windowsHide: true });
});
