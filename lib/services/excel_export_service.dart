// lib/services/excel_export_service.dart
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';

import '../models/scan_record.dart';

class ExcelExportService {
  /// Converts Isar database scanned items into a formatted Excel sheet and saves it
  Future<String?> exportRecordsToExcel(List<ScanRecord> records) async {
    try {
      // 1. Create a blank Excel workbook structure
      var excel = Excel.createExcel();
      
      // Rename default sheet to a custom name
      String sheetName = "Scanned OCR Logs";
      excel.rename(excel.getDefaultSheet()!, sheetName);
      var sheet = excel[sheetName];

      // 2. FIXED: Map headers using TextCellValue wrapper types
      List<CellValue> headers = [
        TextCellValue("Record ID"), 
        TextCellValue("Tracking / Serial ID"), 
        TextCellValue("Total Amount (₹)"), 
        TextCellValue("Document Date"), 
        TextCellValue("Scanned Timestamp"), 
        TextCellValue("Translated Text")
      ];
      
      sheet.appendRow(headers);

      // 3. FIXED: Wrap variables inside exact CellValue primitives to prevent type inconsistencies
      for (var record in records) {
        sheet.appendRow([
          TextCellValue(record.id.toString()),
          TextCellValue(record.trackingId ?? "N/A"),
          DoubleCellValue(record.totalAmount ?? 0.0), // Maps double cleanly
          TextCellValue(record.documentDate ?? "N/A"),
          TextCellValue(record.scannedAt.toString().substring(0, 19)),
          TextCellValue(record.translatedText ?? "N/A")
        ]);
      }

      // 4. Save the file binary payload to device documents folder
      final directory = await getApplicationDocumentsDirectory();
      final String filePath = "${directory.path}/OCR_Export_${DateTime.now().millisecondsSinceEpoch}.xlsx";
      
      final File file = File(filePath);
      final List<int>? fileBytes = excel.save();
      
      if (fileBytes != null) {
        await file.writeAsBytes(fileBytes);
        print("Excel File successfully exported to: $filePath");
        return filePath;
      }
    } catch (e) {
      print("Excel Export Error: $e");
    }
    return null;
  }
}