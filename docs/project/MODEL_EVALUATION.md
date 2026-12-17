# Evaluasi Model Padi

Evaluasi memakai set uji terpisah di luar aset aplikasi. Simpan anotasi sebagai
`ml_data/rice/test/labels.json`; setiap `image_path` relatif terhadap file JSON
dan menunjuk ke foto uji yang benar-benar ada. Format:

```json
[
  {
    "sample_id": "test-0001",
    "image_path": "images/test-0001.jpg",
    "class_id": "<class-id-dari-manifest>"
  }
]
```

Jangan menyalin label kelas contoh ke dataset produksi. `class_id` harus cocok
dengan label model padi yang benar-benar dilatih dan tercantum dalam manifest.
Set uji harus independen dari data pelatihan/validasi dan anotasinya perlu
ditinjau ahli sebelum hasil dipakai untuk keputusan rilis.

Setelah runtime inferensi nyata menghasilkan prediksi untuk seluruh `sample_id`,
simpan sebagai `predictions.json`:

```json
{
  "module_id": "<module-id-dari-manifest>",
  "module_version": "<versi-modul>",
  "model_version": "<versi-model>",
  "engine_id": "tflite",
  "is_mock": false,
  "predictions": [
    {
      "sample_id": "test-0001",
      "predicted_label_id": "<class-id-atau-null-jika-abstain>",
      "confidence": 0.0
    }
  ]
}
```

Evaluator mencocokkan set `sample_id` secara persis, memastikan versi cocok
dengan manifest, menolak hasil MOCK, dan memeriksa semua gambar serta label.
Prediksi dengan skor di bawah threshold diperlakukan sebagai `unknown`.
Laporan JSON berisi precision, recall, F1 dan support per kelas, confusion
matrix (termasuk kolom `unknown`), accuracy, coverage, selective accuracy,
macro-F1 untuk kelas yang memiliki sampel, dan daftar kelas yang tidak tercakup.

Jalankan dari root proyek di PowerShell:

```powershell
$ModuleDir = 'C:\path\to\extracted-rice-module'
dart run tool/evaluate_rice_model.dart `
  --manifest "$ModuleDir\manifest.json" `
  --labels ml_data\rice\test\labels.json `
  --predictions ml_data\rice\test\predictions.json `
  --threshold 0.35
```

Atur `$ModuleDir` ke folder modul padi yang benar-benar berisi `manifest.json`
dan file model. Evaluator memverifikasi SHA-256 model terhadap manifest sebelum
menerima hasil.

Threshold harus dipilih dan dicatat bersama hasil; skor confidence belum
terkalibrasi sebagai probabilitas akurasi. Tool ini menghitung metrik dari
prediksi yang sudah dibuat—tool ini **tidak** menjalankan model atau
membuktikan validitas data. Model, runtime, set uji berlabel, serta review
anotasi tetap harus tersedia sebelum evaluasi produksi dapat dinyatakan lulus.
