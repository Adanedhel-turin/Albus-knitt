import 'package:flutter/material.dart';
import '../models/grid_type.dart';
import '../models/palette_item.dart';
import '../models/pattern_project.dart';
import '../widgets/pattern_grid_canvas.dart';
import 'image_import_screen.dart';

class EditorScreen extends StatefulWidget {
  final PatternProject? initialProject;

  const EditorScreen({
    super.key,
    this.initialProject,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  static const int _maxHistoryLength = 40;

  late PatternProject _project;
  final PatternGridController _gridController = PatternGridController();
  final List<PatternProject> _undoStack = [];
  final List<PatternProject> _redoStack = [];

  int _selectedColorIndex = 0;
  GridTool _activeTool = GridTool.draw;
  bool _showSymbols = true;
  double _zoomPercent = 100;
  bool _strokeSnapshotSaved = false;

  static const List<String> _presetSymbols = [
    '●',
    '×',
    '▲',
    '◆',
    '■',
    '★',
    '✚',
    '◈',
    '▼',
    '⬟',
    '❖',
    '◉',
  ];

  static const List<Color> _swatchColors = [
    Color(0xFF1E3A8A),
    Color(0xFF2563EB),
    Color(0xFF0EA5E9),
    Color(0xFF0D9488),
    Color(0xFF059669),
    Color(0xFF65A30D),
    Color(0xFFEAB308),
    Color(0xFFF97316),
    Color(0xFFDC2626),
    Color(0xFF9F1239),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFF78350F),
    Color(0xFFFDE68A),
    Color(0xFF111827),
    Color(0xFFFFFFFF),
  ];

  @override
  void initState() {
    super.initState();
    _project = widget.initialProject ??
        PatternProject.empty(
          id: 'demo-1',
          title: 'První vzor',
          gridType: GridType.square,
          width: 30,
          height: 30,
          palette: const [
            PaletteItem(id: '1', name: 'Tmavě modrá', color: Color(0xFF1E3A8A), symbol: '●'),
            PaletteItem(id: '2', name: 'Korálová', color: Color(0xFFF97316), symbol: '×'),
            PaletteItem(id: '3', name: 'Smaragdová', color: Color(0xFF059669), symbol: '▲'),
            PaletteItem(id: '4', name: 'Zlatá', color: Color(0xFFEAB308), symbol: '◆'),
            PaletteItem(id: '5', name: 'Vínová', color: Color(0xFF9F1239), symbol: '+'),
          ],
        );
  }

  PatternProject _cloneProject(PatternProject source) {
    return source.copyWith(
      grid: [
        for (final row in source.grid) List<int>.from(row),
      ],
      palette: [
        for (final item in source.palette) item.copyWith(),
      ],
    );
  }

  void _recordUndoState() {
    _undoStack.add(_cloneProject(_project));
    if (_undoStack.length > _maxHistoryLength) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  bool get _canUndo => _undoStack.isNotEmpty;
  bool get _canRedo => _redoStack.isNotEmpty;

  void _undo() {
    if (!_canUndo) return;
    final previous = _undoStack.removeLast();
    _redoStack.add(_cloneProject(_project));
    setState(() {
      _project = previous;
      if (_selectedColorIndex >= _project.palette.length) {
        _selectedColorIndex =
            _project.palette.isEmpty ? 0 : _project.palette.length - 1;
      }
    });
  }

  void _redo() {
    if (!_canRedo) return;
    final next = _redoStack.removeLast();
    _undoStack.add(_cloneProject(_project));
    setState(() {
      _project = next;
      if (_selectedColorIndex >= _project.palette.length) {
        _selectedColorIndex =
            _project.palette.isEmpty ? 0 : _project.palette.length - 1;
      }
    });
  }

  void _onCellTapOrDrag(int row, int col) {
    final targetValue = _activeTool == GridTool.erase ? -1 : _selectedColorIndex;
    if (_project.grid[row][col] == targetValue) return;

    if (!_strokeSnapshotSaved) {
      _recordUndoState();
      _strokeSnapshotSaved = true;
    }

    final nextGrid = [
      for (int r = 0; r < _project.height; r++)
        [
          for (int c = 0; c < _project.width; c++)
            (r == row && c == col) ? targetValue : _project.grid[r][c],
        ],
    ];

    setState(() {
      _project = _project.copyWith(grid: nextGrid);
    });
  }

  void _onPickColor(int row, int col) {
    final idx = _project.grid[row][col];
    if (idx >= 0 && idx < _project.palette.length) {
      setState(() {
        _selectedColorIndex = idx;
        _activeTool = GridTool.draw;
      });
    }
  }

  void _onSetBookmark(int row, int col) {
    _recordUndoState();
    setState(() {
      _project = _project.copyWith(
        activeRow: row,
        activeCol: col,
        showBookmark: true,
      );
    });
  }

  void _changeGridType(GridType newType) {
    _recordUndoState();
    setState(() {
      _project = _project.copyWith(
        gridType: newType,
        cellAspectRatio: newType == GridType.knitting ? 1.35 : 1.0,
      );
    });
  }

  void _saveAndClose() {
    Navigator.of(context).pop(_project);
  }

  String _nextFreeSymbol() {
    final used = _project.palette.map((e) => e.symbol).toSet();
    for (final s in _presetSymbols) {
      if (!used.contains(s)) return s;
    }
    return '${_project.palette.length + 1}';
  }

  Future<void> _openPaletteItemDialog({int? editIndex}) async {
    final isEditing = editIndex != null;
    final existing = isEditing ? _project.palette[editIndex] : null;

    final nameController = TextEditingController(
      text: existing?.name ?? 'Barva ${_project.palette.length + 1}',
    );
    final symbolController = TextEditingController(
      text: existing?.symbol ?? _nextFreeSymbol(),
    );
    Color selectedColor = existing?.color ??
        _swatchColors[_project.palette.length % _swatchColors.length];

    final result = await showDialog<_PaletteDialogResult>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final rVal = (selectedColor.r * 255).round().clamp(0, 255);
            final gVal = (selectedColor.g * 255).round().clamp(0, 255);
            final bVal = (selectedColor.b * 255).round().clamp(0, 255);
            final isDark =
                ThemeData.estimateBrightnessForColor(selectedColor) ==
                    Brightness.dark;

            return AlertDialog(
              title: Text(isEditing ? 'Upravit barvu v paletě' : 'Nová barva do palety'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 340,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: selectedColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.black38, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            symbolController.text.trim().isEmpty
                                ? '?'
                                : symbolController.text.trim(),
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black87,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Název barvy / příze / korálků',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: symbolController,
                        maxLength: 2,
                        decoration: const InputDecoration(
                          labelText: 'Symbol (1–2 znaky)',
                          counterText: '',
                        ),
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 8),
                      const Text('Rychlé symboly:'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _presetSymbols.map((sym) {
                          final active = symbolController.text.trim() == sym;
                          return ChoiceChip(
                            label: Text(sym),
                            selected: active,
                            onSelected: (_) {
                              setDialogState(() {
                                symbolController.text = sym;
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      const Text('Vzorník barev:'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _swatchColors.map((c) {
                          final isPicked = c.toARGB32() == selectedColor.toARGB32();
                          return GestureDetector(
                            onTap: () => setDialogState(() => selectedColor = c),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isPicked ? Colors.black : Colors.black26,
                                  width: isPicked ? 3 : 1,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      Text('Červená (R): $rVal'),
                      Slider(
                        min: 0,
                        max: 255,
                        value: rVal.toDouble(),
                        onChanged: (v) => setDialogState(() {
                          selectedColor = Color.fromARGB(255, v.round(), gVal, bVal);
                        }),
                      ),
                      Text('Zelená (G): $gVal'),
                      Slider(
                        min: 0,
                        max: 255,
                        value: gVal.toDouble(),
                        onChanged: (v) => setDialogState(() {
                          selectedColor = Color.fromARGB(255, rVal, v.round(), bVal);
                        }),
                      ),
                      Text('Modrá (B): $bVal'),
                      Slider(
                        min: 0,
                        max: 255,
                        value: bVal.toDouble(),
                        onChanged: (v) => setDialogState(() {
                          selectedColor = Color.fromARGB(255, rVal, gVal, v.round());
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                if (isEditing && _project.palette.length > 1)
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(
                      const _PaletteDialogResult.delete(),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(ctx).colorScheme.error,
                    ),
                    child: const Text('Smazat'),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Zrušit'),
                ),
                FilledButton(
                  onPressed: () {
                    final title = nameController.text.trim().isEmpty
                        ? 'Barva'
                        : nameController.text.trim();
                    final sym = symbolController.text.trim();
                    final item = PaletteItem(
                      id: existing?.id ??
                          DateTime.now().microsecondsSinceEpoch.toString(),
                      name: title,
                      color: selectedColor,
                      symbol: sym,
                    );
                    Navigator.of(ctx).pop(_PaletteDialogResult.save(item));
                  },
                  child: const Text('Uložit'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;

    if (result.delete) {
      if (editIndex == null || _project.palette.length <= 1) return;
      _recordUndoState();
      final nextPalette = List<PaletteItem>.from(_project.palette)
        ..removeAt(editIndex);

      final nextGrid = [
        for (final row in _project.grid)
          [
            for (final cell in row)
              cell == editIndex
                  ? -1
                  : (cell > editIndex ? cell - 1 : cell),
          ],
      ];

      setState(() {
        _project = _project.copyWith(
          palette: nextPalette,
          grid: nextGrid,
        );
        if (_selectedColorIndex >= nextPalette.length) {
          _selectedColorIndex = nextPalette.length - 1;
        }
      });
      return;
    }

    final savedItem = result.item;
    if (savedItem == null) return;

    _recordUndoState();
    final nextPalette = List<PaletteItem>.from(_project.palette);
    if (isEditing) {
      nextPalette[editIndex] = savedItem;
      setState(() {
        _project = _project.copyWith(palette: nextPalette);
      });
    } else {
      nextPalette.add(savedItem);
      setState(() {
        _project = _project.copyWith(palette: nextPalette);
        _selectedColorIndex = nextPalette.length - 1;
        _activeTool = GridTool.draw;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_project);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_project.title),
          actions: [
            DropdownButton<GridType>(
              value: _project.gridType,
              underline: const SizedBox.shrink(),
              onChanged: (value) {
                if (value != null) _changeGridType(value);
              },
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
            ),
            IconButton(
              tooltip: 'Převést fotku na vzor',
              icon: const Icon(Icons.photo_library),
              onPressed: () async {
                final imported = await Navigator.of(context).push<PatternProject>(
                  MaterialPageRoute(
                    builder: (_) => ImageImportScreen(initialProject: _project),
                  ),
                );
                if (imported != null && mounted) {
                  _recordUndoState();
                  setState(() {
                    _project = imported;
                    _selectedColorIndex = 0;
                  });
                }
              },
            ),
            IconButton(
              tooltip: 'Symboly v buňkách',
              icon: Icon(_showSymbols ? Icons.abc : Icons.grid_off),
              onPressed: () => setState(() => _showSymbols = !_showSymbols),
            ),
            IconButton(
              tooltip: 'Uložit vzor',
              icon: const Icon(Icons.save),
              onPressed: _saveAndClose,
            ),
          ],
        ),
        body: Column(
          children: [
            // Horní lišta nástrojů + Undo/Redo + zoom
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Tužka'),
                    avatar: const Icon(Icons.brush, size: 18),
                    selected: _activeTool == GridTool.draw,
                    onSelected: (_) => setState(() => _activeTool = GridTool.draw),
                  ),
                  ChoiceChip(
                    label: const Text('Guma'),
                    avatar: const Icon(Icons.auto_fix_normal, size: 18),
                    selected: _activeTool == GridTool.erase,
                    onSelected: (_) => setState(() => _activeTool = GridTool.erase),
                  ),
                  ChoiceChip(
                    label: const Text('Kapátko'),
                    avatar: const Icon(Icons.colorize, size: 18),
                    selected: _activeTool == GridTool.picker,
                    onSelected: (_) => setState(() => _activeTool = GridTool.picker),
                  ),
                  ChoiceChip(
                    label: const Text('Záložka'),
                    avatar: const Icon(Icons.bookmark, size: 18),
                    selected: _activeTool == GridTool.bookmark,
                    onSelected: (_) =>
                        setState(() => _activeTool = GridTool.bookmark),
                  ),
                  IconButton(
                    tooltip: 'Zpět (Undo)',
                    icon: const Icon(Icons.undo),
                    onPressed: _canUndo ? _undo : null,
                  ),
                  IconButton(
                    tooltip: 'Znovu (Redo)',
                    icon: const Icon(Icons.redo),
                    onPressed: _canRedo ? _redo : null,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Oddálit',
                    icon: const Icon(Icons.zoom_out),
                    onPressed: () => _gridController.zoomBy(0.8),
                  ),
                  Text('${_zoomPercent.round()} %'),
                  IconButton(
                    tooltip: 'Přiblížit',
                    icon: const Icon(Icons.zoom_in),
                    onPressed: () => _gridController.zoomBy(1.25),
                  ),
                  IconButton(
                    tooltip: 'Resetovat přiblížení (100 %)',
                    icon: const Icon(Icons.center_focus_strong),
                    onPressed: () => _gridController.resetZoom(),
                  ),
                  Text(
                    'Řádek ${_project.activeRow + 1}, Sloupec ${_project.activeCol + 1}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Samotná mřížka se scrollbary
            Expanded(
              child: Listener(
                onPointerDown: (_) => _strokeSnapshotSaved = false,
                onPointerUp: (_) => _strokeSnapshotSaved = false,
                onPointerCancel: (_) => _strokeSnapshotSaved = false,
                child: PatternGridCanvas(
                  project: _project,
                  selectedColorIndex: _selectedColorIndex,
                  activeTool: _activeTool,
                  showSymbols: _showSymbols,
                  controller: _gridController,
                  onZoomChanged: (zoom) {
                    setState(() => _zoomPercent = zoom * 100);
                  },
                  onCellTapOrDrag: _onCellTapOrDrag,
                  onPickColor: _onPickColor,
                  onSetBookmark: _onSetBookmark,
                ),
              ),
            ),
            const Divider(height: 1),
            // Spodní paleta barev a symbolů + přidání/úprava
            SizedBox(
              height: 76,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                scrollDirection: Axis.horizontal,
                itemCount: _project.palette.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  if (index == _project.palette.length) {
                    return Tooltip(
                      message: 'Přidat barvu a symbol',
                      child: InkWell(
                        onTap: () => _openPaletteItemDialog(),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.black38, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.add),
                        ),
                      ),
                    );
                  }

                  final item = _project.palette[index];
                  final isSelected =
                      _activeTool == GridTool.draw && _selectedColorIndex == index;
                  final isDark =
                      ThemeData.estimateBrightnessForColor(item.color) ==
                          Brightness.dark;

                  return Tooltip(
                    message: '${item.name} (dlouhý stisk: upravit)',
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedColorIndex = index;
                          _activeTool = GridTool.draw;
                        });
                      },
                      onLongPress: () => _openPaletteItemDialog(editIndex: index),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: item.color,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? Colors.black : Colors.black26,
                            width: isSelected ? 3 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          item.symbol,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteDialogResult {
  final PaletteItem? item;
  final bool delete;

  const _PaletteDialogResult.save(this.item) : delete = false;
  const _PaletteDialogResult.delete()
      : item = null,
        delete = true;
}