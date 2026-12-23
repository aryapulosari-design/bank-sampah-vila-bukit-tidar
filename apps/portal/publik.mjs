// Informasi yang boleh dibaca tanpa akun berasal dari fungsi publik khusus.
const cfg = await fetch('config.json', { cache: 'no-store' })
  .then((r) => r.json())
  .catch(() => null);
if (cfg?.latihan || (cfg?.layanan && cfg.mode !== 'demo')) {
  const request = async (name, args = {}) => {
    const res = await fetch(cfg.latihan ? 'rpc' : cfg.supabaseUrl + '/rest/v1/rpc/' + name, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        ...(!cfg.latihan ? { apikey: cfg.publishableKey } : {}),
      },
      body: JSON.stringify(cfg.latihan ? { name, args } : args),
    });
    if (!res.ok) throw Error('Informasi belum tersedia');
    return res;
  };
  document.querySelector('#akses-rw').hidden = false;
  const target = document.querySelector('#tarif');
  try {
    const { harga, jadwal } = await (await request('publik_rw')).json();
    const list = document.createElement('ul');
    list.className = 'materials-list';
    for (const h of harga || []) {
      const li = document.createElement('li');
      li.textContent = h.jenis + ' · Rp' + h.harga.toLocaleString('id-ID') + '/kg';
      list.append(li);
    }
    if (harga?.length) target.replaceChildren(list);
    else target.textContent = 'Belum ada harga yang disetujui untuk diumumkan.';
    for (const j of jadwal || []) {
      const p = document.createElement('p');
      p.textContent =
        'RT ' +
        j.rt +
        ' · ' +
        j.lokasi +
        ' · ' +
        new Date(j.mulai).toLocaleString('id-ID', {
          timeZone: 'Asia/Jakarta',
          dateStyle: 'long',
          timeStyle: 'short',
        }) +
        ' WIB · ' +
        j.status;
      document.querySelector('#jadwal-rt').append(p);
    }
  } catch {
    target.textContent = 'Harga belum bisa dimuat. Coba muat ulang halaman.';
  }
  // Hanya sesi layanan, tanpa nama, kontak atau data transaksi.
  if (cfg.latihan || cfg.statistik) {
    const log = () => {
      try {
        const now = Date.now(),
          key = 'bank.rw11.';
        const cached = JSON.parse(localStorage.getItem(key + 'sesi') || '{}');
        const sesi = now - cached.waktu < 1800000 ? cached.id : crypto.randomUUID();
        const perangkat = localStorage.getItem(key + 'perangkat') || crypto.randomUUID();
        localStorage.setItem(key + 'perangkat', perangkat);
        localStorage.setItem(key + 'sesi', JSON.stringify({ id: sesi, waktu: now }));
        const pages = {
          '#jadwal': 'Jadwal',
          '#laporan': 'Laporan',
          '#material': 'Material',
          '#berita': 'Berita',
          '#panduan': 'Panduan',
        };
        request('kunjung_rw', { halaman: pages[location.hash] || 'Beranda', sesi, perangkat }).catch(
          () => {},
        );
      } catch {
        /* Portal tetap tersedia jika penyimpanan peramban tidak aktif. */
      }
    };
    log();
    window.addEventListener('hashchange', log);
  }
}
