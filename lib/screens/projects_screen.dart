import 'package:flutter/material.dart';
import '../models/grid_type.dart';
import '../models/palette_item.dart';
import '../models/pattern_project.dart';
import '../services/project_storage_service.dart';
import 'editor_screen.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  static const Color _topBarSurface = Color(0xFFD9DDE3);
  static const Color _cardSurface = Color(0xFFE5E7EB);
  static const Color _activeAccent = Color(0xFF1F2937);
  static const Color _activeText = Colors.white;
  static const Color _borderColor = Color(0xFF6B7280);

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

  String _gridTypeLabel(GridType type) {
    switch (type) {
      case GridType.square:
        return 'Čtverce (výšivka)';
      case GridType.knitting:
        return 'Pletení';
      case GridType.peyote:
        return 'Rokajl (peyote)';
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

  Future<void> _createNewProjectDialog() async {
    final titleController = TextEditingController(text: 'Nový vzor');
    final widthController = TextEditingController(text: '30');
    final heightController = TextEditingController(text: '30');
    GridType selectedType = GridType.square;

    final created = await showDialog<PatternProject>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Nový vzor'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Název vzoru'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<GridType>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(labelText: 'Technika mřížky'),
                      items: const [
                        DropdownMenuItem(
                          value: GridType.square,
                          child: Text('Čtverce (výšivka)'),
                        ),
                        DropdownMenuItem(
                          value: GridType.knitting,
                          child: Text('Pletení'),
                        ),
                        DropdownMenuItem(
                          value: GridType.peyote,
                          child: Text('Rokajl (peyote)'),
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
                            decoration: const InputDecoration(labelText: 'Šířka (sloupce)'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: heightController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Výška (řádky)'),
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
                  child: const Text('Zrušit'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _activeAccent,
                    foregroundColor: _activeText,
                  ),
                  onPressed: () {
                    final w =
                        (int.tryParse(widthController.text) ?? 30).clamp(5, 200);
                    final h =
                        (int.tryParse(heightController.text) ?? 30).clamp(5, 200);
                    final name = titleController.text.trim().isEmpty
                        ? 'Nový vzor'
                        : titleController.text.trim();

                    final proj = PatternProject.empty(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      title: name,
                      gridType: selectedType,
                      width: w,
                      height: h,
                      cellAspectRatio:
                          selectedType == GridType.knitting ? 1.35 : 1.0,
                      palette: _defaultPalette,
                    );
                    Navigator.of(ctx).pop(proj);
                  },
                  child: const Text('Vytvořit'),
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

  Future<void> _deleteProject(PatternProject project) async {
    final updated = await _storage.deleteProject(project.id);
    if (mounted) {
      setState(() => _projects = updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _topBarSurface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.black87,
        elevation: 6,
        shadowColor: Colors.black54,
        shape: const Border(
          bottom: BorderSide(color: _borderColor, width: 1.0),
        ),
        title: const Text('Moje vzory'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _activeAccent,
        foregroundColor: _activeText,
        elevation: 6,
        shape: const StadiumBorder(
          side: BorderSide(color: _borderColor, width: 1.0),
        ),
        onPressed: _createNewProjectDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nový vzor'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _activeAccent),
            )
          : _projects.isEmpty
              ? Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: _cardSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _borderColor, width: 1.0),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Zatím tu nejsou žádné uložené vzory.',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _activeAccent,
                            foregroundColor: _activeText,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: _createNewProjectDialog,
                          icon: const Icon(Icons.add),
                          label: const Text('Vytvořit první vzor'),
                        ),
                      ],
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: _projects.length,
                  itemBuilder: (context, index) {
                    final proj = _projects[index];
                    return Card(
                      color: _cardSurface,
                      surfaceTintColor: Colors.transparent,
                      elevation: 4,
                      shadowColor: Colors.black38,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: _borderColor, width: 1.0),
                      ),
                      child: InkWell(
                        onTap: () => _openEditor(proj),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: RepaintBoundary(
                                child: _ProjectThumbnail(project: proj),
                              ),
                            ),
                            Container(
                              decoration: const BoxDecoration(
                                color: _cardSurface,
                                border: Border(
                                  top: BorderSide(
                                    color: _borderColor,
                                    width: 1.0,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          proj.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${_gridTypeLabel(proj.gridType)} • ${proj.width}×${proj.height}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54,
                                          ),
                                        ),
                                        Text(
                                          proj.showBookmark
                                              ? 'Záložka: Ř${proj.activeRow + 1}·S${proj.activeCol + 1}'
                                              : 'Záložka: vypnuta',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Smazat vzor',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                      color: Colors.black87,
                                    ),
                                    onPressed: () => _deleteProject(proj),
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

class _ProjectThumbnail extends StatelessWidget {
  final PatternProject project;

  const _ProjectThumbnail({required this.project});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3F4F6),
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
        ..color = const Color(0xFF6B7280)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _ThumbnailPainter oldDelegate) {
    return oldDelegate.project != project;
  }
}