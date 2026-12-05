import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;

Future<String?> saveJsonText({
  required String jsonContent,
  required String fileName,
}) async {
  final bytes = utf8.encode(jsonContent);
  final blob = web.Blob(
    <JSUint8Array>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);

  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName
    ..style.display = 'none';

  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);

  return fileName;
}