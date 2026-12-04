import 'dart:typed_data';
import 'package:printing/printing.dart';

Future<String?> platformSavePdfBytes({
  required Uint8List bytes,
  required String fileName,
}) async {
  await Printing.layoutPdf(
    onLayout: (_) async => bytes,
    name: fileName,
  );
  return 'Otevřen náhled / export PDF ($fileName)';
}