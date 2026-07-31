// lib/services/translation_manager.dart
import 'package:google_ml_kit/google_ml_kit.dart';

class TranslationManager {
  // Directly instantiates the download controller from the umbrella package exports
  final OnDeviceTranslatorModelManager _modelManager = OnDeviceTranslatorModelManager();

  static final Map<String, TranslateLanguage> indianLanguages = {
    "English": TranslateLanguage.english,
    "Hindi (हिंदी)": TranslateLanguage.hindi,
    "Bengali (বাংলা)": TranslateLanguage.bengali,
    "Telugu (తెలుగు)": TranslateLanguage.telugu,
    "Tamil (தமிழ்)": TranslateLanguage.tamil,
    "Marathi (मराठी)": TranslateLanguage.marathi,
    "Gujarati (ગુજરાતી)": TranslateLanguage.gujarati,
  };

  Future<bool> checkOrDownloadLanguage(TranslateLanguage language) async {
    final bool isDownloaded = await _modelManager.isModelDownloaded(language.bcpCode);
    if (!isDownloaded) {
      return await _modelManager.downloadModel(language.bcpCode);
    }
    return true;
  }

  Future<String> translateText(String text, TranslateLanguage target) async {
    if (target == TranslateLanguage.english) return text;
    
    // Aligned to use the correct unified translation API namespace
    final translator = OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.english,
      targetLanguage: target,
    );
    
    try {
      final result = await translator.translateText(text);
      return result;
    } finally {
      translator.close();
    }
  }
}