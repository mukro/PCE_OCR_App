import 'dart:io';
import 'package:flutter/material.dart';
import '../models/scan_record.dart';
import '../services/ocr_approval_manager.dart';

class OcrReviewBottomSheet extends StatefulWidget {
  final ScanRecord draftRecord;
  final File? tempImageFile;
  final OcrApprovalManager approvalManager;
  final VoidCallback onActionComplete;

  const OcrReviewBottomSheet({
    Key? key,
    required this.draftRecord,
    required this.tempImageFile,
    required this.approvalManager,
    required this.onActionComplete,
  }) : super(key: key);

  @override
  State<OcrReviewBottomSheet> createState() => _OcrReviewBottomSheetState();
}

class _OcrReviewBottomSheetState extends State<OcrReviewBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _idController;
  late TextEditingController _amountController;
  late TextEditingController _dateController;
  
  String _translatedText = "Translating text...";
  bool _isTranslating = true;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController(text: widget.draftRecord.trackingId ?? '');
    _amountController = TextEditingController(
      text: widget.draftRecord.totalAmount != null ? widget.draftRecord.totalAmount!.toStringAsFixed(2) : '',
    );
    _dateController = TextEditingController(text: widget.draftRecord.documentDate ?? '');
    _performTranslation();
  }

  Future<void> _performTranslation() async {
    String textToTranslate = "ID: ${_idController.text}. Total: ${_amountController.text}. Date: ${_dateController.text}";
    String output = await widget.approvalManager.translateText(textToTranslate);
    if (mounted) {
      setState(() {
        _translatedText = output;
        _isTranslating = false;
      });
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _handleApprove() async {
    if (_formKey.currentState!.validate()) {
      widget.draftRecord.trackingId = _idController.text.trim();
      widget.draftRecord.totalAmount = double.tryParse(_amountController.text.trim());
      widget.draftRecord.documentDate = _dateController.text.trim();
      widget.draftRecord.translatedText = _translatedText;

      await widget.approvalManager.approveAndPersistData(
        record: widget.draftRecord,
        temporaryImageFile: widget.tempImageFile,
      );

      if (mounted) Navigator.pop(context);
      widget.onActionComplete();
    }
  }

  void _handleDiscard() async {
    await widget.approvalManager.rejectAndDiscardData(widget.tempImageFile);
    if (mounted) Navigator.pop(context);
    widget.onActionComplete();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardPadding = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 20 + keyboardPadding),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(10)))),
              const SizedBox(height: 16),
              const Text("Review Scanned Data", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              TextFormField(controller: _idController, decoration: const InputDecoration(labelText: "Tracking / Serial ID", prefixIcon: Icon(Icons.tag), border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextFormField(controller: _amountController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: "Total Amount (\$)", prefixIcon: Icon(Icons.attach_money), border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextFormField(controller: _dateController, decoration: const InputDecoration(labelText: "Document Date", prefixIcon: Icon(Icons.calendar_today), border: OutlineInputBorder())),
              const SizedBox(height: 16),
              
              // Local Target On-Device Translation Segment Box 
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.blueGrey.withOpacity(0.2), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.blueGrey)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("On-Device Spanish Translation Preview:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.cyanAccent, fontSize: 12)),
                    const SizedBox(height: 6),
                    _isTranslating ? const LinearProgressIndicator() : Text(_translatedText, style: const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _handleDiscard,
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      label: const Text("Discard", style: TextStyle(color: Colors.red)),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _handleApprove,
                      icon: const Icon(Icons.check, color: Colors.white),
                      label: const Text("Approve & Save", style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
