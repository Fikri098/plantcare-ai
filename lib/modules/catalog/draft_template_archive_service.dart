import 'package:archive/archive.dart';
import 'package:flutter/services.dart';

import '../../core/errors/app_exception.dart';
import 'draft_template_delivery.dart';

class DraftTemplateArchiveService {
  static const _templateFiles = [
    'draft_profile.json',
    'manifest.template.json',
    'knowledge/sources.json',
    'knowledge/diseases.json',
    'knowledge/guides.json',
    'knowledge/treatment_guides.json',
    'knowledge/prevention_guides.json',
    'knowledge/interactive_flows.json',
  ];

  Future<Uint8List> createArchive(String plantId) async {
    if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(plantId)) {
      throw AppException(
        AppErrorCodes.validation,
        'ID tanaman tidak valid untuk paket template.',
      );
    }

    final archive = Archive();
    for (final relativePath in _templateFiles) {
      final assetPath = 'modules/drafts/$plantId/$relativePath';
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      archive.addFile(
        ArchiveFile('$plantId/$relativePath', bytes.length, bytes),
      );
    }

    final readme = await rootBundle.load(
      'assets/module_templates/README.template.md',
    );
    final readmeBytes = readme.buffer.asUint8List(
      readme.offsetInBytes,
      readme.lengthInBytes,
    );
    archive.addFile(
      ArchiveFile('$plantId/README.md', readmeBytes.length, readmeBytes),
    );

    final encoded = ZipEncoder().encode(archive);
    if (encoded.isEmpty) {
      throw AppException(
        AppErrorCodes.storage,
        'Gagal membuat ZIP template untuk $plantId.',
      );
    }
    return Uint8List.fromList(encoded);
  }

  Future<String?> download(String plantId) async {
    final bytes = await createArchive(plantId);
    return deliverDraftTemplate(bytes, 'plantcare-$plantId-template.zip');
  }
}
