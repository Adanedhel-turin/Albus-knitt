import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/grid_type.dart';
import '../models/palette_item.dart';
import '../models/pattern_project.dart';
import '../services/json_file_saver.dart';
import '../services/project_storage_service.dart';
import 'editor_screen.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final ProjectStorageService _storage = ProjectStorageService();
  List<PatternProject> _projects = [];
  bool _loading = true;

  static const List<PaletteItem> _defaultPalette = [
    PaletteItem(id: '1', name: 'Tmavě modrá', color: Color(0xFF1E3A8A), symbol: '●'),
    PaletteItem(id: '2', name: 'Korálová', color: Color(0xFFF97316), symbol: '×'),
    PaletteItem(id: '3', name: 'Smaragdová', color: Color(0xFF059669), symbol: '▲'),
    PaletteItem(id: '4', name: 'Zlatá', color: Color(0xFFEAB308), symbol: '◆'),
    PaletteItem(id: '5', name: 'Vínová', color: Color(0xFF9F1239), symbol: '+'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final loaded = await _storage.loadProjects();
    if (!mounted) return;
    setState(() {
      _projects = loaded;
      _loading = false;
    });
  }

  String _gridTypeLabel(GridType type, AppStrings s) {
    switch (type) {
      case GridType.square:
        return s.isEn ? 'Squares (cross-stitch)' : 'Čtverce (výšivka)';
      case GridType.knitting:
        return s.isEn ? 'Knitting' : 'Pletení';
      case GridType.peyote:
        return s.isEn ? 'Beadwork (peyote)' : 'Rokajl (peyote)';
    }
  }

  String _safeFileStem(String input) {
    final cleaned = input
        .trim()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^\w\-áčďéěíňóřšťúůýžÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ]'), '');
    return cleaned.isEmpty ? 'vzor' : cleaned;
  }

  Widget _buildLanguageSwitch(AppLocaleController localeController) {
    final isEn = localeController.isEnglish;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE5E7EB),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF6B7280), width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final lang in AppLanguage.values) ...[
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => localeController.setLanguage(lang),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: localeController.language == lang
                      ? const Color(0xFF1F2937)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  lang.shortLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: localeController.language == lang
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openHelpDialog(AppStrings s) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.help_outline),
              const SizedBox(width: 8),
              Expanded(child: Text(s.helpTitle)),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.helpSubtitle,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  _HelpSectionHeader(title: s.helpSecLibrary),
                  _HelpItemRow(
                    icon: Icons.add,
                    title: s.helpNewTitle,
                    description: s.helpNewDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.file_download_outlined,
                    title: s.helpImportTitle,
                    description: s.helpImportDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.file_upload_outlined,
                    title: s.helpExportTitle,
                    description: s.helpExportDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.grid_view,
                    title: s.helpRepeatTitle,
                    description: s.helpRepeatDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.more_vert,
                    title: s.helpMenuTitle,
                    description: s.helpMenuDesc,
                  ),
                  const SizedBox(height: 12),
                  _HelpSectionHeader(title: s.helpSecTools),
                  _HelpItemRow(
                    icon: Icons.pan_tool,
                    title: s.helpPanTitle,
                    description: s.helpPanDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.brush,
                    title: s.helpDrawEraseTitle,
                    description: s.helpDrawEraseDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.colorize,
                    title: s.helpPickerTitle,
                    description: s.helpPickerDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.auto_awesome,
                    title: s.helpWandTitle,
                    description: s.helpWandDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.format_color_fill,
                    title: s.helpBucketTitle,
                    description: s.helpBucketDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.pentagon_outlined,
                    title: s.helpShapesTitle,
                    description: s.helpShapesDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.bookmark,
                    title: s.helpBookmarkTitle,
                    description: s.helpBookmarkDesc,
                  ),
                  const SizedBox(height: 12),
                  _HelpSectionHeader(title: s.helpSecGrid),
                  _HelpItemRow(
                    icon: Icons.grid_view,
                    title: s.helpGridTypeTitle,
                    description: s.helpGridTypeDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.tune,
                    title: s.helpTuneTitle,
                    description: s.helpTuneDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.inventory_2_outlined,
                    title: s.helpMaterialsTitle,
                    description: s.helpMaterialsDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.add_circle_outline,
                    title: s.helpPaletteEditTitle,
                    description: s.helpPaletteEditDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.abc,
                    title: s.helpSymbolsTitle,
                    description: s.helpSymbolsDesc,
                  ),
                  const SizedBox(height: 12),
                  _HelpSectionHeader(title: s.helpSecMisc),
                  _HelpItemRow(
                    icon: Icons.photo_library,
                    title: s.helpPhotoTitle,
                    description: s.helpPhotoDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.picture_as_pdf,
                    title: s.helpPdfTitle,
                    description: s.helpPdfDesc,
                  ),
                  _HelpItemRow(
                    icon: Icons.undo,
                    title: s.helpUndoRowsTitle,
                    description: s.helpUndoRowsDesc,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.close),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportProjects(
    List<PatternProject> list,
    AppStrings s, {
    String? customName,
  }) async {
    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.nothingToExport)),
      );
      return;
    }

    try {
      final now = DateTime.now();
      final dateTag =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final fileName = customName ?? 'albus_knitt_zaloha_$dateTag.json';
      final jsonStr = _storage.exportProjectsToJsonString(list);

      final savedInfo = await saveJsonText(
        jsonContent: jsonStr,
        fileName: fileName,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedInfo == null ? s.exportDone : s.backupSaved(savedInfo),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.exportFailed(e))),
      );
    }
  }

  Future<void> _importProjectsFromFile(AppStrings s) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final picked = result.files.first;
      final bytes = picked.bytes;
      if (bytes == null || bytes.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.unreadableFile)),
        );
        return;
      }

      final rawJson = utf8.decode(bytes, allowMalformed: true);
      final incoming = _storage.parseProjectsFromBackupJson(rawJson);

      final existingIds = _projects.map((p) => p.id).toSet();
      final duplicateCount =
          incoming.where((p) => p.id.isNotEmpty && existingIds.contains(p.id)).length;

      bool overwriteExisting = false;
      if (duplicateCount > 0 && mounted) {
        final choice = await showDialog<bool>(
          context: context,
          builder: (ctx) {
            return AlertDialog(
              title: Text(s.existingPatternsFound),
              content: Text(
                s.existingPatternsBody(incoming.length, duplicateCount),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(null),
                  child: Text(s.cancel),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(s.addAsCopies),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(s.updateExisting),
                ),
              ],
            );
          },
        );

        if (choice == null) return;
        overwriteExisting = choice;
      }

      final outcome = await _storage.importProjects(
        incoming,
        overwriteExisting: overwriteExisting,
      );

      if (!mounted) return;
      setState(() => _projects = outcome.projects);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.importSummary(outcome.summary.addedCount, outcome.summary.updatedCount),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.importFailed(e))),
      );
    }
  }

  Future<void> _openEditor(PatternProject project) async {
    final savedOrUpdated = await Navigator.of(context).push<PatternProject>(
      MaterialPageRoute(
        builder: (_) => EditorScreen(initialProject: project),
      ),
    );

    if (savedOrUpdated != null) {
      final list = await _storage.upsertProject(savedOrUpdated);
      if (mounted) {
        setState(() => _projects = list);
      }
    } else {
      await _load();
    }
  }

  Future<void> _createNewProjectDialog(AppStrings s) async {
    final titleController = TextEditingController(text: s.defaultPatternName);
    final widthController = TextEditingController(text: '30');
    final heightController = TextEditingController(text: '30');
    GridType selectedType = GridType.square;

    final created = await showDialog<PatternProject>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(s.newPattern),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(labelText: s.patternNameLabel),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<GridType>(
                      initialValue: selectedType,
                      decoration: InputDecoration(labelText: s.techniqueLabel),
                      items: [
                        for (final t in GridType.values)
                          DropdownMenuItem(
                            value: t,
                            child: Text(_gridTypeLabel(t, s)),
                          ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedType = val);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: widthController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(labelText: s.widthLabel),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: heightController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(labelText: s.heightLabel),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final w = (int.tryParse(widthController.text) ?? 30).clamp(5, 200);
                    final h = (int.tryParse(heightController.text) ?? 30).clamp(5, 200);
                    final name = titleController.text.trim().isEmpty
                        ? s.defaultPatternName
                        : titleController.text.trim();

                    final proj = PatternProject.empty(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      title: name,
                      gridType: selectedType,
                      width: w,
                      height: h,
                      cellAspectRatio: selectedType == GridType.knitting ? 1.35 : 1.0,
                      palette: _defaultPalette,
                    );
                    Navigator.of(ctx).pop(proj);
                  },
                  child: Text(s.create),
                ),
              ],
            );
          },
        );
      },
    );

    if (created != null) {
      await _openEditor(created);
    }
  }

  Future<void> _renameProjectDialog(PatternProject project, AppStrings s) async {
    final controller = TextEditingController(text: project.title);

    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(s.renameDialogTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(labelText: s.newNameLabel),
            onSubmitted: (value) {
              final trimmed = value.trim();
              if (trimmed.isNotEmpty) {
                Navigator.of(ctx).pop(trimmed);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = controller.text.trim();
                if (trimmed.isNotEmpty) {
                  Navigator.of(ctx).pop(trimmed);
                }
              },
              child: Text(s.save),
            ),
          ],
        );
      },
    );

    if (newName == null || newName.isEmpty || newName == project.title) return;

    final updatedList = await _storage.upsertProject(
      project.copyWith(title: newName),
    );
    if (!mounted) return;
    setState(() => _projects = updatedList);
  }

  Future<void> _showPatternTooLargeDialog(PatternProject source, AppStrings s) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(s.patternTooLargeTitle),
          content: Text(
            s.patternTooLargeBody(
              source.title,
              source.width,
              source.height,
              PatternProject.maxSourceDimensionForPattern,
              PatternProject.maxPatternDimension,
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.understood),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createPatternDialog(PatternProject source, AppStrings s) async {
    if (source.isGeneratedPattern) return;

    if (!PatternProject.isSourceSizeEligibleForPattern(
      source.width,
      source.height,
    )) {
      await _showPatternTooLargeDialog(source, s);
      return;
    }

    final maxX = PatternProject.maxAllowedRepeatForDimension(source.width);
    final maxY = PatternProject.maxAllowedRepeatForDimension(source.height);
    if (maxX < PatternProject.minRepeatPerAxis ||
        maxY < PatternProject.minRepeatPerAxis) {
      await _showPatternTooLargeDialog(source, s);
      return;
    }

    int repeatX = PatternProject.minRepeatPerAxis.clamp(1, maxX);
    int repeatY = PatternProject.minRepeatPerAxis.clamp(1, maxY);

    final titleController = TextEditingController(
      text: '${source.title} (${repeatX}×$repeatY)',
    );
    bool customNameEdited = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final safeX = repeatX.clamp(PatternProject.minRepeatPerAxis, maxX);
            final safeY = repeatY.clamp(PatternProject.minRepeatPerAxis, maxY);
            final resultW = source.width * safeX;
            final resultH = source.height * safeY;

            return AlertDialog(
              title: Text(s.createRepeatDialogTitle),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.fromSourceLabel(source.title, source.width, source.height),
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.maxRepeatInfo(PatternProject.maxPatternDimension, maxX, maxY),
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(labelText: s.repeatNameLabel),
                      onChanged: (_) => customNameEdited = true,
                    ),
                    const SizedBox(height: 16),
                    Text(s.repeatHorizontalLabel(maxX)),
                    const SizedBox(height: 6),
                    SegmentedButton<int>(
                      segments: [
                        for (int n = PatternProject.minRepeatPerAxis;
                            n <= PatternProject.maxRepeatPerAxis;
                            n++)
                          ButtonSegment<int>(
                            value: n,
                            enabled: n <= maxX,
                            label: Text('$n×'),
                          ),
                      ],
                      selected: {safeX},
                      onSelectionChanged: (sel) {
                        final chosen = sel.first;
                        if (chosen > maxX) return;
                        setDialogState(() {
                          repeatX = chosen;
                          if (!customNameEdited) {
                            titleController.text =
                                '${source.title} (${repeatX}×$safeY)';
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(s.repeatVerticalLabel(maxY)),
                    const SizedBox(height: 6),
                    SegmentedButton<int>(
                      segments: [
                        for (int n = PatternProject.minRepeatPerAxis;
                            n <= PatternProject.maxRepeatPerAxis;
                            n++)
                          ButtonSegment<int>(
                            value: n,
                            enabled: n <= maxY,
                            label: Text('$n×'),
                          ),
                      ],
                      selected: {safeY},
                      onSelectionChanged: (sel) {
                        final chosen = sel.first;
                        if (chosen > maxY) return;
                        setDialogState(() {
                          repeatY = chosen;
                          if (!customNameEdited) {
                            titleController.text =
                                '${source.title} ($safeX×${repeatY})';
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        s.resultingSizeLabel(resultW, resultH),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(s.createRepeatButton),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      final finalX = repeatX.clamp(PatternProject.minRepeatPerAxis, maxX);
      final finalY = repeatY.clamp(PatternProject.minRepeatPerAxis, maxY);
      final updatedList = await _storage.createPatternFromProject(
        source: source,
        repeatX: finalX,
        repeatY: finalY,
        customTitle: titleController.text,
      );
      if (!mounted) return;
      setState(() => _projects = updatedList);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.repeatCreatedSnack(finalX, finalY, source.title),
          ),
        ),
      );
    }
  }

  Future<void> _refreshPattern(PatternProject pattern, AppStrings s) async {
    final hadSource = _projects.any((p) => p.id == pattern.sourceProjectId);
    final updatedList = await _storage.refreshPatternFromSource(pattern.id);
    if (!mounted) return;
    setState(() => _projects = updatedList);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.patternRefreshedSnack(pattern.title, hadSource)),
      ),
    );
  }

  Future<void> _deleteProject(PatternProject project) async {
    final updated = await _storage.deleteProject(project.id);
    if (mounted) {
      setState(() => _projects = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localeController = AppLocaleScope.of(context);
    final s = AppStrings(localeController.language);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.myPatternsTitle),
        actions: [
          _buildLanguageSwitch(localeController),
          IconButton(
            tooltip: s.helpTooltip,
            icon: const Icon(Icons.help_outline),
            onPressed: () => _openHelpDialog(s),
          ),
          IconButton(
            tooltip: s.importBackupJson,
            icon: const Icon(Icons.file_download_outlined),
            onPressed: () => _importProjectsFromFile(s),
          ),
          IconButton(
            tooltip: s.exportAllJson,
            icon: const Icon(Icons.file_upload_outlined),
            onPressed:
                _projects.isEmpty ? null : () => _exportProjects(_projects, s),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createNewProjectDialog(s),
        icon: const Icon(Icons.add),
        label: Text(s.newPattern),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
          side: const BorderSide(color: Color(0xFF6B7280), width: 1.0),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _projects.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(s.noProjectsYet),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _createNewProjectDialog(s),
                        icon: const Icon(Icons.add),
                        label: Text(s.createFirstPattern),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _importProjectsFromFile(s),
                        icon: const Icon(Icons.file_download_outlined),
                        label: Text(s.importBackupJson),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 280,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: _projects.length,
                  itemBuilder: (context, index) {
                    final proj = _projects[index];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _openEditor(proj),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _ProjectThumbnail(project: proj),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          proj.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        tooltip: s.moreActionsTooltip,
                                        onSelected: (value) {
                                          if (value == 'rename') {
                                            _renameProjectDialog(proj, s);
                                          } else if (value == 'export') {
                                            _exportProjects(
                                              [proj],
                                              s,
                                              customName: '${_safeFileStem(proj.title)}.json',
                                            );
                                          } else if (value == 'pattern') {
                                            _createPatternDialog(proj, s);
                                          } else if (value == 'refresh') {
                                            _refreshPattern(proj, s);
                                          } else if (value == 'delete') {
                                            _deleteProject(proj);
                                          }
                                        },
                                        itemBuilder: (ctx) => [
                                          PopupMenuItem(
                                            value: 'rename',
                                            child: ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: const Icon(Icons.edit_outlined),
                                              title: Text(s.rename),
                                            ),
                                          ),
                                          PopupMenuItem(
                                            value: 'export',
                                            child: ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: const Icon(Icons.file_upload_outlined),
                                              title: Text(s.exportSingleJson),
                                            ),
                                          ),
                                          if (!proj.isGeneratedPattern)
                                            PopupMenuItem(
                                              value: 'pattern',
                                              child: ListTile(
                                                dense: true,
                                                contentPadding: EdgeInsets.zero,
                                                leading: const Icon(Icons.grid_view),
                                                title: Text(s.createPatternAction),
                                              ),
                                            ),
                                          if (proj.isGeneratedPattern)
                                            PopupMenuItem(
                                              value: 'refresh',
                                              child: ListTile(
                                                dense: true,
                                                contentPadding: EdgeInsets.zero,
                                                leading: const Icon(Icons.sync),
                                                title: Text(s.refreshPatternAction),
                                              ),
                                            ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: ListTile(
                                              dense: true,
                                              contentPadding: EdgeInsets.zero,
                                              leading: const Icon(Icons.delete_outline),
                                              title: Text(s.deletePattern),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${_gridTypeLabel(proj.gridType, s)} • ${proj.width}×${proj.height}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Text(
                                    s.cardBookmarkLine(
                                      proj.isGeneratedPattern,
                                      proj.repeatX,
                                      proj.repeatY,
                                      proj.activeRow + 1,
                                      proj.activeCol + 1,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (!proj.isGeneratedPattern)
                                        ActionChip(
                                          visualDensity: VisualDensity.compact,
                                          avatar: const Icon(Icons.grid_view, size: 16),
                                          label: Text(s.patternChip),
                                          onPressed: () => _createPatternDialog(proj, s),
                                        ),
                                      if (proj.isGeneratedPattern)
                                        ActionChip(
                                          visualDensity: VisualDensity.compact,
                                          avatar: const Icon(Icons.sync, size: 16),
                                          label: Text(s.refreshChip),
                                          onPressed: () => _refreshPattern(proj, s),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _HelpSectionHeader extends StatelessWidget {
  final String title;

  const _HelpSectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _HelpItemRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _HelpItemRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xFFE5E7EB),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF6B7280), width: 0.9),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: const Color(0xFF1F2937)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectThumbnail extends StatelessWidget {
  final PatternProject project;

  const _ProjectThumbnail({required this.project});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.all(8),
      child: Center(
        child: AspectRatio(
          aspectRatio: (project.width / project.height).clamp(0.4, 2.5),
          child: CustomPaint(
            painter: _ThumbnailPainter(project: project),
          ),
        ),
      ),
    );
  }
}

class _ThumbnailPainter extends CustomPainter {
  final PatternProject project;

  _ThumbnailPainter({required this.project});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    if (project.height <= 0 || project.width <= 0 || project.grid.isEmpty) {
      return;
    }

    final cellW = size.width / project.width;
    final cellH = size.height / project.height;
    final paint = Paint();

    for (int r = 0; r < project.height && r < project.grid.length; r++) {
      final row = project.grid[r];
      for (int c = 0; c < project.width && c < row.length; c++) {
        final idx = row[c];
        if (idx >= 0 && idx < project.palette.length) {
          paint.color = project.palette[idx].color;
          canvas.drawRect(
            Rect.fromLTWH(c * cellW, r * cellH, cellW + 0.4, cellH + 0.4),
            paint,
          );
        }
      }
    }

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _ThumbnailPainter oldDelegate) {
    return oldDelegate.project != project;
  }
}