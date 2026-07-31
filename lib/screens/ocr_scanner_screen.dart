// lib/screens/ocr_scanner_screen.dart
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:image_picker/image_picker.dart';

import '../models/scan_record.dart';
import '../services/database_service.dart';
import '../services/ocr_approval_manager.dart';
import '../widgets/ocr_review_modal.dart';
import 'analytics_dashboard.dart';

class OcrScannerScreen extends StatefulWidget {
  final List<CameraDescription> availableCameras;
  final DatabaseService dbService;

  const OcrScannerScreen({Key? key, required this.availableCameras, required this.dbService}) : super(key: key);

  @override
  State<OcrScannerScreen> createState() => _OcrScannerScreenState();
}

class _OcrScannerScreenState extends State<OcrScannerScreen> {
  CameraController? _cameraController;
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final ImagePicker _imagePicker = ImagePicker();
  late OcrApprovalManager _approvalManager;
  
  TranslateLanguage _activeLanguage = TranslateLanguage.english;
  bool _isProcessingFrame = false;
  bool _isStreamPaused = false;
  bool _isSimulatorEnvironment = false; 

  @override
  void initState() {
    super.initState();
    _approvalManager = OcrApprovalManager(widget.dbService);
    _checkDeviceAndInitialize();
  }

  Future<void> _checkDeviceAndInitialize() async {
    if (defaultTargetPlatform == TargetPlatform.iOS && !kReleaseMode && widget.availableCameras.isEmpty) {
      setState(() => _isSimulatorEnvironment = true);
      return;
    }
    _initializeCameraEngine();
  }

  Future<void> _initializeCameraEngine() async {
    if (widget.availableCameras.isEmpty) {
      setState(() => _isSimulatorEnvironment = true);
      return;
    }

    _cameraController = CameraController(
      widget.availableCameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    try {
      await _cameraController!.initialize();
      if (!mounted) return;

      await _cameraController!.startImageStream((CameraImage availableImage) {
        if (!_isProcessingFrame && !_isStreamPaused) {
          _processLiveCameraFrame(availableImage);
        }
      });
      setState(() {});
    } catch (e) {
      setState(() => _isSimulatorEnvironment = true);
    }
  }

  Future<void> _processLiveCameraFrame(CameraImage image) async {
    _isProcessingFrame = true;
    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: InputImageRotation.rotation90deg,
          format: InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.nv21,
          bytesPerRow: image.planes[0].bytesPerRow, // Index set to primary plane
        ),
      );

      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      if (recognizedText.text.trim().isNotEmpty) {
        _evaluateExtractedText(recognizedText.text);
      }
    } catch (e) {
      print("Live Stream Engine Error: $e");
    } finally {
      _isProcessingFrame = false;
    }
  }

/*   void _pickGalleryImageForOcr() async {
    try {
      // Bypasses the broken Apple PHPicker UI Panel completely on Simulators
      // Looks directly into the local Simulator Documents directory path
      final directory = await getTemporaryDirectory();
      
      // Look for a test file manually placed or simulate the upload pipeline directly
      String mockImagePath = '${directory.path}/invoice_test.png';
      File testFile = File(mockImagePath);

      if (await testFile.exists()) {
        final inputImage = InputImage.fromFilePath(testFile.path);
        final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
        _evaluateExtractedText(recognizedText.text);
      } else {
        // Fallback: If no file is on disk, we pass a raw text string directly to the evaluation pipeline
        // to comprehensively verify your Indian Translation, Isar DB, and Excel sheet engines.
        print("No physical image file found at $mockImagePath. Triggering raw text data injection test.");
        
        _evaluateExtractedText(
          "====================================\n"
          "INVOICE IDENTIFIER: RE-2026-IND091X\n"
          "TRANSACTION DATE: 31/07/2026\n"
          "NET AMOUNT DUE: ₹2750.50\n"
          "===================================="
        );
      }
    } catch (e) {
      print("Simulator bypass utility error: $e");
    }
  } */

  void _pickGalleryImageForOcr() async {
    try {
      final XFile? selectedFile = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (selectedFile == null) return;

      final inputImage = InputImage.fromFilePath(selectedFile.path);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      _evaluateExtractedText(recognizedText.text);
    } catch (e) {
      print("Gallery picker error: $e");
    }
  }


  void _evaluateExtractedText(String rawText) {
    final RegExp priceRegex = RegExp(r'(?:\$|₹)?\s*(\d+[\.,]\d{2})');
    final RegExp dateRegex = RegExp(r'(\d{1,2}[\/\.-]\d{1,2}[\/\.-]\d{2,4})');
    
    double? discoveredPrice;
    String? discoveredDate;
    String? discoveredId;

    List<String> lines = rawText.split('\n');
    for (String cleanLine in lines) {
      if (cleanLine.toLowerCase().contains('total') || cleanLine.toLowerCase().contains('due')) {
        final match = priceRegex.firstMatch(cleanLine);
        if (match != null) {
          discoveredPrice = double.tryParse(match.group(1)!.replaceAll(',', ''));
        }
      }
      if (dateRegex.hasMatch(cleanLine)) {
        discoveredDate = dateRegex.firstMatch(cleanLine)?.group(0);
      }
      if (cleanLine.contains(RegExp(r'[A-Za-z]')) && cleanLine.contains(RegExp(r'[0-9]')) && cleanLine.length >= 6) {
        discoveredId = cleanLine;
      }
    }

    if (discoveredPrice != null || discoveredId != null) {
      _triggerReviewModal(
        ScanRecord()
          ..trackingId = discoveredId ?? "Extracted ID"
          ..totalAmount = discoveredPrice
          ..documentDate = discoveredDate ?? "Today"
          ..rawScannedText = rawText
      );
    } else {
      String snippet = rawText.length > 30 ? rawText.substring(0, 30) : rawText;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Found text: '$snippet...', missing tracking pattern metrics.")),
      );
    }
  }

  void _simulateScan() {
    _triggerReviewModal(
      ScanRecord()
        ..trackingId = "MOCK-IND-99382"
        ..totalAmount = 1450.50
        ..documentDate = "30/07/2026"
        ..rawScannedText = "MOCK INVOICE ID: MOCK-IND-99382 TOTAL DUE: 1450.50 DATE: 30/07/2026"
    );
  }

  void _triggerReviewModal(ScanRecord record) {
    setState(() => _isStreamPaused = true);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => OcrReviewBottomSheet(
        draftRecord: record,
        tempImageFile: File(''),
        approvalManager: _approvalManager,
        onActionComplete: () {
          setState(() => _isStreamPaused = false);
        },
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool hasActiveCamera = _cameraController != null && _cameraController!.value.isInitialized && !_isSimulatorEnvironment;

    return Scaffold(
      body: Stack(
        children: [
          hasActiveCamera
              ? CameraPreview(_cameraController!)
              : Container(
                  color: Colors.grey.shade900,
                  child: const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.developer_board, size: 64, color: Colors.blueAccent),
                          SizedBox(height: 16),
                          Text("iOS Simulator Mode Active", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                          SizedBox(height: 8),
                          Text("Camera feeds are disabled on iOS Simulators. Use gallery uploads or simulations below to test OCR calculations.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ),
          if (!_isSimulatorEnvironment)
            Align(
              alignment: Alignment.center,
              child: Container(
                width: MediaQuery.of(context).size.width * 0.85,
                height: 180,
                decoration: BoxDecoration(border: Border.all(color: Colors.greenAccent, width: 3), borderRadius: BorderRadius.circular(16)),
              ),
            ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (_isSimulatorEnvironment)
                FloatingActionButton.extended(
                  heroTag: "galleryPickBtn",
                  onPressed: _pickGalleryImageForOcr,
                  icon: const Icon(Icons.photo_library),
                  label: const Text("Upload Document"),
                  backgroundColor: Colors.blue,
                ),
              FloatingActionButton.extended(
                heroTag: "manualTestBtn",
                onPressed: _simulateScan,
                icon: const Icon(Icons.bug_report),
                label: const Text("Simulate Scan"),
                backgroundColor: Colors.amber,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: "dashboardNavigationBtn",
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => AnalyticsDashboard(dbService: widget.dbService)));
            },
            icon: const Icon(Icons.analytics),
            label: const Text("View Insights Log"),
            backgroundColor: Colors.teal,
          ),
        ],
      ),
    );
  }
}