import 'dart:typed_data';
import 'pdf_file_saver_stub.dart'
    if (dart.library.io) 'pdf_file_saver_io.dart'
    if (dart.library.js_interop) 'pdf_file_saver_web.dart';

Future<String?> savePdfBytes({
  required Uint8List bytes,
  required String fileName,
}) {
  return platformSavePdfBytes(bytes: bytes, fileName: fileName);
}