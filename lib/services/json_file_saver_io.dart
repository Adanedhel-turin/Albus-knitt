import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> saveJsonText({
  required String jsonContent,
  required String fileName,
}) async {
  final savedPath = await FilePicker.platform.saveFile(
    dialogTitle: 'Uložit zálohu vzorů (JSON)',
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: const ['json'],
  );

  if (savedPath != null && savedPath.trim().isNotEmpty) {
    final normalizedPath =
        savedPath.toLowerCase().endsWith('.json') ? savedPath : '$savedPath.json';
    final file = File(normalizedPath);
    await file.writeAsString(jsonContent, flush: true);
    return file.path;
  }

  final dir = await getApplicationDocumentsDirectory();
  final fallback = File('${dir.path}/$fileName');
  await fallback.writeAsString(jsonContent, flush: true);
  return fallback.path;
}