import assert from 'node:assert/strict';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { chromium } from 'playwright-core';
import ExcelJS from 'exceljs';
import { serve } from './server.mjs';
const { url, close } = await serve();
const browser = await chromium.launch({ channel: 'msedge' });
const out = 'target/uji-rw11';
await mkdir(out, { recursive: true });
try {
  const p = await browser.newPage({ viewport: { width: 1440, height: 940 } });
  const errors = [];
  p.on('pageerror', (e) => {
    errors.push(e.message);
    console.error(e.message);
  });
  p.setDefaultTimeout(22000);
  const shot = async (name) => {
    await p.evaluate(() => document.fonts.ready);
    await p.screenshot({ path: out + '/' + name + '.png', animations: 'disabled' });
  };
  const click = (name) => p.getByRole('button', { name, exact: true }).first().click();
  const nav = async (name) => {
    if (!(await p.getByRole('navigation').isVisible())) await click('Menu');
    await p.getByRole('navigation').getByText(name, { exact: true }).click();
  };
  const visible = (name) => p.getByText(name, { exact: true }).first().waitFor();
  const role = async (v, h) => {
    await p.locator('#who').selectOption(v);
    await p.getByRole('heading', { name: h, exact: true, level: 1 }).waitFor();
  };
  const excel = async () => {
    const wait = p.waitForEvent('download');
    await click('Unduh Excel');
    const file = await wait;
    const book = new ExcelJS.Workbook();
    await book.xlsx.load(await readFile(await file.path()));
    return book;
  };
  await p.goto(url);
  await p.getByText('Botol PET · Rp3.000/kg', { exact: true }).waitFor();
  await shot('portal');
  assert.doesNotMatch(await p.locator('main').innerText(), /N-001|Rp20.500|S-001|Bodong/);
  await p.getByRole('link', { name: 'Layanan nasabah & pengurus' }).click();
  await visible('675 kg');
  await p.locator('select[name=doc]').waitFor();
  await visible('Rp1.637.400');
  await visible('Perlu konfirmasi nama');
  await p.screenshot({ path: out + '/desktop.png' });
  await p.emulateMedia({ media: 'print' });
  await visible('675 kg');
  assert.equal(await p.locator('tfoot td').nth(5).innerText(), 'Rp1.637.400');
  await p.pdf({ path: out + '/arsip.pdf', preferCSSPageSize: true });
  await p.emulateMedia({ media: 'screen' });
  const archive = await excel();
  assert.equal(archive.worksheets.length, 1);
  const s = archive.worksheets[0];
  assert.deepEqual(
    ['E20', 'G20', 'H20', 'I20'].map((k) => s.getCell(k).value),
    [675, 1637400, 1637400, 0],
  );
  for (let i = 9; i < 20; i++)
    assert.equal(s.getCell('E' + i).value * s.getCell('F' + i).value, s.getCell('H' + i).value);
  console.log('Arsip, tampilan cetak, 11 baris Excel dan total cocok.');
  await p.locator('#pesan').waitFor({ state: 'hidden' });
  for (const width of [768, 360, 320]) {
    await p.setViewportSize({ width, height: 820 });
    assert.equal(await p.evaluate(() => document.documentElement.scrollWidth), width);
    if (width === 360) await p.screenshot({ path: out + '/mobile.png' });
  }
  await click('Impor arsip');
  await click('Muat contoh 27 Oktober');
  await p.waitForFunction(() => document.querySelector('textarea')?.value.includes('Duplek'));
  await click('Pratinjau');
  await p.locator('dialog input[type=checkbox]').check();
  await click('Setujui dan simpan');
  await visible('Dokumen sudah ada. Arsip asli tetap utuh.');
  await click('Tutup');
  await click('Setoran Terverifikasi');
  await p.locator('select[name=rt]').selectOption('01');
  await visible('9 kg');
  const filtered = await excel();
  const detail = filtered.getWorksheet('Detail Setoran');
  assert.equal(detail.rowCount, 11);
  assert.deepEqual(
    [6, 9, 11]
      .map((c) => [9, 10, 11].map((i) => detail.getRow(i).getCell(c).value))
      .map((a, i) => (i ? a.reduce((n, v) => n + v, 0) : a)),
    [['01', '01', '01'], 9, 16500],
  );
  await nav('Laporan Bulanan');
  await visible('Rp58.500');
  await visible('Rp123.000');
  assert.equal((await excel()).worksheets.length, 7);
  await p.setViewportSize({width: 1380, height: 960});
  await shot('bulanan');
  await role('rt02', 'Daftar Setoran');
  await visible('S-003');
  await visible('S-004');
  assert.doesNotMatch(await p.locator('main').innerText(), /S-001|S-002|Siti|Rina/);
  await role('rina', 'Saldo Saya');
  await visible('S-002');
  assert.doesNotMatch(await p.locator('main').innerText(), /S-001|N-001|Siti/);
  assert.equal(await p.getByText('Log Perubahan').count(), 0);
  await p.setViewportSize({width: 390, height: 844});
  console.log('320/360/768/1440 px, impor ulang, RT 01, tiga rincian dan tujuh lembar bulanan lulus.');
  await role('siti', 'Saldo Saya');
  await visible('Rp20.500');
  await shot('awal');
  await click('S-001');
  await click('Laporkan Kesalahan');
  await p.locator('[name=alasan]').fill('Cek kardus');
  await click('Kirim laporan');
  await p.locator('dialog').waitFor({ state: 'hidden' });
  await p.setViewportSize({width: 1360, height: 1000});
  await role('rt01', 'Daftar Setoran');
  await click('Catat Setoran');
  await p.locator('[name=query]').fill('siti');
  await p.locator('[name=nasabah]').selectOption('N-001');
  const jenis = p.locator('.material select').first();
  const pilihan = await jenis.locator('option').allTextContents();
  const arsip = JSON.parse(await readFile('demo/arsip.json', 'utf8'));
  assert.equal(arsip.baris.length, 11);
  for (const { jenis: nama } of arsip.baris)
    assert.equal(pilihan.filter((n) => n === nama).length, 1, nama);
  await jenis.selectOption('Duplek');
  await p.getByText(/Tarif belum tersedia/).first().waitFor({ timeout: 4000 });
  await jenis.selectOption('Botol PET');
  console.log('11 jenis rekap tersedia tanpa duplikat dan tanpa mengambil tarif lama.');
  await p.locator('[name=kg]').fill('2,5');
  await click('Tambah Jenis');
  await p.locator('.material select').last().selectOption('Kardus');
  await p.locator('[name=kg]').last().fill('3');
  await p.locator('[name=review]').check();
  await shot('setor');
  await p.context().setOffline(true);
  await click('Simpan setoran');
  await p.getByText(/Koneksi terputus/).waitFor();
  assert.equal(await p.locator('[name=kg]').first().inputValue(), '2,5');
  await p.context().setOffline(false);
  await click('Simpan setoran');
  await visible('S-005');
  await click('Kirim ke RW');
  await p.locator('dialog input[type=checkbox]').first().check();
  await click('Kirim bukti');
  await p.locator('dialog').waitFor({ state: 'hidden' });
  await role('siti', 'Saldo Saya');
  assert.deepEqual(await p.locator('dl.summary dd').allInnerTexts(), ['Rp20.500', 'Rp12.000']);
  await p.setViewportSize({width: 390, height: 844});
  await shot('tunda');
  await p.setViewportSize({width: 1360, height: 950});
  await role('rw', 'Rekap per Jenis');
  await nav('Serah Terima');
  await click('Periksa kiriman');
  for (const field of await p.locator('dialog input[inputmode=decimal]').all()) {
    await field.fill((await field.locator('..').innerText()).includes('Kardus') ? '3' : '2.5');
  }
  await p.locator('[name=review]').check();
  await shot('periksa');
  await click('Simpan pemeriksaan');
  await p.locator('dialog').waitFor({ state: 'hidden' });
  await role('siti', 'Saldo Saya');
  await visible('Rp32.500');
  await p.setViewportSize({width: 390, height: 844});
  await p.locator('#pesan').waitFor({ state: 'hidden' });
  await p.screenshot({ path: out + '/saldo.png' });
  await p.setViewportSize({width: 1360, height: 950});
  await role('bendahara', 'Penjualan');
  await click('Catat penjualan');
  await p.locator('input[name=pembeli]').fill('Pengepul uji');
  await p.locator('input[name=jam]').fill('10:00');
  await p.locator('input[name=kg]').fill('1');
  await p.locator('input[name=harga]').fill('4000');
  await p.locator('[name=review]').check();
  await click('Simpan penjualan');
  await click('Catat pembayaran');
  await p.locator('input[name=jam]').fill('11:00');
  await p.locator('input[name=nilai]').fill('2500');
  await p.locator('input[name=ref]').fill('UJI-JUAL-01');
  await p.locator('input[name=dibayar]').check();
  await click('Simpan');
  await p.locator('dialog').waitFor({ state: 'hidden' });
  await visible('Rp1.500');
  await shot('jual');
  await nav('Buku Kas');
  await visible('Rp125.500');
  await click('Penarikan');
  await p.locator('select[name=nasabah]').selectOption('N-001');
  await p.locator('input[name=nilai]').fill('10000');
  await p.locator('input[name=ref]').fill('UJI-TARIK-01');
  await p.locator('input[name=penerima]').fill('Siti');
  await p.locator('input[name=sumber]').fill('Tunai');
  await p.locator('input[name=dibayar]').check();
  await click('Catat pembayaran');
  await p.locator('dialog').waitFor({ state: 'hidden' });
  await visible('Rp115.500');
  await shot('kas');
  assert.deepEqual(
    (await excel()).worksheets.map((s) => s.name),
    ['Buku Kas'],
  );
  await role('siti', 'Saldo Saya');
  assert.deepEqual(await p.locator('dl.summary dd').allInnerTexts(), ['Rp22.500', 'Rp0']);
  await shot('akhir');
  await role('rw', 'Rekap per Jenis');
  await nav('Log Perubahan');
  const filterLog = (q) => p.locator('[name=logQuery]').fill(q);
  const rows = p.locator('#logResults summary');
  await filterLog('UJI-TARIK-01');
  assert.match(await rows.first().innerText(), /Bendahara/);
  await filterLog('UJI-JUAL-01');
  assert.match(await rows.first().innerText(), /Rp2.500/);
  await filterLog('s-005');
  const log = await rows.allInnerTexts();
  assert.match(log.join(' '), /Petugas RT 01/);
  assert.match(log.join(' '), /Pengurus RW/);
  assert.match(log.join(' '), /→ Disahkan/);
  await shot('log');
  await rows.filter({hasText: '→ Disahkan'}).first().click();
  const after = p.locator('#logResults details[open] pre').last();
  assert.equal(JSON.parse(await after.innerText()).kode, 'S-005');
  await writeFile(out + '/jejak.txt', log.join('\n\n') + '\n', 'utf8');
  await p.setViewportSize({width: 320, height: 740});
  assert.equal(await p.evaluate(() => document.documentElement.scrollWidth), 320);
  await filterLog('bukti-tidak-ada');
  await visible('Tidak ada perubahan yang cocok.');
  await p.goto(url + 'layanan/?akun=siti&menu=log');
  await p.getByRole('heading', {name:'Saldo Saya', level:1}).waitFor();
  assert.equal(await p.locator('#logResults').count(), 0);
  await p.goto(url + 'layanan/?akun=rw&menu=log&bukti=S-001');
  await rows.first().waitFor();
  assert.equal(await p.locator('[name=logQuery]').inputValue(), 'S-001');
  console.log('Enam akun latihan, status tertunda, pelunasan sebagian, kas, saldo akhir dan log per bukti lulus.');
  // Seluruh panggilan Auth di bawah dijawab di proses tes, tanpa akun eksternal.
  const api = 'https://qa.invalid';
  let googleLogin = false;
  await p.route('**/config.json', r => r.fulfill({json: {
    mode:'staging', googleLogin, supabaseUrl:api, publishableKey:'sb_publishable_dummy'
  }}));
  const data = await (await p.request.post(url + 'rpc', {data:{who:'siti',name:'baca_rw'}})).json();
  let expired = false, logout = false, challenge;
  const { createHash } = await import('node:crypto');
  await p.route(api + '/**', async r => {
    const req = r.request();
    const path = new URL(req.url()).pathname;
    const reply = (status, json) => r.fulfill({status, json, headers:{'access-control-allow-origin':'*'}});
    if (path === '/auth/v1/authorize') {
      const params = new URL(req.url()).searchParams;
      assert.equal(params.get('provider'), 'google');
      assert.equal(params.get('redirect_to'), url + 'layanan/');
      assert.equal(params.get('code_challenge_method'), 's256');
      challenge = params.get('code_challenge');
      return r.fulfill({status:302,headers:{location:url + 'layanan/?code=kode-uji'}});
    }
    if (path === '/auth/v1/token' && new URL(req.url()).searchParams.get('grant_type') === 'pkce') {
      const body = req.postDataJSON();
      assert.equal(body.auth_code, 'kode-uji');
      assert.equal(createHash('sha256').update(body.code_verifier).digest('base64url'), challenge);
      return reply(200, {access_token:'sesi-uji'});
    }
    if (path === '/auth/v1/token')
      return req.postDataJSON().password === 'uji-lokal'
        ? reply(200, {access_token:'sesi-uji'}) : reply(400, {error_code:'invalid_credentials'});
    if (req.headers().authorization !== 'Bearer sesi-uji') return reply(401, {});
    if (path === '/auth/v1/logout') {
      logout = true;
      return r.fulfill({status:204, headers:{'access-control-allow-origin':'*'}});
    }
    if (path === '/rest/v1/rpc/baca_rw') return expired ? reply(401, {}) : reply(200, data);
    return reply(404, {});
  });
  await p.setViewportSize({width: 1100, height: 760});
  await p.goto(url + 'layanan/?akun=rw&menu=log');
  await visible('Masuk ke layanan');
  assert.equal(await p.locator('#who').count(), 0);
  assert.equal(await p.locator('[data-act=google]').count(), 0);
  await shot('masuk');
  const masuk = async (password) => {
    await p.locator('[name=email]').fill('warga@example.test');
    await p.locator('[type=password]').fill(password);
    await click('Masuk');
  };
  await masuk('salah');
  await visible('Email atau kata sandi salah.');
  await masuk('uji-lokal');
  await visible('Rp22.500');
  await click('Keluar');
  await visible('Masuk ke layanan');
  assert.equal(logout, true);
  assert.equal(await p.locator('[type=password]').inputValue(), '');
  await masuk('uji-lokal');
  await visible('Rp22.500');
  expired = true;
  await click('Muat ulang');
  await visible('Sesi berakhir. Silakan masuk kembali.');
  await visible('Masuk ke layanan');
  assert.equal(await p.getByText('Rp22.500').count(), 0);
  assert.deepEqual(errors, []);
  console.log('Login web dengan Auth tiruan, sandi salah, keluar, dan sesi kedaluwarsa lulus.');
  expired = false;
  googleLogin = true;
  await p.goto(url + 'layanan/?akun=rw');
  await click('Masuk dengan Google');
  await visible('Rp22.500');
  assert.equal(p.url(), url + 'layanan/');
  assert.equal(await p.locator('#who').count(), 0);
  await click('Keluar');
  await p.goto(url + 'layanan/?code=kode-uji');
  await visible('Tautan sudah tidak berlaku. Mulai lagi di tab ini.');
  await p.goto(url + 'layanan/?error=access_denied');
  await visible('Proses masuk dengan Google dibatalkan atau ditolak.');
  assert.equal(await p.getByText('Rp22.500').count(), 0);
  assert.deepEqual(errors, []);
  console.log('Google dengan respons tiruan: PKCE, hak akses, pembatalan dan penolakan kode ulang lulus.');
  console.log('Aduan, pencarian, desimal, putus koneksi, kirim ulang, pengesahan dan saldo lulus.');
} finally {
  await browser.close();
  await close();
}
