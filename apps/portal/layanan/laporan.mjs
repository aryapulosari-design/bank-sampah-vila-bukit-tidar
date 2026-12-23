export const sum = (xs, field) => xs.reduce((n, x) => n + Number(x[field] ?? 0), 0);
export const unique = (xs, field) => [...new Set(xs.map((x) => x[field]))];
export const group = (rows, fn) => {
  const map = new Map();
  for (const row of rows) {
    const key = fn(row);
    if (!map.has(key)) map.set(key, []);
    map.get(key).push(row);
  }
  return [...map.values()];
};
export function gram(value) {
  const text = String(value).trim();
  if (!/^\d{1,5}([.,]\d{1,3})?$/.test(text)) return null;
  const [whole, decimal = ''] = text.split(/[.,]/);
  return Number(whole) * 1000 + Number(decimal.padEnd(3, '0')) || null;
}
export function checkArchive(doc) {
  if (
    !doc?.kode ||
    !doc.sumber ||
    !/^\d{4}-\d\d-\d\d$/.test(doc.tanggal) ||
    !Array.isArray(doc.baris) ||
    !doc.baris.length ||
    !Number.isSafeInteger(doc.tertulis) ||
    doc.tertulis <= 0
  )
    throw Error('Lengkapi kode, sumber, tanggal, total tertulis dan baris arsip.');
  const rows = doc.baris.map((b, i) => {
    const g = b.gram ?? gram(b.kg);
    if (
      !b.jenis?.trim() ||
      !Number.isSafeInteger(g) ||
      g <= 0 ||
      !Number.isSafeInteger(b.harga) ||
      b.harga <= 0 ||
      !Number.isSafeInteger(b.tertulis) ||
      b.tertulis <= 0
    )
      throw Error('Periksa jenis, kg, harga dan nilai baris ' + (i + 1) + '.');
    const nilai = Math.round((g * b.harga) / 1000);
    return { ...b, gram: g, nilai, selisih: b.tertulis - nilai };
  });
  const nilai = sum(rows, 'nilai'),
    selisih = doc.tertulis - nilai;
  return {
    rows,
    gram: sum(rows, 'gram'),
    nilai,
    selisih,
    cocok: selisih === 0 && rows.every((r) => !r.selisih),
  };
}
export function byType(receipts) {
  const detail = receipts.flatMap((t) =>
    t.baris.map((b) => ({
      ...b,
      kode: t.kode,
      nasabah: t.nasabah,
      rt: t.rt,
      sumber: t.sumber,
      tanggal: t.tanggal,
      sah: t.sah,
      status: t.status,
    })),
  );
  return group(detail, (b) => JSON.stringify([b.jenis, b.harga])).map((xs) => ({
    jenis: xs[0].jenis,
    harga: xs[0].harga,
    gram: sum(xs, 'gram'),
    nilai: sum(xs, 'nilai'),
    bukti: unique(xs, 'kode'),
  }));
}
export function ledger(rows, key) {
  const totals = new Map();
  return rows
    .filter((j) => j[key])
    .map((j) => {
      const account = key === 'kas' ? 'RW' : j.nasabah;
      const awal = totals.get(account) ?? 0;
      const akhir = awal + Number(j[key]);
      totals.set(account, akhir);
      return { ...j, awal, masuk: Math.max(0, j[key]), keluar: Math.max(0, -j[key]), akhir };
    });
}
export function report(db, filter) {
  const { month, rt, jenis, by = 'sah' } = filter;
  const inMonth = (d) => d?.startsWith(month),
    before = (d) => d && d.slice(0, 7) <= month;
  const region = (x) => !rt || x.rt === rt;
  const receipts = (db.bukti || [])
    .filter(region)
    .map((t) => ({ ...t, baris: t.baris.filter((b) => !jenis || b.jenis === jenis) }))
    .filter((t) => t.baris.length);
  const sah = receipts.filter((t) => t.sah && inMonth(t[by]));
  const pending = receipts.filter(
    (t) => t.status !== 'Draf' && before(t.tanggal) && !before(t.sah) && !before(t.batal),
  );
  const rows = byType(sah);
  const wilayah = unique([...sah, ...pending], 'rt')
    .sort()
    .map((n) => {
      const xs = sah.filter((t) => t.rt === n),
        detail = xs.flatMap((t) => t.baris);
      return [
        n,
        unique(xs, 'nasabah').length,
        xs.length,
        sum(detail, 'gram') / 1000,
        sum(detail, 'nilai'),
        pending.filter((t) => t.rt === n).length,
      ];
    });
  const kiriman = (db.kiriman || [])
    .filter((k) => region(k) && inMonth(k.tanggal))
    .flatMap((k) =>
      Object.entries(k.kirim)
        .filter(([name]) => !jenis || jenis === name)
        .map(([name, g]) => [
          k.kode,
          k.tanggal,
          k.rt,
          name,
          g / 1000,
          k.terima ? k.terima[name] / 1000 : null,
          k.terima ? (k.terima[name] - g) / 1000 : null,
          k.status,
          k.pengirim,
          k.penerima,
          k.diperiksa,
          k.alasan,
        ]),
    );
  const bags = (db.kantong || []).filter(
    (k) => region(k) && (!jenis || k.jenis === jenis) && before(k.tanggal),
  );
  const bagStatus = (k) =>
    !k.nasabah
      ? 'Menunggu identifikasi'
      : before(receipts.find((t) => t.kode === k.bukti)?.sah)
        ? 'Disahkan'
        : 'Menunggu pengesahan';
  const stock = (db.stok || []).filter((s) => before(s.tanggal) && (!jenis || s.jenis === jenis));
  const book = db.jurnal || [],
    entries = book.filter((j) => inMonth(j.tanggal)),
    prev = book.filter((j) => j.tanggal.slice(0, 7) < month);
  const saldo = (key) => ({ awal: sum(prev, key), akhir: sum(prev, key) + sum(entries, key) });
  const mutasi = (key) => ledger(book, key).filter((j) => inMonth(j.tanggal));
  return {
    sah,
    pending,
    rows,
    wilayah,
    kiriman,
    bags: bags.filter((k) => inMonth(k.tanggal)),
    bagStatus,
    fisik: sum(
      bags.filter((k) => bagStatus(k) !== 'Disahkan'),
      'gram',
    ),
    tanpaNama: sum(
      bags.filter((k) => !k.nasabah),
      'gram',
    ),
    stock: sum(stock, 'gram'),
    stokJenis: group(stock, (x) => x.jenis).map((xs) => [xs[0].jenis, sum(xs, 'gram') / 1000]),
    kg: sum(rows, 'gram') / 1000,
    nilai: sum(rows, 'nilai'),
    orang: unique(sah, 'nasabah').length,
    kas: saldo('kas'),
    tabungan: saldo('tabungan'),
    tarik: -sum(
      entries.filter((j) => j.kategori === 'Penarikan'),
      'tabungan',
    ),
    cash: mutasi('kas'),
    saving: mutasi('tabungan'),
  };
}
