
'use strict';

const config = window.BANK_PORTAL ?? {};
const inDemo = config.mode === 'demo';
const timeZone = 'Asia/Jakarta';
const dateFmt = new Intl.DateTimeFormat('id-ID', { dateStyle: 'full', timeZone });
const timeFmt = new Intl.DateTimeFormat('id-ID', { hour: '2-digit', minute: '2-digit', hourCycle: 'h23', timeZone });
const monthFmt = new Intl.DateTimeFormat('id-ID', { month: 'long', year: 'numeric', timeZone });
const wholeFmt = new Intl.NumberFormat('id-ID');
const qtyFmt = new Intl.NumberFormat('id-ID', { maximumFractionDigits: 3 });
const scheduleLabels = { terjadwal: 'Terjadwal', ditunda: 'Ditunda', selesai: 'Selesai' };

document.querySelector('#simulation').hidden = !inDemo;

const tomorrow = new Date();
tomorrow.setUTCDate(tomorrow.getUTCDate() + 6);
tomorrow.setUTCHours(1, 0, 0, 0);
const monthParts = new Intl.DateTimeFormat('en-US', { year: 'numeric', month: 'numeric', timeZone })
  .formatToParts(new Date());
const currentMonth = new Date(Date.UTC(
  Number(monthParts.find((part) => part.type === 'year').value),
  Number(monthParts.find((part) => part.type === 'month').value) - 1, 1,
));
const lastMonth = new Date(Date.UTC(currentMonth.getUTCFullYear(), currentMonth.getUTCMonth() - 1, 1));
const demo = {
  jadwal_publik: [{
    lokasi: 'Depo Vila Bukit Tidar', mulai: tomorrow.toISOString(),
    kontak_resmi: 'Sekretariat RW XI', status: 'terjadwal',
  }],
  material_publik: [
    { nama: 'Botol PET', satuan: 'kg' }, { nama: 'Kardus', satuan: 'kg' },
    { nama: 'Kertas campur', satuan: 'kg' }, { nama: 'Minyak jelantah', satuan: 'liter' },
  ],
  laporan_publik: [{
    periode: lastMonth.toISOString().slice(0, 10), revisi: 1, terbit: currentMonth.toISOString(),
    agregat: { total_setoran: 24, penerimaan: '185000', nilai_penjualan: '240000', material: [
      { nama: 'Botol PET', satuan: 'kg', jumlah: '38.5' },
      { nama: 'Kardus', satuan: 'kg', jumlah: '67' },
      { nama: 'Minyak jelantah', satuan: 'liter', jumlah: '15' },
    ] },
  }],
  berita_publik: [{
    judul: 'RW XI Merjosari dan Human Roots bekerja sama untuk pengelolaan sampah',
    tanggal: '2026-01-23',
    url: 'https://rw11merjosari.org/2026/01/23/rw-xi-merjosari-teken-mou-dengan-human-roots-wujudkan-kemandirian-ekonomi-dan-lingkungan-berkelanjutan/',
  }],
};

function node(tag, value, className) {
  const element = document.createElement(tag);
  if (value !== undefined) element.textContent = value;
  if (className) element.className = className;
  return element;
}

function list(className, children) {
  const element = node('ul', undefined, className);
  element.append(...children);
  return element;
}

function formatDate(value) {
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? 'Tanggal belum tersedia' : dateFmt.format(date);
}

function formatMonth(value) {
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? 'Periode belum tersedia' : monthFmt.format(date);
}

function money(value) {
  try { return 'Rp' + wholeFmt.format(BigInt(value)); } catch { return '—'; }
}

async function fetchData(source, params) {
  if (inDemo) return demo[source];
  const base = new URL(config.supabaseUrl);
  const key = config.publishableKey;
  if (base.protocol !== 'https:' || !key || key.startsWith('sb_secret_')) {
    throw new Error('Konfigurasi portal belum tersedia');
  }
  const path = new URL('rest/v1/' + source, base.origin + '/');
  path.search = new URLSearchParams(params);
  const headers = { apikey: key };
  const response = await fetch(path, { headers, signal: AbortSignal.timeout(9000), credentials: 'omit' });
  if (!response.ok) throw new Error('Gagal memuat');
  return response.json();
}

function schedule(items) {
  if (!items.length) return node('p', 'Belum ada jadwal timbang dalam waktu dekat. Periksa kembali setelah pengurus memperbarui jadwal.');
  return list('schedule-list', items.map((row) => {
    const entry = node('li', undefined, 'schedule-entry');
    const lead = node('div', undefined, 'schedule-lead');
    lead.append(node('h3', row.lokasi), node('span', scheduleLabels[row.status] ?? 'Jadwal', 'pill ' + row.status));
    const date = new Date(row.mulai);
    const time = Number.isNaN(date.getTime()) ? '' : ' · ' + timeFmt.format(date) + ' WIB';
    entry.append(lead, node('p', formatDate(row.mulai) + time));
    if (row.kontak_resmi) entry.append(node('p', row.kontak_resmi));
    return entry;
  }));
}

function materials(items) {
  if (!items.length) return node('p', 'Katalog material belum tersedia.');
  return list('materials-list', items.map((row) => {
    const entry = node('li');
    entry.append(node('span', row.nama), node('small', row.satuan));
    return entry;
  }));
}

function reports(items) {
  if (!items.length) return node('p', 'Belum ada laporan kegiatan yang diterbitkan.');
  const wrapper = node('div');
  const head = node('div', undefined, 'report-head');
  const desc = node('div');
  const period = node('h3');
  const updated = node('p', undefined, 'meta');
  const figures = node('div');
  desc.append(period, updated);
  head.append(desc);
  function use(row) {
    period.textContent = formatMonth(row.periode);
    updated.textContent = 'Terbit ' + formatDate(row.terbit) + ' · Revisi ' + row.revisi;
    const a = row.agregat ?? {};
    const counters = list('numbers', [
      ['Setoran tercatat', wholeFmt.format(a.total_setoran ?? 0)],
      ['Nilai penjualan', money(a.nilai_penjualan)],
      ['Penerimaan penjualan', money(a.penerimaan)],
    ].map(([title, value]) => {
      const item = node('li');
      item.append(node('span', title), node('strong', value));
      return item;
    }));
    figures.replaceChildren(counters);
    if (Array.isArray(a.material) && a.material.length) {
      figures.append(list('report-material', a.material.map((item) =>
        node('li', item.nama + ' · ' + qtyFmt.format(item.jumlah) + ' ' + item.satuan))));
    }
    if (row.alasan_revisi) figures.append(node('p', row.alasan_revisi, 'meta'));
  }
  if (items.length > 1) {
    const label = node('label', 'Periode laporan');
    const select = node('select');
    items.forEach((row, index) => {
      const option = node('option', formatMonth(row.periode));
      option.value = String(index);
      select.append(option);
    });
    select.addEventListener('change', () => use(items[Number(select.value)]));
    label.append(select);
    head.append(label);
  }
  wrapper.append(head, figures);
  use(items[0]);
  return wrapper;
}

function news(items) {
  const entries = items.flatMap((row) => {
    let url;
    try { url = new URL(row.url); } catch { return []; }
    if (url.protocol !== 'https:' || url.hostname !== 'rw11merjosari.org') return [];
    const link = node('a', row.judul);
    link.href = url.href;
    const item = node('li');
    item.append(link, node('small', formatDate(row.tanggal)));
    return [item];
  });
  return entries.length ? list('news-list', entries) : node('p', 'Belum ada tautan berita kegiatan.');
}

async function render(id, source, params, make) {
  const target = document.getElementById(id);
  target.setAttribute('aria-busy', 'true');
  try {
    target.replaceChildren(make(await fetchData(source, params)));
  } catch {
    const retry = node('button', 'Coba lagi', 'retry');
    retry.type = 'button';
    retry.addEventListener('click', () => { retry.disabled = true; render(id, source, params, make); });
    target.replaceChildren(node('p', 'Data belum bisa dimuat. Periksa koneksi lalu coba lagi.'), retry);
  } finally {
    target.setAttribute('aria-busy', 'false');
  }
}

const weekAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
render('schedule-data', 'jadwal_publik', {
  select: 'mulai,lokasi,kontak_resmi,status', mulai: 'gte.' + weekAgo.toISOString(), order: 'mulai.asc', limit: 12,
}, schedule);
render('materials-data', 'material_publik', { select: 'nama,satuan', order: 'nama.asc', limit: 100 }, materials);
render('reports-data', 'laporan_publik', {
  select: 'periode,revisi,agregat,alasan_revisi,terbit', order: 'periode.desc', limit: 24,
}, reports);
render('news-data', 'berita_publik', { select: 'judul,url,tanggal', order: 'tanggal.desc', limit: 12 }, news);
