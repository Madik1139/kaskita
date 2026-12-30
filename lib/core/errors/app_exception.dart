import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';
import '../../l10n/app_localizations_id.dart';

/// Kode error terstandarisasi di seluruh lapisan Domain, Data (SQLite), dan UI.
/// Menjamin tidak ada pesan error yang di-hardcode dalam satu bahasa saja.
enum AppErrorCode {
  unexpectedGeneral,
  databaseOperation,
  amountMustBePositive,
  walletRequired,
  walletNameRequired,
  duplicateWalletName,
  cannotArchiveLastWallet,
  cannotArchiveNonZeroWallet,
  walletArchivedLocked,
  nonCashAutoNettingNotEditable,
  categoryRequired,
  categoryNameRequired,
  duplicateCategoryName,
  contactRequired,
  transferSameWallet,
  insufficientWalletBalance,
  splitAmountExceedsTotal,
  transactionLockedHasInstallments,
  overpaymentExceedsRemaining,
  duplicateContactName,
  contactHasLinkedDebts,
  lendingCapExceededWarning,
  pinInvalid,
  pinLockedTooManyAttempts,
  backupRestoreFailed,
  otaCheckFailed,
  otaRateLimited,
  otaNoReleaseFound,
  otaDownloadFailed,
  otaInstallFailed,
  voiceInputUnavailable,
  voicePermissionDenied,
  receiptScanFailed,
  cameraPermissionDenied,
  aiApiKeyInvalid,
  aiRateLimited,
  aiRequestFailed,
}

/// Exception kustom KasKita yang membawa `AppErrorCode` agar dapat diterjemahkan
/// secara dinamis sesuai bahasa aktif (`id` atau `en`).
class AppException implements Exception {
  const AppException(
    this.code, {
    this.param,
    this.technicalDetails,
  });

  final AppErrorCode code;
  final String? param;
  final String? technicalDetails;

  /// Menerjemahkan `AppErrorCode` ke bahasa aktif menggunakan `AppLocalizations`.
  String toLocalizedMessage(AppLocalizations l10n) {
    switch (code) {
      case AppErrorCode.unexpectedGeneral:
        return l10n.errUnexpectedGeneral;
      case AppErrorCode.databaseOperation:
        return l10n.errDatabaseOperation;
      case AppErrorCode.amountMustBePositive:
        return l10n.errAmountMustBePositive;
      case AppErrorCode.walletRequired:
        return l10n.errWalletRequired;
      case AppErrorCode.walletNameRequired:
        return l10n.errWalletNameRequired;
      case AppErrorCode.duplicateWalletName:
        return l10n.errDuplicateWalletName;
      case AppErrorCode.cannotArchiveLastWallet:
        return l10n.errCannotArchiveLastWallet;
      case AppErrorCode.cannotArchiveNonZeroWallet:
        return l10n.errCannotArchiveNonZeroWallet;
      case AppErrorCode.walletArchivedLocked:
        return l10n.errWalletArchivedLocked;
      case AppErrorCode.nonCashAutoNettingNotEditable:
        return l10n.errNonCashAutoNettingNotEditable;
      case AppErrorCode.categoryRequired:
        return l10n.errCategoryRequired;
      case AppErrorCode.categoryNameRequired:
        return l10n.errCategoryNameRequired;
      case AppErrorCode.duplicateCategoryName:
        return l10n.errDuplicateCategoryName;
      case AppErrorCode.contactRequired:
        return l10n.errContactRequired;
      case AppErrorCode.transferSameWallet:
        return l10n.errTransferSameWallet;
      case AppErrorCode.insufficientWalletBalance:
        return l10n.errInsufficientWalletBalance;
      case AppErrorCode.splitAmountExceedsTotal:
        return l10n.errSplitAmountExceedsTotal;
      case AppErrorCode.transactionLockedHasInstallments:
        return l10n.errTransactionLockedHasInstallments;
      case AppErrorCode.overpaymentExceedsRemaining:
        return l10n.errOverpaymentExceedsRemaining;
      case AppErrorCode.duplicateContactName:
        return l10n.errDuplicateContactName;
      case AppErrorCode.contactHasLinkedDebts:
        return l10n.errContactHasLinkedDebts;
      case AppErrorCode.lendingCapExceededWarning:
        return l10n.errLendingCapExceededWarning(param ?? 'Rp 0');
      case AppErrorCode.pinInvalid:
        return l10n.errPinInvalid;
      case AppErrorCode.pinLockedTooManyAttempts:
        return l10n.errPinLockedTooManyAttempts;
      case AppErrorCode.backupRestoreFailed:
        return l10n.errBackupRestoreFailed;
      case AppErrorCode.otaCheckFailed:
        return l10n.errOtaCheckFailed;
      case AppErrorCode.otaRateLimited:
        return l10n.errOtaRateLimited;
      case AppErrorCode.otaNoReleaseFound:
        return l10n.errOtaNoReleaseFound;
      case AppErrorCode.otaDownloadFailed:
        return l10n.errOtaDownloadFailed;
      case AppErrorCode.otaInstallFailed:
        return l10n.errOtaInstallFailed;
      case AppErrorCode.voiceInputUnavailable:
        return l10n.errVoiceInputUnavailable;
      case AppErrorCode.voicePermissionDenied:
        return l10n.errVoicePermissionDenied;
      case AppErrorCode.receiptScanFailed:
        return l10n.errReceiptScanFailed;
      case AppErrorCode.cameraPermissionDenied:
        return l10n.errCameraPermissionDenied;
      case AppErrorCode.aiApiKeyInvalid:
        return l10n.errAiApiKeyInvalid;
      case AppErrorCode.aiRateLimited:
        return l10n.errAiRateLimited;
      case AppErrorCode.aiRequestFailed:
        return l10n.errAiRequestFailed;
    }
  }

  /// Helper statis untuk menerjemahkan error apa pun (`AppException` maupun `Exception` umum)
  /// ke bahasa yang sedang dipilih pengguna.
  static String resolveError(Object error, AppLocalizations l10n) {
    if (error is AppException) {
      return error.toLocalizedMessage(l10n);
    }
    return l10n.errUnexpectedGeneral;
  }

  /// Fallback untuk Global Error Boundary ketika konteks widget belum memiliki `AppLocalizations`.
  static AppLocalizations fallbackL10n(String languageCode) {
    if (languageCode.toLowerCase().startsWith('en')) {
      return AppLocalizationsEn();
    }
    return AppLocalizationsId();
  }

  @override
  String toString() => 'AppException(${code.name})';
}
