import 'dart:io';
import 'dart:ui' show Rect;
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/receipt_ocr_parser.dart';

/// Layanan pengambilan gambar struk (Kamera / Galeri) dan pemindaian teks
/// OCR sepenuhnya secara on-device menggunakan Google ML Kit (tanpa internet/API).
class ReceiptOcrService {
  ReceiptOcrService({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  /// Membuka Kamera atau Galeri dan mengembalikan path gambar terkompresi
  /// atau `null` jika pengguna membatalkan.
  Future<String?> pickImage({required ImageSource source}) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 2200,
        imageQuality: 82,
      );
      return picked?.path;
    } on PlatformException catch (e) {
      final String code = e.code.toLowerCase();
      if (code.contains('camera') ||
          code.contains('denied') ||
          code.contains('permission')) {
        throw const AppException(AppErrorCode.cameraPermissionDenied);
      }
      throw const AppException(AppErrorCode.receiptScanFailed);
    } catch (_) {
      throw const AppException(AppErrorCode.receiptScanFailed);
    }
  }

  /// Membaca seluruh teks pada foto struk menggunakan ML Kit Text Recognition.
  /// Mengembalikan string kosong secara aman pada platform non-mobile (misal test/desktop).
  Future<String> recognizeTextFromFile(String imagePath) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return '';
    }
    final TextRecognizer recognizer = TextRecognizer(
      script: TextRecognitionScript.latin,
    );
    try {
      final InputImage inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText recognized =
          await recognizer.processImage(inputImage);
      final List<OcrLineBox> boxes = <OcrLineBox>[];
      for (final TextBlock block in recognized.blocks) {
        for (final TextLine line in block.lines) {
          final String text = line.text.trim();
          if (text.isEmpty) continue;
          final Rect rect = line.boundingBox;
          boxes.add(
            OcrLineBox(
              text: text,
              left: rect.left,
              top: rect.top,
              right: rect.right,
              bottom: rect.bottom,
            ),
          );
        }
      }
      if (boxes.isEmpty) {
        return recognized.text;
      }
      return ReceiptOcrParser.reconstructVisualLines(boxes);
    } catch (_) {
      throw const AppException(AppErrorCode.receiptScanFailed);
    } finally {
      await recognizer.close();
    }
  }
}
