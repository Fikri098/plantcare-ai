import 'dart:typed_data';

import 'draft_template_delivery_stub.dart'
    if (dart.library.html) 'draft_template_delivery_web.dart'
    as delivery;

Future<String?> deliverDraftTemplate(Uint8List bytes, String fileName) {
  return delivery.deliverDraftTemplate(bytes, fileName);
}
