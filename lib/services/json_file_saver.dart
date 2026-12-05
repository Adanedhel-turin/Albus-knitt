import 'json_file_saver_stub.dart'
    if (dart.library.io) 'json_file_saver_io.dart'
    if (dart.library.js_interop) 'json_file_saver_web.dart' as impl;

Future<String?> saveJsonText({
  required String jsonContent,
  required String fileName,
}) =>
    impl.saveJsonText(jsonContent: jsonContent, fileName: fileName);