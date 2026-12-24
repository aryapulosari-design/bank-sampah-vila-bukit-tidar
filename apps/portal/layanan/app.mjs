import { sum, unique, group, gram, checkArchive, byType, ledger, report } from './laporan.mjs';
import { startGoogle, googleCallback } from './google.mjs';
import { download } from './excel.mjs';

const $ = (s) => document.querySelector(s),
  app = $('#app'),
  modal = $('#modal');
const x = (v) =>
  String(v ?? '').replace(
    /[&<>"']/g,
    (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c],
  );
const number = (n) => Number(n).toLocaleString('id-ID', { maximumFractionDigits: 3 });
const kg = (g) => number(g / 1000) + ' kg',
  rp = (n) => 'Rp' + number(n);
const wib = (d = new Date()) => new Date(d.getTime() + 7 * 3600000).toISOString().slice(0, 10);
const date = (d) =>
  d
    ? new Date(d.slice(0, 10) + 'T12:00:00+07:00').toLocaleDateString('id-ID', {
        day: 'numeric',
        month: 'long',
        year: 'numeric',
        timeZone: 'Asia/Jakarta',
      })
    : 'Belum tersedia';
const paths = {
  rekap: 'M4 20V10h4v10zm6 0V4h4v16zm6 0V7h4v13z',
  bulanan: 'M3 6h18v15H3zM3 10h18M7 3v5m10-5v5M7 14h3m4 0h3M7 17h3',
  kiriman:
    'M3 5h12v12H3zM15 9h4l3 4v4h-7M8 18a2 2 0 1 1-4 0 2 2 0 1 1 4 0m12 0a2 2 0 1 1-4 0 2 2 0 1 1 4 0',
  bukti: 'M5 3h14v18l-4-2-3 2-3-2-4 2zM9 8h6m-6 4h6',
  anggota:
    'M15 20v-2a5 5 0 0 0-5-5H8a5 5 0 0 0-5 5v2M13 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0M17 4q6 4 0 7m1 3q4 1 3 6',
  drop: 'M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4m-9 4v10M8 5l9 4',
  log: 'M3 12a9 9 0 1 0 2-6L3 9M3 4v5h5m4-3v6l4 2',
  saldo: 'M3 6h17v14H3zM3 6l14-3v3m4 5h-6v5h6z',
  setting: 'M3 7h5m4 0h9M3 17h10m4 0h4M8 5h4v4H8zM13 15h4v4h-4z',
  download: 'M12 3v12m-5-5 5 5 5-5M4 16v5h16v-5',
  print: 'M6 8V3h12v5M6 17H3V8h18v9h-3M6 14h12v7H6zM17 11h1',
  add: 'M12 4v16M4 12h16',
  back: 'M20 12H4m7-7-7 7 7 7',
  help: 'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0M9 9a3 3 0 1 1 5 2l-2 2m0 3v.5',
};
const icon = (k) =>
  `<svg aria-hidden="true" viewBox="0 0 24 24"><path d="${paths[k] || paths.bukti}"/></svg>`;
const pill = (s, type = '') => `<span class="pill ${type}">${x(s)}</span>`;
const status = (s) => pill(s, s === 'Disahkan' ? '' : s === 'Dibatalkan' ? 'neutral' : 'warn');
const btn = (label, action, style = '', key = '', value = '') =>
  `<button type="button" class="${style}" data-act="${action}" data-value="${x(value)}">${key ? icon(key) : ''}${x(label)}</button>`;
const submit = (label = 'Simpan') =>
  `<div class="error" role="alert"></div><button class="primary" type="submit">${x(label)}</button>`;
const panel = (title, body, side = '') =>
  `<section class="panel"><div class="line"><h2>${title}</h2>${side}</div>${body}</section>`;
const empty = (t) => `<p class="empty">${x(t || 'Belum ada catatan untuk pilihan ini.')}</p>`;
const note = (t) => `<p class="note">${t}</p>`;
const summary = (items) =>
  `<dl class="summary">${items.map(([l, v]) => `<div><dt>${x(l)}</dt><dd>${x(v)}</dd></div>`).join('')}</dl>`;
const pad = (s) => `<div class="pad">${s}</div>`;
const opts = (items, selected) =>
  items
    .map((entry) => {
      const [v, t] = Array.isArray(entry) ? entry : [entry, entry];
      return `<option value="${x(v)}" ${String(v) === String(selected) ? 'selected' : ''}>${x(t)}</option>`;
    })
    .join('');
const select = (title, name, items, value, attrs = '') =>
  `<label>${x(title)}<select name="${name}" ${attrs}>${opts(items, value)}</select></label>`;
const input = (title, name, type = 'text', value = '', attrs = 'required') =>
  `<label>${x(title)}<input type="${type}" name="${name}" value="${x(value)}" ${attrs}></label>`;
const check = (title, name, req = '') =>
  `<label class="check"><input type="checkbox" name="${name}" ${req}>${x(title)}</label>`;
const uang = (title = 'Nominal (Rp)', name = 'nilai') =>
  input(title, name, 'text', '', 'required inputmode="numeric" pattern="[1-9][0-9]{0,12}"');
const berat = (title = 'Berat bersih (kg)', name = 'kg', v = '') =>
  input(title, name, 'text', v, 'required inputmode="decimal" placeholder="Contoh 2,5"');
const table = (headers, rows, nums = [], footer = null, style = '') => {
  const tr = (r) =>
    '<tr>' +
    r
      .map(
        (v, i) =>
          `<td data-label="${x(headers[i])}" class="${nums.includes(i) ? 'num' : ''}">${v ?? ''}</td>`,
      )
      .join('') +
    '</tr>';
  return rows.length
    ? `<div class="scroll"><table class="${style}"><thead><tr>${headers.map((h, i) => `<th scope="col" class="${nums.includes(i) ? 'num' : ''}">${x(h)}</th>`).join('')}</tr></thead><tbody>${rows.map(tr).join('')}</tbody>${footer ? '<tfoot>' + tr(footer) + '</tfoot>' : ''}</table></div>`
    : empty();
};
const brand =
  '<a class="brand" href="../"><img src="../assets/brand.svg" alt=""><span>Bank Sampah Klasik<small>RW XI · Merjosari</small></span></a>';
const labels = {
  rekap: 'Rekap per Jenis',
  bulanan: 'Laporan Bulanan',
  kiriman: 'Serah Terima',
  bukti: 'Daftar Setoran',
  anggota: 'Nasabah',
  drop: 'Drop Box',
  log: 'Log Perubahan',
  setting: 'Harga & Jadwal',
  saldo: 'Saldo Saya',
  kas: 'Buku Kas',
  jual: 'Penjualan',
  stat: 'Kunjungan',
  help: 'Panduan Latihan',
};
const menus = {
  rw: ['rekap', 'kiriman', 'bulanan', 'bukti', 'anggota', 'drop', 'setting', 'kas', 'log', 'stat'],
  rt: ['bukti', 'kiriman', 'rekap', 'drop'],
  warga: ['saldo', 'bukti'],
  bendahara: ['jual', 'kas'],
};
const roles = [
  ['rw', 'Pengurus RW'],
  ['rt01', 'Petugas RT 01'],
  ['rt02', 'Petugas RT 02'],
  ['siti', 'Warga · Siti'],
  ['rina', 'Warga · Rina'],
  ['bendahara', 'Bendahara'],
];
let db,
  cfg,
  token,
  who = 'rw',
  page,
  mode = 'arsip',
  today = wib(),
  timer,
  preview,
  docCode = '',
  search = '',
  state = '',
  archiveStatus = '',
  archiveDate = '',
  busy = false,
  filter = { month: today.slice(0, 7), rt: '', jenis: '', by: 'sah' };
const list = (k) => db[k] || [],
  is = (role) => db.peran === role;
const tanggal = (title = 'Tanggal', v = today) => input(title, 'tanggal', 'date', v);
const sources = () => [
  ...new Set([...unique(list('tarif'), 'jenis'), ...(cfg.latihan ? cfg.jenisArsip ?? [] : [])]),
];
const price = (type, d) => list('tarif').find((t) => t.jenis === type && t.mulai <= d)?.harga;
const nameOf = (id) => list('anggota').find((a) => a.nasabah === id)?.nama || id;
const identity = (id) => x(nameOf(id)) + ' · ' + x(id);
const memberOptions = () => unique(list('anggota'), 'nasabah').map((id) => [id, nameOf(id) + ' · ' + id]);
const balance = (id) =>
  sum(
    list('jurnal').filter((j) => j.nasabah === id),
    'tabungan',
  );
const totals = (t) => kg(sum(t.baris, 'gram')) + ' · ' + rp(sum(t.baris, 'nilai'));
const actions = () =>
  `<div class="actions">${btn('Cetak', 'print', '', 'print')}${btn('Unduh Excel', 'export', 'primary', 'download')}</div>`;
function notify(t) {
  clearTimeout(timer);
  $('#pesan').textContent = t;
  timer = setTimeout(() => ($('#pesan').textContent = ''), 5500);
}
function show(title, content) {
  modal.innerHTML =
    `<div class="line"><h2 id="dialog-title">${x(title)}</h2>${btn('Tutup', 'close', 'ghost')}</div>` +
    content;
  if (!modal.open) modal.showModal();
}
async function request(url, body, headers = {}) {
  let res;
  try {
    res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...headers },
      body: JSON.stringify(body),
      signal: AbortSignal.timeout(18000),
    });
  } catch {
    throw Error('Koneksi terputus. Isian tetap di sini. Periksa internet lalu coba lagi.');
  }
  const text = await res.text();
  let value;
  try {
    value = JSON.parse(text || 'null');
  } catch {
    throw Error('Respons layanan tidak valid.');
  }
  if (res.status === 401 && token && url.includes('/rest/v1/rpc/')) {
    login();
    notify('Sesi berakhir. Silakan masuk kembali.');
    throw Error('Sesi berakhir. Silakan masuk kembali.');
  }
  if (!res.ok && url.includes('/auth/v1/token') && value?.error_code === 'invalid_credentials')
    throw Error('Email atau kata sandi salah.');
  if (!res.ok)
    throw Error(
      value?.code?.startsWith('PT') || cfg.latihan
        ? value?.message
        : 'Akses ditolak atau sesi berakhir. Periksa akun dan isian.',
    );
  return value;
}
function rpc(name, args = {}) {
  if (cfg.latihan) return request('../rpc', { who, name, args });
  return request(cfg.supabaseUrl + '/rest/v1/rpc/' + name, args, {
    apikey: cfg.publishableKey,
    Authorization: 'Bearer ' + token,
  });
}
async function refresh(reset = false) {
  const data = await rpc('baca_rw');
  db = data;
  if (reset) {
    clearTimeout(timer);
    $('#pesan').textContent = '';
    window.scrollTo(0, 0);
    page = menus[db.peran][0];
    mode = is('rw') ? 'arsip' : 'sah';
    docCode = search = state = archiveStatus = archiveDate = '';
    filter = { month: today.slice(0, 7), rt: '', jenis: '', by: 'sah' };
  }
  render();
}
async function openSession(grant, body) {
  const session = await request(cfg.supabaseUrl + '/auth/v1/token?grant_type=' + grant, body, {
    apikey: cfg.publishableKey,
  });
  if (!session?.access_token) throw Error('Sesi tidak tersedia. Silakan masuk kembali.');
  token = session.access_token;
  try {
    // The server assigns the role. A Google identity on its own grants no access.
    await refresh(true);
  } catch (error) {
    token = null;
    db = null;
    throw error;
  }
}
function login() {
  token = null;
  db = null;
  modal.close();
  app.innerHTML = `<section class="login">${brand}<form data-form="login"><h1>Masuk ke layanan</h1>${input('Email', 'email', 'email', '', 'required autocomplete="username"')}${input('Kata sandi', 'password', 'password', '', 'required autocomplete="current-password"')}${submit('Masuk')}${cfg.googleLogin === true ? btn('Masuk dengan Google', 'google') : ''}</form></section>`;
}
async function init() {
  try {
    cfg = await (await fetch('../config.json', { cache: 'no-store' })).json();
    if (cfg.mode === 'demo' && cfg.latihan === true) {
      today = '2027-01-10';
      const params = new URLSearchParams(location.search);
      const latihan = params.get('akun');
      if (roles.some(([id]) => id === latihan)) who = latihan;
      await refresh(true);
      if (params.get('menu') === 'log' && is('rw')) {
        page = 'log';
        search = params.get('bukti') || '';
        render();
      }
    } else if (
      ['production', 'staging'].includes(cfg.mode) &&
      cfg.supabaseUrl?.startsWith('https://') &&
      cfg.publishableKey?.startsWith('sb_publishable_')
    ) {
      cfg.latihan = false;
      if (cfg.googleLogin === true) {
        try {
          const callback = googleCallback(cfg.supabaseUrl);
          if (callback) {
            await openSession('pkce', callback);
            return;
          }
        } catch (err) {
          login();
          $('.login .error').textContent = err.message;
          return;
        }
      }
      login();
    } else throw Error('Gunakan server latihan melalui npm start di apps/portal.');
  } catch (e) {
    app.innerHTML = `<div class="login stack">${brand}${x(e.message)}${btn('Coba lagi', 'retry')}</div>`;
  }
}
function render() {
  const menu = [...menus[db.peran], ...(cfg.latihan ? ['help'] : [])];
  const title = page === 'bukti' && is('warga') ? 'Riwayat Transaksi' : labels[page];
  const iconFor = (k) => ({ jual: 'drop', kas: 'saldo', stat: 'rekap', help: 'help' })[k] || k;
  const views = {
    rekap: rekap,
    bulanan: monthly,
    bukti: receipts,
    kiriman: shipments,
    saldo: resident,
    kas: cash,
    jual: sales,
    drop: bags,
    anggota: members,
    setting: settings,
    log: logs,
    stat: stats,
    help: guide,
  };
  const [sub, buttons, body] = views[page]();
  const links = menu.map((k) => {
    const label = k === 'bukti' && is('warga') ? 'Riwayat Transaksi' : labels[k];
    return `<a href="#${k}" data-act="nav" data-value="${k}" ${page === k ? 'aria-current="page"' : ''}>${icon(iconFor(k))}${label}</a>`;
  }).join('');
  app.innerHTML = `<aside>${brand}<button class="mobile-menu" type="button" data-act="menu" aria-expanded="false" aria-controls="menu-layanan"><svg aria-hidden="true" viewBox="0 0 24 24"><path d="M3 6h18M3 12h18M3 18h18"/></svg>Menu</button>
  <div class="caption">Menu layanan</div><nav id="menu-layanan" aria-label="Menu layanan">${links}</nav><a href="../" class="portal">${icon('back')}Portal RW XI</a></aside>
  <div class="workspace"><header><div class="identity">${cfg.latihan ? pill('Mode latihan', 'warn') : x(db.nama)}${btn('Muat ulang', 'reload', 'ghost')}</div>
  ${cfg.latihan ? `<select aria-label="Akun latihan" id="who">${opts(roles, who)}</select>` : btn('Keluar', 'logout')}</header>
  <main id="konten"><div class="heading"><div><h1>${title}</h1><p class="sub">${sub}</p></div>${buttons}</div>${body}</main></div>`;
}
function filters(all = true) {
  return `<div class="filters">${input('Periode', 'month', 'month', filter.month)}
    ${all && is('rw') ? select('Wilayah', 'rt', [['', 'Semua RT'], ...list('wilayah').map((r) => [r, 'RT ' + r])], filter.rt) : ''}
    ${
      all
        ? select(
            'Jenis',
            'jenis',
            [
              ['', 'Semua jenis'],
              ...unique(
                list('bukti').flatMap((t) => t.baris),
                'jenis',
              ),
            ],
            filter.jenis,
          )
        : ''
    }
    ${
      all
        ? select(
            'Berdasarkan',
            'by',
            [
              ['sah', 'Tanggal pengesahan'],
              ['tanggal', 'Tanggal setor'],
            ],
            filter.by,
          )
        : ''
    }</div>`;
}
const archives = () =>
  list('arsip').filter(
    (d) =>
      (!archiveDate || d.tanggal === archiveDate) &&
      (!archiveStatus || (checkArchive(d).cocok ? 'Cocok' : 'Selisih') === archiveStatus),
  );
const activeDoc = () => archives().find((a) => a.kode === docCode) || archives()[0];
function archiveView(d, review = false) {
  const a = checkArchive(d);
  return (
    summary([
      ['Jumlah jenis', unique(a.rows, 'jenis').length + ' jenis'],
      ['Berat bersih', kg(a.gram)],
      ['Nilai hitung', rp(a.nilai)],
      ['Selisih total', rp(a.selisih)],
    ]) +
    panel(
      'Rincian arsip · ' + date(d.tanggal),
      table(
        ['No.', 'Jenis sampah', 'Berat (kg)', 'Harga/kg', 'Tertulis', 'Hasil hitung', 'Selisih'],
        a.rows.map((b, i) => [
          i + 1,
          '<strong>' +
            x(b.jenis) +
            '</strong>' +
            (b.ragu ? pill('Perlu konfirmasi nama', 'warn') : '') +
            (b.baku && b.baku !== b.jenis ? '<small>Nama baku · ' + x(b.baku) + '</small>' : ''),
          number(b.gram / 1000),
          rp(b.harga),
          rp(b.tertulis),
          rp(b.nilai),
          b.selisih ? pill(rp(b.selisih), 'warn') : rp(0),
        ]),
        [0, 2, 3, 4, 5, 6],
        ['', 'Total lembar', number(a.gram / 1000), '', rp(d.tertulis), rp(a.nilai), rp(a.selisih)],
        'types',
      ) +
        `<div class="foot"><strong>${x(d.sumber)} · ${x(d.kode)} (kode internal)</strong><span>Nasabah, jumlah setoran individu dan rincian RT · Belum tersedia</span>
      <span>Tanggal setor, jual dan pembayaran · Belum tersedia</span><span>${review ? 'Menunggu persetujuan pengurus' : (cfg.latihan ? 'Simulasi persetujuan arsip · ' : 'Disetujui untuk arsip oleh ') + x(d.pemeriksa)} · Selisih = tertulis − hitung</span></div>`,
      '<div class="inline">' +
        pill(a.cocok ? 'Hitungan cocok' : 'Periksa selisih', a.cocok ? '' : 'warn') +
        (review ? '' : btn('Konfirmasi nama', 'rename', 'ghost')) +
        '</div>',
    ) +
    note(
      '<strong>Satu lembar historis.</strong> Cakupan waktu dan fungsi harga belum dikonfirmasi. Nilainya tidak mengubah tabungan, kas, stok, penjualan atau tarif aktif.',
    )
  );
}
function rekap() {
  const sw = is('rw')
    ? `<div class="line"><div class="switch">${btn('Arsip RW', 'mode', mode === 'arsip' ? 'chosen' : '', '', 'arsip')}${btn('Setoran Terverifikasi', 'mode', mode === 'sah' ? 'chosen' : '', '', 'sah')}</div>${mode === 'arsip' ? btn('Impor arsip', 'import', '', 'add') : ''}</div>`
    : '';
  if (mode === 'arsip') {
    const d = activeDoc();
    const bar = `<div class="filters">${select(
      'Lembar sumber',
      'doc',
      archives().map((o) => [o.kode, o.kode]),
      d?.kode,
    )}${input('Tanggal rekap', 'archiveDate', 'date', archiveDate, '')}${select('Pemeriksaan', 'archiveStatus', [['', 'Semua hasil'], 'Cocok', 'Selisih'], archiveStatus)}${btn('Atur ulang', 'resetArchive', 'ghost')}</div>`;
    let comparison = '';
    if (d) {
      const linked = list('bukti').filter((b) => d.tautan?.includes(b.kode));
      const pairs = byType(linked);
      const rows = unique([...d.baris.map((b) => ({ jenis: b.baku || b.jenis })), ...pairs], 'jenis').map(
        (name) => {
          const a = d.baris.filter((b) => (b.baku || b.jenis) === name),
            b = pairs.filter((b) => b.jenis === name);
          return [
            x(name),
            kg(sum(a, 'gram')),
            kg(sum(b, 'gram')),
            kg(sum(a, 'gram') - sum(b, 'gram')),
            rp(sum(a, 'nilai')),
            rp(sum(b, 'nilai')),
            rp(sum(a, 'nilai') - sum(b, 'nilai')),
          ];
        },
      );
      comparison = panel(
        'Pencocokan bukti',
        linked.length
          ? pad(linked.map((t) => btn(t.kode, 'detail', '', '', t.kode)).join('')) +
              table(
                ['Jenis', 'Arsip', 'Bukti', 'Selisih kg', 'Nilai arsip', 'Nilai bukti', 'Selisih'],
                rows,
                [1, 2, 3, 4, 5, 6],
              )
          : empty('Belum ada bukti individu yang ditautkan.'),
        btn('Tautkan bukti', 'link'),
      );
    }
    return [
      'Cocokkan berat dan nilai dengan lembar sumber.',
      d ? actions() : '',
      sw +
        `<details class="archive-filters" ${!d || archiveDate || archiveStatus ? 'open' : ''}><summary>Pilih lembar & filter · ${x(d ? date(d.tanggal) : 'Arsip RW')}</summary>${bar}</details>` +
        (d ? archiveView(d) + comparison : empty('Tidak ada arsip yang cocok.')),
    ];
  }
  const r = report(db, filter);
  return [
    'Setoran terverifikasi · ' + (db.rt ? 'RT ' + x(db.rt) : 'RW XI'),
    actions(),
    sw +
      filters() +
      summary([
        ['Jenis', unique(r.rows, 'jenis').length],
        ['Berat', kg(r.kg * 1000)],
        ['Bukti sah', r.sah.length],
        ['Nilai setoran', rp(r.nilai)],
      ]) +
      panel(
        'Setoran terverifikasi · ' + x(filter.month) + ' · RT ' + x(db.rt || filter.rt || 'semua'),
        table(
          ['No.', 'Jenis sampah', 'Berat (kg)', 'Harga/kg', 'Subtotal', 'Bukti asal'],
          r.rows.map((b, i) => [
            i + 1,
            x(b.jenis),
            number(b.gram / 1000),
            rp(b.harga),
            rp(b.nilai),
            b.bukti.map((c) => btn(c, 'detail', 'ghost', '', c)).join(' '),
          ]),
          [0, 2, 3, 4],
          ['', 'Total', number(r.kg), '', rp(r.nilai), ''],
          'types',
        ),
      ) +
      rtPanel(r),
  ];
}
function rtPanel(r) {
  return panel(
    'Rekap RT',
    table(
      ['RT', 'Penyetor unik', 'Bukti sah', 'Berat (kg)', 'Nilai', 'Tertunda'],
      r.wilayah.map(([a, b, c, d, e, f]) => [x(a), b, c, number(d), rp(e), f]),
      [1, 2, 3, 4, 5],
      ['Total', r.orang, r.sah.length, number(r.kg), rp(r.nilai), r.pending.length],
    ),
  );
}
function monthly() {
  const r = report(db, filter);
  const closed = list('tutup').some((m) => m.slice(0, 7) >= filter.month);
  const diff = list('kiriman').filter((k) => k.tanggal.startsWith(filter.month) && k.status === 'Selisih');
  return [
    'Bulan buku · pengesahan, pembayaran dan mutasi fisik',
    actions(),
    filters(false) +
      summary([
        ['Bukti sah', r.sah.length],
        ['Penyetor unik', r.orang],
        ['Berat disahkan', kg(r.kg * 1000)],
        ['Nilai setoran', rp(r.nilai)],
      ]) +
      rtPanel(r) +
      panel(
        'Rekonsiliasi · ' + filter.month,
        table(
          ['Buku', 'Saldo awal', 'Masuk', 'Keluar', 'Saldo akhir'],
          [
            ['Tabungan', r.tabungan, r.saving],
            ['Kas pengelola', r.kas, r.cash],
          ].map(([name, t, a]) => [
            name,
            rp(t.awal),
            rp(sum(a, 'masuk')),
            rp(sum(a, 'keluar')),
            rp(t.akhir),
          ]),
          [1, 2, 3, 4],
        ) +
          pad(
            `<p>Penarikan dibayar <strong>${rp(r.tarik)}</strong> · Bukti tertunda <strong>${r.pending.length}</strong> · Kiriman berselisih <strong>${diff.length}</strong></p><p>Stok diakui <strong>${kg(r.stock)}</strong> · Titipan belum sah <strong>${kg(r.fisik)}</strong> · Fisik tercatat <strong>${kg(r.stock + r.fisik)}</strong></p><p>Menunggu identifikasi <strong>${kg(r.tanpaNama)}</strong></p>`,
          ),
        closed ? pill('Sudah ditutup') : btn('Tutup bulan', 'lock'),
      ) +
      panel(
        'Rincian jenis dan harga',
        table(
          ['Jenis', 'Berat', 'Harga/kg', 'Nilai', 'Bukti'],
          r.rows.map((b) => [
            x(b.jenis),
            kg(b.gram),
            rp(b.harga),
            rp(b.nilai),
            b.bukti.map((c) => btn(c, 'detail', 'ghost', '', c)).join(' '),
          ]),
          [1, 2, 3],
        ),
      ) +
      panel('Mutasi tabungan', ledgerTable(r.saving, true)) +
      panel('Buku kas', ledgerTable(r.cash, false)) +
      panel(
        'Stok akhir per jenis',
        table(
          ['Jenis', 'Berat'],
          r.stokJenis.map(([j, g]) => [x(j), kg(g * 1000)]),
          [1],
        ),
      ),
  ];
}
function ledgerTable(rows, saving) {
  return table(
    ['Tanggal buku', 'Bukti', 'Keterangan', 'Masuk', 'Keluar', 'Saldo'],
    rows.map((j) => [
      date(j.tanggal),
      j.bukti && list('bukti').some((t) => t.kode === j.bukti)
        ? btn(j.ref, 'detail', 'ghost', '', j.bukti)
        : x(j.ref),
      x(j.kategori) +
        (saving ? ' · ' + x(j.nasabah) : '') +
        '<small>' +
        x(j.keterangan) +
        ' · ' +
        x(j.sumber) +
        ' · ' +
        x(j.petugas) +
        '</small>',
      j.masuk ? rp(j.masuk) : '—',
      j.keluar ? rp(j.keluar) : '—',
      rp(j.akhir),
    ]),
    [3, 4, 5],
  );
}
function memberAt(id, d = today) {
  return list('anggota').find((a) => a.nasabah === id && a.mulai <= d && (!a.selesai || a.selesai >= d));
}
function resident() {
  const pending = list('bukti').filter((t) => !t.sah && !t.batal);
  const rt = memberAt(db.saya)?.rt;
  const j = list('jadwal').find((j) => j.tanggal >= today && j.rt === rt && j.status === 'terjadwal');
  return [
    identity(db.saya) + ' · RT ' + x(rt),
    '',
    summary([
      ['Saldo tersedia', rp(balance(db.saya))],
      [
        'Menunggu verifikasi',
        rp(
          sum(
            pending.flatMap((t) => t.baris),
            'nilai',
          ),
        ),
      ],
    ]) +
      panel(
        'Jadwal berikutnya',
        j
          ? pad(
              `<strong>${date(j.tanggal)} · ${x(j.jam)} WIB</strong><p>${x(j.lokasi)} · ${x(j.penanggung)}</p>`,
            )
          : empty('Belum ada jadwal terbit untuk RT Anda.'),
      ) +
      panel(
        'Setoran terakhir',
        receiptList(list('bukti').slice(0, 3)),
        btn('Semua bukti', 'nav', 'ghost', '', 'bukti'),
      ) +
      panel('Mutasi tabungan', ledgerTable(ledger(list('jurnal'), 'tabungan'), true)),
  ];
}
const available = (t) => !t.kiriman && t.status === 'Menunggu Verifikasi';
function receiptList(items) {
  return table(
    ['Bukti', 'Tanggal setor', 'Nasabah', 'Berat dan nilai', 'Status'],
    items.map((t) => [
      btn(t.kode, 'detail', 'ghost', '', t.kode),
      date(t.tanggal),
      identity(t.nasabah) + '<small>RT ' + x(t.rt) + '</small>',
      totals(t),
      status(t.status),
    ]),
    [3],
  );
}
function searchResults() {
  const query = search.toLowerCase();
  return receiptList(
    list('bukti').filter(
      (t) =>
        (!state || t.status === state) &&
        [t.kode, t.nasabah, nameOf(t.nasabah)].some((v) => v.toLowerCase().includes(query)),
    ),
  );
}
function receipts() {
  const all = list('bukti'),
    waiting = all.filter(available),
    fix = all.filter((t) => t.status === 'Perlu Koreksi');
  const reports = list('aduan');
  return [
    is('rt')
      ? 'RT ' + x(db.rt) + ' · ' + waiting.length + ' belum dikirim · ' + fix.length + ' perlu koreksi'
      : 'Buka nomor bukti untuk memeriksa rinciannya.',
    is('rt')
      ? `<div class="actions">${btn('Kirim ke RW', 'ship')}${btn('Catat Setoran', 'deposit', 'primary', 'add')}</div>`
      : '',
    `<div class="filters">${input('Cari nama, ID atau bukti', 'search', 'search', search, 'autocomplete="off"')}${select('Status', 'state', [['', 'Semua status'], ...unique(all, 'status')], state)}</div>` +
      panel('Bukti setoran', '<div id="results">' + searchResults() + '</div>') +
      (reports.length
        ? panel(
            'Laporan kesalahan',
            pad(
              reports
                .map(
                  (a) =>
                    `<div class="line"><p><strong>${x(a.bukti)}</strong> · ${x(a.alasan)}<small>${x(a.keputusan || 'Menunggu tanggapan RW')}</small></p>${!a.keputusan && is('rw') ? btn('Tanggapi', 'reply', '', '', a.id) : ''}</div>`,
                )
                .join(''),
            ),
          )
        : ''),
  ];
}
function detail(c) {
  const t = list('bukti').find((b) => b.kode === c);
  if (!t) return;
  let buttons = '';
  if (is('warga')) buttons = btn('Laporkan Kesalahan', 'complain', '', '', c);
  if (is('rt') && !t.kiriman && !t.batal) {
    if (t.status === 'Draf') buttons += btn('Ajukan verifikasi', 'submitDraft', 'primary', '', c);
    if (!t.sumber.startsWith('Drop box ')) buttons += btn('Perbaiki bukti', 'edit', '', '', c);
    buttons += btn('Batalkan bukti', 'cancel', 'danger', '', c);
  }
  if (is('rw') && t.sah) buttons = btn('Koreksi nilai', 'adjust', '', '', c);
  show(
    'Bukti ' + t.kode,
    `<div class="stack"><div class="line"><strong>${identity(t.nasabah)} · RT ${x(t.rt)}</strong>${status(t.status)}</div>
    <p>Setor ${date(t.tanggal)} · ${x(t.sumber)}<br>Petugas ${x(t.petugas)} · ${x(t.kiriman || 'Belum dikirim')}<br>Pengesahan · ${date(t.sah)}</p>
    ${t.baris.map((b) => `<div class="line"><div><strong>${x(b.jenis)}</strong><small>${kg(b.gram)} × ${rp(b.harga)}/kg</small></div><strong>${rp(b.nilai)}</strong></div>`).join('')}
    ${note('<strong>Total · ' + totals(t) + '</strong>')}<div class="actions">${buttons}</div></div>`,
  );
}
function shipments() {
  const all = list('kiriman'),
    received = all.filter((k) => k.status === 'Dikirim'),
    different = all.filter((k) => k.status === 'Selisih');
  return [
    'Periksa berat setiap jenis sebelum pengesahan.',
    is('rt') ? btn('Kirim ke RW', 'ship', 'primary', 'add') : '',
    summary([
      ['Kiriman masuk', received.length],
      ['Selisih', different.length],
      ['Disahkan', all.filter((k) => k.status === 'Disahkan').length],
    ]) +
      (all.length
        ? all
            .map((k) =>
              panel(
                x(k.kode) + ' · RT ' + x(k.rt),
                pad(`<div class="line"><p>${date(k.tanggal)} · ${x(k.pengirim)}</p>${status(k.status)}</div>
    <div class="inline">${list('bukti')
      .filter((t) => t.kiriman === k.kode)
      .map((t) => btn(t.kode, 'detail', '', '', t.kode))
      .join('')}</div>
    ${table(
      ['Jenis', 'Dikirim', 'Diterima', 'Selisih'],
      Object.entries(k.kirim).map(([name, g]) => [
        x(name),
        kg(g),
        k.terima ? kg(k.terima[name]) : '—',
        k.terima ? kg(k.terima[name] - g) : '—',
      ]),
      [1, 2, 3],
    )}
    ${k.diperiksa ? `<p>${date(k.diperiksa)} · ${x(k.penerima)} · ${x(k.alasan)}</p>` : ''}`),
                is('rw') && ['Dikirim', 'Selisih'].includes(k.status)
                  ? btn(k.terima ? 'Timbang ulang' : 'Periksa kiriman', 'verify', 'primary', '', k.kode)
                  : '',
              ),
            )
            .join('')
        : empty('Belum ada kiriman.')),
  ];
}
function cash() {
  const r = report(db, filter);
  return [
    'Pembayaran aktual · ' + filter.month,
    `<div class="actions">${is('bendahara') ? btn('Catat biaya', 'expense') + btn('Penarikan', 'withdraw', 'primary') : btn('Kas awal', 'openingCash')}${btn('Unduh Excel', 'export', '', 'download')}</div>`,
    filters(false) +
      summary([
        ['Kas awal', rp(r.kas.awal)],
        ['Masuk', rp(sum(r.cash, 'masuk'))],
        ['Keluar', rp(sum(r.cash, 'keluar'))],
        ['Kas akhir', rp(r.kas.akhir)],
      ]) +
      panel('Buku kas · ' + filter.month, ledgerTable(r.cash, false)),
  ];
}
function sales() {
  const due = list('jual').filter((j) => Number(j.sisa_tagihan) > 0);
  return [
    'Catat penyerahan dan pembayaran secara terpisah.',
    btn('Catat penjualan', 'sale', 'primary', 'add'),
    summary([
      ['Belum lunas', due.length + ' tagihan'],
      ['Sisa tagihan', rp(sum(due, 'sisa_tagihan'))],
      ['Kas tersedia', rp(sum(list('jurnal'), 'kas'))],
    ]) +
      panel(
        'Penjualan dan penerimaan',
        list('jual').length
          ? pad(
              [...due, ...list('jual').filter((j) => !Number(j.sisa_tagihan))]
                .map(
                  (
                    j,
                  ) => `<div class="line"><div><strong>${x(j.pembeli)} · ${rp(j.nilai_jual)}</strong><small>${date(wib(new Date(j.diserahkan)))} · Diterima ${rp(j.diterima)} · Sisa ${rp(j.sisa_tagihan)}</small></div>
      ${Number(j.sisa_tagihan) ? btn('Catat pembayaran', 'pay', '', '', j.id) : pill('Lunas')}</div><details><summary>Rincian penjualan</summary><small>${x(j.id)}</small>
      ${j.baris.map((b) => `<p>${x(b.material)} · ${number(b.jumlah)} ${x(b.satuan)} × ${rp(b.harga_rp)} = ${rp(b.nilai_rp)}</p>`).join('')}
      ${j.pembayaran.map((p) => `<p>${date(wib(new Date(p.diterima)))} · ${x(p.referensi)} · ${rp(p.nominal_rp)}</p>`).join('')}</details>`,
                )
                .join(''),
            )
          : empty(),
      ) +
      panel(
        'Stok siap jual',
        table(
          ['Jenis', 'Berat'],
          group(list('stok'), (v) => v.id).map((v) => [x(v[0].jenis), kg(sum(v, 'gram'))]),
          [1],
        ),
      ),
  ];
}
function bags() {
  const items = list('kantong');
  return [
    'Titik penitipan fisik · asumsi untuk uji coba',
    is('rt') ? btn('Catat kantong', 'bag', 'primary', 'add') : '',
    summary([
      ['Kantong tercatat', items.length],
      [
        'Menunggu identifikasi',
        kg(
          sum(
            items.filter((b) => !b.nasabah),
            'gram',
          ),
        ),
      ],
    ]) +
      panel(
        'Pengambilan drop box',
        table(
          ['Kantong', 'Lokasi', 'Pengambilan', 'Jenis', 'Pemilik', 'Bukti'],
          items.map((k) => [
            x(k.kode),
            x(k.titik) + ' · ' + x(k.lokasi) + '<small>RT ' + x(k.rt) + '</small>',
            date(k.tanggal) + '<small>' + x(k.jam) + ' · ' + x(k.petugas) + '</small>',
            x(k.jenis) + ' · ' + kg(k.gram),
            k.nasabah ? identity(k.nasabah) : pill('Belum dikenal', 'warn'),
            k.bukti
              ? btn(k.bukti, 'detail', 'ghost', '', k.bukti)
              : is('rt')
                ? btn('Tautkan', 'fromBag', '', '', k.kode)
                : '—',
          ]),
        ),
      ) +
      note('Kantong hanya menambah saldo pemilik setelah ada bukti yang disahkan RW.'),
  ];
}
function members() {
  const people = memberOptions();
  return [
    'Perubahan RT mempertahankan nomor dan bukti lama.',
    `<div class="actions">${btn('Saldo awal', 'opening')}${btn('Tambah nasabah', 'member', 'primary', 'add')}</div>`,
    panel(
      'Rekening nasabah',
      table(
        ['Nama dan ID', 'RT', 'Keanggotaan', 'Saldo', 'Tertunda', 'Riwayat'],
        people.map(([id]) => {
          const m = memberAt(id);
          return [
            identity(id),
            x(m?.rt || '—'),
            x(m?.status || 'Belum berlaku'),
            rp(balance(id)),
            list('bukti').filter((t) => t.nasabah === id && !t.batal && !t.sah).length,
            btn('Lihat & ubah', 'member', '', '', id),
          ];
        }),
        [3, 4],
      ),
    ),
  ];
}
function settings() {
  return [
    'Tarif tabungan berlaku sejak tanggal yang dipilih.',
    '',
    panel(
      'Riwayat harga tabungan',
      table(
        ['Jenis', 'Berlaku', 'Harga/kg', 'Publik'],
        list('tarif').map((t) => [
          x(t.jenis),
          date(t.mulai),
          rp(t.harga),
          t.umum ? 'Diizinkan' : 'Internal',
        ]),
        [2],
      ),
      btn('Tambah tarif', 'price', '', 'add'),
    ) +
      panel(
        'Jadwal per RT',
        table(
          ['RT', 'Waktu', 'Lokasi', 'Penanggung jawab', 'Status', ''],
          list('jadwal').map((j) => [
            x(j.rt),
            date(j.tanggal) + ' · ' + x(j.jam),
            x(j.lokasi),
            x(j.penanggung),
            x(j.status),
            btn('Ubah', 'schedule', '', '', j.id),
          ]),
        ),
        btn('Tambah jadwal', 'schedule', '', 'add'),
      ),
  ];
}
function logRows() {
  const matches = list('log').filter((l) =>
    !search || JSON.stringify(l).toLowerCase().includes(search.trim().toLowerCase()),
  );
  if (!matches.length) return empty('Tidak ada perubahan yang cocok.');
  return matches.map((l) => {
    const d = l.sesudah;
    const ref = d.kode || d.ref || d.referensi || d.pembeli || d.nama || d.lokasi;
    const obj = { titipan: 'Setoran', kiriman: 'Serah terima', jurnal: 'Buku transaksi' }[l.objek]
      || l.objek.replaceAll('_', ' ');
    const status = l.sebelum?.status && l.sebelum.status !== d.status && d.status
      ? l.sebelum.status + ' → ' + d.status : d.status || d.kategori;
    const title = [ref, obj, status, d.nominal_rp && rp(d.nominal_rp)].filter(Boolean).join(' · ');
    const waktu = new Date(l.waktu).toLocaleString('id-ID', { timeZone: 'Asia/Jakarta' });
    const meta = [l.pelaku || 'Sistem', waktu + ' WIB', l.alasan, '#' + l.id].filter(Boolean).join(' · ');
    return `<details><summary>${x(title)}<small>${x(meta)}</small></summary><h3>Sebelum</h3><pre>${x(JSON.stringify(l.sebelum ?? 'Belum ada', null, 2))}</pre><h3>Sesudah</h3><pre>${x(JSON.stringify(d, null, 2))}</pre></details>`;
  }).join('');
}
function logs() {
  return [
    'Maksimal 500 perubahan terbaru. Buka catatan untuk membandingkan data sebelum dan sesudah.',
    '',
    `<div class="filters">${input('Cari nomor bukti, petugas, atau alasan', 'logQuery', 'search', search, 'placeholder="Contoh S-001 atau Petugas RT 01"')}</div>` +
      panel('Riwayat perubahan', '<div class="pad" id="logResults">' + logRows() + '</div>'),
  ];
}
function stats() {
  const month = filter.month;
  const prev = new Date(month + '-01T00:00Z');
  prev.setUTCMonth(prev.getUTCMonth() - 1);
  const all = list('statistik'),
    items = all.filter((s) => s.tanggal.startsWith(month)),
    old = all.filter((s) => s.tanggal.startsWith(prev.toISOString().slice(0, 7)));
  return [
    'Khusus menu Bank Sampah · bukan statistik seluruh situs RW',
    '',
    filters(false) +
      summary([
        ['Sesi', unique(items, 'sesi').length],
        ['Tampilan', sum(items, 'jumlah')],
        ['Estimasi peramban', unique(items, 'perangkat').length],
        ['Sesi bulan lalu', unique(old, 'sesi').length],
      ]) +
      panel(
        'Halaman yang dibuka',
        table(
          ['Halaman', 'Tampilan'],
          group(items, (s) => s.halaman)
            .map((a) => [x(a[0].halaman), sum(a, 'jumlah')])
            .sort((a, b) => b[1] - a[1]),
          [1],
        ),
      ) +
      note(
        'Sesi baru dimulai setelah 30 menit tanpa aktivitas. Peramban unik hanya perkiraan dan tidak menunjukkan jumlah penyetor.',
      ),
  ];
}
function guide() {
  return [
    'Gunakan akun dan bukti latihan saja.',
    '',
    panel(
      'Nasabah · Siti',
      pad(
        'Buka Saldo Saya, baca jadwal, lalu pilih S-001. Cocokkan dua jenis dan tekan Laporkan Kesalahan jika ada selisih. Saldo awal Rp20.000 ditambah Rp10.500 setelah sah, lalu dikurangi penarikan Rp10.000.',
      ),
    ) +
      panel(
        'Petugas RT 01',
        pad(
          'Pilih Catat Setoran, cari Siti dan masukkan 2 kg Botol PET serta 3 kg Kardus lewat Tambah Jenis. Periksa nilai, simpan, pilih Kirim ke RW dan centang bukti.',
        ),
      ) +
      panel(
        'Pengurus RW',
        pad(
          'Buka Serah Terima. Coba timbang kardus 2,8 kg dan tulis alasan. Periksa selisih, timbang ulang dan catat keputusan. Buka Rekap per Jenis, pilih Setoran Terverifikasi dan RT 01, lalu Unduh Excel.',
        ),
      ) +
      panel(
        'Bendahara',
        pad(
          'Pilih stok, isi harga jual dan simpan. Periksa tagihan, catat pembayaran sebagian sekali, lalu cocokkan Buku Kas. Hanya konfirmasikan penarikan yang telah dibayar.',
        ),
      ),
  ];
}
const form = (action, fields, title = 'Simpan', attrs = '') =>
  `<form data-form="${action}" ${attrs}>${fields}${submit(title)}</form>`;
const fields = (body) => `<div class="fields">${body}</div>`;
const hidden = (name, value) => `<input type="hidden" name="${name}" value="${x(value)}">`;
const chooseMember = () =>
  select('Nasabah', 'nasabah', [['', 'Pilih nasabah'], ...memberOptions()], '', 'required');
const reason = (label) => input(label || 'Alasan', 'alasan');
const refField = () => input('Referensi bukti', 'ref');
const regionField = (rt) => select('RT', 'rt', list('wilayah'), rt);
function lineInput(b = {}, sale = false) {
  const options = sale
    ? group(list('stok'), (s) => s.id)
        .filter((rows) => sum(rows, 'gram') > 0)
        .map((rows) => [rows[0].id, rows[0].jenis + ' · ' + kg(sum(rows, 'gram'))])
    : sources();
  return `<fieldset class="stack material"><legend>Rincian jenis</legend>${fields(select('Jenis', 'jenis', options, b.jenis, 'required') + berat('Berat bersih (kg)', 'kg', b.gram ? b.gram / 1000 : '') + (sale ? uang('Harga jual/kg', 'harga') : ''))}
    <div class="line"><output></output>${btn('Hapus jenis', 'remove', 'ghost')}</div><small class="error"></small></fieldset>`;
}
function deposit(edit, bag, sale = false) {
  const t = list('bukti').find((b) => b.kode === edit);
  const lines = t?.baris || [bag || {}];
  const action = sale ? 'jual' : t ? 'perbaiki' : 'setor';
  let top = sale
    ? input('Nama pembeli', 'pembeli') +
      fields(tanggal('Tanggal jual') + input('Jam jual WIB', 'jam', 'time'))
    : t
      ? hidden('kode', t.kode) +
        hidden('tanggal', t.tanggal) +
        note(identity(t.nasabah) + ' · ' + date(t.tanggal)) +
        reason('Alasan perubahan')
      : input('Cari nama atau ID', 'query', 'search', '', 'autocomplete="off"') +
        chooseMember() +
        fields(
          tanggal('Tanggal setor') +
            (bag
              ? hidden('kantong', bag.kode) + note('Kantong ' + x(bag.kode))
              : select('Sumber', 'sumber', ['Langsung', 'Penjemputan', 'Kegiatan RT'])),
        );
  if (bag?.nasabah)
    top = top.replace('value="' + x(bag.nasabah) + '"', 'value="' + x(bag.nasabah) + '" selected');
  show(
    sale ? 'Catat penjualan' : t ? 'Perbaiki ' + t.kode : 'Catat Setoran',
    form(
      action,
      top +
        `<div class="stack" id="lines">${lines.map((b) => lineInput(b, sale)).join('')}</div>${bag ? '' : btn('Tambah Jenis', 'addLine', '', 'add')}
    <div class="note" id="subtotal"></div>${!sale && !t ? check('Simpan sebagai draf', 'draf') : ''}
    ${check('Saya sudah memeriksa rincian dan total', 'review', 'required')}`,
      sale ? 'Simpan penjualan' : 'Simpan setoran',
    ),
  );
  calculate();
}
function calculate(strict = false) {
  const f = modal.querySelector('form'),
    sale = f.dataset.form === 'jual',
    items = [];
  let total = 0,
    g = 0,
    ok = true;
  for (const box of f.querySelectorAll('.material')) {
    const jenis = box.querySelector('select').value;
    const weight = box.querySelector('[name=kg]').value.trim();
    const grams = gram(weight);
    const harga = sale
      ? Number(box.querySelector('[name=harga]').value)
      : price(jenis, f.elements.tanggal.value);
    const value = Math.round((grams * harga) / 1000);
    let problem = !grams
      ? 'Berat harus positif, maksimal 3 desimal tanpa pemisah ribuan.'
      : !harga
        ? 'Harga belum tersedia pada tanggal ini.'
        : !value
          ? 'Nilai harus minimal Rp1.'
          : '';
    if (items.some((i) => (i.jenis || i.material) === jenis))
      problem = 'Gabungkan jenis yang sama dalam satu baris.';
    if (problem) ok = false;
    box.querySelector('.error').textContent = strict || weight ? problem : '';
    box.querySelector('output').textContent = harga
      ? rp(harga) + '/kg' + (grams ? ' · ' + rp(value) : '')
      : 'Tarif belum tersedia. Minta pengurus menetapkan harga untuk tanggal ini.';
    if (!problem) {
      total += value;
      g += grams;
    }
    items.push(
      sale
        ? { material: jenis, jumlah: weight.replace(',', '.'), harga_rp: harga }
        : { jenis, kg: weight, harga },
    );
  }
  const id = f.elements.nasabah?.value;
  $('#subtotal').textContent = (id ? nameOf(id) + ' · ' + id + ' · ' : '') + kg(g) + ' · ' + rp(total);
  if (strict && !ok) throw Error('Periksa rincian jenis yang ditandai.');
  return items;
}
function openAction(action, v) {
  const t = list('bukti').find((t) => t.kode === v);
  const code = hidden('kode', v);
  if (action === 'detail') return detail(v);
  if (action === 'deposit' || action === 'edit') return deposit(v || null);
  if (action === 'fromBag')
    return deposit(
      null,
      list('kantong').find((k) => k.kode === v),
    );
  if (action === 'sale') {
    if (!group(list('stok'), (s) => s.id).some((rows) => sum(rows, 'gram') > 0))
      return show(
        'Catat penjualan',
        note('Belum ada stok siap jual. Periksa pengesahan kiriman RW terlebih dahulu.'),
      );
    return deposit(null, null, true);
  }
  if (action === 'ship') {
    const availableItems = list('bukti').filter(available);
    return show(
      'Kirim ke RW',
      availableItems.length
        ? form(
            'kirim',
            tanggal('Tanggal kirim') +
              availableItems
                .map(
                  (b) =>
                    `<label class="check"><input type="checkbox" name="bukti" value="${x(b.kode)}">${x(b.kode)} · ${identity(b.nasabah)} · ${totals(b)}</label>`,
                )
                .join(''),
            'Kirim bukti',
          )
        : empty('Belum ada bukti siap kirim.'),
    );
  }
  if (action === 'verify') {
    const k = list('kiriman').find((k) => k.kode === v);
    return show(
      'Periksa ' + v,
      form(
        'periksa',
        code +
          tanggal('Tanggal pemeriksaan') +
          Object.entries(k.kirim)
            .map(([j, g], i) => berat(j + ' · dikirim ' + kg(g) + ' · diterima (kg)', 'g' + i))
            .join('') +
          '<output id="difference" class="note">Isi berat yang benar-benar diterima.</output>' +
          input('Alasan selisih atau keputusan timbang ulang', 'alasan', 'text', '', '') +
          check('Saya sudah memeriksa hasil timbang', 'review', 'required'),
        'Simpan pemeriksaan',
      ) +
        `<details><summary>Kembalikan ke RT untuk diperbaiki</summary>${form(
          'kembali',
          code +
            tanggal('Tanggal pengembalian') +
            select(
              'Bukti bermasalah',
              'bukti',
              list('bukti')
                .filter((b) => b.kiriman === v)
                .map((b) => b.kode),
            ) +
            reason(),
          'Kembalikan kiriman',
        )}</details>`,
    );
  }
  if (action === 'complain')
    return show(
      'Laporkan Kesalahan · ' + v,
      form('aduan', code + reason('Apa yang perlu diperiksa?'), 'Kirim laporan'),
    );
  if (action === 'reply')
    return show('Tanggapi laporan', form('jawab', hidden('id', v) + reason('Hasil pemeriksaan')));
  if (action === 'cancel')
    return show('Batalkan ' + v, form('batal', code + tanggal() + reason(), 'Batalkan bukti'));
  if (action === 'submitDraft')
    return show('Ajukan ' + v, form('ajukan', code + tanggal() + note(totals(t)), 'Ajukan verifikasi'));
  if (action === 'adjust')
    return show(
      'Koreksi tabungan · ' + v,
      form(
        'koreksi',
        hidden('bukti', v) +
          note(identity(t.nasabah) + ' · ' + totals(t)) +
          tanggal('Tanggal buku') +
          select('Arah', 'arah', ['Tambah', 'Kurang']) +
          uang() +
          refField() +
          reason() +
          hidden('sumber', 'Koreksi resmi'),
        'Catat penyesuaian',
      ),
    );
  if (action === 'opening' || action === 'openingCash')
    return show(
      'Saldo pembukaan',
      form(
        action === 'opening' ? 'awal' : 'kas_awal',
        (action === 'opening' ? chooseMember() : '') +
          tanggal() +
          uang() +
          refField() +
          reason('Hasil pencocokan') +
          input('Sumber buku', 'sumber') +
          check('Saldo sudah dicocokkan dengan pengurus', 'cocok', 'required'),
      ),
    );
  if (action === 'withdraw' || action === 'expense') {
    const tarik = action === 'withdraw';
    return show(
      tarik ? 'Penarikan tabungan' : 'Catat biaya',
      form(
        tarik ? 'tarik' : 'biaya',
        (tarik
          ? chooseMember() + '<output id="available"></output>'
          : input('Kategori biaya', 'kategori')) +
          tanggal('Tanggal bayar') +
          uang() +
          input('Nama penerima', 'penerima') +
          input(tarik ? 'Cara bayar' : 'Sumber dana', 'sumber') +
          refField() +
          input('Keterangan', 'catatan', 'text', '', '') +
          check('Pembayaran sudah berhasil', 'dibayar', 'required'),
        'Catat pembayaran',
      ),
    );
  }
  if (action === 'pay') {
    const j = list('jual').find((j) => j.id === v);
    return show(
      'Catat pembayaran',
      form(
        'bayar',
        note(x(j.pembeli) + ' · Sisa ' + rp(j.sisa_tagihan)) +
          hidden('penjualan', v) +
          fields(tanggal('Tanggal diterima') + input('Jam terima WIB', 'jam', 'time')) +
          uang('Nominal diterima') +
          refField() +
          check('Uang sudah diterima', 'dibayar', 'required'),
      ),
    );
  }
  if (action === 'member') {
    const rows = list('anggota').filter((a) => a.nasabah === v);
    return show(
      v ? 'Perubahan · ' + nameOf(v) : 'Tambah nasabah',
      (v
        ? table(
            ['RT', 'Mulai', 'Selesai', 'Status'],
            rows.map((r) => [
              x(r.rt),
              date(r.mulai),
              r.selesai ? date(r.selesai) : 'Sekarang',
              x(r.status),
            ]),
          ) +
          note(
            'Saldo ' +
              rp(balance(v)) +
              ' · ' +
              list('bukti').filter((t) => t.nasabah === v && !t.sah && !t.batal).length +
              ' bukti tertunda',
          )
        : '') +
        form(
          'anggota',
          (v ? hidden('nasabah', v) : input('Nomor nasabah', 'nasabah') + input('Nama lengkap', 'nama')) +
            fields(
              regionField(rows.at(-1)?.rt) +
                select('Keanggotaan', 'status', ['Aktif', 'Nonaktif', 'Ditutup']),
            ) +
            tanggal('Tanggal efektif') +
            reason(),
          'Simpan perubahan',
        ),
    );
  }
  if (action === 'bag')
    return show(
      'Pengambilan drop box',
      form(
        'kantong',
        fields(input('Kode titik', 'titik') + input('Kode kantong', 'kode')) +
          input('Lokasi', 'lokasi') +
          fields(tanggal('Tanggal pengambilan') + input('Jam WIB', 'jam', 'time', '08:00')) +
          select('Pemilik', 'nasabah', [['', 'Belum diketahui'], ...memberOptions()]) +
          fields(select('Jenis', 'jenis', sources()) + berat()),
      ),
    );
  if (action === 'price')
    return show(
      'Harga tabungan',
      form(
        'tarif',
        input('Jenis lama atau baru', 'jenis', 'text', '', 'list="jenis-list" required') +
          `<datalist id="jenis-list">${opts(sources())}</datalist>` +
          uang('Harga per kg', 'harga') +
          tanggal('Berlaku mulai') +
          check('Disetujui untuk diumumkan', 'umum'),
      ),
    );
  if (action === 'schedule') {
    const j = list('jadwal').find((j) => j.id === v) || {};
    return show(
      'Atur jadwal',
      form(
        'jadwal',
        (j.id ? hidden('id', j.id) : '') +
          fields(
            regionField(j.rt) +
              select('Status', 'status', ['terjadwal', 'ditunda', 'selesai', 'draf'], j.status),
          ) +
          fields(
            tanggal('Tanggal kegiatan', j.tanggal) + input('Jam WIB', 'jam', 'time', j.jam || '08:00'),
          ) +
          input('Lokasi', 'lokasi', 'text', j.lokasi) +
          input('Penanggung jawab', 'penanggung', 'text', j.penanggung) +
          input('Perubahan atau pengecualian', 'alasan', 'text', j.catatan, ''),
      ),
    );
  }
  if (action === 'lock')
    return show(
      'Tutup bulan ' + filter.month,
      form(
        'tutup',
        hidden('tanggal', filter.month + '-01') +
          check('Buku sudah cocok. Kunci bulan ini dan seluruh bulan sebelumnya.', 'setuju', 'required'),
        'Kunci periode',
      ),
    );
  if (action === 'link')
    return show(
      'Tautkan bukti',
      form(
        'tautkan',
        hidden('kode', activeDoc().kode) +
          select(
            'Bukti sah',
            'bukti',
            list('bukti')
              .filter((b) => b.sah)
              .map((b) => [b.kode, b.kode + ' · ' + nameOf(b.nasabah) + ' · ' + date(b.tanggal)]),
            '',
            'required',
          ) +
          check('Bukti berasal dari lembar yang sama', 'sesuai', 'required'),
        'Tautkan untuk dibandingkan',
      ),
    );
  if (action === 'rename') {
    const d = activeDoc();
    return show(
      'Konfirmasi nama baku',
      form(
        'nama_arsip',
        hidden('kode', d.kode) +
          note('Label asli dan hitungan di lembar sumber akan tetap tersimpan.') +
          select(
            'Baris asli',
            'posisi',
            d.baris.map((b, i) => [i + 1, i + 1 + ' · ' + b.jenis]),
            d.baris.findIndex((b) => b.ragu) + 1,
          ) +
          input('Nama baku', 'baku') +
          reason('Dasar konfirmasi'),
      ),
    );
  }
  if (action === 'import')
    return show(
      'Impor arsip RW',
      form(
        'preview',
        note(
          'Gunakan satu berkas JSON per lembar. Kode dan sumber harus tetap sama saat mengimpor ulang.',
        ) +
          (cfg.latihan ? btn('Muat contoh 27 Oktober', 'sample') : '') +
          input('Pilih berkas JSON', 'file', 'file', '', 'accept=".json"') +
          '<label>Isi arsip<textarea name="json" rows="9" required></textarea></label>',
        'Pratinjau',
      ),
    );
}
async function save(f) {
  const fd = new FormData(f),
    d = Object.fromEntries(fd),
    action = f.dataset.form;
  if (action === 'login') return openSession('password', d);
  if (action === 'preview') {
    let doc;
    try {
      doc = JSON.parse(d.json);
    } catch {
      throw Error('Format JSON tidak terbaca. Periksa kembali isi berkas.');
    }
    if (!Array.isArray(doc?.baris)) throw Error('Masukkan baris arsip.');
    doc.baris = doc.baris.map(({ kg, jenis, harga, tertulis, baku, ragu }) => ({
      kg,
      jenis,
      harga,
      tertulis,
      baku,
      ragu: !!ragu,
    }));
    const body = archiveView(doc, true);
    preview = doc;
    return show(
      'Pratinjau arsip',
      `<div class="stack">${body}${form('arsip', check('Saya menyetujui lembar ini sebagai arsip historis', 'setuju', 'required'), 'Setujui dan simpan')}</div>`,
    );
  }
  if (action === 'arsip') Object.assign(d, preview, { setuju: true });
  if (action === 'kantong' && !d.nasabah) delete d.nasabah;
  if (action === 'kirim') d.bukti = fd.getAll('bukti');
  if (action === 'tarif') d.umum = fd.has('umum');
  if (['tarik', 'biaya'].includes(action)) {
    d.dibayar = fd.has('dibayar');
    d.alasan = [d.kategori, d.penerima, d.catatan].filter(Boolean).join(' · ');
  }
  if (action === 'periksa') {
    const k = list('kiriman').find((k) => k.kode === d.kode);
    d.terima = Object.fromEntries(Object.keys(k.kirim).map((n, i) => [n, d['g' + i]]));
  }
  if (['setor', 'perbaiki', 'jual'].includes(action)) {
    d.baris = calculate(true);
    if (d.draf) d.status = 'Draf';
    for (const k of ['query', 'jenis', 'kg', 'harga', 'review', 'draf']) delete d[k];
  }
  const key = JSON.stringify(d);
  if (f.last !== key) {
    f.last = key;
    f.requestId = crypto.randomUUID();
  }
  const kunci = f.requestId;
  let result;
  if (action === 'jual')
    result = await rpc('catat_penjualan', {
      kunci,
      pembeli: d.pembeli,
      waktu: d.tanggal + 'T' + d.jam + ':00+07:00',
      baris: d.baris,
    });
  else if (action === 'bayar')
    result = await rpc('catat_pembayaran', {
      kunci,
      penjualan: d.penjualan,
      waktu: d.tanggal + 'T' + d.jam + ':00+07:00',
      nominal: d.nilai,
      referensi: d.ref,
    });
  else result = await rpc('ubah_rw', { aksi: action, data: d, kunci });
  if (action === 'arsip') {
    docCode = d.kode;
    archiveDate = archiveStatus = '';
  }
  modal.close();
  notify('Berhasil disimpan' + (result?.kode ? ' · ' + result.kode : ''));
  try {
    await refresh();
  } catch {
    notify('Tersimpan. Muat ulang untuk melihat data terbaru.');
  }
}
document.addEventListener('submit', async (e) => {
  e.preventDefault();
  if (busy) return;
  const f = e.target,
    button = f.querySelector('[type=submit]'),
    original = button.textContent;
  busy = button.disabled = true;
  button.textContent = 'Menyimpan…';
  try {
    await save(f);
  } catch (err) {
    f.querySelector(':scope > .error').textContent = err.message;
  } finally {
    busy = button.disabled = false;
    button.textContent = original;
  }
});
document.addEventListener('click', async (e) => {
  const el = e.target.closest('[data-act]');
  if (!el) return;
  e.preventDefault();
  if (busy) return;
  const { act: a, value: v } = el.dataset;
  try {
    if (a === 'close') return modal.close();
    if (a === 'menu') {
      const expanded = el.getAttribute('aria-expanded') !== 'true';
      el.setAttribute('aria-expanded', String(expanded));
      return;
    }
    if (a === 'google' && !cfg.latihan && cfg.googleLogin === true) {
      return await startGoogle(cfg.supabaseUrl);
    }
    if (a === 'retry') return await init();
    if (a === 'reload') return await refresh();
    if (a === 'logout') {
      try {
        await request(
          cfg.supabaseUrl + '/auth/v1/logout?scope=local',
          {},
          { apikey: cfg.publishableKey, Authorization: 'Bearer ' + token },
        );
      } finally {
        login();
      }
      return;
    }
    if (a === 'nav') {
      clearTimeout(timer);
      $('#pesan').textContent = '';
      page = v;
      search = state = '';
      filter.rt = filter.jenis = '';
      filter.by = 'sah';
      if (page === 'stat') filter.month = wib().slice(0, 7);
      else if (cfg.latihan) filter.month = today.slice(0, 7);
      render();
      window.scrollTo(0, 0);
      return;
    }
    if (a === 'mode') {
      mode = v;
      return render();
    }
    if (a === 'resetArchive') {
      archiveDate = archiveStatus = docCode = '';
      return render();
    }
    if (a === 'sample') {
      modal.querySelector('textarea').value = JSON.stringify(await rpc('contoh_arsip'), null, 2);
      return;
    }
    if (a === 'addLine' || a === 'remove') {
      if (a === 'addLine')
        $('#lines').insertAdjacentHTML(
          'beforeend',
          lineInput({}, modal.querySelector('form').dataset.form === 'jual'),
        );
      else if ($('#lines').childElementCount > 1) el.closest('fieldset').remove();
      else return;
      modal.querySelector('[name=review]').checked = false;
      return calculate();
    }
    if (a === 'print') return window.print();
    if (a === 'export') {
      el.disabled = true;
      try {
        await download(
          db,
          filter,
          page,
          mode === 'arsip' && page === 'rekap' ? activeDoc() : null,
          !!cfg.latihan,
        );
        notify('Unduhan Excel siap.');
      } finally {
        el.disabled = false;
      }
      return;
    }
    openAction(a, v);
  } catch (err) {
    notify(err.message);
  }
});
document.addEventListener('input', (e) => {
  const f = e.target.form,
    n = e.target.name,
    v = e.target.value;
  if (n === 'logQuery') {
    search = v;
    $('#logResults').innerHTML = logRows();
  }
  if (n === 'search') {
    search = v;
    $('#results').innerHTML = searchResults();
  }
  if (!f) return;
  if (n === 'query') {
    f.elements.nasabah.innerHTML = opts([
      ['', 'Pilih nasabah'],
      ...memberOptions().filter(([, label]) => label.toLowerCase().includes(v.toLowerCase())),
    ]);
  }
  if ($('#lines') && modal.open && n !== 'review') {
    f.elements.review.checked = false;
    calculate();
  }
  if (n === 'nasabah' && $('#available'))
    $('#available').textContent = 'Saldo tersedia · ' + rp(balance(v));
  if ($('#difference') && f.dataset.form === 'periksa') {
    const k = list('kiriman').find((t) => t.kode === f.elements.kode.value);
    $('#difference').textContent = Object.entries(k.kirim)
      .map(([name, g], i) => {
        const got = gram(f.elements['g' + i].value);
        return (
          name +
          ' · ' +
          (got
            ? got === g
              ? 'Cocok'
              : (got < g ? 'Kurang ' : 'Lebih ') + kg(Math.abs(got - g))
            : 'Isi kg positif')
        );
      })
      .join(' / ');
  }
});
document.addEventListener('change', async (e) => {
  const { name: n, value: v, id, files } = e.target;
  try {
    if (id === 'who') {
      const previous = who;
      who = v;
      e.target.disabled = true;
      try {
        await refresh(true);
        history.replaceState(null, '', '?akun=' + encodeURIComponent(who));
      } catch (err) {
        who = previous;
        e.target.value = who;
        throw err;
      } finally {
        e.target.disabled = false;
      }
      return;
    }
    if (n === 'file' && files[0]) {
      if (files[0].size > 150000) throw Error('Berkas terlalu besar.');
      modal.querySelector('textarea').value = await files[0].text();
      return;
    }
    if (e.target.form) return;
    if (n === 'doc') docCode = v;
    else if (n === 'archiveStatus') archiveStatus = v;
    else if (n === 'archiveDate') archiveDate = v;
    else if (n === 'state') state = v;
    else if (Object.hasOwn(filter, n) && !(n === 'month' && !v)) filter[n] = v;
    else return;
    render();
  } catch (err) {
    notify(err.message);
  }
});
modal.addEventListener('close', () => {
  modal.innerHTML = '';
  preview = null;
});
modal.addEventListener('cancel', (e) => {
  if (busy) e.preventDefault();
});
init();
