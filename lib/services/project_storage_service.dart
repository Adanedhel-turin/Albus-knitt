import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/palette_item.dart';
import '../models/pattern_project.dart';
import 'legacy_file_loader.dart';

class ImportSummary {
  final int addedCount;
  final int updatedCount;

  const ImportSummary({
    required this.addedCount,
    required this.updatedCount,
  });

  int get totalCount => addedCount + updatedCount;
}

class ProjectStorageService {
  static const String _storageKey = 'albus_knitt_projects_v1';

  List<PatternProject> _parseProjectsList(dynamic decoded) {
    if (decoded is Map) {
      return [
        PatternProject.fromJson(Map<String, dynamic>.from(decoded)),
      ];
    }
    if (decoded is! List) {
      return [];
    }

    final projects = decoded
        .whereType()
        .map<PatternProject>(
          (item) => PatternProject.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();

    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  List<PatternProject> _parseProjectsJson(String content) {
    final decoded = jsonDecode(content);
    return _parseProjectsList(decoded);
  }

  Future<List<PatternProject>> loadProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final content = prefs.getString(_storageKey);

      if (content != null && content.trim().isNotEmpty) {
        return _parseProjectsJson(content);
      }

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

  String exportProjectsToJsonString(List<PatternProject> projects) {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(projects.map((p) => p.toJson()).toList());
  }

  List<PatternProject> parseProjectsFromBackupJson(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Soubor je prázdný.');
    }

    final decoded = jsonDecode(trimmed);
    if (decoded is Map && decoded['projects'] is List) {
      final parsed = _parseProjectsList(decoded['projects']);
      if (parsed.isEmpty) {
        throw const FormatException('V záloze nebyly nalezeny žádné platné vzory.');
      }
      return parsed;
    }

    final parsed = _parseProjectsList(decoded);
    if (parsed.isEmpty) {
      throw const FormatException('Soubor neobsahuje žádné platné vzory.');
    }
    return parsed;
  }

  Future<({List<PatternProject> projects, ImportSummary summary})> importProjects(
    List<PatternProject> incoming, {
    required bool overwriteExisting,
  }) async {
    final current = await loadProjects();
    int added = 0;
    int updated = 0;
    int seed = DateTime.now().microsecondsSinceEpoch;

    for (final item in incoming) {
      final existingIndex =
          item.id.isEmpty ? -1 : current.indexWhere((p) => p.id == item.id);

      if (existingIndex >= 0 && overwriteExisting) {
        current[existingIndex] = item.copyWith(updatedAt: DateTime.now());
        updated++;
      } else {
        seed++;
        final newId = (item.id.isEmpty || existingIndex >= 0)
            ? seed.toString()
            : item.id;
        final newTitle = (existingIndex >= 0 && !overwriteExisting)
            ? '${item.title} (import)'
            : item.title;

        current.insert(
          0,
          item.copyWith(
            id: newId,
            title: newTitle,
            updatedAt: DateTime.now(),
          ),
        );
        added++;
      }
    }

    current.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await saveProjects(current);

    return (
      projects: current,
      summary: ImportSummary(addedCount: added, updatedCount: updated),
    );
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