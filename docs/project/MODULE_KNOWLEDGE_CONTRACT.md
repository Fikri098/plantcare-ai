# Kontrak Modul Knowledge PlantCare

Dokumen ini menjelaskan format JSON yang disarankan untuk modul tanaman.
Parser tetap menerima sejumlah alias dari modul padi v0.2.0 agar konten lama
dapat dibaca tanpa mengubahnya menjadi modul diagnosis.

## Status diagnosis

Modul knowledge-only tidak menyertakan properti `model`, menggunakan
`diagnosis_status: "model_unavailable"`, dan tidak mendeklarasikan fitur
`diagnosis`. `class_labels` boleh berupa array kosong. Modul tersebut tetap
dapat menyediakan `guides` dan `assistant`, tetapi tidak akan ditawarkan pada
pemilih diagnosis foto.

Modul diagnosis harus menyertakan model, `class_labels` tidak kosong, dan fitur
`diagnosis`. Jumlah kelas model harus sama dengan jumlah label. Jangan
menyediakan model dummy untuk menandai status yang belum tersedia.

Potongan manifest knowledge-only:

```json
{
  "diagnosis_status": "model_unavailable",
  "supported_features": ["guides", "assistant"],
  "class_labels": [],
  "knowledge_base": {
    "sources": "knowledge/sources.json",
    "diseases": "knowledge/diseases.json",
    "guides": "knowledge/guides.json",
    "interactive_flows": "knowledge/interactive_flows.json"
  }
}
```

Manifest lengkap tetap memerlukan identitas modul/penerbit, lisensi, daftar
file beserta SHA-256, dan versi skema aplikasi. Modul non-MOCK untuk distribusi
produksi tetap wajib memiliki signature penerbit tepercaya; perubahan kontrak
ini tidak mengesahkan ZIP draft atau melemahkan pemeriksaan signature.

## Dokumen knowledge

Setiap file boleh berupa array langsung atau objek dengan array `items`.
Objek juga dapat menggunakan nama koleksi yang sesuai seperti `classes`,
`diseases`, `guides`, `interactive_flows`, atau `sources`. Jika beberapa array
ada di satu dokumen, parser memilih nama koleksi yang sesuai secara
deterministik; `classes` didahulukan daripada `varieties`.

### Sources

Gunakan `id`, `title`, `organization`, `url`, `evidence_level`, `source_status`,
dan `last_verified_at`. `source_status: "verified"` hanya boleh dipakai
setelah naskah sumber dibaca dan klaim yang dirujuk dicocokkan; pemeriksaan
metadata atau tautan saja tidak cukup. Referensi pada disease/guide dapat
menunjuk sumber dengan `source_ids`; indeks ini di-resolve saat sumber dimuat.

### Diseases

Field kanonis:

```json
{
  "id": "blast",
  "display_name": "Blast",
  "symptoms": ["Gejala yang teramati"],
  "causes": ["Penyebab yang mungkin"],
  "immediate_actions": ["Tindakan awal"],
  "prevention": ["Pencegahan"],
  "guide_ids": ["guide-blast"],
  "source_ids": ["source-1"],
  "source_status": "unverified",
  "last_verified_at": ""
}
```

Alias yang diterima: `class_id` untuk `id`, `name` untuk `display_name`,
`visible_symptoms` untuk `symptoms`, `probable_causes` untuk `causes`,
`recommended_guide_ids` untuk `guide_ids`, `verification_status` untuk
`source_status`, dan `verified_at` untuk `last_verified_at`.

### Guides

Kategori kanonis: `disease`, `nutrition`, `dailyCare`, `growthRecovery`, dan
`prevention`. Kategori seperti `initial_disease_management`,
`initial_pest_management`, `fertilization`, serta `prevention_and_monitoring`
dinormalisasi ke kategori aplikasi yang sesuai.

Field kanonis yang penting meliputi `guide_id`, `title`, `category`,
`applicable_growth_stage`, `target_conditions`, `symptoms`, `causes`,
`materials`, `steps`, `safety`, `prevention`, `monitoring_criteria`,
`source_ids`, `source_status`, dan `last_verified_at`.

Alias yang diterima dari modul padi: `growth_stage`, `target_condition`,
`symptoms_or_cause`, `tools_or_materials`, `verification_status`, dan
`verified_at`.

Setiap panduan wajib menyimpan `source_ids`, `source_status`, dan
`last_verified_at`, serta `expert_review_status` (`pending`, `in_review`,
`expert_reviewed`, atau `changes_requested`). Set `source_status` ke `verified`
dan isi `last_verified_at` hanya setelah semua klaim panduan dicocokkan dengan
naskah sumber yang ditautkan.
Tinjauan berstatus `expert_reviewed` juga mencatat `expert_reviewer`,
`expert_reviewer_role`, dan `reviewed_at`. Status tinjauan disimpan dan
ditampilkan aplikasi; gunakan validator draf untuk memastikan sumber
terhubung, teks sumber telah diverifikasi, dan rilis tetap diblokir sebelum
konten ditinjau ahli.

### Interactive flows

Flow berisi `id` (atau `flow_id`), `start_node_id`, `nodes`, dan opsional
`outcomes`. Opsi menuju node menggunakan `next_node_id`; opsi yang menuju hasil
terpisah boleh menggunakan `outcome_id`. Outcome dapat berupa objek yang
diindeks berdasarkan ID atau array dengan `id`/`outcome_id`. Hasil mendukung
`title`, `next_action_note`, `recommended_guide_ids`, dan `safety`.

Flow hanya dimuat jika node awal ada dan seluruh tautan opsi mengarah ke node
atau outcome yang tersedia. Konten yang tidak lengkap tidak dijalankan sebagai
alur interaktif.

## Status verifikasi konten

Parser mempertahankan status sebagai metadata, tetapi tidak menganggap materi
agronomi sudah benar karena JSON valid. Draft harus tetap berstatus
`unverified` sampai sumber dan kontennya ditinjau; diagnosis maupun rekomendasi
tetap memerlukan validasi agronomi terpisah.
