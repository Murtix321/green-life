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

// src/buluta-kur.js
var import_node_child_process = require("node:child_process");
var import_node_crypto = __toESM(require("node:crypto"));
var import_node_fs = __toESM(require("node:fs"));
var import_node_os = __toESM(require("node:os"));
var import_node_path = __toESM(require("node:path"));
var KOK = __dirname;
var EXCEL = import_node_path.default.resolve(KOK, process.argv.slice(2).find((a) => a.endsWith(".xlsx")) || "Apartman.xlsx");
var VERI = import_node_path.default.join(import_node_path.default.dirname(EXCEL), "zilpano-veri", import_node_path.default.basename(EXCEL, ".xlsx"));
var bit = (m, k = 1) => {
  console.log("\n  " + m + "\n");
  process.exit(k);
};
var oku = (f) => {
  try {
    return JSON.parse(import_node_fs.default.readFileSync(f, "utf8"));
  } catch {
    return null;
  }
};
var w = (a, o = {}) => (0, import_node_child_process.spawnSync)("npx", ["--yes", "wrangler@4", ...a], { cwd: import_node_path.default.join(KOK, "bulut"), stdio: "inherit", shell: process.platform === "win32", ...o, env: { ...process.env, WRANGLER_SEND_METRICS: "false", ...o.env || {} } });
(async () => {
  if (+process.versions.node.split(".")[0] < 22) bit("Bulut kurulumu i\xE7in Node.js 22 veya \xFCst\xFC gerekiyor. https://nodejs.org adresinden LTS s\xFCr\xFCm\xFCn\xFC kurun.");
  if (!oku(import_node_path.default.join(VERI, "guvenlik.json"))?.sifre) bit("\xD6nce BASLAT ile Zilpano'yu a\xE7\u0131p y\xF6netici \u015Fifrenizi belirleyin, sonra bunu yeniden \xE7al\u0131\u015Ft\u0131r\u0131n.");
  const eski = oku(import_node_path.default.join(VERI, "kuyruk.json"))?.bulut, anahtar = eski?.anahtar || import_node_crypto.default.randomBytes(32).toString("base64url");
  console.log('\n  1/3  Cloudflare hesab\u0131\n  Taray\u0131c\u0131 a\xE7\u0131lacak. Hesab\u0131n\u0131z yoksa \xFCcretsiz a\xE7\u0131n, sonra "Allow" d\xFC\u011Fmesine bas\u0131n.\n');
  if (w(["whoami"], { stdio: "ignore" }).status || !/"loggedIn":\s*true/.test(String(w(["whoami", "--json"], { stdio: "pipe" }).stdout))) {
    if (w(["login"]).status) bit("Giri\u015F tamamlanmad\u0131. Yeniden denemek i\xE7in bu dosyaya tekrar \xE7ift t\u0131klay\u0131n.");
  }
  console.log(`
  2/3  Uygulama y\xFCkleniyor
  "workers.dev subdomain" sorulursa Enter'a bas\u0131p k\u0131sa bir ad yaz\u0131n. Adresinizin bir par\xE7as\u0131 olur.
`);
  const gec = import_node_fs.default.mkdtempSync(import_node_path.default.join(import_node_os.default.tmpdir(), "zilpano-")), cikti = import_node_path.default.join(gec, "c.json"), gizli = import_node_path.default.join(gec, "g.json");
  let s;
  try {
    import_node_fs.default.writeFileSync(gizli, JSON.stringify({ ZILPANO_ANAHTAR: anahtar }), { mode: 384 });
    s = w(["deploy", "--secrets-file", process.platform === "win32" ? `"${gizli}"` : gizli], { env: { WRANGLER_OUTPUT_FILE_PATH: cikti } });
  } finally {
    import_node_fs.default.rmSync(gizli, { force: true });
  }
  const d = import_node_fs.default.existsSync(cikti) ? import_node_fs.default.readFileSync(cikti, "utf8").split("\n").filter(Boolean).map((x) => JSON.parse(x)).find((x) => x.type === "deploy") : null;
  import_node_fs.default.rmSync(gec, { recursive: true, force: true });
  if (s.status || !d) bit("Y\xFCkleme tamamlanmad\u0131. Yukar\u0131daki mesaj\u0131 Claude'a g\xF6nderin.");
  let adres = (d.targets || []).find((t) => /workers\.dev/.test(t)) || d.targets?.[0];
  if (!adres) bit("Uygulama y\xFCklendi ama adresi al\u0131namad\u0131. Yukar\u0131daki \xE7\u0131kt\u0131y\u0131 Claude'a g\xF6nderin.");
  adres = (adres.startsWith("http") ? adres : "https://" + adres).replace(/\/$/, "");
  console.log("\n  3/3  Excel ba\u011Flan\u0131yor\n  Yeni adresin a\xE7\u0131lmas\u0131 bir iki dakika s\xFCrebilir.\n");
  let tamam = false;
  for (let i = 0; i < 36 && !tamam; i++) {
    try {
      const r = await fetch(adres + "/api/bilgi", { signal: AbortSignal.timeout(8e3) });
      tamam = r.ok && "kurulu" in await r.json();
    } catch {
    }
    if (!tamam) await new Promise((o) => setTimeout(o, 5e3));
  }
  const f = import_node_path.default.join(VERI, "bulut-kurulum.json");
  import_node_fs.default.writeFileSync(f, JSON.stringify({ adres, anahtar }), { mode: 384 });
  if (!tamam) bit(`Uygulama y\xFCklendi: ${adres}
  Ama bu bilgisayardan a\xE7\u0131lamad\u0131. \u0130nternet sa\u011Flay\u0131c\u0131n\u0131z workers.dev adreslerini engelliyor olabilir. Adresi telefonda mobil veriyle deneyin.`);
  bit(`HAZIR. Uygulaman\u0131z: ${adres}
  Ayn\u0131 y\xF6netici \u015Fifresiyle girin. BASLAT a\xE7\u0131kken Excel dosyan\u0131z bu adresle e\u015Fitlenir.`, 0);
})().catch((e) => bit(e.message));
