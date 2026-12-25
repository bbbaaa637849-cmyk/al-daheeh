import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

Future<bool> saveTextTemplate({
  required String fileName,
  required String content,
  required String mimeType,
}) async {
  try {
    final location = await getSaveLocation(suggestedName: fileName);
    if (location == null) return false;
    final bytes = Uint8List.fromList(utf8.encode(content));
    final file = XFile.fromData(bytes, mimeType: mimeType, name: fileName);
    await file.saveTo(location.path);
    return true;
  } on Object {
    return false;
  }
}
