"""Kumpulkan hasil build Android dan web tanpa mengubah berkas asli."""
import argparse
import json
import shutil
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("mode", choices=["demo", "staging", "production"])
parser.add_argument("--web", action="store_true", help="Hanya buat ZIP web")
args = parser.parse_args()
mode = args.mode
root = Path(__file__).resolve().parents[1]
site = root / "apps/portal/target/rw" / mode / "bank-sampah"
build = root / "apps/bank_sampah/build"
dest = root / "rilis" / mode
if not (site / "config.json").is_file():
    parser.error("Jalankan build.ps1 -WithApp untuk lingkungan ini dahulu.")
if json.loads((site / "config.json").read_text(encoding="utf8"))["mode"] != mode:
    parser.error("Mode portal tidak cocok.")
for item in ["index.html", "portal_bg.wasm", "aplikasi/index.html",
             "aplikasi/main.dart.js", "aplikasi/bank_sampah_core.wasm"]:
    if not (site / item).is_file():
        parser.error(f"Build belum lengkap. Periksa {item}")

outputs = build / "app/outputs"
android = [outputs / f"flutter-apk/app-{mode}-release.apk",
           outputs / f"bundle/{mode}Release/app-{mode}-release.aab"]
if not args.web and not all(p.is_file() for p in android):
    parser.error("Bangun APK dan AAB terlebih dahulu atau gunakan --web.")

web = dest / "web"
web.mkdir(parents=True, exist_ok=True)
archive = web / f"bank-sampah-{mode}.zip"
temp = archive.with_suffix(".tmp")
with ZipFile(temp, "w", ZIP_DEFLATED, compresslevel=1) as z:
    for path in sorted(site.rglob("*")):
        if path.is_file():
            z.write(path, path.relative_to(site.parent))
temp.replace(archive)
if not args.web:
    (dest / "android").mkdir(exist_ok=True)
    for path in android:
        shutil.copy2(path, dest / "android")
    if mode == "demo":
        for name in ["masuk", "warga", "jadwal", "riwayat", "bukti"]:
            photo = build / f"qa/android-{name}.png"
            if photo.exists():
                (dest / "pratinjau").mkdir(exist_ok=True)
                shutil.copy2(photo, dest / "pratinjau")
print(archive if args.web else dest)
