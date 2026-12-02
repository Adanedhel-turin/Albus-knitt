import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../models/palette_item.dart';

class ConvertedPatternData {
  final List<PaletteItem> palette;
  final List<List<int>> grid;

  const ConvertedPatternData({
    required this.palette,
    required this.grid,
  });
}

class ImageToPatternService {
  static const List<String> _defaultSymbols = [
    '●', '×', '▲', '◆', '■', '★', '✦', '✚',
    '◈', '▼', '⬟', '❖', '◉', '✱', '⬢', '✧',
  ];

  /// Převede obrázek (PNG/JPG/WEBP...) na 2D mřížku indexů barev a paletu.
  /// [targetWidth] a [targetHeight] určují hrubost vzoru (počet ok/stehů/korálků).
  /// [maxColors] určuje maximální počet barev ve výsledném vzoru.
  ConvertedPatternData convertBytesToGrid({
    required Uint8List imageBytes,
    required int targetWidth,
    required int targetHeight,
    required int maxColors,
    int kmeansIterations = 10,
  }) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw ArgumentError('Nepodařilo se načíst obrázek.');
    }

    final safeWidth = math.max(1, targetWidth);
    final safeHeight = math.max(1, targetHeight);
    final safeColors = math.max(1, math.min(maxColors, 32));

    // Zmenšení na přesný počet buněk mřížky
    final resized = img.copyResize(
      decoded,
      width: safeWidth,
      height: safeHeight,
      interpolation: img.Interpolation.average,
    );

    final pixels = <_Rgb>[];
    for (int y = 0; y < safeHeight; y++) {
      for (int x = 0; x < safeWidth; x++) {
        final p = resized.getPixel(x, y);
        pixels.add(
          _Rgb(
            p.r.toDouble(),
            p.g.toDouble(),
            p.b.toDouble(),
          ),
        );
      }
    }

    final centroids = _runKMeans(
      pixels: pixels,
      k: safeColors,
      iterations: kmeansIterations,
    );

    final palette = List<PaletteItem>.generate(centroids.length, (index) {
      final c = centroids[index];
      return PaletteItem(
        id: 'img_c_${index + 1}',
        name: 'Barva ${index + 1}',
        color: Color.fromARGB(
          255,
          c.r.round().clamp(0, 255),
          c.g.round().clamp(0, 255),
          c.b.round().clamp(0, 255),
        ),
        symbol: _defaultSymbols[index % _defaultSymbols.length],
      );
    });

    final grid = List.generate(safeHeight, (y) {
      return List.generate(safeWidth, (x) {
        final px = pixels[y * safeWidth + x];
        return _nearestCentroidIndex(px, centroids);
      });
    });

    return ConvertedPatternData(palette: palette, grid: grid);
  }

  List<_Rgb> _runKMeans({
    required List<_Rgb> pixels,
    required int k,
    required int iterations,
  }) {
    if (pixels.isEmpty) {
      return [const _Rgb(200, 200, 200)];
    }

    // Výběr počátečních středů rovnoměrně napříč pixely
    final centroids = <_Rgb>[];
    for (int i = 0; i < k; i++) {
      final idx = ((i * pixels.length) / k).floor().clamp(0, pixels.length - 1);
      centroids.add(pixels[idx]);
    }

    for (int iter = 0; iter < iterations; iter++) {
      final sumR = List<double>.filled(k, 0);
      final sumG = List<double>.filled(k, 0);
      final sumB = List<double>.filled(k, 0);
      final counts = List<int>.filled(k, 0);

      for (final px in pixels) {
        final cIdx = _nearestCentroidIndex(px, centroids);
        sumR[cIdx] += px.r;
        sumG[cIdx] += px.g;
        sumB[cIdx] += px.b;
        counts[cIdx] += 1;
      }

      for (int i = 0; i < k; i++) {
        if (counts[i] > 0) {
          centroids[i] = _Rgb(
            sumR[i] / counts[i],
            sumG[i] / counts[i],
            sumB[i] / counts[i],
          );
        }
      }
    }

    return centroids;
  }

  int _nearestCentroidIndex(_Rgb px, List<_Rgb> centroids) {
    int bestIndex = 0;
    double bestDist = double.infinity;

    for (int i = 0; i < centroids.length; i++) {
      final c = centroids[i];
      final dr = px.r - c.r;
      final dg = px.g - c.g;
      final db = px.b - c.b;
      final dist = dr * dr + dg * dg + db * db;
      if (dist < bestDist) {
        bestDist = dist;
        bestIndex = i;
      }
    }
    return bestIndex;
  }
}

class _Rgb {
  final double r;
  final double g;
  final double b;

  const _Rgb(this.r, this.g, this.b);
}