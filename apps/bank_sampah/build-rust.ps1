param(
    [ValidateSet('Web', 'Host', 'Android')]
    [string[]] $Platform = @('Web', 'Host'),
    [string] $AndroidNdk = $env:ANDROID_NDK_HOME
)

$ErrorActionPreference = 'Stop'
$core = Join-Path $PSScriptRoot '../../crates/bank_sampah_core'
$manifest = Join-Path $core 'Cargo.toml'
$targetDir = Join-Path $core 'target'
$cargoArgs = @('build', '--locked', '--release', '--features', 'bridge', '--manifest-path', $manifest, '--target-dir', $targetDir)

if ('Web' -in $Platform) {
    cargo @cargoArgs --target wasm32-unknown-unknown
    if ($LASTEXITCODE -ne 0) { throw 'Build Rust untuk web gagal.' }
    Copy-Item -LiteralPath (Join-Path $targetDir 'wasm32-unknown-unknown/release/bank_sampah_core.wasm') -Destination (Join-Path $PSScriptRoot 'web/bank_sampah_core.wasm') -Force
}

if ('Host' -in $Platform) {
    cargo @cargoArgs
    if ($LASTEXITCODE -ne 0) { throw 'Build Rust untuk tes Flutter gagal.' }
    $library = if ($env:OS -eq 'Windows_NT') { 'bank_sampah_core.dll' } elseif ($IsMacOS) { 'libbank_sampah_core.dylib' } else { 'libbank_sampah_core.so' }
    $hostDir = Join-Path $PSScriptRoot 'build/rust'
    New-Item -ItemType Directory -Force -Path $hostDir | Out-Null
    Copy-Item -LiteralPath (Join-Path $targetDir "release/$library") -Destination $hostDir -Force
}

if ('Android' -in $Platform) {
    if (-not $AndroidNdk) {
        $sdk = $env:ANDROID_HOME
        if (-not $sdk) { $sdk = $env:ANDROID_SDK_ROOT }
        if (-not $sdk -and $env:LOCALAPPDATA) { $sdk = Join-Path $env:LOCALAPPDATA 'Android/Sdk' }
        if (-not $sdk) { throw 'Tentukan ANDROID_NDK_HOME atau ANDROID_HOME.' }
        $AndroidNdk = Join-Path $sdk 'ndk/28.2.13676358'
    }
    $prebuilt = if ($env:OS -eq 'Windows_NT') { 'windows-x86_64/bin/clang.exe' } elseif ($IsMacOS) { 'darwin-x86_64/bin/clang' } else { 'linux-x86_64/bin/clang' }
    $clang = (Resolve-Path -LiteralPath (Join-Path $AndroidNdk "toolchains/llvm/prebuilt/$prebuilt")).Path
    $architectures = @(
        @{ Abi = 'arm64-v8a'; Rust = 'aarch64-linux-android'; Clang = 'aarch64-linux-android24' },
        @{ Abi = 'armeabi-v7a'; Rust = 'armv7-linux-androideabi'; Clang = 'armv7a-linux-androideabi24' },
        @{ Abi = 'x86_64'; Rust = 'x86_64-linux-android'; Clang = 'x86_64-linux-android24' }
    )
    foreach ($architecture in $architectures) {
        $triple = $architecture.Rust
        $prefix = 'CARGO_TARGET_' + $triple.ToUpperInvariant().Replace('-', '_')
        $originalLinker = [Environment]::GetEnvironmentVariable("${prefix}_LINKER")
        $originalFlags = [Environment]::GetEnvironmentVariable("${prefix}_RUSTFLAGS")
        try {
            [Environment]::SetEnvironmentVariable("${prefix}_LINKER", $clang)
            [Environment]::SetEnvironmentVariable("${prefix}_RUSTFLAGS", "-C link-arg=--target=$($architecture.Clang)")
            cargo @cargoArgs --target $triple
            if ($LASTEXITCODE -ne 0) { throw "Build Rust untuk $triple gagal." }
        } finally {
            [Environment]::SetEnvironmentVariable("${prefix}_LINKER", $originalLinker)
            [Environment]::SetEnvironmentVariable("${prefix}_RUSTFLAGS", $originalFlags)
        }
        $androidDir = Join-Path $PSScriptRoot "android/app/src/main/jniLibs/$($architecture.Abi)"
        New-Item -ItemType Directory -Force -Path $androidDir | Out-Null
        Copy-Item -LiteralPath (Join-Path $targetDir "$triple/release/libbank_sampah_core.so") -Destination $androidDir -Force
    }
}
