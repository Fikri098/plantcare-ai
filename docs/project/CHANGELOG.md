# Changelog

# 2026-12-15 - Crop module drafts

- Menambahkan template draft Jagung dan delapan tanaman lain dengan satu struktur knowledge-only.
- Menandai model/dataset belum tersedia; menambahkan pemeriksaan sumber, tautan panduan, serta status tinjauan ahli sebagai gerbang rilis.
- Menampilkan profil draf di Store/Katalog dengan label DRAF dan tanpa aksi pemasangan.

# Perubahan terbaru

- Merapikan kontrak JSON modul: mendukung modul knowledge-only tanpa model palsu, alias format padi v0.2.0, resolusi `source_ids`, dan outcome flow terpisah.
- Mempertahankan validasi ketat modul diagnosis serta kewajiban signature penerbit tepercaya untuk distribusi non-MOCK.
- Menambahkan dokumentasi kontrak di `MODULE_KNOWLEDGE_CONTRACT.md` dan test parser/manifest.

## 2026-12-15 - Web preview

- Menambahkan target Flutter Web untuk pratinjau tampilan mobile.
- Menggunakan SQLite Wasm dengan penyimpanan IndexedDB untuk database pratinjau.
- Menambahkan batasan web preview pada dokumentasi; Android tetap platform utama.

## 2026-12-15

- Melengkapi CRUD Tanaman Saya.
- Melengkapi pencatatan pemantauan dan status pemulihan.
- Menghubungkan riwayat diagnosis dengan tampilan, foto, hapus, dan ekspor PDF.
- Menampilkan panduan perawatan dari modul terpasang.
- Mengaktifkan asisten rule-based berbasis alur modul offline.
- Menambahkan ekspor PDF diagnosis, panduan, dan gabungan riwayat.
- Menambahkan pengelolaan dokumen PDF lokal: buka, bagikan, dan hapus.
- Memperbaiki parser alur interaktif untuk format `node_id` dan `next_node_id`.
- Memperbarui komponen tema agar tidak memakai API radio deprecated.

