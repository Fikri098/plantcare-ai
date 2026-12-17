import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

/// Generates a dev RSA keypair, trusted_publishers.json, and the signed sample
/// module ZIP used by the app as a technical fixture (MOCK, no real AI model).
///
/// Run from project root:
///   dart run tool/generate_sample_module.dart
void main() async {
  final root = Directory.current;
  final securityDir = Directory('${root.path}/assets/security');
  final sampleDir = Directory('${root.path}/assets/sample_modules');
  await securityDir.create(recursive: true);
  await sampleDir.create(recursive: true);

  // 1) Generate dev RSA-2048 keypair.
  final keyPair = _generateRsaKeyPair();
  final private = keyPair.privateKey as RSAPrivateKey;
  final public = keyPair.publicKey as RSAPublicKey;

  final publisher = {
    'id': 'plantcare-dev',
    'name': 'PlantCare Dev (contoh)',
    'key_id': 'dev-2026-01',
    'modulus': _base64BigInt(public.modulus!),
    'exponent': _base64BigInt(public.exponent!),
  };

  final trustedPath = '${securityDir.path}/trusted_publishers.json';
  await File(trustedPath).writeAsString(const JsonEncoder.withIndent('  ').convert([publisher]));
  stdout.writeln('Wrote $trustedPath');

  // 2) Build sample module files (MOCK).
  final files = <String, List<int>>{};

  // A tiny placeholder "model" file. It is NOT a real TFLite model.
  // The manifest marks is_mock=true and the app uses MockInferenceEngine.
  final modelBytes = utf8.encode(
    'PLANTCARE_MOCK_MODEL_PLACEHOLDER\n'
    'This is NOT a real TFLite model. It exists only to exercise the module '
    'installation and validation pipeline.\n',
  );
  files['model/mock_model.txt'] = modelBytes;

  final diseases = {
    'schema_version': 1,
    'metadata': _metadata(isMock: true),
    'items': [
      {
        'id': 'healthy',
        'display_name': 'Sehat (contoh)',
        'is_healthy': true,
        'description': 'Contoh kelas sehat untuk menguji alur hasil diagnosis.',
        'severity': 'none',
        'causes': ['Tidak ada gejala penyakit pada sampel contoh ini.'],
        'symptoms': ['Daun tampak hijau merata (contoh).'],
        'immediate_actions': ['Lanjutkan perawatan rutin.'],
        'monitoring': ['Pantau perubahan warna daun mingguan.'],
        'prevention': ['Jaga kebersihan alat dan sirkulasi udara.'],
      },
      {
        'id': 'leaf_spot_mock',
        'display_name': 'Bercak Daun (contoh mock)',
        'is_healthy': false,
        'description': 'Contoh penyakit mock untuk menguji UI diagnosis. Bukan diagnosis nyata.',
        'severity': 'medium',
        'causes': ['Penyebab contoh (mock) — bukan rujukan agronomi.'],
        'symptoms': ['Bercak coklat contoh pada daun (mock).'],
        'differential_diagnosis': ['Bisa tertukar dengan kekurangan nutrisi (contoh).'],
        'immediate_actions': ['Pisahkan tanaman sebagai langkah aman contoh.'],
        'organic_options': ['Opsi organik contoh — verifikasi sebelum praktik nyata.'],
        'chemical_options': ['Tidak ada rekomendasi bahan kimia spesifik pada modul contoh.'],
        'monitoring': ['Foto ulang dalam 3 hari (contoh).'],
        'prevention': ['Hindari daun terlalu basah (contoh umum).'],
        'when_to_seek_help': 'Hubungi penyuluh pertanian bila gejala meluas.',
      },
      {
        'id': 'nutrient_mock',
        'display_name': 'Gejala Nutrisi (contoh mock)',
        'is_healthy': false,
        'description': 'Contoh kelas masalah nutrisi mock. Bukan diagnosis nyata.',
        'severity': 'low',
        'causes': ['Contoh penyebab nutrisi (mock).'],
        'symptoms': ['Daun menguning merata (contoh).'],
        'immediate_actions': ['Periksa pola penyiraman (contoh aman).'],
        'monitoring': ['Amati daun baru selama 1 minggu.'],
        'prevention': ['Gunakan media tanam yang sesuai tanaman (umum).'],
      },
    ],
  };
  files['knowledge/diseases.json'] = utf8.encode(_json(diseases));

  final careGuides = {
    'schema_version': 1,
    'metadata': _metadata(isMock: true),
    'items': [
      {
        'guide_id': 'tomato_watering_basic',
        'title': 'Penyiraman Dasar Tomat (contoh)',
        'category': 'dailyCare',
        'summary': 'Panduan contoh untuk menguji tampilan panduan. Bukan rekomendasi agronomi terverifikasi.',
        'description': 'Isi panduan ini adalah placeholder teknis.',
        'applicable_growth_stage': 'Umum',
        'target_conditions': ['Tanaman tomat dalam pot'],
        'symptoms': [],
        'causes': [],
        'materials': ['Air bersih', 'Alat siram'],
        'steps': [
          {'title': 'Periksa media', 'body': 'Sentuh media tanam; siram bila terasa kering di bagian atas (contoh).'},
          {'title': 'Siram merata', 'body': 'Siram perlahan sampai media lembap merata (contoh).'},
        ],
        'safety': ['Jangan gunakan bahan kimia tanpa label dan anjuran ahli.'],
        'prevention': ['Catat jadwal penyiraman.'],
        'monitoring_criteria': ['Daun tidak layu pada pagi hari.'],
        'references': _refs(),
      },
    ],
  };
  files['knowledge/guides.json'] = utf8.encode(_json(careGuides));

  final treatment = {
    'schema_version': 1,
    'metadata': _metadata(isMock: true),
    'items': [
      {
        'guide_id': 'tomato_leaf_spot_mock_treatment',
        'title': 'Penanganan Bercak Daun (contoh mock)',
        'category': 'disease',
        'summary': 'Contoh tindakan aman non-kimia untuk fixture uji. Bukan protokol penyakit nyata.',
        'description': 'Gunakan hanya untuk menguji alur aplikasi.',
        'symptoms': ['Bercak coklat contoh.'],
        'causes': ['Contoh.'],
        'materials': ['Sarung tangan', 'Gunting steril'],
        'steps': [
          {'title': 'Amati', 'body': 'Foto daun dan catat tanggal (contoh).'},
          {'title': 'Pisahkan', 'body': 'Pisahkan tanaman dari tanaman sehat sebagai langkah pencegahan umum.'},
          {'title': 'Cari bantuan', 'body': 'Konsultasikan dengan penyuluh/ahli pertanian untuk diagnosis nyata.'},
        ],
        'safety': ['Modul ini mock. Jangan gunakan sebagai dasar pestisida/dosis.'],
        'prevention': ['Sanitasi alat.'],
        'monitoring_criteria': ['Tidak ada bercak baru setelah 7 hari.'],
        'references': _refs(),
      },
    ],
  };
  files['knowledge/treatment_guides.json'] = utf8.encode(_json(treatment));

  final prevention = {
    'schema_version': 1,
    'metadata': _metadata(isMock: true),
    'items': [
      {
        'guide_id': 'tomato_prevention_basic',
        'title': 'Pencegahan Umum Tomat (contoh)',
        'category': 'prevention',
        'summary': 'Langkah pencegahan umum contoh.',
        'description': 'Placeholder teknis.',
        'steps': [
          {'title': 'Sirkulasi udara', 'body': 'Pastikan jarak tanam tidak terlalu rapat (contoh).'},
        ],
        'safety': [],
        'prevention': [],
        'monitoring_criteria': [],
        'references': _refs(),
      },
    ],
  };
  files['knowledge/prevention_guides.json'] = utf8.encode(_json(prevention));

  final flows = {
    'schema_version': 1,
    'metadata': _metadata(isMock: true),
    'items': [
      {
        'flow_id': 'tomato_basic_triage',
        'title': 'Cek Gejala Tomat (contoh)',
        'description': 'Asisten contoh berbasis aturan. Bukan diagnosis nyata.',
        'start_node_id': 'q1',
        'disclaimer': 'Hasil asisten ini hanya contoh teknis (mock).',
        'nodes': [
          {
            'node_id': 'q1',
            'type': 'question',
            'question': 'Apa gejala utama yang Anda lihat?',
            'options': [
              {'label': 'Daun tampak sehat', 'next_node_id': 'r_healthy'},
              {'label': 'Ada bercak coklat', 'next_node_id': 'r_spot'},
              {'label': 'Daun menguning', 'next_node_id': 'r_nutrient'},
            ],
          },
          {
            'node_id': 'r_healthy',
            'type': 'result',
            'title': 'Tidak ada gejala dipilih (contoh)',
            'body': 'Lanjutkan perawatan rutin dan pantau kondisi tanaman.',
            'actions': ['Pantau 3-7 hari', 'Foto ulang bila ada perubahan'],
            'related_guide_ids': ['tomato_watering_basic'],
          },
          {
            'node_id': 'r_spot',
            'type': 'result',
            'title': 'Kemungkinan bercak daun (contoh mock)',
            'body': 'Ini hanya hasil contoh. Gunakan fitur diagnosis foto atau konsultasi ahli untuk kepastian.',
            'actions': ['Pisahkan tanaman', 'Foto gejala jelas', 'Konsultasi ahli'],
            'related_guide_ids': ['tomato_leaf_spot_mock_treatment', 'tomato_prevention_basic'],
          },
          {
            'node_id': 'r_nutrient',
            'type': 'result',
            'title': 'Kemungkinan gejala nutrisi (contoh mock)',
            'body': 'Ini hanya hasil contoh. Periksa kondisi perawatan dasar dan konsultasikan bila berlanjut.',
            'actions': ['Periksa penyiraman', 'Catat perubahan daun'],
            'related_guide_ids': ['tomato_watering_basic'],
          },
        ],
      },
    ],
  };
  files['knowledge/interactive_flows.json'] = utf8.encode(_json(flows));

  final sources = {
    'schema_version': 1,
    'metadata': _metadata(isMock: true),
    'items': _refs(),
  };
  files['knowledge/sources.json'] = utf8.encode(_json(sources));

  // 3) Build manifest.
  final checksums = <String, String>{};
  for (final entry in files.entries) {
    checksums[entry.key] = sha256.convert(entry.value).toString();
  }
  final manifest = <String, dynamic>{
    'module_id': 'dev.sample.tomato',
    'module_name': 'Tomat Contoh (MOCK)',
    'version': '0.1.0',
    'module_schema_version': 1,
    'minimum_app_version': '1.0.0',
    'plant_id': 'tomato',
    'plant_name': 'Tomat',
    'publisher': {
      'id': publisher['id'],
      'name': publisher['name'],
      'key_id': publisher['key_id'],
    },
    'is_mock': true,
    'license': {
      'name': 'Internal development fixture',
      'url': '',
    },
    'model': {
      'path': 'model/mock_model.txt',
      'format': 'mock',
      'version': '0.0.0-mock',
      'input': {
        'width': 224,
        'height': 224,
        'channels': 3,
        'color_order': 'rgb',
        'normalization': 'unit',
        'mean': [0.0, 0.0, 0.0],
        'std': [1.0, 1.0, 1.0],
      },
      'output': {
        'type': 'softmax',
        'class_count': 3,
      },
    },
    'class_labels': [
      {'index': 0, 'id': 'healthy', 'display_name': 'Sehat (contoh)', 'is_healthy': true, 'description': 'Kelas sehat contoh.'},
      {'index': 1, 'id': 'leaf_spot_mock', 'display_name': 'Bercak Daun (contoh mock)', 'is_healthy': false, 'description': 'Kelas penyakit contoh.'},
      {'index': 2, 'id': 'nutrient_mock', 'display_name': 'Gejala Nutrisi (contoh mock)', 'is_healthy': false, 'description': 'Kelas nutrisi contoh.'},
    ],
    'supported_features': ['diagnosis', 'guides', 'assistant'],
    'knowledge_base': {
      'diseases': 'knowledge/diseases.json',
      'treatment_guides': 'knowledge/treatment_guides.json',
      'guides': 'knowledge/guides.json',
      'prevention_guides': 'knowledge/prevention_guides.json',
      'interactive_flows': 'knowledge/interactive_flows.json',
      'sources': 'knowledge/sources.json',
    },
    'files': checksums,
    'references': _refs(),
    'model_metadata': {
      'status': 'mock',
      'note': 'Placeholder only. No real training data, no real evaluation, no production accuracy claim.',
    },
  };

  final manifestBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest));
  files['manifest.json'] = manifestBytes;

  // 4) Sign manifest.
  final signer = RSASigner(SHA256Digest(), '0609608648016503040201');
  signer.init(true, PrivateKeyParameter<RSAPrivateKey>(private));
  final sig = signer.generateSignature(Uint8List.fromList(manifestBytes));
  final signatureEnvelope = {
    'publisher_id': publisher['id'],
    'key_id': publisher['key_id'],
    'algorithm': 'RSA-SHA256',
    'signed_file': 'manifest.json',
    'signature': base64Encode(sig.bytes),
  };
  files['signature.json'] = utf8.encode(const JsonEncoder.withIndent('  ').convert(signatureEnvelope));

  // 5) Zip (deterministic order).
  final archive = Archive();
  final keys = files.keys.toList()..sort();
  for (final name in keys) {
    final data = files[name]!;
    archive.addFile(ArchiveFile(name, data.length, data));
  }
  final zipBytes = ZipEncoder().encode(archive);
  final outPath = '${sampleDir.path}/plantcare-sample-tomato-v0.1.0.zip';
  await File(outPath).writeAsBytes(zipBytes, flush: true);
  stdout.writeln('Wrote $outPath (${zipBytes.length} bytes)');
  stdout.writeln('SHA256: ${sha256.convert(zipBytes)}');
}

Map<String, dynamic> _metadata({required bool isMock}) => {
      'source_status': isMock ? 'mock' : 'unverified',
      'content_version': '0.1.0',
      'last_verified_at': '2026-12-01',
      'reviewer': 'PlantCare Dev (fixture)',
      'references': _refs(),
      'is_mock': isMock,
    };

List<Map<String, dynamic>> _refs() => [
      {
        'title': 'Fixture teknis internal PlantCare',
        'organization': 'PlantCare Dev',
        'url': '',
        'publication_date': '2026-12-01',
        'last_verified_at': '2026-12-01',
        'evidence_level': 'mock',
      },
    ];

String _json(Object value) => const JsonEncoder.withIndent('  ').convert(value);

AsymmetricKeyPair<PublicKey, PrivateKey> _generateRsaKeyPair() {
  final secureRandom = FortunaRandom();
  final seed = Uint8List(32);
  final random = Random.secure();
  for (var i = 0; i < seed.length; i++) {
    seed[i] = random.nextInt(256);
  }
  secureRandom.seed(KeyParameter(seed));
  final keyGen = RSAKeyGenerator()
    ..init(ParametersWithRandom(RSAKeyGeneratorParameters(BigInt.parse('65537'), 2048, 64), secureRandom));
  final pair = keyGen.generateKeyPair();
  return AsymmetricKeyPair<PublicKey, PrivateKey>(pair.publicKey, pair.privateKey);
}

String _base64BigInt(BigInt value) => base64Encode(_bigIntToBytes(value));

Uint8List _bigIntToBytes(BigInt value) {
  var hex = value.toRadixString(16);
  if (hex.length.isOdd) hex = '0$hex';
  final bytes = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return bytes;
}
