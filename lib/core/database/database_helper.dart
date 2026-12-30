import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../constants/app_constants.dart';
import 'demo_data_seeder.dart';

/// Singleton DatabaseHelper untuk mengelola database SQLite lokal KasKita.
/// Mematuhi aturan Atomic Ledger dan skema di docs/erd_dan_skema_database_sqlite.md.
class DatabaseHelper {
  DatabaseHelper._internal();

  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;
  static Future<Database>? _openingFuture;

  /// Membuka atau mengembalikan instance database aktif.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    if (_openingFuture != null) {
      return _openingFuture!;
    }
    final Future<Database> opening = _initDatabase();
    _openingFuture = opening;
    try {
      final Database db = await opening;
      _database = db;
      return db;
    } finally {
      if (identical(_openingFuture, opening)) {
        _openingFuture = null;
      }
    }
  }

  /// Digunakan khusus pada Unit Test untuk menginjeksi in-memory database (FFI).
  static void overrideForTest(Database testDb) {
    _openingFuture = null;
    _database = testDb;
  }

  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String path = join(dbPath, AppConstants.dbName);

    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: createSchemaAndSeed,
      onUpgrade: onUpgradeDatabase,
    );
  }

  /// Membuat seluruh 7 tabel, index performa (<100ms), dan melakukan seeding awal.
  /// Catatan: callback `onCreate` pada sqflite sudah berjalan di dalam transaksi
  /// internal sehingga tidak boleh membungkus ulang dengan `db.transaction(...)`.
  static Future<void> createSchemaAndSeed(Database db, int version) async {
    // 1. Tabel Dompet (wallets)
    await db.execute('''
        CREATE TABLE wallets (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          type TEXT NOT NULL CHECK (type IN ('CASH', 'BANK', 'EWALLET')),
          initial_balance INTEGER NOT NULL DEFAULT 0,
          current_balance INTEGER NOT NULL DEFAULT 0,
          is_archived INTEGER NOT NULL DEFAULT 0,
          exclude_from_total INTEGER NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
        );
      ''');

    // 2. Tabel Kategori (categories)
    await db.execute('''
        CREATE TABLE categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          type TEXT NOT NULL CHECK (type IN ('INCOME', 'EXPENSE')),
          icon_name TEXT NOT NULL,
          color_hex TEXT NOT NULL,
          is_default INTEGER NOT NULL DEFAULT 0,
          sort_order INTEGER NOT NULL DEFAULT 0
        );
      ''');

    // 3. Tabel Kontak Teman (contacts)
    await db.execute('''
        CREATE TABLE contacts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          phone_note TEXT,
          net_balance INTEGER NOT NULL DEFAULT 0,
          trust_badge TEXT NOT NULL DEFAULT 'GOOD' CHECK (trust_badge IN ('GOOD', 'LATE', 'WARNING')),
          late_count INTEGER NOT NULL DEFAULT 0,
          updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
        );
      ''');

    // 4. Tabel Transaksi Utama (transactions)
    await db.execute('''
        CREATE TABLE transactions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          wallet_id INTEGER,
          target_wallet_id INTEGER,
          category_id INTEGER,
          trx_type TEXT NOT NULL CHECK (trx_type IN (
            'EXPENSE',
            'INCOME',
            'DEBT_IN',
            'RECEIVABLE_OUT',
            'RECEIVABLE_SETTLE',
            'PAYABLE_SETTLE',
            'TRANSFER'
          )),
          total_wallet_amount INTEGER NOT NULL DEFAULT 0 CHECK (total_wallet_amount >= 0),
          pure_consumption_amount INTEGER NOT NULL DEFAULT 0 CHECK (pure_consumption_amount >= 0),
          note TEXT,
          description TEXT,
          receipt_image_path TEXT,
          trx_date TEXT NOT NULL,
          created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
          FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE SET NULL,
          FOREIGN KEY (target_wallet_id) REFERENCES wallets(id) ON DELETE SET NULL,
          FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
        );
      ''');

    // 5. Tabel Hutang & Piutang (debts)
    await db.execute('''
        CREATE TABLE debts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          contact_id INTEGER NOT NULL,
          source_transaction_id INTEGER,
          debt_type TEXT NOT NULL CHECK (debt_type IN ('RECEIVABLE', 'PAYABLE')),
          principal_amount INTEGER NOT NULL CHECK (principal_amount > 0),
          remaining_amount INTEGER NOT NULL CHECK (remaining_amount >= 0 AND remaining_amount <= principal_amount),
          status TEXT NOT NULL DEFAULT 'UNPAID' CHECK (status IN ('UNPAID', 'PARTIAL', 'PAID')),
          due_date TEXT,
          note TEXT,
          created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
          FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE CASCADE,
          FOREIGN KEY (source_transaction_id) REFERENCES transactions(id) ON DELETE CASCADE
        );
      ''');

    // 6. Tabel Riwayat Pelunasan / Cicilan (debt_payments)
    await db.execute('''
        CREATE TABLE debt_payments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          debt_id INTEGER NOT NULL,
          payment_transaction_id INTEGER,
          settlement_method TEXT NOT NULL CHECK (settlement_method IN ('CASH', 'AUTO_NETTING', 'ITEM_TREAT')),
          amount_paid INTEGER NOT NULL CHECK (amount_paid > 0),
          payment_date TEXT NOT NULL,
          note TEXT,
          FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE,
          FOREIGN KEY (payment_transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
        );
      ''');

    // 7. Tabel Pengaturan Aplikasi (app_settings)
    await db.execute('''
        CREATE TABLE app_settings (
          setting_key TEXT PRIMARY KEY,
          setting_value TEXT NOT NULL
        );
      ''');

    // Indexes untuk performa query <100ms
    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions(trx_date DESC);',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_type ON transactions(trx_type);',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_wallet ON transactions(wallet_id, target_wallet_id);',
    );
    await db.execute(
      'CREATE INDEX idx_debts_contact_status ON debts(contact_id, status);',
    );
    await db.execute(
      "CREATE INDEX idx_debts_due_date ON debts(due_date) WHERE status != 'PAID';",
    );
    await _createV2Indexes(db);
    await _createV3Indexes(db);
    await _createV6Tables(db);
    await _createV7Tables(db);
    await _createV8Tables(db);

    // Seeding Default Wallet, Default Categories, & Default Settings
    await _seedInitialDefaults(db);
  }

  static Future<void> _createV2Indexes(DatabaseExecutor txn) async {
    const List<String> statements = <String>[
      'CREATE INDEX IF NOT EXISTS idx_transactions_target_wallet ON transactions(target_wallet_id);',
      'CREATE INDEX IF NOT EXISTS idx_debts_source_trx ON debts(source_transaction_id);',
      'CREATE INDEX IF NOT EXISTS idx_debt_payments_debt ON debt_payments(debt_id);',
      'CREATE INDEX IF NOT EXISTS idx_debt_payments_trx ON debt_payments(payment_transaction_id);',
    ];
    for (final String sql in statements) {
      await txn.execute(sql);
    }
  }

  static Future<void> _createV3Indexes(DatabaseExecutor txn) async {
    const List<String> statements = <String>[
      'CREATE INDEX IF NOT EXISTS idx_transactions_category ON transactions(category_id);',
      'CREATE INDEX IF NOT EXISTS idx_transactions_type_date ON transactions(trx_type, trx_date);',
    ];
    for (final String sql in statements) {
      await txn.execute(sql);
    }
  }

  static Future<void> _seedInitialDefaults(DatabaseExecutor txn) async {
    // 1. Seed Dompet Default ("Dompet Tunai")
    await txn.insert('wallets', <String, Object?>{
      'name': 'Dompet Tunai',
      'type': 'CASH',
      'initial_balance': 0,
      'current_balance': 0,
      'is_archived': 0,
    });

    // 2. Seed 6 Kategori Pengeluaran & 4 Kategori Pemasukan Default
    for (final Map<String, Object> cat in AppConstants.defaultExpenseCategories) {
      await txn.insert('categories', cat);
    }
    for (final Map<String, Object> cat in AppConstants.defaultIncomeCategories) {
      await txn.insert('categories', cat);
    }

    // 3. Seed Pengaturan Awal
    final Map<String, String> defaultSettings = <String, String>{
      AppConstants.keyLendingCapLimit: AppConstants.defaultLendingCap.toString(),
      AppConstants.keyOnboardingPromptShown: '0',
      AppConstants.keyThemeMode: 'system',
      AppConstants.keyAppLocale: 'id',
      AppConstants.keyAppLockEnabled: '0',
    };

    for (final MapEntry<String, String> entry in defaultSettings.entries) {
      await txn.insert('app_settings', <String, Object?>{
        'setting_key': entry.key,
        'setting_value': entry.value,
      });
    }
  }

  /// Prosedur migrasi bertahap sesuai skill `.agents/skills/sqlite-schema-migration/SKILL.md`.
  static Future<void> onUpgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createV2Indexes(db);
    }
    if (oldVersion < 3) {
      await _createV3Indexes(db);
    }
    if (oldVersion < 4) {
      await _addReceiptColumnIfMissing(db);
    }
    if (oldVersion < 5) {
      await _addDescriptionColumnIfMissing(db);
    }
    if (oldVersion < 6) {
      await _createV6Tables(db);
    }
    if (oldVersion < 7) {
      await _addWalletExcludeColumnIfMissing(db);
      await _addCategorySortOrderColumnIfMissing(db);
      await _createV7Tables(db);
    }
    if (oldVersion < 8) {
      await _createV8Tables(db);
    }
  }

  static Future<void> _createV8Tables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE COLLATE NOCASE,
        color_hex TEXT NOT NULL DEFAULT '#0F5247',
        created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaction_tags (
        transaction_id INTEGER NOT NULL,
        tag_id INTEGER NOT NULL,
        PRIMARY KEY (transaction_id, tag_id),
        FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
      );
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transaction_tags_tag ON transaction_tags(tag_id);',
    );
  }

  static Future<void> _createV7Tables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaction_templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        trx_type TEXT NOT NULL CHECK (trx_type IN ('EXPENSE', 'INCOME', 'RECEIVABLE_OUT', 'DEBT_IN')),
        wallet_id INTEGER,
        category_id INTEGER,
        contact_id INTEGER,
        amount INTEGER NOT NULL DEFAULT 0 CHECK (amount >= 0),
        note TEXT,
        description TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
        FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE SET NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
        FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE SET NULL
      );
    ''');
  }

  static Future<void> _addWalletExcludeColumnIfMissing(
    DatabaseExecutor db,
  ) async {
    final List<Map<String, Object?>> cols =
        await db.rawQuery('PRAGMA table_info(wallets);');
    if (cols.isEmpty) return;
    final bool hasColumn = cols.any(
      (Map<String, Object?> col) => col['name'] == 'exclude_from_total',
    );
    if (!hasColumn) {
      await db.execute(
        'ALTER TABLE wallets ADD COLUMN exclude_from_total INTEGER NOT NULL DEFAULT 0;',
      );
    }
  }

  static Future<void> _addCategorySortOrderColumnIfMissing(
    DatabaseExecutor db,
  ) async {
    final List<Map<String, Object?>> cols =
        await db.rawQuery('PRAGMA table_info(categories);');
    if (cols.isEmpty) return;
    final bool hasColumn = cols.any(
      (Map<String, Object?> col) => col['name'] == 'sort_order',
    );
    if (!hasColumn) {
      await db.execute(
        'ALTER TABLE categories ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0;',
      );
      await db.execute('UPDATE categories SET sort_order = id;');
    }
  }

  static Future<void> _createV6Tables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS category_budgets (
        category_id INTEGER PRIMARY KEY,
        monthly_limit INTEGER NOT NULL CHECK (monthly_limit > 0),
        updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
      );
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        trx_type TEXT NOT NULL CHECK (trx_type IN ('EXPENSE', 'INCOME')),
        wallet_id INTEGER NOT NULL,
        category_id INTEGER,
        amount INTEGER NOT NULL CHECK (amount > 0),
        day_of_month INTEGER NOT NULL CHECK (day_of_month >= 1 AND day_of_month <= 31),
        is_active INTEGER NOT NULL DEFAULT 1,
        last_recorded_ym TEXT,
        created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
        FOREIGN KEY (wallet_id) REFERENCES wallets(id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
      );
    ''');
  }

  static Future<void> _addReceiptColumnIfMissing(DatabaseExecutor db) async {
    final List<Map<String, Object?>> cols =
        await db.rawQuery('PRAGMA table_info(transactions);');
    final bool hasColumn = cols.any(
      (Map<String, Object?> col) => col['name'] == 'receipt_image_path',
    );
    if (!hasColumn) {
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN receipt_image_path TEXT;',
      );
    }
  }

  static Future<void> _addDescriptionColumnIfMissing(
    DatabaseExecutor db,
  ) async {
    final List<Map<String, Object?>> cols =
        await db.rawQuery('PRAGMA table_info(transactions);');
    final bool hasColumn = cols.any(
      (Map<String, Object?> col) => col['name'] == 'description',
    );
    if (!hasColumn) {
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN description TEXT;',
      );
    }
  }

  /// Mengisi data simulasi (Demo Data) realistis agar pengguna/tester dapat
  /// langsung mencoba tampilan Harian/Kalender/Bulanan, Talangan, dan Buku Hutang.
  Future<void> seedDemoData() async {
    final Database db = await database;
    await db.transaction((Transaction txn) async {
      await _clearUserData(txn);
      await DemoDataSeeder.seedInTxn(txn);
    });
  }

  /// Menghapus seluruh transaksi, hutang, dan kontak serta mengembalikan dompet default ke Rp0.
  Future<void> resetAllData() async {
    final Database db = await database;
    await db.transaction((Transaction txn) async {
      await _clearUserData(txn);
    });
  }

  static Future<void> _clearUserData(DatabaseExecutor txn) async {
    await txn.delete('transaction_tags');
    await txn.delete('tags');
    await txn.delete('transaction_templates');
    await txn.delete('recurring_transactions');
    await txn.delete('category_budgets');
    await txn.delete('debt_payments');
    await txn.delete('debts');
    await txn.delete('transactions');
    await txn.delete('contacts');
    await txn.delete('wallets');
    await txn.delete('categories');
    await txn.delete('app_settings');
    await txn.execute('DELETE FROM sqlite_sequence;');
    await _seedInitialDefaults(txn);
  }
}
