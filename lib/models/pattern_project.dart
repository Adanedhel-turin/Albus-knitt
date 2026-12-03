import 'grid_type.dart';
import 'palette_item.dart';

class PatternProject {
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
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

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
          (item) => PaletteItem.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();

    final parsedCompletedRows = (json['completedRows'] as List<dynamic>? ?? const [])
        .map<int>((e) => (e as num).toInt())
        .toList();

    final parsedCompletedCols = (json['completedCols'] as List<dynamic>? ?? const [])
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
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}