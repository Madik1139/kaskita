import 'package:sqflite/sqflite.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_formatter.dart';
import '../models/wallet_model.dart';

class WalletRepository {
  const WalletRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<List<WalletModel>> getAllWallets() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'wallets',
      orderBy: 'id ASC',
    );
    return rows.map(WalletModel.fromMap).toList();
  }

  Future<List<WalletModel>> getActiveWallets() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'wallets',
      where: 'is_archived = 0',
      orderBy: 'id ASC',
    );
    return rows.map(WalletModel.fromMap).toList();
  }

  Future<List<WalletModel>> getArchivedWallets() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'wallets',
      where: 'is_archived = 1',
      orderBy: 'id ASC',
    );
    return rows.map(WalletModel.fromMap).toList();
  }

  Future<FinancialIndicatorsModel> calculateIndicators({
    int? selectedWalletId,
    List<WalletModel>? preloadedWallets,
  }) async {
    final Database db = await _dbHelper.database;
    final List<WalletModel> wallets =
        preloadedWallets ?? await getActiveWallets();
    final List<Map<String, Object?>> debtRows = await db.rawQuery('''
      SELECT debt_type, COALESCE(SUM(remaining_amount), 0) AS total_rem
      FROM debts
      WHERE status != 'PAID'
      GROUP BY debt_type
    ''');

    int activeReceivables = 0;
    int activePayables = 0;
    for (final Map<String, Object?> row in debtRows) {
      final int rem = (row['total_rem'] as int?) ?? 0;
      if (row['debt_type'] == 'RECEIVABLE') {
        activeReceivables = rem;
      } else if (row['debt_type'] == 'PAYABLE') {
        activePayables = rem;
      }
    }

    return FinancialIndicatorsModel.calculate(
      wallets: wallets,
      activeReceivables: activeReceivables,
      activePayables: activePayables,
      selectedWalletId: selectedWalletId,
    );
  }

  Future<bool> isOnboardingPromptShown() async {
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'app_settings',
      where: 'setting_key = ?',
      whereArgs: <Object>[AppConstants.keyOnboardingPromptShown],
      limit: 1,
    );
    if (rows.isEmpty) {
      return false;
    }
    return rows.first['setting_value'] == '1';
  }

  Future<void> completeOnboarding({required int initialCashBalance}) async {
    if (initialCashBalance < 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> cashWallets = await txn.query(
        'wallets',
        where: "type = 'CASH' AND is_archived = 0",
        orderBy: 'id ASC',
        limit: 1,
      );
      if (cashWallets.isNotEmpty && initialCashBalance > 0) {
        final int cashId = (cashWallets.first['id'] as int?) ?? 1;
        await txn.update(
          'wallets',
          <String, Object?>{
            'initial_balance': initialCashBalance,
            'current_balance': initialCashBalance,
          },
          where: 'id = ?',
          whereArgs: <Object>[cashId],
        );
      }
      await txn.insert(
        'app_settings',
        <String, Object?>{
          'setting_key': AppConstants.keyOnboardingPromptShown,
          'setting_value': '1',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        <String, Object?>{
          'setting_key': AppConstants.keyLastSeenAppVersion,
          'setting_value': AppConstants.appVersion,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  static const Set<String> _validWalletTypes = <String>{
    'CASH',
    'BANK',
    'EWALLET',
  };

  Future<WalletModel> createWallet({
    required String name,
    required String type,
    required int initialBalance,
    bool excludeFromTotal = false,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppException(AppErrorCode.walletNameRequired);
    }
    if (!_validWalletTypes.contains(type)) {
      throw const AppException(AppErrorCode.walletRequired);
    }
    if (initialBalance < 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    final Database db = await _dbHelper.database;
    return db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> existing = await txn.query(
        'wallets',
        where: 'LOWER(name) = LOWER(?) AND is_archived = 0',
        whereArgs: <Object>[trimmed],
      );
      if (existing.isNotEmpty) {
        throw const AppException(AppErrorCode.duplicateWalletName);
      }

      final int id = await txn.insert('wallets', <String, Object?>{
        'name': trimmed,
        'type': type,
        'initial_balance': initialBalance,
        'current_balance': initialBalance,
        'is_archived': 0,
        'exclude_from_total': excludeFromTotal ? 1 : 0,
      });

      final List<Map<String, Object?>> created = await txn.query(
        'wallets',
        where: 'id = ?',
        whereArgs: <Object>[id],
        limit: 1,
      );
      return WalletModel.fromMap(created.first);
    });
  }

  Future<void> updateWallet({
    required int id,
    required String name,
    required String type,
    required int currentBalance,
    bool? excludeFromTotal,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppException(AppErrorCode.walletNameRequired);
    }
    if (!_validWalletTypes.contains(type)) {
      throw const AppException(AppErrorCode.walletRequired);
    }
    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> duplicate = await txn.query(
        'wallets',
        where: 'LOWER(name) = LOWER(?) AND id != ? AND is_archived = 0',
        whereArgs: <Object>[trimmed, id],
      );
      if (duplicate.isNotEmpty) {
        throw const AppException(AppErrorCode.duplicateWalletName);
      }

      final Map<String, Object?> values = <String, Object?>{
        'name': trimmed,
        'type': type,
        'current_balance': currentBalance,
      };
      if (excludeFromTotal != null) {
        values['exclude_from_total'] = excludeFromTotal ? 1 : 0;
      }

      final int updatedRows = await txn.update(
        'wallets',
        values,
        where: 'id = ? AND is_archived = 0',
        whereArgs: <Object>[id],
      );
      if (updatedRows == 0) {
        throw const AppException(AppErrorCode.walletRequired);
      }
    });
  }

  /// Memperbarui dompet sekaligus mencatat transaksi penyesuaian saldo
  /// (`INCOME` / `EXPENSE`) secara atomik bila saldo aktual berubah.
  Future<void> reconcileWalletBalance({
    required int id,
    required String name,
    required String type,
    required int targetBalance,
    required DateTime date,
    required String note,
    bool? excludeFromTotal,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const AppException(AppErrorCode.walletNameRequired);
    }

    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> duplicate = await txn.query(
        'wallets',
        where: 'LOWER(name) = ? AND id != ? AND is_archived = 0',
        whereArgs: <Object>[trimmed.toLowerCase(), id],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        throw const AppException(AppErrorCode.duplicateWalletName);
      }

      final List<Map<String, Object?>> currentRows = await txn.query(
        'wallets',
        where: 'id = ? AND is_archived = 0',
        whereArgs: <Object>[id],
        limit: 1,
      );
      if (currentRows.isEmpty) {
        throw const AppException(AppErrorCode.walletRequired);
      }
      final WalletModel existing = WalletModel.fromMap(currentRows.first);
      final int diff = targetBalance - existing.currentBalance;

      final Map<String, Object?> values = <String, Object?>{
        'name': trimmed,
        'type': type,
        'current_balance': targetBalance,
      };
      if (excludeFromTotal != null) {
        values['exclude_from_total'] = excludeFromTotal ? 1 : 0;
      }

      await txn.update(
        'wallets',
        values,
        where: 'id = ? AND is_archived = 0',
        whereArgs: <Object>[id],
      );

      if (diff != 0) {
        final String trxType = diff > 0 ? 'INCOME' : 'EXPENSE';
        final List<Map<String, Object?>> catRows = await txn.query(
          'categories',
          where: 'type = ?',
          whereArgs: <Object>[trxType],
          orderBy: 'is_default DESC, id DESC',
          limit: 1,
        );
        final int? categoryId =
            catRows.isNotEmpty ? catRows.first['id'] as int? : null;
        final int absDiff = diff.abs();
        await txn.insert('transactions', <String, Object?>{
          'wallet_id': id,
          'target_wallet_id': null,
          'category_id': categoryId,
          'trx_type': trxType,
          'total_wallet_amount': absDiff,
          'pure_consumption_amount': absDiff,
          'note': note.trim(),
          'trx_date': DateFormatter.toIsoDateTime(date),
        });
      }
    });
  }

  Future<void> archiveWallet(int id) async {
    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> active = await txn.query(
        'wallets',
        where: 'is_archived = 0',
      );
      if (active.length <= 1) {
        throw const AppException(AppErrorCode.cannotArchiveLastWallet);
      }
      final Map<String, Object?>? target = active
          .where((Map<String, Object?> w) => w['id'] == id)
          .firstOrNull;
      if (target == null) {
        throw const AppException(AppErrorCode.walletRequired);
      }
      final int balance = (target['current_balance'] as int?) ?? 0;
      if (balance != 0) {
        throw const AppException(AppErrorCode.cannotArchiveNonZeroWallet);
      }
      await txn.update(
        'wallets',
        <String, Object?>{'is_archived': 1},
        where: 'id = ?',
        whereArgs: <Object>[id],
      );
    });
  }

  /// Mengaktifkan kembali dompet yang sebelumnya diarsipkan.
  Future<void> unarchiveWallet(int id) async {
    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> targetRows = await txn.query(
        'wallets',
        where: 'id = ? AND is_archived = 1',
        whereArgs: <Object>[id],
        limit: 1,
      );
      if (targetRows.isEmpty) {
        throw const AppException(AppErrorCode.walletRequired);
      }
      final String targetName = (targetRows.first['name'] as String?) ?? '';
      final List<Map<String, Object?>> duplicate = await txn.query(
        'wallets',
        columns: <String>['id'],
        where: 'LOWER(name) = LOWER(?) AND is_archived = 0 AND id != ?',
        whereArgs: <Object>[targetName, id],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        throw const AppException(AppErrorCode.duplicateWalletName);
      }
      await txn.update(
        'wallets',
        <String, Object?>{'is_archived': 0},
        where: 'id = ?',
        whereArgs: <Object>[id],
      );
    });
  }

  /// Eksekusi Atomik Transfer Antar Dompet (`trx_type = 'TRANSFER'`).
  /// Tidak menambah pengeluaran atau pemasukan (`pure_consumption_amount = 0`).
  /// Jika [adminFee] > 0, biaya admin dicatat otomatis sebagai pengeluaran terpisah.
  Future<void> transferBetweenWallets({
    required int sourceWalletId,
    required int targetWalletId,
    required int amount,
    required DateTime date,
    int adminFee = 0,
    String? adminFeeNote,
    String? note,
  }) async {
    if (amount <= 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    if (adminFee < 0) {
      throw const AppException(AppErrorCode.amountMustBePositive);
    }
    if (sourceWalletId == targetWalletId) {
      throw const AppException(AppErrorCode.transferSameWallet);
    }

    final Database db = await _dbHelper.database;
    await db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> sourceRows = await txn.query(
        'wallets',
        where: 'id = ? AND is_archived = 0',
        whereArgs: <Object>[sourceWalletId],
        limit: 1,
      );
      final List<Map<String, Object?>> targetRows = await txn.query(
        'wallets',
        where: 'id = ? AND is_archived = 0',
        whereArgs: <Object>[targetWalletId],
        limit: 1,
      );

      if (sourceRows.isEmpty || targetRows.isEmpty) {
        throw const AppException(AppErrorCode.walletRequired);
      }

      final WalletModel source = WalletModel.fromMap(sourceRows.first);
      final WalletModel target = WalletModel.fromMap(targetRows.first);

      final String cleanNote = (note == null || note.trim().isEmpty)
          ? '${source.name} -> ${target.name}'
          : note.trim();

      await txn.insert('transactions', <String, Object?>{
        'wallet_id': sourceWalletId,
        'target_wallet_id': targetWalletId,
        'category_id': null,
        'trx_type': 'TRANSFER',
        'total_wallet_amount': amount,
        'pure_consumption_amount': 0,
        'note': cleanNote,
        'trx_date': DateFormatter.toIsoDateTime(date),
      });

      if (adminFee > 0) {
        final List<Map<String, Object?>> feeCats = await txn.query(
          'categories',
          where: "type = 'EXPENSE'",
          orderBy: 'is_default DESC, id DESC',
          limit: 1,
        );
        final int? feeCategoryId =
            feeCats.isNotEmpty ? feeCats.first['id'] as int? : null;
        await txn.insert('transactions', <String, Object?>{
          'wallet_id': sourceWalletId,
          'target_wallet_id': null,
          'category_id': feeCategoryId,
          'trx_type': 'EXPENSE',
          'total_wallet_amount': adminFee,
          'pure_consumption_amount': adminFee,
          'note': (adminFeeNote != null && adminFeeNote.trim().isNotEmpty)
              ? adminFeeNote.trim()
              : 'Biaya Admin Transfer (${source.name} -> ${target.name})',
          'trx_date': DateFormatter.toIsoDateTime(date),
        });
      }

      await txn.update(
        'wallets',
        <String, Object?>{
          'current_balance': source.currentBalance - amount - adminFee,
        },
        where: 'id = ?',
        whereArgs: <Object>[sourceWalletId],
      );

      await txn.update(
        'wallets',
        <String, Object?>{'current_balance': target.currentBalance + amount},
        where: 'id = ?',
        whereArgs: <Object>[targetWalletId],
      );
    });
  }
}

