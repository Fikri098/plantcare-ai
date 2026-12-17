import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';

import '../../core/errors/app_exception.dart';
import '../../core/storage/local_storage.dart';

Future<String?> deliverDraftTemplate(Uint8List bytes, String fileName) async {
  try {
    final storage = await LocalStorage.create();
    final file = await storage.createExportFile(
      prefix: fileName.replaceAll('.zip', ''),
      extension: 'zip',
    );
    await file.writeAsBytes(bytes, flush: true);
    await OpenFilex.open(file.path);
    return file.path;
  } on Exception catch (error, stackTrace) {
    Error.throwWithStackTrace(
      AppException(
        AppErrorCodes.storage,
        'Template ZIP tidak dapat disimpan atau dibuka.',
        details: error.toString(),
      ),
      stackTrace,
    );
  }
}
