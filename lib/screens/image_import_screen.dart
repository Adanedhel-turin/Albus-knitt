import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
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

  Future<void> _pickImage() async {
    setState(() => _errorText = null);

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;

    if (bytes == null) {
      setState(
          () => _errorText = 'Nepodařilo se přečíst data vybraného souboru.');
      return;
    }

    final decoded = img.decodeImage(bytes);
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
      setState(() => _errorText = 'Nepodařilo se načíst rozměry obrázku.');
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
    _recomputePreview();
  }

  void _recomputePreview() {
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
        _errorText = 'Chyba při převodu obrázku: $e';
      });
    }
  }

  void _applyToEditor() {
    final preview = _previewData;
    if (preview == null) return;

    final updatedProject = widget.initialProject.copyWith(
      title: _fileName != null ? 'Vzor: $_fileName' : widget.initialProject.title,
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
        title: const Text('Převod fotky na mřížku'),
        actions: [
          TextButton.icon(
            onPressed: _previewData == null ? null : _applyToEditor,
            icon: const Icon(Icons.check),
            label: const Text('Použít v editoru'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.image_search),
                      label: const Text('Vybrat obrázek'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _fileName ?? 'Zatím není vybrán žádný obrázek',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _errorText!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Zachovat poměr stran fotky'),
                  subtitle: Text(
                    _sourceAspectRatio == null
                        ? 'Načti obrázek pro výpočet poměru'
                        : 'Poměr šířka : výška = ${_sourceAspectRatio!.toStringAsFixed(2)} : 1',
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
                      _recomputePreview();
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
                          Text('Šířka mřížky: $_gridWidth ok/stehů'),
                          Slider(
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
                            onChangeEnd: (_) => _recomputePreview(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Výška mřížky: $_gridHeight řad'),
                          Slider(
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
                            onChangeEnd: (_) => _recomputePreview(),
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
                          Text('Počet barev: $_maxColors'),
                          Slider(
                            min: 2,
                            max: 16,
                            divisions: 14,
                            value: _maxColors.toDouble(),
                            onChanged: (v) =>
                                setState(() => _maxColors = v.round()),
                            onChangeEnd: (_) => _recomputePreview(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    DropdownButton<GridType>(
                      value: _gridType,
                      items: const [
                        DropdownMenuItem(
                            value: GridType.square, child: Text('Čtverec')),
                        DropdownMenuItem(
                            value: GridType.knitting, child: Text('Pletení')),
                        DropdownMenuItem(
                            value: GridType.peyote, child: Text('Peyote')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _gridType = val);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: previewProject == null
                ? const Center(
                    child: Text(
                        'Vyber fotku nebo obrázek pro zobrazení náhledu mřížky.'),
                  )
                : PatternGridCanvas(
                    project: previewProject,
                    selectedColorIndex: 0,
                    activeTool: GridTool.draw,
                    showSymbols: false,
                    onCellTapOrDrag: (_, __) {},
                  ),
          ),
        ],
      ),
    );
  }
}