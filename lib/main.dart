import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'screens/ocr_scanner_screen.dart';
import 'services/database_service.dart';

List<CameraDescription> globalCameras = [];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    globalCameras = await availableCameras();
  } catch (e) {
    print("Camera check warning: $e");
  }

  final dbService = DatabaseService();
  await dbService.initDatabase();

  runApp(MaterialApp(
    theme: ThemeData.dark(useMaterial3: true),
    debugShowCheckedModeBanner: false,
    home: OcrScannerScreen(availableCameras: globalCameras, dbService: dbService),
  ));
}
