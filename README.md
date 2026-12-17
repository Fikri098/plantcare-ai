# PlantCare AI

PlantCare AI adalah aplikasi Android modular, offline-first, dan berbasis Flutter/Dart untuk diagnosis awal tanaman, panduan perawatan, pengelolaan tanaman, pemantauan pemulihan, serta ekspor PDF lokal.

## Status

- APK Android debug dapat dibangun.
- Modul contoh Tomat tersedia sebagai fixture MOCK.
- Model diagnosis produksi belum tersedia dan tidak diklaim sebagai diagnosis nyata.
- Modul katalog dapat memakai cache/offline atau URL HTTPS yang dikonfigurasi.

## Fitur utama

- Dashboard ringkasan lokal
- Modul Store dan Module Manager
- Validasi manifest/checksum/signature dan instalasi aman
- Pipeline quality check, preprocessing, dan inference pluggable
- Riwayat diagnosis dengan snapshot modul
- Tanaman dan pemantauan perkembangan
- Panduan modul dan asisten rule-based offline
- Ekspor PDF diagnosis, panduan, dan gabungan riwayat
- Penyimpanan SQLite dan file lokal

## Jalankan

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

APK release build dijaga oleh validator compliance aset yang memeriksa
`pubspec.yaml`, sumber Android, manifest ledger, dan hash gambar. Panduan
review, sandbox, dan perintah validasi ada di
[`docs/asset-compliance.md`](docs/asset-compliance.md). Build release berhenti
jika ada gambar yang belum berstatus `APPROVED_FOR_APK`.

Instal hasil build:

```powershell
adb install -r build\app\outputs\flutter-apk\app-debug.apk
```

## Pratinjau tampilan mobile via web

Web hanya untuk pratinjau UI; Android tetap platform utama. Jalankan:

```powershell
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080
```

Buka `http://localhost:8080` di browser. Atur viewport ke ukuran ponsel melalui
DevTools (contoh 390 × 844). Data SQLite web disimpan di IndexedDB. Instalasi
modul berbasis file, kamera, dan manajemen file lokal tetap memerlukan Android.

## Modul contoh

Paket fixture berada di `assets/sample_modules/` dan dapat dipasang dari tab Store/Katalog. Modul tersebut memiliki engine MOCK, bukan model AI tervalidasi.

Kontrak JSON untuk modul diagnosis dan knowledge-only dijelaskan di
[`docs/project/MODULE_KNOWLEDGE_CONTRACT.md`](docs/project/MODULE_KNOWLEDGE_CONTRACT.md).
Draf jagung beserta delapan profil tanaman lain dan pemeriksaan sumber/review
dijelaskan di
[`docs/project/PLANT_MODULE_DRAFTS.md`](docs/project/PLANT_MODULE_DRAFTS.md).

## Dokumentasi

Dokumentasi teknis tersedia di `docs/project/`.
