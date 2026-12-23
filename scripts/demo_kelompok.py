"""Kemas latihan lokal setelah build demo Flutter Web dan portal Rust."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parents[1]
portal = root / "apps/portal"
build = portal / "target/rw/demo/bank-sampah"
dest = root / "rilis/demo/Web-Latihan-RW11.zip"
dest.parent.mkdir(parents=True, exist_ok=True)
launcher = r"""@echo off
setlocal
cd /d "%~dp0apps\portal"
where node >nul 2>&1 || goto perlu_node
where npm >nul 2>&1 || goto perlu_node
if exist node_modules\.selesai-rw11 goto mulai
echo Menyiapkan latihan. Pada pemakaian pertama, sambungkan laptop ke internet.
call npm ci --ignore-scripts --include=dev --no-fund --no-audit
if errorlevel 1 goto gagal
echo ok>node_modules\.selesai-rw11
:mulai
echo Biarkan jendela ini terbuka. Tunggu sampai alamat latihan tampil.
node demo/server.mjs
if errorlevel 1 goto gagal
exit /b
:perlu_node
echo Pasang Node.js dan npm dari https://nodejs.org/ lalu buka kembali berkas ini.
pause
exit /b 1
:gagal
echo Periksa koneksi, izin tulis folder, atau apakah latihan sudah berjalan di port 8211.
pause
exit /b 1
"""
readme = """BANK SAMPAH KLASIK  /  RW XI MERJOSARI
Latihan dengan data rekaan. Jangan masukkan data pribadi atau pembayaran sungguhan.

1. Ekstrak semua berkas ke folder yang bisa ditulis, misalnya C:\\LatihanRW11.
2. Pasang Node.js beserta npm dari https://nodejs.org/ jika belum ada.
3. Windows: klik dua kali Mulai-Demo.cmd. Internet diperlukan saat persiapan pertama.
   macOS/Linux: buka terminal di folder ini dan jalankan dua perintah berikut
   npm --prefix apps/portal ci --ignore-scripts --include=dev
   npm --prefix apps/portal start
4. Setelah alamat muncul, buka dengan Chrome atau Edge pada laptop yang sama.
   http://127.0.0.1:8211/bank-sampah/layanan/  untuk transaksi RT dan RW
   http://127.0.0.1:8211/bank-sampah/           untuk portal umum
   http://127.0.0.1:8211/bank-sampah/aplikasi/ untuk simulasi Flutter terpisah
5. Pilih Akun latihan di bagian atas. Semua akun demo tanpa kata sandi.
6. Akhiri dengan Ctrl+C. Data latihan web tersimpan di apps/portal/.latihan.
   Untuk mulai dari awal, hentikan server dan ekstrak ZIP asli ke folder baru.
   Jangan menyalin folder .latihan saat membagikan aplikasi. Satu server per laptop.

Lihat panduan dan hasil QA di https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar
"""
for f in ("portal_bg.wasm", "aplikasi/main.dart.js", "aplikasi/bank_sampah_core.wasm"):
    assert (build / f).is_file(), f"Build demo belum lengkap: {f}"
assert '"demo"' in (build / "config.json").read_text(encoding="utf-8-sig")
with ZipFile(dest, "w", ZIP_DEFLATED, compresslevel=6) as z:
    z.writestr("Mulai-Demo.cmd", launcher.replace("\n", "\r\n"))
    z.writestr("BACA-DULU.txt", readme.replace("\n", "\r\n"))
    files = [portal / name for name in (
        "package.json", "package-lock.json", "index.html", "portal.css", "publik.mjs",
        "demo/db.mjs", "demo/arsip.json", "demo/server.mjs",
    )]
    files.extend((root / "supabase/migrations").glob("*.sql"))
    files.extend(build / f for f in ("bootstrap.js", "portal_bg.wasm", "portal.js"))
    for folder in (portal / "assets", portal / "layanan", build / "aplikasi"):
        files.extend(p for p in folder.rglob("*") if p.is_file() and not p.name.startswith("."))
    for p in sorted(files):
        assert p.suffix not in {".keystore", ".jks", ".env", ".map"}
        z.write(p, p.relative_to(root).as_posix())
with ZipFile(dest) as z:
    assert z.testzip() is None
    print(dest.name, len(z.namelist()), dest.stat().st_size)
