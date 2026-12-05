import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class RegistrationPlateOcrDataSource {
  const RegistrationPlateOcrDataSource();

  Future<List<String>> read(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(path),
      );
      return [
        for (final block in result.blocks) ...[
          for (final line in block.lines) line.text,
          if (block.lines.length > 1) block.text,
        ],
      ];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    } finally {
      try {
        await recognizer.close();
      } on PlatformException {
        // The native engine may have failed to initialize.
      } on MissingPluginException {
        // OCR is unavailable on this host.
      }
    }
  }
}
