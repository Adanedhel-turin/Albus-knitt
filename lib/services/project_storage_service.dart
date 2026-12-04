import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/pattern_project.dart';

class ProjectStorageService {
  static const String _storageKey = 'albus_knitt_projects_v1';

  Future<List<PatternProject>> loadProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final content = prefs.getString(_storageKey);
      if (content == null || content.trim().isEmpty) {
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
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Chyba při načítání vzorů: $e');
      }
      return [];
    }
  }

  Future<void> saveProjects(List<PatternProject> projects) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(projects.map((p) => p.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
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