// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'KasKita';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get reset => 'Reset';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get skip => 'Skip';

  @override
  String get close => 'Close';

  @override
  String get navHome => 'Home';

  @override
  String get navDebtBook => 'Debt Book';

  @override
  String get navReports => 'Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get allWallets => 'All Wallets';

  @override
  String get addWallet => '+ Wallet';

  @override
  String get transferAction => 'Transfer';

  @override
  String get walletTypeCash => 'Cash';

  @override
  String get walletTypeBank => 'Bank';

  @override
  String get walletTypeEwallet => 'E-Wallet';

  @override
  String get onboardingTitle => 'Set Initial Cash Wallet Balance?';

  @override
  String get onboardingSubtitle =>
      'Enter the cash amount you currently hold, or skip to start from Rp 0.';

  @override
  String get addWalletTitle => 'Add New Wallet';

  @override
  String get editWalletTitle => 'Edit Wallet';

  @override
  String get walletNameLabel => 'Wallet Name';

  @override
  String get walletNameHint => 'Example: BCA, Mandiri, GoPay';

  @override
  String get initialBalanceLabel => 'INITIAL WALLET BALANCE';

  @override
  String get transferTitle => 'Transfer Between Wallets';

  @override
  String get transferSubtitle =>
      'Internal balance mutation without affecting income/expense charts.';

  @override
  String get sourceWalletLabel => 'From Wallet (Source)';

  @override
  String get targetWalletLabel => 'To Wallet (Destination)';

  @override
  String get transferAmountLabel => 'TRANSFER AMOUNT';

  @override
  String get transferNoteHint =>
      'Transfer note (optional, e.g., ATM Cash Withdrawal)';

  @override
  String get transferSuccessMsg => 'Wallet transfer saved successfully.';

  @override
  String get walletSavedMsg => 'Wallet saved successfully.';

  @override
  String get categoryManagementTitle => 'Manage Cash Categories';

  @override
  String get expenseTab => 'Expense';

  @override
  String get incomeTab => 'Income';

  @override
  String get addCategoryHint => 'New custom category name...';

  @override
  String get addCategoryBtn => 'Add';

  @override
  String get activeWalletBalanceLabel => 'ACTIVE WALLET BALANCE';

  @override
  String selectedWalletBalanceLabel(String walletName) {
    return 'WALLET BALANCE ($walletName)';
  }

  @override
  String get safeToSpendLabel => 'Safe to Spend';

  @override
  String get netWorthLabel => 'Net Worth';

  @override
  String get emptyTransactionsSubtitle =>
      'Tap the + button at the bottom right or Transfer to start recording your cash flow.';

  @override
  String get recordTransactionBtn => 'Record Transaction';

  @override
  String get quickRecord => 'Quick Add';

  @override
  String get transactionAmountLabel => 'TRANSACTION AMOUNT';

  @override
  String walletOutflowLabel(String walletName, String amount) {
    return '$walletName • Cash Out: $amount';
  }

  @override
  String transferMutationLabel(String fromWallet, String toWallet) {
    return 'Transfer: $fromWallet -> $toWallet';
  }

  @override
  String get debtBookCategoryLabel => 'Debt Ledger';

  @override
  String get transferCategoryLabel => 'Cash Mutation';

  @override
  String get nonCashLabel => 'Non-Cash';

  @override
  String get badgeUnpaid => 'UNPAID';

  @override
  String get badgePartial => 'PARTIAL';

  @override
  String get badgePaid => 'PAID';

  @override
  String get badgeGood => 'GOOD';

  @override
  String get badgeLate => 'LATE';

  @override
  String get badgeWarning => 'WARNING';

  @override
  String get defaultWalletCash => 'Cash Wallet';

  @override
  String get catFoodDrink => 'Food & Drink';

  @override
  String get catTransportFuel => 'Transport & Fuel';

  @override
  String get catDailyShopping => 'Daily Shopping';

  @override
  String get catBillsQuota => 'Bills & Data';

  @override
  String get catEntertainment => 'Entertainment';

  @override
  String get catOtherExpense => 'Other';

  @override
  String get catSalary => 'Salary / Wage';

  @override
  String get catBusiness => 'Business Income';

  @override
  String get catBonusGift => 'Bonus / Gift';

  @override
  String get errUnexpectedUiTitle => 'Display Error Occurred';

  @override
  String get errUnexpectedGeneral =>
      'An unexpected error occurred. Please try again.';

  @override
  String get errDatabaseOperation =>
      'Failed to process local database storage.';

  @override
  String get errAmountMustBePositive => 'Amount must be greater than Rp 0.';

  @override
  String get errWalletRequired => 'Please select a wallet first.';

  @override
  String get errWalletNameRequired => 'Wallet name cannot be empty.';

  @override
  String get errDuplicateWalletName =>
      'Wallet name is already in use. Please choose another name.';

  @override
  String get errCannotArchiveLastWallet =>
      'Cannot delete or archive the only active wallet.';

  @override
  String get errCategoryRequired =>
      'Please select a transaction category first.';

  @override
  String get errCategoryNameRequired => 'Category name cannot be empty.';

  @override
  String get errContactRequired => 'Please select or enter a contact name.';

  @override
  String get errTransferSameWallet =>
      'Source wallet and destination wallet cannot be the same.';

  @override
  String get errInsufficientWalletBalance =>
      'Source wallet balance is insufficient for this transaction.';

  @override
  String get errSplitAmountExceedsTotal =>
      'Friend\'s split portion cannot exceed the total amount paid.';

  @override
  String get errTransactionLockedHasInstallments =>
      'This transaction already has installment records. Please cancel the related installments in the Debt Ledger before editing or deleting the original transaction.';

  @override
  String get errOverpaymentExceedsRemaining =>
      'Payment amount exceeds the remaining unpaid balance.';

  @override
  String get errDuplicateContactName =>
      'Contact name already exists. Please use a different name.';

  @override
  String errLendingCapExceededWarning(String limit) {
    return 'Warning: Total active receivables will exceed your Lending Cap ($limit).';
  }

  @override
  String get errPinInvalid => 'Incorrect PIN entered. Please try again.';

  @override
  String get errBackupRestoreFailed =>
      'Backup file is invalid or failed to restore.';

  @override
  String get errOtaCheckFailed =>
      'Failed to check for updates. Please check your internet connection.';

  @override
  String get modeExpense => 'Expense';

  @override
  String get modeIncome => 'Income';

  @override
  String get modeReceivable => 'Lend';

  @override
  String get modePayable => 'Borrow';

  @override
  String get modeTransfer => 'Transfer';

  @override
  String get selectWalletLabel => 'Wallet';

  @override
  String get selectCategoryLabel => 'Category';

  @override
  String get selectContactLabel => 'Contact';

  @override
  String get contactNameHint => 'Friend\'s name (select or type new)...';

  @override
  String get dueDateLabel => 'Due Date';

  @override
  String get transactionDateLabel => 'Date';

  @override
  String get transactionTimeLabel => 'Time';

  @override
  String get pickTimeTooltip => 'Pick time';

  @override
  String get transactionNoteHint => 'Transaction note (optional)...';

  @override
  String get splitExpenseToggleTitle => 'Split / Advance for Friend?';

  @override
  String get splitExpenseToggleSubtitle =>
      'Separate your pure consumption from your friend\'s receivable share.';

  @override
  String get splitEqual5050 => 'Split 50:50';

  @override
  String get splitFriendShareLabel => 'Friend\'s Share (Rp)';

  @override
  String splitSummaryText(
    String walletOut,
    String pureExpense,
    String contact,
    String friendShare,
  ) {
    return 'Cash Out: $walletOut -> Your Expense: $pureExpense | $contact\'s Debt: $friendShare';
  }

  @override
  String get editTransactionTitle => 'Transaction Details & Edit';

  @override
  String get deleteTransactionConfirmTitle => 'Delete This Transaction?';

  @override
  String get deleteTransactionConfirmSubtitle =>
      'Related wallet balance and debt ledger records will be automatically rolled back.';

  @override
  String get transactionSavedMsg => 'Transaction saved successfully.';

  @override
  String get transactionDeletedMsg =>
      'Transaction deleted and balances rolled back.';

  @override
  String get subTabDaily => 'Daily';

  @override
  String get subTabCalendar => 'Calendar';

  @override
  String get subTabMonthly => 'Monthly';

  @override
  String get summaryIncomeLabel => 'Income';

  @override
  String get summaryPureExpenseLabel => 'Pure Expense';

  @override
  String get summaryNetDifferenceLabel => 'Net Flow';

  @override
  String weekRangeLabel(int week, String startDay, String endDay) {
    return 'Week $week (Day $startDay–$endDay)';
  }

  @override
  String selectedDateTransactionsLabel(String date) {
    return 'Transactions on $date';
  }

  @override
  String get noTransactionsInPeriodTitle => 'No Transactions in This Period';

  @override
  String get noTransactionsInPeriodSubtitle =>
      'Tap Record Transaction below or the + button at the bottom right to record a transaction.';

  @override
  String get trxTypeReceivableOut => 'Lent Out';

  @override
  String get trxTypeDebtIn => 'Borrowed';

  @override
  String get trxTypeReceivableSettle => 'Debt Collected';

  @override
  String get trxTypePayableSettle => 'Debt Paid';

  @override
  String get nonConsumptionBookBadge => 'Debt Ledger (Not Expense)';

  @override
  String get debtHeaderReceivablesLabel => 'Total Receivables (Owed to You)';

  @override
  String get debtHeaderPayablesLabel => 'Total Payables (You Owe)';

  @override
  String get lendingCapBarTitle => 'Receivable Lending Cap';

  @override
  String get editLendingCapTitle => 'Set Receivable Lending Cap';

  @override
  String get editLendingCapSubtitle =>
      'Show an automatic warning when total active receivables exceed this limit.';

  @override
  String get filterAllContacts => 'All';

  @override
  String get filterTheyOweMe => 'They Owe Me';

  @override
  String get filterIOweThem => 'I Owe Them';

  @override
  String get filterOverdue => 'Overdue';

  @override
  String get addContactBtn => '+ Contact';

  @override
  String get addContactTitle => 'Add New Contact';

  @override
  String get contactPhoneNoteLabel => 'WhatsApp / Short Note (Optional)';

  @override
  String get contactPhoneNoteHint => 'e.g. 0812-xxxx / Office Friend';

  @override
  String get contactSavedMsg => 'Contact saved successfully.';

  @override
  String get emptyContactsTitle => 'Debt Ledger is Empty';

  @override
  String get emptyContactsSubtitle =>
      'Record a new loan or split expense via + Quick Add, or add a friend contact.';

  @override
  String get contactStatusTheyOwe => 'RECEIVABLE • Owes You';

  @override
  String get contactStatusIOwe => 'PAYABLE • You Owe';

  @override
  String get contactStatusSettled => 'SETTLED • Net Balance Rp 0';

  @override
  String openDebtsCountLabel(int count) {
    return '$count active items';
  }

  @override
  String get contactDetailTitle => 'Contact Debt Ledger Details';

  @override
  String get settleOrPayBtn => 'Settle / Pay';

  @override
  String get shareInvoiceBtn => 'Invoice Image';

  @override
  String get activeDebtsSectionTitle => 'UNPAID ITEMS';

  @override
  String get paymentHistorySectionTitle => 'INSTALLMENT & PAYMENT HISTORY';

  @override
  String get noActiveDebtsText => 'No active unpaid items for this contact.';

  @override
  String get noPaymentHistoryText =>
      'No installment or settlement history yet.';

  @override
  String initialAndRemainingLabel(String initial, String remaining) {
    return 'Initial: $initial • Remaining: $remaining';
  }

  @override
  String get settlementSheetTitleReceivable => 'Collect Receivable Installment';

  @override
  String get settlementSheetTitlePayable => 'Pay Your Payable Installment';

  @override
  String get settlementMethodCash => 'Cash / Wallet';

  @override
  String get settlementMethodItemTreat => 'Item / Treat';

  @override
  String get allocationModeFifo => 'Automatic FIFO (Oldest First)';

  @override
  String get recordTreatAsExpenseToggle => 'Record as daily personal expense?';

  @override
  String get recordTreatAsExpenseSubtitle =>
      'If checked, the treat value is recorded in your expense report without deducting wallet balance.';

  @override
  String payFullRemainingChip(String amount) {
    return 'Pay Full ($amount)';
  }

  @override
  String get settlementSuccessMsg =>
      'Settlement / installment recorded successfully.';

  @override
  String get cancelPaymentConfirmTitle => 'Cancel This Installment?';

  @override
  String get cancelPaymentConfirmSubtitle =>
      'Remaining debt and wallet balance (if cash) will be restored.';

  @override
  String get paymentCancelledMsg =>
      'Installment cancelled and balances restored.';

  @override
  String get autoNettingBannerTitle =>
      'Opposite Balance Detected (Auto-Netting)!';

  @override
  String autoNettingBannerSubtitle(String contact, String oppositeAmount) {
    return '$contact has an opposite balance of $oppositeAmount. Offset opposite balance & record wallet mutation on Home?';
  }

  @override
  String get autoNettingNonCashToggle =>
      'Non-cash (without changing wallet balance)';

  @override
  String get applyAutoNettingBtn => 'Apply Auto-Netting';

  @override
  String get invoiceHeaderTitle => 'KASKITA • DEBT LEDGER STATEMENT';

  @override
  String invoicePrintedDate(String date) {
    return 'Printed Date: $date';
  }

  @override
  String get invoiceContactName => 'Contact Name';

  @override
  String get invoiceStatusLabel => 'Status';

  @override
  String get invoiceRemainingTotal => 'NET REMAINING BALANCE';

  @override
  String get invoiceUnpaidListTitle => 'UNPAID ITEMS BREAKDOWN:';

  @override
  String get invoiceRecentPaymentsTitle => 'RECENT PAYMENT HISTORY:';

  @override
  String get invoiceFooterText => 'Generated automatically via KasKita App';

  @override
  String get shareInvoiceActionBtn => 'Share Invoice Image (PNG)';

  @override
  String get reportSectionTitle => 'MONTHLY CHARTS & REPORTS';

  @override
  String get monthlyComparisonTitle =>
      'Pure Consumption vs Funds Held (6 Months)';

  @override
  String get legendPureExpense => 'Pure Expense';

  @override
  String get legendReceivablesOut => 'Held by Friends (Receivables)';

  @override
  String get securitySectionTitle => 'SECURITY & DUE DATE REMINDERS';

  @override
  String get appLockToggleTitle => 'App Lock (6-Digit PIN & Biometrics)';

  @override
  String get appLockToggleSubtitle =>
      'Protect your financial ledger when opening the app.';

  @override
  String get changePinAction => 'Change PIN';

  @override
  String get setupPinTitle => 'Set 6-Digit Security PIN';

  @override
  String get enterPinSubtitle => 'Enter your 6-digit secret PIN.';

  @override
  String get pinSetSuccessMsg =>
      'Security PIN saved and App Lock is now active.';

  @override
  String get pinDisabledMsg => 'App Lock disabled.';

  @override
  String get lockScreenTitle => 'KasKita is Locked';

  @override
  String get lockScreenSubtitle =>
      'Enter your 6-digit PIN or use Biometrics to unlock.';

  @override
  String get dueReminderToggleTitle => 'Due Date Reminders (09:00 AM)';

  @override
  String get dueReminderToggleSubtitle =>
      'Schedule local notifications 1 day before and on the due date.';

  @override
  String remindersScheduledMsg(int count) {
    return '$count due-date reminders scheduled successfully.';
  }

  @override
  String get dataBackupSectionTitle => 'LOCAL BACKUP & DATA EXPORT';

  @override
  String get exportBackupJsonBtn => 'Backup (.JSON)';

  @override
  String get exportBackupDbBtn => 'Backup (.DB)';

  @override
  String get restoreBackupBtn => 'Restore Backup (.ZIP / .JSON / .DB)';

  @override
  String get exportCsvBtn => 'Export Report (.CSV)';

  @override
  String get backupRestoredMsg =>
      'Data restored successfully! All ledgers have been synced.';

  @override
  String get otaSectionTitle => 'APP UPDATES & ABOUT';

  @override
  String get currentVersionLabel => 'Installed Version';

  @override
  String get checkUpdateBtn => 'Check for Updates (GitHub OTA)';

  @override
  String get checkingUpdateMsg => 'Checking latest GitHub release...';

  @override
  String updateAvailableTitle(String version) {
    return 'Update Available ($version)';
  }

  @override
  String alreadyLatestVersionMsg(String version) {
    return 'You are already on the latest version ($version).';
  }

  @override
  String get downloadUpdateBtn => 'Download / Open Release';

  @override
  String get preferencesSectionTitle => 'APPEARANCE & LANGUAGE';

  @override
  String get languageSettingTitle => 'App Language';

  @override
  String get languageIndonesian => 'Indonesian';

  @override
  String get languageEnglish => 'English';

  @override
  String get themeSettingTitle => 'Display Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get ledgerManagementSectionTitle => 'WALLET & CATEGORY MANAGEMENT';

  @override
  String get walletManagementTitle => 'Manage Wallets';

  @override
  String walletManagementSubtitle(int count) {
    return '$count active wallets • Add, edit, or archive';
  }

  @override
  String categoryManagementSubtitle(int count) {
    return '$count cash categories • Add or remove custom categories';
  }

  @override
  String get walletManagementSheetTitle => 'Manage Cash Wallets';

  @override
  String get addNewWalletBtn => 'Add New Wallet';

  @override
  String get resetDataTitle => 'Reset All Data (Rp0)';

  @override
  String get resetDataSubtitle =>
      'Delete all transactions, debts, and contacts, and reset the initial wallet to Rp 0.';

  @override
  String get resetDataConfirmTitle => 'Reset All Data to Rp 0?';

  @override
  String get resetDataConfirmSubtitle =>
      'All transactions, extra wallets, contacts, and debt records will be permanently deleted. Make sure you have backed up your data if needed.';

  @override
  String get resetDataConfirmBtn => 'Yes, Reset Data';

  @override
  String get resetDataSuccessMsg => 'All data has been reset to Rp 0.';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String get selectWalletTitle => 'Select Wallet';

  @override
  String get selectCategoryTitle => 'Select Category';

  @override
  String get editContactTitle => 'Edit Contact';

  @override
  String get contactUpdatedMsg => 'Contact updated successfully.';

  @override
  String get deleteContactConfirmTitle => 'Delete This Contact?';

  @override
  String deleteContactConfirmSubtitle(String name) {
    return 'Contact $name will be deleted. Wallet transactions on Home remain intact.';
  }

  @override
  String get contactDeletedMsg => 'Contact deleted successfully.';

  @override
  String get currentBalanceLabel => 'Current Balance';

  @override
  String get archivedWalletSuffix => '(Archived)';

  @override
  String get nextStepBtn => 'Next';

  @override
  String get doneStepBtn => 'Done';

  @override
  String get settlementTrxInfoTitle => 'Debt Book Settlement Record';

  @override
  String get settlementTrxInfoBody =>
      'This transaction is linked to a Debt Book settlement. To cancel it, open Debt Book -> Contact Detail -> Payment History.';

  @override
  String get settlementNoteHint => 'Settlement note (optional)';

  @override
  String get reportPeriodDaily => 'Daily';

  @override
  String get reportPeriodWeekly => 'Weekly';

  @override
  String get reportPeriodMonthly => 'Monthly';

  @override
  String get reportPeriodYearly => 'Yearly';

  @override
  String get incomeCategoryBreakdownTitle => 'Income by Category';

  @override
  String get expenseCategoryBreakdownTitle => 'Expense by Category';

  @override
  String get errContactHasLinkedDebts =>
      'This contact still has linked debt/receivable records. Remove the related transactions first before deleting this contact.';

  @override
  String get errCannotArchiveNonZeroWallet =>
      'Wallet balance is not Rp 0. Transfer or clear the remaining balance before archiving.';

  @override
  String get errDuplicateCategoryName => 'Category name already exists.';

  @override
  String get errPinLockedTooManyAttempts =>
      'Too many incorrect PIN attempts. Please wait a moment before trying again.';

  @override
  String get confirmPinSubtitle => 'Re-enter your 6-digit PIN to confirm.';

  @override
  String get pinMismatchError =>
      'Confirmation PIN does not match. Please start over.';

  @override
  String get verifyCurrentPinTitle => 'Verify Current PIN';

  @override
  String get verifyCurrentPinSubtitle =>
      'Enter your current 6-digit PIN to continue.';

  @override
  String get overdraftConfirmTitle => 'Wallet Balance Will Go Negative';

  @override
  String get overdraftConfirmSubtitle =>
      'This action will cause the wallet balance to become negative. Are you sure you want to continue?';

  @override
  String get overdraftCurrentBalanceLabel => 'Current balance';

  @override
  String get overdraftProjectedBalanceLabel => 'Projected balance';

  @override
  String get overdraftConfirmSaveBtn => 'Save Anyway';

  @override
  String get overdraftConfirmContinueBtn => 'Continue Anyway';

  @override
  String get noteSuggestionsTitle => 'Note Suggestions';

  @override
  String get clearNoteTooltip => 'Clear note';

  @override
  String get calculatorTooltip => 'Calculator';

  @override
  String get numpadModeLabel => 'Numpad';

  @override
  String get calculatorApplyBtn => 'Apply';

  @override
  String get calculatorClearTooltip => 'Clear';

  @override
  String get calculatorErrDivideByZero => 'Cannot divide by 0';

  @override
  String get calculatorErrNegative => 'Result cannot be negative';

  @override
  String get calculatorErrExceedsMax => 'Exceeds max amount';

  @override
  String get hideBalanceCardTooltip => 'Hide balance card';

  @override
  String get showBalanceCardTooltip => 'Show balance card';

  @override
  String get previousPeriodTooltip => 'Previous period';

  @override
  String get nextPeriodTooltip => 'Next period';

  @override
  String get jumpToCurrentPeriodTooltip => 'Jump to current month';

  @override
  String contactListHeader(int count) {
    return 'Contacts ($count)';
  }

  @override
  String get tryAgainBtn => 'Try Again';

  @override
  String get errWalletArchivedLocked =>
      'The wallet linked to this transaction is archived. Unarchive the wallet first before modifying or deleting this record.';

  @override
  String get errNonCashAutoNettingNotEditable =>
      'Non-cash Auto-Netting excess transactions cannot be edited into a wallet transaction. Delete it if you want to re-record.';

  @override
  String get archiveWalletConfirmTitle => 'Archive Wallet?';

  @override
  String get archiveWalletConfirmSubtitle =>
      'This wallet will be hidden from your active wallets list, while past transaction history remains preserved.';

  @override
  String get archiveWalletConfirmBtn => 'Archive';

  @override
  String get restoreBackupConfirmTitle => 'Restore Backup?';

  @override
  String get restoreBackupConfirmSubtitle =>
      'All current transactions, wallets, categories, contacts, and debt records will be permanently overwritten by the backup file. Continue?';

  @override
  String get restoreBackupConfirmBtn => 'Pick File & Restore';

  @override
  String get backspaceTooltip => 'Backspace';

  @override
  String get biometricUnlockTooltip => 'Unlock with biometrics';

  @override
  String get swapWalletsTooltip => 'Swap source and target wallets';

  @override
  String pinDigitsEnteredSemantics(int entered, int total) {
    return '$entered of $total PIN digits entered';
  }

  @override
  String get calcDivideTooltip => 'Divide';

  @override
  String get calcMultiplyTooltip => 'Multiply';

  @override
  String get calcSubtractTooltip => 'Subtract';

  @override
  String get calcAddTooltip => 'Add';

  @override
  String get calcDecimalTooltip => 'Decimal point';

  @override
  String get calcEqualsTooltip => 'Calculate result';

  @override
  String sixMonthChartSemantics(String details) {
    return 'Last 6 months comparison chart: $details';
  }

  @override
  String get quickChip10k => '+10k';

  @override
  String get quickChip20k => '+20k';

  @override
  String get quickChip50k => '+50k';

  @override
  String get quickChip100k => '+100k';

  @override
  String invoiceShareCaption(String name, String amount) {
    return 'KasKita Debt Book Summary - $name ($amount)';
  }

  @override
  String deleteCategoryConfirmTitle(String name) {
    return 'Delete Category \"$name\"?';
  }

  @override
  String get deleteCategoryConfirmSubtitle =>
      'This category will be removed from the list. Existing transactions using it will remain preserved without changing wallet balances.';

  @override
  String get emptyCategoryExpensePeriodText =>
      'No pure expense data in the selected period.';

  @override
  String get emptyCategoryIncomePeriodText =>
      'No income data in the selected period.';

  @override
  String get deleteContactBlockedTitle => 'Cannot Delete Contact';

  @override
  String deleteContactBlockedSubtitle(String name) {
    return 'Contact \"$name\" still has linked debt or receivable records. Settle or delete all related transactions first before deleting this contact.';
  }

  @override
  String get mutationDetailTitle => 'Mutation Details';

  @override
  String get deleteMutationActionBtn => 'Delete This Transaction';

  @override
  String get lockedTransactionTooltip =>
      'Transaction is locked because it already has installment history';

  @override
  String get loadingDataSemantics => 'Loading data';

  @override
  String lendingCapProgressSemantics(int percent) {
    return 'Lending cap usage $percent%';
  }

  @override
  String debtPaidProgressSemantics(int percent) {
    return 'Repayment progress $percent%';
  }

  @override
  String get errOtaRateLimited =>
      'Update server rate limit reached. Please try again later.';

  @override
  String get errOtaNoReleaseFound => 'No release updates are available yet.';

  @override
  String get emptyFilteredContactsTitle => 'No Contacts Match This Filter';

  @override
  String get emptyFilteredContactsSubtitle =>
      'Try another filter or record a new debt or receivable.';

  @override
  String get biometricFailedMsg =>
      'Biometric authentication failed or was cancelled.';

  @override
  String get clearDueDateTooltip => 'Clear due date';

  @override
  String get calendarMutationLegend => 'Mutation / Transfer / Settlement';

  @override
  String get calendarMutationDotSemantics =>
      'Has wallet mutation or settlement';

  @override
  String get notificationPermissionDeniedMsg =>
      'Notification permission was denied. Enable notifications in device settings to receive due date reminders.';

  @override
  String noteSuggestionsCountSemantics(int count) {
    return '$count note suggestions available';
  }

  @override
  String get voiceRecordTooltip => 'Record by voice';

  @override
  String get receiptScanTooltip => 'Scan receipt or image';

  @override
  String get voiceInputBtnLabel => 'Voice';

  @override
  String get receiptScanBtnLabel => 'Scan Receipt';

  @override
  String get voiceInputSheetTitle => 'Voice Transaction Input';

  @override
  String get voiceListeningStatus => 'Listening... speak your transaction';

  @override
  String get voiceIdleStatus => 'Tap the microphone and speak your transaction';

  @override
  String get voiceExampleHint =>
      'Example: \"Lunch nasi padang 35k\" or \"Salary 5 million\"';

  @override
  String get voiceTranscriptPlaceholder =>
      'Your spoken transcript will appear here...';

  @override
  String get voiceParsedPreviewTitle => 'Auto-Detected Fields';

  @override
  String get voiceRetryBtn => 'Retry';

  @override
  String get voiceStopBtn => 'Stop Listening';

  @override
  String get voiceStartBtn => 'Start Speaking';

  @override
  String get applyToFormBtn => 'Apply to Form';

  @override
  String get receiptSourceSheetTitle => 'Choose Image Source';

  @override
  String get receiptSourceCamera => 'Take Photo with Camera';

  @override
  String get receiptSourceGallery => 'Choose Image from Gallery';

  @override
  String get receiptScanPreviewTitle => 'Receipt Scan Result';

  @override
  String get receiptScanningStatus => 'Reading receipt text & total...';

  @override
  String get receiptNoAmountDetected =>
      'Could not detect the total automatically. You can still enter it manually in the form.';

  @override
  String get saveReceiptPhotoToggleTitle =>
      'Save receipt photo with transaction';

  @override
  String get saveReceiptPhotoToggleSubtitle =>
      'Off by default to save storage. Turn on to keep a photo copy.';

  @override
  String get receiptRawTextToggle => 'View raw OCR text';

  @override
  String get receiptAttachmentSectionTitle => 'Saved Receipt Photo';

  @override
  String get receiptAttachmentSavedHint => 'Stored locally on this device';

  @override
  String get receiptAttachmentViewTooltip => 'View receipt photo';

  @override
  String get receiptAttachmentRemoveTooltip => 'Remove receipt photo';

  @override
  String get receiptAttachmentReplaceBtn => 'Replace / Rescan';

  @override
  String get receiptAttachmentAttachBtn => 'Attach Receipt Photo';

  @override
  String get receiptHasPhotoTooltip => 'Has saved receipt photo';

  @override
  String get receiptViewerTitle => 'Transaction Receipt Photo';

  @override
  String get receiptImageMissingMsg =>
      'Receipt photo file was not found on this device.';

  @override
  String get exportBackupZipBtn => 'Full Backup + Photos (.zip)';

  @override
  String get exportBackupZipSubtitle =>
      'Backs up all ledger data and saved receipt photos';

  @override
  String get errVoiceInputUnavailable =>
      'Speech recognition is not available on this device.';

  @override
  String get errVoicePermissionDenied =>
      'Microphone permission was denied. Enable microphone access in device settings to use voice input.';

  @override
  String get errReceiptScanFailed =>
      'Failed to process the receipt image. Please try again with clearer lighting.';

  @override
  String get errCameraPermissionDenied =>
      'Camera permission was denied. Enable camera access in device settings to scan receipts.';

  @override
  String get errAiApiKeyInvalid =>
      'Gemini API Key is invalid or rejected. Please check your key in Settings.';

  @override
  String get errAiRateLimited =>
      'Gemini API quota reached. Using local detection for now.';

  @override
  String get errAiRequestFailed =>
      'Could not reach Gemini AI. Using local offline detection instead.';

  @override
  String get aiSectionTitle => 'SMART AI ASSISTANT (OPTIONAL • BYOK)';

  @override
  String get aiAssistantToggleTitle => 'Enable AI (Gemini BYOK)';

  @override
  String get aiAssistantToggleSubtitle =>
      'Understands complex sentences, split expenses, & blurry receipts. Auto-falls back offline.';

  @override
  String get aiApiKeyTitle => 'Gemini API Key';

  @override
  String get aiApiKeyNotConfigured => 'Not configured • Tap to add';

  @override
  String get aiModelLabel => 'Gemini Model';

  @override
  String get aiSetupSheetTitle => 'Configure Gemini API Key (BYOK)';

  @override
  String get aiApiKeyInputLabel => 'Gemini API Key';

  @override
  String get aiApiKeyInputHint => 'Paste API Key (AIza... / AQ....)';

  @override
  String get aiGetFreeKeyBtn => 'Get a Free API Key at Google AI Studio';

  @override
  String get aiPrivacyNote =>
      'Your API Key is stored encrypted on-device (excluded from backups). When enabled, voice transcripts or receipt photos are sent to Google Gemini API for parsing.';

  @override
  String get aiTestAndSaveBtn => 'Verify & Save Key';

  @override
  String get aiDeleteKeyBtn => 'Remove Key';

  @override
  String get aiKeySavedMsg => 'Gemini API Key verified and saved.';

  @override
  String get aiKeyDeletedMsg => 'Gemini API Key removed.';

  @override
  String get aiStatusBadgeActive => 'Gemini AI';

  @override
  String get aiStatusBadgeOffline => 'Local Offline';

  @override
  String get aiAnalyzingStatus => 'Analyzing with Gemini AI...';

  @override
  String get aiRefineWithAiBtn => 'Refine with AI';

  @override
  String get aiFallbackOfflineNotice =>
      'AI unavailable — using local offline detection.';

  @override
  String get speedDialManualLabel => 'Manual Entry';

  @override
  String get speedDialScanLabel => 'Scan Receipt';

  @override
  String get speedDialVoiceLabel => 'Voice Entry';

  @override
  String get speedDialCloseTooltip => 'Close quick actions';

  @override
  String addRecordForDateTooltip(String date) {
    return 'Add record for $date';
  }

  @override
  String get addDescriptionBtn => 'Add description';

  @override
  String get hideDescriptionBtn => 'Hide description';

  @override
  String get transactionDescriptionLabel => 'Description (Optional)';

  @override
  String get transactionDescriptionHint =>
      'Extra details, location, item list, etc.';

  @override
  String get clearDescriptionTooltip => 'Clear description';

  @override
  String get hasDescriptionTooltip => 'Has additional description';

  @override
  String selectedCountLabel(int count) {
    return '$count selected';
  }

  @override
  String get cancelSelectionTooltip => 'Cancel selection';

  @override
  String get selectAllTooltip => 'Select all';

  @override
  String get deselectAllTooltip => 'Deselect all';

  @override
  String get multiSelectPaymentExcludedMsg =>
      'Automatic debt settlement records can only be managed from the Debt Book.';

  @override
  String get bulkEditUnsupportedTooltip =>
      'Bulk edit only supports Expense, Income, Receivable, or Debt records.';

  @override
  String bulkDeleteConfirmTitle(int count) {
    return 'Delete $count Records?';
  }

  @override
  String get bulkDeleteConfirmSubtitle =>
      'Related wallet balances and debt records will be automatically rolled back.';

  @override
  String bulkDeleteSuccessMsg(int count) {
    return '$count records deleted.';
  }

  @override
  String bulkEditTitle(int count) {
    return 'Edit $count Records';
  }

  @override
  String get bulkEditSubtitle =>
      'Check the fields you want to update uniformly.';

  @override
  String get bulkEditDateLabel => 'Change Date';

  @override
  String get bulkEditWalletLabel => 'Move to Wallet';

  @override
  String get bulkEditCategoryLabel => 'Change Category';

  @override
  String get bulkEditCategoryMixedHint =>
      'Only available when all selected records share the same type (Expense or Income).';

  @override
  String bulkEditSuccessMsg(int count) {
    return '$count records updated.';
  }

  @override
  String get splitAddFriendBtn => 'Add Friend';

  @override
  String get splitRemoveFriendTooltip => 'Remove friend';

  @override
  String get splitEqualWithMeBtn => 'Split (+Me)';

  @override
  String get splitEqualFriendsOnlyBtn => 'Split (Friends)';

  @override
  String splitMultiSummaryText(
    String walletOut,
    String pureExpense,
    int count,
    String friendShare,
  ) {
    return 'Cash Out: $walletOut -> Your Expense: $pureExpense | Receivable ($count friends): $friendShare';
  }

  @override
  String get splitFullTalanganInfo =>
      'Full advance (100%) — recorded as receivable, your expense is Rp 0.';

  @override
  String fullTalanganSubtitle(String wallet, String contacts) {
    return '$wallet • Full Advance • $contacts';
  }

  @override
  String get replaceReceiptPhotoTitle => 'Replace Receipt Photo';

  @override
  String get replaceReceiptPhotoSubtitle =>
      'Choose whether to replace only the photo attachment without changing fields, or re-scan to update transaction details.';

  @override
  String get replacePhotoOnlyBtn => 'Replace Photo Only';

  @override
  String get replacePhotoAndScanBtn => 'Scan & Update';

  @override
  String get lockedTransactionBannerTitle => 'Record Locked (Has Installments)';

  @override
  String get lockedTransactionBannerSubtitle =>
      'This record cannot be edited or deleted because it already has installment payments in the Debt Book. Cancel the payment first to edit it.';

  @override
  String get openInDebtBookBtn => 'Open in Debt Book';

  @override
  String deleteContactHasHistorySubtitle(String name) {
    return 'Contact $name is settled, but still has historical debt records and cannot be deleted to preserve ledger accuracy.';
  }

  @override
  String get autoLockGraceTitle => 'Auto-Lock Delay';

  @override
  String get autoLockGraceImmediate => 'Immediately';

  @override
  String autoLockGraceSeconds(int seconds) {
    return '$seconds seconds';
  }

  @override
  String autoLockGraceMinutes(int minutes) {
    return '$minutes minutes';
  }

  @override
  String get aiDeleteKeyConfirmSubtitle =>
      'Your Gemini API key will be removed from secure device storage and smart AI mode will be disabled.';

  @override
  String splitEditingContextBanner(String name, String myShare) {
    return 'Editing share: $name • Your share: $myShare';
  }

  @override
  String get mutationBadgeLabel => 'Mutation';

  @override
  String get searchTransactionsTooltip => 'Search transactions';

  @override
  String get searchTransactionsHint =>
      'Search notes, friends, categories, amount...';

  @override
  String get searchFilterSplit => 'Split';

  @override
  String searchResultsCount(int count) {
    return '$count results found';
  }

  @override
  String get searchEmptyTitle => 'No Matching Records';

  @override
  String get searchEmptySubtitle =>
      'Try another keyword or adjust the selected filters.';

  @override
  String get reportCashflowTitle => 'Cashflow Summary';

  @override
  String savingsRateBadge(String percent) {
    return 'Saved $percent%';
  }

  @override
  String get chartModeExpenseVsReceivable => 'Expense vs Receivable';

  @override
  String get chartModeIncomeVsExpense => 'Income vs Expense';

  @override
  String categoryTrxCountLabel(int count) {
    return '$count records';
  }

  @override
  String get viewCategoryTransactionsTooltip => 'View category records';

  @override
  String get selectPeriodTitle => 'Select Month & Year';

  @override
  String get currentMonthQuickBtn => 'This Month';

  @override
  String get manageWalletsShortBtn => 'Manage';

  @override
  String get balanceExplainerTitle => 'How Balance Indicators Work';

  @override
  String get balanceExplainerSubtitle =>
      'Safe to Spend equals total across all wallets minus debts you owe. Net Worth adds active receivables owed by friends.';

  @override
  String get searchContactsHint => 'Search friend name or number...';

  @override
  String get sortContactsTooltip => 'Sort contacts';

  @override
  String get sortByBalanceLabel => 'Largest Balance';

  @override
  String get sortByDueDateLabel => 'Earliest Due Date';

  @override
  String get sortByNameLabel => 'Name (A–Z)';

  @override
  String get editDueDateTooltip => 'Edit due date';

  @override
  String get dueDateUpdatedMsg => 'Due date updated.';

  @override
  String get copySummaryTextBtn => 'Copy Text';

  @override
  String get sendWhatsAppBtn => 'WhatsApp';

  @override
  String get invoiceTextCopiedMsg => 'Invoice summary copied to clipboard.';

  @override
  String get whatsappLaunchFailedMsg =>
      'Could not open WhatsApp on this device.';

  @override
  String morePaymentsCountLabel(int count) {
    return '+$count more payments';
  }

  @override
  String get recordDebtForContactBtn => 'Record Lend / Borrow';

  @override
  String get dailyReminderToggleTitle => 'Daily Logging Reminder';

  @override
  String get dailyReminderToggleSubtitle =>
      'Daily notification to remind you to log expenses and shared bills.';

  @override
  String get dailyReminderTimeTitle => 'Daily Reminder Time';

  @override
  String dailyReminderScheduledMsg(String time) {
    return 'Daily reminder active every day at $time.';
  }

  @override
  String get transferAdminFeeLabel => 'Admin Fee';

  @override
  String get transferAdminFeeNone => 'Free';

  @override
  String get transferAdminFeeNote => 'Transfer Admin Fee';

  @override
  String get walletReconcileToggleTitle =>
      'Record difference as balance adjustment transaction';

  @override
  String walletReconcileNote(String wallet) {
    return 'Balance Adjustment ($wallet)';
  }

  @override
  String get monthlyBudgetTitle => 'Monthly Budgets';

  @override
  String get manageBudgetsBtn => 'Manage';

  @override
  String get monthlyBudgetEmptyHint =>
      'No category budgets set yet. Tap Manage to track monthly spending limits.';

  @override
  String get budgetMonthlyLimitLabel => 'MONTHLY LIMIT';

  @override
  String get budgetSavedMsg => 'Category budget saved.';

  @override
  String get recurringTitle => 'Recurring Bills & Income';

  @override
  String get recurringSubtitle =>
      'Manage rent, Wi-Fi, salary, or fixed monthly bills';

  @override
  String get recurringNameHint => 'Example: Home Wi-Fi, Rent, Monthly Salary';

  @override
  String get recurringDayLabel => 'Day/Mo';

  @override
  String recurringEveryDayLabel(int day) {
    return 'Every day $day';
  }

  @override
  String get recurringEmptyTitle => 'No Recurring Schedules';

  @override
  String get recurringEmptySubtitle =>
      'Add fixed monthly bills or income to record them in 1 tap.';

  @override
  String recurringDueSingleTitle(String title) {
    return 'Due Recurring: $title';
  }

  @override
  String recurringDueMultiTitle(String title, int extra) {
    return 'Due Recurring: $title (+$extra more)';
  }

  @override
  String get recurringRecordNowBtn => 'Record';

  @override
  String get dailyReminderMiddayTitle => 'Midday Reminder';

  @override
  String get dailyReminderEveningTitle => 'Evening Reminder';

  @override
  String dailyReminderSlotScheduledMsg(String slot, String time) {
    return '$slot reminder active every day at $time.';
  }

  @override
  String get dailyReminderEnabledMsg => 'Daily logging reminders enabled.';

  @override
  String get splitReceivableRowCategory => 'Shared Advance';

  @override
  String splitReceivableRowNote(String note) {
    return 'Advance: $note';
  }

  @override
  String splitReceivableRowSubtitle(String wallet, String contact) {
    return '$wallet • $contact • Debt Book (Non-Expense)';
  }

  @override
  String splitExpenseShareSubtitle(String wallet, String total) {
    return '$wallet • Your share (Cash Out: $total)';
  }

  @override
  String get exportStatementBtn => 'Export Monthly e-Statement';

  @override
  String get exportStatementSubtitle =>
      'Generate monthly PDF statement or CSV by period & wallet';

  @override
  String get exportStatementShortBtn => 'e-Statement';

  @override
  String get statementSheetTitle => 'Export Monthly e-Statement';

  @override
  String get statementSheetSubtitle =>
      'Select month, wallet, and document format to share or save.';

  @override
  String get statementPeriodLabel => 'Statement Period';

  @override
  String get statementWalletLabel => 'Wallet';

  @override
  String get statementFormatPdfTitle => 'PDF e-Statement (Bank Style)';

  @override
  String get statementFormatPdfSubtitle =>
      'Balance summary, cashflow, category breakdown & print-ready ledger.';

  @override
  String get statementFormatCsvTitle => 'Monthly CSV (Excel / Sheets)';

  @override
  String get statementFormatCsvSubtitle =>
      'Transaction table for the selected period ready for spreadsheets.';

  @override
  String get statementExportActionBtn => 'Generate & Share';

  @override
  String get statementGeneratedMsg => 'e-Statement generated successfully.';

  @override
  String get statementEmptyNotice =>
      'No transactions found for this period & wallet. You can still export an empty summary.';

  @override
  String get saveToDeviceBtn => 'Save to Device';

  @override
  String get shareFileBtn => 'Share';

  @override
  String get exportDestinationTitle => 'Choose Export Destination';

  @override
  String get saveToDeviceSubtitle =>
      'Save file directly to your device storage';

  @override
  String get shareFileSubtitle =>
      'Send via WhatsApp, Email, Google Drive, or other apps';

  @override
  String get fileSavedToDeviceMsg => 'File saved to device.';

  @override
  String get saveInvoiceImageBtn => 'Save Image';

  @override
  String get statementSavedMsg => 'e-Statement saved to device.';

  @override
  String get statementLoadingPreview => 'Loading transaction summary...';

  @override
  String get rescanReceiptBtn => 'Scan Again';

  @override
  String get aiKeyStatusSavedBadge => 'Saved';

  @override
  String get aiKeyStatusMissingBadge => 'Not Set';

  @override
  String get aiKeySavedBannerTitle => 'API Key Saved';

  @override
  String aiKeySavedBannerSubtitle(String maskedKey) {
    return 'Saved key ($maskedKey). Leave the field below empty to keep it when changing models or re-testing.';
  }

  @override
  String get aiKeyMissingBannerTitle => 'No API Key Added';

  @override
  String get aiKeyMissingBannerSubtitle =>
      'Paste your Gemini API Key below to enable AI analysis for Receipt Scan & Voice Input.';

  @override
  String get aiApiKeyReplaceLabel => 'Replace Gemini API Key (Optional)';

  @override
  String get statementTypeLabel => 'Period Type';

  @override
  String get statementTypeMonthly => 'Monthly';

  @override
  String get statementTypeAnnual => 'Annual';

  @override
  String get statementTypeCustom => 'Custom';

  @override
  String get statementSheetTitleGeneral => 'Export e-Statement';

  @override
  String get statementSheetSubtitleGeneral =>
      'Choose period type (Monthly, Annual, or Custom), wallet, and PDF/CSV format.';

  @override
  String get statementYearLabel => 'Year';

  @override
  String get statementDateRangeLabel => 'Date Range';

  @override
  String get statementPickDateRangeHint => 'Tap to select start & end dates';

  @override
  String get statementFormatCsvTitleGeneral =>
      'e-Statement CSV (Excel / Sheets)';

  @override
  String get statementSaveCancelledMsg => 'File save was cancelled.';

  @override
  String get backupSubmenuTitle => 'Backup & Restore Data';

  @override
  String get backupSubmenuSubtitle =>
      'Full backup (.ZIP), advanced formats (.JSON / .DB), & restore data';

  @override
  String get backupRecommendedBadge => 'Recommended';

  @override
  String get backupAdvancedFormatsTitle => 'ADVANCED BACKUP FORMATS';

  @override
  String get backupJsonSubtitle =>
      'Lightweight text data without receipt photos, safe across app versions';

  @override
  String get backupDbSubtitle =>
      'Raw SQLite database copy without receipt photos (for technical use)';

  @override
  String get backupRestoreSectionTitle => 'RESTORE DATA';

  @override
  String get backupRestoreSubtitle =>
      'Supports .ZIP, .JSON, and .DB backup files';

  @override
  String get exportSubmenuTitle => 'Export Reports & e-Statement';

  @override
  String get exportSubmenuSubtitle =>
      'Monthly, Annual, Custom Range e-Statements (PDF/CSV), & all-time CSV';

  @override
  String get exportStatementAnnualTitle => 'Annual e-Statement (PDF / CSV)';

  @override
  String get exportStatementAnnualSubtitle =>
      '12-month recap, yearly category breakdown, & full ledger';

  @override
  String get exportStatementCustomTitle =>
      'Custom Range e-Statement (PDF / CSV)';

  @override
  String get exportStatementCustomSubtitle =>
      'Pick any start & end dates (quarterly, trips, or projects)';

  @override
  String get exportAllCsvTitle => 'Export All Transactions (.CSV)';

  @override
  String get exportAllCsvSubtitle =>
      'Complete all-time transaction history across all wallets (unfiltered)';

  @override
  String get helpAndFeedbackSectionTitle => 'HELP & FEEDBACK';

  @override
  String get helpCenterTitle => 'Help Center & Guide';

  @override
  String get helpCenterSubtitle =>
      'Quick feature guides, KasKita financial terms, & FAQ';

  @override
  String get helpQuickStartSection => 'QUICK FEATURE GUIDES';

  @override
  String get helpGlossarySection => 'KEY TERMS IN KASKITA';

  @override
  String get helpFaqSection => 'FREQUENTLY ASKED QUESTIONS';

  @override
  String get helpGuideRecordTitle => '1. Log Transactions (< 5 Seconds)';

  @override
  String get helpGuideRecordBody =>
      'Tap the + button below to record Expenses, Income, Receivables, Debts, or Transfers. You can also use the built-in calculator, Voice Input, or Receipt Scan.';

  @override
  String get helpGuideSplitTitle => '2. Shared Advance / Split Bill';

  @override
  String get helpGuideSplitBody =>
      'In Expense mode, enable \'Advance for Friend\'. The full amount leaves your wallet, while expense reports only count your own share and your friend\'s portion goes straight to the Debt Book.';

  @override
  String get helpGuideDebtTitle =>
      '3. Debt Book, FIFO Installments & Auto-Netting';

  @override
  String get helpGuideDebtBody =>
      'When a friend pays in installments, KasKita automatically settles the oldest record first (FIFO). If you and a friend owe each other, use Auto-Netting to offset both balances automatically.';

  @override
  String get helpGuideBudgetTitle =>
      '4. Budgets, Recurring Bills & e-Statements';

  @override
  String get helpGuideBudgetBody =>
      'Set monthly spending budgets per category in Reports, schedule routine bills in Recurring Transactions, and export Monthly, Annual, or Custom e-Statements in PDF or CSV.';

  @override
  String get helpGuideBackupTitle => '5. Offline Backups & PIN Security';

  @override
  String get helpGuideBackupBody =>
      'All data stays 100% local on your device. Create a Full Backup (.ZIP) regularly in Settings to keep your ledger and receipt photos safe when switching phones.';

  @override
  String get helpGlossarySafeFundsTitle => 'Safe-to-Spend Funds';

  @override
  String get helpGlossarySafeFundsBody =>
      'Total wallet balance minus total payables you owe others. This is the money you can safely spend.';

  @override
  String get helpGlossaryNetWorthTitle => 'Net Worth';

  @override
  String get helpGlossaryNetWorthBody =>
      'Total wallet balance + receivables (money owed to you) - payables (money you owe).';

  @override
  String get helpGlossaryPureExpenseTitle => 'Pure Consumption vs Cashflow';

  @override
  String get helpGlossaryPureExpenseBody =>
      'Lending money or paying for a friend reduces wallet cashflow, but is excluded from Pure Consumption so your spending reports stay accurate.';

  @override
  String get helpFaqOfflineQ => 'Is my financial data sent to any server?';

  @override
  String get helpFaqOfflineA =>
      'No. KasKita is 100% offline-first and stores everything in local SQLite on your device. Internet is only used when checking OTA updates or optionally using Gemini AI (BYOK).';

  @override
  String get helpFaqBackupFormatQ =>
      'What is the difference between .ZIP, .JSON, and .DB backups?';

  @override
  String get helpFaqBackupFormatA =>
      '.ZIP is the most complete format (all data + receipt photos). .JSON contains text data only without photos, while .DB is a raw SQLite file copy for technical use.';

  @override
  String get helpFaqStatementQ =>
      'Where are exported e-Statement / Backup files saved?';

  @override
  String get helpFaqStatementA =>
      'Choosing \'Save to Device\' lets you pick any destination folder (such as Downloads or Documents) via the system file picker. Use \'Share\' to send directly via WhatsApp, Email, or Drive.';

  @override
  String get feedbackMenuTitle => 'Send Feedback & Bug Report';

  @override
  String get feedbackMenuSubtitle =>
      'Share feature ideas, report issues, or send suggestions to the developer';

  @override
  String get feedbackSheetTitle => 'Send Feedback';

  @override
  String get feedbackSheetSubtitle =>
      'Your feedback helps improve KasKita. Choose your preferred channel:';

  @override
  String get feedbackGithubTitle => 'Report on GitHub Issues';

  @override
  String get feedbackGithubSubtitle =>
      'Best for bug reports, feature requests, & tracking progress';

  @override
  String get feedbackEmailTitle => 'Send via Email';

  @override
  String get feedbackEmailSubtitle =>
      'Open your email app with app version info pre-filled';

  @override
  String get feedbackCopyInfoBtn => 'Copy App Version Info';

  @override
  String get feedbackInfoCopiedMsg => 'App version info copied.';

  @override
  String get welcomeTourBadge => 'WELCOME TO KASKITA';

  @override
  String get welcomeTourSlide1Title =>
      'Fast Logging, Clear Cashflow vs Spending';

  @override
  String get welcomeTourSlide1Body =>
      'Tap the + button to log expenses, income, or transfers in under 5 seconds. Lending money to friends will never clutter your personal spending reports.';

  @override
  String get welcomeTourSlide2Title => 'Smart Debt Book & Shared Advances';

  @override
  String get welcomeTourSlide2Body =>
      'Turn on \'Advance for Friend\' when splitting meals. Installments automatically settle the oldest debt first (FIFO), and Auto-Netting offsets mutual balances instantly.';

  @override
  String get welcomeTourSlide3Title =>
      '100% Offline, Private & Under Your Control';

  @override
  String get welcomeTourSlide3Body =>
      'Your ledger stays locally on your device with zero external servers. Protect it with PIN/Biometrics, create Full Backups (.ZIP), and export PDF/CSV e-Statements anytime.';

  @override
  String get welcomeTourNextBtn => 'Next';

  @override
  String get welcomeTourStartBtn => 'Set Up Balance';

  @override
  String get welcomeTourDoneBtn => 'Done';

  @override
  String get helpReplayTourTitle => 'Replay Quick Welcome Tour';

  @override
  String get helpReplayTourSubtitle =>
      'Review the 3 key intro cards of KasKita';

  @override
  String whatsNewSheetTitle(String version) {
    return 'What\'s New in v$version';
  }

  @override
  String get whatsNewSheetSubtitle =>
      'Your app has been updated. Here\'s a quick summary of what changed:';

  @override
  String get whatsNewGotItBtn => 'Got It';

  @override
  String get whatsNewHistoryTitle => 'What\'s New (Release Notes)';

  @override
  String get whatsNewHistorySubtitle =>
      'View highlights & improvements in the installed version';

  @override
  String get whatsNewPreviousVersionsLabel => 'PREVIOUS VERSIONS';

  @override
  String get whatsNewOpenGuideBtn => 'Open Guide';

  @override
  String get otaMandatoryBadge => 'Required Update';

  @override
  String otaMandatoryTitle(String version) {
    return 'Required Update (v$version)';
  }

  @override
  String get otaMandatoryNotice =>
      'This release includes essential updates. Please update the app to continue.';

  @override
  String get otaIgnoreVersionBtn => 'Ignore';

  @override
  String get editCategoryTitle => 'Edit Category';

  @override
  String get addCategorySheetTitle => 'Add Category';

  @override
  String get categoryNameLabel => 'Category Name';

  @override
  String get categoryIconLabel => 'Choose Icon';

  @override
  String get categoryColorLabel => 'Choose Color';

  @override
  String get categorySavedMsg => 'Category saved.';

  @override
  String get categoryReorderHint =>
      'Drag the handle on the right to reorder categories.';

  @override
  String get reorderHandleTooltip => 'Drag to reorder';

  @override
  String get walletExcludeFromTotalTitle => 'Exclude from Main Balance';

  @override
  String get walletExcludeFromTotalSubtitle =>
      'This wallet\'s balance is excluded from total balance, Safe-to-Spend, and Net Worth.';

  @override
  String get walletExcludedBadge => 'Excluded';

  @override
  String archivedWalletsSectionTitle(int count) {
    return 'Archived Wallets ($count)';
  }

  @override
  String get restoreWalletBtn => 'Restore';

  @override
  String get walletRestoredMsg => 'Wallet restored.';

  @override
  String get walletGroupSubtotalLabel => 'Subtotal';

  @override
  String get templatesSheetTitle => 'Favorite Templates';

  @override
  String get templatesTooltip => 'Favorite Transaction Templates';

  @override
  String get saveAsTemplateBtn => 'Save Current Entry as Template';

  @override
  String get saveAsTemplateDialogTitle => 'Save Favorite Template';

  @override
  String get templateTitleHint => 'e.g., Morning Coffee, Parking, Salary...';

  @override
  String get templateSavedMsg => 'Template saved.';

  @override
  String get templateAppliedMsg => 'Template applied to form.';

  @override
  String get templateDeletedMsg => 'Template deleted.';

  @override
  String get emptyTemplatesTitle => 'No Favorite Templates Yet';

  @override
  String get emptyTemplatesSubtitle =>
      'Save frequent transactions to record them again in 1 tap.';

  @override
  String get saveAndContinueBtn => 'Save+';

  @override
  String get saveAndContinueTooltip => 'Save & record another transaction';

  @override
  String get savedReadyForNextMsg => 'Saved! Ready for the next entry.';

  @override
  String get makeRecurringLabel => 'Monthly Repeat';

  @override
  String makeRecurringSubtitle(int day) {
    return 'Auto-schedule recurring reminder on day $day each month';
  }

  @override
  String get makeRecurringTooltip =>
      'Make this a monthly recurring transaction';

  @override
  String get recurringAddedWithTrxMsg =>
      'Transaction & monthly recurring rule saved.';

  @override
  String get defaultHomeTabSettingTitle => 'Default Home View';

  @override
  String get calendarStartDaySettingTitle => 'Calendar Start Day';

  @override
  String get startDayMonday => 'Monday';

  @override
  String get startDaySunday => 'Sunday';

  @override
  String get monthlyStartDaySettingTitle => 'Monthly Cycle Start Day (Payday)';

  @override
  String monthlyStartDayValue(int day) {
    return 'Day $day';
  }

  @override
  String get monthlyStartDayPickerSubtitle =>
      'Choose your monthly ledger cycle start day (1–28). Day 1 uses standard calendar months.';

  @override
  String cycleRangeHint(String range) {
    return 'Cycle: $range';
  }

  @override
  String get tagManagementTitle => 'Manage Tags (#tag)';

  @override
  String tagManagementSubtitle(int count) {
    return '$count saved tags';
  }

  @override
  String get addTagHint => 'Tag name (e.g. vacation, office)...';

  @override
  String get addTagBtn => 'Add Tag';

  @override
  String get tagsFieldLabel => 'Tags';

  @override
  String get addTagChipLabel => '+ Tag';

  @override
  String get emptyTagsTitle => 'No Tags Yet';

  @override
  String get emptyTagsSubtitle =>
      'Use tags (#vacation, #office, #project) to group records across categories.';

  @override
  String get allTagsFilterChip => 'All Tags';

  @override
  String get tagDeletedMsg => 'Tag deleted.';

  @override
  String momExpenseIncrease(String percent) {
    return '+$percent% vs last month';
  }

  @override
  String momExpenseDecrease(String percent) {
    return '-$percent% lower vs last month';
  }

  @override
  String get momExpenseSame => 'Same as last month';

  @override
  String get expenseByWalletTypeTitle => 'Spending by Wallet Type';

  @override
  String get importDataMenuTitle => 'Import Data (CSV / Excel)';

  @override
  String get importDataMenuSubtitle =>
      'Migrate records from Money Manager (.xlsx/.xls/.csv) or KasKita CSV';

  @override
  String get importSheetTitle => 'Import Transaction Data';

  @override
  String get importSheetSubtitle =>
      'Pick a .csv, .xlsx, or .xls export file from Money Manager or KasKita to preview before importing.';

  @override
  String get importPickFileBtn => 'Pick CSV / Excel File';

  @override
  String get importDetectedFormatLabel => 'Detected Format';

  @override
  String get importValidRowsLabel => 'Ready to Import';

  @override
  String get importSkippedRowsLabel => 'Skipped';

  @override
  String importNewWalletsLabel(String names) {
    return 'New wallets to create: $names';
  }

  @override
  String importNewCategoriesLabel(String names) {
    return 'New categories to create: $names';
  }

  @override
  String get importPreviewLabel => 'DATA PREVIEW';

  @override
  String importConfirmBtn(int count) {
    return 'Import $count Transactions';
  }

  @override
  String importSuccessMsg(int count) {
    return '$count transactions imported successfully.';
  }

  @override
  String get importNoValidRowsErr =>
      'No valid transaction rows were found in this file.';

  @override
  String get importUnsupportedFileErr =>
      'Unable to read file. Make sure it is a .csv, .xlsx, or Money Manager export.';

  @override
  String get helpSearchHint => 'Search guides, glossary, or FAQ...';

  @override
  String get helpSearchEmptyTitle => 'No Matching Topics';

  @override
  String get helpSearchEmptySubtitle =>
      'Try another keyword such as split, debt, backup, or e-Statement.';

  @override
  String get shareAppMenuTitle => 'Share KasKita App';

  @override
  String get shareAppMenuSubtitle => 'Recommend KasKita to friends or family';

  @override
  String shareAppMessage(String url) {
    return 'I track daily finances & personal debts with KasKita — 100% offline, ad-free, with shared bill splitting. Check it out: $url';
  }

  @override
  String get privacyPolicyMenuTitle => 'Privacy Policy';

  @override
  String get privacyPolicyMenuSubtitle =>
      '100% offline commitment with zero servers & tracking';

  @override
  String get privacyPolicyBody1 =>
      'KasKita is 100% offline-first. All transactions, wallet balances, contacts, debt records, budgets, and receipt photos are stored locally on your device (SQLite) and are never sent to our servers.';

  @override
  String get privacyPolicyBody2 =>
      'Internet is only used optionally when you: (1) check for app updates via GitHub Releases, or (2) enable the optional AI Assistant (Gemini BYOK) using your own personal API Key.';

  @override
  String get privacyPolicyBody3 =>
      'Your app lock PIN and Gemini API Key are stored encrypted using your device\'s secure storage (Android Keystore / iOS Keychain).';

  @override
  String get openSourceLicensesTitle => 'Open-Source Licenses';

  @override
  String get openSourceLicensesSubtitle =>
      'Third-party libraries used by KasKita';

  @override
  String get quickShortcutToggleTitle => 'Quick Notification Shortcut';

  @override
  String get quickShortcutToggleSubtitle =>
      'Show a silent shortcut in the notification shade to open the quick record form (+)';

  @override
  String get quickShortcutEnabledMsg => 'Quick notification shortcut enabled.';

  @override
  String get quickShortcutDisabledMsg =>
      'Quick notification shortcut disabled.';

  @override
  String get errOtaDownloadFailed =>
      'Failed to download the update file. Check your internet connection and try again.';

  @override
  String get errOtaInstallFailed =>
      'Could not launch the automatic installer. Tap \'Install Update\' to retry or download via browser.';

  @override
  String get otaDownloadAndInstallBtn => 'Download & Install';

  @override
  String get otaDownloadingTitle => 'Downloading update...';

  @override
  String get otaCancelDownloadBtn => 'Cancel';

  @override
  String get otaReadyToInstallTitle => 'Download Complete';

  @override
  String get otaReadyToInstallBody =>
      'The installer has been launched automatically. If the install prompt did not appear or was dismissed, tap \'Install Update\' below without re-downloading.';

  @override
  String get otaInstallNowBtn => 'Install Update';

  @override
  String get otaPermissionRequiredTitle => 'Install Permission Required';

  @override
  String get otaPermissionRequiredBody =>
      'Enable \'Allow from this source\' for KasKita in Android Settings, then return to the app to automatically resume installation.';

  @override
  String get otaOpenPermissionSettingsBtn => 'Open Permission Settings';

  @override
  String get otaRetryDownloadBtn => 'Try Again';

  @override
  String get otaDownloadViaBrowserBtn => 'Download via Browser';
}
