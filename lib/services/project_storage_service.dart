import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/pattern_project.dart';

class ProjectStorageService {
  static const String _fileName = 'albus_knitt_projects.json';

  Future<File> _getStorageFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }

  Future<List<PatternProject>> loadProjects() async {
    try {
      final file = await _getStorageFile();
      if (!await file.exists()) {
        return [];
      }

      final content = await file.readAsString();
      if (content.trim().isEmpty) {
        return [];
      }

      final decoded = jsonDecode(content);
      if (decoded is! List) {
        return [];
      }

      final projects = decoded
          .map<PatternProject>(
            (item) => PatternProject.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();

      projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return projects;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveProjects(List<PatternProject> projects) async {
    final file = await _getStorageFile();
    final encoded = jsonEncode(projects.map((p) => p.toJson()).toList());
    await file.writeAsString(encoded, flush: true);
  }

  Future<List<PatternProject>> upsertProject(PatternProject project) async {
    final current = await loadProjects();
    final updatedProject = project.copyWith(updatedAt: DateTime.now());
    final index = current.indexWhere((p) => p.id == updatedProject.id);

    if (index >= 0) {
      current[index] = updatedProject;
    } else {
      current.insert(0, updatedProject);
    }

    current.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await saveProjects(current);
    return current;
  }

  Future<List<PatternProject>> deleteProject(String projectId) async {
    final current = await loadProjects();
    current.removeWhere((p) => p.id == projectId);
    await saveProjects(current);
    return current;
  }
}