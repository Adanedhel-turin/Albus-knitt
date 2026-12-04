import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<String?> loadLegacyProjectsJsonRaw() async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/albus_knitt_projects.json');
    if (!await file.exists()) {
      return null;
    }
    final content = await file.readAsString();
    if (content.trim().isEmpty) {
      return null;
    }
    return content;
  } catch (_) {
    return null;
  }
}