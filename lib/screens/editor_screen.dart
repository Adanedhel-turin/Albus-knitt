import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/grid_type.dart';
import '../models/palette_item.dart';
import '../models/pattern_project.dart';
import '../services/pdf_pattern_export_service.dart';
import '../widgets/pattern_grid_canvas.dart';
import 'image_import_screen.dart';

enum _GridResizeMode {
  resample,
  cropOrExpand,
}

enum _ResizeAnchor {
  center('center'),
  topLeft('topLeft'),
  topCenter('topCenter'),
  bottomLeft('bottomLeft'),
  bottomRight('bottomRight'),
  leftCenter('leftCenter'),
  rightCenter('rightCenter');

  final String key;
  const _ResizeAnchor(this.key);
}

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
  final ScrollController _toolsScrollController = ScrollController();
  final ScrollController _paletteScrollController = ScrollController();
  final List<PatternProject> _undoStack = [];
  final List<PatternProject> _redoStack = [];

  int _selectedColorIndex = 0;
  GridTool _activeTool = GridTool.view;
  ShapeKind _activeShape = ShapeKind.rectangle;
  int _polygonSides = 5;
  bool _showSymbols = true;
  double _zoomPercent = 100;
  bool _strokeSnapshotSaved = false;
  Set<(int, int)> _selectedCells = {};
  Set<(int, int)> _shapePreviewCells = {};

  bool _isToolsExpanded = false;
  bool _isZoomExpanded = false;
  bool _isShapeMenuExpanded = false;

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

  static const Color _topBarSurface = Color(0xFFD9DDE3);
  static const Color _islandSurface = Color(0xFFE5E7EB);
  static const Color _islandActiveAccent = Color(0xFF1F2937);
  static const Color _islandActiveText = Colors.white;
  static const Color _islandBorder = Color(0xFF6B7280);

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
            PaletteItem(
              id: '1',
              name: 'Tmavě modrá',
              color: Color(0xFF1E3A8A),
              symbol: '●',
            ),
            PaletteItem(
              id: '2',
              name: 'Korálová',
              color: Color(0xFFF97316),
              symbol: '×',
            ),
            PaletteItem(
              id: '3',
              name: 'Smaragdová',
              color: Color(0xFF059669),
              symbol: '▲',
            ),
            PaletteItem(
              id: '4',
              name: 'Zlatá',
              color: Color(0xFFEAB308),
              symbol: '◆',
            ),
            PaletteItem(
              id: '5',
              name: 'Vínová',
              color: Color(0xFF9F1239),
              symbol: '+',
            ),
          ],
        );
  }

  @override
  void dispose() {
    _toolsScrollController.dispose();
    _paletteScrollController.dispose();
    super.dispose();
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

  Widget _buildShapeIcon(
    ShapeKind shape, {
    required double size,
    required Color color,
  }) {
    switch (shape) {
      case ShapeKind.rectangle:
        return Icon(Icons.crop_square, size: size, color: color);
      case ShapeKind.circle:
        return Icon(Icons.radio_button_unchecked, size: size, color: color);
      case ShapeKind.ellipse:
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Transform.scale(
              scaleX: 1.32,
              scaleY: 0.76,
              child: Icon(
                Icons.circle_outlined,
                size: size,
                color: color,
              ),
            ),
          ),
        );
      case ShapeKind.triangle:
        return Icon(Icons.change_history, size: size, color: color);
      case ShapeKind.polygon:
        return Icon(Icons.pentagon_outlined, size: size, color: color);
    }
  }

  String _labelForShape(ShapeKind shape, AppStrings s) {
    switch (shape) {
      case ShapeKind.rectangle:
        return s.shapeRectangle;
      case ShapeKind.circle:
        return s.shapeCircle;
      case ShapeKind.ellipse:
        return s.shapeEllipse;
      case ShapeKind.triangle:
        return s.shapeTriangle;
      case ShapeKind.polygon:
        return s.shapePolygon(_polygonSides);
    }
  }

  IconData _iconForTool(GridTool tool) {
    switch (tool) {
      case GridTool.view:
        return Icons.pan_tool;
      case GridTool.draw:
        return Icons.brush;
      case GridTool.erase:
        return Icons.auto_fix_normal;
      case GridTool.picker:
        return Icons.colorize;
      case GridTool.wand:
        return Icons.auto_awesome;
      case GridTool.fill:
        return Icons.format_color_fill;
      case GridTool.bookmark:
        return Icons.bookmark;
      case GridTool.shape:
        return Icons.pentagon_outlined;
    }
  }

  String _labelForTool(GridTool tool, AppStrings s) {
    switch (tool) {
      case GridTool.view:
        return s.toolPan;
      case GridTool.draw:
        return s.toolDraw;
      case GridTool.erase:
        return s.toolErase;
      case GridTool.picker:
        return s.toolPicker;
      case GridTool.wand:
        return s.toolWand;
      case GridTool.fill:
        return s.toolBucket;
      case GridTool.bookmark:
        return s.toolBookmark;
      case GridTool.shape:
        return s.toolShape;
    }
  }

  void _collapseFloatingMenus() {
    if (_isToolsExpanded || _isZoomExpanded || _isShapeMenuExpanded) {
      setState(() {
        _isToolsExpanded = false;
        _isZoomExpanded = false;
        _isShapeMenuExpanded = false;
      });
    }
  }

  PatternProject _cloneProject(PatternProject source) {
    return source.copyWith(
      grid: [
        for (final row in source.grid) List<int>.from(row),
      ],
      palette: [
        for (final item in source.palette) item.copyWith(),
      ],
      completedRows: List<int>.from(source.completedRows),
      completedCols: List<int>.from(source.completedCols),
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
      _selectedCells = {};
      _shapePreviewCells = {};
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
      _selectedCells = {};
      _shapePreviewCells = {};
      if (_selectedColorIndex >= _project.palette.length) {
        _selectedColorIndex =
            _project.palette.isEmpty ? 0 : _project.palette.length - 1;
      }
    });
  }

  void _clearSelection() {
    if (_selectedCells.isEmpty) return;
    setState(() {
      _selectedCells = {};
    });
  }

  void _eraseSelectedCells() {
    if (_selectedCells.isEmpty) return;
    bool anyChanged = false;

    final nextGrid = [
      for (int r = 0; r < _project.height; r++)
        [
          for (int c = 0; c < _project.width; c++)
            if (_selectedCells.contains((r, c)) &&
                _project.grid[r][c] != -1) ...[
              (() {
                anyChanged = true;
                return -1;
              })(),
            ] else
              _project.grid[r][c],
        ],
    ];

    setState(() {
      if (anyChanged) {
        _recordUndoState();
        _project = _project.copyWith(grid: nextGrid);
      }
      _selectedCells = {};
    });
  }

  void _toggleCompletedRow(int row) {
    _recordUndoState();
    final nextRows = List<int>.from(_project.completedRows);
    if (nextRows.contains(row)) {
      nextRows.remove(row);
    } else {
      nextRows.add(row);
    }
    setState(() {
      _project = _project.copyWith(completedRows: nextRows);
    });
  }

  void _toggleCompletedCol(int col) {
    _recordUndoState();
    final nextCols = List<int>.from(_project.completedCols);
    if (nextCols.contains(col)) {
      nextCols.remove(col);
    } else {
      nextCols.add(col);
    }
    setState(() {
      _project = _project.copyWith(completedCols: nextCols);
    });
  }

  void _onCellTapOrDrag(int row, int col) {
    if (_activeTool == GridTool.view) return;

    if (_activeTool == GridTool.erase && _selectedCells.isNotEmpty) {
      _eraseSelectedCells();
      return;
    }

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

  void _onApplyShape(Set<(int, int)> cells) {
    if (cells.isEmpty || _project.palette.isEmpty) {
      if (_shapePreviewCells.isNotEmpty) {
        setState(() => _shapePreviewCells = {});
      }
      return;
    }

    final targetColor =
        _selectedColorIndex.clamp(0, _project.palette.length - 1);
    bool anyChanged = false;

    final nextGrid = [
      for (int r = 0; r < _project.height; r++)
        [
          for (int c = 0; c < _project.width; c++)
            if (cells.contains((r, c)) &&
                _project.grid[r][c] != targetColor) ...[
              (() {
                anyChanged = true;
                return targetColor;
              })(),
            ] else
              _project.grid[r][c],
        ],
    ];

    setState(() {
      _shapePreviewCells = {};
      if (anyChanged) {
        _recordUndoState();
        _project = _project.copyWith(grid: nextGrid);
      }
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

  void _onWandSelect(int row, int col, AppStrings s) {
    final targetColor = _project.grid[row][col];
    final matches = <(int, int)>{};

    for (int r = 0; r < _project.height; r++) {
      for (int c = 0; c < _project.width; c++) {
        if (_project.grid[r][c] == targetColor) {
          matches.add((r, c));
        }
      }
    }

    setState(() {
      _selectedCells = matches;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(s.wandSelectedSnack(matches.length)),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _onFill(int row, int col) {
    if (_project.palette.isEmpty) return;

    if (_selectedCells.isNotEmpty) {
      final targetColor = _selectedColorIndex;
      bool anyChanged = false;

      final nextGrid = [
        for (int r = 0; r < _project.height; r++)
          [
            for (int c = 0; c < _project.width; c++)
              if (_selectedCells.contains((r, c)) &&
                  _project.grid[r][c] != targetColor) ...[
                (() {
                  anyChanged = true;
                  return targetColor;
                })(),
              ] else
                _project.grid[r][c],
          ],
      ];

      setState(() {
        if (anyChanged) {
          _recordUndoState();
          _project = _project.copyWith(grid: nextGrid);
        }
        _selectedCells = {};
      });
      return;
    }

    final startColor = _project.grid[row][col];
    final targetColor = _selectedColorIndex;
    if (startColor == targetColor) return;

    final nextGrid = [
      for (final r in _project.grid) List<int>.from(r),
    ];
    final visited = List.generate(
      _project.height,
      (_) => List.filled(_project.width, false),
    );
    final queue = Queue<(int, int)>();

    queue.add((row, col));
    visited[row][col] = true;

    const dirs = [
      (-1, 0),
      (1, 0),
      (0, -1),
      (0, 1),
    ];

    while (queue.isNotEmpty) {
      final (r, c) = queue.removeFirst();
      nextGrid[r][c] = targetColor;

      for (final (dr, dc) in dirs) {
        final nr = r + dr;
        final nc = c + dc;
        if (nr >= 0 &&
            nr < _project.height &&
            nc >= 0 &&
            nc < _project.width &&
            !visited[nr][nc] &&
            nextGrid[nr][nc] == startColor) {
          visited[nr][nc] = true;
          queue.add((nr, nc));
        }
      }
    }

    _recordUndoState();
    setState(() {
      _project = _project.copyWith(grid: nextGrid);
    });
  }

  void _onSetBookmark(int row, int col) {
    final isSameSpot = _project.showBookmark &&
        _project.activeRow == row &&
        _project.activeCol == col;

    _recordUndoState();
    setState(() {
      if (isSameSpot) {
        _project = _project.copyWith(showBookmark: false);
      } else {
        _project = _project.copyWith(
          activeRow: row,
          activeCol: col,
          showBookmark: true,
        );
      }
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

  Future<void> _exportToPdf(AppStrings s) async {
    final path = await PdfPatternExportService().exportProjectToPdf(
      _project,
      showSymbols: _showSymbols,
    );
    if (!mounted || path == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(s.pdfSavedSnack(path)),
          duration: const Duration(seconds: 4),
        ),
      );
  }

  String _nextFreeSymbol(List<PaletteItem> palette) {
    final used = palette.map((e) => e.symbol).toSet();
    for (final s in _presetSymbols) {
      if (!used.contains(s)) return s;
    }
    return '${palette.length + 1}';
  }

  double _colorDistanceSq(Color a, Color b) {
    final dr = (a.r - b.r) * 255.0;
    final dg = (a.g - b.g) * 255.0;
    final db = (a.b - b.b) * 255.0;
    return dr * dr + dg * dg + db * db;
  }

  (List<PaletteItem>, Map<int, int>) _adjustPalette(
    int clampedColors,
    AppStrings s,
  ) {
    final usage = _countPaletteUsage();
    var nextPalette = [for (final item in _project.palette) item.copyWith()];
    final indexMap = <int, int>{
      for (int i = 0; i < nextPalette.length; i++) i: i,
    };

    while (nextPalette.length > clampedColors) {
      int removeIdx = nextPalette.length - 1;
      int lowestCount = 1 << 30;
      for (int i = 0; i < nextPalette.length; i++) {
        final cnt = usage[i] ?? 0;
        if (cnt < lowestCount) {
          lowestCount = cnt;
          removeIdx = i;
        }
      }

      int bestTarget = 0;
      double bestDist = double.infinity;
      for (int j = 0; j < nextPalette.length; j++) {
        if (j == removeIdx) continue;
        final d = _colorDistanceSq(
          nextPalette[removeIdx].color,
          nextPalette[j].color,
        );
        if (d < bestDist) {
          bestDist = d;
          bestTarget = j;
        }
      }

      nextPalette.removeAt(removeIdx);

      for (final entry in indexMap.entries.toList()) {
        final mapped = entry.value;
        if (mapped == removeIdx) {
          indexMap[entry.key] =
              bestTarget > removeIdx ? bestTarget - 1 : bestTarget;
        } else if (mapped > removeIdx) {
          indexMap[entry.key] = mapped - 1;
        }
      }
      if (bestTarget > removeIdx) {
        bestTarget -= 1;
      }
      for (final entry in indexMap.entries.toList()) {
        if (entry.value == removeIdx) {
          indexMap[entry.key] = bestTarget;
        }
      }
    }

    while (nextPalette.length < clampedColors) {
      final idx = nextPalette.length;
      final color = _swatchColors[idx % _swatchColors.length];
      final sym = _nextFreeSymbol(nextPalette);
      nextPalette.add(
        PaletteItem(
          id: '${DateTime.now().microsecondsSinceEpoch}_$idx',
          name: s.defaultColorName(idx + 1),
          color: color,
          symbol: sym,
        ),
      );
    }

    return (nextPalette, indexMap);
  }

  void _applyGridAndPaletteAdjustment({
    required int newWidth,
    required int newHeight,
    required int targetColorCount,
    required AppStrings s,
  }) {
    final clampedW = newWidth.clamp(5, 250);
    final clampedH = newHeight.clamp(5, 250);
    final clampedColors = targetColorCount.clamp(1, 32);

    _recordUndoState();

    final (nextPalette, indexMap) = _adjustPalette(clampedColors, s);

    final resizedGrid = List.generate(clampedH, (r) {
      final srcR = ((r + 0.5) * _project.height / clampedH)
          .floor()
          .clamp(0, _project.height - 1);
      return List.generate(clampedW, (c) {
        final srcC = ((c + 0.5) * _project.width / clampedW)
            .floor()
            .clamp(0, _project.width - 1);
        final rawCell = _project.grid[srcR][srcC];
        if (rawCell < 0 || rawCell >= _project.palette.length) {
          return -1;
        }
        final mappedIdx = indexMap[rawCell] ?? 0;
        return mappedIdx.clamp(0, nextPalette.length - 1);
      });
    });

    final filteredRows =
        _project.completedRows.where((r) => r < clampedH).toList();
    final filteredCols =
        _project.completedCols.where((c) => c < clampedW).toList();

    setState(() {
      _project = _project.copyWith(
        width: clampedW,
        height: clampedH,
        palette: nextPalette,
        grid: resizedGrid,
        completedRows: filteredRows,
        completedCols: filteredCols,
        activeRow: _project.activeRow.clamp(0, math.max(0, clampedH - 1)),
        activeCol: _project.activeCol.clamp(0, math.max(0, clampedW - 1)),
      );
      _selectedCells = {};
      _selectedColorIndex =
          _selectedColorIndex.clamp(0, math.max(0, nextPalette.length - 1));
    });
  }

  void _applyCropOrExpandGrid({
    required int newWidth,
    required int newHeight,
    required int targetColorCount,
    required _ResizeAnchor anchor,
    required AppStrings s,
  }) {
    final clampedW = newWidth.clamp(5, 250);
    final clampedH = newHeight.clamp(5, 250);
    final clampedColors = targetColorCount.clamp(1, 32);

    _recordUndoState();

    final (nextPalette, indexMap) = _adjustPalette(clampedColors, s);

    final int dx;
    final int dy;
    switch (anchor) {
      case _ResizeAnchor.topLeft:
        dx = 0;
        dy = 0;
        break;
      case _ResizeAnchor.topCenter:
        dx = ((clampedW - _project.width) / 2).round();
        dy = 0;
        break;
      case _ResizeAnchor.center:
        dx = ((clampedW - _project.width) / 2).round();
        dy = ((clampedH - _project.height) / 2).round();
        break;
      case _ResizeAnchor.bottomLeft:
        dx = 0;
        dy = clampedH - _project.height;
        break;
      case _ResizeAnchor.bottomRight:
        dx = clampedW - _project.width;
        dy = clampedH - _project.height;
        break;
      case _ResizeAnchor.leftCenter:
        dx = 0;
        dy = ((clampedH - _project.height) / 2).round();
        break;
      case _ResizeAnchor.rightCenter:
        dx = clampedW - _project.width;
        dy = ((clampedH - _project.height) / 2).round();
        break;
    }

    final croppedGrid = List.generate(clampedH, (newR) {
      final oldR = newR - dy;
      return List.generate(clampedW, (newC) {
        final oldC = newC - dx;
        if (oldR < 0 ||
            oldR >= _project.height ||
            oldC < 0 ||
            oldC >= _project.width) {
          return -1;
        }
        final rawCell = _project.grid[oldR][oldC];
        if (rawCell < 0 || rawCell >= _project.palette.length) {
          return -1;
        }
        final mappedIdx = indexMap[rawCell] ?? 0;
        return mappedIdx.clamp(0, nextPalette.length - 1);
      });
    });

    final filteredRows = _project.completedRows
        .map((r) => r + dy)
        .where((r) => r >= 0 && r < clampedH)
        .toList();
    final filteredCols = _project.completedCols
        .map((c) => c + dx)
        .where((c) => c >= 0 && c < clampedW)
        .toList();

    setState(() {
      _project = _project.copyWith(
        width: clampedW,
        height: clampedH,
        palette: nextPalette,
        grid: croppedGrid,
        completedRows: filteredRows,
        completedCols: filteredCols,
        activeRow: (_project.activeRow + dy).clamp(0, math.max(0, clampedH - 1)),
        activeCol: (_project.activeCol + dx).clamp(0, math.max(0, clampedW - 1)),
      );
      _selectedCells = {};
      _selectedColorIndex =
          _selectedColorIndex.clamp(0, math.max(0, nextPalette.length - 1));
    });
  }

  Future<void> _openAdjustDialog(AppStrings s) async {
    int widthVal = _project.width;
    int heightVal = _project.height;
    int colorCountVal = _project.palette.length;
    bool keepAspectRatio = true;
    _GridResizeMode mode = _GridResizeMode.cropOrExpand;
    _ResizeAnchor anchor = _ResizeAnchor.center;

    final double ratio =
        _project.width > 0 ? _project.height / _project.width : 1.0;

    final widthCtrl = TextEditingController(text: '$widthVal');
    final heightCtrl = TextEditingController(text: '$heightVal');

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            void onWidthChanged(String v) {
              final parsed = int.tryParse(v.trim());
              if (parsed == null) return;
              widthVal = parsed.clamp(5, 250);
              if (keepAspectRatio) {
                heightVal = (widthVal * ratio).round().clamp(5, 250);
                heightCtrl.text = '$heightVal';
              }
              setDialogState(() {});
            }

            void onHeightChanged(String v) {
              final parsed = int.tryParse(v.trim());
              if (parsed == null) return;
              heightVal = parsed.clamp(5, 250);
              if (keepAspectRatio && ratio > 0) {
                widthVal = (heightVal / ratio).round().clamp(5, 250);
                widthCtrl.text = '$widthVal';
              }
              setDialogState(() {});
            }

            return AlertDialog(
              title: Text(s.adjustDialogTitle),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 360,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SegmentedButton<_GridResizeMode>(
                        segments: [
                          ButtonSegment(
                            value: _GridResizeMode.cropOrExpand,
                            label: Text(s.modeCropExpand),
                          ),
                          ButtonSegment(
                            value: _GridResizeMode.resample,
                            label: Text(s.modeResample),
                          ),
                        ],
                        selected: {mode},
                        onSelectionChanged: (sel) {
                          setDialogState(() => mode = sel.first);
                        },
                      ),
                      const SizedBox(height: 10),
                      Text(
                        mode == _GridResizeMode.cropOrExpand
                            ? s.modeCropExpandDesc
                            : s.modeResampleDesc,
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                      if (mode == _GridResizeMode.cropOrExpand) ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<_ResizeAnchor>(
                          initialValue: anchor,
                          decoration: InputDecoration(
                            labelText: s.anchorLabelTitle,
                          ),
                          items: _ResizeAnchor.values
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a,
                                  child: Text(s.anchorText(a.key)),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() => anchor = val);
                            }
                          },
                        ),
                      ],
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(s.keepAspectRatio),
                        value: keepAspectRatio,
                        onChanged: (checked) {
                          setDialogState(() {
                            keepAspectRatio = checked ?? true;
                            if (keepAspectRatio) {
                              heightVal =
                                  (widthVal * ratio).round().clamp(5, 250);
                              heightCtrl.text = '$heightVal';
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: widthCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: s.gridWidthCols,
                              ),
                              onChanged: onWidthChanged,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: heightCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: s.heightLabel,
                              ),
                              onChanged: onHeightChanged,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(s.paletteCountLabel(colorCountVal)),
                      Slider(
                        min: 1,
                        max: 32,
                        divisions: 31,
                        value: colorCountVal.toDouble(),
                        onChanged: (val) {
                          setDialogState(() {
                            colorCountVal = val.round();
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final w = int.tryParse(widthCtrl.text.trim()) ?? widthVal;
                    final h = int.tryParse(heightCtrl.text.trim()) ?? heightVal;
                    Navigator.of(ctx).pop();
                    if (mode == _GridResizeMode.cropOrExpand) {
                      _applyCropOrExpandGrid(
                        newWidth: w,
                        newHeight: h,
                        targetColorCount: colorCountVal,
                        anchor: anchor,
                        s: s,
                      );
                    } else {
                      _applyGridAndPaletteAdjustment(
                        newWidth: w,
                        newHeight: h,
                        targetColorCount: colorCountVal,
                        s: s,
                      );
                    }
                  },
                  child: Text(s.apply),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Map<int, int> _countPaletteUsage() {
    final counts = <int, int>{};
    for (final row in _project.grid) {
      for (final cell in row) {
        if (cell >= 0 && cell < _project.palette.length) {
          counts[cell] = (counts[cell] ?? 0) + 1;
        }
      }
    }
    return counts;
  }

  int _countEmptyCells() {
    int empty = 0;
    for (final row in _project.grid) {
      for (final cell in row) {
        if (cell < 0 || cell >= _project.palette.length) {
          empty++;
        }
      }
    }
    return empty;
  }

  void _deletePaletteIndex(int removeIndex) {
    if (_project.palette.length <= 1) return;
    _recordUndoState();
    final nextPalette = List<PaletteItem>.from(_project.palette)
      ..removeAt(removeIndex);

    final nextGrid = [
      for (final row in _project.grid)
        [
          for (final cell in row)
            cell == removeIndex
                ? -1
                : (cell > removeIndex ? cell - 1 : cell),
        ],
    ];

    setState(() {
      _project = _project.copyWith(
        palette: nextPalette,
        grid: nextGrid,
      );
      _selectedCells = {};
      if (_selectedColorIndex >= nextPalette.length) {
        _selectedColorIndex = nextPalette.length - 1;
      }
    });
  }

  Future<void> _openPaletteItemDialog(AppStrings s, {int? editIndex}) async {
    final isEditing = editIndex != null;
    final existing = isEditing ? _project.palette[editIndex] : null;

    final nameController = TextEditingController(
      text: existing?.name ?? s.defaultColorName(_project.palette.length + 1),
    );
    final codeController = TextEditingController(
      text: existing?.materialCode ?? '',
    );
    final noteController = TextEditingController(
      text: existing?.note ?? '',
    );
    final symbolController = TextEditingController(
      text: existing?.symbol ?? _nextFreeSymbol(_project.palette),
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
            final hexCode =
                '#${rVal.toRadixString(16).padLeft(2, '0').toUpperCase()}'
                '${gVal.toRadixString(16).padLeft(2, '0').toUpperCase()}'
                '${bVal.toRadixString(16).padLeft(2, '0').toUpperCase()}';
            final isDark =
                ThemeData.estimateBrightnessForColor(selectedColor) ==
                    Brightness.dark;

            return AlertDialog(
              title: Text(
                isEditing ? s.editColorDialogTitle : s.newColorDialogTitle,
              ),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: selectedColor,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.black38, width: 1.5),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              symbolController.text.trim().isEmpty
                                  ? '?'
                                  : symbolController.text.trim(),
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hexCode,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                'R: $rVal  G: $gVal  B: $bVal',
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: nameController,
                              decoration: InputDecoration(
                                labelText: s.colorNameFieldLabel,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: codeController,
                              decoration: InputDecoration(
                                labelText: s.materialCodeFieldLabel,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: noteController,
                              decoration: InputDecoration(
                                labelText: s.noteFieldLabel,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: symbolController,
                              maxLength: 2,
                              decoration: InputDecoration(
                                labelText: s.symbolFieldLabel,
                                counterText: '',
                              ),
                              onChanged: (_) => setDialogState(() {}),
                            ),
                            const SizedBox(height: 8),
                            Text(s.quickSymbolsLabel),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _presetSymbols.map((sym) {
                                final active =
                                    symbolController.text.trim() == sym;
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
                            Text(s.colorSwatchesLabel),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _swatchColors.map((c) {
                                final isPicked =
                                    c.toARGB32() == selectedColor.toARGB32();
                                return GestureDetector(
                                  onTap: () =>
                                      setDialogState(() => selectedColor = c),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: c,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isPicked
                                            ? Colors.black
                                            : Colors.black26,
                                        width: isPicked ? 3 : 1,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                            Text(s.redSliderLabel(rVal)),
                            Slider(
                              min: 0,
                              max: 255,
                              value: rVal.toDouble(),
                              onChanged: (v) => setDialogState(() {
                                selectedColor =
                                    Color.fromARGB(255, v.round(), gVal, bVal);
                              }),
                            ),
                            Text(s.greenSliderLabel(gVal)),
                            Slider(
                              min: 0,
                              max: 255,
                              value: gVal.toDouble(),
                              onChanged: (v) => setDialogState(() {
                                selectedColor =
                                    Color.fromARGB(255, rVal, v.round(), bVal);
                              }),
                            ),
                            Text(s.blueSliderLabel(bVal)),
                            Slider(
                              min: 0,
                              max: 255,
                              value: bVal.toDouble(),
                              onChanged: (v) => setDialogState(() {
                                selectedColor =
                                    Color.fromARGB(255, rVal, gVal, v.round());
                              }),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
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
                    child: Text(s.delete),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final title = nameController.text.trim().isEmpty
                        ? s.fallbackColorName
                        : nameController.text.trim();
                    final sym = symbolController.text.trim();
                    final item = PaletteItem(
                      id: existing?.id ??
                          DateTime.now().microsecondsSinceEpoch.toString(),
                      name: title,
                      color: selectedColor,
                      symbol: sym,
                      materialCode: codeController.text.trim(),
                      note: noteController.text.trim(),
                    );
                    Navigator.of(ctx).pop(_PaletteDialogResult.save(item));
                  },
                  child: Text(s.save),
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
      _deletePaletteIndex(editIndex);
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

  Future<void> _openMaterialsSheet(AppStrings s) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final usage = _countPaletteUsage();
            final emptyCount = _countEmptyCells();
            final totalCells = _project.width * _project.height;
            final filledCells = totalCells - emptyCount;

            return SafeArea(
              child: DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.72,
                minChildSize: 0.45,
                maxChildSize: 0.92,
                builder: (ctx, scrollController) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.materialsTitle,
                                    style: Theme.of(ctx).textTheme.titleLarge,
                                  ),
                                  Text(
                                    s.materialsSummary(
                                      filledCells,
                                      totalCells,
                                      emptyCount,
                                    ),
                                    style: Theme.of(ctx).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: () async {
                                Navigator.of(ctx).pop();
                                await _openPaletteItemDialog(s);
                              },
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(s.add),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.separated(
                            controller: scrollController,
                            itemCount: _project.palette.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (ctx, index) {
                              final item = _project.palette[index];
                              final count = usage[index] ?? 0;
                              final pct = filledCells > 0
                                  ? (count * 100 / filledCells)
                                  : 0.0;
                              final isDark =
                                  ThemeData.estimateBrightnessForColor(
                                          item.color) ==
                                      Brightness.dark;

                              final details = <String>[
                                if (item.materialCode.isNotEmpty)
                                  s.codePrefix(item.materialCode),
                                if (item.note.isNotEmpty) item.note,
                              ].join(' • ');

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                  horizontal: 4,
                                ),
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: item.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _selectedColorIndex == index
                                          ? Colors.black
                                          : Colors.black26,
                                      width:
                                          _selectedColorIndex == index ? 2.5 : 1,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    item.symbol,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.cellCountWithPct(
                                        count,
                                        pct.toStringAsFixed(1),
                                      ),
                                    ),
                                    if (details.isNotEmpty)
                                      Text(
                                        details,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(ctx).textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                                trailing: Wrap(
                                  spacing: 4,
                                  children: [
                                    IconButton(
                                      tooltip: s.pickColorTooltip,
                                      icon: const Icon(Icons.brush),
                                      onPressed: () {
                                        setState(() {
                                          _selectedColorIndex = index;
                                          _activeTool = GridTool.draw;
                                        });
                                        Navigator.of(ctx).pop();
                                      },
                                    ),
                                    IconButton(
                                      tooltip: s.editMaterialTooltip,
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () async {
                                        Navigator.of(ctx).pop();
                                        await _openPaletteItemDialog(
                                          s,
                                          editIndex: index,
                                        );
                                      },
                                    ),
                                    if (_project.palette.length > 1)
                                      IconButton(
                                        tooltip: s.deleteFromPaletteTooltip,
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () {
                                          _deletePaletteIndex(index);
                                          setSheetState(() {});
                                        },
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildShapeToolButton(AppStrings s) {
    final isShapeActive = _activeTool == GridTool.shape;
    const menuOrder = [
      ShapeKind.polygon,
      ShapeKind.circle,
      ShapeKind.ellipse,
      ShapeKind.triangle,
      ShapeKind.rectangle,
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (_isShapeMenuExpanded) ...[
          Material(
            elevation: 6,
            shadowColor: Colors.black54,
            clipBehavior: Clip.antiAlias,
            color: _islandSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: _islandBorder, width: 1.0),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final shape in menuOrder)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Tooltip(
                        message: _labelForShape(shape, s),
                        child: Material(
                          color: _activeShape == shape
                              ? _islandActiveAccent
                              : Colors.white70,
                          shape: CircleBorder(
                            side: BorderSide(
                              color: _activeShape == shape
                                  ? _islandActiveAccent
                                  : Colors.black38,
                              width: 1.0,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              setState(() {
                                _activeShape = shape;
                                _activeTool = GridTool.shape;
                                _isToolsExpanded = false;
                                _isZoomExpanded = false;
                                if (shape != ShapeKind.polygon) {
                                  _isShapeMenuExpanded = false;
                                }
                              });
                            },
                            child: SizedBox(
                              width: 34,
                              height: 34,
                              child: _buildShapeIcon(
                                shape,
                                size: 18,
                                color: _activeShape == shape
                                    ? _islandActiveText
                                    : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_activeShape == ShapeKind.polygon) ...[
                    const Divider(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() {
                            _polygonSides = (_polygonSides - 1).clamp(3, 12);
                          }),
                          child: const Padding(
                            padding: EdgeInsets.all(3),
                            child: Icon(
                              Icons.remove,
                              size: 14,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Text(
                          '$_polygonSides',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() {
                            _polygonSides = (_polygonSides + 1).clamp(3, 12);
                          }),
                          child: const Padding(
                            padding: EdgeInsets.all(3),
                            child: Icon(
                              Icons.add,
                              size: 14,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
        ],
        Material(
          elevation: 6,
          shadowColor: Colors.black54,
          clipBehavior: Clip.antiAlias,
          shape: CircleBorder(
            side: BorderSide(
              color: isShapeActive ? _islandActiveAccent : _islandBorder,
              width: 1.1,
            ),
          ),
          color: isShapeActive ? _islandActiveAccent : _islandSurface,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              setState(() {
                _isToolsExpanded = false;
                _isZoomExpanded = false;
                if (!isShapeActive) {
                  _activeTool = GridTool.shape;
                  _isShapeMenuExpanded = false;
                } else {
                  _isShapeMenuExpanded = !_isShapeMenuExpanded;
                }
              });
            },
            child: SizedBox(
              width: 40,
              height: 40,
              child: _buildShapeIcon(
                _activeShape,
                size: 19,
                color: isShapeActive ? _islandActiveText : Colors.black87,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopLeftMiniIsland(BuildContext context, AppStrings s) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          elevation: 6,
          shadowColor: Colors.black54,
          clipBehavior: Clip.antiAlias,
          color: _islandSurface,
          shape: const StadiumBorder(
            side: BorderSide(color: _islandBorder, width: 1.0),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  padding: EdgeInsets.zero,
                  tooltip: s.undoTooltip,
                  icon: const Icon(Icons.undo, size: 18, color: Colors.black87),
                  onPressed: _canUndo ? _undo : null,
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  padding: EdgeInsets.zero,
                  tooltip: s.redoTooltip,
                  icon: const Icon(Icons.redo, size: 18, color: Colors.black87),
                  onPressed: _canRedo ? _redo : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        Material(
          elevation: 6,
          shadowColor: Colors.black54,
          clipBehavior: Clip.antiAlias,
          color: _islandSurface,
          shape: const StadiumBorder(
            side: BorderSide(color: _islandBorder, width: 1.0),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Text(
              s.coordsBadge(
                _project.activeRow + 1,
                _project.activeCol + 1,
                _project.width,
                _project.height,
              ),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingToolsStack(BuildContext context, AppStrings s) {
    const tools = [
      GridTool.view,
      GridTool.draw,
      GridTool.erase,
      GridTool.picker,
      GridTool.wand,
      GridTool.fill,
    ];

    final isBookmarkActive = _activeTool == GridTool.bookmark;
    final isShapeActive = _activeTool == GridTool.shape;
    final currentMainTool =
        (isBookmarkActive || isShapeActive) ? GridTool.view : _activeTool;
    final maxExpandedWidth =
        math.max(140.0, MediaQuery.of(context).size.width - 104);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_selectedCells.isNotEmpty) ...[
          Material(
            elevation: 6,
            shadowColor: Colors.black54,
            clipBehavior: Clip.antiAlias,
            color: _islandSurface,
            shape: const StadiumBorder(
              side: BorderSide(color: _islandBorder, width: 1.0),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.selectionLabel(_selectedCells.length),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.black87,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: _eraseSelectedCells,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.delete_sweep,
                            size: 15,
                            color: Colors.black87,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            s.delete,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: _clearSelection,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.deselect,
                            size: 15,
                            color: Colors.black87,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            s.clear,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
        ],
        _buildShapeToolButton(s),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Material(
              elevation: 6,
              shadowColor: Colors.black54,
              clipBehavior: Clip.antiAlias,
              shape: CircleBorder(
                side: BorderSide(
                  color: isBookmarkActive ? _islandActiveAccent : _islandBorder,
                  width: 1.1,
                ),
              ),
              color: isBookmarkActive ? _islandActiveAccent : _islandSurface,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  setState(() {
                    _activeTool =
                        isBookmarkActive ? GridTool.view : GridTool.bookmark;
                    _isToolsExpanded = false;
                    _isZoomExpanded = false;
                    _isShapeMenuExpanded = false;
                  });
                },
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.bookmark,
                    size: 19,
                    color:
                        isBookmarkActive ? _islandActiveText : Colors.black87,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Material(
              elevation: 6,
              shadowColor: Colors.black54,
              clipBehavior: Clip.antiAlias,
              color: _islandSurface,
              shape: const StadiumBorder(
                side: BorderSide(color: _islandBorder, width: 1.0),
              ),
              child: _isToolsExpanded
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxExpandedWidth),
                        child: SizedBox(
                          height: 40,
                          child: ScrollConfiguration(
                            behavior: const _MouseDraggableScrollBehavior(),
                            child: _HorizontalScrollFade(
                              controller: _toolsScrollController,
                              child: SingleChildScrollView(
                                controller: _toolsScrollController,
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final t in tools) ...[
                                      ChoiceChip(
                                        visualDensity: VisualDensity.compact,
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        shape: const StadiumBorder(),
                                        backgroundColor: Colors.white70,
                                        selectedColor: _islandActiveAccent,
                                        labelStyle: TextStyle(
                                          fontSize: 12,
                                          color: _activeTool == t
                                              ? _islandActiveText
                                              : Colors.black87,
                                        ),
                                        iconTheme: IconThemeData(
                                          size: 15,
                                          color: _activeTool == t
                                              ? _islandActiveText
                                              : Colors.black87,
                                        ),
                                        label: Text(_labelForTool(t, s)),
                                        avatar: Icon(_iconForTool(t), size: 15),
                                        selected: _activeTool == t,
                                        onSelected: (_) {
                                          setState(() {
                                            _activeTool = t;
                                            _isToolsExpanded = false;
                                            _isShapeMenuExpanded = false;
                                          });
                                        },
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () {
                        setState(() {
                          _isToolsExpanded = true;
                          _isZoomExpanded = false;
                          _isShapeMenuExpanded = false;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          color: (!isBookmarkActive && !isShapeActive)
                              ? _islandActiveAccent
                              : _islandSurface,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _iconForTool(currentMainTool),
                              size: 18,
                              color: (!isBookmarkActive && !isShapeActive)
                                  ? _islandActiveText
                                  : Colors.black87,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _labelForTool(currentMainTool, s),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: (!isBookmarkActive && !isShapeActive)
                                    ? _islandActiveText
                                    : Colors.black87,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_left,
                              size: 17,
                              color: (!isBookmarkActive && !isShapeActive)
                                  ? _islandActiveText
                                  : Colors.black87,
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFloatingZoomControl(BuildContext context, AppStrings s) {
    return Material(
      elevation: 6,
      shadowColor: Colors.black54,
      clipBehavior: Clip.antiAlias,
      color: _islandSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: _islandBorder, width: 1.0),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: _isZoomExpanded
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints(minWidth: 34, minHeight: 34),
                      padding: EdgeInsets.zero,
                      tooltip: s.zoomInTooltip,
                      icon: const Icon(
                        Icons.zoom_in,
                        size: 19,
                        color: Colors.black87,
                      ),
                      onPressed: () => _gridController.zoomBy(1.25),
                    ),
                    Text(
                      '${_zoomPercent.round()} %',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.black87,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints(minWidth: 34, minHeight: 34),
                      padding: EdgeInsets.zero,
                      tooltip: s.zoomOutTooltip,
                      icon: const Icon(
                        Icons.zoom_out,
                        size: 19,
                        color: Colors.black87,
                      ),
                      onPressed: () => _gridController.zoomBy(0.8),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints(minWidth: 34, minHeight: 34),
                      padding: EdgeInsets.zero,
                      tooltip: s.zoomResetTooltip,
                      icon: const Icon(
                        Icons.center_focus_strong,
                        size: 19,
                        color: Colors.black87,
                      ),
                      onPressed: () => _gridController.resetZoom(),
                    ),
                  ],
                ),
              )
            : InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  setState(() {
                    _isZoomExpanded = true;
                    _isToolsExpanded = false;
                    _isShapeMenuExpanded = false;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.search, size: 17, color: Colors.black87),
                      const SizedBox(width: 4),
                      Text(
                        '${_zoomPercent.round()} %',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildFloatingColorIsland(
    BuildContext context,
    bool isColorToolActive,
    AppStrings s,
  ) {
    return Material(
      elevation: 6,
      shadowColor: Colors.black54,
      clipBehavior: Clip.antiAlias,
      color: _islandSurface,
      shape: const StadiumBorder(
        side: BorderSide(color: _islandBorder, width: 1.0),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: 54,
          child: ScrollConfiguration(
            behavior: const _MouseDraggableScrollBehavior(),
            child: _HorizontalScrollFade(
              controller: _paletteScrollController,
              child: ListView.separated(
                controller: _paletteScrollController,
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                scrollDirection: Axis.horizontal,
                itemCount: _project.palette.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == _project.palette.length) {
                    return Tooltip(
                      message: s.addColorSymbolTooltip,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          _collapseFloatingMenus();
                          _openPaletteItemDialog(s);
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white70,
                            border:
                                Border.all(color: Colors.black45, width: 1.2),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.add,
                            size: 20,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    );
                  }

                  final item = _project.palette[index];
                  final isSelected =
                      isColorToolActive && _selectedColorIndex == index;
                  final isDark =
                      ThemeData.estimateBrightnessForColor(item.color) ==
                          Brightness.dark;

                  return Tooltip(
                    message: s.colorLongPressTooltip(item.name),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedColorIndex = index;
                          _isToolsExpanded = false;
                          _isZoomExpanded = false;
                          _isShapeMenuExpanded = false;
                          if (_activeTool != GridTool.fill &&
                              _activeTool != GridTool.shape) {
                            _activeTool = GridTool.draw;
                          }
                        });
                      },
                      onLongPress: () {
                        _collapseFloatingMenus();
                        _openPaletteItemDialog(s, editIndex: index);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: item.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? Colors.black : Colors.black38,
                            width: isSelected ? 3 : 1.1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    spreadRadius: 1,
                                    offset: const Offset(0, 5),
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          item.symbol,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isColorToolActive = _activeTool == GridTool.draw ||
        _activeTool == GridTool.fill ||
        _activeTool == GridTool.shape;
    final shapePreviewColor = _project.palette.isEmpty
        ? const Color(0xFF1E3A8A)
        : _project.palette[
                _selectedColorIndex.clamp(0, _project.palette.length - 1)]
            .color;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_project);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: _topBarSurface,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Colors.black87,
          elevation: 6,
          shadowColor: Colors.black54,
          shape: const Border(
            bottom: BorderSide(color: _islandBorder, width: 1.0),
          ),
          title: Text(
            _project.title,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            PopupMenuButton<GridType>(
              tooltip: s.gridTechniqueTooltip,
              icon: const Icon(Icons.grid_view),
              onSelected: _changeGridType,
              itemBuilder: (ctx) => [
                for (final t in GridType.values)
                  PopupMenuItem(
                    value: t,
                    child: Text(_gridTypeLabel(t, s)),
                  ),
              ],
            ),
            IconButton(
              tooltip: s.adjustGridColorsTooltip,
              icon: const Icon(Icons.tune),
              onPressed: () => _openAdjustDialog(s),
            ),
            IconButton(
              tooltip: s.materialsUsageTooltip,
              icon: const Icon(Icons.inventory_2_outlined),
              onPressed: () => _openMaterialsSheet(s),
            ),
            IconButton(
              tooltip: s.exportPdfTooltip,
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: () => _exportToPdf(s),
            ),
            IconButton(
              tooltip: s.photoToPatternTooltip,
              icon: const Icon(Icons.photo_library),
              onPressed: () async {
                final imported =
                    await Navigator.of(context).push<PatternProject>(
                  MaterialPageRoute(
                    builder: (_) => ImageImportScreen(initialProject: _project),
                  ),
                );
                if (imported != null && mounted) {
                  _recordUndoState();
                  setState(() {
                    _project = imported;
                    _selectedColorIndex = 0;
                    _selectedCells = {};
                  });
                }
              },
            ),
            IconButton(
              tooltip: s.cellSymbolsTooltip,
              icon: Icon(_showSymbols ? Icons.abc : Icons.grid_off),
              onPressed: () => setState(() => _showSymbols = !_showSymbols),
            ),
            IconButton(
              tooltip: s.savePatternTooltip,
              icon: const Icon(Icons.save),
              onPressed: _saveAndClose,
            ),
          ],
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: Listener(
                onPointerDown: (_) {
                  _strokeSnapshotSaved = false;
                  _collapseFloatingMenus();
                },
                onPointerUp: (_) => _strokeSnapshotSaved = false,
                onPointerCancel: (_) => _strokeSnapshotSaved = false,
                child: RepaintBoundary(
                  child: PatternGridCanvas(
                    project: _project,
                    selectedColorIndex: _selectedColorIndex,
                    activeTool: _activeTool,
                    activeShape: _activeShape,
                    polygonSides: _polygonSides,
                    showSymbols: _showSymbols,
                    selectedCells: _selectedCells,
                    shapePreviewCells: _shapePreviewCells,
                    shapePreviewColor: shapePreviewColor,
                    controller: _gridController,
                    onZoomChanged: (zoom) {
                      setState(() => _zoomPercent = zoom * 100);
                    },
                    onCellTapOrDrag: _onCellTapOrDrag,
                    onPickColor: _onPickColor,
                    onWandSelect: (r, c) => _onWandSelect(r, c, s),
                    onFill: _onFill,
                    onSetBookmark: _onSetBookmark,
                    onToggleCompletedRow: _toggleCompletedRow,
                    onToggleCompletedCol: _toggleCompletedCol,
                    onShapePreviewChanged: (cells) {
                      setState(() => _shapePreviewCells = cells);
                    },
                    onApplyShape: _onApplyShape,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: _buildTopLeftMiniIsland(context, s),
            ),
            Positioned(
              top: 10,
              right: 28,
              child: _buildFloatingZoomControl(context, s),
            ),
            Positioned(
              right: 28,
              bottom: 92,
              child: _buildFloatingToolsStack(context, s),
            ),
            Positioned(
              left: 12,
              right: 28,
              bottom: 28,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width - 44,
                  ),
                  child: _buildFloatingColorIsland(
                    context,
                    isColorToolActive,
                    s,
                  ),
                ),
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

class _MouseDraggableScrollBehavior extends MaterialScrollBehavior {
  const _MouseDraggableScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}

class _HorizontalScrollFade extends StatefulWidget {
  final ScrollController controller;
  final Widget child;
  final double fadeWidth;

  const _HorizontalScrollFade({
    required this.controller,
    required this.child,
    this.fadeWidth = 26,
  });

  @override
  State<_HorizontalScrollFade> createState() => _HorizontalScrollFadeState();
}

class _HorizontalScrollFadeState extends State<_HorizontalScrollFade> {
  bool _showLeft = false;
  bool _showRight = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_updateFade);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateFade());
  }

  @override
  void didUpdateWidget(covariant _HorizontalScrollFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_updateFade);
      widget.controller.addListener(_updateFade);
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateFade());
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateFade);
    super.dispose();
  }

  void _updateFade() {
    if (!mounted || !widget.controller.hasClients) return;
    final pos = widget.controller.position;
    final hasOverflow = pos.maxScrollExtent > 1.0;
    final nextLeft = hasOverflow && pos.pixels > 2.0;
    final nextRight = hasOverflow && pos.pixels < (pos.maxScrollExtent - 2.0);
    if (nextLeft != _showLeft || nextRight != _showRight) {
      setState(() {
        _showLeft = nextLeft;
        _showRight = nextRight;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        _updateFade();
        return false;
      },
      child: ShaderMask(
        shaderCallback: (Rect bounds) {
          if (bounds.width <= 0) {
            return const LinearGradient(colors: [Colors.white, Colors.white])
                .createShader(bounds);
          }
          final leftStop = _showLeft
              ? (widget.fadeWidth / bounds.width).clamp(0.0, 0.45)
              : 0.0;
          final rightStop = _showRight
              ? (1.0 - (widget.fadeWidth / bounds.width).clamp(0.0, 0.45))
              : 1.0;

          return LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              _showLeft ? Colors.transparent : Colors.white,
              const Color.fromARGB(255, 173, 173, 173),
              const Color.fromARGB(255, 173, 173, 173),
              _showRight ? Colors.transparent : Colors.white,
            ],
            stops: [
              0.0,
              leftStop,
              rightStop,
              1.0,
            ],
          ).createShader(bounds);
        },
        blendMode: BlendMode.dstIn,
        child: widget.child,
      ),
    );
  }
}