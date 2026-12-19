
import assert from 'node:assert/strict';
import { createReadStream } from 'node:fs';
import { readFile, stat } from 'node:fs/promises';
import { createServer } from 'node:http';
import { join, extname, resolve, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const folder = fileURLToPath(new URL('.', import.meta.url));
const rw = process.argv.includes('--rw');
const edge = process.env.BANK_EDGE_PATH;
const driver = process.env.BANK_PLAYWRIGHT_MODULE;
const { chromium } = await import(driver ? pathToFileURL(driver).href : 'playwright-core');
const type = {
  '.html':'text/html; charset=utf-8', '.css':'text/css', '.js':'text/javascript',
  '.svg':'image/svg+xml', '.ttf':'font/ttf', '.woff2':'font/woff2',
  '.webp':'image/webp', '.wasm':'application/wasm', '.json':'application/json',
};
function serve(root, headers = {}) {
  return createServer(async (req, res) => {
  const pathname = new URL(req.url, 'http://127.0.0.1').pathname;
  const requested = decodeURIComponent(pathname.substring(1));
  const file = resolve(root, requested.endsWith('/') || !requested ? requested + 'index.html' : requested);
  if (!file.startsWith(root + sep)) { res.writeHead(404).end(); return; }
  try {
    if (!(await stat(file)).isFile()) throw new Error('File tidak tersedia');
    const rules = pathname.startsWith('/bank-sampah/aplikasi/') ? { 'X-Robots-Tag': 'noindex, nofollow' } : headers;
    res.writeHead(200, { ...rules, 'Content-Type':type[extname(file)] ?? 'application/octet-stream' });
    createReadStream(file).pipe(res);
  } catch {
    res.writeHead(404).end();
  }
  });
}
const portal = resolve(folder, rw ? 'target/rw/demo/bank-sampah' : 'dist');
const headerRules = await readFile(join(portal, '_headers'), 'utf8');
const csp = headerRules.match(/^\s*Content-Security-Policy: (.+)$/m)?.[1];
assert.ok(csp, 'Kebijakan keamanan portal harus tersedia dalam artefak.');
const server = serve(rw ? resolve(portal, '..') : portal, { 'Content-Security-Policy':csp });
const appServer = serve(resolve(folder, '../bank_sampah/build/web'));
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const origin = 'http://127.0.0.1:' + server.address().port + (rw ? '/bank-sampah/' : '');
const browser = await chromium.launch(edge ? { executablePath:edge } : { channel:'msedge' });
const output = process.env.BANK_SCREENSHOT_DIR;
try {
  for (const width of [360, 768, 1440]) {
    const page = await browser.newPage({ viewport:{ width, height:900 } });
    const errors = [];
    const wasmResponse = page.waitForResponse((response) => response.url().endsWith('/portal_bg.wasm'));
    page.on('pageerror', (error)=>errors.push(error.message));
    await page.goto(origin);
    assert.ok((await wasmResponse).ok());
    await page.locator('#schedule-data h3').waitFor();
    await page.locator('#reports-data strong').first().waitFor();
    await page.getByText('Minyak jelantah', {exact:true}).waitFor();
    assert.equal(await page.evaluate(() => document.documentElement.scrollWidth), width);
    assert.equal(await page.locator('.hero-image img').evaluate((img)=>img.complete&&img.naturalWidth>0), true);
    assert.equal(await page.locator('a[href*="play.google.com"]').count(), 0);
    if (rw) {
      assert.equal(await page.getByRole('link',{name:'Buka aplikasi web'}).getAttribute('href'), 'aplikasi/');
    }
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
  await privatePage.route('**/config.json', (route) => route.fulfill({
    json:{mode:'production',supabaseUrl:'https://example.test',publishableKey:'sb_publishable_test'},
  }));
  let available = false;
  let scheduleStart;
  const day = 86_400_000;
  const schedule = [
    {lokasi:'Depo Uji Lama', mulai:new Date(Date.now() - 2 * day).toISOString(), status:'terjadwal'},
    {lokasi:'Depo Uji Berikutnya', mulai:new Date(Date.now() + 2 * day).toISOString(), status:'terjadwal'},
  ];
  const reports = [
    {periode:'2026-11-01', revisi:2, terbit:'2026-12-01T00:00:00Z',
      agregat:{total_setoran:14, nilai_penjualan:'240000', penerimaan:'185000'}},
    {periode:'2026-10-01', revisi:1, terbit:'2026-11-01T00:00:00Z',
      agregat:{total_setoran:10, nilai_penjualan:'9999999999999999', penerimaan:'5'}},
  ];
  await privatePage.route('https://example.test/rest/v1/**', (route) => {
    const url = new URL(route.request().url());
    const headers = {'access-control-allow-origin':'*'};
    if (!available && url.pathname.endsWith('/jadwal_publik')) {
      return route.fulfill({status:503, headers, body:'Tidak tersedia'});
    }
    if (url.pathname.endsWith('/jadwal_publik')) {
      scheduleStart = url.searchParams.get('mulai')?.slice(4);
      return route.fulfill({headers, json:schedule.filter((row) => row.mulai >= scheduleStart)});
    }
    return route.fulfill({headers, json:url.pathname.endsWith('/laporan_publik') ? reports : []});
  });
  await privatePage.goto(origin);
  const retry = privatePage.locator('#schedule-data').getByRole('button',{name:'Coba lagi'});
  await retry.waitFor();
  assert.equal(await privatePage.locator('#simulation').isVisible(),false);
  assert.equal(await privatePage.getByText('Depo Vila Bukit Tidar',{exact:true}).count(),0);
  available = true;
  await retry.click();
  await privatePage.getByText('Depo Uji Berikutnya',{exact:true}).waitFor();
  assert.ok(Date.parse(scheduleStart) > Date.now() - day);
  assert.equal(await privatePage.getByText('Depo Uji Lama',{exact:true}).count(),0);
  await privatePage.getByText('November 2026',{exact:true}).first().waitFor();
  await privatePage.getByLabel('Periode laporan').selectOption('1');
  await privatePage.getByText('Rp9.999.999.999.999.999',{exact:true}).waitFor();
  await privatePage.close();
  console.log('Lulus: WebAssembly dan CSP, portal 360/768/1440 px, jadwal berikutnya, laporan, dan pemulihan setelah API gagal.');

  if (process.argv.includes('--dashboard') || rw) {
    if (rw) {
      const phone = await browser.newPage({viewport:{width:360,height:800}});
      const errors = [];
      phone.on('pageerror', error => errors.push(error.message));
      await phone.goto(origin);
      const photo = phone.waitForResponse(response => response.url().endsWith('/assets/assets/depo.webp'));
      await phone.getByRole('link',{name:'Buka aplikasi web'}).click();
      const access = phone.locator('flt-semantics-placeholder');
      await access.waitFor({state:'attached',timeout:45000});
      await access.evaluate(el => el.click());
      const resident = phone.getByRole('button',{name:/^Warga /});
      await resident.waitFor();
      assert.ok((await photo).ok());
      if (output) {
        await phone.waitForLoadState('networkidle');
        await phone.screenshot({path:join(output,'akses-360.png')});
      }
      await resident.click();
      await phone.getByText('Depo Vila Bukit Tidar',{exact:false}).first().waitFor();
      if (output) await phone.screenshot({path:join(output,'warga-360.png')});
      await phone.reload();
      await phone.locator('flt-semantics-placeholder').waitFor({state:'attached',timeout:45000});
      assert.deepEqual(errors,[]);
      await phone.close();
      console.log('Lulus: akses warga dari /bank-sampah/, jadwal, dan muat ulang aplikasi pada 360 px.');
    }
    if (!rw) await new Promise((done) => appServer.listen(0, '127.0.0.1', done));
    const desktop = await browser.newPage({viewport:{width:1440,height:975}});
    // Pembayaran contoh terjadi sesudah penyerahan pagi pada hari yang sama.
    await desktop.clock.install({time:new Date('2026-12-06T12:00:00+07:00')});
    const errors = [];
    desktop.on('pageerror', (error)=>errors.push(error.message));
    const coreWasm = desktop.waitForResponse((response) => response.url().endsWith('/bank_sampah_core.wasm'));
    if (rw) {
      await desktop.goto(origin);
      await desktop.getByRole('link',{name:'Buka aplikasi web'}).click();
      assert.equal(desktop.url(), origin + 'aplikasi/');
    } else {
      await desktop.goto('http://127.0.0.1:' + appServer.address().port);
    }
    assert.ok((await coreWasm).ok());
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

    await desktop.getByRole('button',{name:'Penjualan',exact:true}).click();
    await desktop.getByRole('button',{name:'Catat pembayaran',exact:true}).first().click();
    const nominal = desktop.getByRole('textbox',{name:'Nominal diterima'});
    const save = desktop.getByRole('button',{name:'Simpan',exact:true});
    await nominal.click();
    await desktop.keyboard.insertText('8001');
    await desktop.getByRole('textbox',{name:'Referensi bukti bayar'}).click();
    await desktop.keyboard.insertText('Bukti uji Rust');
    await save.click();
    await desktop.getByText('Nominal melebihi sisa tagihan.').first().waitFor();
    await nominal.click();
    await desktop.keyboard.press('Control+A');
    await desktop.keyboard.insertText('5000');
    await save.click();
    await desktop.getByText('Rp3.000',{exact:true}).first().waitFor();

    await desktop.getByRole('button',{name:'Laporan',exact:true}).click();
    const download = desktop.waitForEvent('download');
    await desktop.getByRole('button',{name:'Unduh CSV',exact:true}).first().click();
    const csv = await readFile(await (await download).path(), 'utf8');
    assert.match(csv, /^\uFEFF"Periode","\d{4}-\d{2}-01"\r\n/);
    assert.match(csv, /"Penerimaan \(Rp\)","17000"/);
    assert.deepEqual(errors,[]);
    console.log('Lulus: dashboard memuat modul Rust, membuka stok, memvalidasi pembayaran, dan mengunduh CSV.');
    await desktop.close();
  }
} finally {
  await browser.close();
  await new Promise((done)=>server.close(done));
  if (appServer.listening) await new Promise((done)=>appServer.close(done));
}
