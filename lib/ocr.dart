// lib/ocr.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_ml_kit/google_ml_kit.dart';

/// Extract text from image/PDF using Google ML Kit (on-device OCR)
Future<String> extractText(Uint8List bytes) async {
  // Mock for Windows/Chrome (no ML Kit support)
  if (kIsWeb || (!Platform.isIOS && !Platform.isAndroid)) {
    return '''
MOCK OCR RESULT (for testing):

Merchant: ABC Coffee Shop
Processor: Square
Monthly Volume: 45,320
Effective Rate: 2.9%
Interchange Fees: 1,200
Monthly Savings Potential: 380
    '''.trim();
  }

  try {
    // Write bytes to temp file (ML Kit needs file path)
    final Directory tempDir = await Directory.systemTemp.createTemp();
    final File tempFile = File('${tempDir.path}/statement.jpg');
    await tempFile.writeAsBytes(bytes);

    // Run OCR
    final InputImage inputImage = InputImage.fromFilePath(tempFile.path);
    final TextRecognizer textRecognizer = GoogleMlKit.vision.textRecognizer();
    final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);

    await textRecognizer.close();
    await tempFile.delete();
    await tempDir.delete(recursive: true);

    return recognizedText.text.isEmpty ? 'No text found' : recognizedText.text;
  } catch (e) {
    return 'OCR Error: $e';
  }
}
