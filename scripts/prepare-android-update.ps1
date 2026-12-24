# Jalankan setelah flutter build apk --flavor production --release.
param(
    [string] $BuildTools = "$env:LOCALAPPDATA/Android/Sdk/build-tools/36.0.0",
    [string] $ReleaseDir = "$PSScriptRoot/../rilis/Android-RW11"
)
$root = (Resolve-Path "$PSScriptRoot/..").Path
$apk = "$root/apps/bank_sampah/build/app/outputs/flutter-apk/app-production-release.apk"
if ((git -C $ReleaseDir branch --show-current) -ne 'android-rw11') { throw 'Gunakan cabang android-rw11' }
$meta = (& "$BuildTools/aapt.exe" dump badging $apk | Select-Object -First 1)
if ($meta -notmatch "^package: name='org\.rw11merjosari\.bank_sampah' versionCode='(\d+)' versionName='(\d+\.\d+\.\d+)'") {
    throw 'Identitas APK tidak sesuai.'
}
$code = [int]$Matches[1]
$version = $Matches[2]
if (!(Select-String -Path "$root/apps/bank_sampah/pubspec.yaml" -SimpleMatch "version: $version+$code")) {
    throw 'Versi APK berbeda dari pubspec.yaml.'
}
$manifest = Join-Path $ReleaseDir 'latest.json'
$previous = '1.0.5'
if (Test-Path -LiteralPath $manifest) {
    $latest = Get-Content -Raw -LiteralPath $manifest | ConvertFrom-Json
    if ($code -le $latest.code) { throw 'Naikkan kode versi untuk rilis baru.' }
    $previous = $latest.version
}
function Get-RwSigner([string] $Path) {
    $lines = & "$BuildTools/apksigner.bat" verify --print-certs $Path
    if ($LASTEXITCODE -ne 0) { throw 'Tanda tangan APK tidak sah.' }
    $fingerprint = @($lines | Where-Object {$_ -match '^Signer #1 certificate SHA-256 digest: [a-fA-F0-9]{64}$'})
    if ($fingerprint.Count -ne 1) { throw 'Sertifikat tidak terbaca.' }
    return $fingerprint[0]
}
if ((Get-RwSigner $apk) -ne (Get-RwSigner "$ReleaseDir/Bank-Sampah-RW11-$previous.apk")) {
    throw 'Sertifikat berbeda dari rilis sebelumnya.'
}
$dest = Join-Path $ReleaseDir "Bank-Sampah-RW11-$version.apk"
$hash = (Get-FileHash $apk -Algorithm SHA256).Hash
if ((Test-Path -LiteralPath $dest) -and (Get-FileHash $dest -Algorithm SHA256).Hash -ne $hash) {
    throw 'Nama APK sudah dipakai berkas lain.'
}
if ((Get-Item $apk).Length -gt 100MB) { throw 'APK melebihi batas unduhan.' }
Copy-Item -LiteralPath $apk -Destination $dest -ErrorAction Stop
if ((Get-FileHash $dest -Algorithm SHA256).Hash -ne $hash) { throw 'Salinan APK rusak.' }
$info = [ordered]@{
    package = 'org.rw11merjosari.bank_sampah'
    version = $version
    code = $code
    sha256 = $hash.ToLowerInvariant()
}
[IO.File]::WriteAllText([IO.Path]::GetFullPath($manifest), ($info | ConvertTo-Json) + [Environment]::NewLine, [Text.UTF8Encoding]::new($false))
Get-ChildItem $ReleaseDir -Filter '*.apk' | Sort-Object Name -Descending | ForEach-Object {
    "$((Get-FileHash $_.FullName -Algorithm SHA256).Hash)  $($_.Name)"
} | Set-Content -Path "$ReleaseDir/SHA256SUMS.txt" -Encoding ASCII
$info
