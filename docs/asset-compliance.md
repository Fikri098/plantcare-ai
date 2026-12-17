# Asset Compliance dan APK

## Kebijakan rilis

Tidak ada gambar yang otomatis disetujui. Setiap gambar yang dapat masuk APK
harus memiliki entri ledger di `config/assets_audit_manifest.json`, status
`APPROVED_FOR_APK`, `apk_bundled: true`, SHA-256 yang cocok, dan catatan
review dengan reviewer, tanggal, dasar hak, serta bukti. Review independen
memerlukan URL bukti HTTPS. Attestasi pemilik hanya berlaku untuk artwork
orisinal yang dibuat dalam proyek ini; bukan pengganti audit hak dataset pihak
ketiga.
Deklarasi lisensi dari repositori/pengunggah adalah klaim sumber, bukan audit
independen atas hak setiap foto.

Status yang didukung:

- `APPROVED_FOR_APK`: boleh dipaketkan hanya setelah semua pemeriksaan ledger
  dan hash lolos.
- `CONDITIONAL_REVIEW`: belum boleh dipaketkan.
- `QUARANTINED_CONFLICT`: metadata/hak bertentangan; selalu `apk_bundled: false`.
- `REJECTED_DISALLOWED`: tidak boleh diunduh, dipakai, atau dipaketkan.

PlantVillage adalah contoh `QUARANTINED_CONFLICT`: deskripsi rekaman Zenodo
menyebut CC BY-SA 3.0 US, sedangkan metadata terstruktur menyebut CC BY 4.0;
repositori aslinya tidak mencantumkan lisensi. Jangan memilih salah satu
deklarasi sebagai persetujuan. Entri ini tetap `apk_bundled: false` dan tidak
boleh ditarik melalui alur otomatis.

### Ikon launcher PlantCare

Logo Flutter bawaan telah diganti dengan ikon daun/pot orisinal yang
digambar secara deterministik oleh `tool/generate_launcher_icons.dart`.
Generator hanya menggunakan bentuk geometris dan warna; tidak mengunduh,
menyalin, atau menggabungkan artwork pihak ketiga. Jalankan ulang dengan:

```powershell
dart run tool\generate_launcher_icons.dart
```

Ledger mencatat hash setiap ukuran, generator sebagai provenance, dan tidak
mencantumkan lisensi pihak ketiga. Setelah pemilik proyek secara eksplisit
menyetujui desain dan mengonfirmasi hak penggunaan/distribusi APK, kelima
ikon dicatat `APPROVED_FOR_APK` melalui `OWNER_ATTESTED_ORIGINAL_ARTWORK`.
Ini adalah attestasi pemilik (bukan audit independen), didukung referensi ke
generator dan PNG lokal; mekanisme ini tidak boleh dipakai untuk mengesahkan
dataset atau aset eksternal.

Preview ikon: [launcher icon 144px](../android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png).
Generator menghasilkan ukuran mdpi, hdpi, xhdpi, xxhdpi, dan xxxhdpi secara
deterministik. Persetujuan pemilik yang tercatat berlaku untuk preview dan semua ukuran yang
dihasilkan oleh generator deterministik tersebut. Jika generator/desain atau
hash berubah, review dan ledger harus diulang.

## Jalur release dan sandbox

Validator memindai:

- Semua path `flutter.assets` di `pubspec.yaml`.
- Sumber Android di `android/app/src`.
- Gambar yang berada di dalam file ZIP yang dibundel Flutter.

Folder `ml_data/` dan `assets_sandbox/` adalah sandbox, bukan jalur release.
Validator menolak jika `pubspec.yaml` menunjuk ke atau meliputi sandbox.
Dataset padi yang ada tetap berada di `ml_data/`; arsipnya dicatat dengan hash
tetapi statusnya hanya `CONDITIONAL_REVIEW`. Jangan memindahkan data karantina
ke direktori aset Flutter.

Pengunduh modul runtime mengambil paket ke penyimpanan aplikasi, bukan ke
direktori sumber APK. Paket tersebut tetap harus lolos pemeriksaan checksum,
tanda tangan, dan validasi modul yang sudah ada. Ledger ini belum diterapkan
ke paket modul yang diunduh saat runtime; jika paket modul berisi gambar,
provenans dan haknya masih perlu digate terpisah sebelum paket diterbitkan
di katalog.

## Menambah/mereview gambar

1. Catat URL sumber asli dan URL tempat berkas benar-benar diambil, versi,
   deklarasi lisensi, status audit, kebutuhan atribusi, dan hash SHA-256.
2. Tempatkan data yang belum disetujui hanya di `ml_data/` atau
   `assets_sandbox/`; folder sandbox tidak otomatis dimasukkan dalam APK.
3. Tinjau kepemilikan/hak gambar, syarat distribusi, provenans, duplikasi, dan
   kualitas label. Minta konfirmasi hak tertulis jika sumber tidak cukup.
4. Hanya reviewer manusia yang dapat mengubah status ke `APPROVED_FOR_APK`.
   Isi `approval_review` dengan identitas reviewer, tanggal, dasar hak, dan
   URL bukti HTTPS. Jangan menganggap deklarasi CC/CC0 saja sebagai bukti audit.
5. Untuk gambar yang memang disetujui, perbarui `local_path`, `sha256`,
   `apk_bundled: true`, dan teks atribusi yang tepat. Gambar lain harus tetap
   `apk_bundled: false`.
6. Untuk perubahan gambar, hitung ulang hash dan jalankan validator. Build
   release Android otomatis menjalankan validator sebelum `preReleaseBuild`.

Jangan menambahkan tugas pengunduhan yang menyalin data ke `assets/`,
`modules/`, atau `android/app/src`. Validator tidak mengunduh atau menyalin
berkas.

## Signing APK release

APK release harus ditandatangani dengan keystore milik pemilik aplikasi; build
release tidak menggunakan debug key. Gradle membaca konfigurasi dari environment:

- `PLANTCARE_UPLOAD_KEYSTORE`: path absolut ke file keystore.
- `PLANTCARE_KEY_ALIAS`: alias key di keystore.
- `PLANTCARE_STORE_PASSWORD`: password keystore.
- `PLANTCARE_KEY_PASSWORD`: password key.

Simpan keystore dan password di lokasi aman/secret manager, jangan commit atau
menaruh password di file proyek maupun riwayat terminal. Jika belum memiliki
keystore, buat sendiri secara lokal dengan `keytool` (perintah akan meminta
password secara interaktif):

```powershell
keytool -genkeypair -v -keystore "$HOME\app-release.jks" -alias plantcare-upload -keyalg RSA -keysize 4096 -validity 10000
```

Gunakan password baru yang kuat; jangan gunakan password yang pernah dikirim
lewat chat. File `app-release.jks` adalah keystore yang menandatangani APK,
bukan file APK itu sendiri. Simpan file tersebut di luar workspace dan buat
backup terenkripsi.

Atur `PLANTCARE_UPLOAD_KEYSTORE` ke path absolut file `.jks`, dan
`PLANTCARE_KEY_ALIAS` ke `plantcare-upload`. Masukkan dua password melalui
secret manager untuk proses build. Untuk build lokal, PowerShell dapat
meminta keduanya secara tersembunyi:

```powershell
$env:PLANTCARE_UPLOAD_KEYSTORE = "$HOME\app-release.jks"
$env:PLANTCARE_KEY_ALIAS = "plantcare-upload"
$storeCredential = Get-Credential -UserName "keystore" -Message "Masukkan password keystore"
$keyCredential = Get-Credential -UserName "key" -Message "Masukkan password key"
$env:PLANTCARE_STORE_PASSWORD = $storeCredential.GetNetworkCredential().Password
$env:PLANTCARE_KEY_PASSWORD = $keyCredential.GetNetworkCredential().Password
try {
    flutter build apk --release
}
finally {
    Remove-Item Env:PLANTCARE_UPLOAD_KEYSTORE, Env:PLANTCARE_KEY_ALIAS, Env:PLANTCARE_STORE_PASSWORD, Env:PLANTCARE_KEY_PASSWORD
}
```

Build akan berhenti sebelum packaging jika salah satu variabel tidak tersedia
atau file keystore tidak ditemukan. Jangan mengganti validasi dengan debug
signing. Simpan backup keystore yang terenkripsi; kehilangan key dapat
menghalangi pembaruan aplikasi yang sama. Gunakan JDK yang kompatibel dengan
Android Gradle Plugin. Jika build atau lint gagal karena versi JDK, arahkan
Flutter ke instalasi JDK yang sesuai:

```powershell
flutter config --jdk-dir="C:\path\to\jdk"
```

Jika `keytool` tidak dikenali, jalankan `keytool.exe` dari folder `bin` pada
JDK yang terpasang, misalnya `"$env:JAVA_HOME\bin\keytool.exe"`.

## Menjalankan pemeriksaan

Jalankan dari root proyek:

```powershell
dart run tool\validate_asset_compliance.dart --release --write-attributions build\asset_compliance\ATTRIBUTIONS.txt
flutter test test\asset_compliance_test.dart
flutter build apk --release
```

`ATTRIBUTIONS.txt` hanya memuat aset yang berstatus `APPROVED_FOR_APK`,
benar-benar dibundel, dan memiliki `attribution_required: true`. Build release
juga mensyaratkan environment signing yang valid; lihat bagian signing di atas.

Web favicon/ikon web tidak termasuk APK dan tidak diperiksa oleh gate APK ini.
