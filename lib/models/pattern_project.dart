import 'grid_type.dart';
import 'palette_item.dart';

class PatternProject {
  static const int minRepeatPerAxis = 2;
  static const int maxRepeatPerAxis = 4;
  static const int maxSourceDimensionForPattern = 50;
  static const int maxPatternDimension = 100;

  final String id;
  final String title;
  final GridType gridType;
  final int width;
  final int height;
  final double cellAspectRatio;
  final List<List<int>> grid;
  final List<PaletteItem> palette;
  final int activeRow;
  final int activeCol;
  final bool showBookmark;
  final List<int> completedRows;
  final List<int> completedCols;
  final String? sourceProjectId;
  final int repeatX;
  final int repeatY;
  final DateTime updatedAt;

  PatternProject({
    required this.id,
    required this.title,
    required this.gridType,
    required this.width,
    required this.height,
    this.cellAspectRatio = 1.0,
    required this.grid,
    required this.palette,
    this.activeRow = 0,
    this.activeCol = 0,
    this.showBookmark = true,
    this.completedRows = const [],
    this.completedCols = const [],
    this.sourceProjectId,
    this.repeatX = 1,
    this.repeatY = 1,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  bool get isGeneratedPattern =>
      sourceProjectId != null && sourceProjectId!.isNotEmpty;

  static bool isSourceSizeEligibleForPattern(int sourceWidth, int sourceHeight) {
    return sourceWidth > 0 &&
        sourceHeight > 0 &&
        sourceWidth <= maxSourceDimensionForPattern &&
        sourceHeight <= maxSourceDimensionForPattern;
  }

  /// Vrací maximální povolený počet opakování (2..4) pro daný rozměr,
  /// nebo 0 pokud daný rozměr ani 2× neprojde do limitu 100.
  static int maxAllowedRepeatForDimension(int sourceDimension) {
    if (sourceDimension <= 0 ||
        sourceDimension > maxSourceDimensionForPattern) {
      return 0;
    }
    final allowedByLimit = maxPatternDimension ~/ sourceDimension;
    if (allowedByLimit < minRepeatPerAxis) return 0;
    return allowedByLimit.clamp(minRepeatPerAxis, maxRepeatPerAxis);
  }

  factory PatternProject.empty({
    required String id,
    required String title,
    required GridType gridType,
    required int width,
    required int height,
    double cellAspectRatio = 1.0,
    List<PaletteItem> palette = const [],
  }) {
    return PatternProject(
      id: id,
      title: title,
      gridType: gridType,
      width: width,
      height: height,
      cellAspectRatio: cellAspectRatio,
      grid: List.generate(height, (_) => List.filled(width, -1)),
      palette: palette,
    );
  }

  static List<List<int>> buildRepeatedGrid(
    List<List<int>> sourceGrid, {
    required int repeatX,
    required int repeatY,
  }) {
    if (sourceGrid.isEmpty) return [];

    final srcHeight = sourceGrid.length;
    final srcWidth = sourceGrid.first.length;
    if (srcWidth <= 0) return [];

    final maxX = maxAllowedRepeatForDimension(srcWidth);
    final maxY = maxAllowedRepeatForDimension(srcHeight);
    if (maxX < minRepeatPerAxis || maxY < minRepeatPerAxis) {
      return [];
    }

    final rx = repeatX.clamp(minRepeatPerAxis, maxX);
    final ry = repeatY.clamp(minRepeatPerAxis, maxY);

    final outHeight = srcHeight * ry;
    final outWidth = srcWidth * rx;

    return List.generate(outHeight, (r) {
      final srcRow = sourceGrid[r % srcHeight];
      return List.generate(outWidth, (c) {
        final srcCol = c % srcWidth;
        return srcCol < srcRow.length ? srcRow[srcCol] : -1;
      });
    });
  }

  PatternProject copyWith({
    String? id,
    String? title,
    GridType? gridType,
    int? width,
    int? height,
    double? cellAspectRatio,
    List<List<int>>? grid,
    List<PaletteItem>? palette,
    int? activeRow,
    int? activeCol,
    bool? showBookmark,
    List<int>? completedRows,
    List<int>? completedCols,
    String? sourceProjectId,
    bool clearSourceProject = false,
    int? repeatX,
    int? repeatY,
    DateTime? updatedAt,
  }) {
    return PatternProject(
      id: id ?? this.id,
      title: title ?? this.title,
      gridType: gridType ?? this.gridType,
      width: width ?? this.width,
      height: height ?? this.height,
      cellAspectRatio: cellAspectRatio ?? this.cellAspectRatio,
      grid: grid ?? this.grid,
      palette: palette ?? this.palette,
      activeRow: activeRow ?? this.activeRow,
      activeCol: activeCol ?? this.activeCol,
      showBookmark: showBookmark ?? this.showBookmark,
      completedRows: completedRows ?? this.completedRows,
      completedCols: completedCols ?? this.completedCols,
      sourceProjectId:
          clearSourceProject ? null : (sourceProjectId ?? this.sourceProjectId),
      repeatX: (repeatX ?? this.repeatX).clamp(1, maxRepeatPerAxis),
      repeatY: (repeatY ?? this.repeatY).clamp(1, maxRepeatPerAxis),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'gridType': gridType.name,
      'width': width,
      'height': height,
      'cellAspectRatio': cellAspectRatio,
      'grid': grid,
      'palette': palette.map((e) => e.toJson()).toList(),
      'activeRow': activeRow,
      'activeCol': activeCol,
      'showBookmark': showBookmark,
      'completedRows': completedRows,
      'completedCols': completedCols,
      'sourceProjectId': sourceProjectId,
      'repeatX': repeatX,
      'repeatY': repeatY,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory PatternProject.fromJson(Map<String, dynamic> json) {
    final typeName = json['gridType'] as String? ?? 'square';
    final parsedType = GridType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => GridType.square,
    );

    final rawGrid = (json['grid'] as List<dynamic>? ?? const []);
    final parsedGrid = rawGrid
        .map<List<int>>(
          (row) => (row as List<dynamic>)
              .map<int>((cell) => (cell as num).toInt())
              .toList(),
        )
        .toList();

    final rawPalette = (json['palette'] as List<dynamic>? ?? const []);
    final parsedPalette = rawPalette
        .map<PaletteItem>(
          (item) =>
              PaletteItem.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();

    final parsedCompletedRows =
        (json['completedRows'] as List<dynamic>? ?? const [])
            .map<int>((e) => (e as num).toInt())
            .toList();

    final parsedCompletedCols =
        (json['completedCols'] as List<dynamic>? ?? const [])
            .map<int>((e) => (e as num).toInt())
            .toList();

    return PatternProject(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Bez názvu',
      gridType: parsedType,
      width: (json['width'] as num?)?.toInt() ?? 20,
      height: (json['height'] as num?)?.toInt() ?? 20,
      cellAspectRatio: (json['cellAspectRatio'] as num?)?.toDouble() ?? 1.0,
      grid: parsedGrid,
      palette: parsedPalette,
      activeRow: (json['activeRow'] as num?)?.toInt() ?? 0,
      activeCol: (json['activeCol'] as num?)?.toInt() ?? 0,
      showBookmark: json['showBookmark'] as bool? ?? true,
      completedRows: parsedCompletedRows,
      completedCols: parsedCompletedCols,
      sourceProjectId: json['sourceProjectId'] as String?,
      repeatX:
          ((json['repeatX'] as num?)?.toInt() ?? 1).clamp(1, maxRepeatPerAxis),
      repeatY:
          ((json['repeatY'] as num?)?.toInt() ?? 1).clamp(1, maxRepeatPerAxis),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}