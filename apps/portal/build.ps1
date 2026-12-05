param([string] $Config = (Join-Path $PSScriptRoot 'config.json'))

$ErrorActionPreference = 'Stop'
$settings = Get-Content -Raw -LiteralPath $Config | ConvertFrom-Json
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
}

$target = Join-Path $PSScriptRoot 'target'
$dist = Join-Path $PSScriptRoot 'dist'
cargo build --locked --release --target wasm32-unknown-unknown --manifest-path (Join-Path $PSScriptRoot 'Cargo.toml') --target-dir $target
if ($LASTEXITCODE -ne 0) { throw 'Build Rust gagal.' }

New-Item -ItemType Directory -Force -Path $dist | Out-Null
wasm-bindgen (Join-Path $target 'wasm32-unknown-unknown/release/bank_sampah_portal.wasm') --target web --no-typescript --out-dir $dist --out-name portal
if ($LASTEXITCODE -ne 0) { throw 'Pembuatan modul WebAssembly gagal.' }

foreach ($file in @('index.html', 'portal.css', '_headers')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $dist -Force
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'assets') -Destination $dist -Recurse -Force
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
