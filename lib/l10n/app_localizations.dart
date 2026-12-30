import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In id, this message translates to:
  /// **'KasKita'**
  String get appTitle;

  /// No description provided for @save.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get cancel;

  /// No description provided for @reset.
  ///
  /// In id, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @delete.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get edit;

  /// No description provided for @skip.
  ///
  /// In id, this message translates to:
  /// **'Lewati'**
  String get skip;

  /// No description provided for @close.
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get close;

  /// No description provided for @navHome.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get navHome;

  /// No description provided for @navDebtBook.
  ///
  /// In id, this message translates to:
  /// **'Buku Hutang'**
  String get navDebtBook;

  /// No description provided for @navReports.
  ///
  /// In id, this message translates to:
  /// **'Laporan'**
  String get navReports;

  /// No description provided for @navSettings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get navSettings;

  /// No description provided for @allWallets.
  ///
  /// In id, this message translates to:
  /// **'Semua Dompet'**
  String get allWallets;

  /// No description provided for @addWallet.
  ///
  /// In id, this message translates to:
  /// **'+ Dompet'**
  String get addWallet;

  /// No description provided for @transferAction.
  ///
  /// In id, this message translates to:
  /// **'Transfer'**
  String get transferAction;

  /// No description provided for @walletTypeCash.
  ///
  /// In id, this message translates to:
  /// **'Tunai'**
  String get walletTypeCash;

  /// No description provided for @walletTypeBank.
  ///
  /// In id, this message translates to:
  /// **'Bank'**
  String get walletTypeBank;

  /// No description provided for @walletTypeEwallet.
  ///
  /// In id, this message translates to:
  /// **'E-Wallet'**
  String get walletTypeEwallet;

  /// No description provided for @onboardingTitle.
  ///
  /// In id, this message translates to:
  /// **'Atur Saldo Awal Dompet Tunai?'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masukkan jumlah uang tunai yang Anda pegang saat ini, atau lewati untuk mulai dari Rp 0.'**
  String get onboardingSubtitle;

  /// No description provided for @addWalletTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah Dompet Baru'**
  String get addWalletTitle;

  /// No description provided for @editWalletTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah Dompet'**
  String get editWalletTitle;

  /// No description provided for @walletNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Dompet'**
  String get walletNameLabel;

  /// No description provided for @walletNameHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: BCA, Mandiri, GoPay'**
  String get walletNameHint;

  /// No description provided for @initialBalanceLabel.
  ///
  /// In id, this message translates to:
  /// **'SALDO AWAL DOMPET'**
  String get initialBalanceLabel;

  /// No description provided for @transferTitle.
  ///
  /// In id, this message translates to:
  /// **'Transfer Antar Dompet'**
  String get transferTitle;

  /// No description provided for @transferSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Mutasi saldo internal tanpa mengotori grafik pengeluaran/pemasukan.'**
  String get transferSubtitle;

  /// No description provided for @sourceWalletLabel.
  ///
  /// In id, this message translates to:
  /// **'Dari Dompet (Asal)'**
  String get sourceWalletLabel;

  /// No description provided for @targetWalletLabel.
  ///
  /// In id, this message translates to:
  /// **'Ke Dompet (Tujuan)'**
  String get targetWalletLabel;

  /// No description provided for @transferAmountLabel.
  ///
  /// In id, this message translates to:
  /// **'NOMINAL TRANSFER'**
  String get transferAmountLabel;

  /// No description provided for @transferNoteHint.
  ///
  /// In id, this message translates to:
  /// **'Catatan transfer (opsional, misal: Tarik Tunai ATM)'**
  String get transferNoteHint;

  /// No description provided for @transferSuccessMsg.
  ///
  /// In id, this message translates to:
  /// **'Transfer antar dompet berhasil disimpan.'**
  String get transferSuccessMsg;

  /// No description provided for @walletSavedMsg.
  ///
  /// In id, this message translates to:
  /// **'Dompet berhasil disimpan.'**
  String get walletSavedMsg;

  /// No description provided for @categoryManagementTitle.
  ///
  /// In id, this message translates to:
  /// **'Kelola Kategori Kas'**
  String get categoryManagementTitle;

  /// No description provided for @expenseTab.
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran'**
  String get expenseTab;

  /// No description provided for @incomeTab.
  ///
  /// In id, this message translates to:
  /// **'Pemasukan'**
  String get incomeTab;

  /// No description provided for @addCategoryHint.
  ///
  /// In id, this message translates to:
  /// **'Nama kategori kustom baru...'**
  String get addCategoryHint;

  /// No description provided for @addCategoryBtn.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get addCategoryBtn;

  /// No description provided for @activeWalletBalanceLabel.
  ///
  /// In id, this message translates to:
  /// **'SALDO DOMPET AKTIF'**
  String get activeWalletBalanceLabel;

  /// No description provided for @selectedWalletBalanceLabel.
  ///
  /// In id, this message translates to:
  /// **'SALDO DOMPET ({walletName})'**
  String selectedWalletBalanceLabel(String walletName);

  /// No description provided for @safeToSpendLabel.
  ///
  /// In id, this message translates to:
  /// **'Dana Aman Siap Pakai'**
  String get safeToSpendLabel;

  /// No description provided for @netWorthLabel.
  ///
  /// In id, this message translates to:
  /// **'Kekayaan Bersih'**
  String get netWorthLabel;

  /// No description provided for @emptyTransactionsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Ketuk tombol + di kanan bawah atau Transfer untuk mulai mencatat arus kas Anda.'**
  String get emptyTransactionsSubtitle;

  /// No description provided for @recordTransactionBtn.
  ///
  /// In id, this message translates to:
  /// **'Catat Transaksi'**
  String get recordTransactionBtn;

  /// No description provided for @quickRecord.
  ///
  /// In id, this message translates to:
  /// **'Catat Cepat'**
  String get quickRecord;

  /// No description provided for @transactionAmountLabel.
  ///
  /// In id, this message translates to:
  /// **'NOMINAL TRANSAKSI'**
  String get transactionAmountLabel;

  /// No description provided for @walletOutflowLabel.
  ///
  /// In id, this message translates to:
  /// **'{walletName} • Kas Keluar: {amount}'**
  String walletOutflowLabel(String walletName, String amount);

  /// No description provided for @transferMutationLabel.
  ///
  /// In id, this message translates to:
  /// **'Transfer: {fromWallet} -> {toWallet}'**
  String transferMutationLabel(String fromWallet, String toWallet);

  /// No description provided for @debtBookCategoryLabel.
  ///
  /// In id, this message translates to:
  /// **'Buku Hutang'**
  String get debtBookCategoryLabel;

  /// No description provided for @transferCategoryLabel.
  ///
  /// In id, this message translates to:
  /// **'Mutasi Kas'**
  String get transferCategoryLabel;

  /// No description provided for @nonCashLabel.
  ///
  /// In id, this message translates to:
  /// **'Non-Tunai'**
  String get nonCashLabel;

  /// No description provided for @badgeUnpaid.
  ///
  /// In id, this message translates to:
  /// **'BELUM LUNAS'**
  String get badgeUnpaid;

  /// No description provided for @badgePartial.
  ///
  /// In id, this message translates to:
  /// **'DICICIL'**
  String get badgePartial;

  /// No description provided for @badgePaid.
  ///
  /// In id, this message translates to:
  /// **'LUNAS'**
  String get badgePaid;

  /// No description provided for @badgeGood.
  ///
  /// In id, this message translates to:
  /// **'AMAN'**
  String get badgeGood;

  /// No description provided for @badgeLate.
  ///
  /// In id, this message translates to:
  /// **'TELAT'**
  String get badgeLate;

  /// No description provided for @badgeWarning.
  ///
  /// In id, this message translates to:
  /// **'PERHATIAN'**
  String get badgeWarning;

  /// No description provided for @defaultWalletCash.
  ///
  /// In id, this message translates to:
  /// **'Dompet Tunai'**
  String get defaultWalletCash;

  /// No description provided for @catFoodDrink.
  ///
  /// In id, this message translates to:
  /// **'Makan & Minum'**
  String get catFoodDrink;

  /// No description provided for @catTransportFuel.
  ///
  /// In id, this message translates to:
  /// **'Transport & BBM'**
  String get catTransportFuel;

  /// No description provided for @catDailyShopping.
  ///
  /// In id, this message translates to:
  /// **'Belanja Harian'**
  String get catDailyShopping;

  /// No description provided for @catBillsQuota.
  ///
  /// In id, this message translates to:
  /// **'Tagihan & Kuota'**
  String get catBillsQuota;

  /// No description provided for @catEntertainment.
  ///
  /// In id, this message translates to:
  /// **'Hiburan & Nongkrong'**
  String get catEntertainment;

  /// No description provided for @catOtherExpense.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get catOtherExpense;

  /// No description provided for @catSalary.
  ///
  /// In id, this message translates to:
  /// **'Gaji / Upah'**
  String get catSalary;

  /// No description provided for @catBusiness.
  ///
  /// In id, this message translates to:
  /// **'Hasil Usaha'**
  String get catBusiness;

  /// No description provided for @catBonusGift.
  ///
  /// In id, this message translates to:
  /// **'Bonus / Pemberian'**
  String get catBonusGift;

  /// No description provided for @errUnexpectedUiTitle.
  ///
  /// In id, this message translates to:
  /// **'Terjadi kendala tampilan'**
  String get errUnexpectedUiTitle;

  /// No description provided for @errUnexpectedGeneral.
  ///
  /// In id, this message translates to:
  /// **'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.'**
  String get errUnexpectedGeneral;

  /// No description provided for @errDatabaseOperation.
  ///
  /// In id, this message translates to:
  /// **'Gagal memproses penyimpanan database lokal.'**
  String get errDatabaseOperation;

  /// No description provided for @errAmountMustBePositive.
  ///
  /// In id, this message translates to:
  /// **'Nominal harus lebih besar dari Rp 0.'**
  String get errAmountMustBePositive;

  /// No description provided for @errWalletRequired.
  ///
  /// In id, this message translates to:
  /// **'Silakan pilih dompet terlebih dahulu.'**
  String get errWalletRequired;

  /// No description provided for @errWalletNameRequired.
  ///
  /// In id, this message translates to:
  /// **'Nama dompet tidak boleh kosong.'**
  String get errWalletNameRequired;

  /// No description provided for @errDuplicateWalletName.
  ///
  /// In id, this message translates to:
  /// **'Nama dompet sudah digunakan. Gunakan nama lain.'**
  String get errDuplicateWalletName;

  /// No description provided for @errCannotArchiveLastWallet.
  ///
  /// In id, this message translates to:
  /// **'Tidak dapat menghapus/mengarsipkan satu-satunya dompet aktif.'**
  String get errCannotArchiveLastWallet;

  /// No description provided for @errCategoryRequired.
  ///
  /// In id, this message translates to:
  /// **'Silakan pilih kategori transaksi terlebih dahulu.'**
  String get errCategoryRequired;

  /// No description provided for @errCategoryNameRequired.
  ///
  /// In id, this message translates to:
  /// **'Nama kategori tidak boleh kosong.'**
  String get errCategoryNameRequired;

  /// No description provided for @errContactRequired.
  ///
  /// In id, this message translates to:
  /// **'Silakan pilih atau masukkan nama kontak teman.'**
  String get errContactRequired;

  /// No description provided for @errTransferSameWallet.
  ///
  /// In id, this message translates to:
  /// **'Dompet asal dan dompet tujuan tidak boleh sama.'**
  String get errTransferSameWallet;

  /// No description provided for @errInsufficientWalletBalance.
  ///
  /// In id, this message translates to:
  /// **'Saldo dompet asal tidak mencukupi untuk transaksi ini.'**
  String get errInsufficientWalletBalance;

  /// No description provided for @errSplitAmountExceedsTotal.
  ///
  /// In id, this message translates to:
  /// **'Total porsi talangan teman tidak boleh melebihi total bayar di kasir.'**
  String get errSplitAmountExceedsTotal;

  /// No description provided for @errTransactionLockedHasInstallments.
  ///
  /// In id, this message translates to:
  /// **'Transaksi ini sudah memiliki riwayat cicilan. Batalkan cicilan terkait di Buku Hutang terlebih dahulu sebelum mengubah/menghapus transaksi awal.'**
  String get errTransactionLockedHasInstallments;

  /// No description provided for @errOverpaymentExceedsRemaining.
  ///
  /// In id, this message translates to:
  /// **'Nominal pembayaran melebihi sisa tagihan yang belum lunas.'**
  String get errOverpaymentExceedsRemaining;

  /// No description provided for @errDuplicateContactName.
  ///
  /// In id, this message translates to:
  /// **'Nama kontak sudah terdaftar. Gunakan nama lain.'**
  String get errDuplicateContactName;

  /// No description provided for @errLendingCapExceededWarning.
  ///
  /// In id, this message translates to:
  /// **'Perhatian: Total piutang aktif akan melewati batas Rem Piutang ({limit}).'**
  String errLendingCapExceededWarning(String limit);

  /// No description provided for @errPinInvalid.
  ///
  /// In id, this message translates to:
  /// **'PIN yang dimasukkan salah. Silakan coba lagi.'**
  String get errPinInvalid;

  /// No description provided for @errBackupRestoreFailed.
  ///
  /// In id, this message translates to:
  /// **'File cadangan tidak valid atau gagal dipulihkan.'**
  String get errBackupRestoreFailed;

  /// No description provided for @errOtaCheckFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memeriksa pembaruan. Pastikan perangkat terhubung ke internet.'**
  String get errOtaCheckFailed;

  /// No description provided for @modeExpense.
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran'**
  String get modeExpense;

  /// No description provided for @modeIncome.
  ///
  /// In id, this message translates to:
  /// **'Pemasukan'**
  String get modeIncome;

  /// No description provided for @modeReceivable.
  ///
  /// In id, this message translates to:
  /// **'Piutang'**
  String get modeReceivable;

  /// No description provided for @modePayable.
  ///
  /// In id, this message translates to:
  /// **'Hutang'**
  String get modePayable;

  /// No description provided for @modeTransfer.
  ///
  /// In id, this message translates to:
  /// **'Transfer'**
  String get modeTransfer;

  /// No description provided for @selectWalletLabel.
  ///
  /// In id, this message translates to:
  /// **'Dompet'**
  String get selectWalletLabel;

  /// No description provided for @selectCategoryLabel.
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get selectCategoryLabel;

  /// No description provided for @selectContactLabel.
  ///
  /// In id, this message translates to:
  /// **'Kontak Teman'**
  String get selectContactLabel;

  /// No description provided for @contactNameHint.
  ///
  /// In id, this message translates to:
  /// **'Nama teman (pilih atau ketik baru)...'**
  String get contactNameHint;

  /// No description provided for @dueDateLabel.
  ///
  /// In id, this message translates to:
  /// **'Jatuh Tempo'**
  String get dueDateLabel;

  /// No description provided for @transactionDateLabel.
  ///
  /// In id, this message translates to:
  /// **'Tanggal'**
  String get transactionDateLabel;

  /// No description provided for @transactionTimeLabel.
  ///
  /// In id, this message translates to:
  /// **'Jam'**
  String get transactionTimeLabel;

  /// No description provided for @pickTimeTooltip.
  ///
  /// In id, this message translates to:
  /// **'Pilih jam'**
  String get pickTimeTooltip;

  /// No description provided for @transactionNoteHint.
  ///
  /// In id, this message translates to:
  /// **'Catatan transaksi (opsional)...'**
  String get transactionNoteHint;

  /// No description provided for @splitExpenseToggleTitle.
  ///
  /// In id, this message translates to:
  /// **'Sekalian Talangi Teman?'**
  String get splitExpenseToggleTitle;

  /// No description provided for @splitExpenseToggleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pisahkan konsumsi murni Anda dari porsi piutang teman.'**
  String get splitExpenseToggleSubtitle;

  /// No description provided for @splitEqual5050.
  ///
  /// In id, this message translates to:
  /// **'Bagi Rata (50:50)'**
  String get splitEqual5050;

  /// No description provided for @splitFriendShareLabel.
  ///
  /// In id, this message translates to:
  /// **'Porsi Talangan Teman (Rp)'**
  String get splitFriendShareLabel;

  /// No description provided for @splitSummaryText.
  ///
  /// In id, this message translates to:
  /// **'Kas Keluar: {walletOut} -> Konsumsi Anda: {pureExpense} | Piutang {contact}: {friendShare}'**
  String splitSummaryText(
    String walletOut,
    String pureExpense,
    String contact,
    String friendShare,
  );

  /// No description provided for @editTransactionTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail & Ubah Transaksi'**
  String get editTransactionTitle;

  /// No description provided for @deleteTransactionConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Transaksi Ini?'**
  String get deleteTransactionConfirmTitle;

  /// No description provided for @deleteTransactionConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Saldo dompet dan buku hutang terkait akan dikembalikan (rollback) secara otomatis.'**
  String get deleteTransactionConfirmSubtitle;

  /// No description provided for @transactionSavedMsg.
  ///
  /// In id, this message translates to:
  /// **'Catatan transaksi berhasil disimpan.'**
  String get transactionSavedMsg;

  /// No description provided for @transactionDeletedMsg.
  ///
  /// In id, this message translates to:
  /// **'Transaksi berhasil dihapus dan saldo telah dikembalikan.'**
  String get transactionDeletedMsg;

  /// No description provided for @subTabDaily.
  ///
  /// In id, this message translates to:
  /// **'Harian'**
  String get subTabDaily;

  /// No description provided for @subTabCalendar.
  ///
  /// In id, this message translates to:
  /// **'Kalender'**
  String get subTabCalendar;

  /// No description provided for @subTabMonthly.
  ///
  /// In id, this message translates to:
  /// **'Bulanan'**
  String get subTabMonthly;

  /// No description provided for @summaryIncomeLabel.
  ///
  /// In id, this message translates to:
  /// **'Pemasukan'**
  String get summaryIncomeLabel;

  /// No description provided for @summaryPureExpenseLabel.
  ///
  /// In id, this message translates to:
  /// **'Konsumsi Murni'**
  String get summaryPureExpenseLabel;

  /// No description provided for @summaryNetDifferenceLabel.
  ///
  /// In id, this message translates to:
  /// **'Selisih Bersih'**
  String get summaryNetDifferenceLabel;

  /// No description provided for @weekRangeLabel.
  ///
  /// In id, this message translates to:
  /// **'Minggu {week} (Tgl {startDay}–{endDay})'**
  String weekRangeLabel(int week, String startDay, String endDay);

  /// No description provided for @selectedDateTransactionsLabel.
  ///
  /// In id, this message translates to:
  /// **'Transaksi {date}'**
  String selectedDateTransactionsLabel(String date);

  /// No description provided for @noTransactionsInPeriodTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum Ada Transaksi di Periode Ini'**
  String get noTransactionsInPeriodTitle;

  /// No description provided for @noTransactionsInPeriodSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Ketuk tombol Catat Transaksi di bawah atau tombol + di kanan bawah untuk mencatat transaksi.'**
  String get noTransactionsInPeriodSubtitle;

  /// No description provided for @trxTypeReceivableOut.
  ///
  /// In id, this message translates to:
  /// **'Piutang Keluar'**
  String get trxTypeReceivableOut;

  /// No description provided for @trxTypeDebtIn.
  ///
  /// In id, this message translates to:
  /// **'Hutang Masuk'**
  String get trxTypeDebtIn;

  /// No description provided for @trxTypeReceivableSettle.
  ///
  /// In id, this message translates to:
  /// **'Terima Cicilan'**
  String get trxTypeReceivableSettle;

  /// No description provided for @trxTypePayableSettle.
  ///
  /// In id, this message translates to:
  /// **'Bayar Hutang'**
  String get trxTypePayableSettle;

  /// No description provided for @nonConsumptionBookBadge.
  ///
  /// In id, this message translates to:
  /// **'Buku Hutang (Bukan Konsumsi)'**
  String get nonConsumptionBookBadge;

  /// No description provided for @debtHeaderReceivablesLabel.
  ///
  /// In id, this message translates to:
  /// **'Total Piutang di Teman'**
  String get debtHeaderReceivablesLabel;

  /// No description provided for @debtHeaderPayablesLabel.
  ///
  /// In id, this message translates to:
  /// **'Total Hutang Saya'**
  String get debtHeaderPayablesLabel;

  /// No description provided for @lendingCapBarTitle.
  ///
  /// In id, this message translates to:
  /// **'Batas Rem Piutang (Lending Cap)'**
  String get lendingCapBarTitle;

  /// No description provided for @editLendingCapTitle.
  ///
  /// In id, this message translates to:
  /// **'Atur Batas Rem Piutang'**
  String get editLendingCapTitle;

  /// No description provided for @editLendingCapSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Munculkan peringatan otomatis saat total uang yang tertahan di teman melewati batas ini.'**
  String get editLendingCapSubtitle;

  /// No description provided for @filterAllContacts.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get filterAllContacts;

  /// No description provided for @filterTheyOweMe.
  ///
  /// In id, this message translates to:
  /// **'Mereka Hutang'**
  String get filterTheyOweMe;

  /// No description provided for @filterIOweThem.
  ///
  /// In id, this message translates to:
  /// **'Saya Hutang'**
  String get filterIOweThem;

  /// No description provided for @filterOverdue.
  ///
  /// In id, this message translates to:
  /// **'Jatuh Tempo'**
  String get filterOverdue;

  /// No description provided for @addContactBtn.
  ///
  /// In id, this message translates to:
  /// **'+ Kontak'**
  String get addContactBtn;

  /// No description provided for @addContactTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah Kontak Teman'**
  String get addContactTitle;

  /// No description provided for @contactPhoneNoteLabel.
  ///
  /// In id, this message translates to:
  /// **'No. WhatsApp / Catatan Singkat (Opsional)'**
  String get contactPhoneNoteLabel;

  /// No description provided for @contactPhoneNoteHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: 0812-xxxx / Teman Kantor'**
  String get contactPhoneNoteHint;

  /// No description provided for @contactSavedMsg.
  ///
  /// In id, this message translates to:
  /// **'Kontak berhasil disimpan.'**
  String get contactSavedMsg;

  /// No description provided for @emptyContactsTitle.
  ///
  /// In id, this message translates to:
  /// **'Buku Hutang Masih Kosong'**
  String get emptyContactsTitle;

  /// No description provided for @emptyContactsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Catat pinjaman/talangan baru melalui tombol + Catat Cepat, atau tambahkan kontak teman.'**
  String get emptyContactsSubtitle;

  /// No description provided for @contactStatusTheyOwe.
  ///
  /// In id, this message translates to:
  /// **'PIUTANG • Berhutang ke Anda'**
  String get contactStatusTheyOwe;

  /// No description provided for @contactStatusIOwe.
  ///
  /// In id, this message translates to:
  /// **'HUTANG • Anda Berhutang'**
  String get contactStatusIOwe;

  /// No description provided for @contactStatusSettled.
  ///
  /// In id, this message translates to:
  /// **'LUNAS • Saldo Bersih Rp 0'**
  String get contactStatusSettled;

  /// No description provided for @openDebtsCountLabel.
  ///
  /// In id, this message translates to:
  /// **'{count} tagihan aktif'**
  String openDebtsCountLabel(int count);

  /// No description provided for @contactDetailTitle.
  ///
  /// In id, this message translates to:
  /// **'Rincian Buku Hutang Kontak'**
  String get contactDetailTitle;

  /// No description provided for @settleOrPayBtn.
  ///
  /// In id, this message translates to:
  /// **'Bayar / Cicil'**
  String get settleOrPayBtn;

  /// No description provided for @shareInvoiceBtn.
  ///
  /// In id, this message translates to:
  /// **'Struk Gambar'**
  String get shareInvoiceBtn;

  /// No description provided for @activeDebtsSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'TAGIHAN BELUM LUNAS'**
  String get activeDebtsSectionTitle;

  /// No description provided for @paymentHistorySectionTitle.
  ///
  /// In id, this message translates to:
  /// **'RIWAYAT CICILAN & PELUNASAN'**
  String get paymentHistorySectionTitle;

  /// No description provided for @noActiveDebtsText.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada tagihan aktif untuk kontak ini.'**
  String get noActiveDebtsText;

  /// No description provided for @noPaymentHistoryText.
  ///
  /// In id, this message translates to:
  /// **'Belum ada riwayat cicilan atau pelunasan.'**
  String get noPaymentHistoryText;

  /// No description provided for @initialAndRemainingLabel.
  ///
  /// In id, this message translates to:
  /// **'Awal: {initial} • Sisa: {remaining}'**
  String initialAndRemainingLabel(String initial, String remaining);

  /// No description provided for @settlementSheetTitleReceivable.
  ///
  /// In id, this message translates to:
  /// **'Terima Pembayaran / Cicilan Piutang'**
  String get settlementSheetTitleReceivable;

  /// No description provided for @settlementSheetTitlePayable.
  ///
  /// In id, this message translates to:
  /// **'Bayar / Cicil Hutang Anda'**
  String get settlementSheetTitlePayable;

  /// No description provided for @settlementMethodCash.
  ///
  /// In id, this message translates to:
  /// **'Tunai / Dompet'**
  String get settlementMethodCash;

  /// No description provided for @settlementMethodItemTreat.
  ///
  /// In id, this message translates to:
  /// **'Barang / Traktiran'**
  String get settlementMethodItemTreat;

  /// No description provided for @allocationModeFifo.
  ///
  /// In id, this message translates to:
  /// **'Otomatis FIFO (Terlama Dulu)'**
  String get allocationModeFifo;

  /// No description provided for @recordTreatAsExpenseToggle.
  ///
  /// In id, this message translates to:
  /// **'Catat sebagai konsumsi pengeluaran harian?'**
  String get recordTreatAsExpenseToggle;

  /// No description provided for @recordTreatAsExpenseSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Jika dicentang, nilai traktiran masuk ke laporan konsumsi tanpa memotong saldo dompet.'**
  String get recordTreatAsExpenseSubtitle;

  /// No description provided for @payFullRemainingChip.
  ///
  /// In id, this message translates to:
  /// **'Lunasi Sisa ({amount})'**
  String payFullRemainingChip(String amount);

  /// No description provided for @settlementSuccessMsg.
  ///
  /// In id, this message translates to:
  /// **'Pelunasan / cicilan berhasil dicatat.'**
  String get settlementSuccessMsg;

  /// No description provided for @cancelPaymentConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Batalkan Cicilan Ini?'**
  String get cancelPaymentConfirmTitle;

  /// No description provided for @cancelPaymentConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Sisa tagihan dan saldo dompet (jika tunai) akan dikembalikan seperti semula.'**
  String get cancelPaymentConfirmSubtitle;

  /// No description provided for @paymentCancelledMsg.
  ///
  /// In id, this message translates to:
  /// **'Cicilan berhasil dibatalkan dan saldo dikembalikan.'**
  String get paymentCancelledMsg;

  /// No description provided for @autoNettingBannerTitle.
  ///
  /// In id, this message translates to:
  /// **'Deteksi Saldo Silang (Auto-Netting)!'**
  String get autoNettingBannerTitle;

  /// No description provided for @autoNettingBannerSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{contact} memiliki saldo berlawanan sebesar {oppositeAmount}. Potong saldo silang otomatis & catat mutasi dompet di Beranda?'**
  String autoNettingBannerSubtitle(String contact, String oppositeAmount);

  /// No description provided for @autoNettingNonCashToggle.
  ///
  /// In id, this message translates to:
  /// **'Non-tunai (tanpa mengubah saldo dompet)'**
  String get autoNettingNonCashToggle;

  /// No description provided for @applyAutoNettingBtn.
  ///
  /// In id, this message translates to:
  /// **'Gunakan Auto-Netting'**
  String get applyAutoNettingBtn;

  /// No description provided for @invoiceHeaderTitle.
  ///
  /// In id, this message translates to:
  /// **'KASKITA • CATATAN BUKU HUTANG'**
  String get invoiceHeaderTitle;

  /// No description provided for @invoicePrintedDate.
  ///
  /// In id, this message translates to:
  /// **'Tanggal Cetak: {date}'**
  String invoicePrintedDate(String date);

  /// No description provided for @invoiceContactName.
  ///
  /// In id, this message translates to:
  /// **'Nama Kontak'**
  String get invoiceContactName;

  /// No description provided for @invoiceStatusLabel.
  ///
  /// In id, this message translates to:
  /// **'Status'**
  String get invoiceStatusLabel;

  /// No description provided for @invoiceRemainingTotal.
  ///
  /// In id, this message translates to:
  /// **'SISA TAGIHAN BERSIH'**
  String get invoiceRemainingTotal;

  /// No description provided for @invoiceUnpaidListTitle.
  ///
  /// In id, this message translates to:
  /// **'RINCIAN TAGIHAN BELUM LUNAS:'**
  String get invoiceUnpaidListTitle;

  /// No description provided for @invoiceRecentPaymentsTitle.
  ///
  /// In id, this message translates to:
  /// **'RIWAYAT PEMBAYARAN TERAKHIR:'**
  String get invoiceRecentPaymentsTitle;

  /// No description provided for @invoiceFooterText.
  ///
  /// In id, this message translates to:
  /// **'Dibuat otomatis melalui aplikasi KasKita'**
  String get invoiceFooterText;

  /// No description provided for @shareInvoiceActionBtn.
  ///
  /// In id, this message translates to:
  /// **'Bagikan Gambar Struk (PNG)'**
  String get shareInvoiceActionBtn;

  /// No description provided for @reportSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'GRAFIK & LAPORAN BULANAN'**
  String get reportSectionTitle;

  /// No description provided for @monthlyComparisonTitle.
  ///
  /// In id, this message translates to:
  /// **'Konsumsi Murni vs Uang Tertahan (6 Bulan)'**
  String get monthlyComparisonTitle;

  /// No description provided for @legendPureExpense.
  ///
  /// In id, this message translates to:
  /// **'Konsumsi Murni'**
  String get legendPureExpense;

  /// No description provided for @legendReceivablesOut.
  ///
  /// In id, this message translates to:
  /// **'Tertahan di Teman (Piutang)'**
  String get legendReceivablesOut;

  /// No description provided for @securitySectionTitle.
  ///
  /// In id, this message translates to:
  /// **'KEAMANAN & PENGINGAT JATUH TEMPO'**
  String get securitySectionTitle;

  /// No description provided for @appLockToggleTitle.
  ///
  /// In id, this message translates to:
  /// **'Kunci Aplikasi (PIN 6 Digit & Biometrik)'**
  String get appLockToggleTitle;

  /// No description provided for @appLockToggleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Lindungi catatan keuangan saat aplikasi dibuka.'**
  String get appLockToggleSubtitle;

  /// No description provided for @changePinAction.
  ///
  /// In id, this message translates to:
  /// **'Ubah PIN'**
  String get changePinAction;

  /// No description provided for @setupPinTitle.
  ///
  /// In id, this message translates to:
  /// **'Atur PIN Keamanan 6 Digit'**
  String get setupPinTitle;

  /// No description provided for @enterPinSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masukkan 6 digit angka PIN rahasia Anda.'**
  String get enterPinSubtitle;

  /// No description provided for @pinSetSuccessMsg.
  ///
  /// In id, this message translates to:
  /// **'PIN keamanan berhasil disimpan dan Kunci Aplikasi aktif.'**
  String get pinSetSuccessMsg;

  /// No description provided for @pinDisabledMsg.
  ///
  /// In id, this message translates to:
  /// **'Kunci Aplikasi dinonaktifkan.'**
  String get pinDisabledMsg;

  /// No description provided for @lockScreenTitle.
  ///
  /// In id, this message translates to:
  /// **'KasKita Terkunci'**
  String get lockScreenTitle;

  /// No description provided for @lockScreenSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masukkan PIN 6 digit atau gunakan Sidik Jari / Wajah untuk membuka.'**
  String get lockScreenSubtitle;

  /// No description provided for @dueReminderToggleTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengingat Otomatis Jatuh Tempo (09.00)'**
  String get dueReminderToggleTitle;

  /// No description provided for @dueReminderToggleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Jadwalkan notifikasi lokal H-1 dan Hari-H tagihan aktif.'**
  String get dueReminderToggleSubtitle;

  /// No description provided for @remindersScheduledMsg.
  ///
  /// In id, this message translates to:
  /// **'{count} pengingat jatuh tempo berhasil dijadwalkan.'**
  String remindersScheduledMsg(int count);

  /// No description provided for @dataBackupSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'CADANGKAN & EKSPOR DATA LOKAL'**
  String get dataBackupSectionTitle;

  /// No description provided for @exportBackupJsonBtn.
  ///
  /// In id, this message translates to:
  /// **'Cadangkan (.JSON)'**
  String get exportBackupJsonBtn;

  /// No description provided for @exportBackupDbBtn.
  ///
  /// In id, this message translates to:
  /// **'Cadangkan (.DB)'**
  String get exportBackupDbBtn;

  /// No description provided for @restoreBackupBtn.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan Cadangan (.ZIP / .JSON / .DB)'**
  String get restoreBackupBtn;

  /// No description provided for @exportCsvBtn.
  ///
  /// In id, this message translates to:
  /// **'Ekspor Laporan (.CSV)'**
  String get exportCsvBtn;

  /// No description provided for @backupRestoredMsg.
  ///
  /// In id, this message translates to:
  /// **'Data berhasil dipulihkan! Seluruh buku kas telah disinkronkan.'**
  String get backupRestoredMsg;

  /// No description provided for @otaSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'PEMBARUAN APLIKASI & TENTANG'**
  String get otaSectionTitle;

  /// No description provided for @currentVersionLabel.
  ///
  /// In id, this message translates to:
  /// **'Versi Terpasang'**
  String get currentVersionLabel;

  /// No description provided for @checkUpdateBtn.
  ///
  /// In id, this message translates to:
  /// **'Cek Pembaruan (GitHub OTA)'**
  String get checkUpdateBtn;

  /// No description provided for @checkingUpdateMsg.
  ///
  /// In id, this message translates to:
  /// **'Memeriksa rilis terbaru di GitHub...'**
  String get checkingUpdateMsg;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In id, this message translates to:
  /// **'Pembaruan Tersedia ({version})'**
  String updateAvailableTitle(String version);

  /// No description provided for @alreadyLatestVersionMsg.
  ///
  /// In id, this message translates to:
  /// **'Anda sudah menggunakan versi terbaru ({version}).'**
  String alreadyLatestVersionMsg(String version);

  /// No description provided for @downloadUpdateBtn.
  ///
  /// In id, this message translates to:
  /// **'Unduh / Buka Rilis'**
  String get downloadUpdateBtn;

  /// No description provided for @preferencesSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'TAMPILAN & BAHASA'**
  String get preferencesSectionTitle;

  /// No description provided for @languageSettingTitle.
  ///
  /// In id, this message translates to:
  /// **'Bahasa Aplikasi'**
  String get languageSettingTitle;

  /// No description provided for @languageIndonesian.
  ///
  /// In id, this message translates to:
  /// **'Indonesia'**
  String get languageIndonesian;

  /// No description provided for @languageEnglish.
  ///
  /// In id, this message translates to:
  /// **'Inggris'**
  String get languageEnglish;

  /// No description provided for @themeSettingTitle.
  ///
  /// In id, this message translates to:
  /// **'Tema Tampilan'**
  String get themeSettingTitle;

  /// No description provided for @themeSystem.
  ///
  /// In id, this message translates to:
  /// **'Sistem'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In id, this message translates to:
  /// **'Terang'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In id, this message translates to:
  /// **'Gelap'**
  String get themeDark;

  /// No description provided for @ledgerManagementSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'MANAJEMEN DOMPET & KATEGORI'**
  String get ledgerManagementSectionTitle;

  /// No description provided for @walletManagementTitle.
  ///
  /// In id, this message translates to:
  /// **'Kelola Dompet'**
  String get walletManagementTitle;

  /// No description provided for @walletManagementSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{count} dompet aktif • Tambah, ubah, atau arsipkan'**
  String walletManagementSubtitle(int count);

  /// No description provided for @categoryManagementSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{count} kategori kas • Tambah atau hapus kategori kustom'**
  String categoryManagementSubtitle(int count);

  /// No description provided for @walletManagementSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Kelola Dompet Kas'**
  String get walletManagementSheetTitle;

  /// No description provided for @addNewWalletBtn.
  ///
  /// In id, this message translates to:
  /// **'Tambah Dompet Baru'**
  String get addNewWalletBtn;

  /// No description provided for @resetDataTitle.
  ///
  /// In id, this message translates to:
  /// **'Reset Semua Data (Rp0)'**
  String get resetDataTitle;

  /// No description provided for @resetDataSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus seluruh transaksi, hutang, dan kontak, lalu kembalikan dompet awal ke Rp 0.'**
  String get resetDataSubtitle;

  /// No description provided for @resetDataConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Reset Seluruh Data ke Rp 0?'**
  String get resetDataConfirmTitle;

  /// No description provided for @resetDataConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Seluruh catatan transaksi, dompet tambahan, kontak, dan riwayat hutang-piutang akan dihapus permanen. Pastikan Anda sudah mencadangkan data jika diperlukan.'**
  String get resetDataConfirmSubtitle;

  /// No description provided for @resetDataConfirmBtn.
  ///
  /// In id, this message translates to:
  /// **'Ya, Reset Data'**
  String get resetDataConfirmBtn;

  /// No description provided for @resetDataSuccessMsg.
  ///
  /// In id, this message translates to:
  /// **'Seluruh data berhasil di-reset ke Rp 0.'**
  String get resetDataSuccessMsg;

  /// No description provided for @dateToday.
  ///
  /// In id, this message translates to:
  /// **'Hari Ini'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In id, this message translates to:
  /// **'Kemarin'**
  String get dateYesterday;

  /// No description provided for @selectWalletTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Dompet'**
  String get selectWalletTitle;

  /// No description provided for @selectCategoryTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Kategori'**
  String get selectCategoryTitle;

  /// No description provided for @editContactTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah Kontak'**
  String get editContactTitle;

  /// No description provided for @contactUpdatedMsg.
  ///
  /// In id, this message translates to:
  /// **'Data kontak berhasil diperbarui.'**
  String get contactUpdatedMsg;

  /// No description provided for @deleteContactConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Kontak Ini?'**
  String get deleteContactConfirmTitle;

  /// No description provided for @deleteContactConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Kontak {name} akan dihapus. Catatan transaksi dompet di Beranda tetap aman.'**
  String deleteContactConfirmSubtitle(String name);

  /// No description provided for @contactDeletedMsg.
  ///
  /// In id, this message translates to:
  /// **'Kontak berhasil dihapus.'**
  String get contactDeletedMsg;

  /// No description provided for @currentBalanceLabel.
  ///
  /// In id, this message translates to:
  /// **'Saldo Saat Ini'**
  String get currentBalanceLabel;

  /// No description provided for @archivedWalletSuffix.
  ///
  /// In id, this message translates to:
  /// **'(Diarsipkan)'**
  String get archivedWalletSuffix;

  /// No description provided for @nextStepBtn.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get nextStepBtn;

  /// No description provided for @doneStepBtn.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get doneStepBtn;

  /// No description provided for @settlementTrxInfoTitle.
  ///
  /// In id, this message translates to:
  /// **'Catatan Pelunasan Buku Hutang'**
  String get settlementTrxInfoTitle;

  /// No description provided for @settlementTrxInfoBody.
  ///
  /// In id, this message translates to:
  /// **'Transaksi ini terhubung dengan pelunasan di Buku Hutang. Untuk membatalkannya, buka tab Buku Hutang -> Detail Kontak -> Riwayat Pembayaran.'**
  String get settlementTrxInfoBody;

  /// No description provided for @settlementNoteHint.
  ///
  /// In id, this message translates to:
  /// **'Catatan pelunasan (opsional)'**
  String get settlementNoteHint;

  /// No description provided for @reportPeriodDaily.
  ///
  /// In id, this message translates to:
  /// **'Harian'**
  String get reportPeriodDaily;

  /// No description provided for @reportPeriodWeekly.
  ///
  /// In id, this message translates to:
  /// **'Mingguan'**
  String get reportPeriodWeekly;

  /// No description provided for @reportPeriodMonthly.
  ///
  /// In id, this message translates to:
  /// **'Bulanan'**
  String get reportPeriodMonthly;

  /// No description provided for @reportPeriodYearly.
  ///
  /// In id, this message translates to:
  /// **'Tahunan'**
  String get reportPeriodYearly;

  /// No description provided for @incomeCategoryBreakdownTitle.
  ///
  /// In id, this message translates to:
  /// **'Pemasukan per Kategori'**
  String get incomeCategoryBreakdownTitle;

  /// No description provided for @expenseCategoryBreakdownTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran per Kategori'**
  String get expenseCategoryBreakdownTitle;

  /// No description provided for @errContactHasLinkedDebts.
  ///
  /// In id, this message translates to:
  /// **'Kontak ini masih memiliki catatan hutang/piutang terkait. Hapus transaksi terkait terlebih dahulu sebelum menghapus kontak.'**
  String get errContactHasLinkedDebts;

  /// No description provided for @errCannotArchiveNonZeroWallet.
  ///
  /// In id, this message translates to:
  /// **'Saldo dompet masih belum Rp 0. Transfer atau kosongkan saldonya terlebih dahulu sebelum mengarsipkan.'**
  String get errCannotArchiveNonZeroWallet;

  /// No description provided for @errDuplicateCategoryName.
  ///
  /// In id, this message translates to:
  /// **'Nama kategori sudah digunakan.'**
  String get errDuplicateCategoryName;

  /// No description provided for @errPinLockedTooManyAttempts.
  ///
  /// In id, this message translates to:
  /// **'Terlalu banyak percobaan PIN salah. Silakan tunggu beberapa saat sebelum mencoba lagi.'**
  String get errPinLockedTooManyAttempts;

  /// No description provided for @confirmPinSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masukkan ulang 6 digit PIN Anda untuk konfirmasi.'**
  String get confirmPinSubtitle;

  /// No description provided for @pinMismatchError.
  ///
  /// In id, this message translates to:
  /// **'PIN konfirmasi tidak cocok. Silakan ulangi dari awal.'**
  String get pinMismatchError;

  /// No description provided for @verifyCurrentPinTitle.
  ///
  /// In id, this message translates to:
  /// **'Verifikasi PIN Saat Ini'**
  String get verifyCurrentPinTitle;

  /// No description provided for @verifyCurrentPinSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masukkan PIN 6 digit saat ini untuk melanjutkan.'**
  String get verifyCurrentPinSubtitle;

  /// No description provided for @overdraftConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Saldo Dompet Akan Minus'**
  String get overdraftConfirmTitle;

  /// No description provided for @overdraftConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Aksi ini akan membuat saldo dompet menjadi minus. Apakah Anda yakin ingin tetap melanjutkan?'**
  String get overdraftConfirmSubtitle;

  /// No description provided for @overdraftCurrentBalanceLabel.
  ///
  /// In id, this message translates to:
  /// **'Saldo saat ini'**
  String get overdraftCurrentBalanceLabel;

  /// No description provided for @overdraftProjectedBalanceLabel.
  ///
  /// In id, this message translates to:
  /// **'Perkiraan saldo akhir'**
  String get overdraftProjectedBalanceLabel;

  /// No description provided for @overdraftConfirmSaveBtn.
  ///
  /// In id, this message translates to:
  /// **'Tetap Simpan'**
  String get overdraftConfirmSaveBtn;

  /// No description provided for @overdraftConfirmContinueBtn.
  ///
  /// In id, this message translates to:
  /// **'Tetap Lanjutkan'**
  String get overdraftConfirmContinueBtn;

  /// No description provided for @noteSuggestionsTitle.
  ///
  /// In id, this message translates to:
  /// **'Rekomendasi Catatan'**
  String get noteSuggestionsTitle;

  /// No description provided for @clearNoteTooltip.
  ///
  /// In id, this message translates to:
  /// **'Hapus catatan'**
  String get clearNoteTooltip;

  /// No description provided for @calculatorTooltip.
  ///
  /// In id, this message translates to:
  /// **'Kalkulator'**
  String get calculatorTooltip;

  /// No description provided for @numpadModeLabel.
  ///
  /// In id, this message translates to:
  /// **'Numpad'**
  String get numpadModeLabel;

  /// No description provided for @calculatorApplyBtn.
  ///
  /// In id, this message translates to:
  /// **'Pakai'**
  String get calculatorApplyBtn;

  /// No description provided for @calculatorClearTooltip.
  ///
  /// In id, this message translates to:
  /// **'Bersihkan'**
  String get calculatorClearTooltip;

  /// No description provided for @calculatorErrDivideByZero.
  ///
  /// In id, this message translates to:
  /// **'Tidak bisa dibagi 0'**
  String get calculatorErrDivideByZero;

  /// No description provided for @calculatorErrNegative.
  ///
  /// In id, this message translates to:
  /// **'Hasil tidak boleh minus'**
  String get calculatorErrNegative;

  /// No description provided for @calculatorErrExceedsMax.
  ///
  /// In id, this message translates to:
  /// **'Melebihi batas nominal'**
  String get calculatorErrExceedsMax;

  /// No description provided for @hideBalanceCardTooltip.
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan kartu saldo'**
  String get hideBalanceCardTooltip;

  /// No description provided for @showBalanceCardTooltip.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan kartu saldo'**
  String get showBalanceCardTooltip;

  /// No description provided for @previousPeriodTooltip.
  ///
  /// In id, this message translates to:
  /// **'Periode sebelumnya'**
  String get previousPeriodTooltip;

  /// No description provided for @nextPeriodTooltip.
  ///
  /// In id, this message translates to:
  /// **'Periode berikutnya'**
  String get nextPeriodTooltip;

  /// No description provided for @jumpToCurrentPeriodTooltip.
  ///
  /// In id, this message translates to:
  /// **'Kembali ke bulan ini'**
  String get jumpToCurrentPeriodTooltip;

  /// No description provided for @contactListHeader.
  ///
  /// In id, this message translates to:
  /// **'Daftar Kontak ({count})'**
  String contactListHeader(int count);

  /// No description provided for @tryAgainBtn.
  ///
  /// In id, this message translates to:
  /// **'Coba Lagi'**
  String get tryAgainBtn;

  /// No description provided for @errWalletArchivedLocked.
  ///
  /// In id, this message translates to:
  /// **'Dompet terkait transaksi ini sudah diarsipkan. Aktifkan kembali dompet terlebih dahulu untuk mengubah atau menghapus catatan ini.'**
  String get errWalletArchivedLocked;

  /// No description provided for @errNonCashAutoNettingNotEditable.
  ///
  /// In id, this message translates to:
  /// **'Transaksi sisa Auto-Netting non-tunai tidak dapat diubah langsung ke dompet. Hapus transaksi jika ingin mencatat ulang.'**
  String get errNonCashAutoNettingNotEditable;

  /// No description provided for @archiveWalletConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Arsipkan Dompet?'**
  String get archiveWalletConfirmTitle;

  /// No description provided for @archiveWalletConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Dompet ini akan disembunyikan dari daftar dompet aktif, namun riwayat transaksi lamanya tetap tersimpan.'**
  String get archiveWalletConfirmSubtitle;

  /// No description provided for @archiveWalletConfirmBtn.
  ///
  /// In id, this message translates to:
  /// **'Arsipkan'**
  String get archiveWalletConfirmBtn;

  /// No description provided for @restoreBackupConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan Cadangan?'**
  String get restoreBackupConfirmTitle;

  /// No description provided for @restoreBackupConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Seluruh data transaksi, dompet, kategori, kontak, dan buku hutang saat ini akan ditimpa secara permanen oleh file cadangan. Lanjutkan?'**
  String get restoreBackupConfirmSubtitle;

  /// No description provided for @restoreBackupConfirmBtn.
  ///
  /// In id, this message translates to:
  /// **'Pilih File & Pulihkan'**
  String get restoreBackupConfirmBtn;

  /// No description provided for @backspaceTooltip.
  ///
  /// In id, this message translates to:
  /// **'Hapus digit terakhir'**
  String get backspaceTooltip;

  /// No description provided for @biometricUnlockTooltip.
  ///
  /// In id, this message translates to:
  /// **'Buka kunci dengan biometrik'**
  String get biometricUnlockTooltip;

  /// No description provided for @swapWalletsTooltip.
  ///
  /// In id, this message translates to:
  /// **'Tukar dompet asal dan tujuan'**
  String get swapWalletsTooltip;

  /// No description provided for @pinDigitsEnteredSemantics.
  ///
  /// In id, this message translates to:
  /// **'{entered} dari {total} digit PIN terisi'**
  String pinDigitsEnteredSemantics(int entered, int total);

  /// No description provided for @calcDivideTooltip.
  ///
  /// In id, this message translates to:
  /// **'Bagi'**
  String get calcDivideTooltip;

  /// No description provided for @calcMultiplyTooltip.
  ///
  /// In id, this message translates to:
  /// **'Kali'**
  String get calcMultiplyTooltip;

  /// No description provided for @calcSubtractTooltip.
  ///
  /// In id, this message translates to:
  /// **'Kurang'**
  String get calcSubtractTooltip;

  /// No description provided for @calcAddTooltip.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get calcAddTooltip;

  /// No description provided for @calcDecimalTooltip.
  ///
  /// In id, this message translates to:
  /// **'Koma desimal'**
  String get calcDecimalTooltip;

  /// No description provided for @calcEqualsTooltip.
  ///
  /// In id, this message translates to:
  /// **'Hitung hasil'**
  String get calcEqualsTooltip;

  /// No description provided for @sixMonthChartSemantics.
  ///
  /// In id, this message translates to:
  /// **'Grafik perbandingan 6 bulan terakhir: {details}'**
  String sixMonthChartSemantics(String details);

  /// No description provided for @quickChip10k.
  ///
  /// In id, this message translates to:
  /// **'+10rb'**
  String get quickChip10k;

  /// No description provided for @quickChip20k.
  ///
  /// In id, this message translates to:
  /// **'+20rb'**
  String get quickChip20k;

  /// No description provided for @quickChip50k.
  ///
  /// In id, this message translates to:
  /// **'+50rb'**
  String get quickChip50k;

  /// No description provided for @quickChip100k.
  ///
  /// In id, this message translates to:
  /// **'+100rb'**
  String get quickChip100k;

  /// No description provided for @invoiceShareCaption.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan Buku Hutang KasKita - {name} ({amount})'**
  String invoiceShareCaption(String name, String amount);

  /// No description provided for @deleteCategoryConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus Kategori \"{name}\"?'**
  String deleteCategoryConfirmTitle(String name);

  /// No description provided for @deleteCategoryConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Kategori ini akan dihapus dari daftar. Transaksi lama yang pernah menggunakan kategori ini tetap tersimpan tanpa mengubah saldo dompet.'**
  String get deleteCategoryConfirmSubtitle;

  /// No description provided for @emptyCategoryExpensePeriodText.
  ///
  /// In id, this message translates to:
  /// **'Belum ada data pengeluaran konsumsi pada periode terpilih.'**
  String get emptyCategoryExpensePeriodText;

  /// No description provided for @emptyCategoryIncomePeriodText.
  ///
  /// In id, this message translates to:
  /// **'Belum ada data pemasukan pada periode terpilih.'**
  String get emptyCategoryIncomePeriodText;

  /// No description provided for @deleteContactBlockedTitle.
  ///
  /// In id, this message translates to:
  /// **'Kontak Tidak Dapat Dihapus'**
  String get deleteContactBlockedTitle;

  /// No description provided for @deleteContactBlockedSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Kontak \"{name}\" masih memiliki catatan hutang atau piutang terkait. Selesaikan atau hapus seluruh transaksi terkait terlebih dahulu sebelum menghapus kontak ini.'**
  String deleteContactBlockedSubtitle(String name);

  /// No description provided for @mutationDetailTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail Mutasi'**
  String get mutationDetailTitle;

  /// No description provided for @deleteMutationActionBtn.
  ///
  /// In id, this message translates to:
  /// **'Hapus Transaksi Ini'**
  String get deleteMutationActionBtn;

  /// No description provided for @lockedTransactionTooltip.
  ///
  /// In id, this message translates to:
  /// **'Transaksi terkunci karena sudah memiliki riwayat cicilan'**
  String get lockedTransactionTooltip;

  /// No description provided for @loadingDataSemantics.
  ///
  /// In id, this message translates to:
  /// **'Memuat data'**
  String get loadingDataSemantics;

  /// No description provided for @lendingCapProgressSemantics.
  ///
  /// In id, this message translates to:
  /// **'Penggunaan batas rem piutang {percent}%'**
  String lendingCapProgressSemantics(int percent);

  /// No description provided for @debtPaidProgressSemantics.
  ///
  /// In id, this message translates to:
  /// **'Progres pelunasan {percent}%'**
  String debtPaidProgressSemantics(int percent);

  /// No description provided for @errOtaRateLimited.
  ///
  /// In id, this message translates to:
  /// **'Batas permintaan ke server pembaruan tercapai. Coba lagi beberapa saat lagi.'**
  String get errOtaRateLimited;

  /// No description provided for @errOtaNoReleaseFound.
  ///
  /// In id, this message translates to:
  /// **'Belum ada rilis pembaruan yang tersedia saat ini.'**
  String get errOtaNoReleaseFound;

  /// No description provided for @emptyFilteredContactsTitle.
  ///
  /// In id, this message translates to:
  /// **'Tidak Ada Kontak pada Filter Ini'**
  String get emptyFilteredContactsTitle;

  /// No description provided for @emptyFilteredContactsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Coba pilih filter lain atau tambahkan catatan hutang/piutang baru.'**
  String get emptyFilteredContactsSubtitle;

  /// No description provided for @biometricFailedMsg.
  ///
  /// In id, this message translates to:
  /// **'Autentikasi biometrik gagal atau dibatalkan.'**
  String get biometricFailedMsg;

  /// No description provided for @clearDueDateTooltip.
  ///
  /// In id, this message translates to:
  /// **'Hapus tanggal jatuh tempo'**
  String get clearDueDateTooltip;

  /// No description provided for @calendarMutationLegend.
  ///
  /// In id, this message translates to:
  /// **'Mutasi / Transfer / Pelunasan'**
  String get calendarMutationLegend;

  /// No description provided for @calendarMutationDotSemantics.
  ///
  /// In id, this message translates to:
  /// **'Memiliki mutasi dompet atau pelunasan'**
  String get calendarMutationDotSemantics;

  /// No description provided for @notificationPermissionDeniedMsg.
  ///
  /// In id, this message translates to:
  /// **'Izin notifikasi ditolak. Aktifkan izin notifikasi di pengaturan perangkat agar pengingat jatuh tempo dapat muncul.'**
  String get notificationPermissionDeniedMsg;

  /// No description provided for @noteSuggestionsCountSemantics.
  ///
  /// In id, this message translates to:
  /// **'{count} rekomendasi catatan tersedia'**
  String noteSuggestionsCountSemantics(int count);

  /// No description provided for @voiceRecordTooltip.
  ///
  /// In id, this message translates to:
  /// **'Catat dengan suara'**
  String get voiceRecordTooltip;

  /// No description provided for @receiptScanTooltip.
  ///
  /// In id, this message translates to:
  /// **'Scan struk atau gambar'**
  String get receiptScanTooltip;

  /// No description provided for @voiceInputBtnLabel.
  ///
  /// In id, this message translates to:
  /// **'Suara'**
  String get voiceInputBtnLabel;

  /// No description provided for @receiptScanBtnLabel.
  ///
  /// In id, this message translates to:
  /// **'Scan Struk'**
  String get receiptScanBtnLabel;

  /// No description provided for @voiceInputSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Catat dengan Suara'**
  String get voiceInputSheetTitle;

  /// No description provided for @voiceListeningStatus.
  ///
  /// In id, this message translates to:
  /// **'Sedang mendengarkan... ucapkan transaksi Anda'**
  String get voiceListeningStatus;

  /// No description provided for @voiceIdleStatus.
  ///
  /// In id, this message translates to:
  /// **'Ketuk mikrofon lalu ucapkan transaksi Anda'**
  String get voiceIdleStatus;

  /// No description provided for @voiceExampleHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: \"Makan nasi padang 35 ribu\" atau \"Gaji 5 juta\"'**
  String get voiceExampleHint;

  /// No description provided for @voiceTranscriptPlaceholder.
  ///
  /// In id, this message translates to:
  /// **'Transkrip suara akan muncul di sini...'**
  String get voiceTranscriptPlaceholder;

  /// No description provided for @voiceParsedPreviewTitle.
  ///
  /// In id, this message translates to:
  /// **'Hasil Deteksi Otomatis'**
  String get voiceParsedPreviewTitle;

  /// No description provided for @voiceRetryBtn.
  ///
  /// In id, this message translates to:
  /// **'Ulangi'**
  String get voiceRetryBtn;

  /// No description provided for @voiceStopBtn.
  ///
  /// In id, this message translates to:
  /// **'Selesai Bicara'**
  String get voiceStopBtn;

  /// No description provided for @voiceStartBtn.
  ///
  /// In id, this message translates to:
  /// **'Mulai Bicara'**
  String get voiceStartBtn;

  /// No description provided for @applyToFormBtn.
  ///
  /// In id, this message translates to:
  /// **'Terapkan ke Form'**
  String get applyToFormBtn;

  /// No description provided for @receiptSourceSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Sumber Gambar'**
  String get receiptSourceSheetTitle;

  /// No description provided for @receiptSourceCamera.
  ///
  /// In id, this message translates to:
  /// **'Ambil Foto dari Kamera'**
  String get receiptSourceCamera;

  /// No description provided for @receiptSourceGallery.
  ///
  /// In id, this message translates to:
  /// **'Pilih Gambar dari Galeri'**
  String get receiptSourceGallery;

  /// No description provided for @receiptScanPreviewTitle.
  ///
  /// In id, this message translates to:
  /// **'Hasil Scan Struk'**
  String get receiptScanPreviewTitle;

  /// No description provided for @receiptScanningStatus.
  ///
  /// In id, this message translates to:
  /// **'Membaca teks & nominal struk...'**
  String get receiptScanningStatus;

  /// No description provided for @receiptNoAmountDetected.
  ///
  /// In id, this message translates to:
  /// **'Nominal tidak terbaca otomatis. Anda tetap bisa mengisi manual di form.'**
  String get receiptNoAmountDetected;

  /// No description provided for @saveReceiptPhotoToggleTitle.
  ///
  /// In id, this message translates to:
  /// **'Simpan foto struk di transaksi'**
  String get saveReceiptPhotoToggleTitle;

  /// No description provided for @saveReceiptPhotoToggleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Default nonaktif untuk hemat memori. Aktifkan jika ingin menyimpan bukti foto.'**
  String get saveReceiptPhotoToggleSubtitle;

  /// No description provided for @receiptRawTextToggle.
  ///
  /// In id, this message translates to:
  /// **'Lihat teks hasil bacaan (OCR)'**
  String get receiptRawTextToggle;

  /// No description provided for @receiptAttachmentSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Foto Struk Tersimpan'**
  String get receiptAttachmentSectionTitle;

  /// No description provided for @receiptAttachmentSavedHint.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan lokal di perangkat'**
  String get receiptAttachmentSavedHint;

  /// No description provided for @receiptAttachmentViewTooltip.
  ///
  /// In id, this message translates to:
  /// **'Lihat foto struk'**
  String get receiptAttachmentViewTooltip;

  /// No description provided for @receiptAttachmentRemoveTooltip.
  ///
  /// In id, this message translates to:
  /// **'Hapus foto struk'**
  String get receiptAttachmentRemoveTooltip;

  /// No description provided for @receiptAttachmentReplaceBtn.
  ///
  /// In id, this message translates to:
  /// **'Ganti / Scan Ulang'**
  String get receiptAttachmentReplaceBtn;

  /// No description provided for @receiptAttachmentAttachBtn.
  ///
  /// In id, this message translates to:
  /// **'Tambah Foto Struk'**
  String get receiptAttachmentAttachBtn;

  /// No description provided for @receiptHasPhotoTooltip.
  ///
  /// In id, this message translates to:
  /// **'Memiliki foto struk tersimpan'**
  String get receiptHasPhotoTooltip;

  /// No description provided for @receiptViewerTitle.
  ///
  /// In id, this message translates to:
  /// **'Foto Struk Transaksi'**
  String get receiptViewerTitle;

  /// No description provided for @receiptImageMissingMsg.
  ///
  /// In id, this message translates to:
  /// **'File foto struk tidak ditemukan di perangkat.'**
  String get receiptImageMissingMsg;

  /// No description provided for @exportBackupZipBtn.
  ///
  /// In id, this message translates to:
  /// **'Cadangkan Lengkap + Foto (.zip)'**
  String get exportBackupZipBtn;

  /// No description provided for @exportBackupZipSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Mencadangkan seluruh data & foto struk tersimpan'**
  String get exportBackupZipSubtitle;

  /// No description provided for @errVoiceInputUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Layanan pengenalan suara tidak tersedia di perangkat ini.'**
  String get errVoiceInputUnavailable;

  /// No description provided for @errVoicePermissionDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin mikrofon ditolak. Aktifkan izin mikrofon di pengaturan perangkat untuk menggunakan input suara.'**
  String get errVoicePermissionDenied;

  /// No description provided for @errReceiptScanFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memproses gambar struk. Coba ambil foto ulang dengan pencahayaan lebih jelas.'**
  String get errReceiptScanFailed;

  /// No description provided for @errCameraPermissionDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin kamera ditolak. Aktifkan izin kamera di pengaturan perangkat untuk memotret struk.'**
  String get errCameraPermissionDenied;

  /// No description provided for @errAiApiKeyInvalid.
  ///
  /// In id, this message translates to:
  /// **'Gemini API Key tidak valid atau ditolak. Periksa kembali key Anda di Pengaturan.'**
  String get errAiApiKeyInvalid;

  /// No description provided for @errAiRateLimited.
  ///
  /// In id, this message translates to:
  /// **'Kuota permintaan Gemini API tercapai. Menggunakan deteksi lokal sementara.'**
  String get errAiRateLimited;

  /// No description provided for @errAiRequestFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal menghubungi layanan Gemini AI. Menggunakan hasil deteksi lokal (offline).'**
  String get errAiRequestFailed;

  /// No description provided for @aiSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'ASISTEN AI PINTAR (OPSIONAL • BYOK)'**
  String get aiSectionTitle;

  /// No description provided for @aiAssistantToggleTitle.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan AI (Gemini BYOK)'**
  String get aiAssistantToggleTitle;

  /// No description provided for @aiAssistantToggleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Memahami kalimat kompleks, talangan, & struk buram. Otomatis fallback ke lokal saat offline.'**
  String get aiAssistantToggleSubtitle;

  /// No description provided for @aiApiKeyTitle.
  ///
  /// In id, this message translates to:
  /// **'Gemini API Key'**
  String get aiApiKeyTitle;

  /// No description provided for @aiApiKeyNotConfigured.
  ///
  /// In id, this message translates to:
  /// **'Belum diatur • Ketuk untuk menambahkan'**
  String get aiApiKeyNotConfigured;

  /// No description provided for @aiModelLabel.
  ///
  /// In id, this message translates to:
  /// **'Model Gemini'**
  String get aiModelLabel;

  /// No description provided for @aiSetupSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Atur Gemini API Key (BYOK)'**
  String get aiSetupSheetTitle;

  /// No description provided for @aiApiKeyInputLabel.
  ///
  /// In id, this message translates to:
  /// **'Gemini API Key'**
  String get aiApiKeyInputLabel;

  /// No description provided for @aiApiKeyInputHint.
  ///
  /// In id, this message translates to:
  /// **'Tempel API Key (AIza... / AQ....)'**
  String get aiApiKeyInputHint;

  /// No description provided for @aiGetFreeKeyBtn.
  ///
  /// In id, this message translates to:
  /// **'Dapatkan API Key Gratis di Google AI Studio'**
  String get aiGetFreeKeyBtn;

  /// No description provided for @aiPrivacyNote.
  ///
  /// In id, this message translates to:
  /// **'API Key disimpan terenkripsi di perangkat (tidak ikut file backup). Saat aktif, transkrip suara/foto struk dikirim ke Google Gemini API untuk dianalisis.'**
  String get aiPrivacyNote;

  /// No description provided for @aiTestAndSaveBtn.
  ///
  /// In id, this message translates to:
  /// **'Uji & Simpan Key'**
  String get aiTestAndSaveBtn;

  /// No description provided for @aiDeleteKeyBtn.
  ///
  /// In id, this message translates to:
  /// **'Hapus Key'**
  String get aiDeleteKeyBtn;

  /// No description provided for @aiKeySavedMsg.
  ///
  /// In id, this message translates to:
  /// **'Gemini API Key berhasil diverifikasi dan disimpan.'**
  String get aiKeySavedMsg;

  /// No description provided for @aiKeyDeletedMsg.
  ///
  /// In id, this message translates to:
  /// **'Gemini API Key berhasil dihapus.'**
  String get aiKeyDeletedMsg;

  /// No description provided for @aiStatusBadgeActive.
  ///
  /// In id, this message translates to:
  /// **'AI Gemini'**
  String get aiStatusBadgeActive;

  /// No description provided for @aiStatusBadgeOffline.
  ///
  /// In id, this message translates to:
  /// **'Offline Lokal'**
  String get aiStatusBadgeOffline;

  /// No description provided for @aiAnalyzingStatus.
  ///
  /// In id, this message translates to:
  /// **'Menganalisis dengan Gemini AI...'**
  String get aiAnalyzingStatus;

  /// No description provided for @aiRefineWithAiBtn.
  ///
  /// In id, this message translates to:
  /// **'Analisis AI'**
  String get aiRefineWithAiBtn;

  /// No description provided for @aiFallbackOfflineNotice.
  ///
  /// In id, this message translates to:
  /// **'Mode AI tidak terjangkau — menggunakan hasil deteksi lokal.'**
  String get aiFallbackOfflineNotice;

  /// No description provided for @speedDialManualLabel.
  ///
  /// In id, this message translates to:
  /// **'Catat Manual'**
  String get speedDialManualLabel;

  /// No description provided for @speedDialScanLabel.
  ///
  /// In id, this message translates to:
  /// **'Scan Struk'**
  String get speedDialScanLabel;

  /// No description provided for @speedDialVoiceLabel.
  ///
  /// In id, this message translates to:
  /// **'Catat Suara'**
  String get speedDialVoiceLabel;

  /// No description provided for @speedDialCloseTooltip.
  ///
  /// In id, this message translates to:
  /// **'Tutup menu catat'**
  String get speedDialCloseTooltip;

  /// No description provided for @addRecordForDateTooltip.
  ///
  /// In id, this message translates to:
  /// **'Tambah catatan untuk {date}'**
  String addRecordForDateTooltip(String date);

  /// No description provided for @addDescriptionBtn.
  ///
  /// In id, this message translates to:
  /// **'Tambah deskripsi'**
  String get addDescriptionBtn;

  /// No description provided for @hideDescriptionBtn.
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan deskripsi'**
  String get hideDescriptionBtn;

  /// No description provided for @transactionDescriptionLabel.
  ///
  /// In id, this message translates to:
  /// **'Deskripsi (Opsional)'**
  String get transactionDescriptionLabel;

  /// No description provided for @transactionDescriptionHint.
  ///
  /// In id, this message translates to:
  /// **'Rincian tambahan, lokasi, daftar barang, dll.'**
  String get transactionDescriptionHint;

  /// No description provided for @clearDescriptionTooltip.
  ///
  /// In id, this message translates to:
  /// **'Hapus deskripsi'**
  String get clearDescriptionTooltip;

  /// No description provided for @hasDescriptionTooltip.
  ///
  /// In id, this message translates to:
  /// **'Memiliki deskripsi tambahan'**
  String get hasDescriptionTooltip;

  /// No description provided for @selectedCountLabel.
  ///
  /// In id, this message translates to:
  /// **'{count} terpilih'**
  String selectedCountLabel(int count);

  /// No description provided for @cancelSelectionTooltip.
  ///
  /// In id, this message translates to:
  /// **'Batal pilih'**
  String get cancelSelectionTooltip;

  /// No description provided for @selectAllTooltip.
  ///
  /// In id, this message translates to:
  /// **'Pilih semua'**
  String get selectAllTooltip;

  /// No description provided for @deselectAllTooltip.
  ///
  /// In id, this message translates to:
  /// **'Batal pilih semua'**
  String get deselectAllTooltip;

  /// No description provided for @multiSelectPaymentExcludedMsg.
  ///
  /// In id, this message translates to:
  /// **'Catatan pelunasan hutang/piutang otomatis hanya dapat dikelola dari Buku Hutang.'**
  String get multiSelectPaymentExcludedMsg;

  /// No description provided for @bulkEditUnsupportedTooltip.
  ///
  /// In id, this message translates to:
  /// **'Ubah massal hanya mendukung catatan Pengeluaran, Pemasukan, Piutang, atau Hutang.'**
  String get bulkEditUnsupportedTooltip;

  /// No description provided for @bulkDeleteConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus {count} Catatan?'**
  String bulkDeleteConfirmTitle(int count);

  /// No description provided for @bulkDeleteConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Saldo dompet dan buku hutang terkait akan disesuaikan kembali secara otomatis.'**
  String get bulkDeleteConfirmSubtitle;

  /// No description provided for @bulkDeleteSuccessMsg.
  ///
  /// In id, this message translates to:
  /// **'{count} catatan berhasil dihapus.'**
  String bulkDeleteSuccessMsg(int count);

  /// No description provided for @bulkEditTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah {count} Catatan'**
  String bulkEditTitle(int count);

  /// No description provided for @bulkEditSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Centang bagian yang ingin diubah secara seragam.'**
  String get bulkEditSubtitle;

  /// No description provided for @bulkEditDateLabel.
  ///
  /// In id, this message translates to:
  /// **'Ubah Tanggal'**
  String get bulkEditDateLabel;

  /// No description provided for @bulkEditWalletLabel.
  ///
  /// In id, this message translates to:
  /// **'Pindah ke Dompet'**
  String get bulkEditWalletLabel;

  /// No description provided for @bulkEditCategoryLabel.
  ///
  /// In id, this message translates to:
  /// **'Ubah Kategori'**
  String get bulkEditCategoryLabel;

  /// No description provided for @bulkEditCategoryMixedHint.
  ///
  /// In id, this message translates to:
  /// **'Hanya tersedia jika semua catatan bertipe sama (Pengeluaran atau Pemasukan).'**
  String get bulkEditCategoryMixedHint;

  /// No description provided for @bulkEditSuccessMsg.
  ///
  /// In id, this message translates to:
  /// **'{count} catatan berhasil diperbarui.'**
  String bulkEditSuccessMsg(int count);

  /// No description provided for @splitAddFriendBtn.
  ///
  /// In id, this message translates to:
  /// **'Tambah Teman'**
  String get splitAddFriendBtn;

  /// No description provided for @splitRemoveFriendTooltip.
  ///
  /// In id, this message translates to:
  /// **'Hapus teman'**
  String get splitRemoveFriendTooltip;

  /// No description provided for @splitEqualWithMeBtn.
  ///
  /// In id, this message translates to:
  /// **'Bagi Rata (+Saya)'**
  String get splitEqualWithMeBtn;

  /// No description provided for @splitEqualFriendsOnlyBtn.
  ///
  /// In id, this message translates to:
  /// **'Bagi Rata (Teman)'**
  String get splitEqualFriendsOnlyBtn;

  /// No description provided for @splitMultiSummaryText.
  ///
  /// In id, this message translates to:
  /// **'Kas Keluar: {walletOut} -> Konsumsi Anda: {pureExpense} | Piutang ({count} teman): {friendShare}'**
  String splitMultiSummaryText(
    String walletOut,
    String pureExpense,
    int count,
    String friendShare,
  );

  /// No description provided for @splitFullTalanganInfo.
  ///
  /// In id, this message translates to:
  /// **'Talangan penuh (100%) — tercatat sebagai piutang, pengeluaran Anda Rp 0.'**
  String get splitFullTalanganInfo;

  /// No description provided for @fullTalanganSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{wallet} • Talangan Penuh • {contacts}'**
  String fullTalanganSubtitle(String wallet, String contacts);

  /// No description provided for @replaceReceiptPhotoTitle.
  ///
  /// In id, this message translates to:
  /// **'Ganti Foto Struk'**
  String get replaceReceiptPhotoTitle;

  /// No description provided for @replaceReceiptPhotoSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih apakah hanya mengganti lampiran foto tanpa mengubah data, atau memindai ulang untuk memperbarui rincian catatan.'**
  String get replaceReceiptPhotoSubtitle;

  /// No description provided for @replacePhotoOnlyBtn.
  ///
  /// In id, this message translates to:
  /// **'Ganti Foto Saja'**
  String get replacePhotoOnlyBtn;

  /// No description provided for @replacePhotoAndScanBtn.
  ///
  /// In id, this message translates to:
  /// **'Pindai & Perbarui'**
  String get replacePhotoAndScanBtn;

  /// No description provided for @lockedTransactionBannerTitle.
  ///
  /// In id, this message translates to:
  /// **'Catatan Terkunci (Sudah Ada Cicilan)'**
  String get lockedTransactionBannerTitle;

  /// No description provided for @lockedTransactionBannerSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Catatan ini tidak dapat diubah atau dihapus karena sudah memiliki riwayat cicilan/pelunasan di Buku Hutang. Batalkan cicilan terlebih dahulu jika ingin mengeditnya.'**
  String get lockedTransactionBannerSubtitle;

  /// No description provided for @openInDebtBookBtn.
  ///
  /// In id, this message translates to:
  /// **'Buka di Buku Hutang'**
  String get openInDebtBookBtn;

  /// No description provided for @deleteContactHasHistorySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Kontak {name} sudah lunas, namun masih memiliki riwayat hutang/piutang sehingga tidak dapat dihapus demi menjaga akurasi buku kas.'**
  String deleteContactHasHistorySubtitle(String name);

  /// No description provided for @autoLockGraceTitle.
  ///
  /// In id, this message translates to:
  /// **'Jeda Kunci Otomatis'**
  String get autoLockGraceTitle;

  /// No description provided for @autoLockGraceImmediate.
  ///
  /// In id, this message translates to:
  /// **'Segera'**
  String get autoLockGraceImmediate;

  /// No description provided for @autoLockGraceSeconds.
  ///
  /// In id, this message translates to:
  /// **'{seconds} detik'**
  String autoLockGraceSeconds(int seconds);

  /// No description provided for @autoLockGraceMinutes.
  ///
  /// In id, this message translates to:
  /// **'{minutes} menit'**
  String autoLockGraceMinutes(int minutes);

  /// No description provided for @aiDeleteKeyConfirmSubtitle.
  ///
  /// In id, this message translates to:
  /// **'API key Gemini akan dihapus dari penyimpanan aman perangkat dan mode AI cerdas akan dinonaktifkan.'**
  String get aiDeleteKeyConfirmSubtitle;

  /// No description provided for @splitEditingContextBanner.
  ///
  /// In id, this message translates to:
  /// **'Mengisi porsi: {name} • Porsi Anda: {myShare}'**
  String splitEditingContextBanner(String name, String myShare);

  /// No description provided for @mutationBadgeLabel.
  ///
  /// In id, this message translates to:
  /// **'Mutasi'**
  String get mutationBadgeLabel;

  /// No description provided for @searchTransactionsTooltip.
  ///
  /// In id, this message translates to:
  /// **'Cari transaksi'**
  String get searchTransactionsTooltip;

  /// No description provided for @searchTransactionsHint.
  ///
  /// In id, this message translates to:
  /// **'Cari catatan, teman, kategori, nominal...'**
  String get searchTransactionsHint;

  /// No description provided for @searchFilterSplit.
  ///
  /// In id, this message translates to:
  /// **'Talangan'**
  String get searchFilterSplit;

  /// No description provided for @searchResultsCount.
  ///
  /// In id, this message translates to:
  /// **'{count} hasil ditemukan'**
  String searchResultsCount(int count);

  /// No description provided for @searchEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Tidak Ada Catatan Cocok'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Coba kata kunci lain atau ubah filter yang dipilih.'**
  String get searchEmptySubtitle;

  /// No description provided for @reportCashflowTitle.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan Arus Kas'**
  String get reportCashflowTitle;

  /// No description provided for @savingsRateBadge.
  ///
  /// In id, this message translates to:
  /// **'Tabungan {percent}%'**
  String savingsRateBadge(String percent);

  /// No description provided for @chartModeExpenseVsReceivable.
  ///
  /// In id, this message translates to:
  /// **'Konsumsi vs Piutang'**
  String get chartModeExpenseVsReceivable;

  /// No description provided for @chartModeIncomeVsExpense.
  ///
  /// In id, this message translates to:
  /// **'Pemasukan vs Konsumsi'**
  String get chartModeIncomeVsExpense;

  /// No description provided for @categoryTrxCountLabel.
  ///
  /// In id, this message translates to:
  /// **'{count} catatan'**
  String categoryTrxCountLabel(int count);

  /// No description provided for @viewCategoryTransactionsTooltip.
  ///
  /// In id, this message translates to:
  /// **'Lihat rincian catatan'**
  String get viewCategoryTransactionsTooltip;

  /// No description provided for @selectPeriodTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Bulan & Tahun'**
  String get selectPeriodTitle;

  /// No description provided for @currentMonthQuickBtn.
  ///
  /// In id, this message translates to:
  /// **'Bulan Ini'**
  String get currentMonthQuickBtn;

  /// No description provided for @manageWalletsShortBtn.
  ///
  /// In id, this message translates to:
  /// **'Kelola'**
  String get manageWalletsShortBtn;

  /// No description provided for @balanceExplainerTitle.
  ///
  /// In id, this message translates to:
  /// **'Cara Hitung Indikator Saldo'**
  String get balanceExplainerTitle;

  /// No description provided for @balanceExplainerSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Dana Aman menghitung total seluruh dompet dikurangi hutang yang wajib Anda bayar. Kekayaan Bersih menambahkan piutang aktif dari teman.'**
  String get balanceExplainerSubtitle;

  /// No description provided for @searchContactsHint.
  ///
  /// In id, this message translates to:
  /// **'Cari nama teman atau nomor...'**
  String get searchContactsHint;

  /// No description provided for @sortContactsTooltip.
  ///
  /// In id, this message translates to:
  /// **'Urutkan kontak'**
  String get sortContactsTooltip;

  /// No description provided for @sortByBalanceLabel.
  ///
  /// In id, this message translates to:
  /// **'Saldo Terbesar'**
  String get sortByBalanceLabel;

  /// No description provided for @sortByDueDateLabel.
  ///
  /// In id, this message translates to:
  /// **'Jatuh Tempo Terdekat'**
  String get sortByDueDateLabel;

  /// No description provided for @sortByNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama (A–Z)'**
  String get sortByNameLabel;

  /// No description provided for @editDueDateTooltip.
  ///
  /// In id, this message translates to:
  /// **'Ubah jatuh tempo'**
  String get editDueDateTooltip;

  /// No description provided for @dueDateUpdatedMsg.
  ///
  /// In id, this message translates to:
  /// **'Tanggal jatuh tempo diperbarui.'**
  String get dueDateUpdatedMsg;

  /// No description provided for @copySummaryTextBtn.
  ///
  /// In id, this message translates to:
  /// **'Salin Teks'**
  String get copySummaryTextBtn;

  /// No description provided for @sendWhatsAppBtn.
  ///
  /// In id, this message translates to:
  /// **'WhatsApp'**
  String get sendWhatsAppBtn;

  /// No description provided for @invoiceTextCopiedMsg.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan tagihan disalin ke papan klip.'**
  String get invoiceTextCopiedMsg;

  /// No description provided for @whatsappLaunchFailedMsg.
  ///
  /// In id, this message translates to:
  /// **'Tidak dapat membuka WhatsApp di perangkat ini.'**
  String get whatsappLaunchFailedMsg;

  /// No description provided for @morePaymentsCountLabel.
  ///
  /// In id, this message translates to:
  /// **'+{count} pembayaran lainnya'**
  String morePaymentsCountLabel(int count);

  /// No description provided for @recordDebtForContactBtn.
  ///
  /// In id, this message translates to:
  /// **'Catat Piutang / Hutang'**
  String get recordDebtForContactBtn;

  /// No description provided for @dailyReminderToggleTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengingat Catat Harian'**
  String get dailyReminderToggleTitle;

  /// No description provided for @dailyReminderToggleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi harian untuk mengingatkan mencatat pengeluaran & talangan.'**
  String get dailyReminderToggleSubtitle;

  /// No description provided for @dailyReminderTimeTitle.
  ///
  /// In id, this message translates to:
  /// **'Jam Pengingat Harian'**
  String get dailyReminderTimeTitle;

  /// No description provided for @dailyReminderScheduledMsg.
  ///
  /// In id, this message translates to:
  /// **'Pengingat harian aktif setiap pukul {time}.'**
  String dailyReminderScheduledMsg(String time);

  /// No description provided for @transferAdminFeeLabel.
  ///
  /// In id, this message translates to:
  /// **'Biaya Admin'**
  String get transferAdminFeeLabel;

  /// No description provided for @transferAdminFeeNone.
  ///
  /// In id, this message translates to:
  /// **'Gratis'**
  String get transferAdminFeeNone;

  /// No description provided for @transferAdminFeeNote.
  ///
  /// In id, this message translates to:
  /// **'Biaya Admin Transfer'**
  String get transferAdminFeeNote;

  /// No description provided for @walletReconcileToggleTitle.
  ///
  /// In id, this message translates to:
  /// **'Catat selisih sebagai transaksi penyesuaian saldo'**
  String get walletReconcileToggleTitle;

  /// No description provided for @walletReconcileNote.
  ///
  /// In id, this message translates to:
  /// **'Penyesuaian Saldo ({wallet})'**
  String walletReconcileNote(String wallet);

  /// No description provided for @monthlyBudgetTitle.
  ///
  /// In id, this message translates to:
  /// **'Anggaran Bulanan'**
  String get monthlyBudgetTitle;

  /// No description provided for @manageBudgetsBtn.
  ///
  /// In id, this message translates to:
  /// **'Atur'**
  String get manageBudgetsBtn;

  /// No description provided for @monthlyBudgetEmptyHint.
  ///
  /// In id, this message translates to:
  /// **'Belum ada batas anggaran kategori. Ketuk Atur untuk memantau pengeluaran bulanan.'**
  String get monthlyBudgetEmptyHint;

  /// No description provided for @budgetMonthlyLimitLabel.
  ///
  /// In id, this message translates to:
  /// **'BATAS BULANAN'**
  String get budgetMonthlyLimitLabel;

  /// No description provided for @budgetSavedMsg.
  ///
  /// In id, this message translates to:
  /// **'Anggaran kategori disimpan.'**
  String get budgetSavedMsg;

  /// No description provided for @recurringTitle.
  ///
  /// In id, this message translates to:
  /// **'Transaksi Berulang & Tagihan'**
  String get recurringTitle;

  /// No description provided for @recurringSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Kelola kost, Wi-Fi, gaji, atau tagihan bulanan tetap'**
  String get recurringSubtitle;

  /// No description provided for @recurringNameHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Wi-Fi Rumah, Kost, Gaji Bulanan'**
  String get recurringNameHint;

  /// No description provided for @recurringDayLabel.
  ///
  /// In id, this message translates to:
  /// **'Tgl/Bulan'**
  String get recurringDayLabel;

  /// No description provided for @recurringEveryDayLabel.
  ///
  /// In id, this message translates to:
  /// **'Tiap tgl {day}'**
  String recurringEveryDayLabel(int day);

  /// No description provided for @recurringEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum Ada Jadwal Rutin'**
  String get recurringEmptyTitle;

  /// No description provided for @recurringEmptySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan tagihan atau pemasukan bulanan agar bisa dicatat dalam 1 ketukan.'**
  String get recurringEmptySubtitle;

  /// No description provided for @recurringDueSingleTitle.
  ///
  /// In id, this message translates to:
  /// **'Tagihan Rutin: {title}'**
  String recurringDueSingleTitle(String title);

  /// No description provided for @recurringDueMultiTitle.
  ///
  /// In id, this message translates to:
  /// **'Tagihan Rutin: {title} (+{extra} lainnya)'**
  String recurringDueMultiTitle(String title, int extra);

  /// No description provided for @recurringRecordNowBtn.
  ///
  /// In id, this message translates to:
  /// **'Catat'**
  String get recurringRecordNowBtn;

  /// No description provided for @dailyReminderMiddayTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengingat Siang'**
  String get dailyReminderMiddayTitle;

  /// No description provided for @dailyReminderEveningTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengingat Malam'**
  String get dailyReminderEveningTitle;

  /// No description provided for @dailyReminderSlotScheduledMsg.
  ///
  /// In id, this message translates to:
  /// **'Pengingat {slot} aktif setiap pukul {time}.'**
  String dailyReminderSlotScheduledMsg(String slot, String time);

  /// No description provided for @dailyReminderEnabledMsg.
  ///
  /// In id, this message translates to:
  /// **'Pengingat catat harian diaktifkan.'**
  String get dailyReminderEnabledMsg;

  /// No description provided for @splitReceivableRowCategory.
  ///
  /// In id, this message translates to:
  /// **'Talangan Teman'**
  String get splitReceivableRowCategory;

  /// No description provided for @splitReceivableRowNote.
  ///
  /// In id, this message translates to:
  /// **'Talangan: {note}'**
  String splitReceivableRowNote(String note);

  /// No description provided for @splitReceivableRowSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{wallet} • {contact} • Buku Hutang (Bukan Konsumsi)'**
  String splitReceivableRowSubtitle(String wallet, String contact);

  /// No description provided for @splitExpenseShareSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{wallet} • Porsi Anda (Kas Keluar: {total})'**
  String splitExpenseShareSubtitle(String wallet, String total);

  /// No description provided for @exportStatementBtn.
  ///
  /// In id, this message translates to:
  /// **'Ekspor e-Statement Bulanan'**
  String get exportStatementBtn;

  /// No description provided for @exportStatementSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Buat rekening koran bulanan PDF atau CSV per periode & dompet'**
  String get exportStatementSubtitle;

  /// No description provided for @exportStatementShortBtn.
  ///
  /// In id, this message translates to:
  /// **'e-Statement'**
  String get exportStatementShortBtn;

  /// No description provided for @statementSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Ekspor e-Statement Bulanan'**
  String get statementSheetTitle;

  /// No description provided for @statementSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih bulan, dompet, dan format dokumen untuk dibagikan atau disimpan.'**
  String get statementSheetSubtitle;

  /// No description provided for @statementPeriodLabel.
  ///
  /// In id, this message translates to:
  /// **'Periode Bulan'**
  String get statementPeriodLabel;

  /// No description provided for @statementWalletLabel.
  ///
  /// In id, this message translates to:
  /// **'Dompet'**
  String get statementWalletLabel;

  /// No description provided for @statementFormatPdfTitle.
  ///
  /// In id, this message translates to:
  /// **'PDF e-Statement (Rekening Koran)'**
  String get statementFormatPdfTitle;

  /// No description provided for @statementFormatPdfSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan saldo, arus kas, rincian kategori, & mutasi rapi siap cetak.'**
  String get statementFormatPdfSubtitle;

  /// No description provided for @statementFormatCsvTitle.
  ///
  /// In id, this message translates to:
  /// **'CSV Bulanan (Excel / Sheets)'**
  String get statementFormatCsvTitle;

  /// No description provided for @statementFormatCsvSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Tabel data transaksi periode terpilih untuk diolah di spreadsheet.'**
  String get statementFormatCsvSubtitle;

  /// No description provided for @statementExportActionBtn.
  ///
  /// In id, this message translates to:
  /// **'Buat & Bagikan'**
  String get statementExportActionBtn;

  /// No description provided for @statementGeneratedMsg.
  ///
  /// In id, this message translates to:
  /// **'e-Statement berhasil dibuat.'**
  String get statementGeneratedMsg;

  /// No description provided for @statementEmptyNotice.
  ///
  /// In id, this message translates to:
  /// **'Belum ada transaksi tercatat pada periode & dompet ini. Dokumen tetap bisa diekspor sebagai ringkasan kosong.'**
  String get statementEmptyNotice;

  /// No description provided for @saveToDeviceBtn.
  ///
  /// In id, this message translates to:
  /// **'Simpan ke Perangkat'**
  String get saveToDeviceBtn;

  /// No description provided for @shareFileBtn.
  ///
  /// In id, this message translates to:
  /// **'Bagikan'**
  String get shareFileBtn;

  /// No description provided for @exportDestinationTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih Tujuan Ekspor'**
  String get exportDestinationTitle;

  /// No description provided for @saveToDeviceSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Simpan file langsung ke folder penyimpanan perangkat'**
  String get saveToDeviceSubtitle;

  /// No description provided for @shareFileSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Kirim melalui WhatsApp, Email, Google Drive, atau aplikasi lain'**
  String get shareFileSubtitle;

  /// No description provided for @fileSavedToDeviceMsg.
  ///
  /// In id, this message translates to:
  /// **'File berhasil disimpan ke perangkat.'**
  String get fileSavedToDeviceMsg;

  /// No description provided for @saveInvoiceImageBtn.
  ///
  /// In id, this message translates to:
  /// **'Simpan Gambar'**
  String get saveInvoiceImageBtn;

  /// No description provided for @statementSavedMsg.
  ///
  /// In id, this message translates to:
  /// **'e-Statement berhasil disimpan ke perangkat.'**
  String get statementSavedMsg;

  /// No description provided for @statementLoadingPreview.
  ///
  /// In id, this message translates to:
  /// **'Memuat ringkasan transaksi...'**
  String get statementLoadingPreview;

  /// No description provided for @rescanReceiptBtn.
  ///
  /// In id, this message translates to:
  /// **'Pindai Ulang'**
  String get rescanReceiptBtn;

  /// No description provided for @aiKeyStatusSavedBadge.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan'**
  String get aiKeyStatusSavedBadge;

  /// No description provided for @aiKeyStatusMissingBadge.
  ///
  /// In id, this message translates to:
  /// **'Belum Diatur'**
  String get aiKeyStatusMissingBadge;

  /// No description provided for @aiKeySavedBannerTitle.
  ///
  /// In id, this message translates to:
  /// **'API Key Sudah Tersimpan'**
  String get aiKeySavedBannerTitle;

  /// No description provided for @aiKeySavedBannerSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Key tersimpan ({maskedKey}). Kosongkan kolom di bawah jika hanya ingin mengganti model atau menguji ulang key.'**
  String aiKeySavedBannerSubtitle(String maskedKey);

  /// No description provided for @aiKeyMissingBannerTitle.
  ///
  /// In id, this message translates to:
  /// **'API Key Belum Ditambahkan'**
  String get aiKeyMissingBannerTitle;

  /// No description provided for @aiKeyMissingBannerSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Tempelkan Gemini API Key Anda di bawah untuk mengaktifkan analisis AI pada Scan Struk & Catat Suara.'**
  String get aiKeyMissingBannerSubtitle;

  /// No description provided for @aiApiKeyReplaceLabel.
  ///
  /// In id, this message translates to:
  /// **'Ganti Gemini API Key (Opsional)'**
  String get aiApiKeyReplaceLabel;

  /// No description provided for @statementTypeLabel.
  ///
  /// In id, this message translates to:
  /// **'Jenis Periode'**
  String get statementTypeLabel;

  /// No description provided for @statementTypeMonthly.
  ///
  /// In id, this message translates to:
  /// **'Bulanan'**
  String get statementTypeMonthly;

  /// No description provided for @statementTypeAnnual.
  ///
  /// In id, this message translates to:
  /// **'Tahunan'**
  String get statementTypeAnnual;

  /// No description provided for @statementTypeCustom.
  ///
  /// In id, this message translates to:
  /// **'Kustom'**
  String get statementTypeCustom;

  /// No description provided for @statementSheetTitleGeneral.
  ///
  /// In id, this message translates to:
  /// **'Ekspor e-Statement'**
  String get statementSheetTitleGeneral;

  /// No description provided for @statementSheetSubtitleGeneral.
  ///
  /// In id, this message translates to:
  /// **'Pilih jenis periode (Bulanan, Tahunan, atau Kustom), dompet, dan format PDF/CSV.'**
  String get statementSheetSubtitleGeneral;

  /// No description provided for @statementYearLabel.
  ///
  /// In id, this message translates to:
  /// **'Tahun'**
  String get statementYearLabel;

  /// No description provided for @statementDateRangeLabel.
  ///
  /// In id, this message translates to:
  /// **'Rentang Tanggal'**
  String get statementDateRangeLabel;

  /// No description provided for @statementPickDateRangeHint.
  ///
  /// In id, this message translates to:
  /// **'Ketuk untuk memilih tanggal mulai & akhir'**
  String get statementPickDateRangeHint;

  /// No description provided for @statementFormatCsvTitleGeneral.
  ///
  /// In id, this message translates to:
  /// **'CSV e-Statement (Excel / Sheets)'**
  String get statementFormatCsvTitleGeneral;

  /// No description provided for @statementSaveCancelledMsg.
  ///
  /// In id, this message translates to:
  /// **'Penyimpanan file dibatalkan.'**
  String get statementSaveCancelledMsg;

  /// No description provided for @backupSubmenuTitle.
  ///
  /// In id, this message translates to:
  /// **'Cadangkan & Pulihkan Data'**
  String get backupSubmenuTitle;

  /// No description provided for @backupSubmenuSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Cadangkan penuh (.ZIP), format lanjutan (.JSON / .DB), & pulihkan data'**
  String get backupSubmenuSubtitle;

  /// No description provided for @backupRecommendedBadge.
  ///
  /// In id, this message translates to:
  /// **'Disarankan'**
  String get backupRecommendedBadge;

  /// No description provided for @backupAdvancedFormatsTitle.
  ///
  /// In id, this message translates to:
  /// **'FORMAT CADANGAN LANJUTAN'**
  String get backupAdvancedFormatsTitle;

  /// No description provided for @backupJsonSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Data teks ringan tanpa foto struk, aman lintas versi aplikasi'**
  String get backupJsonSubtitle;

  /// No description provided for @backupDbSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Salinan database SQLite mentah tanpa foto struk (untuk keperluan teknis)'**
  String get backupDbSubtitle;

  /// No description provided for @backupRestoreSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'PULIHKAN DATA'**
  String get backupRestoreSectionTitle;

  /// No description provided for @backupRestoreSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Mendukung file cadangan .ZIP, .JSON, maupun .DB'**
  String get backupRestoreSubtitle;

  /// No description provided for @exportSubmenuTitle.
  ///
  /// In id, this message translates to:
  /// **'Ekspor Laporan & e-Statement'**
  String get exportSubmenuTitle;

  /// No description provided for @exportSubmenuSubtitle.
  ///
  /// In id, this message translates to:
  /// **'e-Statement Bulanan, Tahunan, Rentang Kustom (PDF/CSV), & CSV semua data'**
  String get exportSubmenuSubtitle;

  /// No description provided for @exportStatementAnnualTitle.
  ///
  /// In id, this message translates to:
  /// **'e-Statement Tahunan (PDF / CSV)'**
  String get exportStatementAnnualTitle;

  /// No description provided for @exportStatementAnnualSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Rekap 12 bulan, ringkasan kategori setahun, & mutasi lengkap'**
  String get exportStatementAnnualSubtitle;

  /// No description provided for @exportStatementCustomTitle.
  ///
  /// In id, this message translates to:
  /// **'e-Statement Rentang Kustom (PDF / CSV)'**
  String get exportStatementCustomTitle;

  /// No description provided for @exportStatementCustomSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal mulai & akhir bebas (triwulan, proyek, atau liburan)'**
  String get exportStatementCustomSubtitle;

  /// No description provided for @exportAllCsvTitle.
  ///
  /// In id, this message translates to:
  /// **'Ekspor Semua Transaksi (.CSV)'**
  String get exportAllCsvTitle;

  /// No description provided for @exportAllCsvSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Seluruh riwayat transaksi sepanjang waktu dari semua dompet (tanpa filter)'**
  String get exportAllCsvSubtitle;

  /// No description provided for @helpAndFeedbackSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'BANTUAN & MASUKAN'**
  String get helpAndFeedbackSectionTitle;

  /// No description provided for @helpCenterTitle.
  ///
  /// In id, this message translates to:
  /// **'Pusat Bantuan & Panduan'**
  String get helpCenterTitle;

  /// No description provided for @helpCenterSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Panduan cepat fitur, istilah keuangan KasKita, & tanya jawab (FAQ)'**
  String get helpCenterSubtitle;

  /// No description provided for @helpQuickStartSection.
  ///
  /// In id, this message translates to:
  /// **'PANDUAN CEPAT FITUR'**
  String get helpQuickStartSection;

  /// No description provided for @helpGlossarySection.
  ///
  /// In id, this message translates to:
  /// **'ISTILAH PENTING DI KASKITA'**
  String get helpGlossarySection;

  /// No description provided for @helpFaqSection.
  ///
  /// In id, this message translates to:
  /// **'PERTANYAAN UMUM (FAQ)'**
  String get helpFaqSection;

  /// No description provided for @helpGuideRecordTitle.
  ///
  /// In id, this message translates to:
  /// **'1. Catat Transaksi (< 5 Detik)'**
  String get helpGuideRecordTitle;

  /// No description provided for @helpGuideRecordBody.
  ///
  /// In id, this message translates to:
  /// **'Ketuk tombol + di bawah untuk mencatat Pengeluaran, Pemasukan, Piutang, Hutang, atau Transfer. Anda juga bisa memakai kalkulator bawaan, Dikte Suara, atau Scan Struk.'**
  String get helpGuideRecordBody;

  /// No description provided for @helpGuideSplitTitle.
  ///
  /// In id, this message translates to:
  /// **'2. Talangan Makan / Split Bill'**
  String get helpGuideSplitTitle;

  /// No description provided for @helpGuideSplitBody.
  ///
  /// In id, this message translates to:
  /// **'Di mode Pengeluaran, aktifkan toggle \'Sekalian Talangi Teman\'. Total uang tetap keluar dari dompet, tetapi grafik pengeluaran hanya mencatat porsi konsumsi Anda sementara porsi teman otomatis masuk Buku Hutang.'**
  String get helpGuideSplitBody;

  /// No description provided for @helpGuideDebtTitle.
  ///
  /// In id, this message translates to:
  /// **'3. Buku Hutang, Cicilan FIFO, & Auto-Netting'**
  String get helpGuideDebtTitle;

  /// No description provided for @helpGuideDebtBody.
  ///
  /// In id, this message translates to:
  /// **'Saat teman mencicil, KasKita otomatis melunasi tagihan paling lama terlebih dahulu (FIFO). Jika Anda dan teman saling berhutang, gunakan fitur Potong Saldo Silang (Auto-Netting) agar sisa tagihan langsung diselisihkan.'**
  String get helpGuideDebtBody;

  /// No description provided for @helpGuideBudgetTitle.
  ///
  /// In id, this message translates to:
  /// **'4. Anggaran, Transaksi Berulang, & e-Statement'**
  String get helpGuideBudgetTitle;

  /// No description provided for @helpGuideBudgetBody.
  ///
  /// In id, this message translates to:
  /// **'Atur batas belanja bulanan per kategori di Tab Laporan, jadwalkan tagihan rutin di Transaksi Berulang, dan unduh laporan rekening koran Bulanan, Tahunan, atau Rentang Kustom dalam format PDF/CSV.'**
  String get helpGuideBudgetBody;

  /// No description provided for @helpGuideBackupTitle.
  ///
  /// In id, this message translates to:
  /// **'5. Cadangan Offline & Keamanan PIN'**
  String get helpGuideBackupTitle;

  /// No description provided for @helpGuideBackupBody.
  ///
  /// In id, this message translates to:
  /// **'Semua data 100% tersimpan di perangkat Anda. Biasakan membuat Cadangan Lengkap (.ZIP) secara berkala di Pengaturan agar data & foto struk aman saat berganti HP.'**
  String get helpGuideBackupBody;

  /// No description provided for @helpGlossarySafeFundsTitle.
  ///
  /// In id, this message translates to:
  /// **'Dana Aman Siap Pakai'**
  String get helpGlossarySafeFundsTitle;

  /// No description provided for @helpGlossarySafeFundsBody.
  ///
  /// In id, this message translates to:
  /// **'Saldo seluruh dompet dikurangi total hutang yang harus Anda bayar ke orang lain. Ini adalah uang yang benar-benar aman untuk dibelanjakan.'**
  String get helpGlossarySafeFundsBody;

  /// No description provided for @helpGlossaryNetWorthTitle.
  ///
  /// In id, this message translates to:
  /// **'Kekayaan Bersih'**
  String get helpGlossaryNetWorthTitle;

  /// No description provided for @helpGlossaryNetWorthBody.
  ///
  /// In id, this message translates to:
  /// **'Saldo dompet + total piutang (uang Anda yang dipinjam teman) - total hutang Anda.'**
  String get helpGlossaryNetWorthBody;

  /// No description provided for @helpGlossaryPureExpenseTitle.
  ///
  /// In id, this message translates to:
  /// **'Konsumsi Murni vs Arus Kas'**
  String get helpGlossaryPureExpenseTitle;

  /// No description provided for @helpGlossaryPureExpenseBody.
  ///
  /// In id, this message translates to:
  /// **'Meminjamkan uang atau menalangi teman mengurangi saldo dompet (arus kas), tetapi tidak dihitung sebagai Konsumsi Murni agar laporan pengeluaran Anda tetap akurat.'**
  String get helpGlossaryPureExpenseBody;

  /// No description provided for @helpFaqOfflineQ.
  ///
  /// In id, this message translates to:
  /// **'Apakah data saya dikirim ke server?'**
  String get helpFaqOfflineQ;

  /// No description provided for @helpFaqOfflineA.
  ///
  /// In id, this message translates to:
  /// **'Tidak. KasKita 100% offline-first dan menyimpan seluruh buku kas di SQLite lokal HP Anda. Internet hanya digunakan jika Anda mengecek pembaruan OTA atau memakai fitur AI (Gemini BYOK) secara opsional.'**
  String get helpFaqOfflineA;

  /// No description provided for @helpFaqBackupFormatQ.
  ///
  /// In id, this message translates to:
  /// **'Apa bedanya cadangan .ZIP, .JSON, dan .DB?'**
  String get helpFaqBackupFormatQ;

  /// No description provided for @helpFaqBackupFormatA.
  ///
  /// In id, this message translates to:
  /// **'Format .ZIP adalah yang paling lengkap (berisi data + semua foto struk). Format .JSON hanya berisi data teks tanpa foto, sedangkan .DB adalah salinan mentah file SQLite untuk keperluan teknis.'**
  String get helpFaqBackupFormatA;

  /// No description provided for @helpFaqStatementQ.
  ///
  /// In id, this message translates to:
  /// **'Di mana file e-Statement / Cadangan tersimpan?'**
  String get helpFaqStatementQ;

  /// No description provided for @helpFaqStatementA.
  ///
  /// In id, this message translates to:
  /// **'Saat memilih \'Simpan ke Perangkat\', Anda bebas menentukan folder tujuan (misal folder Download atau Documents) lewat pemilih file sistem. Gunakan \'Bagikan\' untuk langsung mengirim ke WhatsApp, Email, atau Drive.'**
  String get helpFaqStatementA;

  /// No description provided for @feedbackMenuTitle.
  ///
  /// In id, this message translates to:
  /// **'Kirim Masukan & Laporan Bug'**
  String get feedbackMenuTitle;

  /// No description provided for @feedbackMenuSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Sampaikan saran fitur, kendala, atau ulasan langsung ke pengembang'**
  String get feedbackMenuSubtitle;

  /// No description provided for @feedbackSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Kirim Masukan'**
  String get feedbackSheetTitle;

  /// No description provided for @feedbackSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Masukan Anda sangat membantu pengembangan KasKita. Pilih saluran yang paling nyaman:'**
  String get feedbackSheetSubtitle;

  /// No description provided for @feedbackGithubTitle.
  ///
  /// In id, this message translates to:
  /// **'Laporkan di GitHub Issues'**
  String get feedbackGithubTitle;

  /// No description provided for @feedbackGithubSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Cocok untuk laporan bug, usulan fitur baru, & memantau progres perbaikan'**
  String get feedbackGithubSubtitle;

  /// No description provided for @feedbackEmailTitle.
  ///
  /// In id, this message translates to:
  /// **'Kirim lewat Email'**
  String get feedbackEmailTitle;

  /// No description provided for @feedbackEmailSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Buka aplikasi email dengan informasi versi aplikasi terisi otomatis'**
  String get feedbackEmailSubtitle;

  /// No description provided for @feedbackCopyInfoBtn.
  ///
  /// In id, this message translates to:
  /// **'Salin Info Versi Aplikasi'**
  String get feedbackCopyInfoBtn;

  /// No description provided for @feedbackInfoCopiedMsg.
  ///
  /// In id, this message translates to:
  /// **'Info versi aplikasi berhasil disalin.'**
  String get feedbackInfoCopiedMsg;

  /// No description provided for @welcomeTourBadge.
  ///
  /// In id, this message translates to:
  /// **'SELAMAT DATANG DI KASKITA'**
  String get welcomeTourBadge;

  /// No description provided for @welcomeTourSlide1Title.
  ///
  /// In id, this message translates to:
  /// **'Catat Cepat, Arus Kas & Konsumsi Terpisah'**
  String get welcomeTourSlide1Title;

  /// No description provided for @welcomeTourSlide1Body.
  ///
  /// In id, this message translates to:
  /// **'Tekan tombol + untuk mencatat pengeluaran, pemasukan, atau transfer kurang dari 5 detik. Meminjamkan uang ke teman tidak akan mengotori grafik pengeluaran pribadi Anda.'**
  String get welcomeTourSlide1Body;

  /// No description provided for @welcomeTourSlide2Title.
  ///
  /// In id, this message translates to:
  /// **'Buku Hutang Pintar & Talangan Teman'**
  String get welcomeTourSlide2Title;

  /// No description provided for @welcomeTourSlide2Body.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan \'Sekalian Talangi Teman\' saat makan bersama. Cicilan otomatis melunasi tagihan paling lama (FIFO) dan tersedia fitur Potong Saldo Silang jika saling berhutang.'**
  String get welcomeTourSlide2Body;

  /// No description provided for @welcomeTourSlide3Title.
  ///
  /// In id, this message translates to:
  /// **'100% Offline, Aman, & Kendali Penuh'**
  String get welcomeTourSlide3Title;

  /// No description provided for @welcomeTourSlide3Body.
  ///
  /// In id, this message translates to:
  /// **'Seluruh buku kas tersimpan lokal di HP Anda tanpa server luar. Lindungi dengan PIN/Biometrik, buat Cadangan Lengkap (.ZIP), dan ekspor e-Statement PDF/CSV kapan saja.'**
  String get welcomeTourSlide3Body;

  /// No description provided for @welcomeTourNextBtn.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get welcomeTourNextBtn;

  /// No description provided for @welcomeTourStartBtn.
  ///
  /// In id, this message translates to:
  /// **'Mulai Atur Saldo'**
  String get welcomeTourStartBtn;

  /// No description provided for @welcomeTourDoneBtn.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get welcomeTourDoneBtn;

  /// No description provided for @helpReplayTourTitle.
  ///
  /// In id, this message translates to:
  /// **'Putar Ulang Panduan Singkat'**
  String get helpReplayTourTitle;

  /// No description provided for @helpReplayTourSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Lihat kembali 3 kartu pengenalan utama KasKita'**
  String get helpReplayTourSubtitle;

  /// No description provided for @whatsNewSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Apa yang Baru di v{version}'**
  String whatsNewSheetTitle(String version);

  /// No description provided for @whatsNewSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Aplikasi berhasil diperbarui. Berikut ringkasan pembaruan terbaru:'**
  String get whatsNewSheetSubtitle;

  /// No description provided for @whatsNewGotItBtn.
  ///
  /// In id, this message translates to:
  /// **'Mengerti'**
  String get whatsNewGotItBtn;

  /// No description provided for @whatsNewHistoryTitle.
  ///
  /// In id, this message translates to:
  /// **'Apa yang Baru (Riwayat Versi)'**
  String get whatsNewHistoryTitle;

  /// No description provided for @whatsNewHistorySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Lihat daftar perubahan & peningkatan pada versi terpasang'**
  String get whatsNewHistorySubtitle;

  /// No description provided for @whatsNewPreviousVersionsLabel.
  ///
  /// In id, this message translates to:
  /// **'VERSI SEBELUMNYA'**
  String get whatsNewPreviousVersionsLabel;

  /// No description provided for @whatsNewOpenGuideBtn.
  ///
  /// In id, this message translates to:
  /// **'Buka Panduan'**
  String get whatsNewOpenGuideBtn;

  /// No description provided for @otaMandatoryBadge.
  ///
  /// In id, this message translates to:
  /// **'Pembaruan Wajib'**
  String get otaMandatoryBadge;

  /// No description provided for @otaMandatoryTitle.
  ///
  /// In id, this message translates to:
  /// **'Pembaruan Wajib (v{version})'**
  String otaMandatoryTitle(String version);

  /// No description provided for @otaMandatoryNotice.
  ///
  /// In id, this message translates to:
  /// **'Versi ini memuat pembaruan penting. Harap perbarui aplikasi untuk melanjutkan penggunaan.'**
  String get otaMandatoryNotice;

  /// No description provided for @otaIgnoreVersionBtn.
  ///
  /// In id, this message translates to:
  /// **'Abaikan'**
  String get otaIgnoreVersionBtn;

  /// No description provided for @editCategoryTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah Kategori'**
  String get editCategoryTitle;

  /// No description provided for @addCategorySheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah Kategori'**
  String get addCategorySheetTitle;

  /// No description provided for @categoryNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama Kategori'**
  String get categoryNameLabel;

  /// No description provided for @categoryIconLabel.
  ///
  /// In id, this message translates to:
  /// **'Pilih Ikon'**
  String get categoryIconLabel;

  /// No description provided for @categoryColorLabel.
  ///
  /// In id, this message translates to:
  /// **'Pilih Warna'**
  String get categoryColorLabel;

  /// No description provided for @categorySavedMsg.
  ///
  /// In id, this message translates to:
  /// **'Kategori berhasil disimpan.'**
  String get categorySavedMsg;

  /// No description provided for @categoryReorderHint.
  ///
  /// In id, this message translates to:
  /// **'Geser gagang di kanan untuk mengatur urutan kategori.'**
  String get categoryReorderHint;

  /// No description provided for @reorderHandleTooltip.
  ///
  /// In id, this message translates to:
  /// **'Geser untuk ubah urutan'**
  String get reorderHandleTooltip;

  /// No description provided for @walletExcludeFromTotalTitle.
  ///
  /// In id, this message translates to:
  /// **'Kecualikan dari Saldo Utama'**
  String get walletExcludeFromTotalTitle;

  /// No description provided for @walletExcludeFromTotalSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Saldo dompet ini tidak dihitung ke total saldo, Dana Aman, maupun Kekayaan Bersih.'**
  String get walletExcludeFromTotalSubtitle;

  /// No description provided for @walletExcludedBadge.
  ///
  /// In id, this message translates to:
  /// **'Dikecualikan'**
  String get walletExcludedBadge;

  /// No description provided for @archivedWalletsSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Dompet Diarsipkan ({count})'**
  String archivedWalletsSectionTitle(int count);

  /// No description provided for @restoreWalletBtn.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan'**
  String get restoreWalletBtn;

  /// No description provided for @walletRestoredMsg.
  ///
  /// In id, this message translates to:
  /// **'Dompet berhasil dipulihkan.'**
  String get walletRestoredMsg;

  /// No description provided for @walletGroupSubtotalLabel.
  ///
  /// In id, this message translates to:
  /// **'Subtotal'**
  String get walletGroupSubtotalLabel;

  /// No description provided for @templatesSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Template Favorit'**
  String get templatesSheetTitle;

  /// No description provided for @templatesTooltip.
  ///
  /// In id, this message translates to:
  /// **'Template Transaksi Favorit'**
  String get templatesTooltip;

  /// No description provided for @saveAsTemplateBtn.
  ///
  /// In id, this message translates to:
  /// **'Simpan Isian Ini Jadi Template'**
  String get saveAsTemplateBtn;

  /// No description provided for @saveAsTemplateDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Simpan Template Favorit'**
  String get saveAsTemplateDialogTitle;

  /// No description provided for @templateTitleHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Kopi Pagi, Parkir, Gaji...'**
  String get templateTitleHint;

  /// No description provided for @templateSavedMsg.
  ///
  /// In id, this message translates to:
  /// **'Template berhasil disimpan.'**
  String get templateSavedMsg;

  /// No description provided for @templateAppliedMsg.
  ///
  /// In id, this message translates to:
  /// **'Template diterapkan ke form.'**
  String get templateAppliedMsg;

  /// No description provided for @templateDeletedMsg.
  ///
  /// In id, this message translates to:
  /// **'Template dihapus.'**
  String get templateDeletedMsg;

  /// No description provided for @emptyTemplatesTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum Ada Template Favorit'**
  String get emptyTemplatesTitle;

  /// No description provided for @emptyTemplatesSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Simpan transaksi yang sering berulang agar bisa dicatat ulang dalam 1 ketukan.'**
  String get emptyTemplatesSubtitle;

  /// No description provided for @saveAndContinueBtn.
  ///
  /// In id, this message translates to:
  /// **'Simpan+'**
  String get saveAndContinueBtn;

  /// No description provided for @saveAndContinueTooltip.
  ///
  /// In id, this message translates to:
  /// **'Simpan & catat transaksi berikutnya'**
  String get saveAndContinueTooltip;

  /// No description provided for @savedReadyForNextMsg.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan! Siap catat transaksi berikutnya.'**
  String get savedReadyForNextMsg;

  /// No description provided for @makeRecurringLabel.
  ///
  /// In id, this message translates to:
  /// **'Berulang Bulanan'**
  String get makeRecurringLabel;

  /// No description provided for @makeRecurringSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Otomatis jadwalkan pengingat rutin tiap tgl {day}'**
  String makeRecurringSubtitle(int day);

  /// No description provided for @makeRecurringTooltip.
  ///
  /// In id, this message translates to:
  /// **'Jadikan transaksi berulang bulanan'**
  String get makeRecurringTooltip;

  /// No description provided for @recurringAddedWithTrxMsg.
  ///
  /// In id, this message translates to:
  /// **'Transaksi & jadwal rutin bulanan tersimpan.'**
  String get recurringAddedWithTrxMsg;

  /// No description provided for @defaultHomeTabSettingTitle.
  ///
  /// In id, this message translates to:
  /// **'Tampilan Awal Beranda'**
  String get defaultHomeTabSettingTitle;

  /// No description provided for @calendarStartDaySettingTitle.
  ///
  /// In id, this message translates to:
  /// **'Hari Awal Minggu Kalender'**
  String get calendarStartDaySettingTitle;

  /// No description provided for @startDayMonday.
  ///
  /// In id, this message translates to:
  /// **'Senin'**
  String get startDayMonday;

  /// No description provided for @startDaySunday.
  ///
  /// In id, this message translates to:
  /// **'Minggu'**
  String get startDaySunday;

  /// No description provided for @monthlyStartDaySettingTitle.
  ///
  /// In id, this message translates to:
  /// **'Tanggal Mulai Bulanan (Gajian)'**
  String get monthlyStartDaySettingTitle;

  /// No description provided for @monthlyStartDayValue.
  ///
  /// In id, this message translates to:
  /// **'Tanggal {day}'**
  String monthlyStartDayValue(int day);

  /// No description provided for @monthlyStartDayPickerSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal awal siklus bulanan Anda (1–28). Tanggal 1 mengikuti bulan kalender normal.'**
  String get monthlyStartDayPickerSubtitle;

  /// No description provided for @cycleRangeHint.
  ///
  /// In id, this message translates to:
  /// **'Siklus: {range}'**
  String cycleRangeHint(String range);

  /// No description provided for @tagManagementTitle.
  ///
  /// In id, this message translates to:
  /// **'Kelola Tag (#tag)'**
  String get tagManagementTitle;

  /// No description provided for @tagManagementSubtitle.
  ///
  /// In id, this message translates to:
  /// **'{count} tag tersimpan'**
  String tagManagementSubtitle(int count);

  /// No description provided for @addTagHint.
  ///
  /// In id, this message translates to:
  /// **'Nama tag (mis. liburan, kantor)...'**
  String get addTagHint;

  /// No description provided for @addTagBtn.
  ///
  /// In id, this message translates to:
  /// **'Tambah Tag'**
  String get addTagBtn;

  /// No description provided for @tagsFieldLabel.
  ///
  /// In id, this message translates to:
  /// **'Tag'**
  String get tagsFieldLabel;

  /// No description provided for @addTagChipLabel.
  ///
  /// In id, this message translates to:
  /// **'+ Tag'**
  String get addTagChipLabel;

  /// No description provided for @emptyTagsTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum Ada Tag'**
  String get emptyTagsTitle;

  /// No description provided for @emptyTagsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Gunakan tag (#liburan, #kantor, #proyek) untuk mengelompokkan catatan lintas kategori.'**
  String get emptyTagsSubtitle;

  /// No description provided for @allTagsFilterChip.
  ///
  /// In id, this message translates to:
  /// **'Semua Tag'**
  String get allTagsFilterChip;

  /// No description provided for @tagDeletedMsg.
  ///
  /// In id, this message translates to:
  /// **'Tag dihapus.'**
  String get tagDeletedMsg;

  /// No description provided for @momExpenseIncrease.
  ///
  /// In id, this message translates to:
  /// **'+{percent}% dari bulan lalu'**
  String momExpenseIncrease(String percent);

  /// No description provided for @momExpenseDecrease.
  ///
  /// In id, this message translates to:
  /// **'-{percent}% lebih hemat dari bulan lalu'**
  String momExpenseDecrease(String percent);

  /// No description provided for @momExpenseSame.
  ///
  /// In id, this message translates to:
  /// **'Sama dengan bulan lalu'**
  String get momExpenseSame;

  /// No description provided for @expenseByWalletTypeTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran per Tipe Dompet'**
  String get expenseByWalletTypeTitle;

  /// No description provided for @importDataMenuTitle.
  ///
  /// In id, this message translates to:
  /// **'Impor Data (CSV / Excel)'**
  String get importDataMenuTitle;

  /// No description provided for @importDataMenuSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pindahkan catatan dari Money Manager (.xlsx/.xls/.csv) atau CSV KasKita'**
  String get importDataMenuSubtitle;

  /// No description provided for @importSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Impor Data Transaksi'**
  String get importSheetTitle;

  /// No description provided for @importSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih file .csv, .xlsx, atau .xls hasil ekspor Money Manager atau KasKita untuk pratinjau sebelum diimpor.'**
  String get importSheetSubtitle;

  /// No description provided for @importPickFileBtn.
  ///
  /// In id, this message translates to:
  /// **'Pilih File CSV / Excel'**
  String get importPickFileBtn;

  /// No description provided for @importDetectedFormatLabel.
  ///
  /// In id, this message translates to:
  /// **'Format Terdeteksi'**
  String get importDetectedFormatLabel;

  /// No description provided for @importValidRowsLabel.
  ///
  /// In id, this message translates to:
  /// **'Siap Diimpor'**
  String get importValidRowsLabel;

  /// No description provided for @importSkippedRowsLabel.
  ///
  /// In id, this message translates to:
  /// **'Dilewati'**
  String get importSkippedRowsLabel;

  /// No description provided for @importNewWalletsLabel.
  ///
  /// In id, this message translates to:
  /// **'Dompet baru yang akan dibuat: {names}'**
  String importNewWalletsLabel(String names);

  /// No description provided for @importNewCategoriesLabel.
  ///
  /// In id, this message translates to:
  /// **'Kategori baru yang akan dibuat: {names}'**
  String importNewCategoriesLabel(String names);

  /// No description provided for @importPreviewLabel.
  ///
  /// In id, this message translates to:
  /// **'PRATINJAU DATA'**
  String get importPreviewLabel;

  /// No description provided for @importConfirmBtn.
  ///
  /// In id, this message translates to:
  /// **'Impor {count} Transaksi'**
  String importConfirmBtn(int count);

  /// No description provided for @importSuccessMsg.
  ///
  /// In id, this message translates to:
  /// **'{count} transaksi berhasil diimpor.'**
  String importSuccessMsg(int count);

  /// No description provided for @importNoValidRowsErr.
  ///
  /// In id, this message translates to:
  /// **'Tidak ditemukan baris transaksi yang valid pada file ini.'**
  String get importNoValidRowsErr;

  /// No description provided for @importUnsupportedFileErr.
  ///
  /// In id, this message translates to:
  /// **'File tidak dapat dibaca. Pastikan formatnya .csv, .xlsx, atau ekspor Money Manager.'**
  String get importUnsupportedFileErr;

  /// No description provided for @helpSearchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari panduan, istilah, atau FAQ...'**
  String get helpSearchHint;

  /// No description provided for @helpSearchEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Topik Tidak Ditemukan'**
  String get helpSearchEmptyTitle;

  /// No description provided for @helpSearchEmptySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Coba kata kunci lain seperti talangan, hutang, backup, atau e-Statement.'**
  String get helpSearchEmptySubtitle;

  /// No description provided for @shareAppMenuTitle.
  ///
  /// In id, this message translates to:
  /// **'Bagikan Aplikasi KasKita'**
  String get shareAppMenuTitle;

  /// No description provided for @shareAppMenuSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Rekomendasikan KasKita ke teman atau keluarga'**
  String get shareAppMenuSubtitle;

  /// No description provided for @shareAppMessage.
  ///
  /// In id, this message translates to:
  /// **'Saya mencatat keuangan harian & buku hutang pakai KasKita — 100% offline, bebas iklan, dan punya fitur talangan teman. Cek di: {url}'**
  String shareAppMessage(String url);

  /// No description provided for @privacyPolicyMenuTitle.
  ///
  /// In id, this message translates to:
  /// **'Kebijakan Privasi'**
  String get privacyPolicyMenuTitle;

  /// No description provided for @privacyPolicyMenuSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Komitmen 100% offline tanpa server & pelacakan'**
  String get privacyPolicyMenuSubtitle;

  /// No description provided for @privacyPolicyBody1.
  ///
  /// In id, this message translates to:
  /// **'KasKita dirancang 100% offline-first. Seluruh catatan transaksi, saldo dompet, kontak, buku hutang, anggaran, dan foto struk disimpan secara lokal di perangkat Anda (SQLite) dan tidak pernah dikirim ke server kami.'**
  String get privacyPolicyBody1;

  /// No description provided for @privacyPolicyBody2.
  ///
  /// In id, this message translates to:
  /// **'Koneksi internet hanya digunakan secara opsional ketika Anda: (1) memeriksa pembaruan aplikasi via GitHub Releases, atau (2) mengaktifkan fitur Asisten AI (Gemini BYOK) menggunakan API Key pribadi Anda sendiri.'**
  String get privacyPolicyBody2;

  /// No description provided for @privacyPolicyBody3.
  ///
  /// In id, this message translates to:
  /// **'PIN kunci aplikasi dan Gemini API Key disimpan terenkripsi menggunakan keamanan perangkat (Android Keystore / iOS Keychain).'**
  String get privacyPolicyBody3;

  /// No description provided for @openSourceLicensesTitle.
  ///
  /// In id, this message translates to:
  /// **'Lisensi Sumber Terbuka'**
  String get openSourceLicensesTitle;

  /// No description provided for @openSourceLicensesSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Daftar pustaka pihak ketiga yang digunakan KasKita'**
  String get openSourceLicensesSubtitle;

  /// No description provided for @quickShortcutToggleTitle.
  ///
  /// In id, this message translates to:
  /// **'Pintasan Notifikasi Cepat'**
  String get quickShortcutToggleTitle;

  /// No description provided for @quickShortcutToggleSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan pintasan senyap di bilah notifikasi untuk langsung membuka form catat (+)'**
  String get quickShortcutToggleSubtitle;

  /// No description provided for @quickShortcutEnabledMsg.
  ///
  /// In id, this message translates to:
  /// **'Pintasan notifikasi cepat aktif.'**
  String get quickShortcutEnabledMsg;

  /// No description provided for @quickShortcutDisabledMsg.
  ///
  /// In id, this message translates to:
  /// **'Pintasan notifikasi cepat dimatikan.'**
  String get quickShortcutDisabledMsg;

  /// No description provided for @errOtaDownloadFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal mengunduh file pembaruan. Periksa koneksi internet Anda lalu coba lagi.'**
  String get errOtaDownloadFailed;

  /// No description provided for @errOtaInstallFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal membuka pemasang otomatis. Ketuk \'Pasang Pembaruan\' untuk mencoba lagi atau unduh lewat browser.'**
  String get errOtaInstallFailed;

  /// No description provided for @otaDownloadAndInstallBtn.
  ///
  /// In id, this message translates to:
  /// **'Unduh & Pasang'**
  String get otaDownloadAndInstallBtn;

  /// No description provided for @otaDownloadingTitle.
  ///
  /// In id, this message translates to:
  /// **'Mengunduh pembaruan...'**
  String get otaDownloadingTitle;

  /// No description provided for @otaCancelDownloadBtn.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get otaCancelDownloadBtn;

  /// No description provided for @otaReadyToInstallTitle.
  ///
  /// In id, this message translates to:
  /// **'Unduhan Selesai'**
  String get otaReadyToInstallTitle;

  /// No description provided for @otaReadyToInstallBody.
  ///
  /// In id, this message translates to:
  /// **'Pemasangan dibuka otomatis. Jika jendela instalasi tidak muncul atau tertutup, ketuk \'Pasang Pembaruan\' di bawah tanpa perlu mengunduh ulang.'**
  String get otaReadyToInstallBody;

  /// No description provided for @otaInstallNowBtn.
  ///
  /// In id, this message translates to:
  /// **'Pasang Pembaruan'**
  String get otaInstallNowBtn;

  /// No description provided for @otaPermissionRequiredTitle.
  ///
  /// In id, this message translates to:
  /// **'Izin Pemasangan Diperlukan'**
  String get otaPermissionRequiredTitle;

  /// No description provided for @otaPermissionRequiredBody.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan \'Izinkan dari sumber ini\' di Pengaturan Android untuk KasKita, lalu kembali ke aplikasi agar pemasangan berjalan otomatis.'**
  String get otaPermissionRequiredBody;

  /// No description provided for @otaOpenPermissionSettingsBtn.
  ///
  /// In id, this message translates to:
  /// **'Buka Pengaturan Izin'**
  String get otaOpenPermissionSettingsBtn;

  /// No description provided for @otaRetryDownloadBtn.
  ///
  /// In id, this message translates to:
  /// **'Coba Lagi'**
  String get otaRetryDownloadBtn;

  /// No description provided for @otaDownloadViaBrowserBtn.
  ///
  /// In id, this message translates to:
  /// **'Unduh via Browser'**
  String get otaDownloadViaBrowserBtn;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
