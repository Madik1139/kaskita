import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Utilitas terpusat untuk menyimpan file ekspor langsung ke penyimpanan perangkat
/// (Android SAF / iOS Files) atau membagikannya melalui lembar berbagi sistem.
class ExportFileHelper {
  ExportFileHelper._();

  /// Menyimpan [bytes] langsung ke lokasi yang dipilih pengguna di perangkat.
  /// Mengembalikan `true` jika file berhasil disimpan, atau `false` jika pengguna membatalkan.
  static Future<bool> saveBytesToDevice({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
  }) async {
    final Uri? savedUri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
      dialogTitle: dialogTitle,
    );
    return savedUri != null;
  }

  /// Menulis [bytes] ke direktori sementara lalu membuka lembar berbagi sistem.
  static Future<void> shareBytes({
    required String fileName,
    required Uint8List bytes,
    String? text,
  }) async {
    final Directory tempDir = await getTemporaryDirectory();
    final File outFile = File(p.join(tempDir.path, fileName));
    await outFile.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(outFile.path)],
        text: text,
      ),
    );
  }
}
