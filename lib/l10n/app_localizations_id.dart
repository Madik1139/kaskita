// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'KasKita';

  @override
  String get save => 'Simpan';

  @override
  String get cancel => 'Batal';

  @override
  String get reset => 'Reset';

  @override
  String get delete => 'Hapus';

  @override
  String get edit => 'Ubah';

  @override
  String get skip => 'Lewati';

  @override
  String get close => 'Tutup';

  @override
  String get navHome => 'Beranda';

  @override
  String get navDebtBook => 'Buku Hutang';

  @override
  String get navReports => 'Laporan';

  @override
  String get navSettings => 'Pengaturan';

  @override
  String get allWallets => 'Semua Dompet';

  @override
  String get addWallet => '+ Dompet';

  @override
  String get transferAction => 'Transfer';

  @override
  String get walletTypeCash => 'Tunai';

  @override
  String get walletTypeBank => 'Bank';

  @override
  String get walletTypeEwallet => 'E-Wallet';

  @override
  String get onboardingTitle => 'Atur Saldo Awal Dompet Tunai?';

  @override
  String get onboardingSubtitle =>
      'Masukkan jumlah uang tunai yang Anda pegang saat ini, atau lewati untuk mulai dari Rp 0.';

  @override
  String get addWalletTitle => 'Tambah Dompet Baru';

  @override
  String get editWalletTitle => 'Ubah Dompet';

  @override
  String get walletNameLabel => 'Nama Dompet';

  @override
  String get walletNameHint => 'Contoh: BCA, Mandiri, GoPay';

  @override
  String get initialBalanceLabel => 'SALDO AWAL DOMPET';

  @override
  String get transferTitle => 'Transfer Antar Dompet';

  @override
  String get transferSubtitle =>
      'Mutasi saldo internal tanpa mengotori grafik pengeluaran/pemasukan.';

  @override
  String get sourceWalletLabel => 'Dari Dompet (Asal)';

  @override
  String get targetWalletLabel => 'Ke Dompet (Tujuan)';

  @override
  String get transferAmountLabel => 'NOMINAL TRANSFER';

  @override
  String get transferNoteHint =>
      'Catatan transfer (opsional, misal: Tarik Tunai ATM)';

  @override
  String get transferSuccessMsg => 'Transfer antar dompet berhasil disimpan.';

  @override
  String get walletSavedMsg => 'Dompet berhasil disimpan.';

  @override
  String get categoryManagementTitle => 'Kelola Kategori Kas';

  @override
  String get expenseTab => 'Pengeluaran';

  @override
  String get incomeTab => 'Pemasukan';

  @override
  String get addCategoryHint => 'Nama kategori kustom baru...';

  @override
  String get addCategoryBtn => 'Tambah';

  @override
  String get activeWalletBalanceLabel => 'SALDO DOMPET AKTIF';

  @override
  String selectedWalletBalanceLabel(String walletName) {
    return 'SALDO DOMPET ($walletName)';
  }

  @override
  String get safeToSpendLabel => 'Dana Aman Siap Pakai';

  @override
  String get netWorthLabel => 'Kekayaan Bersih';

  @override
  String get emptyTransactionsSubtitle =>
      'Ketuk tombol + di kanan bawah atau Transfer untuk mulai mencatat arus kas Anda.';

  @override
  String get recordTransactionBtn => 'Catat Transaksi';

  @override
  String get quickRecord => 'Catat Cepat';

  @override
  String get transactionAmountLabel => 'NOMINAL TRANSAKSI';

  @override
  String walletOutflowLabel(String walletName, String amount) {
    return '$walletName • Kas Keluar: $amount';
  }

  @override
  String transferMutationLabel(String fromWallet, String toWallet) {
    return 'Transfer: $fromWallet -> $toWallet';
  }

  @override
  String get debtBookCategoryLabel => 'Buku Hutang';

  @override
  String get transferCategoryLabel => 'Mutasi Kas';

  @override
  String get nonCashLabel => 'Non-Tunai';

  @override
  String get badgeUnpaid => 'BELUM LUNAS';

  @override
  String get badgePartial => 'DICICIL';

  @override
  String get badgePaid => 'LUNAS';

  @override
  String get badgeGood => 'AMAN';

  @override
  String get badgeLate => 'TELAT';

  @override
  String get badgeWarning => 'PERHATIAN';

  @override
  String get defaultWalletCash => 'Dompet Tunai';

  @override
  String get catFoodDrink => 'Makan & Minum';

  @override
  String get catTransportFuel => 'Transport & BBM';

  @override
  String get catDailyShopping => 'Belanja Harian';

  @override
  String get catBillsQuota => 'Tagihan & Kuota';

  @override
  String get catEntertainment => 'Hiburan & Nongkrong';

  @override
  String get catOtherExpense => 'Lainnya';

  @override
  String get catSalary => 'Gaji / Upah';

  @override
  String get catBusiness => 'Hasil Usaha';

  @override
  String get catBonusGift => 'Bonus / Pemberian';

  @override
  String get errUnexpectedUiTitle => 'Terjadi kendala tampilan';

  @override
  String get errUnexpectedGeneral =>
      'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.';

  @override
  String get errDatabaseOperation =>
      'Gagal memproses penyimpanan database lokal.';

  @override
  String get errAmountMustBePositive => 'Nominal harus lebih besar dari Rp 0.';

  @override
  String get errWalletRequired => 'Silakan pilih dompet terlebih dahulu.';

  @override
  String get errWalletNameRequired => 'Nama dompet tidak boleh kosong.';

  @override
  String get errDuplicateWalletName =>
      'Nama dompet sudah digunakan. Gunakan nama lain.';

  @override
  String get errCannotArchiveLastWallet =>
      'Tidak dapat menghapus/mengarsipkan satu-satunya dompet aktif.';

  @override
  String get errCategoryRequired =>
      'Silakan pilih kategori transaksi terlebih dahulu.';

  @override
  String get errCategoryNameRequired => 'Nama kategori tidak boleh kosong.';

  @override
  String get errContactRequired =>
      'Silakan pilih atau masukkan nama kontak teman.';

  @override
  String get errTransferSameWallet =>
      'Dompet asal dan dompet tujuan tidak boleh sama.';

  @override
  String get errInsufficientWalletBalance =>
      'Saldo dompet asal tidak mencukupi untuk transaksi ini.';

  @override
  String get errSplitAmountExceedsTotal =>
      'Total porsi talangan teman tidak boleh melebihi total bayar di kasir.';

  @override
  String get errTransactionLockedHasInstallments =>
      'Transaksi ini sudah memiliki riwayat cicilan. Batalkan cicilan terkait di Buku Hutang terlebih dahulu sebelum mengubah/menghapus transaksi awal.';

  @override
  String get errOverpaymentExceedsRemaining =>
      'Nominal pembayaran melebihi sisa tagihan yang belum lunas.';

  @override
  String get errDuplicateContactName =>
      'Nama kontak sudah terdaftar. Gunakan nama lain.';

  @override
  String errLendingCapExceededWarning(String limit) {
    return 'Perhatian: Total piutang aktif akan melewati batas Rem Piutang ($limit).';
  }

  @override
  String get errPinInvalid => 'PIN yang dimasukkan salah. Silakan coba lagi.';

  @override
  String get errBackupRestoreFailed =>
      'File cadangan tidak valid atau gagal dipulihkan.';

  @override
  String get errOtaCheckFailed =>
      'Gagal memeriksa pembaruan. Pastikan perangkat terhubung ke internet.';

  @override
  String get modeExpense => 'Pengeluaran';

  @override
  String get modeIncome => 'Pemasukan';

  @override
  String get modeReceivable => 'Piutang';

  @override
  String get modePayable => 'Hutang';

  @override
  String get modeTransfer => 'Transfer';

  @override
  String get selectWalletLabel => 'Dompet';

  @override
  String get selectCategoryLabel => 'Kategori';

  @override
  String get selectContactLabel => 'Kontak Teman';

  @override
  String get contactNameHint => 'Nama teman (pilih atau ketik baru)...';

  @override
  String get dueDateLabel => 'Jatuh Tempo';

  @override
  String get transactionDateLabel => 'Tanggal';

  @override
  String get transactionTimeLabel => 'Jam';

  @override
  String get pickTimeTooltip => 'Pilih jam';

  @override
  String get transactionNoteHint => 'Catatan transaksi (opsional)...';

  @override
  String get splitExpenseToggleTitle => 'Sekalian Talangi Teman?';

  @override
  String get splitExpenseToggleSubtitle =>
      'Pisahkan konsumsi murni Anda dari porsi piutang teman.';

  @override
  String get splitEqual5050 => 'Bagi Rata (50:50)';

  @override
  String get splitFriendShareLabel => 'Porsi Talangan Teman (Rp)';

  @override
  String splitSummaryText(
    String walletOut,
    String pureExpense,
    String contact,
    String friendShare,
  ) {
    return 'Kas Keluar: $walletOut -> Konsumsi Anda: $pureExpense | Piutang $contact: $friendShare';
  }

  @override
  String get editTransactionTitle => 'Detail & Ubah Transaksi';

  @override
  String get deleteTransactionConfirmTitle => 'Hapus Transaksi Ini?';

  @override
  String get deleteTransactionConfirmSubtitle =>
      'Saldo dompet dan buku hutang terkait akan dikembalikan (rollback) secara otomatis.';

  @override
  String get transactionSavedMsg => 'Catatan transaksi berhasil disimpan.';

  @override
  String get transactionDeletedMsg =>
      'Transaksi berhasil dihapus dan saldo telah dikembalikan.';

  @override
  String get subTabDaily => 'Harian';

  @override
  String get subTabCalendar => 'Kalender';

  @override
  String get subTabMonthly => 'Bulanan';

  @override
  String get summaryIncomeLabel => 'Pemasukan';

  @override
  String get summaryPureExpenseLabel => 'Konsumsi Murni';

  @override
  String get summaryNetDifferenceLabel => 'Selisih Bersih';

  @override
  String weekRangeLabel(int week, String startDay, String endDay) {
    return 'Minggu $week (Tgl $startDay–$endDay)';
  }

  @override
  String selectedDateTransactionsLabel(String date) {
    return 'Transaksi $date';
  }

  @override
  String get noTransactionsInPeriodTitle =>
      'Belum Ada Transaksi di Periode Ini';

  @override
  String get noTransactionsInPeriodSubtitle =>
      'Ketuk tombol Catat Transaksi di bawah atau tombol + di kanan bawah untuk mencatat transaksi.';

  @override
  String get trxTypeReceivableOut => 'Piutang Keluar';

  @override
  String get trxTypeDebtIn => 'Hutang Masuk';

  @override
  String get trxTypeReceivableSettle => 'Terima Cicilan';

  @override
  String get trxTypePayableSettle => 'Bayar Hutang';

  @override
  String get nonConsumptionBookBadge => 'Buku Hutang (Bukan Konsumsi)';

  @override
  String get debtHeaderReceivablesLabel => 'Total Piutang di Teman';

  @override
  String get debtHeaderPayablesLabel => 'Total Hutang Saya';

  @override
  String get lendingCapBarTitle => 'Batas Rem Piutang (Lending Cap)';

  @override
  String get editLendingCapTitle => 'Atur Batas Rem Piutang';

  @override
  String get editLendingCapSubtitle =>
      'Munculkan peringatan otomatis saat total uang yang tertahan di teman melewati batas ini.';

  @override
  String get filterAllContacts => 'Semua';

  @override
  String get filterTheyOweMe => 'Mereka Hutang';

  @override
  String get filterIOweThem => 'Saya Hutang';

  @override
  String get filterOverdue => 'Jatuh Tempo';

  @override
  String get addContactBtn => '+ Kontak';

  @override
  String get addContactTitle => 'Tambah Kontak Teman';

  @override
  String get contactPhoneNoteLabel =>
      'No. WhatsApp / Catatan Singkat (Opsional)';

  @override
  String get contactPhoneNoteHint => 'Contoh: 0812-xxxx / Teman Kantor';

  @override
  String get contactSavedMsg => 'Kontak berhasil disimpan.';

  @override
  String get emptyContactsTitle => 'Buku Hutang Masih Kosong';

  @override
  String get emptyContactsSubtitle =>
      'Catat pinjaman/talangan baru melalui tombol + Catat Cepat, atau tambahkan kontak teman.';

  @override
  String get contactStatusTheyOwe => 'PIUTANG • Berhutang ke Anda';

  @override
  String get contactStatusIOwe => 'HUTANG • Anda Berhutang';

  @override
  String get contactStatusSettled => 'LUNAS • Saldo Bersih Rp 0';

  @override
  String openDebtsCountLabel(int count) {
    return '$count tagihan aktif';
  }

  @override
  String get contactDetailTitle => 'Rincian Buku Hutang Kontak';

  @override
  String get settleOrPayBtn => 'Bayar / Cicil';

  @override
  String get shareInvoiceBtn => 'Struk Gambar';

  @override
  String get activeDebtsSectionTitle => 'TAGIHAN BELUM LUNAS';

  @override
  String get paymentHistorySectionTitle => 'RIWAYAT CICILAN & PELUNASAN';

  @override
  String get noActiveDebtsText => 'Tidak ada tagihan aktif untuk kontak ini.';

  @override
  String get noPaymentHistoryText =>
      'Belum ada riwayat cicilan atau pelunasan.';

  @override
  String initialAndRemainingLabel(String initial, String remaining) {
    return 'Awal: $initial • Sisa: $remaining';
  }

  @override
  String get settlementSheetTitleReceivable =>
      'Terima Pembayaran / Cicilan Piutang';

  @override
  String get settlementSheetTitlePayable => 'Bayar / Cicil Hutang Anda';

  @override
  String get settlementMethodCash => 'Tunai / Dompet';

  @override
  String get settlementMethodItemTreat => 'Barang / Traktiran';

  @override
  String get allocationModeFifo => 'Otomatis FIFO (Terlama Dulu)';

  @override
  String get recordTreatAsExpenseToggle =>
      'Catat sebagai konsumsi pengeluaran harian?';

  @override
  String get recordTreatAsExpenseSubtitle =>
      'Jika dicentang, nilai traktiran masuk ke laporan konsumsi tanpa memotong saldo dompet.';

  @override
  String payFullRemainingChip(String amount) {
    return 'Lunasi Sisa ($amount)';
  }

  @override
  String get settlementSuccessMsg => 'Pelunasan / cicilan berhasil dicatat.';

  @override
  String get cancelPaymentConfirmTitle => 'Batalkan Cicilan Ini?';

  @override
  String get cancelPaymentConfirmSubtitle =>
      'Sisa tagihan dan saldo dompet (jika tunai) akan dikembalikan seperti semula.';

  @override
  String get paymentCancelledMsg =>
      'Cicilan berhasil dibatalkan dan saldo dikembalikan.';

  @override
  String get autoNettingBannerTitle => 'Deteksi Saldo Silang (Auto-Netting)!';

  @override
  String autoNettingBannerSubtitle(String contact, String oppositeAmount) {
    return '$contact memiliki saldo berlawanan sebesar $oppositeAmount. Potong saldo silang otomatis & catat mutasi dompet di Beranda?';
  }

  @override
  String get autoNettingNonCashToggle =>
      'Non-tunai (tanpa mengubah saldo dompet)';

  @override
  String get applyAutoNettingBtn => 'Gunakan Auto-Netting';

  @override
  String get invoiceHeaderTitle => 'KASKITA • CATATAN BUKU HUTANG';

  @override
  String invoicePrintedDate(String date) {
    return 'Tanggal Cetak: $date';
  }

  @override
  String get invoiceContactName => 'Nama Kontak';

  @override
  String get invoiceStatusLabel => 'Status';

  @override
  String get invoiceRemainingTotal => 'SISA TAGIHAN BERSIH';

  @override
  String get invoiceUnpaidListTitle => 'RINCIAN TAGIHAN BELUM LUNAS:';

  @override
  String get invoiceRecentPaymentsTitle => 'RIWAYAT PEMBAYARAN TERAKHIR:';

  @override
  String get invoiceFooterText => 'Dibuat otomatis melalui aplikasi KasKita';

  @override
  String get shareInvoiceActionBtn => 'Bagikan Gambar Struk (PNG)';

  @override
  String get reportSectionTitle => 'GRAFIK & LAPORAN BULANAN';

  @override
  String get monthlyComparisonTitle =>
      'Konsumsi Murni vs Uang Tertahan (6 Bulan)';

  @override
  String get legendPureExpense => 'Konsumsi Murni';

  @override
  String get legendReceivablesOut => 'Tertahan di Teman (Piutang)';

  @override
  String get securitySectionTitle => 'KEAMANAN & PENGINGAT JATUH TEMPO';

  @override
  String get appLockToggleTitle => 'Kunci Aplikasi (PIN 6 Digit & Biometrik)';

  @override
  String get appLockToggleSubtitle =>
      'Lindungi catatan keuangan saat aplikasi dibuka.';

  @override
  String get changePinAction => 'Ubah PIN';

  @override
  String get setupPinTitle => 'Atur PIN Keamanan 6 Digit';

  @override
  String get enterPinSubtitle => 'Masukkan 6 digit angka PIN rahasia Anda.';

  @override
  String get pinSetSuccessMsg =>
      'PIN keamanan berhasil disimpan dan Kunci Aplikasi aktif.';

  @override
  String get pinDisabledMsg => 'Kunci Aplikasi dinonaktifkan.';

  @override
  String get lockScreenTitle => 'KasKita Terkunci';

  @override
  String get lockScreenSubtitle =>
      'Masukkan PIN 6 digit atau gunakan Sidik Jari / Wajah untuk membuka.';

  @override
  String get dueReminderToggleTitle => 'Pengingat Otomatis Jatuh Tempo (09.00)';

  @override
  String get dueReminderToggleSubtitle =>
      'Jadwalkan notifikasi lokal H-1 dan Hari-H tagihan aktif.';

  @override
  String remindersScheduledMsg(int count) {
    return '$count pengingat jatuh tempo berhasil dijadwalkan.';
  }

  @override
  String get dataBackupSectionTitle => 'CADANGKAN & EKSPOR DATA LOKAL';

  @override
  String get exportBackupJsonBtn => 'Cadangkan (.JSON)';

  @override
  String get exportBackupDbBtn => 'Cadangkan (.DB)';

  @override
  String get restoreBackupBtn => 'Pulihkan Cadangan (.ZIP / .JSON / .DB)';

  @override
  String get exportCsvBtn => 'Ekspor Laporan (.CSV)';

  @override
  String get backupRestoredMsg =>
      'Data berhasil dipulihkan! Seluruh buku kas telah disinkronkan.';

  @override
  String get otaSectionTitle => 'PEMBARUAN APLIKASI & TENTANG';

  @override
  String get currentVersionLabel => 'Versi Terpasang';

  @override
  String get checkUpdateBtn => 'Cek Pembaruan (GitHub OTA)';

  @override
  String get checkingUpdateMsg => 'Memeriksa rilis terbaru di GitHub...';

  @override
  String updateAvailableTitle(String version) {
    return 'Pembaruan Tersedia ($version)';
  }

  @override
  String alreadyLatestVersionMsg(String version) {
    return 'Anda sudah menggunakan versi terbaru ($version).';
  }

  @override
  String get downloadUpdateBtn => 'Unduh / Buka Rilis';

  @override
  String get preferencesSectionTitle => 'TAMPILAN & BAHASA';

  @override
  String get languageSettingTitle => 'Bahasa Aplikasi';

  @override
  String get languageIndonesian => 'Indonesia';

  @override
  String get languageEnglish => 'Inggris';

  @override
  String get themeSettingTitle => 'Tema Tampilan';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get ledgerManagementSectionTitle => 'MANAJEMEN DOMPET & KATEGORI';

  @override
  String get walletManagementTitle => 'Kelola Dompet';

  @override
  String walletManagementSubtitle(int count) {
    return '$count dompet aktif • Tambah, ubah, atau arsipkan';
  }

  @override
  String categoryManagementSubtitle(int count) {
    return '$count kategori kas • Tambah atau hapus kategori kustom';
  }

  @override
  String get walletManagementSheetTitle => 'Kelola Dompet Kas';

  @override
  String get addNewWalletBtn => 'Tambah Dompet Baru';

  @override
  String get resetDataTitle => 'Reset Semua Data (Rp0)';

  @override
  String get resetDataSubtitle =>
      'Hapus seluruh transaksi, hutang, dan kontak, lalu kembalikan dompet awal ke Rp 0.';

  @override
  String get resetDataConfirmTitle => 'Reset Seluruh Data ke Rp 0?';

  @override
  String get resetDataConfirmSubtitle =>
      'Seluruh catatan transaksi, dompet tambahan, kontak, dan riwayat hutang-piutang akan dihapus permanen. Pastikan Anda sudah mencadangkan data jika diperlukan.';

  @override
  String get resetDataConfirmBtn => 'Ya, Reset Data';

  @override
  String get resetDataSuccessMsg => 'Seluruh data berhasil di-reset ke Rp 0.';

  @override
  String get dateToday => 'Hari Ini';

  @override
  String get dateYesterday => 'Kemarin';

  @override
  String get selectWalletTitle => 'Pilih Dompet';

  @override
  String get selectCategoryTitle => 'Pilih Kategori';

  @override
  String get editContactTitle => 'Ubah Kontak';

  @override
  String get contactUpdatedMsg => 'Data kontak berhasil diperbarui.';

  @override
  String get deleteContactConfirmTitle => 'Hapus Kontak Ini?';

  @override
  String deleteContactConfirmSubtitle(String name) {
    return 'Kontak $name akan dihapus. Catatan transaksi dompet di Beranda tetap aman.';
  }

  @override
  String get contactDeletedMsg => 'Kontak berhasil dihapus.';

  @override
  String get currentBalanceLabel => 'Saldo Saat Ini';

  @override
  String get archivedWalletSuffix => '(Diarsipkan)';

  @override
  String get nextStepBtn => 'Lanjut';

  @override
  String get doneStepBtn => 'Selesai';

  @override
  String get settlementTrxInfoTitle => 'Catatan Pelunasan Buku Hutang';

  @override
  String get settlementTrxInfoBody =>
      'Transaksi ini terhubung dengan pelunasan di Buku Hutang. Untuk membatalkannya, buka tab Buku Hutang -> Detail Kontak -> Riwayat Pembayaran.';

  @override
  String get settlementNoteHint => 'Catatan pelunasan (opsional)';

  @override
  String get reportPeriodDaily => 'Harian';

  @override
  String get reportPeriodWeekly => 'Mingguan';

  @override
  String get reportPeriodMonthly => 'Bulanan';

  @override
  String get reportPeriodYearly => 'Tahunan';

  @override
  String get incomeCategoryBreakdownTitle => 'Pemasukan per Kategori';

  @override
  String get expenseCategoryBreakdownTitle => 'Pengeluaran per Kategori';

  @override
  String get errContactHasLinkedDebts =>
      'Kontak ini masih memiliki catatan hutang/piutang terkait. Hapus transaksi terkait terlebih dahulu sebelum menghapus kontak.';

  @override
  String get errCannotArchiveNonZeroWallet =>
      'Saldo dompet masih belum Rp 0. Transfer atau kosongkan saldonya terlebih dahulu sebelum mengarsipkan.';

  @override
  String get errDuplicateCategoryName => 'Nama kategori sudah digunakan.';

  @override
  String get errPinLockedTooManyAttempts =>
      'Terlalu banyak percobaan PIN salah. Silakan tunggu beberapa saat sebelum mencoba lagi.';

  @override
  String get confirmPinSubtitle =>
      'Masukkan ulang 6 digit PIN Anda untuk konfirmasi.';

  @override
  String get pinMismatchError =>
      'PIN konfirmasi tidak cocok. Silakan ulangi dari awal.';

  @override
  String get verifyCurrentPinTitle => 'Verifikasi PIN Saat Ini';

  @override
  String get verifyCurrentPinSubtitle =>
      'Masukkan PIN 6 digit saat ini untuk melanjutkan.';

  @override
  String get overdraftConfirmTitle => 'Saldo Dompet Akan Minus';

  @override
  String get overdraftConfirmSubtitle =>
      'Aksi ini akan membuat saldo dompet menjadi minus. Apakah Anda yakin ingin tetap melanjutkan?';

  @override
  String get overdraftCurrentBalanceLabel => 'Saldo saat ini';

  @override
  String get overdraftProjectedBalanceLabel => 'Perkiraan saldo akhir';

  @override
  String get overdraftConfirmSaveBtn => 'Tetap Simpan';

  @override
  String get overdraftConfirmContinueBtn => 'Tetap Lanjutkan';

  @override
  String get noteSuggestionsTitle => 'Rekomendasi Catatan';

  @override
  String get clearNoteTooltip => 'Hapus catatan';

  @override
  String get calculatorTooltip => 'Kalkulator';

  @override
  String get numpadModeLabel => 'Numpad';

  @override
  String get calculatorApplyBtn => 'Pakai';

  @override
  String get calculatorClearTooltip => 'Bersihkan';

  @override
  String get calculatorErrDivideByZero => 'Tidak bisa dibagi 0';

  @override
  String get calculatorErrNegative => 'Hasil tidak boleh minus';

  @override
  String get calculatorErrExceedsMax => 'Melebihi batas nominal';

  @override
  String get hideBalanceCardTooltip => 'Sembunyikan kartu saldo';

  @override
  String get showBalanceCardTooltip => 'Tampilkan kartu saldo';

  @override
  String get previousPeriodTooltip => 'Periode sebelumnya';

  @override
  String get nextPeriodTooltip => 'Periode berikutnya';

  @override
  String get jumpToCurrentPeriodTooltip => 'Kembali ke bulan ini';

  @override
  String contactListHeader(int count) {
    return 'Daftar Kontak ($count)';
  }

  @override
  String get tryAgainBtn => 'Coba Lagi';

  @override
  String get errWalletArchivedLocked =>
      'Dompet terkait transaksi ini sudah diarsipkan. Aktifkan kembali dompet terlebih dahulu untuk mengubah atau menghapus catatan ini.';

  @override
  String get errNonCashAutoNettingNotEditable =>
      'Transaksi sisa Auto-Netting non-tunai tidak dapat diubah langsung ke dompet. Hapus transaksi jika ingin mencatat ulang.';

  @override
  String get archiveWalletConfirmTitle => 'Arsipkan Dompet?';

  @override
  String get archiveWalletConfirmSubtitle =>
      'Dompet ini akan disembunyikan dari daftar dompet aktif, namun riwayat transaksi lamanya tetap tersimpan.';

  @override
  String get archiveWalletConfirmBtn => 'Arsipkan';

  @override
  String get restoreBackupConfirmTitle => 'Pulihkan Cadangan?';

  @override
  String get restoreBackupConfirmSubtitle =>
      'Seluruh data transaksi, dompet, kategori, kontak, dan buku hutang saat ini akan ditimpa secara permanen oleh file cadangan. Lanjutkan?';

  @override
  String get restoreBackupConfirmBtn => 'Pilih File & Pulihkan';

  @override
  String get backspaceTooltip => 'Hapus digit terakhir';

  @override
  String get biometricUnlockTooltip => 'Buka kunci dengan biometrik';

  @override
  String get swapWalletsTooltip => 'Tukar dompet asal dan tujuan';

  @override
  String pinDigitsEnteredSemantics(int entered, int total) {
    return '$entered dari $total digit PIN terisi';
  }

  @override
  String get calcDivideTooltip => 'Bagi';

  @override
  String get calcMultiplyTooltip => 'Kali';

  @override
  String get calcSubtractTooltip => 'Kurang';

  @override
  String get calcAddTooltip => 'Tambah';

  @override
  String get calcDecimalTooltip => 'Koma desimal';

  @override
  String get calcEqualsTooltip => 'Hitung hasil';

  @override
  String sixMonthChartSemantics(String details) {
    return 'Grafik perbandingan 6 bulan terakhir: $details';
  }

  @override
  String get quickChip10k => '+10rb';

  @override
  String get quickChip20k => '+20rb';

  @override
  String get quickChip50k => '+50rb';

  @override
  String get quickChip100k => '+100rb';

  @override
  String invoiceShareCaption(String name, String amount) {
    return 'Ringkasan Buku Hutang KasKita - $name ($amount)';
  }

  @override
  String deleteCategoryConfirmTitle(String name) {
    return 'Hapus Kategori \"$name\"?';
  }

  @override
  String get deleteCategoryConfirmSubtitle =>
      'Kategori ini akan dihapus dari daftar. Transaksi lama yang pernah menggunakan kategori ini tetap tersimpan tanpa mengubah saldo dompet.';

  @override
  String get emptyCategoryExpensePeriodText =>
      'Belum ada data pengeluaran konsumsi pada periode terpilih.';

  @override
  String get emptyCategoryIncomePeriodText =>
      'Belum ada data pemasukan pada periode terpilih.';

  @override
  String get deleteContactBlockedTitle => 'Kontak Tidak Dapat Dihapus';

  @override
  String deleteContactBlockedSubtitle(String name) {
    return 'Kontak \"$name\" masih memiliki catatan hutang atau piutang terkait. Selesaikan atau hapus seluruh transaksi terkait terlebih dahulu sebelum menghapus kontak ini.';
  }

  @override
  String get mutationDetailTitle => 'Detail Mutasi';

  @override
  String get deleteMutationActionBtn => 'Hapus Transaksi Ini';

  @override
  String get lockedTransactionTooltip =>
      'Transaksi terkunci karena sudah memiliki riwayat cicilan';

  @override
  String get loadingDataSemantics => 'Memuat data';

  @override
  String lendingCapProgressSemantics(int percent) {
    return 'Penggunaan batas rem piutang $percent%';
  }

  @override
  String debtPaidProgressSemantics(int percent) {
    return 'Progres pelunasan $percent%';
  }

  @override
  String get errOtaRateLimited =>
      'Batas permintaan ke server pembaruan tercapai. Coba lagi beberapa saat lagi.';

  @override
  String get errOtaNoReleaseFound =>
      'Belum ada rilis pembaruan yang tersedia saat ini.';

  @override
  String get emptyFilteredContactsTitle => 'Tidak Ada Kontak pada Filter Ini';

  @override
  String get emptyFilteredContactsSubtitle =>
      'Coba pilih filter lain atau tambahkan catatan hutang/piutang baru.';

  @override
  String get biometricFailedMsg =>
      'Autentikasi biometrik gagal atau dibatalkan.';

  @override
  String get clearDueDateTooltip => 'Hapus tanggal jatuh tempo';

  @override
  String get calendarMutationLegend => 'Mutasi / Transfer / Pelunasan';

  @override
  String get calendarMutationDotSemantics =>
      'Memiliki mutasi dompet atau pelunasan';

  @override
  String get notificationPermissionDeniedMsg =>
      'Izin notifikasi ditolak. Aktifkan izin notifikasi di pengaturan perangkat agar pengingat jatuh tempo dapat muncul.';

  @override
  String noteSuggestionsCountSemantics(int count) {
    return '$count rekomendasi catatan tersedia';
  }

  @override
  String get voiceRecordTooltip => 'Catat dengan suara';

  @override
  String get receiptScanTooltip => 'Scan struk atau gambar';

  @override
  String get voiceInputBtnLabel => 'Suara';

  @override
  String get receiptScanBtnLabel => 'Scan Struk';

  @override
  String get voiceInputSheetTitle => 'Catat dengan Suara';

  @override
  String get voiceListeningStatus =>
      'Sedang mendengarkan... ucapkan transaksi Anda';

  @override
  String get voiceIdleStatus => 'Ketuk mikrofon lalu ucapkan transaksi Anda';

  @override
  String get voiceExampleHint =>
      'Contoh: \"Makan nasi padang 35 ribu\" atau \"Gaji 5 juta\"';

  @override
  String get voiceTranscriptPlaceholder =>
      'Transkrip suara akan muncul di sini...';

  @override
  String get voiceParsedPreviewTitle => 'Hasil Deteksi Otomatis';

  @override
  String get voiceRetryBtn => 'Ulangi';

  @override
  String get voiceStopBtn => 'Selesai Bicara';

  @override
  String get voiceStartBtn => 'Mulai Bicara';

  @override
  String get applyToFormBtn => 'Terapkan ke Form';

  @override
  String get receiptSourceSheetTitle => 'Pilih Sumber Gambar';

  @override
  String get receiptSourceCamera => 'Ambil Foto dari Kamera';

  @override
  String get receiptSourceGallery => 'Pilih Gambar dari Galeri';

  @override
  String get receiptScanPreviewTitle => 'Hasil Scan Struk';

  @override
  String get receiptScanningStatus => 'Membaca teks & nominal struk...';

  @override
  String get receiptNoAmountDetected =>
      'Nominal tidak terbaca otomatis. Anda tetap bisa mengisi manual di form.';

  @override
  String get saveReceiptPhotoToggleTitle => 'Simpan foto struk di transaksi';

  @override
  String get saveReceiptPhotoToggleSubtitle =>
      'Default nonaktif untuk hemat memori. Aktifkan jika ingin menyimpan bukti foto.';

  @override
  String get receiptRawTextToggle => 'Lihat teks hasil bacaan (OCR)';

  @override
  String get receiptAttachmentSectionTitle => 'Foto Struk Tersimpan';

  @override
  String get receiptAttachmentSavedHint => 'Tersimpan lokal di perangkat';

  @override
  String get receiptAttachmentViewTooltip => 'Lihat foto struk';

  @override
  String get receiptAttachmentRemoveTooltip => 'Hapus foto struk';

  @override
  String get receiptAttachmentReplaceBtn => 'Ganti / Scan Ulang';

  @override
  String get receiptAttachmentAttachBtn => 'Tambah Foto Struk';

  @override
  String get receiptHasPhotoTooltip => 'Memiliki foto struk tersimpan';

  @override
  String get receiptViewerTitle => 'Foto Struk Transaksi';

  @override
  String get receiptImageMissingMsg =>
      'File foto struk tidak ditemukan di perangkat.';

  @override
  String get exportBackupZipBtn => 'Cadangkan Lengkap + Foto (.zip)';

  @override
  String get exportBackupZipSubtitle =>
      'Mencadangkan seluruh data & foto struk tersimpan';

  @override
  String get errVoiceInputUnavailable =>
      'Layanan pengenalan suara tidak tersedia di perangkat ini.';

  @override
  String get errVoicePermissionDenied =>
      'Izin mikrofon ditolak. Aktifkan izin mikrofon di pengaturan perangkat untuk menggunakan input suara.';

  @override
  String get errReceiptScanFailed =>
      'Gagal memproses gambar struk. Coba ambil foto ulang dengan pencahayaan lebih jelas.';

  @override
  String get errCameraPermissionDenied =>
      'Izin kamera ditolak. Aktifkan izin kamera di pengaturan perangkat untuk memotret struk.';

  @override
  String get errAiApiKeyInvalid =>
      'Gemini API Key tidak valid atau ditolak. Periksa kembali key Anda di Pengaturan.';

  @override
  String get errAiRateLimited =>
      'Kuota permintaan Gemini API tercapai. Menggunakan deteksi lokal sementara.';

  @override
  String get errAiRequestFailed =>
      'Gagal menghubungi layanan Gemini AI. Menggunakan hasil deteksi lokal (offline).';

  @override
  String get aiSectionTitle => 'ASISTEN AI PINTAR (OPSIONAL • BYOK)';

  @override
  String get aiAssistantToggleTitle => 'Aktifkan AI (Gemini BYOK)';

  @override
  String get aiAssistantToggleSubtitle =>
      'Memahami kalimat kompleks, talangan, & struk buram. Otomatis fallback ke lokal saat offline.';

  @override
  String get aiApiKeyTitle => 'Gemini API Key';

  @override
  String get aiApiKeyNotConfigured => 'Belum diatur • Ketuk untuk menambahkan';

  @override
  String get aiModelLabel => 'Model Gemini';

  @override
  String get aiSetupSheetTitle => 'Atur Gemini API Key (BYOK)';

  @override
  String get aiApiKeyInputLabel => 'Gemini API Key';

  @override
  String get aiApiKeyInputHint => 'Tempel API Key (AIza... / AQ....)';

  @override
  String get aiGetFreeKeyBtn => 'Dapatkan API Key Gratis di Google AI Studio';

  @override
  String get aiPrivacyNote =>
      'API Key disimpan terenkripsi di perangkat (tidak ikut file backup). Saat aktif, transkrip suara/foto struk dikirim ke Google Gemini API untuk dianalisis.';

  @override
  String get aiTestAndSaveBtn => 'Uji & Simpan Key';

  @override
  String get aiDeleteKeyBtn => 'Hapus Key';

  @override
  String get aiKeySavedMsg =>
      'Gemini API Key berhasil diverifikasi dan disimpan.';

  @override
  String get aiKeyDeletedMsg => 'Gemini API Key berhasil dihapus.';

  @override
  String get aiStatusBadgeActive => 'AI Gemini';

  @override
  String get aiStatusBadgeOffline => 'Offline Lokal';

  @override
  String get aiAnalyzingStatus => 'Menganalisis dengan Gemini AI...';

  @override
  String get aiRefineWithAiBtn => 'Analisis AI';

  @override
  String get aiFallbackOfflineNotice =>
      'Mode AI tidak terjangkau — menggunakan hasil deteksi lokal.';

  @override
  String get speedDialManualLabel => 'Catat Manual';

  @override
  String get speedDialScanLabel => 'Scan Struk';

  @override
  String get speedDialVoiceLabel => 'Catat Suara';

  @override
  String get speedDialCloseTooltip => 'Tutup menu catat';

  @override
  String addRecordForDateTooltip(String date) {
    return 'Tambah catatan untuk $date';
  }

  @override
  String get addDescriptionBtn => 'Tambah deskripsi';

  @override
  String get hideDescriptionBtn => 'Sembunyikan deskripsi';

  @override
  String get transactionDescriptionLabel => 'Deskripsi (Opsional)';

  @override
  String get transactionDescriptionHint =>
      'Rincian tambahan, lokasi, daftar barang, dll.';

  @override
  String get clearDescriptionTooltip => 'Hapus deskripsi';

  @override
  String get hasDescriptionTooltip => 'Memiliki deskripsi tambahan';

  @override
  String selectedCountLabel(int count) {
    return '$count terpilih';
  }

  @override
  String get cancelSelectionTooltip => 'Batal pilih';

  @override
  String get selectAllTooltip => 'Pilih semua';

  @override
  String get deselectAllTooltip => 'Batal pilih semua';

  @override
  String get multiSelectPaymentExcludedMsg =>
      'Catatan pelunasan hutang/piutang otomatis hanya dapat dikelola dari Buku Hutang.';

  @override
  String get bulkEditUnsupportedTooltip =>
      'Ubah massal hanya mendukung catatan Pengeluaran, Pemasukan, Piutang, atau Hutang.';

  @override
  String bulkDeleteConfirmTitle(int count) {
    return 'Hapus $count Catatan?';
  }

  @override
  String get bulkDeleteConfirmSubtitle =>
      'Saldo dompet dan buku hutang terkait akan disesuaikan kembali secara otomatis.';

  @override
  String bulkDeleteSuccessMsg(int count) {
    return '$count catatan berhasil dihapus.';
  }

  @override
  String bulkEditTitle(int count) {
    return 'Ubah $count Catatan';
  }

  @override
  String get bulkEditSubtitle =>
      'Centang bagian yang ingin diubah secara seragam.';

  @override
  String get bulkEditDateLabel => 'Ubah Tanggal';

  @override
  String get bulkEditWalletLabel => 'Pindah ke Dompet';

  @override
  String get bulkEditCategoryLabel => 'Ubah Kategori';

  @override
  String get bulkEditCategoryMixedHint =>
      'Hanya tersedia jika semua catatan bertipe sama (Pengeluaran atau Pemasukan).';

  @override
  String bulkEditSuccessMsg(int count) {
    return '$count catatan berhasil diperbarui.';
  }

  @override
  String get splitAddFriendBtn => 'Tambah Teman';

  @override
  String get splitRemoveFriendTooltip => 'Hapus teman';

  @override
  String get splitEqualWithMeBtn => 'Bagi Rata (+Saya)';

  @override
  String get splitEqualFriendsOnlyBtn => 'Bagi Rata (Teman)';

  @override
  String splitMultiSummaryText(
    String walletOut,
    String pureExpense,
    int count,
    String friendShare,
  ) {
    return 'Kas Keluar: $walletOut -> Konsumsi Anda: $pureExpense | Piutang ($count teman): $friendShare';
  }

  @override
  String get splitFullTalanganInfo =>
      'Talangan penuh (100%) — tercatat sebagai piutang, pengeluaran Anda Rp 0.';

  @override
  String fullTalanganSubtitle(String wallet, String contacts) {
    return '$wallet • Talangan Penuh • $contacts';
  }

  @override
  String get replaceReceiptPhotoTitle => 'Ganti Foto Struk';

  @override
  String get replaceReceiptPhotoSubtitle =>
      'Pilih apakah hanya mengganti lampiran foto tanpa mengubah data, atau memindai ulang untuk memperbarui rincian catatan.';

  @override
  String get replacePhotoOnlyBtn => 'Ganti Foto Saja';

  @override
  String get replacePhotoAndScanBtn => 'Pindai & Perbarui';

  @override
  String get lockedTransactionBannerTitle =>
      'Catatan Terkunci (Sudah Ada Cicilan)';

  @override
  String get lockedTransactionBannerSubtitle =>
      'Catatan ini tidak dapat diubah atau dihapus karena sudah memiliki riwayat cicilan/pelunasan di Buku Hutang. Batalkan cicilan terlebih dahulu jika ingin mengeditnya.';

  @override
  String get openInDebtBookBtn => 'Buka di Buku Hutang';

  @override
  String deleteContactHasHistorySubtitle(String name) {
    return 'Kontak $name sudah lunas, namun masih memiliki riwayat hutang/piutang sehingga tidak dapat dihapus demi menjaga akurasi buku kas.';
  }

  @override
  String get autoLockGraceTitle => 'Jeda Kunci Otomatis';

  @override
  String get autoLockGraceImmediate => 'Segera';

  @override
  String autoLockGraceSeconds(int seconds) {
    return '$seconds detik';
  }

  @override
  String autoLockGraceMinutes(int minutes) {
    return '$minutes menit';
  }

  @override
  String get aiDeleteKeyConfirmSubtitle =>
      'API key Gemini akan dihapus dari penyimpanan aman perangkat dan mode AI cerdas akan dinonaktifkan.';

  @override
  String splitEditingContextBanner(String name, String myShare) {
    return 'Mengisi porsi: $name • Porsi Anda: $myShare';
  }

  @override
  String get mutationBadgeLabel => 'Mutasi';

  @override
  String get searchTransactionsTooltip => 'Cari transaksi';

  @override
  String get searchTransactionsHint =>
      'Cari catatan, teman, kategori, nominal...';

  @override
  String get searchFilterSplit => 'Talangan';

  @override
  String searchResultsCount(int count) {
    return '$count hasil ditemukan';
  }

  @override
  String get searchEmptyTitle => 'Tidak Ada Catatan Cocok';

  @override
  String get searchEmptySubtitle =>
      'Coba kata kunci lain atau ubah filter yang dipilih.';

  @override
  String get reportCashflowTitle => 'Ringkasan Arus Kas';

  @override
  String savingsRateBadge(String percent) {
    return 'Tabungan $percent%';
  }

  @override
  String get chartModeExpenseVsReceivable => 'Konsumsi vs Piutang';

  @override
  String get chartModeIncomeVsExpense => 'Pemasukan vs Konsumsi';

  @override
  String categoryTrxCountLabel(int count) {
    return '$count catatan';
  }

  @override
  String get viewCategoryTransactionsTooltip => 'Lihat rincian catatan';

  @override
  String get selectPeriodTitle => 'Pilih Bulan & Tahun';

  @override
  String get currentMonthQuickBtn => 'Bulan Ini';

  @override
  String get manageWalletsShortBtn => 'Kelola';

  @override
  String get balanceExplainerTitle => 'Cara Hitung Indikator Saldo';

  @override
  String get balanceExplainerSubtitle =>
      'Dana Aman menghitung total seluruh dompet dikurangi hutang yang wajib Anda bayar. Kekayaan Bersih menambahkan piutang aktif dari teman.';

  @override
  String get searchContactsHint => 'Cari nama teman atau nomor...';

  @override
  String get sortContactsTooltip => 'Urutkan kontak';

  @override
  String get sortByBalanceLabel => 'Saldo Terbesar';

  @override
  String get sortByDueDateLabel => 'Jatuh Tempo Terdekat';

  @override
  String get sortByNameLabel => 'Nama (A–Z)';

  @override
  String get editDueDateTooltip => 'Ubah jatuh tempo';

  @override
  String get dueDateUpdatedMsg => 'Tanggal jatuh tempo diperbarui.';

  @override
  String get copySummaryTextBtn => 'Salin Teks';

  @override
  String get sendWhatsAppBtn => 'WhatsApp';

  @override
  String get invoiceTextCopiedMsg => 'Ringkasan tagihan disalin ke papan klip.';

  @override
  String get whatsappLaunchFailedMsg =>
      'Tidak dapat membuka WhatsApp di perangkat ini.';

  @override
  String morePaymentsCountLabel(int count) {
    return '+$count pembayaran lainnya';
  }

  @override
  String get recordDebtForContactBtn => 'Catat Piutang / Hutang';

  @override
  String get dailyReminderToggleTitle => 'Pengingat Catat Harian';

  @override
  String get dailyReminderToggleSubtitle =>
      'Notifikasi harian untuk mengingatkan mencatat pengeluaran & talangan.';

  @override
  String get dailyReminderTimeTitle => 'Jam Pengingat Harian';

  @override
  String dailyReminderScheduledMsg(String time) {
    return 'Pengingat harian aktif setiap pukul $time.';
  }

  @override
  String get transferAdminFeeLabel => 'Biaya Admin';

  @override
  String get transferAdminFeeNone => 'Gratis';

  @override
  String get transferAdminFeeNote => 'Biaya Admin Transfer';

  @override
  String get walletReconcileToggleTitle =>
      'Catat selisih sebagai transaksi penyesuaian saldo';

  @override
  String walletReconcileNote(String wallet) {
    return 'Penyesuaian Saldo ($wallet)';
  }

  @override
  String get monthlyBudgetTitle => 'Anggaran Bulanan';

  @override
  String get manageBudgetsBtn => 'Atur';

  @override
  String get monthlyBudgetEmptyHint =>
      'Belum ada batas anggaran kategori. Ketuk Atur untuk memantau pengeluaran bulanan.';

  @override
  String get budgetMonthlyLimitLabel => 'BATAS BULANAN';

  @override
  String get budgetSavedMsg => 'Anggaran kategori disimpan.';

  @override
  String get recurringTitle => 'Transaksi Berulang & Tagihan';

  @override
  String get recurringSubtitle =>
      'Kelola kost, Wi-Fi, gaji, atau tagihan bulanan tetap';

  @override
  String get recurringNameHint => 'Contoh: Wi-Fi Rumah, Kost, Gaji Bulanan';

  @override
  String get recurringDayLabel => 'Tgl/Bulan';

  @override
  String recurringEveryDayLabel(int day) {
    return 'Tiap tgl $day';
  }

  @override
  String get recurringEmptyTitle => 'Belum Ada Jadwal Rutin';

  @override
  String get recurringEmptySubtitle =>
      'Tambahkan tagihan atau pemasukan bulanan agar bisa dicatat dalam 1 ketukan.';

  @override
  String recurringDueSingleTitle(String title) {
    return 'Tagihan Rutin: $title';
  }

  @override
  String recurringDueMultiTitle(String title, int extra) {
    return 'Tagihan Rutin: $title (+$extra lainnya)';
  }

  @override
  String get recurringRecordNowBtn => 'Catat';

  @override
  String get dailyReminderMiddayTitle => 'Pengingat Siang';

  @override
  String get dailyReminderEveningTitle => 'Pengingat Malam';

  @override
  String dailyReminderSlotScheduledMsg(String slot, String time) {
    return 'Pengingat $slot aktif setiap pukul $time.';
  }

  @override
  String get dailyReminderEnabledMsg => 'Pengingat catat harian diaktifkan.';

  @override
  String get splitReceivableRowCategory => 'Talangan Teman';

  @override
  String splitReceivableRowNote(String note) {
    return 'Talangan: $note';
  }

  @override
  String splitReceivableRowSubtitle(String wallet, String contact) {
    return '$wallet • $contact • Buku Hutang (Bukan Konsumsi)';
  }

  @override
  String splitExpenseShareSubtitle(String wallet, String total) {
    return '$wallet • Porsi Anda (Kas Keluar: $total)';
  }

  @override
  String get exportStatementBtn => 'Ekspor e-Statement Bulanan';

  @override
  String get exportStatementSubtitle =>
      'Buat rekening koran bulanan PDF atau CSV per periode & dompet';

  @override
  String get exportStatementShortBtn => 'e-Statement';

  @override
  String get statementSheetTitle => 'Ekspor e-Statement Bulanan';

  @override
  String get statementSheetSubtitle =>
      'Pilih bulan, dompet, dan format dokumen untuk dibagikan atau disimpan.';

  @override
  String get statementPeriodLabel => 'Periode Bulan';

  @override
  String get statementWalletLabel => 'Dompet';

  @override
  String get statementFormatPdfTitle => 'PDF e-Statement (Rekening Koran)';

  @override
  String get statementFormatPdfSubtitle =>
      'Ringkasan saldo, arus kas, rincian kategori, & mutasi rapi siap cetak.';

  @override
  String get statementFormatCsvTitle => 'CSV Bulanan (Excel / Sheets)';

  @override
  String get statementFormatCsvSubtitle =>
      'Tabel data transaksi periode terpilih untuk diolah di spreadsheet.';

  @override
  String get statementExportActionBtn => 'Buat & Bagikan';

  @override
  String get statementGeneratedMsg => 'e-Statement berhasil dibuat.';

  @override
  String get statementEmptyNotice =>
      'Belum ada transaksi tercatat pada periode & dompet ini. Dokumen tetap bisa diekspor sebagai ringkasan kosong.';

  @override
  String get saveToDeviceBtn => 'Simpan ke Perangkat';

  @override
  String get shareFileBtn => 'Bagikan';

  @override
  String get exportDestinationTitle => 'Pilih Tujuan Ekspor';

  @override
  String get saveToDeviceSubtitle =>
      'Simpan file langsung ke folder penyimpanan perangkat';

  @override
  String get shareFileSubtitle =>
      'Kirim melalui WhatsApp, Email, Google Drive, atau aplikasi lain';

  @override
  String get fileSavedToDeviceMsg => 'File berhasil disimpan ke perangkat.';

  @override
  String get saveInvoiceImageBtn => 'Simpan Gambar';

  @override
  String get statementSavedMsg => 'e-Statement berhasil disimpan ke perangkat.';

  @override
  String get statementLoadingPreview => 'Memuat ringkasan transaksi...';

  @override
  String get rescanReceiptBtn => 'Pindai Ulang';

  @override
  String get aiKeyStatusSavedBadge => 'Tersimpan';

  @override
  String get aiKeyStatusMissingBadge => 'Belum Diatur';

  @override
  String get aiKeySavedBannerTitle => 'API Key Sudah Tersimpan';

  @override
  String aiKeySavedBannerSubtitle(String maskedKey) {
    return 'Key tersimpan ($maskedKey). Kosongkan kolom di bawah jika hanya ingin mengganti model atau menguji ulang key.';
  }

  @override
  String get aiKeyMissingBannerTitle => 'API Key Belum Ditambahkan';

  @override
  String get aiKeyMissingBannerSubtitle =>
      'Tempelkan Gemini API Key Anda di bawah untuk mengaktifkan analisis AI pada Scan Struk & Catat Suara.';

  @override
  String get aiApiKeyReplaceLabel => 'Ganti Gemini API Key (Opsional)';

  @override
  String get statementTypeLabel => 'Jenis Periode';

  @override
  String get statementTypeMonthly => 'Bulanan';

  @override
  String get statementTypeAnnual => 'Tahunan';

  @override
  String get statementTypeCustom => 'Kustom';

  @override
  String get statementSheetTitleGeneral => 'Ekspor e-Statement';

  @override
  String get statementSheetSubtitleGeneral =>
      'Pilih jenis periode (Bulanan, Tahunan, atau Kustom), dompet, dan format PDF/CSV.';

  @override
  String get statementYearLabel => 'Tahun';

  @override
  String get statementDateRangeLabel => 'Rentang Tanggal';

  @override
  String get statementPickDateRangeHint =>
      'Ketuk untuk memilih tanggal mulai & akhir';

  @override
  String get statementFormatCsvTitleGeneral =>
      'CSV e-Statement (Excel / Sheets)';

  @override
  String get statementSaveCancelledMsg => 'Penyimpanan file dibatalkan.';

  @override
  String get backupSubmenuTitle => 'Cadangkan & Pulihkan Data';

  @override
  String get backupSubmenuSubtitle =>
      'Cadangkan penuh (.ZIP), format lanjutan (.JSON / .DB), & pulihkan data';

  @override
  String get backupRecommendedBadge => 'Disarankan';

  @override
  String get backupAdvancedFormatsTitle => 'FORMAT CADANGAN LANJUTAN';

  @override
  String get backupJsonSubtitle =>
      'Data teks ringan tanpa foto struk, aman lintas versi aplikasi';

  @override
  String get backupDbSubtitle =>
      'Salinan database SQLite mentah tanpa foto struk (untuk keperluan teknis)';

  @override
  String get backupRestoreSectionTitle => 'PULIHKAN DATA';

  @override
  String get backupRestoreSubtitle =>
      'Mendukung file cadangan .ZIP, .JSON, maupun .DB';

  @override
  String get exportSubmenuTitle => 'Ekspor Laporan & e-Statement';

  @override
  String get exportSubmenuSubtitle =>
      'e-Statement Bulanan, Tahunan, Rentang Kustom (PDF/CSV), & CSV semua data';

  @override
  String get exportStatementAnnualTitle => 'e-Statement Tahunan (PDF / CSV)';

  @override
  String get exportStatementAnnualSubtitle =>
      'Rekap 12 bulan, ringkasan kategori setahun, & mutasi lengkap';

  @override
  String get exportStatementCustomTitle =>
      'e-Statement Rentang Kustom (PDF / CSV)';

  @override
  String get exportStatementCustomSubtitle =>
      'Pilih tanggal mulai & akhir bebas (triwulan, proyek, atau liburan)';

  @override
  String get exportAllCsvTitle => 'Ekspor Semua Transaksi (.CSV)';

  @override
  String get exportAllCsvSubtitle =>
      'Seluruh riwayat transaksi sepanjang waktu dari semua dompet (tanpa filter)';

  @override
  String get helpAndFeedbackSectionTitle => 'BANTUAN & MASUKAN';

  @override
  String get helpCenterTitle => 'Pusat Bantuan & Panduan';

  @override
  String get helpCenterSubtitle =>
      'Panduan cepat fitur, istilah keuangan KasKita, & tanya jawab (FAQ)';

  @override
  String get helpQuickStartSection => 'PANDUAN CEPAT FITUR';

  @override
  String get helpGlossarySection => 'ISTILAH PENTING DI KASKITA';

  @override
  String get helpFaqSection => 'PERTANYAAN UMUM (FAQ)';

  @override
  String get helpGuideRecordTitle => '1. Catat Transaksi (< 5 Detik)';

  @override
  String get helpGuideRecordBody =>
      'Ketuk tombol + di bawah untuk mencatat Pengeluaran, Pemasukan, Piutang, Hutang, atau Transfer. Anda juga bisa memakai kalkulator bawaan, Dikte Suara, atau Scan Struk.';

  @override
  String get helpGuideSplitTitle => '2. Talangan Makan / Split Bill';

  @override
  String get helpGuideSplitBody =>
      'Di mode Pengeluaran, aktifkan toggle \'Sekalian Talangi Teman\'. Total uang tetap keluar dari dompet, tetapi grafik pengeluaran hanya mencatat porsi konsumsi Anda sementara porsi teman otomatis masuk Buku Hutang.';

  @override
  String get helpGuideDebtTitle =>
      '3. Buku Hutang, Cicilan FIFO, & Auto-Netting';

  @override
  String get helpGuideDebtBody =>
      'Saat teman mencicil, KasKita otomatis melunasi tagihan paling lama terlebih dahulu (FIFO). Jika Anda dan teman saling berhutang, gunakan fitur Potong Saldo Silang (Auto-Netting) agar sisa tagihan langsung diselisihkan.';

  @override
  String get helpGuideBudgetTitle =>
      '4. Anggaran, Transaksi Berulang, & e-Statement';

  @override
  String get helpGuideBudgetBody =>
      'Atur batas belanja bulanan per kategori di Tab Laporan, jadwalkan tagihan rutin di Transaksi Berulang, dan unduh laporan rekening koran Bulanan, Tahunan, atau Rentang Kustom dalam format PDF/CSV.';

  @override
  String get helpGuideBackupTitle => '5. Cadangan Offline & Keamanan PIN';

  @override
  String get helpGuideBackupBody =>
      'Semua data 100% tersimpan di perangkat Anda. Biasakan membuat Cadangan Lengkap (.ZIP) secara berkala di Pengaturan agar data & foto struk aman saat berganti HP.';

  @override
  String get helpGlossarySafeFundsTitle => 'Dana Aman Siap Pakai';

  @override
  String get helpGlossarySafeFundsBody =>
      'Saldo seluruh dompet dikurangi total hutang yang harus Anda bayar ke orang lain. Ini adalah uang yang benar-benar aman untuk dibelanjakan.';

  @override
  String get helpGlossaryNetWorthTitle => 'Kekayaan Bersih';

  @override
  String get helpGlossaryNetWorthBody =>
      'Saldo dompet + total piutang (uang Anda yang dipinjam teman) - total hutang Anda.';

  @override
  String get helpGlossaryPureExpenseTitle => 'Konsumsi Murni vs Arus Kas';

  @override
  String get helpGlossaryPureExpenseBody =>
      'Meminjamkan uang atau menalangi teman mengurangi saldo dompet (arus kas), tetapi tidak dihitung sebagai Konsumsi Murni agar laporan pengeluaran Anda tetap akurat.';

  @override
  String get helpFaqOfflineQ => 'Apakah data saya dikirim ke server?';

  @override
  String get helpFaqOfflineA =>
      'Tidak. KasKita 100% offline-first dan menyimpan seluruh buku kas di SQLite lokal HP Anda. Internet hanya digunakan jika Anda mengecek pembaruan OTA atau memakai fitur AI (Gemini BYOK) secara opsional.';

  @override
  String get helpFaqBackupFormatQ =>
      'Apa bedanya cadangan .ZIP, .JSON, dan .DB?';

  @override
  String get helpFaqBackupFormatA =>
      'Format .ZIP adalah yang paling lengkap (berisi data + semua foto struk). Format .JSON hanya berisi data teks tanpa foto, sedangkan .DB adalah salinan mentah file SQLite untuk keperluan teknis.';

  @override
  String get helpFaqStatementQ =>
      'Di mana file e-Statement / Cadangan tersimpan?';

  @override
  String get helpFaqStatementA =>
      'Saat memilih \'Simpan ke Perangkat\', Anda bebas menentukan folder tujuan (misal folder Download atau Documents) lewat pemilih file sistem. Gunakan \'Bagikan\' untuk langsung mengirim ke WhatsApp, Email, atau Drive.';

  @override
  String get feedbackMenuTitle => 'Kirim Masukan & Laporan Bug';

  @override
  String get feedbackMenuSubtitle =>
      'Sampaikan saran fitur, kendala, atau ulasan langsung ke pengembang';

  @override
  String get feedbackSheetTitle => 'Kirim Masukan';

  @override
  String get feedbackSheetSubtitle =>
      'Masukan Anda sangat membantu pengembangan KasKita. Pilih saluran yang paling nyaman:';

  @override
  String get feedbackGithubTitle => 'Laporkan di GitHub Issues';

  @override
  String get feedbackGithubSubtitle =>
      'Cocok untuk laporan bug, usulan fitur baru, & memantau progres perbaikan';

  @override
  String get feedbackEmailTitle => 'Kirim lewat Email';

  @override
  String get feedbackEmailSubtitle =>
      'Buka aplikasi email dengan informasi versi aplikasi terisi otomatis';

  @override
  String get feedbackCopyInfoBtn => 'Salin Info Versi Aplikasi';

  @override
  String get feedbackInfoCopiedMsg => 'Info versi aplikasi berhasil disalin.';

  @override
  String get welcomeTourBadge => 'SELAMAT DATANG DI KASKITA';

  @override
  String get welcomeTourSlide1Title =>
      'Catat Cepat, Arus Kas & Konsumsi Terpisah';

  @override
  String get welcomeTourSlide1Body =>
      'Tekan tombol + untuk mencatat pengeluaran, pemasukan, atau transfer kurang dari 5 detik. Meminjamkan uang ke teman tidak akan mengotori grafik pengeluaran pribadi Anda.';

  @override
  String get welcomeTourSlide2Title => 'Buku Hutang Pintar & Talangan Teman';

  @override
  String get welcomeTourSlide2Body =>
      'Aktifkan \'Sekalian Talangi Teman\' saat makan bersama. Cicilan otomatis melunasi tagihan paling lama (FIFO) dan tersedia fitur Potong Saldo Silang jika saling berhutang.';

  @override
  String get welcomeTourSlide3Title => '100% Offline, Aman, & Kendali Penuh';

  @override
  String get welcomeTourSlide3Body =>
      'Seluruh buku kas tersimpan lokal di HP Anda tanpa server luar. Lindungi dengan PIN/Biometrik, buat Cadangan Lengkap (.ZIP), dan ekspor e-Statement PDF/CSV kapan saja.';

  @override
  String get welcomeTourNextBtn => 'Lanjut';

  @override
  String get welcomeTourStartBtn => 'Mulai Atur Saldo';

  @override
  String get welcomeTourDoneBtn => 'Selesai';

  @override
  String get helpReplayTourTitle => 'Putar Ulang Panduan Singkat';

  @override
  String get helpReplayTourSubtitle =>
      'Lihat kembali 3 kartu pengenalan utama KasKita';

  @override
  String whatsNewSheetTitle(String version) {
    return 'Apa yang Baru di v$version';
  }

  @override
  String get whatsNewSheetSubtitle =>
      'Aplikasi berhasil diperbarui. Berikut ringkasan pembaruan terbaru:';

  @override
  String get whatsNewGotItBtn => 'Mengerti';

  @override
  String get whatsNewHistoryTitle => 'Apa yang Baru (Riwayat Versi)';

  @override
  String get whatsNewHistorySubtitle =>
      'Lihat daftar perubahan & peningkatan pada versi terpasang';

  @override
  String get whatsNewPreviousVersionsLabel => 'VERSI SEBELUMNYA';

  @override
  String get whatsNewOpenGuideBtn => 'Buka Panduan';

  @override
  String get otaMandatoryBadge => 'Pembaruan Wajib';

  @override
  String otaMandatoryTitle(String version) {
    return 'Pembaruan Wajib (v$version)';
  }

  @override
  String get otaMandatoryNotice =>
      'Versi ini memuat pembaruan penting. Harap perbarui aplikasi untuk melanjutkan penggunaan.';

  @override
  String get otaIgnoreVersionBtn => 'Abaikan';

  @override
  String get editCategoryTitle => 'Ubah Kategori';

  @override
  String get addCategorySheetTitle => 'Tambah Kategori';

  @override
  String get categoryNameLabel => 'Nama Kategori';

  @override
  String get categoryIconLabel => 'Pilih Ikon';

  @override
  String get categoryColorLabel => 'Pilih Warna';

  @override
  String get categorySavedMsg => 'Kategori berhasil disimpan.';

  @override
  String get categoryReorderHint =>
      'Geser gagang di kanan untuk mengatur urutan kategori.';

  @override
  String get reorderHandleTooltip => 'Geser untuk ubah urutan';

  @override
  String get walletExcludeFromTotalTitle => 'Kecualikan dari Saldo Utama';

  @override
  String get walletExcludeFromTotalSubtitle =>
      'Saldo dompet ini tidak dihitung ke total saldo, Dana Aman, maupun Kekayaan Bersih.';

  @override
  String get walletExcludedBadge => 'Dikecualikan';

  @override
  String archivedWalletsSectionTitle(int count) {
    return 'Dompet Diarsipkan ($count)';
  }

  @override
  String get restoreWalletBtn => 'Pulihkan';

  @override
  String get walletRestoredMsg => 'Dompet berhasil dipulihkan.';

  @override
  String get walletGroupSubtotalLabel => 'Subtotal';

  @override
  String get templatesSheetTitle => 'Template Favorit';

  @override
  String get templatesTooltip => 'Template Transaksi Favorit';

  @override
  String get saveAsTemplateBtn => 'Simpan Isian Ini Jadi Template';

  @override
  String get saveAsTemplateDialogTitle => 'Simpan Template Favorit';

  @override
  String get templateTitleHint => 'Contoh: Kopi Pagi, Parkir, Gaji...';

  @override
  String get templateSavedMsg => 'Template berhasil disimpan.';

  @override
  String get templateAppliedMsg => 'Template diterapkan ke form.';

  @override
  String get templateDeletedMsg => 'Template dihapus.';

  @override
  String get emptyTemplatesTitle => 'Belum Ada Template Favorit';

  @override
  String get emptyTemplatesSubtitle =>
      'Simpan transaksi yang sering berulang agar bisa dicatat ulang dalam 1 ketukan.';

  @override
  String get saveAndContinueBtn => 'Simpan+';

  @override
  String get saveAndContinueTooltip => 'Simpan & catat transaksi berikutnya';

  @override
  String get savedReadyForNextMsg =>
      'Tersimpan! Siap catat transaksi berikutnya.';

  @override
  String get makeRecurringLabel => 'Berulang Bulanan';

  @override
  String makeRecurringSubtitle(int day) {
    return 'Otomatis jadwalkan pengingat rutin tiap tgl $day';
  }

  @override
  String get makeRecurringTooltip => 'Jadikan transaksi berulang bulanan';

  @override
  String get recurringAddedWithTrxMsg =>
      'Transaksi & jadwal rutin bulanan tersimpan.';

  @override
  String get defaultHomeTabSettingTitle => 'Tampilan Awal Beranda';

  @override
  String get calendarStartDaySettingTitle => 'Hari Awal Minggu Kalender';

  @override
  String get startDayMonday => 'Senin';

  @override
  String get startDaySunday => 'Minggu';

  @override
  String get monthlyStartDaySettingTitle => 'Tanggal Mulai Bulanan (Gajian)';

  @override
  String monthlyStartDayValue(int day) {
    return 'Tanggal $day';
  }

  @override
  String get monthlyStartDayPickerSubtitle =>
      'Pilih tanggal awal siklus bulanan Anda (1–28). Tanggal 1 mengikuti bulan kalender normal.';

  @override
  String cycleRangeHint(String range) {
    return 'Siklus: $range';
  }

  @override
  String get tagManagementTitle => 'Kelola Tag (#tag)';

  @override
  String tagManagementSubtitle(int count) {
    return '$count tag tersimpan';
  }

  @override
  String get addTagHint => 'Nama tag (mis. liburan, kantor)...';

  @override
  String get addTagBtn => 'Tambah Tag';

  @override
  String get tagsFieldLabel => 'Tag';

  @override
  String get addTagChipLabel => '+ Tag';

  @override
  String get emptyTagsTitle => 'Belum Ada Tag';

  @override
  String get emptyTagsSubtitle =>
      'Gunakan tag (#liburan, #kantor, #proyek) untuk mengelompokkan catatan lintas kategori.';

  @override
  String get allTagsFilterChip => 'Semua Tag';

  @override
  String get tagDeletedMsg => 'Tag dihapus.';

  @override
  String momExpenseIncrease(String percent) {
    return '+$percent% dari bulan lalu';
  }

  @override
  String momExpenseDecrease(String percent) {
    return '-$percent% lebih hemat dari bulan lalu';
  }

  @override
  String get momExpenseSame => 'Sama dengan bulan lalu';

  @override
  String get expenseByWalletTypeTitle => 'Pengeluaran per Tipe Dompet';

  @override
  String get importDataMenuTitle => 'Impor Data (CSV / Excel)';

  @override
  String get importDataMenuSubtitle =>
      'Pindahkan catatan dari Money Manager (.xlsx/.xls/.csv) atau CSV KasKita';

  @override
  String get importSheetTitle => 'Impor Data Transaksi';

  @override
  String get importSheetSubtitle =>
      'Pilih file .csv, .xlsx, atau .xls hasil ekspor Money Manager atau KasKita untuk pratinjau sebelum diimpor.';

  @override
  String get importPickFileBtn => 'Pilih File CSV / Excel';

  @override
  String get importDetectedFormatLabel => 'Format Terdeteksi';

  @override
  String get importValidRowsLabel => 'Siap Diimpor';

  @override
  String get importSkippedRowsLabel => 'Dilewati';

  @override
  String importNewWalletsLabel(String names) {
    return 'Dompet baru yang akan dibuat: $names';
  }

  @override
  String importNewCategoriesLabel(String names) {
    return 'Kategori baru yang akan dibuat: $names';
  }

  @override
  String get importPreviewLabel => 'PRATINJAU DATA';

  @override
  String importConfirmBtn(int count) {
    return 'Impor $count Transaksi';
  }

  @override
  String importSuccessMsg(int count) {
    return '$count transaksi berhasil diimpor.';
  }

  @override
  String get importNoValidRowsErr =>
      'Tidak ditemukan baris transaksi yang valid pada file ini.';

  @override
  String get importUnsupportedFileErr =>
      'File tidak dapat dibaca. Pastikan formatnya .csv, .xlsx, atau ekspor Money Manager.';

  @override
  String get helpSearchHint => 'Cari panduan, istilah, atau FAQ...';

  @override
  String get helpSearchEmptyTitle => 'Topik Tidak Ditemukan';

  @override
  String get helpSearchEmptySubtitle =>
      'Coba kata kunci lain seperti talangan, hutang, backup, atau e-Statement.';

  @override
  String get shareAppMenuTitle => 'Bagikan Aplikasi KasKita';

  @override
  String get shareAppMenuSubtitle =>
      'Rekomendasikan KasKita ke teman atau keluarga';

  @override
  String shareAppMessage(String url) {
    return 'Saya mencatat keuangan harian & buku hutang pakai KasKita — 100% offline, bebas iklan, dan punya fitur talangan teman. Cek di: $url';
  }

  @override
  String get privacyPolicyMenuTitle => 'Kebijakan Privasi';

  @override
  String get privacyPolicyMenuSubtitle =>
      'Komitmen 100% offline tanpa server & pelacakan';

  @override
  String get privacyPolicyBody1 =>
      'KasKita dirancang 100% offline-first. Seluruh catatan transaksi, saldo dompet, kontak, buku hutang, anggaran, dan foto struk disimpan secara lokal di perangkat Anda (SQLite) dan tidak pernah dikirim ke server kami.';

  @override
  String get privacyPolicyBody2 =>
      'Koneksi internet hanya digunakan secara opsional ketika Anda: (1) memeriksa pembaruan aplikasi via GitHub Releases, atau (2) mengaktifkan fitur Asisten AI (Gemini BYOK) menggunakan API Key pribadi Anda sendiri.';

  @override
  String get privacyPolicyBody3 =>
      'PIN kunci aplikasi dan Gemini API Key disimpan terenkripsi menggunakan keamanan perangkat (Android Keystore / iOS Keychain).';

  @override
  String get openSourceLicensesTitle => 'Lisensi Sumber Terbuka';

  @override
  String get openSourceLicensesSubtitle =>
      'Daftar pustaka pihak ketiga yang digunakan KasKita';

  @override
  String get quickShortcutToggleTitle => 'Pintasan Notifikasi Cepat';

  @override
  String get quickShortcutToggleSubtitle =>
      'Tampilkan pintasan senyap di bilah notifikasi untuk langsung membuka form catat (+)';

  @override
  String get quickShortcutEnabledMsg => 'Pintasan notifikasi cepat aktif.';

  @override
  String get quickShortcutDisabledMsg => 'Pintasan notifikasi cepat dimatikan.';

  @override
  String get errOtaDownloadFailed =>
      'Gagal mengunduh file pembaruan. Periksa koneksi internet Anda lalu coba lagi.';

  @override
  String get errOtaInstallFailed =>
      'Gagal membuka pemasang otomatis. Ketuk \'Pasang Pembaruan\' untuk mencoba lagi atau unduh lewat browser.';

  @override
  String get otaDownloadAndInstallBtn => 'Unduh & Pasang';

  @override
  String get otaDownloadingTitle => 'Mengunduh pembaruan...';

  @override
  String get otaCancelDownloadBtn => 'Batal';

  @override
  String get otaReadyToInstallTitle => 'Unduhan Selesai';

  @override
  String get otaReadyToInstallBody =>
      'Pemasangan dibuka otomatis. Jika jendela instalasi tidak muncul atau tertutup, ketuk \'Pasang Pembaruan\' di bawah tanpa perlu mengunduh ulang.';

  @override
  String get otaInstallNowBtn => 'Pasang Pembaruan';

  @override
  String get otaPermissionRequiredTitle => 'Izin Pemasangan Diperlukan';

  @override
  String get otaPermissionRequiredBody =>
      'Aktifkan \'Izinkan dari sumber ini\' di Pengaturan Android untuk KasKita, lalu kembali ke aplikasi agar pemasangan berjalan otomatis.';

  @override
  String get otaOpenPermissionSettingsBtn => 'Buka Pengaturan Izin';

  @override
  String get otaRetryDownloadBtn => 'Coba Lagi';

  @override
  String get otaDownloadViaBrowserBtn => 'Unduh via Browser';
}
