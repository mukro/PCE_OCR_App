import 'dart:io';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import '../models/scan_record.dart';
import 'database_service.dart';

class OcrApprovalManager {
  final DatabaseService _dbService;
  final OnDeviceTranslator _translator = OnDeviceTranslator(
    sourceLanguage: TranslateLanguage.english,
    targetLanguage: TranslateLanguage.spanish, // Set target translation language natively
  );

  OcrApprovalManager(this._dbService);

  Future<String> translateText(String sourceText) async {
    if (sourceText.isEmpty) return '';
    try {
      return await _translator.translateText(sourceText);
    } catch (e) {
      return "Translation Error: $e";
    }
  }

  Future<void> approveAndPersistData({
    required ScanRecord record,
    required File? temporaryImageFile,
  }) async {
    try {
      await _dbService.saveRecord(record);
    } finally {
      if (temporaryImageFile != null) {
        await _deleteTemporaryFile(temporaryImageFile);
      }
    }
  }

  Future<void> rejectAndDiscardData(File? temporaryImageFile) async {
    if (temporaryImageFile != null) {
      await _deleteTemporaryFile(temporaryImageFile);
    }
  }

  Future<void> _deleteTemporaryFile(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      print("Error cleaning transient file asset: $e");
    }
  }

  void dispose() {
    _translator.close();
  }
}
