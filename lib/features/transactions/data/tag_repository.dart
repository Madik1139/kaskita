import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../models/tag_model.dart';

/// Repository SQLite untuk mengelola Tag Transaksi (`tags` & `transaction_tags`).
class TagRepository {
  const TagRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<List<TagModel>> getAllTags() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'tags',
      orderBy: 'LOWER(name) ASC, id ASC',
    );
    return rows.map(TagModel.fromMap).toList();
  }

  Future<TagModel> createTag({
    required String name,
    String colorHex = '#0F5247',
  }) async {
    final String cleaned = name.trim().replaceFirst(RegExp(r'^#+'), '').trim();
    if (cleaned.isEmpty) {
      throw const AppException(AppErrorCode.categoryNameRequired);
    }
    final Database db = await _dbHelper.database;
    return db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> existing = await txn.query(
        'tags',
        where: 'LOWER(name) = LOWER(?)',
        whereArgs: <Object>[cleaned],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        return TagModel.fromMap(existing.first);
      }
      final int id = await txn.insert('tags', <String, Object?>{
        'name': cleaned,
        'color_hex': colorHex,
      });
      return TagModel(id: id, name: cleaned, colorHex: colorHex);
    });
  }

  Future<void> deleteTag(int id) async {
    final Database db = await _dbHelper.database;
    await db.delete('tags', where: 'id = ?', whereArgs: <Object>[id]);
  }

  /// Mengambil peta `transactionId -> List<TagModel>` secara batch dalam 1 query.
  static Future<Map<int, List<TagModel>>> getTagsByTransactionIds(
    DatabaseExecutor db,
    List<int> transactionIds,
  ) async {
    if (transactionIds.isEmpty) return const <int, List<TagModel>>{};
    final String placeholders =
        List<String>.filled(transactionIds.length, '?').join(',');
    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT tt.transaction_id, t.id, t.name, t.color_hex
      FROM transaction_tags tt
      INNER JOIN tags t ON t.id = tt.tag_id
      WHERE tt.transaction_id IN ($placeholders)
      ORDER BY LOWER(t.name) ASC
      ''',
      transactionIds,
    );
    final Map<int, List<TagModel>> map = <int, List<TagModel>>{};
    for (final Map<String, Object?> r in rows) {
      final int? trxId = r['transaction_id'] as int?;
      if (trxId == null) continue;
      map.putIfAbsent(trxId, () => <TagModel>[]).add(TagModel.fromMap(r));
    }
    return map;
  }

  /// Menyimpan daftar tag untuk satu transaksi secara atomik di dalam [txn].
  static Future<void> setTagsForTransactionInTxn(
    DatabaseExecutor txn,
    int transactionId,
    List<int> tagIds,
  ) async {
    await txn.delete(
      'transaction_tags',
      where: 'transaction_id = ?',
      whereArgs: <Object>[transactionId],
    );
    final Set<int> uniqueIds = tagIds.toSet();
    for (final int tagId in uniqueIds) {
      await txn.insert(
        'transaction_tags',
        <String, Object?>{
          'transaction_id': transactionId,
          'tag_id': tagId,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }
}
