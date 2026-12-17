# Project Status - PlantCare AI

Tanggal pembaruan: 2026-12-15

## Ringkasan

Implementasi inti dapat dijalankan dan dibangun untuk Android. Fitur produksi model AI dan konten agronomi tervalidasi tetap menunggu artefak dan review ahli.

| Area | Status |
|---|---|
| Bootstrap, tema, router, shell navigasi | Implemented |
| SQLite dan repository lokal | Implemented |
| Dashboard dengan data nyata | Implemented |
| Modul sample, manifest, checksum, signature, instalasi | Implemented |
| Module Store cache/offline | Implemented |
| AI contract, quality, preprocessing, confidence | Implemented |
| Engine MOCK | Implemented/Tested |
| Diagnosis, riwayat, foto | Implemented |
| Tanaman CRUD | Implemented |
| Pemantauan dan status pemulihan | Implemented |
| Panduan modul | Implemented |
| Asisten aturan offline | Implemented |
| PDF diagnosis/panduan/gabungan | Implemented |
| Pengelolaan PDF lokal | Implemented |
| Web UI preview | Implemented (preview only) |
| Knowledge-only module contract and legacy rice JSON parsing | Implemented; draft package still requires trusted signature for production install |
| Nine crop module draft templates | Visible in Store/Katalog as non-installable drafts; release blocked pending sources and expert review |

## Batasan

- Belum ada model TFLite/dataset tervalidasi.
- Semua hasil fixture ditandai sebagai MOCK.
- Modul katalog online bergantung pada backend yang dikonfigurasi.
- Konten agronomi fixture belum diverifikasi ahli.
- Paket knowledge-only dapat memuat panduan/asisten tanpa model; isi draft padi belum dianggap tervalidasi agronomi.
- Pengujian runtime utama dilakukan pada emulator.
- Preview web menggunakan SQLite di IndexedDB; instalasi modul dan operasi file tetap perlu Android.
