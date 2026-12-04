import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/palette_item.dart';
import '../models/pattern_project.dart';
import 'legacy_file_loader.dart';

class ProjectStorageService {
  static const String _storageKey = 'albus_knitt_projects_v1';

  List<PatternProject> _parseProjectsJson(String content) {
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
  }

  Future<List<PatternProject>> loadProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final content = prefs.getString(_storageKey);

      if (content != null && content.trim().isNotEmpty) {
        return _parseProjectsJson(content);
      }

      // Jednorázová migrace ze starého JSON souboru na ne-webových platformách (např. Linux)
      if (!kIsWeb) {
        final legacyRaw = await loadLegacyProjectsJsonRaw();
        if (legacyRaw != null && legacyRaw.trim().isNotEmpty) {
          final migrated = _parseProjectsJson(legacyRaw);
          if (migrated.isNotEmpty) {
            await saveProjects(migrated);
            return migrated;
          }
        }
      }

      return [];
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

  Future<List<PatternProject>> createPatternFromProject({
    required PatternProject source,
    required int repeatX,
    required int repeatY,
    String? customTitle,
  }) async {
    final maxX = PatternProject.maxAllowedRepeatForDimension(source.width);
    final maxY = PatternProject.maxAllowedRepeatForDimension(source.height);
    if (maxX < PatternProject.minRepeatPerAxis ||
        maxY < PatternProject.minRepeatPerAxis) {
      return loadProjects();
    }

    final rx = repeatX.clamp(PatternProject.minRepeatPerAxis, maxX);
    final ry = repeatY.clamp(PatternProject.minRepeatPerAxis, maxY);

    final repeatedGrid = PatternProject.buildRepeatedGrid(
      source.grid,
      repeatX: rx,
      repeatY: ry,
    );
    if (repeatedGrid.isEmpty) {
      return loadProjects();
    }

    final now = DateTime.now();
    final patternProject = PatternProject(
      id: now.microsecondsSinceEpoch.toString(),
      title: (customTitle == null || customTitle.trim().isEmpty)
          ? '${source.title} (${rx}×${ry})'
          : customTitle.trim(),
      gridType: source.gridType,
      width: source.width * rx,
      height: source.height * ry,
      cellAspectRatio: source.cellAspectRatio,
      grid: repeatedGrid,
      palette: List<PaletteItem>.from(source.palette),
      activeRow: 0,
      activeCol: 0,
      showBookmark: source.showBookmark,
      sourceProjectId: source.id,
      repeatX: rx,
      repeatY: ry,
      updatedAt: now,
    );

    return upsertProject(patternProject);
  }

  Future<List<PatternProject>> refreshPatternFromSource(String patternId) async {
    final projects = await loadProjects();
    final patternIndex = projects.indexWhere((p) => p.id == patternId);
    if (patternIndex < 0) return projects;

    final pattern = projects[patternIndex];
    final sourceId = pattern.sourceProjectId;
    if (sourceId == null || sourceId.isEmpty) return projects;

    final sourceIndex = projects.indexWhere((p) => p.id == sourceId);
    if (sourceIndex < 0) {
      projects[patternIndex] = pattern.copyWith(
        clearSourceProject: true,
        updatedAt: DateTime.now(),
      );
      projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      await saveProjects(projects);
      return projects;
    }

    final source = projects[sourceIndex];
    final maxX = PatternProject.maxAllowedRepeatForDimension(source.width);
    final maxY = PatternProject.maxAllowedRepeatForDimension(source.height);
    if (maxX < PatternProject.minRepeatPerAxis ||
        maxY < PatternProject.minRepeatPerAxis) {
      return projects;
    }

    final rx = pattern.repeatX.clamp(PatternProject.minRepeatPerAxis, maxX);
    final ry = pattern.repeatY.clamp(PatternProject.minRepeatPerAxis, maxY);

    final updatedPattern = pattern.copyWith(
      gridType: source.gridType,
      width: source.width * rx,
      height: source.height * ry,
      cellAspectRatio: source.cellAspectRatio,
      grid: PatternProject.buildRepeatedGrid(
        source.grid,
        repeatX: rx,
        repeatY: ry,
      ),
      palette: List<PaletteItem>.from(source.palette),
      activeRow: 0,
      activeCol: 0,
      completedRows: const [],
      completedCols: const [],
      repeatX: rx,
      repeatY: ry,
      updatedAt: DateTime.now(),
    );

    return upsertProject(updatedPattern);
  }
}