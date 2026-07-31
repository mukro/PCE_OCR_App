// lib/widgets/language_selector_sheet.dart
import 'package:flutter/material.dart';
import 'package:google_ml_kit/google_ml_kit.dart';

import '../services/translation_manager.dart';

class LanguageSelectorSheet extends StatefulWidget {
  final TranslateLanguage currentLanguage;
  final Function(TranslateLanguage) onLanguageSelected;

  const LanguageSelectorSheet({
    Key? key,
    required this.currentLanguage,
    required this.onLanguageSelected,
  }) : super(key: key);

  @override
  State<LanguageSelectorSheet> createState() => _LanguageSelectorSheetState();
}

class _LanguageSelectorSheetState extends State<LanguageSelectorSheet> {
  final TranslationManager _translationManager = TranslationManager();
  String? _downloadingLanguageName;

  void _handleLanguageTap(String name, TranslateLanguage language) async {
    setState(() {
      _downloadingLanguageName = name;
    });

    try {
      bool success = await _translationManager.checkOrDownloadLanguage(language);
      if (success && mounted) {
        widget.onLanguageSelected(language);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Model download failed: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _downloadingLanguageName = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(color: Colors.grey.shade600, borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 16),
          const Text("Select Indian Language Target", textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: TranslationManager.indianLanguages.length,
              itemBuilder: (context, index) {
                String name = TranslationManager.indianLanguages.keys.elementAt(index);
                TranslateLanguage targetLang = TranslationManager.indianLanguages.values.elementAt(index);
                bool isSelected = widget.currentLanguage == targetLang;
                bool isDownloading = _downloadingLanguageName == name;

                return ListBody(
                  children: [
                    ListTile(
                      title: Text(name, style: TextStyle(color: isSelected ? Colors.tealAccent : Colors.white)),
                      trailing: isDownloading 
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(isSelected ? Icons.check_circle : Icons.download_for_offline, color: isSelected ? Colors.teal : Colors.grey),
                      onTap: isDownloading ? null : () => _handleLanguageTap(name, targetLang),
                    ),
                    const Divider(height: 1),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
