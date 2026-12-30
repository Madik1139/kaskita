import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/database_helper.dart';

/// Entri catatan rilis ringkas untuk tampilan "Apa yang Baru" setelah update versi/OTA.
class AppReleaseNoteEntry {
  const AppReleaseNoteEntry({
    required this.version,
    required this.dateLabel,
    required this.highlightsId,
    required this.highlightsEn,
    this.hasGuide = false,
  });

  final String version;
  final String dateLabel;
  final List<String> highlightsId;
  final List<String> highlightsEn;
  final bool hasGuide;

  List<String> highlightsFor(String languageCode) =>
      languageCode.toLowerCase().startsWith('en') ? highlightsEn : highlightsId;
}

/// Layanan offline untuk mendeteksi pembaruan versi/OTA dan menampilkan catatan rilis terbaru.
class ReleaseNotesService {
  const ReleaseNotesService(this._dbHelper);

  final DatabaseHelper _dbHelper;

  /// Daftar catatan rilis terbaru (urutan terbaru di atas), ringkas dan mudah dipahami pengguna.
  static const List<AppReleaseNoteEntry> entries = <AppReleaseNoteEntry>[
    AppReleaseNoteEntry(
      version: '1.11.1',
      dateLabel: '30 Des 2026',
      hasGuide: true,
      highlightsId: <String>[
        'Pembaruan aplikasi kini berjalan langsung di dalam KasKita tanpa perlu keluar ke browser, lengkap dengan bilah progres unduhan dan pemasangan otomatis saat selesai.',
        'Tetap tersedia tombol cadangan Pasang Pembaruan, Coba Lagi, dan Unduh via Browser apabila pemasangan otomatis terhenti atau izin belum aktif.',
        'Pilihan ikon kategori diperluas menjadi 60 ikon, termasuk ikon Kecantikan & Perawatan Diri (skincare, salon, spa) serta beragam ikon kebutuhan harian lainnya.',
        'Penamaan file aplikasi rilis kini lebih jelas dengan nomor versi, dan menu Kirim Masukan via Email langsung terhubung ke alamat email pengembang.',
      ],
      highlightsEn: <String>[
        'App updates now download directly inside KasKita without leaving to a browser, complete with a progress bar and automatic installer launch once finished.',
        'Fallback Install Update, Try Again, and Download via Browser buttons remain available if automatic installation fails or permission is needed.',
        'Expanded the category icon library to 60 icons, adding Beauty & Personal Care (skincare, salon, spa) along with many everyday lifestyle icons.',
        'Release installer files now carry clear versioned names, and Send Feedback via Email connects directly to the developer email address.',
      ],
    ),
    AppReleaseNoteEntry(
      version: '1.11.0',
      dateLabel: '30 Des 2026',
      hasGuide: true,
      highlightsId: <String>[
        'Catat makin cepat: hadir Template Favorit (1 ketuk), tombol Simpan+ untuk mencatat banyak transaksi beruntun, serta tombol jadikan Berulang Bulanan langsung di form.',
        'Kategori kini bebas diubah ikon, warna, nama, dan urutannya; dompet dikelompokkan per tipe (Tunai/Bank/E-Wallet) dengan opsi kecualikan dari saldo utama dan pulihkan dompet diarsipkan.',
        'Dukungan Tag Transaksi (#tag), Tanggal Mulai Bulanan sesuai tanggal gajian (1–28), pilihan tampilan awal Beranda & hari awal Kalender, serta penanda warna hari akhir pekan.',
        'Laporan dilengkapi perbandingan pengeluaran vs bulan lalu dan rincian per tipe dompet, ditambah Impor CSV/Excel (termasuk format ekspor Money Manager), pencarian Pusat Bantuan, Widget Layar Utama Android, dan Pintasan Notifikasi Cepat.',
        'Perbaikan bug ekspor cadangan (.ZIP, .JSON, .DB, & .CSV) dari sub-menu Pengaturan serta perbaikan analisis Scan Struk menggunakan Gemini AI.',
      ],
      highlightsEn: <String>[
        'Faster logging: added Favorite Templates (1-tap recall), Save+ button for back-to-back entries, and a Monthly Repeat toggle right inside the transaction form.',
        'Categories can now be customized (icon, color, name, and custom order); wallets are grouped by type (Cash/Bank/E-Wallet) with exclude-from-total and restore-archived options.',
        'Added Transaction Tags (#tag), custom Monthly Start Day / Payday Cycle (1–28), default Home view & Calendar start day preferences, and weekend day badges.',
        'Reports now show month-over-month spending comparison and breakdown by wallet type, plus CSV/Excel Import (including Money Manager exports), searchable Help Center, Android Home Screen Widget, and Quick Notification Shortcut.',
        'Fixed backup/CSV export errors (.ZIP, .JSON, .DB, & .CSV) from Settings sub-menus and fixed Gemini AI analysis during Receipt Scan.',
      ],
    ),
    AppReleaseNoteEntry(
      version: '1.10.0',
      dateLabel: '16 Des 2026',
      hasGuide: true,
      highlightsId: <String>[
        'e-Statement kini mendukung periode Bulanan, Tahunan, dan Rentang Tanggal Kustom (PDF & CSV) serta jauh lebih cepat tanpa lag.',
        'Menu Cadangkan & Pulihkan serta Ekspor Laporan di Pengaturan kini lebih rapi dalam sub-menu terpisah.',
        'Hadir Pusat Bantuan & Panduan, Panduan Singkat Awal (Welcome Tour), serta menu Kirim Masukan langsung ke pengembang.',
        'Cek pembaruan aplikasi otomatis saat terhubung ke internet (mendukung pilihan Abaikan maupun pembaruan wajib) beserta ringkasan Apa yang Baru setelah update.',
      ],
      highlightsEn: <String>[
        'e-Statement now supports Monthly, Annual, and Custom Date Ranges (PDF & CSV) with smooth multi-page generation.',
        'Backup & Restore and Report Export menus in Settings are now neatly organized into dedicated sub-menus.',
        'Added Help Center & Guide, Quick Welcome Tour, and Send Feedback options.',
        'Automatic update check when online (supporting both Ignore and mandatory updates) plus What\'s New highlights after updating.',
      ],
    ),
    AppReleaseNoteEntry(
      version: '1.9.1',
      dateLabel: '16 Des 2026',
      highlightsId: <String>[
        'Paket instalasi Android terpisah per perangkat agar ukuran aplikasi jauh lebih ringan.',
        'Opsi Simpan ke Perangkat langsung tersedia di samping Bagikan pada semua fitur ekspor.',
        'Status Gemini API Key lebih jelas dan analisis Scan Struk lebih cepat.',
      ],
      highlightsEn: <String>[
        'Split-ABI Android packages for a much smaller download and install size.',
        'Save to Device option now available alongside Share across all exports.',
        'Clearer Gemini API Key status and faster Receipt Scan analysis.',
      ],
    ),
    AppReleaseNoteEntry(
      version: '1.9.0',
      dateLabel: '16 Des 2026',
      highlightsId: <String>[
        'Ekspor e-Statement Bulanan bergaya rekening koran dalam format PDF siap cetak dan CSV.',
        'Pengingat Catat Harian otomatis dengan 2 jadwal terpisah (Siang & Malam).',
        'Tampilan Talangan Teman berpasangan agar arus kas dompet selalu transparan.',
      ],
      highlightsEn: <String>[
        'Monthly bank-style e-Statement export in print-ready PDF and CSV formats.',
        'Automatic Daily Logging Reminders with 2 separate schedules (Midday & Evening).',
        'Paired Shared Advance rows so wallet cashflow changes stay crystal clear.',
      ],
    ),
    AppReleaseNoteEntry(
      version: '1.8.0',
      dateLabel: '15 Des 2026',
      highlightsId: <String>[
        'Anggaran Bulanan per kategori di Tab Laporan lengkap dengan peringatan batas 80% & 100%.',
        'Transaksi Berulang & Tagihan Rutin dengan pencatatan cepat 1-ketuk saat jatuh tempo.',
        'Catat Piutang/Hutang langsung dari Buku Hutang & Detail Kontak serta opsi Biaya Admin Transfer.',
      ],
      highlightsEn: <String>[
        'Monthly Category Budgets in Reports with 80% & 100% spending alerts.',
        'Recurring Transactions & Routine Bills with 1-tap logging when due.',
        'Direct Receivable/Debt logging from Debt Book & Contact Detail plus Transfer Admin Fee.',
      ],
    ),
  ];

  /// Mengembalikan catatan rilis untuk versi terpasang saat ini (atau entri teratas sebagai cadangan).
  AppReleaseNoteEntry currentReleaseNote() {
    for (final AppReleaseNoteEntry entry in entries) {
      if (entry.version == AppConstants.appVersion) {
        return entry;
      }
    }
    return entries.first;
  }

  /// Mengembalikan `true` jika pengguna sudah melewati onboarding dan versi terpasang
  /// berbeda dari `last_seen_app_version` (artinya baru saja melakukan update versi/OTA).
  Future<bool> shouldShowWhatsNew({String? currentVersion}) async {
    final String targetVersion = currentVersion ?? AppConstants.appVersion;
    final Database db = await _dbHelper.database;
    final List<Map<String, Object?>> rows = await db.query(
      'app_settings',
      where: 'setting_key IN (?, ?)',
      whereArgs: <Object>[
        AppConstants.keyOnboardingPromptShown,
        AppConstants.keyLastSeenAppVersion,
      ],
    );
    String? onboardingDone;
    String? lastSeenVersion;
    for (final Map<String, Object?> row in rows) {
      final String? key = row['setting_key'] as String?;
      final String? val = row['setting_value'] as String?;
      if (key == AppConstants.keyOnboardingPromptShown) {
        onboardingDone = val;
      } else if (key == AppConstants.keyLastSeenAppVersion) {
        lastSeenVersion = val;
      }
    }
    if (onboardingDone != '1') {
      return false;
    }
    return lastSeenVersion != targetVersion;
  }

  /// Menandai versi saat ini sebagai sudah dilihat agar modal "Apa yang Baru" tidak muncul berulang.
  Future<void> markVersionSeen({String? version}) async {
    final String targetVersion = version ?? AppConstants.appVersion;
    final Database db = await _dbHelper.database;
    await db.insert(
      'app_settings',
      <String, Object?>{
        'setting_key': AppConstants.keyLastSeenAppVersion,
        'setting_value': targetVersion,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}

final Provider<ReleaseNotesService> releaseNotesServiceProvider =
    Provider<ReleaseNotesService>(
  (Ref ref) => ReleaseNotesService(DatabaseHelper.instance),
);
