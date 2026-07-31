import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrTextParser {
  static List<String> getCleanedLines(RecognizedText recognizedText) {
    List<String> linesList = [];
    for (TextBlock block in recognizedText.blocks) {
      for (TextLine line in block.lines) {
        String lineText = line.text.trim();
        if (lineText.isNotEmpty) {
          linesList.add(lineText);
        }
      }
    }
    return linesList;
  }

  static List<String> cleanRawLines(List<String> rawLines) {
    return rawLines.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }

  static double? extractTotalAmount(List<String> lines) {
    final RegExp priceRegex = RegExp(r'(?:\\$|€|£)?\s*(\d+[\.,]\d{2})');
    for (String line in lines) {
      if (line.toLowerCase().contains('total') || line.toLowerCase().contains('due') || line.toLowerCase().contains('amount')) {
        final match = priceRegex.firstMatch(line);
        if (match != null) {
          String cleanNumber = match.group(1)!.replaceAll(',', '');
          return double.tryParse(cleanNumber);
        }
      }
    }
    return null;
  }

  static String? extractDate(List<String> lines) {
    final RegExp dateRegex = RegExp(r'(\d{1,4}[\/\.-]\d{1,2}[\/\.-]\d{2,4})');
    for (String line in lines) {
      final match = dateRegex.firstMatch(line);
      if (match != null) {
        return match.group(0);
      }
    }
    return null;
  }

  static String? extractSerialNumber(List<String> lines, int requiredLength) {
    for (String line in lines) {
      List<String> words = line.split(RegExp(r'\s+'));
      for (String word in words) {
        String cleanWord = word.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
        if (cleanWord.length == requiredLength && 
            cleanWord.contains(RegExp(r'[A-Za-z]')) && 
            cleanWord.contains(RegExp(r'[0-9]'))) {
          return cleanWord.toUpperCase();
        }
      }
    }
    return null;
  }
}
