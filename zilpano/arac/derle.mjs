import { build } from 'esbuild'; import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const K = path.join(path.dirname(fileURLToPath(import.meta.url)), '..'); process.chdir(K); fs.mkdirSync('uygulama', { recursive: true });
await build({ entryPoints: ['src/sunucu.js'], bundle: true, platform: 'node', target: 'node18', outfile: 'sunucu.js', minify: false, legalComments: 'inline' });
await build({ entryPoints: ['arayuz/uygulama.js'], bundle: true, target: 'es2022', outfile: 'uygulama/uygulama.js', minify: true, loader: { '.woff2': 'file', '.woff': 'empty' }, assetNames: 'yazi-[name]' });
for (const f of ['index.html', 'simge.svg', 'manifest.webmanifest', 'simge-180.png', 'simge-512.png', '_headers']) if (fs.existsSync('arayuz/' + f)) fs.copyFileSync('arayuz/' + f, 'uygulama/' + f);
await build({ entryPoints: ['src/bulut.js'], bundle: true, format: 'esm', target: 'es2022', outfile: 'bulut/isci.js', external: ['node:*', 'cloudflare:*'] });
await build({ entryPoints: ['src/buluta-kur.js'], bundle: true, platform: 'node', target: 'node18', outfile: 'buluta-kur.js' });
// tek dosyalık deneme sayfası
fs.mkdirSync('.gecici', { recursive: true });
await build({ entryPoints: { d: 'arac/deneme.js', u: 'arayuz/uygulama.js' }, bundle: true, target: 'es2022', outdir: '.gecici', minify: true, alias: { 'zilpano-ornek-veri': path.resolve(process.env.DENEME_VERI || 'sablon/ornek.xlsx') }, loader: { '.xlsx': 'binary', '.svg': 'dataurl', '.woff2': 'dataurl', '.woff': 'empty' } });
const o = f => fs.readFileSync('.gecici/' + f, 'utf8'), js = f => o(f).replace(/<\/script/gi, '<\\/script');
fs.writeFileSync('.gecici/deneme.html', `<!DOCTYPE html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Zilpano Deneme</title><meta name="claude:search" content="Apartman yönetim uygulamasının deneme sürümü. Aidat, ödeme, gider, veresiye, kasa sayımı ve duyuru ekranları uydurma verilerle denenir; Excel dosyası yüklenebilir. Lacivert zil panosu görünümlü aidat takip defteri."><style>${o('u.css')}</style></head><body><div id="kok"></div><div id="yazdir"></div><div id="bildirim" role="status" aria-live="polite"></div><script>${js('d.js')}</script><script>${js('u.js')}</script></body></html>`);
