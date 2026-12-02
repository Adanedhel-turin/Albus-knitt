import 'package:flutter/material.dart';
import '../models/grid_type.dart';
import '../models/pattern_project.dart';

enum GridTool {
  draw,
  erase,
  picker,
  bookmark,
}

class PatternGridController {
  _PatternGridCanvasState? _state;

  void _attach(_PatternGridCanvasState state) => _state = state;
  void _detach() => _state = null;

  void zoomBy(double factor) => _state?._zoomBy(factor);
  void resetZoom() => _state?._resetZoom();
  double get scale => _state?._zoom ?? 1.0;
}

class PatternGridCanvas extends StatefulWidget {
  final PatternProject project;
  final int selectedColorIndex;
  final GridTool activeTool;
  final bool showSymbols;
  final void Function(int row, int col) onCellTapOrDrag;
  final void Function(int row, int col)? onPickColor;
  final void Function(int row, int col)? onSetBookmark;
  final PatternGridController? controller;
  final ValueChanged<double>? onZoomChanged;

  const PatternGridCanvas({
    super.key,
    required this.project,
    required this.selectedColorIndex,
    required this.activeTool,
    required this.showSymbols,
    required this.onCellTapOrDrag,
    this.onPickColor,
    this.onSetBookmark,
    this.controller,
    this.onZoomChanged,
  });

  @override
  State<PatternGridCanvas> createState() => _PatternGridCanvasState();
}

class _PatternGridCanvasState extends State<PatternGridCanvas> {
  static const double baseCellHeight = 28.0;
  static const double minZoom = 0.35;
  static const double maxZoom = 4.0;

  final ScrollController _horizontalController = ScrollController();
  final ScrollController _verticalController = ScrollController();

  double _zoom = 1.0;
  int? _lastTouchedRow;
  int? _lastTouchedCol;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
  }

  @override
  void didUpdateWidget(covariant PatternGridCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(this);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach();
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  void _zoomBy(double factor) {
    final next = (_zoom * factor).clamp(minZoom, maxZoom);
    if ((next - _zoom).abs() < 0.001) return;
    setState(() {
      _zoom = next;
    });
    widget.onZoomChanged?.call(_zoom);
  }

  void _resetZoom() {
    if ((_zoom - 1.0).abs() < 0.001) return;
    setState(() {
      _zoom = 1.0;
    });
    widget.onZoomChanged?.call(_zoom);
  }

  double get _cellHeight => baseCellHeight * _zoom;

  double get _cellWidth {
    switch (widget.project.gridType) {
      case GridType.square:
        return _cellHeight;
      case GridType.knitting:
        return _cellHeight * widget.project.cellAspectRatio;
      case GridType.peyote:
        return _cellHeight * 0.9;
    }
  }

  double _rowOffsetX(int row) {
    if (widget.project.gridType == GridType.peyote && row.isOdd) {
      return _cellWidth * 0.5;
    }
    return 0.0;
  }

  Size get _canvasSize {
    final extraForPeyote =
        widget.project.gridType == GridType.peyote ? _cellWidth * 0.5 : 0.0;
    return Size(
      widget.project.width * _cellWidth + extraForPeyote + 16,
      widget.project.height * _cellHeight + 16,
    );
  }

  (int, int)? _hitTest(Offset localPos) {
    final row = (localPos.dy / _cellHeight).floor();
    if (row < 0 || row >= widget.project.height) return null;

    final adjustedX = localPos.dx - _rowOffsetX(row);
    final col = (adjustedX / _cellWidth).floor();
    if (col < 0 || col >= widget.project.width) return null;

    return (row, col);
  }

  void _handlePoint(Offset localPos, {required bool isDrag}) {
    final hit = _hitTest(localPos);
    if (hit == null) return;
    final (row, col) = hit;

    if (isDrag && _lastTouchedRow == row && _lastTouchedCol == col) {
      return;
    }
    _lastTouchedRow = row;
    _lastTouchedCol = col;

    switch (widget.activeTool) {
      case GridTool.draw:
      case GridTool.erase:
        widget.onCellTapOrDrag(row, col);
        break;
      case GridTool.picker:
        if (!isDrag) {
          widget.onPickColor?.call(row, col);
        }
        break;
      case GridTool.bookmark:
        if (!isDrag) {
          widget.onSetBookmark?.call(row, col);
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final canvas = GestureDetector(
      onTapDown: (details) {
        _lastTouchedRow = null;
        _lastTouchedCol = null;
        _handlePoint(details.localPosition, isDrag: false);
      },
      onPanStart: (details) {
        _lastTouchedRow = null;
        _lastTouchedCol = null;
        _handlePoint(details.localPosition, isDrag: true);
      },
      onPanUpdate: (details) {
        _handlePoint(details.localPosition, isDrag: true);
      },
      onPanEnd: (_) {
        _lastTouchedRow = null;
        _lastTouchedCol = null;
      },
      child: CustomPaint(
        size: _canvasSize,
        painter: _PatternGridPainter(
          project: widget.project,
          cellWidth: _cellWidth,
          cellHeight: _cellHeight,
          showSymbols: widget.showSymbols,
        ),
      ),
    );

    return Scrollbar(
      controller: _verticalController,
      thumbVisibility: true,
      trackVisibility: true,
      child: Scrollbar(
        controller: _horizontalController,
        notificationPredicate: (notification) => notification.depth == 1,
        thumbVisibility: true,
        trackVisibility: true,
        child: SingleChildScrollView(
          controller: _verticalController,
          scrollDirection: Axis.vertical,
          child: SingleChildScrollView(
            controller: _horizontalController,
            scrollDirection: Axis.horizontal,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: canvas,
            ),
          ),
        ),
      ),
    );
  }
}

class _PatternGridPainter extends CustomPainter {
  final PatternProject project;
  final double cellWidth;
  final double cellHeight;
  final bool showSymbols;

  _PatternGridPainter({
    required this.project,
    required this.cellWidth,
    required this.cellHeight,
    required this.showSymbols,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );

    final borderPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final boldBorderPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (int r = 0; r < project.height; r++) {
      final offsetX =
          (project.gridType == GridType.peyote && r.isOdd) ? cellWidth * 0.5 : 0.0;
      final top = r * cellHeight;

      for (int c = 0; c < project.width; c++) {
        final left = offsetX + c * cellWidth;
        final rect = Rect.fromLTWH(left, top, cellWidth, cellHeight);

        final colorIdx = project.grid[r][c];
        if (colorIdx >= 0 && colorIdx < project.palette.length) {
          final item = project.palette[colorIdx];
          canvas.drawRect(rect, Paint()..color = item.color);

          if (showSymbols && item.symbol.isNotEmpty) {
            final isDark =
                ThemeData.estimateBrightnessForColor(item.color) ==
                    Brightness.dark;
            final textPainter = TextPainter(
              text: TextSpan(
                text: item.symbol,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: cellHeight * 0.52,
                  fontWeight: FontWeight.bold,
                ),
              ),
              textDirection: TextDirection.ltr,
            )..layout();

            textPainter.paint(
              canvas,
              Offset(
                rect.center.dx - textPainter.width / 2,
                rect.center.dy - textPainter.height / 2,
              ),
            );
          }
        }

        final isMajorGrid = ((r + 1) % 10 == 0) || ((c + 1) % 10 == 0);
        canvas.drawRect(
          rect,
          isMajorGrid ? boldBorderPaint : borderPaint,
        );
      }
    }

    if (project.showBookmark &&
        project.activeRow >= 0 &&
        project.activeRow < project.height &&
        project.activeCol >= 0 &&
        project.activeCol < project.width) {
      final rowTop = project.activeRow * cellHeight;
      canvas.drawRect(
        Rect.fromLTWH(0, rowTop, size.width, cellHeight),
        Paint()..color = Colors.amber.withValues(alpha: 0.22),
      );

      final offsetX = (project.gridType == GridType.peyote &&
              project.activeRow.isOdd)
          ? cellWidth * 0.5
          : 0.0;
      final colLeft = offsetX + project.activeCol * cellWidth;
      canvas.drawRect(
        Rect.fromLTWH(colLeft, 0, cellWidth, size.height),
        Paint()..color = Colors.amber.withValues(alpha: 0.22),
      );

      canvas.drawRect(
        Rect.fromLTWH(colLeft, rowTop, cellWidth, cellHeight),
        Paint()
          ..color = Colors.deepOrange
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PatternGridPainter oldDelegate) {
    return oldDelegate.project != project ||
        oldDelegate.cellWidth != cellWidth ||
        oldDelegate.cellHeight != cellHeight ||
        oldDelegate.showSymbols != showSymbols;
  }
}