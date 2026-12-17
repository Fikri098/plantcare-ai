// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

Future<String?> deliverDraftTemplate(Uint8List bytes, String fileName) async {
  final blob = html.Blob([bytes], 'application/zip');
  final objectUrl = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: objectUrl)..download = fileName;
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  Timer(const Duration(seconds: 1), () {
    html.Url.revokeObjectUrl(objectUrl);
  });
  return null;
}
