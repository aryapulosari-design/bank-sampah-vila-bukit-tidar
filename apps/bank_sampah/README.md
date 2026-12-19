# Bank Sampah Klasik · RW XI Merjosari

Android merupakan sasaran utama. Antarmuka Flutter memakai modul Rust melalui FFI di Android dan WebAssembly di web. Kotlin menjalankan `MainActivity`.

## Android

Dari direktori ini, setelah memasang [target Rust dan Android NDK](../../docs/RILIS.md), jalankan perintah berikut.

```powershell
.\build-rust.ps1 -Platform Android,Host
flutter pub get
flutter test
flutter run --flavor demo -d <id-perangkat>
```

[Panduan simulasi dan situs RW](../../README.md) · [Rilis Google Play](../../docs/RILIS.md#google-play)
