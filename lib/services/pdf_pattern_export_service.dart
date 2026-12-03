import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/grid_type.dart';
import '../models/pattern_project.dart';

class PdfPatternExportService {
  String _gridTypeLabel(GridType type) {
    switch (type) {
      case GridType.square:
        return 'Ctverce (vysivka)';
      case GridType.knitting:
        return 'Pleteni';
      case GridType.peyote:
        return 'Rokajl (peyote)';
    }
  }

  String _asciiSafe(String input) {
    const map = {
      'á': 'a', 'č': 'c', 'ď': 'd', 'é': 'e', 'ě': 'e', 'í': 'i',
      'ň': 'n', 'ó': 'o', 'ř': 'r', 'š': 's', 'ť': 't', 'ú': 'u',
      'ů': 'u', 'ý': 'y', 'ž': 'z',
      'Á': 'A', 'Č': 'C', 'Ď': 'D', 'É': 'E', 'Ě': 'E', 'Í': 'I',
      'Ň': 'N', 'Ó': 'O', 'Ř': 'R', 'Š': 'S', 'Ť': 'T', 'Ú': 'U',
      'Ů': 'U', 'Ý': 'Y', 'Ž': 'Z',
    };
    final sb = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      final mapped = map[ch] ?? ch;
      final code = mapped.codeUnitAt(0);
      if (mapped.length == 1 &&
          ((code >= 32 && code <= 126) || (code >= 160 && code <= 255))) {
        sb.write(mapped);
      } else {
        sb.write('*');
      }
    }
    return sb.toString();
  }

  PdfColor _toPdfColor(Color color) {
    final r = (color.r * 255).round().clamp(0, 255) / 255.0;
    final g = (color.g * 255).round().clamp(0, 255) / 255.0;
    final b = (color.b * 255).round().clamp(0, 255) / 255.0;
    return PdfColor(r, g, b);
  }

  bool _drawVectorSymbol(
    PdfGraphics canvas,
    PdfFont boldFont,
    String symbol,
    double x,
    double bottomY,
    double w,
    double h,
    PdfColor ink, {
    bool compact = false,
  }) {
    final s = symbol.trim();
    if (s.isEmpty) return false;

    final cx = x + w * 0.5;
    final cy = bottomY + h * 0.5;
    final radius = math.min(w, h) * (compact ? 0.20 : 0.28);
    final strokeW = compact
        ? math.max(0.45, math.min(w, h) * 0.10)
        : math.max(0.65, math.min(w, h) * 0.13);

    canvas
      ..setStrokeColor(ink)
      ..setFillColor(ink)
      ..setLineWidth(strokeW);

    if (s == '●' || s == '◉' || s == '◈') {
      canvas
        ..drawEllipse(cx, cy, radius, radius)
        ..fillPath();
      return true;
    }

    if (s == '×' || s == '✕' || s == '✖') {
      canvas
        ..drawLine(cx - radius, cy - radius, cx + radius, cy + radius)
        ..strokePath()
        ..drawLine(cx - radius, cy + radius, cx + radius, cy - radius)
        ..strokePath();
      return true;
    }

    if (s == '+' || s == '✚') {
      canvas
        ..drawLine(cx, cy - radius, cx, cy + radius)
        ..strokePath()
        ..drawLine(cx - radius, cy, cx + radius, cy)
        ..strokePath();
      return true;
    }

    if (s == '▲') {
      canvas
        ..moveTo(cx, cy + radius)
        ..lineTo(cx - radius, cy - radius)
        ..lineTo(cx + radius, cy - radius)
        ..closePath()
        ..fillPath();
      return true;
    }

    if (s == '▼') {
      canvas
        ..moveTo(cx, cy - radius)
        ..lineTo(cx - radius, cy + radius)
        ..lineTo(cx + radius, cy + radius)
        ..closePath()
        ..fillPath();
      return true;
    }

    if (s == '◆') {
      canvas
        ..moveTo(cx, cy + radius * 1.15)
        ..lineTo(cx + radius * 1.15, cy)
        ..lineTo(cx, cy - radius * 1.15)
        ..lineTo(cx - radius * 1.15, cy)
        ..closePath()
        ..fillPath();
      return true;
    }

    if (s == '■' || s == '⬟' || s == '❖') {
      canvas
        ..drawRect(cx - radius, cy - radius, radius * 2, radius * 2)
        ..fillPath();
      return true;
    }

    if (s == '★' || s == '✦' || s == '✧') {
      canvas
        ..drawLine(cx, cy - radius * 1.15, cx, cy + radius * 1.15)
        ..strokePath()
        ..drawLine(cx - radius * 1.15, cy, cx + radius * 1.15, cy)
        ..strokePath()
        ..drawLine(
          cx - radius * 0.85,
          cy - radius * 0.85,
          cx + radius * 0.85,
          cy + radius * 0.85,
        )
        ..strokePath()
        ..drawLine(
          cx - radius * 0.85,
          cy + radius * 0.85,
          cx + radius * 0.85,
          cy - radius * 0.85,
        )
        ..strokePath();
      return true;
    }

    final safeText = _asciiSafe(s);
    if (safeText.isNotEmpty) {
      final fSize = (math.min(w, h) * 0.58).clamp(4.5, 11.0);
      canvas.drawString(
        boldFont,
        fSize,
        safeText,
        x + w * 0.25,
        bottomY + (h - fSize) * 0.45,
      );
      return true;
    }

    return false;
  }

  Map<int, int> _countUsage(PatternProject project) {
    final counts = <int, int>{};
    for (final row in project.grid) {
      for (final cell in row) {
        if (cell >= 0 && cell < project.palette.length) {
          counts[cell] = (counts[cell] ?? 0) + 1;
        }
      }
    }
    return counts;
  }

  Future<String?> exportProjectToPdf(
    PatternProject project, {
    bool showSymbols = true,
  }) async {
    final doc = pw.Document();
    final boldFont = PdfFont.helveticaBold(doc.document);
    final usage = _countUsage(project);
    final totalCells = project.width * project.height;
    int emptyCells = 0;
    for (final row in project.grid) {
      for (final cell in row) {
        if (cell < 0 || cell >= project.palette.length) {
          emptyCells++;
        }
      }
    }
    final filledCells = totalCells - emptyCells;

    final isWidePattern = project.width > project.height * 1.2;
    final pageFormat =
        isWidePattern ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(24),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        _asciiSafe(project.title),
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Technika: ${_gridTypeLabel(project.gridType)}  |  Rozmer: ${project.width} x ${project.height}  |  Vyplneno: $filledCells / $totalCells',
                        style: const pw.TextStyle(
                          fontSize: 9.5,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Pracovni list vzoru',
                    style: const pw.TextStyle(
                      fontSize: 9.5,
                      color: PdfColors.grey600,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 0.8, color: PdfColors.grey400),
              pw.SizedBox(height: 10),
              pw.Expanded(
                child: pw.Center(
                  child: pw.LayoutBuilder(
                    builder: (context, constraints) {
                      final availW = constraints!.maxWidth;
                      final availH = constraints.maxHeight;

                      const rowHeaderW = 18.0;
                      const colHeaderH = 14.0;
                      const peyoteExtraCols = 0.5;

                      final extraCols =
                          project.gridType == GridType.peyote ? peyoteExtraCols : 0.0;
                      final usableW = math.max(40.0, availW - rowHeaderW);
                      final usableH = math.max(40.0, availH - colHeaderH);

                      final aspect = project.gridType == GridType.knitting
                          ? project.cellAspectRatio
                          : (project.gridType == GridType.peyote ? 0.9 : 1.0);

                      double cellH = math.min(
                        usableH / project.height,
                        usableW / ((project.width + extraCols) * aspect),
                      );
                      cellH = cellH.clamp(4.0, 26.0);
                      final cellW = cellH * aspect;

                      final totalGridW =
                          rowHeaderW + (project.width + extraCols) * cellW;
                      final totalGridH =
                          colHeaderH + project.height * cellH;

                      return pw.SizedBox(
                        width: totalGridW,
                        height: totalGridH,
                        child: pw.CustomPaint(
                          painter: (PdfGraphics canvas, PdfPoint size) {
                            final h = size.y;

                            canvas
                              ..setFillColor(PdfColors.white)
                              ..drawRect(0, 0, size.x, size.y)
                              ..fillPath();

                            canvas
                              ..setFillColor(PdfColor.fromHex('F3F4F6'))
                              ..drawRect(
                                0,
                                h - colHeaderH,
                                rowHeaderW,
                                colHeaderH,
                              )
                              ..fillPath()
                              ..setStrokeColor(PdfColors.grey500)
                              ..setLineWidth(0.5)
                              ..drawRect(
                                0,
                                h - colHeaderH,
                                rowHeaderW,
                                colHeaderH,
                              )
                              ..strokePath();

                            final colNumSize =
                                math.min(cellW * 0.58, colHeaderH * 0.62)
                                    .clamp(4.5, 8.5);

                            for (int c = 0; c < project.width; c++) {
                              final x = rowHeaderW + c * cellW;
                              final topY = h - colHeaderH;

                              canvas
                                ..setFillColor(PdfColor.fromHex('F3F4F6'))
                                ..drawRect(x, topY, cellW, colHeaderH)
                                ..fillPath()
                                ..setStrokeColor(
                                  ((c + 1) % 10 == 0)
                                      ? PdfColors.grey800
                                      : PdfColors.grey400,
                                )
                                ..setLineWidth(
                                  ((c + 1) % 10 == 0) ? 0.9 : 0.4,
                                )
                                ..drawRect(x, topY, cellW, colHeaderH)
                                ..strokePath();

                              if (cellW >= 5.0) {
                                final label = '${c + 1}';
                                canvas
                                  ..setFillColor(PdfColors.grey800)
                                  ..drawString(
                                    boldFont,
                                    colNumSize,
                                    label,
                                    x + 1.0,
                                    topY + (colHeaderH - colNumSize) * 0.45,
                                  );
                              }
                            }

                            final rowNumSize =
                                (cellH * 0.68).clamp(4.5, 8.5);

                            for (int r = 0; r < project.height; r++) {
                              final cellBottomY =
                                  h - colHeaderH - (r + 1) * cellH;

                              canvas
                                ..setFillColor(PdfColor.fromHex('F3F4F6'))
                                ..drawRect(
                                  0,
                                  cellBottomY,
                                  rowHeaderW,
                                  cellH,
                                )
                                ..fillPath()
                                ..setStrokeColor(
                                  ((r + 1) % 10 == 0)
                                      ? PdfColors.grey800
                                      : PdfColors.grey400,
                                )
                                ..setLineWidth(
                                  ((r + 1) % 10 == 0) ? 0.9 : 0.4,
                                )
                                ..drawRect(
                                  0,
                                  cellBottomY,
                                  rowHeaderW,
                                  cellH,
                                )
                                ..strokePath();

                              final rLabel = '${r + 1}';
                              canvas
                                ..setFillColor(PdfColors.grey800)
                                ..drawString(
                                  boldFont,
                                  rowNumSize,
                                  rLabel,
                                  2.0,
                                  cellBottomY + (cellH - rowNumSize) * 0.45,
                                );

                              final offsetX =
                                  (project.gridType == GridType.peyote && r.isOdd)
                                      ? cellW * 0.5
                                      : 0.0;

                              for (int c = 0; c < project.width; c++) {
                                final x = rowHeaderW + offsetX + c * cellW;
                                final colorIdx = project.grid[r][c];

                                if (colorIdx >= 0 &&
                                    colorIdx < project.palette.length) {
                                  final item = project.palette[colorIdx];
                                  canvas
                                    ..setFillColor(_toPdfColor(item.color))
                                    ..drawRect(x, cellBottomY, cellW, cellH)
                                    ..fillPath();

                                  if (showSymbols &&
                                      item.symbol.isNotEmpty &&
                                      cellH >= 5.0 &&
                                      cellW >= 5.0) {
                                    final isDark =
                                        ThemeData.estimateBrightnessForColor(
                                                item.color) ==
                                            Brightness.dark;
                                    _drawVectorSymbol(
                                      canvas,
                                      boldFont,
                                      item.symbol,
                                      x,
                                      cellBottomY,
                                      cellW,
                                      cellH,
                                      isDark
                                          ? PdfColors.white
                                          : PdfColors.black,
                                      compact: true,
                                    );
                                  }
                                }

                                final isMajor =
                                    ((r + 1) % 10 == 0) || ((c + 1) % 10 == 0);
                                canvas
                                  ..setStrokeColor(
                                    isMajor
                                        ? PdfColors.grey800
                                        : PdfColors.grey400,
                                  )
                                  ..setLineWidth(isMajor ? 0.85 : 0.35)
                                  ..drawRect(x, cellBottomY, cellW, cellH)
                                  ..strokePath();
                              }
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Divider(thickness: 0.8, color: PdfColors.grey400),
              pw.SizedBox(height: 6),
              pw.Text(
                'Seznam barev a pocet policek:',
                style: pw.TextStyle(
                  fontSize: 10.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  for (int i = 0; i < project.palette.length; i++) ...[
                    pw.Builder(builder: (context) {
                      final item = project.palette[i];
                      final count = usage[i] ?? 0;
                      final pct = filledCells > 0
                          ? (count * 100 / filledCells)
                          : 0.0;
                      final codePart = item.materialCode.isNotEmpty
                          ? ' [${_asciiSafe(item.materialCode)}]'
                          : '';
                      final isDark =
                          ThemeData.estimateBrightnessForColor(item.color) ==
                              Brightness.dark;

                      return pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            color: PdfColors.grey300,
                            width: 0.6,
                          ),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Row(
                          mainAxisSize: pw.MainAxisSize.min,
                          children: [
                            pw.SizedBox(
                              width: 16,
                              height: 16,
                              child: pw.CustomPaint(
                                painter: (PdfGraphics c, PdfPoint s) {
                                  c
                                    ..setFillColor(_toPdfColor(item.color))
                                    ..drawRect(0, 0, s.x, s.y)
                                    ..fillPath()
                                    ..setStrokeColor(PdfColors.black)
                                    ..setLineWidth(0.6)
                                    ..drawRect(0, 0, s.x, s.y)
                                    ..strokePath();

                                  if (item.symbol.isNotEmpty) {
                                    _drawVectorSymbol(
                                      c,
                                      boldFont,
                                      item.symbol,
                                      0,
                                      0,
                                      s.x,
                                      s.y,
                                      isDark
                                          ? PdfColors.white
                                          : PdfColors.black,
                                    );
                                  }
                                },
                              ),
                            ),
                            pw.SizedBox(width: 6),
                            pw.Text(
                              '${_asciiSafe(item.name)}$codePart: $count ks (${pct.toStringAsFixed(1)} %)',
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  if (emptyCells > 0)
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: PdfColors.grey300,
                          width: 0.6,
                        ),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        'Prazdna pole: $emptyCells ks',
                        style: const pw.TextStyle(
                          fontSize: 8.5,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );

    final bytes = await doc.save();
    final safeFileName =
        '${_asciiSafe(project.title).replaceAll(RegExp(r'[^\w\-]+'), '_')}_pracovni_list.pdf';

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Ulozit pracovni list PDF',
      fileName: safeFileName,
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: bytes,
    );

    if (savedPath != null && savedPath.isNotEmpty) {
      final file = File(savedPath);
      if (!await file.exists()) {
        await file.writeAsBytes(bytes, flush: true);
      }
      return file.path;
    }

    final dir = await getApplicationDocumentsDirectory();
    final fallbackFile = File('${dir.path}${Platform.pathSeparator}$safeFileName');
    await fallbackFile.writeAsBytes(bytes, flush: true);
    return fallbackFile.path;
  }
}