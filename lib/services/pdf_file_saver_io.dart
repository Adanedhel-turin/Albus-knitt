import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> platformSavePdfBytes({
  required Uint8List bytes,
  required String fileName,
}) async {
  final savedPath = await FilePicker.platform.saveFile(
    dialogTitle: 'Ulozit pracovni list PDF',
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: ['pdf'],
    bytes: bytes,
  );

  if (savedPath != null && savedPath.isNotEmpty) {
    final file = File(savedPath);
    if (!await file.exists()) {
      await file.writeAsBytes(bytes, flush: true);
    }
    return file.path;
  }

  final dir = await getApplicationDocumentsDirectory();
  final fallbackFile = File('${dir.path}${Platform.pathSeparator}$fileName');
  await fallbackFile.writeAsBytes(bytes, flush: true);
  return fallbackFile.path;
}