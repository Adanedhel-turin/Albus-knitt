import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/grid_type.dart';
import '../models/palette_item.dart';
import '../models/pattern_project.dart';

enum GridTool {
  view,
  draw,
  erase,
  picker,
  wand,
  fill,
  bookmark,
}

class PatternGridController {
  _PatternGridCanvasState? _state;

  void _attach(_PatternGridCanvasState state) {
    _state = state;
  }

  void _detach(_PatternGridCanvasState state) {
    if (_state == state) {
      _state = null;
    }
  }

  void zoomBy(double factor) {
    _state?._zoomBy(factor);
  }

  void resetZoom() {
    _state?._resetZoom();
  }
}

class PatternGridCanvas extends StatefulWidget {
  final PatternProject project;
  final int selectedColorIndex;
  final GridTool activeTool;
  final bool showSymbols;
  final Set<(int, int)> selectedCells;
  final PatternGridController? controller;
  final ValueChanged<double>? onZoomChanged;
  final void Function(int row, int col) onCellTapOrDrag;
  final void Function(int row, int col)? onPickColor;
  final void Function(int row, int col)? onWandSelect;
  final void Function(int row, int col)? onFill;
  final void Function(int row, int col)? onSetBookmark;
  final ValueChanged<int>? onToggleCompletedRow;
  final ValueChanged<int>? onToggleCompletedCol;

  const PatternGridCanvas({
    super.key,
    required this.project,
    required this.selectedColorIndex,
    required this.activeTool,
    this.showSymbols = true,
    this.selectedCells = const {},
    this.controller,
    this.onZoomChanged,
    required this.onCellTapOrDrag,
    this.onPickColor,
    this.onWandSelect,
    this.onFill,
    this.onSetBookmark,
    this.onToggleCompletedRow,
    this.onToggleCompletedCol,
  });

  @override
  State<PatternGridCanvas> createState() => _PatternGridCanvasState();
}

class _PatternGridCanvasState extends State<PatternGridCanvas> {
  static const double _baseCellSize = 24.0;
  static const double _rowHeaderWidth = 34.0;
  static const double _colHeaderHeight = 24.0;
  static const double _peyoteStaggerOffset = 0.5;
  static const double _maxPanExtent = 600.0;

  final TransformationController _transformationController =
      TransformationController();
  final Set<int> _activePointers = <int>{};

  bool _isDrawingStroke = false;
  (int, int)? _lastPaintedCell;
  Size _viewportSize = Size.zero;

  bool get _isDrawOrErase =>
      widget.activeTool == GridTool.draw || widget.activeTool == GridTool.erase;

  bool get _allowPan =>
      widget.activeTool == GridTool.view ||
      !_isDrawOrErase ||
      _activePointers.length >= 2;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
    _transformationController.addListener(_handleTransformChanged);
  }

  @override
  void didUpdateWidget(covariant PatternGridCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
    }
    if (widget.activeTool == GridTool.view || !_isDrawOrErase) {
      _isDrawingStroke = false;
      _lastPaintedCell = null;
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    _transformationController.removeListener(_handleTransformChanged);
    _transformationController.dispose();
    super.dispose();
  }

  void _handleTransformChanged() {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    widget.onZoomChanged?.call(scale);
    if (mounted) setState(() {});
  }

  void _zoomBy(double factor) {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    final targetScale = (currentScale * factor).clamp(0.25, 6.0);
    if ((targetScale - currentScale).abs() < 0.0001) return;

    final ratio = targetScale / currentScale;
    final focal = _viewportSize == Size.zero
        ? Offset.zero
        : Offset(_viewportSize.width / 2, _viewportSize.height / 2);

    final matrix = _transformationController.value.clone();
    final scaleMatrix = Matrix4.identity()
      ..translate(focal.dx, focal.dy)
      ..scale(ratio, ratio)
      ..translate(-focal.dx, -focal.dy);

    _transformationController.value = scaleMatrix * matrix;
  }

  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
  }

  double get _cellHeight => _baseCellSize;

  double get _cellWidth {
    switch (widget.project.gridType) {
      case GridType.square:
        return _baseCellSize;
      case GridType.knitting:
        return _baseCellSize * widget.project.cellAspectRatio;
      case GridType.peyote:
        return _baseCellSize * 0.9;
    }
  }

  Size _computeCanvasSize() {
    final extraCols =
        widget.project.gridType == GridType.peyote ? _peyoteStaggerOffset : 0.0;
    final w = _rowHeaderWidth + (widget.project.width + extraCols) * _cellWidth;
    final h = _colHeaderHeight + widget.project.height * _cellHeight;
    return Size(w, h);
  }

  // Presny prepocet bodu na souradnice uvnitr platna s ohledem na zoom a posun
  Offset _toSceneOffset(Offset localPos) {
    return _transformationController.toScene(localPos);
  }

  (int row, int col)? _hitTestCell(Offset scenePos) {
    if (scenePos.dx < _rowHeaderWidth || scenePos.dy < _colHeaderHeight) {
      return null;
    }

    final yInGrid = scenePos.dy - _colHeaderHeight;
    final row = (yInGrid / _cellHeight).floor();
    if (row < 0 || row >= widget.project.height) return null;

    final offsetX =
        (widget.project.gridType == GridType.peyote && row.isOdd)
            ? _cellWidth * _peyoteStaggerOffset
            : 0.0;
    final xInGrid = scenePos.dx - _rowHeaderWidth - offsetX;
    final col = (xInGrid / _cellWidth).floor();
    if (col < 0 || col >= widget.project.width) return null;

    return (row, col);
  }

  int? _hitTestRowHeader(Offset scenePos) {
    if (scenePos.dx < 0 || scenePos.dx > _rowHeaderWidth) return null;
    if (scenePos.dy < _colHeaderHeight) return null;
    final row = ((scenePos.dy - _colHeaderHeight) / _cellHeight).floor();
    if (row < 0 || row >= widget.project.height) return null;
    return row;
  }

  int? _hitTestColHeader(Offset scenePos) {
    if (scenePos.dy < 0 || scenePos.dy > _colHeaderHeight) return null;
    if (scenePos.dx < _rowHeaderWidth) return null;
    final col = ((scenePos.dx - _rowHeaderWidth) / _cellWidth).floor();
    if (col < 0 || col >= widget.project.width) return null;
    return col;
  }

  void _applyToolAtCell(int row, int col, {required bool isDrag}) {
    switch (widget.activeTool) {
      case GridTool.view:
        break;
      case GridTool.draw:
      case GridTool.erase:
        if (isDrag && _lastPaintedCell == (row, col)) return;
        _lastPaintedCell = (row, col);
        widget.onCellTapOrDrag(row, col);
        break;
      case GridTool.picker:
        if (!isDrag) {
          widget.onPickColor?.call(row, col);
        }
        break;
      case GridTool.wand:
        if (!isDrag) {
          widget.onWandSelect?.call(row, col);
        }
        break;
      case GridTool.fill:
        if (!isDrag) {
          widget.onFill?.call(row, col);
        }
        break;
      case GridTool.bookmark:
        if (!isDrag) {
          widget.onSetBookmark?.call(row, col);
        }
        break;
    }
  }

  void _handlePointerDown(PointerDownEvent event) {
    _activePointers.add(event.pointer);

    if (_activePointers.length >= 2) {
      if (_isDrawingStroke) {
        _isDrawingStroke = false;
        _lastPaintedCell = null;
      }
      setState(() {});
      return;
    }

    final scenePos = _toSceneOffset(event.localPosition);

    final colHeaderIdx = _hitTestColHeader(scenePos);
    if (colHeaderIdx != null) {
      widget.onToggleCompletedCol?.call(colHeaderIdx);
      return;
    }

    final rowHeaderIdx = _hitTestRowHeader(scenePos);
    if (rowHeaderIdx != null) {
      widget.onToggleCompletedRow?.call(rowHeaderIdx);
      return;
    }

    final cell = _hitTestCell(scenePos);
    if (cell == null) return;

    if (_isDrawOrErase) {
      _isDrawingStroke = true;
      _lastPaintedCell = null;
      setState(() {});
    }

    _applyToolAtCell(cell.$1, cell.$2, isDrag: false);
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (_activePointers.length >= 2 || widget.activeTool == GridTool.view) {
      return;
    }
    if (!_isDrawingStroke || !_isDrawOrErase) {
      return;
    }

    final scenePos = _toSceneOffset(event.localPosition);
    final cell = _hitTestCell(scenePos);
    if (cell == null) return;

    _applyToolAtCell(cell.$1, cell.$2, isDrag: true);
  }

  void _handlePointerUpOrCancel(PointerEvent event) {
    _activePointers.remove(event.pointer);
    if (_activePointers.length < 2) {
      _isDrawingStroke = false;
      _lastPaintedCell = null;
      setState(() {});
    }
  }

  // Vypocet normalizovanych hodnot (0..1) pro posuvniky
  double get _horizontalScrollFraction {
    if (_viewportSize.width <= 0) return 0.5;
    final scale = _transformationController.value.getMaxScaleOnAxis();
    final contentW = _computeCanvasSize().width * scale;
    final tx = _transformationController.value.storage[12];
    final minTx = math.min(0.0, _viewportSize.width - contentW) - _maxPanExtent * 0.3;
    const maxTx = _maxPanExtent * 0.3;
    if ((maxTx - minTx).abs() < 1) return 0.5;
    return ((tx - minTx) / (maxTx - minTx)).clamp(0.0, 1.0);
  }

  double get _verticalScrollFraction {
    if (_viewportSize.height <= 0) return 0.5;
    final scale = _transformationController.value.getMaxScaleOnAxis();
    final contentH = _computeCanvasSize().height * scale;
    final ty = _transformationController.value.storage[13];
    final minTy = math.min(0.0, _viewportSize.height - contentH) - _maxPanExtent * 0.3;
    const maxTy = _maxPanExtent * 0.3;
    if ((maxTy - minTy).abs() < 1) return 0.5;
    return ((ty - minTy) / (maxTy - minTy)).clamp(0.0, 1.0);
  }

  void _setHorizontalScrollFraction(double frac) {
    if (_viewportSize.width <= 0) return;
    final scale = _transformationController.value.getMaxScaleOnAxis();
    final contentW = _computeCanvasSize().width * scale;
    final minTx = math.min(0.0, _viewportSize.width - contentW) - _maxPanExtent * 0.3;
    const maxTx = _maxPanExtent * 0.3;
    final targetTx = minTx + frac.clamp(0.0, 1.0) * (maxTx - minTx);

    final next = _transformationController.value.clone();
    next.storage[12] = targetTx;
    _transformationController.value = next;
  }

  void _setVerticalScrollFraction(double frac) {
    if (_viewportSize.height <= 0) return;
    final scale = _transformationController.value.getMaxScaleOnAxis();
    final contentH = _computeCanvasSize().height * scale;
    final minTy = math.min(0.0, _viewportSize.height - contentH) - _maxPanExtent * 0.3;
    const maxTy = _maxPanExtent * 0.3;
    final targetTy = minTy + frac.clamp(0.0, 1.0) * (maxTy - minTy);

    final next = _transformationController.value.clone();
    next.storage[13] = targetTy;
    _transformationController.value = next;
  }

  @override
  Widget build(BuildContext context) {
    final canvasSize = _computeCanvasSize();

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewportSize = Size(constraints.maxWidth, constraints.maxHeight);

        return Stack(
          children: [
            Positioned.fill(
              child: Listener(
                onPointerDown: _handlePointerDown,
                onPointerMove: _handlePointerMove,
                onPointerUp: _handlePointerUpOrCancel,
                onPointerCancel: _handlePointerUpOrCancel,
                child: InteractiveViewer(
                  transformationController: _transformationController,
                  panEnabled: _allowPan,
                  scaleEnabled: true,
                  constrained: false,
                  minScale: 0.25,
                  maxScale: 6.0,
                  boundaryMargin: const EdgeInsets.all(_maxPanExtent),
                  onInteractionUpdate: (_) => _handleTransformChanged(),
                  child: SizedBox(
                    width: canvasSize.width,
                    height: canvasSize.height,
                    child: CustomPaint(
                      size: canvasSize,
                      painter: _PatternGridPainter(
                        project: widget.project,
                        showSymbols: widget.showSymbols,
                        selectedCells: widget.selectedCells,
                        rowHeaderWidth: _rowHeaderWidth,
                        colHeaderHeight: _colHeaderHeight,
                        cellWidth: _cellWidth,
                        cellHeight: _cellHeight,
                        peyoteStaggerOffset: _peyoteStaggerOffset,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Vodorovny posuvnik dole
            Positioned(
              left: 12,
              right: 28,
              bottom: 4,
              child: SizedBox(
                height: 20,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                  ),
                  child: Slider(
                    value: _horizontalScrollFraction,
                    onChanged: _setHorizontalScrollFraction,
                  ),
                ),
              ),
            ),
            // Svisly posuvnik vpravo
            Positioned(
              top: 12,
              bottom: 28,
              right: 4,
              child: SizedBox(
                width: 20,
                child: RotatedBox(
                  quarterTurns: 1,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    ),
                    child: Slider(
                      value: 1.0 - _verticalScrollFraction,
                      onChanged: (v) => _setVerticalScrollFraction(1.0 - v),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PatternGridPainter extends CustomPainter {
  final PatternProject project;
  final bool showSymbols;
  final Set<(int, int)> selectedCells;
  final double rowHeaderWidth;
  final double colHeaderHeight;
  final double cellWidth;
  final double cellHeight;
  final double peyoteStaggerOffset;

  _PatternGridPainter({
    required this.project,
    required this.showSymbols,
    required this.selectedCells,
    required this.rowHeaderWidth,
    required this.colHeaderHeight,
    required this.cellWidth,
    required this.cellHeight,
    required this.peyoteStaggerOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final completedRows = project.completedRows.toSet();
    final completedCols = project.completedCols.toSet();

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, rowHeaderWidth, colHeaderHeight),
      Paint()..color = const Color(0xFFF3F4F6),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, rowHeaderWidth, colHeaderHeight),
      Paint()
        ..color = Colors.black26
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    for (int c = 0; c < project.width; c++) {
      final x = rowHeaderWidth + c * cellWidth;
      final isDone = completedCols.contains(c);
      final isActiveCol = project.showBookmark && project.activeCol == c;

      canvas.drawRect(
        Rect.fromLTWH(x, 0, cellWidth, colHeaderHeight),
        Paint()
          ..color = isDone
              ? const Color(0xFFD1FAE5)
              : (isActiveCol ? const Color(0xFFFEF3C7) : const Color(0xFFF3F4F6)),
      );

      final isMajor = (c + 1) % 10 == 0;
      final isMid = (c + 1) % 5 == 0;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, cellWidth, colHeaderHeight),
        Paint()
          ..color = isMajor ? Colors.black54 : Colors.black26
          ..style = PaintingStyle.stroke
          ..strokeWidth = isMajor ? 1.1 : 0.6,
      );

      if (cellWidth >= 10) {
        final tp = TextPainter(
          text: TextSpan(
            text: '${c + 1}',
            style: TextStyle(
              color: isDone ? const Color(0xFF065F46) : Colors.black87,
              fontSize: math.min(11, cellWidth * 0.45),
              fontWeight: (isMajor || isMid) ? FontWeight.bold : FontWeight.normal,
              decoration: isDone ? TextDecoration.lineThrough : null,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout(maxWidth: cellWidth);

        tp.paint(
          canvas,
          Offset(
            x + (cellWidth - tp.width) / 2,
            (colHeaderHeight - tp.height) / 2,
          ),
        );
      }
    }

    for (int r = 0; r < project.height; r++) {
      final y = colHeaderHeight + r * cellHeight;
      final isRowDone = completedRows.contains(r);
      final isActiveRow = project.showBookmark && project.activeRow == r;

      canvas.drawRect(
        Rect.fromLTWH(0, y, rowHeaderWidth, cellHeight),
        Paint()
          ..color = isRowDone
              ? const Color(0xFFD1FAE5)
              : (isActiveRow ? const Color(0xFFFEF3C7) : const Color(0xFFF3F4F6)),
      );

      final isRowMajor = (r + 1) % 10 == 0;
      final isRowMid = (r + 1) % 5 == 0;
      canvas.drawRect(
        Rect.fromLTWH(0, y, rowHeaderWidth, cellHeight),
        Paint()
          ..color = isRowMajor ? Colors.black54 : Colors.black26
          ..style = PaintingStyle.stroke
          ..strokeWidth = isRowMajor ? 1.1 : 0.6,
      );

      final rtp = TextPainter(
        text: TextSpan(
          text: '${r + 1}',
          style: TextStyle(
            color: isRowDone ? const Color(0xFF065F46) : Colors.black87,
            fontSize: math.min(11, cellHeight * 0.48),
            fontWeight:
                (isRowMajor || isRowMid) ? FontWeight.bold : FontWeight.normal,
            decoration: isRowDone ? TextDecoration.lineThrough : null,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: rowHeaderWidth - 4);

      rtp.paint(
        canvas,
        Offset(
          (rowHeaderWidth - rtp.width) / 2,
          y + (cellHeight - rtp.height) / 2,
        ),
      );

      final offsetX = (project.gridType == GridType.peyote && r.isOdd)
          ? cellWidth * peyoteStaggerOffset
          : 0.0;

      for (int c = 0; c < project.width; c++) {
        final x = rowHeaderWidth + offsetX + c * cellWidth;
        final rect = Rect.fromLTWH(x, y, cellWidth, cellHeight);
        final colorIdx = project.grid[r][c];
        final isColDone = completedCols.contains(c);

        if (colorIdx >= 0 && colorIdx < project.palette.length) {
          final PaletteItem item = project.palette[colorIdx];
          canvas.drawRect(rect, Paint()..color = item.color);

          if (showSymbols &&
              item.symbol.isNotEmpty &&
              cellWidth >= 10 &&
              cellHeight >= 10) {
            final isDark =
                ThemeData.estimateBrightnessForColor(item.color) ==
                    Brightness.dark;
            final stp = TextPainter(
              text: TextSpan(
                text: item.symbol,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: math.min(cellWidth, cellHeight) * 0.56,
                  fontWeight: FontWeight.bold,
                ),
              ),
              textDirection: TextDirection.ltr,
              maxLines: 1,
            )..layout(maxWidth: cellWidth);

            stp.paint(
              canvas,
              Offset(
                x + (cellWidth - stp.width) / 2,
                y + (cellHeight - stp.height) / 2,
              ),
            );
          }
        }

        if (project.showBookmark &&
            (r == project.activeRow || c == project.activeCol)) {
          canvas.drawRect(
            rect,
            Paint()..color = const Color(0x33F59E0B),
          );
        }

        if (selectedCells.contains((r, c))) {
          canvas.drawRect(
            rect,
            Paint()..color = const Color(0x552563EB),
          );
          canvas.drawRect(
            rect.deflate(1.0),
            Paint()
              ..color = const Color(0xFF1D4ED8)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
        }

        if (isRowDone || isColDone) {
          canvas.drawRect(
            rect,
            Paint()..color = const Color(0x88CBD5E1),
          );
        }

        final isGridMajor = ((r + 1) % 10 == 0) || ((c + 1) % 10 == 0);
        canvas.drawRect(
          rect,
          Paint()
            ..color = isGridMajor ? Colors.black54 : Colors.black26
            ..style = PaintingStyle.stroke
            ..strokeWidth = isGridMajor ? 1.0 : 0.5,
        );

        if (project.showBookmark &&
            r == project.activeRow &&
            c == project.activeCol) {
          canvas.drawRect(
            rect.deflate(1.0),
            Paint()
              ..color = const Color(0xFFEA580C)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.2,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternGridPainter oldDelegate) {
    return oldDelegate.project != project ||
        oldDelegate.showSymbols != showSymbols ||
        oldDelegate.selectedCells != selectedCells ||
        oldDelegate.cellWidth != cellWidth ||
        oldDelegate.cellHeight != cellHeight;
  }
}