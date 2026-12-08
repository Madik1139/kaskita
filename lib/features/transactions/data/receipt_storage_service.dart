import 'dart:io';
import 'dart:math';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Layanan penyimpanan lokal untuk foto struk transaksi di direktori internal
/// `<appDocumentsDir>/receipts/`.
///
/// Hanya menyimpan nama file relatif (misal `receipt_1733640000000_4821.jpg`)
/// di SQLite agar pemulihan backup `.zip` lintas perangkat / OS tetap portabel.
class ReceiptStorageService {
  const ReceiptStorageService({this.rootDirOverride});

  static const String receiptsFolderName = 'receipts';
  static const Set<String> _allowedExtensions = <String>{
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };
  static final Random _random = Random();

  final Directory? rootDirOverride;

  /// Memvalidasi dan menormalisasi nama file relatif agar bebas dari
  /// path traversal (`..`, `/`, `\`) dan hanya menerima ekstensi gambar sah.
  static String? sanitizeFileName(String? rawName) {
    if (rawName == null) {
      return null;
    }
    final String trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.contains('/') ||
        trimmed.contains(r'\') ||
        trimmed.contains('..')) {
      return null;
    }
    final String base = p.basename(trimmed);
    if (base != trimmed || base.isEmpty || base.startsWith('.')) {
      return null;
    }
    final String ext = p.extension(base).toLowerCase();
    if (!_allowedExtensions.contains(ext)) {
      return null;
    }
    return base;
  }

  Future<Directory> getReceiptsDirectory({bool create = false}) async {
    final Directory baseDir =
        rootDirOverride ?? await getApplicationDocumentsDirectory();
    final Directory dir = Directory(p.join(baseDir.path, receiptsFolderName));
    if (create && !await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Menyalin gambar sementara hasil kamera/galeri ke folder `receipts/`
  /// dan mengembalikan nama file relatif untuk disimpan di kolom SQLite.
  Future<String> persistReceiptImage(String sourceTempPath) async {
    final File sourceFile = File(sourceTempPath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Source receipt image does not exist');
    }
    final Directory dir = await getReceiptsDirectory(create: true);
    final String rawExt = p.extension(sourceTempPath).toLowerCase();
    final String ext = _allowedExtensions.contains(rawExt) ? rawExt : '.jpg';
    final int ts = DateTime.now().millisecondsSinceEpoch;
    final int suffix = 1000 + _random.nextInt(9000);
    final String fileName = 'receipt_${ts}_$suffix$ext';
    final File destFile = File(p.join(dir.path, fileName));
    await sourceFile.copy(destFile.path);
    return fileName;
  }

  /// Mengembalikan objek `File` jika nama file valid dan file fisiknya ada.
  Future<File?> resolveReceiptFile(String? relativeFileName) async {
    final String? safeName = sanitizeFileName(relativeFileName);
    if (safeName == null) {
      return null;
    }
    try {
      final Directory dir = await getReceiptsDirectory();
      final File file = File(p.join(dir.path, safeName));
      if (await file.exists()) {
        return file;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Menghapus file foto struk dari penyimpanan lokal secara aman.
  Future<void> deleteReceiptImage(String? relativeFileName) async {
    final File? file = await resolveReceiptFile(relativeFileName);
    if (file == null) {
      return;
    }
    try {
      await file.delete();
    } catch (_) {
      // Aman diabaikan jika file sudah terhapus atau terkunci OS
    }
  }

  /// Menghapus seluruh file foto struk (dipakai saat Reset Data atau Restore).
  Future<void> clearAllReceipts() async {
    try {
      final Directory dir = await getReceiptsDirectory();
      if (!await dir.exists()) {
        return;
      }
      await for (final FileSystemEntity entity in dir.list()) {
        if (entity is File) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {
      // Aman diabaikan pada lingkungan unit test tanpa plugin path_provider
    }
  }

  /// Daftar seluruh file gambar sah di folder `receipts/` (untuk backup `.zip`).
  Future<List<File>> listReceiptFiles() async {
    final List<File> files = <File>[];
    try {
      final Directory dir = await getReceiptsDirectory();
      if (!await dir.exists()) {
        return files;
      }
      await for (final FileSystemEntity entity in dir.list()) {
        if (entity is File &&
            sanitizeFileName(p.basename(entity.path)) != null) {
          files.add(entity);
        }
      }
    } catch (_) {
      // Aman diabaikan pada lingkungan test tanpa path_provider
    }
    return files;
  }

  /// Menulis ulang byte gambar hasil ekstraksi `.zip` dengan nama file tervalidasi.
  Future<bool> writeRestoredReceiptBytes(
    String rawFileName,
    List<int> bytes,
  ) async {
    final String? safeName = sanitizeFileName(rawFileName);
    if (safeName == null || bytes.isEmpty) {
      return false;
    }
    final Directory dir = await getReceiptsDirectory(create: true);
    final File destFile = File(p.join(dir.path, safeName));
    await destFile.writeAsBytes(bytes, flush: true);
    return true;
  }
}
