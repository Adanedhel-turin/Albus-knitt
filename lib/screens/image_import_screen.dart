import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../l10n/app_strings.dart';
import '../models/grid_type.dart';
import '../models/pattern_project.dart';
import '../services/image_to_pattern_service.dart';
import '../widgets/pattern_grid_canvas.dart';

class ImageImportScreen extends StatefulWidget {
  final PatternProject initialProject;

  const ImageImportScreen({
    super.key,
    required this.initialProject,
  });

  @override
  State<ImageImportScreen> createState() => _ImageImportScreenState();
}

class _ImageImportScreenState extends State<ImageImportScreen> {
  static const Color _topBarSurface = Color(0xFFD9DDE3);
  static const Color _panelSurface = Color(0xFFE5E7EB);
  static const Color _activeAccent = Color(0xFF1F2937);
  static const Color _activeText = Colors.white;
  static const Color _borderColor = Color(0xFF6B7280);

  final ImageToPatternService _converter = ImageToPatternService();

  Uint8List? _imageBytes;
  String? _fileName;
  double? _sourceAspectRatio;

  int _gridWidth = 32;
  int _gridHeight = 32;
  int _maxColors = 8;
  bool _keepAspectRatio = true;
  late GridType _gridType;

  ConvertedPatternData? _previewData;
  String? _errorText;

  static const int _minDimension = 8;
  static const int _maxDimension = 100;

  @override
  void initState() {
    super.initState();
    _gridType = widget.initialProject.gridType;
    _gridWidth = widget.initialProject.width.clamp(_minDimension, _maxDimension);
    _gridHeight =
        widget.initialProject.height.clamp(_minDimension, _maxDimension);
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

  void _syncHeightFromWidth() {
    final ratio = _sourceAspectRatio;
    if (!_keepAspectRatio || ratio == null || ratio <= 0) return;
    _gridHeight =
        (_gridWidth / ratio).round().clamp(_minDimension, _maxDimension);
  }

  void _syncWidthFromHeight() {
    final ratio = _sourceAspectRatio;
    if (!_keepAspectRatio || ratio == null || ratio <= 0) return;
    _gridWidth =
        (_gridHeight * ratio).round().clamp(_minDimension, _maxDimension);
  }

  Future<void> _pickImage(AppStrings s) async {
    setState(() => _errorText = null);

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;

    if (bytes == null) {
      setState(() => _errorText = s.unreadableImageData);
      return;
    }

    final decoded = img.decodeImage(bytes);
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
      setState(() => _errorText = s.unreadableImageDimensions);
      return;
    }

    final ratio = decoded.width / decoded.height;

    setState(() {
      _imageBytes = bytes;
      _fileName = file.name;
      _sourceAspectRatio = ratio;
      if (_keepAspectRatio) {
        _syncHeightFromWidth();
      }
    });
    _recomputePreview(s);
  }

  void _recomputePreview(AppStrings s) {
    final bytes = _imageBytes;
    if (bytes == null) return;

    try {
      final converted = _converter.convertBytesToGrid(
        imageBytes: bytes,
        targetWidth: _gridWidth,
        targetHeight: _gridHeight,
        maxColors: _maxColors,
      );
      setState(() {
        _previewData = converted;
        _errorText = null;
      });
    } catch (e) {
      setState(() {
        _errorText = s.imageConvertError(e);
      });
    }
  }

  void _applyToEditor(AppStrings s) {
    final preview = _previewData;
    if (preview == null) return;

    final updatedProject = widget.initialProject.copyWith(
      title: _fileName != null
          ? s.importedPatternTitle(_fileName!)
          : widget.initialProject.title,
      gridType: _gridType,
      width: _gridWidth,
      height: _gridHeight,
      grid: preview.grid,
      palette: preview.palette,
      activeRow: 0,
      activeCol: 0,
    );

    Navigator.of(context).pop(updatedProject);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final previewProject = _previewData == null
        ? null
        : widget.initialProject.copyWith(
            gridType: _gridType,
            width: _gridWidth,
            height: _gridHeight,
            grid: _previewData!.grid,
            palette: _previewData!.palette,
            showBookmark: false,
          );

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
        title: Text(
          s.imageImportTitle,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton.icon(
              onPressed: _previewData == null ? null : () => _applyToEditor(s),
              style: FilledButton.styleFrom(
                backgroundColor: _activeAccent,
                foregroundColor: _activeText,
                disabledBackgroundColor: Colors.black12,
                disabledForegroundColor: Colors.black38,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.check, size: 18),
              label: Text(s.useInEditorButton),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Material(
            color: _panelSurface,
            elevation: 2,
            shadowColor: Colors.black26,
            shape: const Border(
              bottom: BorderSide(color: _borderColor, width: 1.0),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: () => _pickImage(s),
                        style: FilledButton.styleFrom(
                          backgroundColor: _activeAccent,
                          foregroundColor: _activeText,
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.image_search, size: 18),
                        label: Text(s.chooseImageButton),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white70,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _borderColor.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            _fileName ?? s.noImageSelected,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_errorText != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _errorText!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: _activeAccent,
                    title: Text(
                      s.keepPhotoAspectRatio,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      _sourceAspectRatio == null
                          ? s.loadImageForRatio
                          : s.aspectRatioSubtitle(
                              _sourceAspectRatio!.toStringAsFixed(2),
                            ),
                      style: const TextStyle(color: Colors.black54),
                    ),
                    value: _keepAspectRatio,
                    onChanged: (value) {
                      setState(() {
                        _keepAspectRatio = value;
                        if (_keepAspectRatio) {
                          _syncHeightFromWidth();
                        }
                      });
                      if (value) {
                        _recomputePreview(s);
                      }
                    },
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.gridWidthStitches(_gridWidth),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            Slider(
                              activeColor: _activeAccent,
                              inactiveColor: Colors.black26,
                              min: _minDimension.toDouble(),
                              max: _maxDimension.toDouble(),
                              divisions: _maxDimension - _minDimension,
                              value: _gridWidth.toDouble(),
                              onChanged: (v) {
                                setState(() {
                                  _gridWidth = v.round();
                                  _syncHeightFromWidth();
                                });
                              },
                              onChangeEnd: (_) => _recomputePreview(s),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.gridHeightRows(_gridHeight),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            Slider(
                              activeColor: _activeAccent,
                              inactiveColor: Colors.black26,
                              min: _minDimension.toDouble(),
                              max: _maxDimension.toDouble(),
                              divisions: _maxDimension - _minDimension,
                              value: _gridHeight.toDouble(),
                              onChanged: (v) {
                                setState(() {
                                  _gridHeight = v.round();
                                  _syncWidthFromHeight();
                                });
                              },
                              onChangeEnd: (_) => _recomputePreview(s),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.colorCountSliderLabel(_maxColors),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            Slider(
                              activeColor: _activeAccent,
                              inactiveColor: Colors.black26,
                              min: 2,
                              max: 16,
                              divisions: 14,
                              value: _maxColors.toDouble(),
                              onChanged: (v) =>
                                  setState(() => _maxColors = v.round()),
                              onChangeEnd: (_) => _recomputePreview(s),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white70,
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(color: _borderColor, width: 1.0),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<GridType>(
                            value: _gridType,
                            dropdownColor: _panelSurface,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                            items: [
                              for (final t in GridType.values)
                                DropdownMenuItem(
                                  value: t,
                                  child: Text(_gridTypeLabel(t, s)),
                                ),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _gridType = val);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: previewProject == null
                ? Center(
                    child: Text(
                      s.selectPhotoPlaceholder,
                      style: const TextStyle(color: Colors.black54),
                    ),
                  )
                : RepaintBoundary(
                    child: PatternGridCanvas(
                      project: previewProject,
                      selectedColorIndex: 0,
                      activeTool: GridTool.view,
                      showSymbols: false,
                      onCellTapOrDrag: (_, __) {},
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}