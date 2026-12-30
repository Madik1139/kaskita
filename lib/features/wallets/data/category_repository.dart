import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../models/category_model.dart';

class CategoryRepository {
  const CategoryRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<List<CategoryModel>> getAllCategories() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'categories',
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<List<CategoryModel>> getCategoriesByType(String type) async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'categories',
      where: 'type = ?',
      whereArgs: <Object>[type],
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  static const Set<String> _validCategoryTypes = <String>{'INCOME', 'EXPENSE'};

  Future<CategoryModel> createCustomCategory({
    required String name,
    required String type,
    String iconName = 'more_horizontal',
    String colorHex = '#0F5247',
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppException(AppErrorCode.categoryNameRequired);
    }
    if (!_validCategoryTypes.contains(type)) {
      throw const AppException(AppErrorCode.categoryRequired);
    }
    final Database db = await _dbHelper.database;
    return db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> duplicate = await txn.query(
        'categories',
        columns: <String>['id'],
        where: 'LOWER(name) = LOWER(?) AND type = ?',
        whereArgs: <Object>[trimmed, type],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        throw const AppException(AppErrorCode.duplicateCategoryName);
      }
      final List<Map<String, Object?>> maxRow = await txn.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) AS max_order FROM categories WHERE type = ?',
        <Object>[type],
      );
      final int nextOrder = ((maxRow.first['max_order'] as int?) ?? -1) + 1;
      final int id = await txn.insert('categories', <String, Object?>{
        'name': trimmed,
        'type': type,
        'icon_name': iconName,
        'color_hex': colorHex,
        'is_default': 0,
        'sort_order': nextOrder,
      });

      final List<Map<String, Object?>> rows = await txn.query(
        'categories',
        where: 'id = ?',
        whereArgs: <Object>[id],
        limit: 1,
      );
      return CategoryModel.fromMap(rows.first);
    });
  }

  /// Memperbarui nama, ikon, dan warna kategori (bawaan maupun kustom).
  Future<void> updateCategory({
    required int id,
    required String name,
    required String iconName,
    required String colorHex,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppException(AppErrorCode.categoryNameRequired);
    }
    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> existing = await txn.query(
        'categories',
        where: 'id = ?',
        whereArgs: <Object>[id],
        limit: 1,
      );
      if (existing.isEmpty) {
        throw const AppException(AppErrorCode.categoryRequired);
      }
      final String type = (existing.first['type'] as String?) ?? 'EXPENSE';
      final List<Map<String, Object?>> duplicate = await txn.query(
        'categories',
        columns: <String>['id'],
        where: 'LOWER(name) = LOWER(?) AND type = ? AND id != ?',
        whereArgs: <Object>[trimmed, type, id],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        throw const AppException(AppErrorCode.duplicateCategoryName);
      }
      await txn.update(
        'categories',
        <String, Object?>{
          'name': trimmed,
          'icon_name': iconName,
          'color_hex': colorHex,
        },
        where: 'id = ?',
        whereArgs: <Object>[id],
      );
    });
  }

  /// Menyimpan urutan kategori secara atomik sesuai daftar ID terbaru.
  Future<void> reorderCategories(List<int> orderedCategoryIds) async {
    if (orderedCategoryIds.isEmpty) return;
    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      for (int i = 0; i < orderedCategoryIds.length; i++) {
        await txn.update(
          'categories',
          <String, Object?>{'sort_order': i},
          where: 'id = ?',
          whereArgs: <Object>[orderedCategoryIds[i]],
        );
      }
    });
  }

  Future<void> deleteCustomCategory(int id) async {
    final Database db = await _dbHelper.database;
    await db.delete(
      'categories',
      where: 'id = ? AND is_default = 0',
      whereArgs: <Object>[id],
    );
  }
}

