import { report, checkArchive } from './laporan.mjs';

// Berkas dibuat di peramban dari respons yang sudah dibatasi oleh akun di PostgreSQL.
export function sheets(db, filter, page, doc) {
  if (doc) {
    if (db.peran !== 'rw') throw Error('Arsip hanya untuk pengurus RW.');
    const a = checkArchive(doc);
    return [
      [
        'Rekap per Jenis',
        [
          'No.',
          'Label asli',
          'Nama baku',
          'Berat (kg)',
          'Harga/kg (Rp)',
          'Tertulis (Rp)',
          'Hitung (Rp)',
          'Selisih (Rp)',
          'Nama',
        ],
        a.rows.map((b, i) => [
          i + 1,
          b.jenis,
          b.baku,
          b.gram / 1000,
          b.harga,
          b.tertulis,
          b.nilai,
          b.selisih,
          b.ragu ? 'Perlu konfirmasi nama' : '',
        ]),
        ['Total lembar', null, null, a.gram / 1000, null, doc.tertulis, a.nilai, a.selisih],
      ],
    ];
  }
  const r = report(db, filter);
  const out = [];
  if (['rw', 'rt'].includes(db.peran) && page !== 'kas') {
    out.push(
      [
        'Rekap per Jenis',
        ['Jenis', 'Berat (kg)', 'Harga/kg (Rp)', 'Nilai (Rp)', 'Bukti asal'],
        r.rows.map((b) => [b.jenis, b.gram / 1000, b.harga, b.nilai, b.bukti.join(', ')]),
        ['Total', r.kg, null, r.nilai],
      ],
      [
        'Rekap RT',
        ['RT', 'Penyetor unik', 'Bukti sah', 'Berat (kg)', 'Nilai (Rp)', 'Tertunda'],
        r.wilayah,
        ['Total', r.orang, r.sah.length, r.kg, r.nilai, r.pending.length],
      ],
      [
        'Detail Setoran',
        [
          'Bukti',
          'Tanggal setor',
          'Tanggal sah',
          'ID nasabah',
          'RT',
          'Sumber',
          'Jenis',
          'Berat (kg)',
          'Harga/kg (Rp)',
          'Subtotal (Rp)',
          'Status',
          'Petugas',
        ],
        r.sah.flatMap((t) =>
          t.baris.map((b) => [
            t.kode,
            t.tanggal,
            t.sah,
            t.nasabah,
            t.rt,
            t.sumber,
            b.jenis,
            b.gram / 1000,
            b.harga,
            b.nilai,
            t.status,
            t.petugas,
          ]),
        ),
      ],
    );
  }
  const journal = (name, rows) => [
    name,
    [
      'Tanggal buku',
      'Bukti',
      'ID nasabah',
      'Kategori',
      'Keterangan',
      'Sumber',
      'Petugas',
      'Awal (Rp)',
      'Masuk (Rp)',
      'Keluar (Rp)',
      'Akhir (Rp)',
      'Rujukan',
    ],
    rows.map((j) => [
      j.tanggal,
      j.ref,
      j.nasabah,
      j.kategori,
      j.keterangan,
      j.sumber,
      j.petugas,
      j.awal,
      j.masuk,
      j.keluar,
      j.akhir,
      j.bukti,
    ]),
  ];
  if (page === 'bulanan' && db.peran === 'rw') out.push(journal('Mutasi Tabungan', r.saving));
  if (['kas', 'bulanan'].includes(page) && ['rw', 'bendahara'].includes(db.peran))
    out.push(journal('Buku Kas', r.cash));
  if (['rw', 'rt'].includes(db.peran) && page !== 'kas') {
    out.push(
      [
        'Serah Terima',
        [
          'Kiriman',
          'Tanggal kirim',
          'RT',
          'Jenis',
          'Kirim (kg)',
          'Terima (kg)',
          'Selisih (kg)',
          'Status',
          'Pengirim',
          'Penerima',
          'Tanggal periksa',
          'Tindak lanjut',
        ],
        r.kiriman,
      ],
      [
        'Drop Box',
        [
          'Titik',
          'Lokasi',
          'RT',
          'Tanggal ambil',
          'Jam WIB',
          'Kantong',
          'ID nasabah',
          'Jenis',
          'Berat (kg)',
          'Status',
          'Bukti',
          'Petugas',
        ],
        r.bags.map((k) => [
          k.titik,
          k.lokasi,
          k.rt,
          k.tanggal,
          k.jam,
          k.kode,
          k.nasabah,
          k.jenis,
          k.gram / 1000,
          r.bagStatus(k),
          k.bukti,
          k.petugas,
        ]),
      ],
    );
  }
  return out;
}

export async function download(db, filter, page, doc, demo) {
  if (!globalThis.ExcelJS)
    await new Promise((ok, fail) => {
      const script = document.createElement('script');
      script.src = './exceljs.min.js';
      script.onload = ok;
      script.onerror = () => fail(Error('Excel belum termuat. Periksa koneksi lalu coba lagi.'));
      document.head.append(script);
    });
  const book = new globalThis.ExcelJS.Workbook();
  const selection = sheets(db, filter, page, doc);
  if (!selection.length) throw Error('Laporan tidak tersedia untuk akun ini.');
  const time = new Date().toLocaleString('id-ID', { timeZone: 'Asia/Jakarta' });
  const scope = doc
    ? `Arsip RW XI, ${doc.tanggal}, ${doc.kode}, ${checkArchive(doc).cocok ? 'hitungan cocok' : 'perlu diperiksa'}. ${demo ? 'Simulasi persetujuan' : 'Disetujui untuk arsip'}.`
    : `${filter.month}, ${db.rt || filter.rt ? 'RT ' + (db.rt || filter.rt) : 'seluruh RW XI'}, ${filter.jenis || 'semua jenis'}. ${page === 'kas' ? 'Pembayaran aktual' : 'Setoran sah menurut tanggal ' + (filter.by === 'sah' ? 'pengesahan' : 'setor') + '.'}`;
  for (const [name, headers, data, total] of selection) {
    const sheet = book.addWorksheet(name, {
      views: [{ state: 'frozen', ySplit: 8, xSplit: 2, showGridLines: false }],
      pageSetup: {
        orientation: 'landscape',
        fitToPage: true,
        fitToWidth: 1,
        fitToHeight: 0,
        printTitlesRow: '1:8',
        margins: { left: 0.25, right: 0.25, top: 0.25, bottom: 0.25, header: 0, footer: 0 },
      },
    });
    sheet.getColumn(1).width = 2.8;
    const font = { name: 'Helvetica Neue', size: 10, color: { argb: 'FF18332C' } };
    for (const [n, text] of [
      [2, 'Bank Sampah Klasik RW XI Merjosari'],
      [3, name],
      [5, scope],
      [
        6,
        doc
          ? doc.sumber + '. Satu lembar historis. RT dan penyetor belum tersedia.'
          : 'Sumber buku layanan RW XI. Tanggal dan status mengikuti masing-masing bukti.',
      ],
      [7, (demo ? 'Lingkungan latihan. ' : '') + 'Diunduh ' + time + ' WIB'],
    ]) {
      const cell = sheet.getCell(n, 2);
      cell.value = text;
      cell.font = { ...font, size: n === 2 ? 14 : 10, bold: n <= 3 };
      sheet.getRow(n).height = n === 2 ? 24 : 17;
    }
    headers.forEach((h, i) => {
      sheet.getCell(2, i + 2).border = { bottom: { style: 'thin', color: { argb: 'FF95B9AA' } } };
      const width = data.reduce(
        (w, row) => Math.max(w, String(row[i] ?? '').length + 4),
        Math.max(h.length + 6, 16),
      );
      sheet.getColumn(i + 2).width = Math.min(46, width);
    });
    const rows = [headers, ...data, ...(total && data.length ? [total] : [])];
    rows.forEach((record, index) => {
      const row = sheet.getRow(8 + index),
        heading = index === 0,
        last = record === total;
      row.height = 14;
      headers.forEach((h, i) => {
        const cell = row.getCell(i + 2),
          v = record[i];
        const date = !heading && h.startsWith('Tanggal') && v;
        cell.value = date ? new Date(v + 'T00:00:00Z') : (v ?? null);
        cell.font = { ...font, bold: heading || last };
        cell.alignment = {
          vertical: 'middle',
          horizontal: heading ? 'center' : typeof v === 'number' ? 'right' : 'left',
          wrapText: !heading,
        };
        if (typeof v === 'string' && !heading)
          row.height = Math.max(
            row.height,
            14 * Math.ceil((v.length + 2) / (sheet.getColumn(i + 2).width - 2)),
          );
        if (date) cell.numFmt = 'dd/mm/yyyy';
        if (typeof v === 'number')
          cell.numFmt = h.includes('(kg)') ? '0.000' : h.includes('(Rp)') ? '"Rp"#,##0' : '0';
        if (heading || last)
          cell.fill = {
            type: 'pattern',
            pattern: 'solid',
            fgColor: { argb: last ? 'FFE3F2E7' : 'FFF2F2F2' },
          };
      });
    });
    if (data.length)
      sheet.autoFilter = {
        from: { row: 8, column: 2 },
        to: { row: 8 + data.length, column: headers.length + 1 },
      };
  }
  const blob = new Blob([await book.xlsx.writeBuffer()], {
    type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download =
    (demo ? 'Latihan-' : '') +
    (doc ? doc.kode : 'RW11-' + filter.month + '-' + (filter.rt || db.rt || page)) +
    '.xlsx';
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 30000);
}
