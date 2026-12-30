import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../models/transaction_template_model.dart';

/// Repository CRUD untuk Template / Bookmark Transaksi Favorit (`transaction_templates`).
class TemplateRepository {
  const TemplateRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  static const Set<String> _validTypes = <String>{
    'EXPENSE',
    'INCOME',
    'RECEIVABLE_OUT',
    'DEBT_IN',
  };

  Future<List<TransactionTemplateModel>> getAll() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT
        tt.*,
        w.name AS wallet_name,
        c.name AS category_name,
        c.icon_name AS category_icon_name,
        c.color_hex AS category_color_hex,
        ct.name AS contact_name
      FROM transaction_templates tt
      LEFT JOIN wallets w ON tt.wallet_id = w.id AND w.is_archived = 0
      LEFT JOIN categories c ON tt.category_id = c.id
      LEFT JOIN contacts ct ON tt.contact_id = ct.id
      ORDER BY tt.sort_order ASC, tt.id DESC
    ''');
    return rows.map(TransactionTemplateModel.fromJoinedMap).toList();
  }

  Future<int> create({
    required String title,
    required String trxType,
    int? walletId,
    int? categoryId,
    int? contactId,
    int amount = 0,
    String? note,
    String? description,
  }) async {
    final String trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw const AppException(AppErrorCode.unexpectedGeneral);
    }
    if (!_validTypes.contains(trxType)) {
      throw const AppException(AppErrorCode.unexpectedGeneral);
    }
    if (amount < 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    final Database db = await _dbHelper.database;
    return db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> maxRow = await txn.rawQuery(
        'SELECT COALESCE(MAX(sort_order), -1) AS max_order FROM transaction_templates',
      );
      final int nextOrder = ((maxRow.first['max_order'] as int?) ?? -1) + 1;
      return txn.insert('transaction_templates', <String, Object?>{
        'title': trimmedTitle,
        'trx_type': trxType,
        'wallet_id': walletId,
        'category_id': categoryId,
        'contact_id': contactId,
        'amount': amount,
        'note': note?.trim().isEmpty ?? true ? null : note!.trim(),
        'description':
            description?.trim().isEmpty ?? true ? null : description!.trim(),
        'sort_order': nextOrder,
      });
    });
  }

  Future<void> delete(int id) async {
    final Database db = await _dbHelper.database;
    await db.delete(
      'transaction_templates',
      where: 'id = ?',
      whereArgs: <Object>[id],
    );
  }
}
