
import assert from 'node:assert/strict';
import { createReadStream } from 'node:fs';
import { stat } from 'node:fs/promises';
import { createServer } from 'node:http';
import { join, extname, resolve, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const folder = fileURLToPath(new URL('.', import.meta.url));
const edge = process.env.BANK_EDGE_PATH;
const driver = process.env.BANK_PLAYWRIGHT_MODULE;
const { chromium } = await import(driver ? pathToFileURL(driver).href : 'playwright-core');
const type = {
  '.html':'text/html; charset=utf-8', '.css':'text/css', '.js':'text/javascript',
  '.svg':'image/svg+xml', '.ttf':'font/ttf', '.woff2':'font/woff2',
  '.webp':'image/webp', '.wasm':'application/wasm', '.json':'application/json',
};
function serve(root) {
  return createServer(async (req, res) => {
  const pathname = new URL(req.url, 'http://127.0.0.1').pathname;
  const requested = decodeURIComponent(pathname.substring(1));
  const file = resolve(root, requested || 'index.html');
  if (!file.startsWith(root + sep)) { res.writeHead(404).end(); return; }
  try {
    if (!(await stat(file)).isFile()) throw new Error('File tidak tersedia');
    res.writeHead(200, { 'Content-Type':type[extname(file)] ?? 'application/octet-stream' });
    createReadStream(file).pipe(res);
  } catch {
    res.writeHead(404).end();
  }
  });
}
const server = serve(resolve(folder));
const appServer = serve(resolve(folder, '../bank_sampah/build/web'));
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const origin = 'http://127.0.0.1:' + server.address().port;
const browser = await chromium.launch(edge ? { executablePath:edge } : { channel:'msedge' });
const output = process.env.BANK_SCREENSHOT_DIR;
try {
  for (const width of [360, 768, 1440]) {
    const page = await browser.newPage({ viewport:{ width, height:900 } });
    const errors = [];
    page.on('pageerror', (error)=>errors.push(error.message));
    await page.goto(origin);
    await page.locator('#schedule-data h3').waitFor();
    await page.locator('#reports-data strong').first().waitFor();
    await page.getByText('Minyak jelantah', {exact:true}).waitFor();
    assert.equal(await page.evaluate(() => document.documentElement.scrollWidth), width);
    assert.equal(await page.locator('.hero-image img').evaluate((img)=>img.complete&&img.naturalWidth>0), true);
    await page.getByRole('link',{name:'Lihat jadwal timbang'}).click();
    assert.ok(page.url().endsWith('#jadwal'));
    const text = await page.locator('#utama').innerText();
    assert.match(text, /24/);
    assert.doesNotMatch(text, /KL-00|Ani Rahma|Nomor anggota/i);
    assert.deepEqual(errors, []);
    if (output) {
      await page.evaluate(() => window.scrollTo(0, 0));
      await page.screenshot({ path:join(output,'portal-'+width+'.png'), fullPage:true });
    }
    await page.close();
  }
  const privatePage = await browser.newPage({viewport:{width:360,height:820}});
  await privatePage.route('**/config.js', (route) => route.fulfill({
    contentType:'text/javascript',
    body:"window.BANK_PORTAL={mode:'production',supabaseUrl:'https://example.test',publishableKey:'sb_publishable_test'};",
  }));
  await privatePage.route('https://example.test/rest/v1/**', (route) => route.fulfill({
    status:503, headers:{'access-control-allow-origin':'*'}, body:'Tidak tersedia',
  }));
  await privatePage.goto(origin);
  await privatePage.locator('#schedule-data').getByRole('button',{name:'Coba lagi'}).waitFor();
  assert.equal(await privatePage.locator('#simulation').isVisible(),false);
  assert.equal(await privatePage.getByText('Depo Vila Bukit Tidar',{exact:true}).count(),0);
  await privatePage.close();
  console.log('Lulus: portal 360, 768, dan 1440 px, navigasi, foto, data publik, dan kondisi layanan gagal.');

  if (process.argv.includes('--dashboard')) {
    await new Promise((done) => appServer.listen(0, '127.0.0.1', done));
    const desktop = await browser.newPage({viewport:{width:1440,height:975}});
    const errors = [];
    desktop.on('pageerror', (error)=>errors.push(error.message));
    await desktop.goto('http://127.0.0.1:' + appServer.address().port);
    const access = desktop.locator('flt-semantics-placeholder');
    await access.waitFor({state:'attached',timeout:45000});
    await desktop.waitForFunction(() => document.querySelector('flt-glass-pane')?.shadowRoot?.querySelector('canvas'),
      undefined, {timeout:45000});
    await desktop.evaluate(() => document.fonts.ready);
    if (output) await desktop.screenshot({path:join(output,'dashboard-login.png')});
    await access.evaluate((element) => element.click());
    await access.waitFor({state:'detached',timeout:4000});
    await desktop.getByRole('button',{name:/^Bendahara /}).click({timeout:20000});
    await desktop.getByRole('button',{name:/^Setoran tercatat /}).waitFor();
    assert.match(await desktop.locator('body').ariaSnapshot(), /Ringkasan operasional/);
    if (output) await desktop.screenshot({path:join(output,'dashboard-1440.png')});
    await desktop.getByRole('button',{name:'Stok material',exact:true}).click();
    await desktop.getByRole('button',{name:'Catat stok awal'}).waitFor();
    assert.match(await desktop.locator('body').ariaSnapshot(), /Kardus/);
    assert.deepEqual(errors,[]);
    console.log('Lulus: dashboard build release membuka alur Bendahara dan stok material.');
    await desktop.close();
  }
} finally {
  await browser.close();
  await new Promise((done)=>server.close(done));
  if (appServer.listening) await new Promise((done)=>appServer.close(done));
}
