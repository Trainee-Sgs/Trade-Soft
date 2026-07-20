import 'dart:io';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ReportExportService {
  /// Export tabular data to EXCEL and trigger system share.
  static Future<void> shareExcel({
    required BuildContext context,
    required String title,
    required String fileName,
    required List<String> headers,
    required List<List<dynamic>> rows,
    List<dynamic>? totalRow,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];

      // Add Headers
      sheetObject.appendRow(headers.map((h) => TextCellValue(h)).toList());

      // Add Data Rows
      for (var row in rows) {
        final List<CellValue> rowValues = [];
        for (var cell in row) {
          if (cell is double || cell is int) {
            rowValues.add(DoubleCellValue(cell.toDouble()));
          } else {
            rowValues.add(TextCellValue(cell.toString()));
          }
        }
        sheetObject.appendRow(rowValues);
      }

      // Add Total Row if provided
      if (totalRow != null) {
        final List<CellValue> totalRowValues = [];
        for (var cell in totalRow) {
          if (cell is double || cell is int) {
            totalRowValues.add(DoubleCellValue(cell.toDouble()));
          } else {
            totalRowValues.add(TextCellValue(cell.toString()));
          }
        }
        sheetObject.appendRow(totalRowValues);
      }

      var fileBytes = excel.save();
      final file = File('${dir.path}/$fileName.xlsx');
      await file.writeAsBytes(fileBytes!);

      await Share.shareXFiles(
        [
          XFile(file.path,
              mimeType:
                  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')
        ],
        subject: title,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing Excel: $e')),
        );
      }
    }
  }

  /// Export tabular data to PDF and trigger system share.
  static Future<void> sharePdf({
    required BuildContext context,
    required String title,
    required String fileName,
    required List<String> headers,
    required List<List<String>> rows,
    List<String>? totalRow,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final pdf = pw.Document();

      final data = <List<String>>[...rows];
      if (totalRow != null) {
        data.add(totalRow);
      }

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              context: context,
              headers: headers,
              data: data,
              border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey400),
              headerStyle: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
              cellAlignments: {
                // Default alignment is left, can be customized later if needed
                for (int i = 0; i < headers.length; i++) i: pw.Alignment.centerLeft,
              },
            ),
          ],
        ),
      );

      final file = File('${dir.path}/$fileName.pdf');
      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: title,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing PDF: $e')),
        );
      }
    }
  }
}
