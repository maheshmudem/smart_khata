// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Khata';

  @override
  String get navHome => 'Home';

  @override
  String get navParties => 'Parties';

  @override
  String get navQuickAdd => 'Add';

  @override
  String get navReports => 'Reports';

  @override
  String get navMore => 'More';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionRetry => 'Try again';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionClose => 'Close';

  @override
  String get actionDiscard => 'Discard';

  @override
  String get actionKeepEditing => 'Keep editing';

  @override
  String get balanceCustomerOwes => 'Customer owes';

  @override
  String get balanceCustomerAdvance => 'Customer advance';

  @override
  String get balanceYouOweSupplier => 'You owe supplier';

  @override
  String get balanceSupplierAdvance => 'Supplier advance';

  @override
  String get balanceSettled => 'Nothing due';

  @override
  String get amountLabel => 'Amount';

  @override
  String amountSemantics(String label, String amount) {
    return '$label: $amount';
  }

  @override
  String get validationRequired => 'This is required.';

  @override
  String get validationAmountPositive => 'Enter an amount greater than zero.';

  @override
  String get validationAmountInvalid =>
      'Enter an amount in rupees, with paise if needed. Example: 150.50';

  @override
  String get validationAmountTooLarge => 'This amount is too large.';

  @override
  String get validationInvalidPhone => 'Enter a valid mobile number.';

  @override
  String get validationSplitMismatch =>
      'The payment split must add up to the amount received.';

  @override
  String get validationEndBeforeStart =>
      'The end date cannot be before the start date.';

  @override
  String get errorSaveFailed =>
      'This entry could not be saved. Your information is still here. Please try again.';

  @override
  String get errorLoadFailed =>
      'Your records could not be shown. Nothing was changed. Please try again.';

  @override
  String get errorStorageFull =>
      'This phone has no free storage. Nothing was saved. Free some space and try again.';

  @override
  String get errorAlreadySaved => 'This entry was already saved.';

  @override
  String get errorNotFound => 'This record is no longer available.';

  @override
  String get errorUnexpected =>
      'Something went wrong. Nothing was changed. Please try again.';

  @override
  String get errorSectionUnavailable =>
      'This part of the screen could not be shown.';

  @override
  String get errorStartupTitle => 'Smart Khata could not open your records';

  @override
  String get errorStartupBody =>
      'Your records have not been changed. Close the app and open it again. Do not uninstall the app: uninstalling removes records that are not backed up.';

  @override
  String get discardTitle => 'Discard what you entered?';

  @override
  String get discardBody => 'It has not been saved.';

  @override
  String get loadingLabel => 'Loading';

  @override
  String get offlineReady => 'Works without internet';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTelugu => 'తెలుగు';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get quickAddTitle => 'Add entry';

  @override
  String get quickAddGiveCredit => 'Give customer credit';

  @override
  String get quickAddGiveCreditHint =>
      'A customer takes goods and will pay later';

  @override
  String get quickAddReceivePayment => 'Receive customer payment';

  @override
  String get quickAddReceivePaymentHint => 'A customer pays you';

  @override
  String get quickAddSupplierPurchase => 'Add supplier purchase';

  @override
  String get quickAddSupplierPurchaseHint =>
      'You take goods from a supplier and will pay later';

  @override
  String get quickAddPaySupplier => 'Pay supplier';

  @override
  String get quickAddPaySupplierHint => 'You pay a supplier';

  @override
  String get quickAddExpense => 'Add shop expense';

  @override
  String get quickAddExpenseHint =>
      'Rent, electricity, transport and other costs';

  @override
  String get quickAddCashCount => 'Cash count / Daily close';

  @override
  String get quickAddCashCountHint => 'Count the cash drawer and close the day';

  @override
  String get featureNotReadyTitle => 'Not available in this build';

  @override
  String get featureNotReadyBody => 'This screen is added in a later build.';

  @override
  String get badgeComingSoon => 'Coming soon';

  @override
  String get comingSoonMessage =>
      'This arrives in the next update. Nothing was recorded.';

  @override
  String get actionClearSearch => 'Clear search';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionSaveAnyway => 'Save anyway';

  @override
  String get actionOpenDashboard => 'Open dashboard';

  @override
  String get tooltipMoreActions => 'More actions';

  @override
  String get errorPartyArchived =>
      'This party is archived. Reactivate it to add entries.';

  @override
  String get errorOpeningBalanceExists =>
      'An opening balance is already recorded for this account.';

  @override
  String onboardingStep(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get languageSubtitle => 'You can change this later from More.';

  @override
  String get shopSetupTitle => 'Set up your shop';

  @override
  String get shopSetupSubtitle =>
      'Only the shop name is needed. You can add the rest later.';

  @override
  String get shopContactSection => 'Contact details (optional)';

  @override
  String get shopNameLabel => 'Shop name';

  @override
  String get ownerNameLabel => 'Owner name';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get addressLabel => 'Address';

  @override
  String get localityLabel => 'Area / locality';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get currencyValue => 'Indian Rupee (₹)';

  @override
  String get openingCashLabel => 'Cash in drawer now';

  @override
  String get openingCashHelper =>
      'Optional. The starting cash for your cash book.';

  @override
  String get setupCompleteTitle => 'Your shop is ready';

  @override
  String get setupCompleteStorage =>
      'Your records are stored only on this phone and are not copied anywhere else.';

  @override
  String get setupCompleteBackup =>
      'Backup to a file arrives in a later update. Until then, records cannot be recovered if this phone is lost or reset.';

  @override
  String get setupCompleteOffline => 'Everything works without internet.';

  @override
  String get homeWelcome => 'Welcome';

  @override
  String get homeCustomersOweYou => 'Customers owe you';

  @override
  String get homeYouOweSuppliers => 'You owe suppliers';

  @override
  String homeAdvanceNote(String amount) {
    return 'Advance $amount';
  }

  @override
  String get roleCustomers => 'Customers';

  @override
  String get roleSuppliers => 'Suppliers';

  @override
  String get roleCustomer => 'Customer';

  @override
  String get roleSupplier => 'Supplier';

  @override
  String get statAdvance => 'Advance';

  @override
  String get statWithDues => 'With dues';

  @override
  String get homeToday => 'Today';

  @override
  String get todayCredit => 'Credit given';

  @override
  String get todayCollected => 'Collected';

  @override
  String get todayExpenses => 'Expenses';

  @override
  String get homeQuickActions => 'Quick actions';

  @override
  String get homeRecentActivity => 'Recent activity';

  @override
  String get homeNoActivity =>
      'No entries yet. Opening balances appear here now; credit and payments arrive in the next update.';

  @override
  String get homeEmptyTitle => 'Add your first customer';

  @override
  String get homeEmptyBody =>
      'Add the people who buy on credit and the suppliers you buy from. Their balances appear here.';

  @override
  String get backupWarningTitle => 'No exported backup yet';

  @override
  String get backupWarningBody =>
      'Records are stored only on this phone. Backup to a file arrives in a later update.';

  @override
  String get actionAddCustomer => 'Add customer';

  @override
  String get actionAddSupplier => 'Add supplier';

  @override
  String get actionGiveCredit => 'Give credit';

  @override
  String get actionReceivePayment => 'Receive payment';

  @override
  String get actionAddPurchase => 'Add purchase';

  @override
  String get actionPaySupplier => 'Pay supplier';

  @override
  String get txnOpeningBalance => 'Opening balance';

  @override
  String get txnCustomerCredit => 'Credit given';

  @override
  String get txnCustomerPayment => 'Payment received';

  @override
  String get txnSupplierPurchase => 'Purchase';

  @override
  String get txnSupplierPayment => 'Payment made';

  @override
  String get txnOther => 'Entry';

  @override
  String get partiesSearchHint => 'Search name or phone';

  @override
  String get filterAll => 'All';

  @override
  String get filterHasDues => 'Has dues';

  @override
  String get filterAdvance => 'Advance';

  @override
  String get filterArchived => 'Archived';

  @override
  String get partiesEmptyCustomers => 'No customers yet';

  @override
  String get partiesEmptySuppliers => 'No suppliers yet';

  @override
  String get partiesEmptyBody => 'Add one to start keeping their account.';

  @override
  String partiesNoMatch(String query) {
    return 'No party matches “$query”';
  }

  @override
  String get partiesNoFilterMatch => 'No parties in this filter.';

  @override
  String get actionLoadMore => 'Show more';

  @override
  String get partyArchivedTag => 'Archived';

  @override
  String get partyBothRoles => 'Customer and supplier';

  @override
  String get partyFormAddTitle => 'Add party';

  @override
  String get partyFormEditTitle => 'Edit party';

  @override
  String get partyNameLabel => 'Name';

  @override
  String get partyRolesLabel => 'This party is a';

  @override
  String get partyRolesRequired => 'Choose customer, supplier or both.';

  @override
  String get partyRoleLocked =>
      'A role that already has an account cannot be removed.';

  @override
  String get partyAltPhoneLabel => 'Other phone';

  @override
  String get partyNotesLabel => 'Notes';

  @override
  String get partyCreditLimitLabel => 'Credit limit';

  @override
  String get partyCreditLimitHelper => 'Optional. For your reference.';

  @override
  String get partyOpeningHint =>
      'Add an opening balance from the party page after saving.';

  @override
  String get partySaved => 'Party saved';

  @override
  String get duplicatePhoneTitle => 'This number is already saved';

  @override
  String duplicatePhoneBody(String names) {
    return '$names already use this number. Save a separate party anyway?';
  }

  @override
  String get partyContactSection => 'Contact';

  @override
  String partyCreditLimitValue(String amount) {
    return 'Credit limit $amount';
  }

  @override
  String get partyComingSoonEntries =>
      'Credit, payments and purchases arrive in the next update.';

  @override
  String get partyNoContact => 'No contact details saved.';

  @override
  String get archivedBanner =>
      'This party is archived. Its history and balance are kept.';

  @override
  String get actionArchive => 'Archive party';

  @override
  String get actionReactivate => 'Reactivate party';

  @override
  String get archiveTitle => 'Archive this party?';

  @override
  String get archiveBody =>
      'Their history and balance stay as they are. New entries are blocked until you reactivate them.';

  @override
  String get openingBalanceAction => 'Add opening balance';

  @override
  String get openingBalanceTitle => 'Opening balance';

  @override
  String get openingBalanceIntro =>
      'The balance before you started using Smart Khata. It is recorded once and moves no cash.';

  @override
  String get openingBalanceRecorded => 'Opening balance recorded';

  @override
  String get openingBalanceSaved => 'Opening balance saved';

  @override
  String get openingCustomerOwes => 'Customer owes you';

  @override
  String get openingCustomerAdvance => 'You hold the customer\'s advance';

  @override
  String get openingSupplierOwed => 'You owe the supplier';

  @override
  String get openingSupplierAdvance => 'The supplier holds your advance';

  @override
  String get reviewTitle => 'Review';

  @override
  String get reviewCurrent => 'Current balance';

  @override
  String get reviewAfter => 'Balance after saving';

  @override
  String get moreSectionShop => 'Shop';

  @override
  String get moreSectionApp => 'App';

  @override
  String get moreSectionDanger => 'Danger zone';

  @override
  String get shopProfileTitle => 'Shop profile';

  @override
  String get shopProfileSaved => 'Shop details saved';

  @override
  String get resetTitle => 'Reset app data';

  @override
  String get resetSubtitle => 'Erase everything on this phone and start over';

  @override
  String get resetStep1Title => 'Erase all records?';

  @override
  String get resetStep1Body =>
      'Every customer, supplier, balance and setting on this phone will be permanently deleted. There is no backup yet, so this cannot be undone.';

  @override
  String get resetStep2Title => 'Type the shop name to confirm';

  @override
  String resetStep2Body(String shopName) {
    return 'Type $shopName below to erase everything.';
  }

  @override
  String get actionEraseEverything => 'Erase everything';

  @override
  String get resetInProgress => 'Erasing records…';

  @override
  String get reportsComingTitle => 'Reports are on the way';

  @override
  String get reportsComingBody =>
      'Outstanding, aging and statements arrive after credit and payments.';

  @override
  String get quickAddSectionPeople => 'People';

  @override
  String get quickAddSectionEntries => 'Entries';

  @override
  String get quickAddAddCustomerHint => 'Someone who buys from you';

  @override
  String get quickAddAddSupplierHint => 'Someone you buy from';

  @override
  String get entryChooseCustomer => 'Choose a customer';

  @override
  String get entryChooseSupplier => 'Choose a supplier';

  @override
  String get entryPartyRequired => 'Choose who this entry is for.';

  @override
  String get entryChangeParty => 'Change';

  @override
  String get entryNoMatch => 'No one matches. Add them as new.';

  @override
  String get entryMethodLabel => 'Paid by';

  @override
  String get methodCash => 'Cash';

  @override
  String get methodUpi => 'UPI';

  @override
  String get methodBankTransfer => 'Bank transfer';

  @override
  String get entryDueDate => 'Due date';

  @override
  String get entryAddDueDate => 'Add a due date (optional)';

  @override
  String get entryRemoveDueDate => 'Remove due date';

  @override
  String get entryNoteLabel => 'Note (optional)';

  @override
  String get entryNoteHint => 'e.g. rice, oil, monthly groceries';

  @override
  String get reviewThisEntry => 'This entry';

  @override
  String entryExcessAdvance(String amount) {
    return 'This is more than is due. The extra $amount will be kept as an advance.';
  }

  @override
  String entrySaved(String balance) {
    return 'Saved. $balance';
  }

  @override
  String get ledgerTitle => 'Entries';

  @override
  String get ledgerEmpty =>
      'No entries yet. Give credit or record a payment to start.';

  @override
  String ledgerDue(String date) {
    return 'Due $date';
  }

  @override
  String ledgerBalanceAfter(String amount) {
    return 'Balance $amount';
  }

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get homeCashInDrawer => 'Cash in drawer';

  @override
  String get homeBankAndUpi => 'Bank and UPI';

  @override
  String homeAccountsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
    );
    return '$_temp0';
  }

  @override
  String get homeSeeAll => 'View parties';

  @override
  String get sortLabel => 'Sort';

  @override
  String get sortAuto => 'Default';

  @override
  String get sortHighestDue => 'Highest due first';

  @override
  String get sortNameAZ => 'Name (A to Z)';

  @override
  String get sortRecent => 'Recently active';

  @override
  String get quickFullDue => 'Full due';

  @override
  String get dueTomorrow => 'Tomorrow';

  @override
  String dueInDays(int days) {
    return 'In $days days';
  }

  @override
  String get duePickDate => 'Pick date';

  @override
  String get creditLimitLabel => 'Credit limit';

  @override
  String creditLimitExceeded(String amount) {
    return 'Over limit by $amount';
  }

  @override
  String get phoneCopied => 'Phone number copied';

  @override
  String get actionCopyNumber => 'Copy number';

  @override
  String get moreSectionBooks => 'Shop books';

  @override
  String get navCashBook => 'Cash book';

  @override
  String get navCashBookSubtitle =>
      'Cash drawer, Bank and UPI inflows and outflows';

  @override
  String get actionDailyClose => 'Daily cash close';

  @override
  String get actionDailyCloseSubtitle =>
      'Count notes and coins against expected cash';

  @override
  String get actionAddExpense => 'Add expense';

  @override
  String get moreVaultTitle => 'Offline ledger vault';

  @override
  String get moreVaultSubtitle =>
      'Stored privately on this phone. Works without internet.';

  @override
  String get partiesSwipeHint => 'Swipe right for payment, left for credit';

  @override
  String partiesAccountSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '1 account',
    );
    return '$_temp0';
  }

  @override
  String get ledgerReversedBadge => 'Reversed';

  @override
  String get txnExpense => 'Shop expense';

  @override
  String get txnReversal => 'Reversal';

  @override
  String get txnCashAdjustment => 'Cash adjustment';

  @override
  String get txnBankAdjustment => 'Bank adjustment';

  @override
  String get txnDetailTitle => 'Entry details';

  @override
  String get txnEffectiveDate => 'Entry date';

  @override
  String get txnRecordedAt => 'Recorded at';

  @override
  String get txnAccount => 'Account';

  @override
  String get txnParty => 'Party';

  @override
  String get txnNote => 'Note';

  @override
  String get txnAllocations => 'Applied to open bills';

  @override
  String get txnReversedBanner =>
      'This entry was reversed. Its original record stays for your audit trail.';

  @override
  String get txnReversalNotice => 'This entry reverses an earlier transaction.';

  @override
  String get actionReverseEntry => 'Reverse this entry';

  @override
  String get reverseTitle => 'Reverse entry?';

  @override
  String get reverseSubtitle =>
      'Smart Khata never deletes posted records. Reversing adds an equal opposite entry and releases any linked bill allocations.';

  @override
  String get reverseReasonLabel => 'Reason for reversal';

  @override
  String get reverseReasonHint => 'e.g. Wrong amount entered';

  @override
  String get reversePresetWrongAmount => 'Wrong amount';

  @override
  String get reversePresetWrongParty => 'Wrong party';

  @override
  String get reversePresetDuplicate => 'Duplicate entry';

  @override
  String get reversePresetCancelled => 'Order cancelled';

  @override
  String get reverseConfirmAction => 'Confirm reversal';

  @override
  String get reverseSaved => 'Entry reversed. Balances updated.';

  @override
  String get errorAlreadyReversed => 'This entry has already been reversed.';

  @override
  String get errorCannotReverseReversal =>
      'A reversal entry cannot be reversed again.';

  @override
  String get errorReasonRequired => 'Please enter a reason to continue.';

  @override
  String get expenseFormTitle => 'Add shop expense';

  @override
  String get expenseCategoryLabel => 'Category';

  @override
  String get expenseCategoryRequired => 'Choose a category.';

  @override
  String get expenseAddCategory => 'New category';

  @override
  String get expenseNewCategoryTitle => 'Add expense category';

  @override
  String get expenseNewCategoryHint => 'e.g. Internet, Petrol, Cleaning';

  @override
  String get expensePayeeLabel => 'Paid to (optional)';

  @override
  String get expensePayeeHint => 'e.g. Landlord, Electricity board';

  @override
  String get expenseSaved => 'Expense saved.';

  @override
  String get cashBookTitle => 'Cash book';

  @override
  String get cashBookOpening => 'Opening balance';

  @override
  String get cashBookInflows => 'Money in';

  @override
  String get cashBookOutflows => 'Money out';

  @override
  String get cashBookEmpty => 'No cash or bank movements in this period.';

  @override
  String get cashBookPeriodToday => 'Today';

  @override
  String get cashBookPeriod7d => '7 days';

  @override
  String get cashBookPeriod30d => '30 days';

  @override
  String get cashBookPeriodAll => 'All time';

  @override
  String get actionCashAdjustment => 'Adjustment';

  @override
  String get cashAdjustmentTitle => 'Record cash adjustment';

  @override
  String get cashAdjustmentSubtitle =>
      'Adjust the account when cash was added or taken out outside normal bills or expenses. Reason is required.';

  @override
  String get cashAdjustmentDirectionLabel => 'Direction';

  @override
  String get cashAdjustmentInflow => 'Money added (in)';

  @override
  String get cashAdjustmentOutflow => 'Money taken out';

  @override
  String get cashAdjustmentReasonLabel => 'Reason';

  @override
  String get cashAdjustmentReasonHint =>
      'e.g. Owner capital added, drawer correction';

  @override
  String get cashAdjustmentSaved => 'Adjustment recorded.';

  @override
  String get dailyCloseTitle => 'Daily cash closing';

  @override
  String get dailyCloseExpected => 'Expected cash';

  @override
  String get dailyCloseCounted => 'Counted cash';

  @override
  String get dailyCloseVarianceMatched => 'Exact match';

  @override
  String get dailyCloseVarianceExcess => 'Excess';

  @override
  String get dailyCloseVarianceShort => 'Short';

  @override
  String get dailyCloseDenominationsHeading => 'Notes & coins';

  @override
  String get dailyCloseClear => 'Clear';

  @override
  String get dailyCloseNoteLabel => 'Closing note (optional)';

  @override
  String get dailyCloseNoteHint => 'e.g. Verified at 9 PM before closing';

  @override
  String get dailyCloseSaveAction => 'Save cash closing';

  @override
  String get dailyCloseSaved => 'Daily cash closing saved.';

  @override
  String get dailyCloseDisclaimer =>
      'Counting cash records a daily snapshot only. It does not change your cash book balance.';

  @override
  String get dailyCloseRecordAdjustment => 'Record cash adjustment';

  @override
  String dailyCloseRevision(int number) {
    return 'Rev #$number';
  }

  @override
  String get dailyCloseHistoryTitle => 'Recent closings';

  @override
  String get dailyCloseHistoryEmpty => 'No saved closings yet.';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get reportsTabOverview => 'Overview';

  @override
  String get reportsTabOutstanding => 'Outstanding';

  @override
  String get reportsTabAging => 'Aging';

  @override
  String get reportsTabExpenses => 'Expenses';

  @override
  String get reportsPeriodToday => 'Today';

  @override
  String get reportsPeriod7d => '7 days';

  @override
  String get reportsPeriod30d => '30 days';

  @override
  String get reportsPeriodThisMonth => 'This month';

  @override
  String get reportsPeriodAll => 'All time';

  @override
  String get reportsCustomersFlow => 'Customer credit & collections';

  @override
  String get reportsSuppliersFlow => 'Supplier purchases & payments';

  @override
  String get reportsCreditGiven => 'Credit given';

  @override
  String get reportsCollected => 'Collected';

  @override
  String get reportsPurchases => 'Purchases';

  @override
  String get reportsPaid => 'Paid';

  @override
  String get reportsShopExpenses => 'Shop expenses';

  @override
  String get reportsOutstandingNone => 'Everyone is settled right now.';

  @override
  String get reportsCustomerDuesHeading => 'Customers owe you';

  @override
  String get reportsCustomerAdvancesHeading => 'Customer advances';

  @override
  String get reportsSupplierDuesHeading => 'You owe suppliers';

  @override
  String get reportsSupplierAdvancesHeading => 'Supplier advances';

  @override
  String get reportsAgingBucket0To7 => '0–7 days';

  @override
  String get reportsAgingBucket8To15 => '8–15 days';

  @override
  String get reportsAgingBucket16To30 => '16–30 days';

  @override
  String get reportsAgingBucketOver30 => 'Over 30 days';

  @override
  String reportsAgingChargesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open bills',
      one: '1 open bill',
    );
    return '$_temp0';
  }

  @override
  String get reportsAgingSubtitle =>
      'Aged by bill due date (or entry date when no due date was set).';

  @override
  String get reportsAgingEmpty => 'No open unpaid bills.';

  @override
  String get reportsExpensesEmpty => 'No expenses recorded in this period.';

  @override
  String reportsExpenseEntriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0';
  }

  @override
  String get receiptStampPaid => 'PAID';

  @override
  String get receiptStampCredit => 'CREDIT BILL';

  @override
  String get receiptStampPurchase => 'PURCHASE';

  @override
  String get receiptStampExpense => 'EXPENSE';

  @override
  String get receiptStampReversed => 'REVERSED';

  @override
  String get receiptStampOpening => 'OPENING';

  @override
  String get receiptStampAdjusted => 'ADJUSTED';

  @override
  String get receiptStampTallied => 'TALLIED';

  @override
  String get receiptStampExcess => 'EXCESS';

  @override
  String get receiptStampShort => 'SHORT';

  @override
  String get receiptHeaderSlip => 'Digital bill slip';

  @override
  String receiptNumberLabel(String id) {
    return 'Slip #$id';
  }

  @override
  String get actionCopyReceipt => 'Copy bill slip';

  @override
  String get receiptCopied =>
      'Bill receipt copied — paste into WhatsApp or SMS.';

  @override
  String get actionCopyReminder => 'Copy reminder';

  @override
  String get reminderCopied =>
      'Payment reminder copied — paste into WhatsApp or SMS.';

  @override
  String reminderTemplate(String partyName, String shopName, String amount) {
    return 'Namaste $partyName, your balance at $shopName is $amount. Thank you!';
  }

  @override
  String get tooltipHideBalances => 'Hide balances';

  @override
  String get tooltipShowBalances => 'Show balances';

  @override
  String homeOverdueTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overdue bills',
      one: '1 overdue bill',
    );
    return '$_temp0';
  }

  @override
  String get homeOverdueAction => 'Review';

  @override
  String get calculatorTitle => 'Bill calculator';

  @override
  String get calculatorTooltip => 'Open bill calculator';

  @override
  String get calculatorIncludeBreakdown => 'Add item breakdown to note';

  @override
  String calculatorUseAmount(String amount) {
    return 'Use $amount';
  }

  @override
  String get calculatorEmptyHint => 'Tap numbers to total a bill';

  @override
  String get khataBookLabel => 'Bahi-Khata';

  @override
  String get khataSupplierBookLabel => 'Supplier book';

  @override
  String get zReportTitle => 'Day-end cash slip';

  @override
  String get settingsVisualStyle => 'Visual style';

  @override
  String get visualStyleNormal => 'Normal';

  @override
  String get visualStyleNormalHint => 'Clean solid cards and crisp contrast';

  @override
  String get visualStyleGlass => 'Liquid Glass';

  @override
  String get visualStyleGlassHint => 'Frosted glass surfaces and floating dock';

  @override
  String get sampleDataTryAction => 'Try with sample shop data';

  @override
  String get sampleDataLoadTitle => 'Load sample shop data';

  @override
  String get sampleDataLoadSubtitle =>
      'Add example customers, bills, expenses and cash count';

  @override
  String get sampleDataConfirmTitle => 'Load sample shop data?';

  @override
  String get sampleDataConfirmBody =>
      'This adds example customers, suppliers, bills, shop expenses and a daily cash count so you can explore every screen offline. You can erase all data anytime from Reset app data.';

  @override
  String get sampleDataConfirmAction => 'Load sample data';

  @override
  String get sampleDataLoadedMessage =>
      'Sample shop data loaded — explore Home, Parties, Cash Book and Reports.';

  @override
  String get sampleDataLoading => 'Setting up sample shop…';

  @override
  String get settingsThemeStudio => 'Theme & appearance';

  @override
  String get settingsBackground => 'Background';

  @override
  String get bgThemeStudio => 'Studio';

  @override
  String get bgThemePlain => 'Plain';

  @override
  String get bgThemeOcean => 'Ocean';

  @override
  String get bgThemeEmerald => 'Emerald';

  @override
  String get bgThemeSunset => 'Sunset';

  @override
  String get bgThemeIris => 'Iris';

  @override
  String get bgThemeTitanium => 'Titanium';

  @override
  String get actionEditProfile => 'Edit';

  @override
  String get badgeOfflineOnly => 'Offline';

  @override
  String get shopPreviewLabel => 'Shop card preview';

  @override
  String get shopPreviewPlaceholder => 'Your shop name';

  @override
  String get actionCopyStatement => 'Copy statement';

  @override
  String get statementCopied =>
      'Account statement copied — paste into WhatsApp or SMS.';

  @override
  String statementHeader(String partyName) {
    return '$partyName — Account statement';
  }

  @override
  String statementBalanceLine(String amount, String direction) {
    return 'Current balance: $amount ($direction)';
  }

  @override
  String get statementRecentHeading => 'Recent entries:';

  @override
  String get actionCopyShopCard => 'Copy card';

  @override
  String get shopCardCopied => 'Shop card copied — paste into WhatsApp or SMS.';

  @override
  String profileDetailsProgress(int filled, int total) {
    return '$filled of $total details';
  }

  @override
  String get profileSectionIdentity => 'Shop identity';

  @override
  String get spotlightTitle => 'Quick search';

  @override
  String get spotlightSearchHint => 'Search customers or suppliers…';

  @override
  String get spotlightTooltip => 'Search parties';

  @override
  String get spotlightNoMatches => 'No matching customer or supplier';

  @override
  String get spotlightEmpty =>
      'Add your first customer or supplier to search here.';

  @override
  String get quickAddCalculatorHint => 'Total up items at the counter';

  @override
  String get calculatorCopyTotal => 'Copy total';

  @override
  String get calculatorCopied => 'Bill total copied — paste anywhere.';

  @override
  String get dailyCloseMatchExpected => 'Match expected';

  @override
  String get dailyCloseCopySlip => 'Copy cash slip';

  @override
  String get dailyCloseSlipCopied =>
      'Day-end cash slip copied — paste into WhatsApp or SMS.';

  @override
  String get reportsCopySummary => 'Copy report';

  @override
  String get reportsSummaryCopied =>
      'Report summary copied — paste into WhatsApp or SMS.';

  @override
  String get quickNoteGroceries => 'Groceries';

  @override
  String get quickNoteRiceDal => 'Rice & dal';

  @override
  String get quickNoteOilSpices => 'Oil & spices';

  @override
  String get quickNoteMonthlyRation => 'Monthly ration';

  @override
  String get quickNoteCounterCash => 'Counter cash';

  @override
  String get quickNoteUpiPayment => 'UPI payment';

  @override
  String get quickNotePartPayment => 'Part payment';

  @override
  String get quickNoteFullSettlement => 'Full settlement';

  @override
  String get quickNoteWholesaleStock => 'Wholesale stock';

  @override
  String get quickNoteBeverages => 'Beverages & snacks';

  @override
  String get quickNoteBankTransfer => 'Bank transfer';

  @override
  String get homeReceiptAction => 'Receipt';

  @override
  String homeTodayCollectedPct(int percent) {
    return '$percent% collected today';
  }

  @override
  String get homeDrawerTallied => 'Tallied';

  @override
  String homeDrawerShort(String amount) {
    return 'Short $amount';
  }

  @override
  String homeDrawerExcess(String amount) {
    return 'Excess $amount';
  }

  @override
  String get homeDrawerNotClosed => 'Close cash';

  @override
  String get homeNeedsAttention => 'Needs attention';

  @override
  String homeAttentionCount(int count) {
    return '$count items';
  }

  @override
  String homeAlertOverdueDays(int days) {
    return '${days}d overdue';
  }

  @override
  String get homeAlertDueToday => 'Due today';

  @override
  String homeAlertDueInDays(int days) {
    return 'Due in ${days}d';
  }

  @override
  String homeAlertCreditLimitUsed(int percent) {
    return '$percent% of limit';
  }

  @override
  String homeAlertBillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '1 bill',
    );
    return '$_temp0';
  }

  @override
  String get homeActionRemind => 'Remind';

  @override
  String get homeActionCollect => 'Collect';

  @override
  String get homeActionPayNow => 'Pay now';

  @override
  String get homeActionOpenKhata => 'Open Khata';

  @override
  String get homePulseTitle => '7-day pulse';

  @override
  String get homePulseCreditAndCollected => 'Credit & collected';

  @override
  String get homePulseExpenses => 'Expenses';

  @override
  String get homePulseCopyBrief => 'Copy brief';

  @override
  String get homeDailyBriefCopied =>
      'Daily shop brief copied — paste into WhatsApp or SMS.';

  @override
  String get homeFilterAll => 'All';

  @override
  String get homeFilterCredit => 'Credit';

  @override
  String get homeFilterPayments => 'Payments';

  @override
  String get homeFilterPurchases => 'Purchases';

  @override
  String get homeFilterExpenses => 'Expenses';

  @override
  String get homeFilterEmpty => 'No matching recent entries';

  @override
  String homeHeroPartiesDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parties due',
      one: '1 party due',
      zero: 'All clear',
    );
    return '$_temp0';
  }

  @override
  String get homeHeroCashLabel => 'Cash';

  @override
  String get homeHeroBankLabel => 'Bank & UPI';

  @override
  String homeBriefHeader(String shopName, String date) {
    return '$shopName — Daily summary ($date)';
  }

  @override
  String homeBriefTodayLine(String credit, String collected, String expenses) {
    return 'Today: Credit $credit | Collected $collected | Expenses $expenses';
  }

  @override
  String homeBriefBalancesLine(String customersOwed, String suppliersOwed) {
    return 'Customers owe: $customersOwed | Suppliers due: $suppliersOwed';
  }

  @override
  String homeBriefDrawerLine(String cash, String bank) {
    return 'Cash in drawer: $cash | Bank & UPI: $bank';
  }

  @override
  String homeBriefOverdueLine(int count, String amount) {
    return 'Overdue customer bills: $count ($amount)';
  }

  @override
  String reportsCollectionRate(int percent) {
    return '$percent% collected';
  }

  @override
  String moreCustomersCount(int count) {
    return '$count customers';
  }

  @override
  String moreSuppliersCount(int count) {
    return '$count suppliers';
  }

  @override
  String get moreActionDailyBrief => 'Daily brief';

  @override
  String get billStyleTitle => 'Bill template';

  @override
  String get billStyleThermal => 'Thermal';

  @override
  String get billStyleExecutive => 'Invoice';

  @override
  String get billStyleHeritage => 'Khata';

  @override
  String get billReadyTitle => 'Bill ready to share';

  @override
  String get billTypeCredit => 'Credit bill';

  @override
  String get billTypePaymentReceipt => 'Payment receipt';

  @override
  String get billTypePurchase => 'Purchase voucher';

  @override
  String get billTypeSupplierPayment => 'Supplier payment slip';

  @override
  String get billTypeExpense => 'Expense voucher';

  @override
  String get billTypeOpening => 'Opening balance slip';

  @override
  String get billTypeReversal => 'Reversal voucher';

  @override
  String get billVoucherLabel => 'Voucher';

  @override
  String get billCustomerAccount => 'Customer account';

  @override
  String get billSupplierAccount => 'Supplier account';

  @override
  String get billModeCash => 'Paid in cash';

  @override
  String get billModeUpi => 'Paid online · UPI';

  @override
  String get billModeBank => 'Paid online · Bank';

  @override
  String get billModeCredit => 'On credit';

  @override
  String get billRefLabel => 'Ref / UTR';

  @override
  String get billRefHintPayment => 'UTR / UPI transaction ID (optional)';

  @override
  String get billRefHintCharge => 'Bill / slip number (optional)';

  @override
  String get billPreviousBalance => 'Previous balance';

  @override
  String get billThisEntry => 'This entry';

  @override
  String get billClosingBalance => 'Closing balance';

  @override
  String billSettledBills(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Settled $count open bills ($amount)',
      one: 'Settled 1 open bill ($amount)',
    );
    return '$_temp0';
  }

  @override
  String get billStampPaidCash => 'PAID · CASH';

  @override
  String get billStampPaidOnline => 'PAID · ONLINE';

  @override
  String get billStampCreditDue => 'CREDIT BILL';

  @override
  String get billStampSettled => 'SETTLED';

  @override
  String get billStampReversed => 'REVERSED';

  @override
  String get billItemsHeading => 'Details';

  @override
  String get billFooterThanks => 'Thank you for your business!';

  @override
  String get billFooterVerified => 'Recorded locally on Smart Khata';

  @override
  String billAuthorizedBy(String owner) {
    return 'Authorized by $owner';
  }

  @override
  String get actionSendWhatsApp => 'Send on WhatsApp';

  @override
  String get actionShareBill => 'Share';

  @override
  String get actionSaveBillImage => 'Save';

  @override
  String get actionCopyText => 'Copy text';

  @override
  String get actionDone => 'Done';

  @override
  String get actionCall => 'Call';

  @override
  String get actionShareStatement => 'Share statement';

  @override
  String get statementCardTitle => 'Account statement';

  @override
  String get shareOpeningWhatsApp => 'Opening WhatsApp with your bill…';

  @override
  String get shareSheetOpened => 'Share options opened.';

  @override
  String get billImageSaved =>
      'Bill image saved to Photos (Pictures/SmartKhata).';

  @override
  String get billImageSaveFailed => 'Could not save bill image right now.';

  @override
  String get reportsPaymentSplitTitle => 'Cash vs. Online register';

  @override
  String get reportsMoneyIn => 'Money received';

  @override
  String get reportsMoneyOut => 'Money paid out';

  @override
  String get reportsChannelCash => 'Cash';

  @override
  String get reportsChannelUpi => 'UPI';

  @override
  String get reportsChannelBank => 'Bank';

  @override
  String get reportsShareSummary => 'Share report';

  @override
  String get shopUpiIdLabel => 'Shop UPI ID';

  @override
  String get shopUpiIdHelper =>
      'Optional (e.g. yourshop@upi). Adds a scan-to-pay QR on unpaid bills & standee.';

  @override
  String get shopUpiIdInvalid => 'Enter a valid UPI ID like name@bank.';

  @override
  String get shopUpiQrActiveBadge => 'UPI QR ready on bills & counter standee';

  @override
  String get upiQrTitle => 'Shop UPI QR';

  @override
  String get upiQrActionPill => 'UPI QR';

  @override
  String get upiQrPayPill => 'Pay QR';

  @override
  String get upiQrScanToPay => 'Scan to pay via UPI';

  @override
  String upiQrScanToPayAmount(String amount) {
    return 'Scan to pay $amount via UPI';
  }

  @override
  String get upiQrSetPromptTitle => 'Add your shop UPI ID';

  @override
  String get upiQrSetPromptBody =>
      'Save your shop UPI ID once to show a counter QR standee and print scan-to-pay codes on unpaid credit bills.';

  @override
  String get upiQrSetNow => 'Add UPI ID';

  @override
  String get upiQrAmountHint => 'Custom amount (optional)';

  @override
  String get upiQrClearAmount => 'Clear';

  @override
  String get upiQrCopied => 'UPI ID copied.';

  @override
  String get upiQrRecordPayment => 'Record UPI payment';

  @override
  String upiQrShareCaption(String shopName, String upiId) {
    return 'Pay $shopName via UPI ($upiId)';
  }

  @override
  String upiQrShareCaptionAmount(String amount, String shopName, String upiId) {
    return 'Pay $amount to $shopName via UPI ($upiId)';
  }

  @override
  String get upiQrSaved => 'UPI QR card saved to Photos (Pictures/SmartKhata).';

  @override
  String get vaultTitle => 'Backup & export vault';

  @override
  String get vaultSubtitle => 'Offline backups, verified restore & CSV';

  @override
  String get vaultHealthNever => 'No backup created yet';

  @override
  String get vaultHealthNeverHint =>
      'Create an offline backup file so your ledger stays safe if you change phones.';

  @override
  String vaultHealthBackedUp(String date) {
    return 'Last backed up $date';
  }

  @override
  String vaultRecordsSummary(int parties, int entries, int closings) {
    return '$parties parties · $entries entries · $closings closings';
  }

  @override
  String get vaultActionBackupNow => 'Back up shop now';

  @override
  String get vaultActionShareLast => 'Share backup file';

  @override
  String get vaultActionRestore => 'Restore from backup';

  @override
  String get vaultActionExportCsv => 'Export CSV for accountant';

  @override
  String get vaultCsvSubtitle =>
      'Excel & Tally-ready register with UTRs, modes & exact rupees';

  @override
  String get vaultHistoryHeading => 'Backup history';

  @override
  String get vaultHistoryEmpty =>
      'Your verified local backups will appear here.';

  @override
  String vaultChecksumTag(String code) {
    return 'Check $code';
  }

  @override
  String vaultBackupSaved(String fileName) {
    return 'Backup saved to Downloads/SmartKhata ($fileName).';
  }

  @override
  String get vaultBackupReadyShare =>
      'Backup ready — choose where to save or share.';

  @override
  String vaultCsvSaved(int count) {
    return 'Accountant CSV saved to Downloads/SmartKhata ($count rows).';
  }

  @override
  String get vaultCsvEmpty => 'No entries found to export yet.';

  @override
  String get vaultRestoreInvalid =>
      'That file is not a valid Smart Khata backup.';

  @override
  String get vaultRestorePreviewTitle => 'Restore this shop backup?';

  @override
  String get vaultRestorePreviewBody =>
      'This replaces all current data on this phone with the backup below and restarts the app.';

  @override
  String get vaultRestoreShopLabel => 'Shop in backup';

  @override
  String get vaultRestoreConfirm => 'Restore backup';

  @override
  String get vaultRestoreDone => 'Backup restored.';

  @override
  String get auditTitle => 'Shop audit trail';

  @override
  String get auditSubtitle => 'Reversals, cash adjustments & ledger log';

  @override
  String get auditEmptyTitle => 'No audit events yet';

  @override
  String get auditEmptyBody =>
      'Reversals, cash adjustments, opening balances, and shop changes are logged here permanently.';

  @override
  String get auditActionShopCreated => 'Shop created';

  @override
  String get auditActionShopUpdated => 'Shop profile updated';

  @override
  String get auditActionPartyCreated => 'Party added';

  @override
  String get auditActionPartyUpdated => 'Party updated';

  @override
  String get auditActionPartyArchived => 'Party archived';

  @override
  String get auditActionPartyReactivated => 'Party reactivated';

  @override
  String get auditActionOpeningBalance => 'Opening balance posted';

  @override
  String get auditActionReversed => 'Entry reversed';

  @override
  String get auditActionCashAdjusted => 'Cash drawer adjusted';

  @override
  String get auditActionCategoryArchived => 'Expense category archived';

  @override
  String get auditActionOther => 'Recorded action';

  @override
  String get searchUniversalHint => 'Search party, UTR, bill no., note or ₹…';

  @override
  String get searchTabAll => 'All';

  @override
  String get searchTabParties => 'Parties';

  @override
  String get searchTabBills => 'Bills & UTRs';

  @override
  String get searchSectionParties => 'Parties';

  @override
  String get searchSectionBills => 'Matching bills & payments';

  @override
  String get searchNoBillsHint =>
      'Try a UTR number, bill ref (e.g. BILL-104), note, or rupee amount.';

  @override
  String get closingProofTitle => 'Daily closing slip';

  @override
  String get closingShareProof => 'Share closing slip';

  @override
  String get closingStampTallied => 'TALLIED';

  @override
  String get closingStampShort => 'CASH SHORT';

  @override
  String get closingStampOver => 'CASH OVER';

  @override
  String get closingDenominationsHeading => 'Cash count breakdown';

  @override
  String get closingCoinsLine => 'Coins';

  @override
  String get closingTapToViewProof =>
      'Tap any closing to view & share proof slip';
}
