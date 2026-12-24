// Zilpano'yu kullanıcının kendi ücretsiz Cloudflare hesabına kurar ve Excel dosyasını bağlar.
import { spawnSync } from 'node:child_process'; import crypto from 'node:crypto'; import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path';
const KOK = __dirname, EXCEL = path.resolve(KOK, process.argv.slice(2).find(a => a.endsWith('.xlsx')) || 'Apartman.xlsx'), VERI = path.join(path.dirname(EXCEL), 'zilpano-veri', path.basename(EXCEL, '.xlsx'));
const bit = (m, k = 1) => { console.log('\n  ' + m + '\n'); process.exit(k); }, oku = f => { try { return JSON.parse(fs.readFileSync(f, 'utf8')); } catch { return null; } };
const w = (a, o = {}) => spawnSync('npx', ['--yes', 'wrangler@4', ...a], { cwd: path.join(KOK, 'bulut'), stdio: 'inherit', shell: process.platform === 'win32', ...o, env: { ...process.env, WRANGLER_SEND_METRICS: 'false', ...(o.env || {}) } });
(async () => {
  if (+process.versions.node.split('.')[0] < 22) bit('Bulut kurulumu için Node.js 22 veya üstü gerekiyor. https://nodejs.org adresinden LTS sürümünü kurun.');
  if (!oku(path.join(VERI, 'guvenlik.json'))?.sifre) bit('Önce BASLAT ile Zilpano\'yu açıp yönetici şifrenizi belirleyin, sonra bunu yeniden çalıştırın.');
  const eski = oku(path.join(VERI, 'kuyruk.json'))?.bulut, anahtar = eski?.anahtar || crypto.randomBytes(32).toString('base64url');
  console.log('\n  1/3  Cloudflare hesabı\n  Tarayıcı açılacak. Hesabınız yoksa ücretsiz açın, sonra "Allow" düğmesine basın.\n');
  if (w(['whoami'], { stdio: 'ignore' }).status || !/"loggedIn":\s*true/.test(String(w(['whoami', '--json'], { stdio: 'pipe' }).stdout))) if (w(['login']).status) bit('Giriş tamamlanmadı. Yeniden denemek için bu dosyaya tekrar çift tıklayın.');
  console.log('\n  2/3  Uygulama yükleniyor\n  "workers.dev subdomain" sorulursa Enter\'a basıp kısa bir ad yazın. Adresinizin bir parçası olur.\n');
  const gec = fs.mkdtempSync(path.join(os.tmpdir(), 'zilpano-')), cikti = path.join(gec, 'c.json'), gizli = path.join(gec, 'g.json');
  let s; try { fs.writeFileSync(gizli, JSON.stringify({ ZILPANO_ANAHTAR: anahtar }), { mode: 0o600 }); s = w(['deploy', '--secrets-file', process.platform === 'win32' ? `"${gizli}"` : gizli], { env: { WRANGLER_OUTPUT_FILE_PATH: cikti } }); } finally { fs.rmSync(gizli, { force: true }); }
  const d = fs.existsSync(cikti) ? fs.readFileSync(cikti, 'utf8').split('\n').filter(Boolean).map(x => JSON.parse(x)).find(x => x.type === 'deploy') : null; fs.rmSync(gec, { recursive: true, force: true });
  if (s.status || !d) bit('Yükleme tamamlanmadı. Yukarıdaki mesajı Claude\'a gönderin.');
  let adres = (d.targets || []).find(t => /workers\.dev/.test(t)) || d.targets?.[0]; if (!adres) bit('Uygulama yüklendi ama adresi alınamadı. Yukarıdaki çıktıyı Claude\'a gönderin.'); adres = (adres.startsWith('http') ? adres : 'https://' + adres).replace(/\/$/, '');
  console.log('\n  3/3  Excel bağlanıyor\n  Yeni adresin açılması bir iki dakika sürebilir.\n');
  let tamam = false; for (let i = 0; i < 36 && !tamam; i++) { try { const r = await fetch(adres + '/api/bilgi', { signal: AbortSignal.timeout(8000) }); tamam = r.ok && 'kurulu' in await r.json(); } catch { } if (!tamam) await new Promise(o => setTimeout(o, 5000)); }
  const f = path.join(VERI, 'bulut-kurulum.json'); fs.writeFileSync(f, JSON.stringify({ adres, anahtar }), { mode: 0o600 });
  if (!tamam) bit(`Uygulama yüklendi: ${adres}\n  Ama bu bilgisayardan açılamadı. İnternet sağlayıcınız workers.dev adreslerini engelliyor olabilir. Adresi telefonda mobil veriyle deneyin.`);
  bit(`HAZIR. Uygulamanız: ${adres}\n  Aynı yönetici şifresiyle girin. BASLAT açıkken Excel dosyanız bu adresle eşitlenir.`, 0);
})().catch(e => bit(e.message));
