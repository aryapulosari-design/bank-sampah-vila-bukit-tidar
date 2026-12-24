param(
    [string] $Config = (Join-Path $PSScriptRoot 'config.json'),
    [switch] $WithApp,
    [switch] $WithLayanan,
    [switch] $WithStatistics,
    [switch] $PlayStorePublished
)

$ErrorActionPreference = 'Stop'
$settings = Get-Content -Raw -LiteralPath $Config | ConvertFrom-Json
if ($PlayStorePublished -and $settings.mode -cne 'production') {
    throw 'Tautan Play Store hanya untuk portal produksi setelah aplikasi terbit.'
}
$publicSettings = @{ mode = $settings.mode }
if ($settings.mode -cne 'demo') {
    $backend = $null
    if ($settings.mode -cnotin @('staging', 'production') -or
        -not [Uri]::TryCreate($settings.supabaseUrl, [UriKind]::Absolute, [ref] $backend) -or
        $backend.Scheme -ne 'https' -or -not $backend.Host -or $backend.UserInfo -or
        $settings.publishableKey -cnotmatch '^sb_publishable_[A-Za-z0-9_-]+$') {
        throw 'Konfigurasi portal harus memuat mode, URL Supabase HTTPS, dan publishable key.'
    }
    $publicSettings.supabaseUrl = $backend.GetLeftPart([UriPartial]::Authority)
    $publicSettings.publishableKey = $settings.publishableKey
    if ($settings.googleLogin -is [bool] -and $settings.googleLogin) { $publicSettings.googleLogin = $true }
}

$target = Join-Path $PSScriptRoot 'target'
$dist = Join-Path $PSScriptRoot 'dist'
if ($WithApp) {
    $dist = Join-Path $target "rw/$($settings.mode)/bank-sampah"
    $app = Join-Path $PSScriptRoot '../bank_sampah'
    $defines = @()
    if ($WithLayanan) { $defines += '--dart-define=LAYANAN_RW=true' }
    if ($settings.mode -cne 'demo') {
        $appConfig = Join-Path $app "config/$($settings.mode).json"
        $client = Get-Content -LiteralPath $appConfig -Raw | ConvertFrom-Json
        if ($client.APP_ENV -cne $settings.mode -or
            $client.SUPABASE_URL.TrimEnd('/') -cne $publicSettings.supabaseUrl -or
            $client.SUPABASE_PUBLISHABLE_KEY -cne $publicSettings.publishableKey) {
            throw 'Lingkungan dan proyek Supabase portal harus sama dengan aplikasi.'
        }
        $defines += "--dart-define-from-file=$appConfig"
    }
    & (Join-Path $app 'build-rust.ps1') -Platform Web
    Push-Location $app
    try {
        flutter build web --release --no-web-resources-cdn --base-href /bank-sampah/aplikasi/ --output "$dist/aplikasi" @defines
        if ($LASTEXITCODE -ne 0) { throw 'Build aplikasi web gagal.' }
    } finally {
        Pop-Location
    }
}
cargo build --locked --release --target wasm32-unknown-unknown --manifest-path (Join-Path $PSScriptRoot 'Cargo.toml') --target-dir $target
if ($LASTEXITCODE -ne 0) { throw 'Build Rust gagal.' }

New-Item -ItemType Directory -Force -Path $dist | Out-Null
wasm-bindgen (Join-Path $target 'wasm32-unknown-unknown/release/bank_sampah_portal.wasm') --target web --no-typescript --out-dir $dist --out-name portal
if ($LASTEXITCODE -ne 0) { throw 'Pembuatan modul WebAssembly gagal.' }

if ($WithLayanan) {
    if ($settings.mode -eq 'demo') { throw 'Jalankan npm start dari apps/portal untuk latihan dengan PostgreSQL lokal.' }
    $publicSettings.layanan = $true
    $publicSettings.statistik = [bool] $WithStatistics
    $clientFolder = Join-Path $dist 'layanan'
    New-Item -ItemType Directory -Force -Path $clientFolder | Out-Null
    Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'layanan') -File | Copy-Item -Destination $clientFolder -Force
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'node_modules/exceljs/dist/exceljs.min.js') -Destination $clientFolder -Force
}
foreach ($file in @('index.html', 'portal.css', 'publik.mjs', '_headers')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $dist -Force
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'assets') -Destination $dist -Recurse -Force
$index = Join-Path $dist 'index.html'
$html = [IO.File]::ReadAllText($index)
$secondary = if ($WithApp) { '<a class="button outline" href="aplikasi/">Buka aplikasi web</a>' }
             else { '<a class="button outline" href="#material">Material diterima</a>' }
$html = $html.Replace('<!-- secondary-action -->', $secondary)
if ($PlayStorePublished) {
    $html = $html.Replace('<!-- google-play -->',
        '<a class="button" href="https://play.google.com/store/apps/details?id=org.rw11merjosari.bank_sampah">Unduh di Google Play</a>')
}
[IO.File]::WriteAllText($index, $html)
[IO.File]::WriteAllText((Join-Path $dist 'config.json'), ($publicSettings | ConvertTo-Json -Compress))
[IO.File]::WriteAllText((Join-Path $dist 'bootstrap.js'), @'
import init from './portal.js';
try {
  await init();
} catch {
  for (const region of document.querySelectorAll('main [aria-live]')) {
    region.textContent = 'Portal belum bisa dimuat. Muat ulang halaman.';
  }
}
'@)
Write-Output $dist
