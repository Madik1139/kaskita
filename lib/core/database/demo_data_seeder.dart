import 'package:sqflite/sqflite.dart';
import '../constants/app_constants.dart';
import '../utils/date_formatter.dart';

/// Helper terpisah untuk mengisi data simulasi (Demo Data) realistis agar
/// `DatabaseHelper` tetap fokus pada skema & migrasi SQLite (<= 300 baris).
class DemoDataSeeder {
  DemoDataSeeder._();

  static Future<void> seedInTxn(Transaction txn) async {
    final DateTime now = DateTime.now();
    final String today = DateFormatter.toIsoDate(now);
    final String yesterday =
        DateFormatter.toIsoDate(now.subtract(const Duration(days: 1)));
    final String threeDaysAgo =
        DateFormatter.toIsoDate(now.subtract(const Duration(days: 3)));
    final String dueTomorrow =
        DateFormatter.toIsoDate(now.add(const Duration(days: 1)));
    final String dueOverdue =
        DateFormatter.toIsoDate(now.subtract(const Duration(days: 2)));

    final List<Map<String, Object?>> cashWallets = await txn.query(
      'wallets',
      where: "type = 'CASH'",
      limit: 1,
    );
    final int cashId = (cashWallets.first['id'] as int?) ?? 1;

    final List<Map<String, Object?>> allCats = await txn.query('categories');
    final int catMakanId = (allCats.firstWhere(
          (Map<String, Object?> c) => c['name'] == 'Makan & Minum',
        )['id'] as int?) ??
        1;
    final int catTransportId = (allCats.firstWhere(
          (Map<String, Object?> c) => c['name'] == 'Transport & BBM',
        )['id'] as int?) ??
        2;
    final int catGajiId = (allCats.firstWhere(
          (Map<String, Object?> c) => c['name'] == 'Gaji / Upah',
        )['id'] as int?) ??
        7;

    // Update Dompet Tunai & tambah BCA + GoPay (sinkron dengan transaksi demo)
    await txn.update(
      'wallets',
      <String, Object?>{
        'initial_balance': 1000000,
        'current_balance': 940000,
      },
      where: 'id = ?',
      whereArgs: <Object>[cashId],
    );
    final int bcaId = await txn.insert('wallets', <String, Object?>{
      'name': 'BCA',
      'type': 'BANK',
      'initial_balance': 3000000,
      'current_balance': 3400000,
      'is_archived': 0,
    });
    final int gopayId = await txn.insert('wallets', <String, Object?>{
      'name': 'GoPay',
      'type': 'EWALLET',
      'initial_balance': 250000,
      'current_balance': 225000,
      'is_archived': 0,
    });

    // Tambah Kontak Teman
    final int rikoId = await txn.insert('contacts', <String, Object?>{
      'name': 'Riko Pratama',
      'phone_note': 'Teman Kantor',
      'net_balance': 30000,
      'trust_badge': 'GOOD',
      'late_count': 0,
    });
    final int budiId = await txn.insert('contacts', <String, Object?>{
      'name': 'Budi Santoso',
      'phone_note': '0812-3456-7890',
      'net_balance': 100000,
      'trust_badge': 'LATE',
      'late_count': 1,
    });

    // Transaksi 1: Pemasukan Gaji di BCA (3 hari lalu)
    await txn.insert('transactions', <String, Object?>{
      'wallet_id': bcaId,
      'category_id': catGajiId,
      'trx_type': 'INCOME',
      'total_wallet_amount': 500000,
      'pure_consumption_amount': 500000,
      'note': 'Bonus Proyek Mingguan',
      'trx_date': threeDaysAgo,
    });

    // Transaksi 2: Pinjamkan Uang Tunai ke Budi Rp 100.000 via BCA (Kemarin)
    final int trxPinjamBudi = await txn.insert('transactions', <String, Object?>{
      'wallet_id': bcaId,
      'category_id': null,
      'trx_type': 'RECEIVABLE_OUT',
      'total_wallet_amount': 100000,
      'pure_consumption_amount': 0,
      'note': 'Pinjamkan tunai ke Budi',
      'trx_date': yesterday,
    });
    await txn.insert('debts', <String, Object?>{
      'contact_id': budiId,
      'source_transaction_id': trxPinjamBudi,
      'debt_type': 'RECEIVABLE',
      'principal_amount': 100000,
      'remaining_amount': 100000,
      'status': 'UNPAID',
      'due_date': dueOverdue,
      'note': 'Pinjam tunai via transfer BCA',
    });

    // Transaksi 3: Makan Siang + Sekalian Talangi Riko (Hari Ini)
    // Bayar kasir Rp 60.000 -> Konsumsi pribadi Rp 30.000, Piutang Riko Rp 30.000
    final int trxTalanganRiko =
        await txn.insert('transactions', <String, Object?>{
      'wallet_id': cashId,
      'category_id': catMakanId,
      'trx_type': 'EXPENSE',
      'total_wallet_amount': 60000,
      'pure_consumption_amount': 30000,
      'note': 'Nasi Padang (+Talangan Riko)',
      'trx_date': today,
    });
    await txn.insert('debts', <String, Object?>{
      'contact_id': rikoId,
      'source_transaction_id': trxTalanganRiko,
      'debt_type': 'RECEIVABLE',
      'principal_amount': 30000,
      'remaining_amount': 30000,
      'status': 'UNPAID',
      'due_date': dueTomorrow,
      'note': 'Talangan Nasi Padang',
    });

    // Transaksi 4: Pengeluaran BBM Murni via GoPay (Hari Ini)
    await txn.insert('transactions', <String, Object?>{
      'wallet_id': gopayId,
      'category_id': catTransportId,
      'trx_type': 'EXPENSE',
      'total_wallet_amount': 25000,
      'pure_consumption_amount': 25000,
      'note': 'Isi Pertamax Motor',
      'trx_date': today,
    });

    await txn.update(
      'app_settings',
      <String, Object?>{'setting_value': '1'},
      where: 'setting_key = ?',
      whereArgs: <Object>[AppConstants.keyOnboardingPromptShown],
    );
  }
}
