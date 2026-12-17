# Draf Modul Tanaman

Template pertama adalah **jagung**. Delapan profil berikutnya memakai bundle,
field, dan validator yang sama: cabai, tomat, bawang merah, kedelai, kentang,
singkong, pisang, dan mangga. Profil serta kandidat kondisi disimpan di
[`plant_profiles.json`](../../assets/module_templates/plant_profiles.json);
kandidat di sana belum menjadi kelas diagnosis atau klaim agronomi.

## Status draf

Setiap bundle hasil generator berada di `modules/drafts/<plant_id>/`. Ini
adalah bahan kerja, bukan paket instalasi:

- `manifest.template.json` tidak memiliki `model`, `class_labels` kosong,
  `diagnosis_status` `model_unavailable`, checksum belum dibuat, dan tidak
  menyertakan signature.
- Semua status model dan dataset tetap belum tersedia. Fitur diagnosis tidak
  diaktifkan.
- `knowledge/diseases.json` dan alur interaktif tetap kosong. Kandidat kondisi
  belum diverifikasi dan bukan kelas diagnosis.
- `knowledge/guides.json` kini berisi lima draf panduan umum per tanaman
  (45 panduan total) untuk observasi gangguan, nutrisi, perawatan rutin,
  pemulihan, serta pencegahan/pemantauan. Draf tidak berisi diagnosis,
  dosis pupuk, atau instruksi pestisida spesifik.
- Setiap tanaman memiliki referensi awal dari repositori Kementerian Pertanian.
  Metadata bibliografi dan tautan item diperiksa pada 2026-12-15; naskah penuh
  belum ditelaah sehingga `source_status` tetap belum terverifikasi. Setiap
  panduan berstatus `expert_review_status: pending`; belum ada reviewer ahli
  yang menyetujui isinya. Panduan ini belum boleh diterbitkan sebagai konten
  terverifikasi.
- Aplikasi menampilkan sembilan profil ini di **Modul → Store/Katalog** pada
  bagian “Draf modul lokal”. Draf tidak ditampilkan sebagai terinstal dan tidak
  memiliki tombol pasang.
- Tombol **Ekspor draf (ZIP)** menghasilkan ZIP berisi profil, file knowledge,
  dan `manifest.template.json`. Pada web ZIP diunduh oleh browser; pada Android
  disimpan di ekspor lokal dan dibuka dengan aplikasi arsip yang tersedia. ZIP
  ini belum dapat dipasang sebagai modul dan tidak dipasang otomatis.
- ZIP tersebut sengaja bukan paket instalasi: tidak ada `manifest.json`,
  checksum final, maupun signature penerbit.

## Mengaktifkan atau memasang modul langsung di aplikasi

Paket yang sudah dibundel di APK memakai tombol **Aktifkan modul**. Aplikasi
menyalin paket bawaan ke area staging, memeriksa manifest, checksum, signature,
dan kompatibilitas, lalu memasangnya ke penyimpanan aplikasi. Modul langsung
tersedia untuk dipilih pada Diagnosis; pengguna tidak perlu memindahkan file
atau terhubung ke internet.

Paket dari katalog online memakai **Unduh & pasang modul** dan mengikuti
validasi yang sama setelah diunduh. Kedua alur menyimpan modul pada penyimpanan
aplikasi, bukan menyisipkannya kembali ke APK. Saat ini paket bawaan yang
tersedia hanya modul contoh MOCK untuk pengujian. Draf tanaman lokal tetap
ekspor saja sampai tersedia paket final yang lolos validasi.

Kandidat gangguan pada profil jagung—seperti bulai, hawar daun, karat daun,
busuk batang, ulat grayak, penggerek batang, dan skrining dugaan gangguan
hara—perlu disaring berdasarkan wilayah, sumber, metode pemeriksaan, serta
review ahli. Gangguan hara atau kondisi tersembunyi tidak boleh dipasarkan
sebagai diagnosis foto tanpa validasi yang sesuai. Pemeriksaan awal dalam
panduan hanya membantu mencatat gejala dan mengarahkan pengguna ke penyuluh;
itu bukan pengenalan tanaman atau diagnosis otomatis.

## Sumber dan tinjauan setiap panduan

Setiap panduan yang diisi harus memiliki `source_ids` yang merujuk ke objek di
`knowledge/sources.json`. Sumber harus menyertakan `id`, `title`,
`organization`, dan URL HTTP(S) yang dapat ditelusuri; tautan TODO atau contoh
tidak lolos pemeriksaan rilis.

Setiap panduan juga harus memiliki `expert_review_status`: `pending`,
`in_review`, `expert_reviewed`, atau `changes_requested`. Status siap rilis
hanya tercapai jika sumber dapat di-resolve, konten panduan terisi, statusnya
`expert_reviewed`, dan identitas reviewer, peran/kualifikasi, serta tanggal
review tercatat. Jangan mengisi identitas reviewer atau mengubah status tanpa
review yang benar-benar dilakukan.

## Membuat dan memeriksa bundle

Jalankan dari root proyek:

```powershell
dart run tool\generate_plant_module_drafts.dart
dart run tool\validate_plant_module_drafts.dart
```

Generator menolak menimpa folder draft yang sudah ada. Validator biasa
memeriksa struktur semua sembilan profil. Saat ini tersisa 135 blocker
rilis—tiga untuk setiap panduan: sumber yang sudah diverifikasi, verifikasi
kecocokan klaim dengan naskah, dan tinjauan ahli. Validator mode rilis harus
tetap gagal sampai semua tahap itu selesai dan identitas/kualifikasi reviewer
dicatat:

```powershell
dart run tool\validate_plant_module_drafts.dart --release
```

Perintah `--release` harus gagal selama sumber belum ditelaah penuh atau
panduan belum ditinjau ahli. Isi `source_status: verified` dan
`last_verified_at` hanya setelah pemeriksaan naskah; status review tidak boleh
diubah hanya untuk melewati validator. Setelah review selesai, susun manifest
produksi dengan checksum aktual dan signature penerbit tepercaya; jangan
mengubah file template langsung menjadi paket produksi. Rilis knowledge-only
tetap tidak dapat mengenali tanaman: hal itu memerlukan dataset berlabel, model
terlatih, uji validasi, serta integrasi runtime yang belum tersedia.
