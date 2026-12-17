# IMPLEMENTATION PLAN — PlantCare AI

**Versi dokumen:** 1.0
**Tanggal:** 2026-12-01
**Basis:** Master Prompt PlantCare AI (Phase 0 → Phase 10)

---

## 1. Tujuan Produk

Aplikasi Android modular, offline-first, on-device AI untuk membantu pengguna:
mengenali kondisi tanaman, memperoleh diagnosis berbantuan AI yang jujur, mengikuti
panduan perawatan, memantau pemulihan, dan mengekspor laporan PDF — tanpa bergantung
pada backend untuk fungsi inti.

**Prinsip kebenaran yang tidak boleh dilanggar:**

1. Tidak ada diagnosis palsu. Engine MOCK selalu berlabel `MOCK`.
2. Tidak ada angka akurasi yang dikarang.
3. Tidak ada dosis pestisida tanpa sumber resmi.
4. Modul hanya aktif setelah checksum + manifest + kompatibilitas tervalidasi.
5. Riwayat & PDF tetap ada setelah modul dihapus.
6. Setiap tombol berfungsi atau ditandai jelas "belum tersedia".

---

## 2. Arsitektur Target

### 2.1 Lapisan

```
Presentation (Flutter widgets / screens / Riverpod providers)
        │
Application / Domain (use cases, entities, rules)
        │
Data (repositories, SQLite, file storage, HTTP, package installer)
        │
Platform / Native (camera, notifications, TFLite runtime, file system)
```

Feature-first, dengan `core`, `ai`, `modules`, `shared` sebagai lintas-fitur.

### 2.2 Modul Aplikasi

| Area | Tanggung jawab |
|---|---|
| `app/` | Bootstrap, router, theme, config |
| `core/` | Error, logging, storage, permissions, security, widgets, utils |
| `features/*` | Satu folder per fitur (dashboard, diagnosis, store, dll.) |
| `data/` | Database, repository, service, model persistensi |
| `ai/` | Inference contract, preprocessing, quality, confidence, engine MOCK |
| `modules/` | Manifest, schema, validator, installer, registry, updates |
| `shared/` | Komponen & konstanta bersama |

### 2.3 Alur Modul (kontrak inti)

```
Catalog -> Download (.zip) -> Checksum SHA-256 -> Manifest schema
       -> Kompatibilitas versi/skema -> Ekstraksi aman (anti path traversal)
       -> Registry (status Installed) -> Lazy load model saat diagnosis
```

Status: `available → downloading → downloaded → validating → installing → installed`,
plus `updateAvailable`, `failed`, `incompatible`.

### 2.4 Alur Diagnosis

```
Pilih modul → Ambil foto/galeri → Quality check → Preprocess (resize/normalize)
→ Inference engine (TFLite jika model ada, MOCK bila fixture) → Parse output
→ Threshold/uncertainty → Knowledge lookup → Result + disclaimer → Simpan riwayat
→ Opsi PDF
```

Jika modul tidak punya model produksi: tampilkan **"Model produksi belum tersedia"**,
bukan prediksi palsu. Engine MOCK hanya tersedia pada modul bertanda `isMock: true`
dan selalu menampilkan banner MOCK.

---

## 3. Keputusan Teknis

| Keputusan | Pilihan | Alasan |
|---|---|---|
| Framework | Flutter 3.50 / Dart 3.14 | Ditetapkan master prompt; toolchain terverifikasi |
| State | `flutter_riverpod` | Testable, composable, tidak memaksa boilerplate |
| Routing | `go_router` | Deklaratif, cocok shell navigasi |
| Database | `sqflite` | Stabil di Android, SQL nyata, migrasi manual terkontrol |
| HTTP | `dio` | Timeout, interceptor, mudah dites |
| Kamera/galeri | `image_picker` | Memakai kamera sistem; andal, izin sederhana |
| PDF | `pdf` + `printing` | Offline, preview/share/print |
| Notifikasi | `flutter_local_notifications` | Penjadwalan lokal |
| Kripto | `crypto` (SHA-256) | Checksum modul |
| Arsip | `archive` | Ekstraksi zip terkontrol |
| Secure storage | `flutter_secure_storage` | Kunci/secret non-source |
| Path | `path_provider` | Direktori aplikasi Android |
| AI runtime | Interface pluggable + engine MOCK | Model produksi belum ada; TFLite diisolasi |
| Image analysis | `image` | Decode, brightness, blur estimate |

**Catatan TFLite:** runtime native hanya diaktifkan jika model `.tflite` valid
tersedia di modul. Fondasi inference dibuat agar penambahan runtime tidak mengubah
domain. Status integrasi model produksi akan dilaporkan jujur.

---

## 4. Design System (ringkas)

- **Warna:** hijau daun sebagai primary, netral hangat untuk surface, amber untuk
  peringatan, merah bata untuk error. Kontras teks minimal 4.5:1.
- **Tipografi:** skala 12/14/16/20/24/32; judul tebal, body regular.
- **Spacing:** 4/8/12/16/24/32. Radius 12/16. Elevasi minimal.
- **Komponen:** AppCard, SectionHeader, StatusChip, EmptyState, ErrorState,
  PrimaryButton, ModuleCard, GuideStepTile, MetricTile.
- **Aksesibilitas:** touch target ≥ 48dp, label semantik, status tidak hanya warna.
- **Bahasa:** Indonesia sederhana; istilah teknis diberi penjelasan.

---

## 5. Skema Database (ringkas)

Tabel: `installed_modules`, `module_files`, `plants`, `diagnosis_records`,
`diagnosis_images`, `care_guides`, `treatment_guides`, `care_actions`,
`monitoring_records`, `notification_schedules`, `pdf_documents`, `app_settings`.

Prinsip:
- `diagnosis_records` menyimpan **snapshot** metadata modul (module_id, versi,
  nama penyakit, confidence) agar tetap terbaca setelah modul dihapus.
- File gambar/PDF disimpan di filesystem; DB menyimpan path relatif.
- Foreign key dengan `ON DELETE SET NULL` untuk referensi yang boleh hilang.
- Migrasi berversi melalui `onUpgrade`.

---

## 6. Backlog per Fase

### PHASE 1 — Foundation
- [x] Scaffold Flutter Android-only.
- [x] Tema & token, komponen dasar.
- [x] Router + shell navigasi.
- [x] SQLite + migrasi + repository inti.
- [x] Settings (tema, bahasa, katalog URL, notifikasi).
- [x] Dashboard dengan data nyata + empty state.
- [ ] APK debug terpasang di emulator.

### PHASE 2 — Modular System
- [ ] Model manifest + schema.
- [ ] Checksum SHA-256 + validasi manifest.
- [ ] Safe zip extraction.
- [ ] Installer transaksional + registry.
- [ ] Module Store (katalog cache/offline) + My Modules.
- [ ] Modul contoh lokal (fixture) berlabel SAMPLE/MOCK.
- [ ] Enable/disable/delete/update.

### PHASE 3 — AI Foundation
- [ ] `InferenceEngine` contract input/output.
- [ ] Preprocessing (resize, normalize, tensor layout).
- [ ] Image quality analyzer (resolusi, gelap, terang, blur).
- [ ] Confidence policy + status (accepted/low/ambiguous/unsupported/unknown/unavailable).
- [ ] Engine MOCK deterministik berlabel.
- [ ] Model metadata loader.

### PHASE 4 — Diagnosis
- [ ] Pilih modul + ambil foto/galeri.
- [ ] Quality gate + retake.
- [ ] Jalankan inference, parse, knowledge lookup.
- [ ] Result screen + disclaimer + alternatif.
- [ ] Simpan riwayat + gambar.

### PHASE 5 — Knowledge
- [ ] Schema guide (penyakit, nutrisi, harian, growth).
- [ ] Konten contoh berlabel status verifikasi.
- [ ] Guide list/detail + filter tanaman.
- [ ] Sumber & metadata reviewer.

### PHASE 6 — Assistant
- [ ] Simple Guide bertahap + checklist.
- [ ] Interactive Guide rule engine offline (decision tree).
- [ ] Integrasi konteks (fase, gejala, penyiraman).

### PHASE 7 — My Plants & Monitoring
- [ ] CRUD tanaman.
- [ ] Care actions.
- [ ] Monitoring + foto + status pemulihan.
- [ ] Notifikasi lokal terjadwal.

### PHASE 8 — PDF
- [ ] Diagnosis report PDF.
- [ ] Guide PDF.
- [ ] Combined report + filter.
- [ ] Preview/export/share/print/reopen.

### PHASE 9 — Security & Optimization
- [ ] Path traversal tests, checksum tests.
- [ ] Lazy model loading, memory check.
- [ ] Storage management, missing-file handling.
- [ ] Dependency review.

### PHASE 10 — Release
- [ ] `flutter analyze`, `flutter test`, debug & release build.
- [ ] Smoke test emulator.
- [ ] Dokumentasi final + known limitations + release checklist.

---

## 7. Test Strategy

| Level | Cakupan |
|---|---|
| Unit | Manifest parser, checksum, kompatibilitas, registry, confidence policy, DB repo, PDF mapping, rule engine |
| Widget | Dashboard, Store, Module manager, Diagnosis, Result, Guide, History |
| Integration | Install modul fixture → diagnosis MOCK → simpan → PDF → hapus modul → riwayat tetap ada |
| Build | `flutter analyze`, debug build, (release bila signing siap) |
| Smoke | Install APK emulator, buka layar utama, alur kritis |

**Batasan:** model produksi tidak diuji karena belum tersedia. Performa hanya diukur
di emulator; angka perangkat fisik tidak diklaim.

---

## 8. Definition of Done per Fase

Fitur selesai bila: implementasi ada, tidak ada tombol inert, data tersimpan,
error handling jalan, unit test terkait lulus, `flutter analyze` bersih untuk area
tersebut, build Android berhasil, dan dokumentasi diperbarui.

Status AI dibedakan: `infrastructure implemented`, `mock tested`, `production model
integrated`, `model validated`, `device performance tested`.

Status knowledge dibedakan: `schema implemented`, `content populated`,
`source verified`, `expert reviewed`, `ready for publication`.

---

## 9. Asumsi & Hal yang Menunggu Keputusan

1. **Katalog modul online**: belum ada server. Store memakai katalog cache/offline dan
   modul contoh lokal. URL katalog dapat diatur di Settings.
2. **Model produksi**: belum ada dataset/model. Integrasi menunggu artefak tervalidasi.
3. **Konten agronomi**: konten contoh bersifat edukatif, ditandai belum diverifikasi
   ahli. Dosis pestisida tidak disediakan.
4. **Signing release**: build release saat ini memakai konfigurasi default; signing
   produksi memerlukan keputusan dan kredensial pengguna.
5. **Git**: belum diinisialisasi; disarankan sebelum iterasi besar.
