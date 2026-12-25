import 'template_download_stub.dart'
    if (dart.library.js_interop) 'template_download_web.dart'
    as platform;

/// Triggers a file download/save for a UTF-8 text template.
/// Returns `true` if a file was downloaded/saved, `false` if the caller should
/// fall back to clipboard copy.
Future<bool> saveTextTemplate({
  required String fileName,
  required String content,
  required String mimeType,
}) => platform.saveTextTemplate(
  fileName: fileName,
  content: content,
  mimeType: mimeType,
);
