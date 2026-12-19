import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('te'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Khata'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navParties.
  ///
  /// In en, this message translates to:
  /// **'Parties'**
  String get navParties;

  /// No description provided for @navQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get navQuickAdd;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get actionRetry;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get actionDiscard;

  /// No description provided for @actionKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get actionKeepEditing;

  /// No description provided for @balanceCustomerOwes.
  ///
  /// In en, this message translates to:
  /// **'Customer owes'**
  String get balanceCustomerOwes;

  /// No description provided for @balanceCustomerAdvance.
  ///
  /// In en, this message translates to:
  /// **'Customer advance'**
  String get balanceCustomerAdvance;

  /// No description provided for @balanceYouOweSupplier.
  ///
  /// In en, this message translates to:
  /// **'You owe supplier'**
  String get balanceYouOweSupplier;

  /// No description provided for @balanceSupplierAdvance.
  ///
  /// In en, this message translates to:
  /// **'Supplier advance'**
  String get balanceSupplierAdvance;

  /// No description provided for @balanceSettled.
  ///
  /// In en, this message translates to:
  /// **'Nothing due'**
  String get balanceSettled;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// Screen-reader text for a labelled amount, e.g. 'Customer owes: ₹1,800'.
  ///
  /// In en, this message translates to:
  /// **'{label}: {amount}'**
  String amountSemantics(String label, String amount);

  /// No description provided for @validationRequired.
  ///
  /// In en, this message translates to:
  /// **'This is required.'**
  String get validationRequired;

  /// No description provided for @validationAmountPositive.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero.'**
  String get validationAmountPositive;

  /// No description provided for @validationAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount in rupees, with paise if needed. Example: 150.50'**
  String get validationAmountInvalid;

  /// No description provided for @validationAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This amount is too large.'**
  String get validationAmountTooLarge;

  /// No description provided for @validationInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number.'**
  String get validationInvalidPhone;

  /// No description provided for @validationSplitMismatch.
  ///
  /// In en, this message translates to:
  /// **'The payment split must add up to the amount received.'**
  String get validationSplitMismatch;

  /// No description provided for @validationEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end date cannot be before the start date.'**
  String get validationEndBeforeStart;

  /// No description provided for @errorSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'This entry could not be saved. Your information is still here. Please try again.'**
  String get errorSaveFailed;

  /// No description provided for @errorLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your records could not be shown. Nothing was changed. Please try again.'**
  String get errorLoadFailed;

  /// No description provided for @errorStorageFull.
  ///
  /// In en, this message translates to:
  /// **'This phone has no free storage. Nothing was saved. Free some space and try again.'**
  String get errorStorageFull;

  /// No description provided for @errorAlreadySaved.
  ///
  /// In en, this message translates to:
  /// **'This entry was already saved.'**
  String get errorAlreadySaved;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This record is no longer available.'**
  String get errorNotFound;

  /// No description provided for @errorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Nothing was changed. Please try again.'**
  String get errorUnexpected;

  /// No description provided for @errorSectionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This part of the screen could not be shown.'**
  String get errorSectionUnavailable;

  /// No description provided for @errorStartupTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Khata could not open your records'**
  String get errorStartupTitle;

  /// No description provided for @errorStartupBody.
  ///
  /// In en, this message translates to:
  /// **'Your records have not been changed. Close the app and open it again. Do not uninstall the app: uninstalling removes records that are not backed up.'**
  String get errorStartupBody;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard what you entered?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'It has not been saved.'**
  String get discardBody;

  /// No description provided for @loadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingLabel;

  /// No description provided for @offlineReady.
  ///
  /// In en, this message translates to:
  /// **'Works without internet'**
  String get offlineReady;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languageTitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageTelugu.
  ///
  /// In en, this message translates to:
  /// **'తెలుగు'**
  String get languageTelugu;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @quickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get quickAddTitle;

  /// No description provided for @quickAddGiveCredit.
  ///
  /// In en, this message translates to:
  /// **'Give customer credit'**
  String get quickAddGiveCredit;

  /// No description provided for @quickAddGiveCreditHint.
  ///
  /// In en, this message translates to:
  /// **'A customer takes goods and will pay later'**
  String get quickAddGiveCreditHint;

  /// No description provided for @quickAddReceivePayment.
  ///
  /// In en, this message translates to:
  /// **'Receive customer payment'**
  String get quickAddReceivePayment;

  /// No description provided for @quickAddReceivePaymentHint.
  ///
  /// In en, this message translates to:
  /// **'A customer pays you'**
  String get quickAddReceivePaymentHint;

  /// No description provided for @quickAddSupplierPurchase.
  ///
  /// In en, this message translates to:
  /// **'Add supplier purchase'**
  String get quickAddSupplierPurchase;

  /// No description provided for @quickAddSupplierPurchaseHint.
  ///
  /// In en, this message translates to:
  /// **'You take goods from a supplier and will pay later'**
  String get quickAddSupplierPurchaseHint;

  /// No description provided for @quickAddPaySupplier.
  ///
  /// In en, this message translates to:
  /// **'Pay supplier'**
  String get quickAddPaySupplier;

  /// No description provided for @quickAddPaySupplierHint.
  ///
  /// In en, this message translates to:
  /// **'You pay a supplier'**
  String get quickAddPaySupplierHint;

  /// No description provided for @quickAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add shop expense'**
  String get quickAddExpense;

  /// No description provided for @quickAddExpenseHint.
  ///
  /// In en, this message translates to:
  /// **'Rent, electricity, transport and other costs'**
  String get quickAddExpenseHint;

  /// No description provided for @quickAddCashCount.
  ///
  /// In en, this message translates to:
  /// **'Cash count / Daily close'**
  String get quickAddCashCount;

  /// No description provided for @quickAddCashCountHint.
  ///
  /// In en, this message translates to:
  /// **'Count the cash drawer and close the day'**
  String get quickAddCashCountHint;

  /// No description provided for @featureNotReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Not available in this build'**
  String get featureNotReadyTitle;

  /// No description provided for @featureNotReadyBody.
  ///
  /// In en, this message translates to:
  /// **'This screen is added in a later build.'**
  String get featureNotReadyBody;

  /// No description provided for @badgeComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get badgeComingSoon;

  /// No description provided for @comingSoonMessage.
  ///
  /// In en, this message translates to:
  /// **'This arrives in the next update. Nothing was recorded.'**
  String get comingSoonMessage;

  /// No description provided for @actionClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get actionClearSearch;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionSaveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get actionSaveAnyway;

  /// No description provided for @actionOpenDashboard.
  ///
  /// In en, this message translates to:
  /// **'Open dashboard'**
  String get actionOpenDashboard;

  /// No description provided for @tooltipMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get tooltipMoreActions;

  /// No description provided for @errorPartyArchived.
  ///
  /// In en, this message translates to:
  /// **'This party is archived. Reactivate it to add entries.'**
  String get errorPartyArchived;

  /// No description provided for @errorOpeningBalanceExists.
  ///
  /// In en, this message translates to:
  /// **'An opening balance is already recorded for this account.'**
  String get errorOpeningBalanceExists;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStep(int current, int total);

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change this later from More.'**
  String get languageSubtitle;

  /// No description provided for @shopSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your shop'**
  String get shopSetupTitle;

  /// No description provided for @shopSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only the shop name is needed. You can add the rest later.'**
  String get shopSetupSubtitle;

  /// No description provided for @shopContactSection.
  ///
  /// In en, this message translates to:
  /// **'Contact details (optional)'**
  String get shopContactSection;

  /// No description provided for @shopNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop name'**
  String get shopNameLabel;

  /// No description provided for @ownerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Owner name'**
  String get ownerNameLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneLabel;

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressLabel;

  /// No description provided for @localityLabel.
  ///
  /// In en, this message translates to:
  /// **'Area / locality'**
  String get localityLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// No description provided for @currencyValue.
  ///
  /// In en, this message translates to:
  /// **'Indian Rupee (₹)'**
  String get currencyValue;

  /// No description provided for @openingCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash in drawer now'**
  String get openingCashLabel;

  /// No description provided for @openingCashHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional. The starting cash for your cash book.'**
  String get openingCashHelper;

  /// No description provided for @setupCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Your shop is ready'**
  String get setupCompleteTitle;

  /// No description provided for @setupCompleteStorage.
  ///
  /// In en, this message translates to:
  /// **'Your records are stored only on this phone and are not copied anywhere else.'**
  String get setupCompleteStorage;

  /// No description provided for @setupCompleteBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup to a file arrives in a later update. Until then, records cannot be recovered if this phone is lost or reset.'**
  String get setupCompleteBackup;

  /// No description provided for @setupCompleteOffline.
  ///
  /// In en, this message translates to:
  /// **'Everything works without internet.'**
  String get setupCompleteOffline;

  /// No description provided for @homeWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get homeWelcome;

  /// No description provided for @homeCustomersOweYou.
  ///
  /// In en, this message translates to:
  /// **'Customers owe you'**
  String get homeCustomersOweYou;

  /// No description provided for @homeYouOweSuppliers.
  ///
  /// In en, this message translates to:
  /// **'You owe suppliers'**
  String get homeYouOweSuppliers;

  /// No description provided for @homeAdvanceNote.
  ///
  /// In en, this message translates to:
  /// **'Advance {amount}'**
  String homeAdvanceNote(String amount);

  /// No description provided for @roleCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get roleCustomers;

  /// No description provided for @roleSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get roleSuppliers;

  /// No description provided for @roleCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get roleCustomer;

  /// No description provided for @roleSupplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get roleSupplier;

  /// No description provided for @statAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance'**
  String get statAdvance;

  /// No description provided for @statWithDues.
  ///
  /// In en, this message translates to:
  /// **'With dues'**
  String get statWithDues;

  /// No description provided for @homeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get homeToday;

  /// No description provided for @todayCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit given'**
  String get todayCredit;

  /// No description provided for @todayCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get todayCollected;

  /// No description provided for @todayExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get todayExpenses;

  /// No description provided for @homeQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick actions'**
  String get homeQuickActions;

  /// No description provided for @homeRecentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get homeRecentActivity;

  /// No description provided for @homeNoActivity.
  ///
  /// In en, this message translates to:
  /// **'No entries yet. Opening balances appear here now; credit and payments arrive in the next update.'**
  String get homeNoActivity;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first customer'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add the people who buy on credit and the suppliers you buy from. Their balances appear here.'**
  String get homeEmptyBody;

  /// No description provided for @backupWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'No exported backup yet'**
  String get backupWarningTitle;

  /// No description provided for @backupWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Records are stored only on this phone. Backup to a file arrives in a later update.'**
  String get backupWarningBody;

  /// No description provided for @actionAddCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get actionAddCustomer;

  /// No description provided for @actionAddSupplier.
  ///
  /// In en, this message translates to:
  /// **'Add supplier'**
  String get actionAddSupplier;

  /// No description provided for @actionGiveCredit.
  ///
  /// In en, this message translates to:
  /// **'Give credit'**
  String get actionGiveCredit;

  /// No description provided for @actionReceivePayment.
  ///
  /// In en, this message translates to:
  /// **'Receive payment'**
  String get actionReceivePayment;

  /// No description provided for @actionAddPurchase.
  ///
  /// In en, this message translates to:
  /// **'Add purchase'**
  String get actionAddPurchase;

  /// No description provided for @actionPaySupplier.
  ///
  /// In en, this message translates to:
  /// **'Pay supplier'**
  String get actionPaySupplier;

  /// No description provided for @txnOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get txnOpeningBalance;

  /// No description provided for @txnCustomerCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit given'**
  String get txnCustomerCredit;

  /// No description provided for @txnCustomerPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get txnCustomerPayment;

  /// No description provided for @txnSupplierPurchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get txnSupplierPurchase;

  /// No description provided for @txnSupplierPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment made'**
  String get txnSupplierPayment;

  /// No description provided for @txnOther.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get txnOther;

  /// No description provided for @partiesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name or phone'**
  String get partiesSearchHint;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterHasDues.
  ///
  /// In en, this message translates to:
  /// **'Has dues'**
  String get filterHasDues;

  /// No description provided for @filterAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance'**
  String get filterAdvance;

  /// No description provided for @filterArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get filterArchived;

  /// No description provided for @partiesEmptyCustomers.
  ///
  /// In en, this message translates to:
  /// **'No customers yet'**
  String get partiesEmptyCustomers;

  /// No description provided for @partiesEmptySuppliers.
  ///
  /// In en, this message translates to:
  /// **'No suppliers yet'**
  String get partiesEmptySuppliers;

  /// No description provided for @partiesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add one to start keeping their account.'**
  String get partiesEmptyBody;

  /// No description provided for @partiesNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No party matches “{query}”'**
  String partiesNoMatch(String query);

  /// No description provided for @partiesNoFilterMatch.
  ///
  /// In en, this message translates to:
  /// **'No parties in this filter.'**
  String get partiesNoFilterMatch;

  /// No description provided for @actionLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get actionLoadMore;

  /// No description provided for @partyArchivedTag.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get partyArchivedTag;

  /// No description provided for @partyBothRoles.
  ///
  /// In en, this message translates to:
  /// **'Customer and supplier'**
  String get partyBothRoles;

  /// No description provided for @partyFormAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add party'**
  String get partyFormAddTitle;

  /// No description provided for @partyFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit party'**
  String get partyFormEditTitle;

  /// No description provided for @partyNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get partyNameLabel;

  /// No description provided for @partyRolesLabel.
  ///
  /// In en, this message translates to:
  /// **'This party is a'**
  String get partyRolesLabel;

  /// No description provided for @partyRolesRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose customer, supplier or both.'**
  String get partyRolesRequired;

  /// No description provided for @partyRoleLocked.
  ///
  /// In en, this message translates to:
  /// **'A role that already has an account cannot be removed.'**
  String get partyRoleLocked;

  /// No description provided for @partyAltPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Other phone'**
  String get partyAltPhoneLabel;

  /// No description provided for @partyNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get partyNotesLabel;

  /// No description provided for @partyCreditLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Credit limit'**
  String get partyCreditLimitLabel;

  /// No description provided for @partyCreditLimitHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional. For your reference.'**
  String get partyCreditLimitHelper;

  /// No description provided for @partyOpeningHint.
  ///
  /// In en, this message translates to:
  /// **'Add an opening balance from the party page after saving.'**
  String get partyOpeningHint;

  /// No description provided for @partySaved.
  ///
  /// In en, this message translates to:
  /// **'Party saved'**
  String get partySaved;

  /// No description provided for @duplicatePhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This number is already saved'**
  String get duplicatePhoneTitle;

  /// No description provided for @duplicatePhoneBody.
  ///
  /// In en, this message translates to:
  /// **'{names} already use this number. Save a separate party anyway?'**
  String duplicatePhoneBody(String names);

  /// No description provided for @partyContactSection.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get partyContactSection;

  /// No description provided for @partyCreditLimitValue.
  ///
  /// In en, this message translates to:
  /// **'Credit limit {amount}'**
  String partyCreditLimitValue(String amount);

  /// No description provided for @partyComingSoonEntries.
  ///
  /// In en, this message translates to:
  /// **'Credit, payments and purchases arrive in the next update.'**
  String get partyComingSoonEntries;

  /// No description provided for @partyNoContact.
  ///
  /// In en, this message translates to:
  /// **'No contact details saved.'**
  String get partyNoContact;

  /// No description provided for @archivedBanner.
  ///
  /// In en, this message translates to:
  /// **'This party is archived. Its history and balance are kept.'**
  String get archivedBanner;

  /// No description provided for @actionArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive party'**
  String get actionArchive;

  /// No description provided for @actionReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate party'**
  String get actionReactivate;

  /// No description provided for @archiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive this party?'**
  String get archiveTitle;

  /// No description provided for @archiveBody.
  ///
  /// In en, this message translates to:
  /// **'Their history and balance stay as they are. New entries are blocked until you reactivate them.'**
  String get archiveBody;

  /// No description provided for @openingBalanceAction.
  ///
  /// In en, this message translates to:
  /// **'Add opening balance'**
  String get openingBalanceAction;

  /// No description provided for @openingBalanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalanceTitle;

  /// No description provided for @openingBalanceIntro.
  ///
  /// In en, this message translates to:
  /// **'The balance before you started using Smart Khata. It is recorded once and moves no cash.'**
  String get openingBalanceIntro;

  /// No description provided for @openingBalanceRecorded.
  ///
  /// In en, this message translates to:
  /// **'Opening balance recorded'**
  String get openingBalanceRecorded;

  /// No description provided for @openingBalanceSaved.
  ///
  /// In en, this message translates to:
  /// **'Opening balance saved'**
  String get openingBalanceSaved;

  /// No description provided for @openingCustomerOwes.
  ///
  /// In en, this message translates to:
  /// **'Customer owes you'**
  String get openingCustomerOwes;

  /// No description provided for @openingCustomerAdvance.
  ///
  /// In en, this message translates to:
  /// **'You hold the customer\'s advance'**
  String get openingCustomerAdvance;

  /// No description provided for @openingSupplierOwed.
  ///
  /// In en, this message translates to:
  /// **'You owe the supplier'**
  String get openingSupplierOwed;

  /// No description provided for @openingSupplierAdvance.
  ///
  /// In en, this message translates to:
  /// **'The supplier holds your advance'**
  String get openingSupplierAdvance;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// No description provided for @reviewCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current balance'**
  String get reviewCurrent;

  /// No description provided for @reviewAfter.
  ///
  /// In en, this message translates to:
  /// **'Balance after saving'**
  String get reviewAfter;

  /// No description provided for @moreSectionShop.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get moreSectionShop;

  /// No description provided for @moreSectionApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get moreSectionApp;

  /// No description provided for @moreSectionDanger.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get moreSectionDanger;

  /// No description provided for @shopProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop profile'**
  String get shopProfileTitle;

  /// No description provided for @shopProfileSaved.
  ///
  /// In en, this message translates to:
  /// **'Shop details saved'**
  String get shopProfileSaved;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset app data'**
  String get resetTitle;

  /// No description provided for @resetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Erase everything on this phone and start over'**
  String get resetSubtitle;

  /// No description provided for @resetStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Erase all records?'**
  String get resetStep1Title;

  /// No description provided for @resetStep1Body.
  ///
  /// In en, this message translates to:
  /// **'Every customer, supplier, balance and setting on this phone will be permanently deleted. There is no backup yet, so this cannot be undone.'**
  String get resetStep1Body;

  /// No description provided for @resetStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Type the shop name to confirm'**
  String get resetStep2Title;

  /// No description provided for @resetStep2Body.
  ///
  /// In en, this message translates to:
  /// **'Type {shopName} below to erase everything.'**
  String resetStep2Body(String shopName);

  /// No description provided for @actionEraseEverything.
  ///
  /// In en, this message translates to:
  /// **'Erase everything'**
  String get actionEraseEverything;

  /// No description provided for @resetInProgress.
  ///
  /// In en, this message translates to:
  /// **'Erasing records…'**
  String get resetInProgress;

  /// No description provided for @reportsComingTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports are on the way'**
  String get reportsComingTitle;

  /// No description provided for @reportsComingBody.
  ///
  /// In en, this message translates to:
  /// **'Outstanding, aging and statements arrive after credit and payments.'**
  String get reportsComingBody;

  /// No description provided for @quickAddSectionPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get quickAddSectionPeople;

  /// No description provided for @quickAddSectionEntries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get quickAddSectionEntries;

  /// No description provided for @quickAddAddCustomerHint.
  ///
  /// In en, this message translates to:
  /// **'Someone who buys from you'**
  String get quickAddAddCustomerHint;

  /// No description provided for @quickAddAddSupplierHint.
  ///
  /// In en, this message translates to:
  /// **'Someone you buy from'**
  String get quickAddAddSupplierHint;

  /// No description provided for @entryChooseCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer'**
  String get entryChooseCustomer;

  /// No description provided for @entryChooseSupplier.
  ///
  /// In en, this message translates to:
  /// **'Choose a supplier'**
  String get entryChooseSupplier;

  /// No description provided for @entryPartyRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose who this entry is for.'**
  String get entryPartyRequired;

  /// No description provided for @entryChangeParty.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get entryChangeParty;

  /// No description provided for @entryNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No one matches. Add them as new.'**
  String get entryNoMatch;

  /// No description provided for @entryMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get entryMethodLabel;

  /// No description provided for @methodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get methodCash;

  /// No description provided for @methodUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get methodUpi;

  /// No description provided for @methodBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get methodBankTransfer;

  /// No description provided for @entryDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get entryDueDate;

  /// No description provided for @entryAddDueDate.
  ///
  /// In en, this message translates to:
  /// **'Add a due date (optional)'**
  String get entryAddDueDate;

  /// No description provided for @entryRemoveDueDate.
  ///
  /// In en, this message translates to:
  /// **'Remove due date'**
  String get entryRemoveDueDate;

  /// No description provided for @entryNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get entryNoteLabel;

  /// No description provided for @entryNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. rice, oil, monthly groceries'**
  String get entryNoteHint;

  /// No description provided for @reviewThisEntry.
  ///
  /// In en, this message translates to:
  /// **'This entry'**
  String get reviewThisEntry;

  /// No description provided for @entryExcessAdvance.
  ///
  /// In en, this message translates to:
  /// **'This is more than is due. The extra {amount} will be kept as an advance.'**
  String entryExcessAdvance(String amount);

  /// No description provided for @entrySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. {balance}'**
  String entrySaved(String balance);

  /// No description provided for @ledgerTitle.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get ledgerTitle;

  /// No description provided for @ledgerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No entries yet. Give credit or record a payment to start.'**
  String get ledgerEmpty;

  /// No description provided for @ledgerDue.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String ledgerDue(String date);

  /// No description provided for @ledgerBalanceAfter.
  ///
  /// In en, this message translates to:
  /// **'Balance {amount}'**
  String ledgerBalanceAfter(String amount);

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @homeCashInDrawer.
  ///
  /// In en, this message translates to:
  /// **'Cash in drawer'**
  String get homeCashInDrawer;

  /// No description provided for @homeBankAndUpi.
  ///
  /// In en, this message translates to:
  /// **'Bank and UPI'**
  String get homeBankAndUpi;

  /// No description provided for @homeAccountsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account} other{{count} accounts}}'**
  String homeAccountsCount(int count);

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'View parties'**
  String get homeSeeAll;

  /// No description provided for @sortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortLabel;

  /// No description provided for @sortAuto.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get sortAuto;

  /// No description provided for @sortHighestDue.
  ///
  /// In en, this message translates to:
  /// **'Highest due first'**
  String get sortHighestDue;

  /// No description provided for @sortNameAZ.
  ///
  /// In en, this message translates to:
  /// **'Name (A to Z)'**
  String get sortNameAZ;

  /// No description provided for @sortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently active'**
  String get sortRecent;

  /// No description provided for @quickFullDue.
  ///
  /// In en, this message translates to:
  /// **'Full due'**
  String get quickFullDue;

  /// No description provided for @dueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get dueTomorrow;

  /// No description provided for @dueInDays.
  ///
  /// In en, this message translates to:
  /// **'In {days} days'**
  String dueInDays(int days);

  /// No description provided for @duePickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get duePickDate;

  /// No description provided for @creditLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Credit limit'**
  String get creditLimitLabel;

  /// No description provided for @creditLimitExceeded.
  ///
  /// In en, this message translates to:
  /// **'Over limit by {amount}'**
  String creditLimitExceeded(String amount);

  /// No description provided for @phoneCopied.
  ///
  /// In en, this message translates to:
  /// **'Phone number copied'**
  String get phoneCopied;

  /// No description provided for @actionCopyNumber.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get actionCopyNumber;

  /// No description provided for @moreSectionBooks.
  ///
  /// In en, this message translates to:
  /// **'Shop books'**
  String get moreSectionBooks;

  /// No description provided for @navCashBook.
  ///
  /// In en, this message translates to:
  /// **'Cash book'**
  String get navCashBook;

  /// No description provided for @navCashBookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cash drawer, Bank and UPI inflows and outflows'**
  String get navCashBookSubtitle;

  /// No description provided for @actionDailyClose.
  ///
  /// In en, this message translates to:
  /// **'Daily cash close'**
  String get actionDailyClose;

  /// No description provided for @actionDailyCloseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Count notes and coins against expected cash'**
  String get actionDailyCloseSubtitle;

  /// No description provided for @actionAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get actionAddExpense;

  /// No description provided for @moreVaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline ledger vault'**
  String get moreVaultTitle;

  /// No description provided for @moreVaultSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stored privately on this phone. Works without internet.'**
  String get moreVaultSubtitle;

  /// No description provided for @partiesSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe right for payment, left for credit'**
  String get partiesSwipeHint;

  /// No description provided for @partiesAccountSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account} other{{count} accounts}}'**
  String partiesAccountSummary(int count);

  /// No description provided for @ledgerReversedBadge.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get ledgerReversedBadge;

  /// No description provided for @txnExpense.
  ///
  /// In en, this message translates to:
  /// **'Shop expense'**
  String get txnExpense;

  /// No description provided for @txnReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get txnReversal;

  /// No description provided for @txnCashAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Cash adjustment'**
  String get txnCashAdjustment;

  /// No description provided for @txnBankAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Bank adjustment'**
  String get txnBankAdjustment;

  /// No description provided for @txnDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Entry details'**
  String get txnDetailTitle;

  /// No description provided for @txnEffectiveDate.
  ///
  /// In en, this message translates to:
  /// **'Entry date'**
  String get txnEffectiveDate;

  /// No description provided for @txnRecordedAt.
  ///
  /// In en, this message translates to:
  /// **'Recorded at'**
  String get txnRecordedAt;

  /// No description provided for @txnAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get txnAccount;

  /// No description provided for @txnParty.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get txnParty;

  /// No description provided for @txnNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get txnNote;

  /// No description provided for @txnAllocations.
  ///
  /// In en, this message translates to:
  /// **'Applied to open bills'**
  String get txnAllocations;

  /// No description provided for @txnReversedBanner.
  ///
  /// In en, this message translates to:
  /// **'This entry was reversed. Its original record stays for your audit trail.'**
  String get txnReversedBanner;

  /// No description provided for @txnReversalNotice.
  ///
  /// In en, this message translates to:
  /// **'This entry reverses an earlier transaction.'**
  String get txnReversalNotice;

  /// No description provided for @actionReverseEntry.
  ///
  /// In en, this message translates to:
  /// **'Reverse this entry'**
  String get actionReverseEntry;

  /// No description provided for @reverseTitle.
  ///
  /// In en, this message translates to:
  /// **'Reverse entry?'**
  String get reverseTitle;

  /// No description provided for @reverseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Khata never deletes posted records. Reversing adds an equal opposite entry and releases any linked bill allocations.'**
  String get reverseSubtitle;

  /// No description provided for @reverseReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for reversal'**
  String get reverseReasonLabel;

  /// No description provided for @reverseReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Wrong amount entered'**
  String get reverseReasonHint;

  /// No description provided for @reversePresetWrongAmount.
  ///
  /// In en, this message translates to:
  /// **'Wrong amount'**
  String get reversePresetWrongAmount;

  /// No description provided for @reversePresetWrongParty.
  ///
  /// In en, this message translates to:
  /// **'Wrong party'**
  String get reversePresetWrongParty;

  /// No description provided for @reversePresetDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate entry'**
  String get reversePresetDuplicate;

  /// No description provided for @reversePresetCancelled.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled'**
  String get reversePresetCancelled;

  /// No description provided for @reverseConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm reversal'**
  String get reverseConfirmAction;

  /// No description provided for @reverseSaved.
  ///
  /// In en, this message translates to:
  /// **'Entry reversed. Balances updated.'**
  String get reverseSaved;

  /// No description provided for @errorAlreadyReversed.
  ///
  /// In en, this message translates to:
  /// **'This entry has already been reversed.'**
  String get errorAlreadyReversed;

  /// No description provided for @errorCannotReverseReversal.
  ///
  /// In en, this message translates to:
  /// **'A reversal entry cannot be reversed again.'**
  String get errorCannotReverseReversal;

  /// No description provided for @errorReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a reason to continue.'**
  String get errorReasonRequired;

  /// No description provided for @expenseFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Add shop expense'**
  String get expenseFormTitle;

  /// No description provided for @expenseCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get expenseCategoryLabel;

  /// No description provided for @expenseCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get expenseCategoryRequired;

  /// No description provided for @expenseAddCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get expenseAddCategory;

  /// No description provided for @expenseNewCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Add expense category'**
  String get expenseNewCategoryTitle;

  /// No description provided for @expenseNewCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Internet, Petrol, Cleaning'**
  String get expenseNewCategoryHint;

  /// No description provided for @expensePayeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid to (optional)'**
  String get expensePayeeLabel;

  /// No description provided for @expensePayeeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Landlord, Electricity board'**
  String get expensePayeeHint;

  /// No description provided for @expenseSaved.
  ///
  /// In en, this message translates to:
  /// **'Expense saved.'**
  String get expenseSaved;

  /// No description provided for @cashBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash book'**
  String get cashBookTitle;

  /// No description provided for @cashBookOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get cashBookOpening;

  /// No description provided for @cashBookInflows.
  ///
  /// In en, this message translates to:
  /// **'Money in'**
  String get cashBookInflows;

  /// No description provided for @cashBookOutflows.
  ///
  /// In en, this message translates to:
  /// **'Money out'**
  String get cashBookOutflows;

  /// No description provided for @cashBookEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cash or bank movements in this period.'**
  String get cashBookEmpty;

  /// No description provided for @cashBookPeriodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get cashBookPeriodToday;

  /// No description provided for @cashBookPeriod7d.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get cashBookPeriod7d;

  /// No description provided for @cashBookPeriod30d.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get cashBookPeriod30d;

  /// No description provided for @cashBookPeriodAll.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get cashBookPeriodAll;

  /// No description provided for @actionCashAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get actionCashAdjustment;

  /// No description provided for @cashAdjustmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Record cash adjustment'**
  String get cashAdjustmentTitle;

  /// No description provided for @cashAdjustmentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Adjust the account when cash was added or taken out outside normal bills or expenses. Reason is required.'**
  String get cashAdjustmentSubtitle;

  /// No description provided for @cashAdjustmentDirectionLabel.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get cashAdjustmentDirectionLabel;

  /// No description provided for @cashAdjustmentInflow.
  ///
  /// In en, this message translates to:
  /// **'Money added (in)'**
  String get cashAdjustmentInflow;

  /// No description provided for @cashAdjustmentOutflow.
  ///
  /// In en, this message translates to:
  /// **'Money taken out'**
  String get cashAdjustmentOutflow;

  /// No description provided for @cashAdjustmentReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get cashAdjustmentReasonLabel;

  /// No description provided for @cashAdjustmentReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Owner capital added, drawer correction'**
  String get cashAdjustmentReasonHint;

  /// No description provided for @cashAdjustmentSaved.
  ///
  /// In en, this message translates to:
  /// **'Adjustment recorded.'**
  String get cashAdjustmentSaved;

  /// No description provided for @dailyCloseTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily cash closing'**
  String get dailyCloseTitle;

  /// No description provided for @dailyCloseExpected.
  ///
  /// In en, this message translates to:
  /// **'Expected cash'**
  String get dailyCloseExpected;

  /// No description provided for @dailyCloseCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted cash'**
  String get dailyCloseCounted;

  /// No description provided for @dailyCloseVarianceMatched.
  ///
  /// In en, this message translates to:
  /// **'Exact match'**
  String get dailyCloseVarianceMatched;

  /// No description provided for @dailyCloseVarianceExcess.
  ///
  /// In en, this message translates to:
  /// **'Excess'**
  String get dailyCloseVarianceExcess;

  /// No description provided for @dailyCloseVarianceShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get dailyCloseVarianceShort;

  /// No description provided for @dailyCloseDenominationsHeading.
  ///
  /// In en, this message translates to:
  /// **'Notes & coins'**
  String get dailyCloseDenominationsHeading;

  /// No description provided for @dailyCloseClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get dailyCloseClear;

  /// No description provided for @dailyCloseNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Closing note (optional)'**
  String get dailyCloseNoteLabel;

  /// No description provided for @dailyCloseNoteHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Verified at 9 PM before closing'**
  String get dailyCloseNoteHint;

  /// No description provided for @dailyCloseSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save cash closing'**
  String get dailyCloseSaveAction;

  /// No description provided for @dailyCloseSaved.
  ///
  /// In en, this message translates to:
  /// **'Daily cash closing saved.'**
  String get dailyCloseSaved;

  /// No description provided for @dailyCloseDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Counting cash records a daily snapshot only. It does not change your cash book balance.'**
  String get dailyCloseDisclaimer;

  /// No description provided for @dailyCloseRecordAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Record cash adjustment'**
  String get dailyCloseRecordAdjustment;

  /// No description provided for @dailyCloseRevision.
  ///
  /// In en, this message translates to:
  /// **'Rev #{number}'**
  String dailyCloseRevision(int number);

  /// No description provided for @dailyCloseHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent closings'**
  String get dailyCloseHistoryTitle;

  /// No description provided for @dailyCloseHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No saved closings yet.'**
  String get dailyCloseHistoryEmpty;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @reportsTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get reportsTabOverview;

  /// No description provided for @reportsTabOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get reportsTabOutstanding;

  /// No description provided for @reportsTabAging.
  ///
  /// In en, this message translates to:
  /// **'Aging'**
  String get reportsTabAging;

  /// No description provided for @reportsTabExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get reportsTabExpenses;

  /// No description provided for @reportsPeriodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get reportsPeriodToday;

  /// No description provided for @reportsPeriod7d.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get reportsPeriod7d;

  /// No description provided for @reportsPeriod30d.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get reportsPeriod30d;

  /// No description provided for @reportsPeriodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get reportsPeriodThisMonth;

  /// No description provided for @reportsPeriodAll.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get reportsPeriodAll;

  /// No description provided for @reportsCustomersFlow.
  ///
  /// In en, this message translates to:
  /// **'Customer credit & collections'**
  String get reportsCustomersFlow;

  /// No description provided for @reportsSuppliersFlow.
  ///
  /// In en, this message translates to:
  /// **'Supplier purchases & payments'**
  String get reportsSuppliersFlow;

  /// No description provided for @reportsCreditGiven.
  ///
  /// In en, this message translates to:
  /// **'Credit given'**
  String get reportsCreditGiven;

  /// No description provided for @reportsCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get reportsCollected;

  /// No description provided for @reportsPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get reportsPurchases;

  /// No description provided for @reportsPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get reportsPaid;

  /// No description provided for @reportsShopExpenses.
  ///
  /// In en, this message translates to:
  /// **'Shop expenses'**
  String get reportsShopExpenses;

  /// No description provided for @reportsOutstandingNone.
  ///
  /// In en, this message translates to:
  /// **'Everyone is settled right now.'**
  String get reportsOutstandingNone;

  /// No description provided for @reportsCustomerDuesHeading.
  ///
  /// In en, this message translates to:
  /// **'Customers owe you'**
  String get reportsCustomerDuesHeading;

  /// No description provided for @reportsCustomerAdvancesHeading.
  ///
  /// In en, this message translates to:
  /// **'Customer advances'**
  String get reportsCustomerAdvancesHeading;

  /// No description provided for @reportsSupplierDuesHeading.
  ///
  /// In en, this message translates to:
  /// **'You owe suppliers'**
  String get reportsSupplierDuesHeading;

  /// No description provided for @reportsSupplierAdvancesHeading.
  ///
  /// In en, this message translates to:
  /// **'Supplier advances'**
  String get reportsSupplierAdvancesHeading;

  /// No description provided for @reportsAgingBucket0To7.
  ///
  /// In en, this message translates to:
  /// **'0–7 days'**
  String get reportsAgingBucket0To7;

  /// No description provided for @reportsAgingBucket8To15.
  ///
  /// In en, this message translates to:
  /// **'8–15 days'**
  String get reportsAgingBucket8To15;

  /// No description provided for @reportsAgingBucket16To30.
  ///
  /// In en, this message translates to:
  /// **'16–30 days'**
  String get reportsAgingBucket16To30;

  /// No description provided for @reportsAgingBucketOver30.
  ///
  /// In en, this message translates to:
  /// **'Over 30 days'**
  String get reportsAgingBucketOver30;

  /// No description provided for @reportsAgingChargesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 open bill} other{{count} open bills}}'**
  String reportsAgingChargesCount(int count);

  /// No description provided for @reportsAgingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Aged by bill due date (or entry date when no due date was set).'**
  String get reportsAgingSubtitle;

  /// No description provided for @reportsAgingEmpty.
  ///
  /// In en, this message translates to:
  /// **'No open unpaid bills.'**
  String get reportsAgingEmpty;

  /// No description provided for @reportsExpensesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No expenses recorded in this period.'**
  String get reportsExpensesEmpty;

  /// No description provided for @reportsExpenseEntriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String reportsExpenseEntriesCount(int count);

  /// No description provided for @receiptStampPaid.
  ///
  /// In en, this message translates to:
  /// **'PAID'**
  String get receiptStampPaid;

  /// No description provided for @receiptStampCredit.
  ///
  /// In en, this message translates to:
  /// **'CREDIT BILL'**
  String get receiptStampCredit;

  /// No description provided for @receiptStampPurchase.
  ///
  /// In en, this message translates to:
  /// **'PURCHASE'**
  String get receiptStampPurchase;

  /// No description provided for @receiptStampExpense.
  ///
  /// In en, this message translates to:
  /// **'EXPENSE'**
  String get receiptStampExpense;

  /// No description provided for @receiptStampReversed.
  ///
  /// In en, this message translates to:
  /// **'REVERSED'**
  String get receiptStampReversed;

  /// No description provided for @receiptStampOpening.
  ///
  /// In en, this message translates to:
  /// **'OPENING'**
  String get receiptStampOpening;

  /// No description provided for @receiptStampAdjusted.
  ///
  /// In en, this message translates to:
  /// **'ADJUSTED'**
  String get receiptStampAdjusted;

  /// No description provided for @receiptStampTallied.
  ///
  /// In en, this message translates to:
  /// **'TALLIED'**
  String get receiptStampTallied;

  /// No description provided for @receiptStampExcess.
  ///
  /// In en, this message translates to:
  /// **'EXCESS'**
  String get receiptStampExcess;

  /// No description provided for @receiptStampShort.
  ///
  /// In en, this message translates to:
  /// **'SHORT'**
  String get receiptStampShort;

  /// No description provided for @receiptHeaderSlip.
  ///
  /// In en, this message translates to:
  /// **'Digital bill slip'**
  String get receiptHeaderSlip;

  /// No description provided for @receiptNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Slip #{id}'**
  String receiptNumberLabel(String id);

  /// No description provided for @actionCopyReceipt.
  ///
  /// In en, this message translates to:
  /// **'Copy bill slip'**
  String get actionCopyReceipt;

  /// No description provided for @receiptCopied.
  ///
  /// In en, this message translates to:
  /// **'Bill receipt copied — paste into WhatsApp or SMS.'**
  String get receiptCopied;

  /// No description provided for @actionCopyReminder.
  ///
  /// In en, this message translates to:
  /// **'Copy reminder'**
  String get actionCopyReminder;

  /// No description provided for @reminderCopied.
  ///
  /// In en, this message translates to:
  /// **'Payment reminder copied — paste into WhatsApp or SMS.'**
  String get reminderCopied;

  /// No description provided for @reminderTemplate.
  ///
  /// In en, this message translates to:
  /// **'Namaste {partyName}, your balance at {shopName} is {amount}. Thank you!'**
  String reminderTemplate(String partyName, String shopName, String amount);

  /// No description provided for @tooltipHideBalances.
  ///
  /// In en, this message translates to:
  /// **'Hide balances'**
  String get tooltipHideBalances;

  /// No description provided for @tooltipShowBalances.
  ///
  /// In en, this message translates to:
  /// **'Show balances'**
  String get tooltipShowBalances;

  /// No description provided for @homeOverdueTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 overdue bill} other{{count} overdue bills}}'**
  String homeOverdueTitle(int count);

  /// No description provided for @homeOverdueAction.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get homeOverdueAction;

  /// No description provided for @calculatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill calculator'**
  String get calculatorTitle;

  /// No description provided for @calculatorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open bill calculator'**
  String get calculatorTooltip;

  /// No description provided for @calculatorIncludeBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Add item breakdown to note'**
  String get calculatorIncludeBreakdown;

  /// No description provided for @calculatorUseAmount.
  ///
  /// In en, this message translates to:
  /// **'Use {amount}'**
  String calculatorUseAmount(String amount);

  /// No description provided for @calculatorEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap numbers to total a bill'**
  String get calculatorEmptyHint;

  /// No description provided for @khataBookLabel.
  ///
  /// In en, this message translates to:
  /// **'Bahi-Khata'**
  String get khataBookLabel;

  /// No description provided for @khataSupplierBookLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplier book'**
  String get khataSupplierBookLabel;

  /// No description provided for @zReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Day-end cash slip'**
  String get zReportTitle;

  /// No description provided for @settingsVisualStyle.
  ///
  /// In en, this message translates to:
  /// **'Visual style'**
  String get settingsVisualStyle;

  /// No description provided for @visualStyleNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get visualStyleNormal;

  /// No description provided for @visualStyleNormalHint.
  ///
  /// In en, this message translates to:
  /// **'Clean solid cards and crisp contrast'**
  String get visualStyleNormalHint;

  /// No description provided for @visualStyleGlass.
  ///
  /// In en, this message translates to:
  /// **'Liquid Glass'**
  String get visualStyleGlass;

  /// No description provided for @visualStyleGlassHint.
  ///
  /// In en, this message translates to:
  /// **'Frosted glass surfaces and floating dock'**
  String get visualStyleGlassHint;

  /// No description provided for @sampleDataTryAction.
  ///
  /// In en, this message translates to:
  /// **'Try with sample shop data'**
  String get sampleDataTryAction;

  /// No description provided for @sampleDataLoadTitle.
  ///
  /// In en, this message translates to:
  /// **'Load sample shop data'**
  String get sampleDataLoadTitle;

  /// No description provided for @sampleDataLoadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add example customers, bills, expenses and cash count'**
  String get sampleDataLoadSubtitle;

  /// No description provided for @sampleDataConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Load sample shop data?'**
  String get sampleDataConfirmTitle;

  /// No description provided for @sampleDataConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This adds example customers, suppliers, bills, shop expenses and a daily cash count so you can explore every screen offline. You can erase all data anytime from Reset app data.'**
  String get sampleDataConfirmBody;

  /// No description provided for @sampleDataConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Load sample data'**
  String get sampleDataConfirmAction;

  /// No description provided for @sampleDataLoadedMessage.
  ///
  /// In en, this message translates to:
  /// **'Sample shop data loaded — explore Home, Parties, Cash Book and Reports.'**
  String get sampleDataLoadedMessage;

  /// No description provided for @sampleDataLoading.
  ///
  /// In en, this message translates to:
  /// **'Setting up sample shop…'**
  String get sampleDataLoading;

  /// No description provided for @settingsThemeStudio.
  ///
  /// In en, this message translates to:
  /// **'Theme & appearance'**
  String get settingsThemeStudio;

  /// No description provided for @settingsBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get settingsBackground;

  /// No description provided for @bgThemeStudio.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get bgThemeStudio;

  /// No description provided for @bgThemePlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get bgThemePlain;

  /// No description provided for @bgThemeOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get bgThemeOcean;

  /// No description provided for @bgThemeEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get bgThemeEmerald;

  /// No description provided for @bgThemeSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get bgThemeSunset;

  /// No description provided for @bgThemeIris.
  ///
  /// In en, this message translates to:
  /// **'Iris'**
  String get bgThemeIris;

  /// No description provided for @bgThemeTitanium.
  ///
  /// In en, this message translates to:
  /// **'Titanium'**
  String get bgThemeTitanium;

  /// No description provided for @actionEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEditProfile;

  /// No description provided for @badgeOfflineOnly.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get badgeOfflineOnly;

  /// No description provided for @shopPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop card preview'**
  String get shopPreviewLabel;

  /// No description provided for @shopPreviewPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Your shop name'**
  String get shopPreviewPlaceholder;

  /// No description provided for @actionCopyStatement.
  ///
  /// In en, this message translates to:
  /// **'Copy statement'**
  String get actionCopyStatement;

  /// No description provided for @statementCopied.
  ///
  /// In en, this message translates to:
  /// **'Account statement copied — paste into WhatsApp or SMS.'**
  String get statementCopied;

  /// No description provided for @statementHeader.
  ///
  /// In en, this message translates to:
  /// **'{partyName} — Account statement'**
  String statementHeader(String partyName);

  /// No description provided for @statementBalanceLine.
  ///
  /// In en, this message translates to:
  /// **'Current balance: {amount} ({direction})'**
  String statementBalanceLine(String amount, String direction);

  /// No description provided for @statementRecentHeading.
  ///
  /// In en, this message translates to:
  /// **'Recent entries:'**
  String get statementRecentHeading;

  /// No description provided for @actionCopyShopCard.
  ///
  /// In en, this message translates to:
  /// **'Copy card'**
  String get actionCopyShopCard;

  /// No description provided for @shopCardCopied.
  ///
  /// In en, this message translates to:
  /// **'Shop card copied — paste into WhatsApp or SMS.'**
  String get shopCardCopied;

  /// No description provided for @profileDetailsProgress.
  ///
  /// In en, this message translates to:
  /// **'{filled} of {total} details'**
  String profileDetailsProgress(int filled, int total);

  /// No description provided for @profileSectionIdentity.
  ///
  /// In en, this message translates to:
  /// **'Shop identity'**
  String get profileSectionIdentity;

  /// No description provided for @spotlightTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick search'**
  String get spotlightTitle;

  /// No description provided for @spotlightSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search customers or suppliers…'**
  String get spotlightSearchHint;

  /// No description provided for @spotlightTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search parties'**
  String get spotlightTooltip;

  /// No description provided for @spotlightNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching customer or supplier'**
  String get spotlightNoMatches;

  /// No description provided for @spotlightEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add your first customer or supplier to search here.'**
  String get spotlightEmpty;

  /// No description provided for @quickAddCalculatorHint.
  ///
  /// In en, this message translates to:
  /// **'Total up items at the counter'**
  String get quickAddCalculatorHint;

  /// No description provided for @calculatorCopyTotal.
  ///
  /// In en, this message translates to:
  /// **'Copy total'**
  String get calculatorCopyTotal;

  /// No description provided for @calculatorCopied.
  ///
  /// In en, this message translates to:
  /// **'Bill total copied — paste anywhere.'**
  String get calculatorCopied;

  /// No description provided for @dailyCloseMatchExpected.
  ///
  /// In en, this message translates to:
  /// **'Match expected'**
  String get dailyCloseMatchExpected;

  /// No description provided for @dailyCloseCopySlip.
  ///
  /// In en, this message translates to:
  /// **'Copy cash slip'**
  String get dailyCloseCopySlip;

  /// No description provided for @dailyCloseSlipCopied.
  ///
  /// In en, this message translates to:
  /// **'Day-end cash slip copied — paste into WhatsApp or SMS.'**
  String get dailyCloseSlipCopied;

  /// No description provided for @reportsCopySummary.
  ///
  /// In en, this message translates to:
  /// **'Copy report'**
  String get reportsCopySummary;

  /// No description provided for @reportsSummaryCopied.
  ///
  /// In en, this message translates to:
  /// **'Report summary copied — paste into WhatsApp or SMS.'**
  String get reportsSummaryCopied;

  /// No description provided for @quickNoteGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get quickNoteGroceries;

  /// No description provided for @quickNoteRiceDal.
  ///
  /// In en, this message translates to:
  /// **'Rice & dal'**
  String get quickNoteRiceDal;

  /// No description provided for @quickNoteOilSpices.
  ///
  /// In en, this message translates to:
  /// **'Oil & spices'**
  String get quickNoteOilSpices;

  /// No description provided for @quickNoteMonthlyRation.
  ///
  /// In en, this message translates to:
  /// **'Monthly ration'**
  String get quickNoteMonthlyRation;

  /// No description provided for @quickNoteCounterCash.
  ///
  /// In en, this message translates to:
  /// **'Counter cash'**
  String get quickNoteCounterCash;

  /// No description provided for @quickNoteUpiPayment.
  ///
  /// In en, this message translates to:
  /// **'UPI payment'**
  String get quickNoteUpiPayment;

  /// No description provided for @quickNotePartPayment.
  ///
  /// In en, this message translates to:
  /// **'Part payment'**
  String get quickNotePartPayment;

  /// No description provided for @quickNoteFullSettlement.
  ///
  /// In en, this message translates to:
  /// **'Full settlement'**
  String get quickNoteFullSettlement;

  /// No description provided for @quickNoteWholesaleStock.
  ///
  /// In en, this message translates to:
  /// **'Wholesale stock'**
  String get quickNoteWholesaleStock;

  /// No description provided for @quickNoteBeverages.
  ///
  /// In en, this message translates to:
  /// **'Beverages & snacks'**
  String get quickNoteBeverages;

  /// No description provided for @quickNoteBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get quickNoteBankTransfer;

  /// No description provided for @homeReceiptAction.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get homeReceiptAction;

  /// No description provided for @homeTodayCollectedPct.
  ///
  /// In en, this message translates to:
  /// **'{percent}% collected today'**
  String homeTodayCollectedPct(int percent);

  /// No description provided for @homeDrawerTallied.
  ///
  /// In en, this message translates to:
  /// **'Tallied'**
  String get homeDrawerTallied;

  /// No description provided for @homeDrawerShort.
  ///
  /// In en, this message translates to:
  /// **'Short {amount}'**
  String homeDrawerShort(String amount);

  /// No description provided for @homeDrawerExcess.
  ///
  /// In en, this message translates to:
  /// **'Excess {amount}'**
  String homeDrawerExcess(String amount);

  /// No description provided for @homeDrawerNotClosed.
  ///
  /// In en, this message translates to:
  /// **'Close cash'**
  String get homeDrawerNotClosed;

  /// No description provided for @homeNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get homeNeedsAttention;

  /// No description provided for @homeAttentionCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String homeAttentionCount(int count);

  /// No description provided for @homeAlertOverdueDays.
  ///
  /// In en, this message translates to:
  /// **'{days}d overdue'**
  String homeAlertOverdueDays(int days);

  /// No description provided for @homeAlertDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get homeAlertDueToday;

  /// No description provided for @homeAlertDueInDays.
  ///
  /// In en, this message translates to:
  /// **'Due in {days}d'**
  String homeAlertDueInDays(int days);

  /// No description provided for @homeAlertCreditLimitUsed.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of limit'**
  String homeAlertCreditLimitUsed(int percent);

  /// No description provided for @homeAlertBillsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bill} other{{count} bills}}'**
  String homeAlertBillsCount(int count);

  /// No description provided for @homeActionRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind'**
  String get homeActionRemind;

  /// No description provided for @homeActionCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect'**
  String get homeActionCollect;

  /// No description provided for @homeActionPayNow.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get homeActionPayNow;

  /// No description provided for @homeActionOpenKhata.
  ///
  /// In en, this message translates to:
  /// **'Open Khata'**
  String get homeActionOpenKhata;

  /// No description provided for @homePulseTitle.
  ///
  /// In en, this message translates to:
  /// **'7-day pulse'**
  String get homePulseTitle;

  /// No description provided for @homePulseCreditAndCollected.
  ///
  /// In en, this message translates to:
  /// **'Credit & collected'**
  String get homePulseCreditAndCollected;

  /// No description provided for @homePulseExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get homePulseExpenses;

  /// No description provided for @homePulseCopyBrief.
  ///
  /// In en, this message translates to:
  /// **'Copy brief'**
  String get homePulseCopyBrief;

  /// No description provided for @homeDailyBriefCopied.
  ///
  /// In en, this message translates to:
  /// **'Daily shop brief copied — paste into WhatsApp or SMS.'**
  String get homeDailyBriefCopied;

  /// No description provided for @homeFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get homeFilterAll;

  /// No description provided for @homeFilterCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get homeFilterCredit;

  /// No description provided for @homeFilterPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get homeFilterPayments;

  /// No description provided for @homeFilterPurchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get homeFilterPurchases;

  /// No description provided for @homeFilterExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get homeFilterExpenses;

  /// No description provided for @homeFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching recent entries'**
  String get homeFilterEmpty;

  /// No description provided for @homeHeroPartiesDue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All clear} =1{1 party due} other{{count} parties due}}'**
  String homeHeroPartiesDue(int count);

  /// No description provided for @homeHeroCashLabel.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get homeHeroCashLabel;

  /// No description provided for @homeHeroBankLabel.
  ///
  /// In en, this message translates to:
  /// **'Bank & UPI'**
  String get homeHeroBankLabel;

  /// No description provided for @homeBriefHeader.
  ///
  /// In en, this message translates to:
  /// **'{shopName} — Daily summary ({date})'**
  String homeBriefHeader(String shopName, String date);

  /// No description provided for @homeBriefTodayLine.
  ///
  /// In en, this message translates to:
  /// **'Today: Credit {credit} | Collected {collected} | Expenses {expenses}'**
  String homeBriefTodayLine(String credit, String collected, String expenses);

  /// No description provided for @homeBriefBalancesLine.
  ///
  /// In en, this message translates to:
  /// **'Customers owe: {customersOwed} | Suppliers due: {suppliersOwed}'**
  String homeBriefBalancesLine(String customersOwed, String suppliersOwed);

  /// No description provided for @homeBriefDrawerLine.
  ///
  /// In en, this message translates to:
  /// **'Cash in drawer: {cash} | Bank & UPI: {bank}'**
  String homeBriefDrawerLine(String cash, String bank);

  /// No description provided for @homeBriefOverdueLine.
  ///
  /// In en, this message translates to:
  /// **'Overdue customer bills: {count} ({amount})'**
  String homeBriefOverdueLine(int count, String amount);

  /// No description provided for @reportsCollectionRate.
  ///
  /// In en, this message translates to:
  /// **'{percent}% collected'**
  String reportsCollectionRate(int percent);

  /// No description provided for @moreCustomersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} customers'**
  String moreCustomersCount(int count);

  /// No description provided for @moreSuppliersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} suppliers'**
  String moreSuppliersCount(int count);

  /// No description provided for @moreActionDailyBrief.
  ///
  /// In en, this message translates to:
  /// **'Daily brief'**
  String get moreActionDailyBrief;

  /// No description provided for @billStyleTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill template'**
  String get billStyleTitle;

  /// No description provided for @billStyleThermal.
  ///
  /// In en, this message translates to:
  /// **'Thermal'**
  String get billStyleThermal;

  /// No description provided for @billStyleExecutive.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get billStyleExecutive;

  /// No description provided for @billStyleHeritage.
  ///
  /// In en, this message translates to:
  /// **'Khata'**
  String get billStyleHeritage;

  /// No description provided for @billReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill ready to share'**
  String get billReadyTitle;

  /// No description provided for @billTypeCredit.
  ///
  /// In en, this message translates to:
  /// **'Credit bill'**
  String get billTypeCredit;

  /// No description provided for @billTypePaymentReceipt.
  ///
  /// In en, this message translates to:
  /// **'Payment receipt'**
  String get billTypePaymentReceipt;

  /// No description provided for @billTypePurchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase voucher'**
  String get billTypePurchase;

  /// No description provided for @billTypeSupplierPayment.
  ///
  /// In en, this message translates to:
  /// **'Supplier payment slip'**
  String get billTypeSupplierPayment;

  /// No description provided for @billTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense voucher'**
  String get billTypeExpense;

  /// No description provided for @billTypeOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening balance slip'**
  String get billTypeOpening;

  /// No description provided for @billTypeReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversal voucher'**
  String get billTypeReversal;

  /// No description provided for @billVoucherLabel.
  ///
  /// In en, this message translates to:
  /// **'Voucher'**
  String get billVoucherLabel;

  /// No description provided for @billCustomerAccount.
  ///
  /// In en, this message translates to:
  /// **'Customer account'**
  String get billCustomerAccount;

  /// No description provided for @billSupplierAccount.
  ///
  /// In en, this message translates to:
  /// **'Supplier account'**
  String get billSupplierAccount;

  /// No description provided for @billModeCash.
  ///
  /// In en, this message translates to:
  /// **'Paid in cash'**
  String get billModeCash;

  /// No description provided for @billModeUpi.
  ///
  /// In en, this message translates to:
  /// **'Paid online · UPI'**
  String get billModeUpi;

  /// No description provided for @billModeBank.
  ///
  /// In en, this message translates to:
  /// **'Paid online · Bank'**
  String get billModeBank;

  /// No description provided for @billModeCredit.
  ///
  /// In en, this message translates to:
  /// **'On credit'**
  String get billModeCredit;

  /// No description provided for @billRefLabel.
  ///
  /// In en, this message translates to:
  /// **'Ref / UTR'**
  String get billRefLabel;

  /// No description provided for @billRefHintPayment.
  ///
  /// In en, this message translates to:
  /// **'UTR / UPI transaction ID (optional)'**
  String get billRefHintPayment;

  /// No description provided for @billRefHintCharge.
  ///
  /// In en, this message translates to:
  /// **'Bill / slip number (optional)'**
  String get billRefHintCharge;

  /// No description provided for @billPreviousBalance.
  ///
  /// In en, this message translates to:
  /// **'Previous balance'**
  String get billPreviousBalance;

  /// No description provided for @billThisEntry.
  ///
  /// In en, this message translates to:
  /// **'This entry'**
  String get billThisEntry;

  /// No description provided for @billClosingBalance.
  ///
  /// In en, this message translates to:
  /// **'Closing balance'**
  String get billClosingBalance;

  /// No description provided for @billSettledBills.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Settled 1 open bill ({amount})} other{Settled {count} open bills ({amount})}}'**
  String billSettledBills(int count, String amount);

  /// No description provided for @billStampPaidCash.
  ///
  /// In en, this message translates to:
  /// **'PAID · CASH'**
  String get billStampPaidCash;

  /// No description provided for @billStampPaidOnline.
  ///
  /// In en, this message translates to:
  /// **'PAID · ONLINE'**
  String get billStampPaidOnline;

  /// No description provided for @billStampCreditDue.
  ///
  /// In en, this message translates to:
  /// **'CREDIT BILL'**
  String get billStampCreditDue;

  /// No description provided for @billStampSettled.
  ///
  /// In en, this message translates to:
  /// **'SETTLED'**
  String get billStampSettled;

  /// No description provided for @billStampReversed.
  ///
  /// In en, this message translates to:
  /// **'REVERSED'**
  String get billStampReversed;

  /// No description provided for @billItemsHeading.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get billItemsHeading;

  /// No description provided for @billFooterThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your business!'**
  String get billFooterThanks;

  /// No description provided for @billFooterVerified.
  ///
  /// In en, this message translates to:
  /// **'Recorded locally on Smart Khata'**
  String get billFooterVerified;

  /// No description provided for @billAuthorizedBy.
  ///
  /// In en, this message translates to:
  /// **'Authorized by {owner}'**
  String billAuthorizedBy(String owner);

  /// No description provided for @actionSendWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Send on WhatsApp'**
  String get actionSendWhatsApp;

  /// No description provided for @actionShareBill.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get actionShareBill;

  /// No description provided for @actionSaveBillImage.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSaveBillImage;

  /// No description provided for @actionCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get actionCopyText;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @actionCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get actionCall;

  /// No description provided for @actionShareStatement.
  ///
  /// In en, this message translates to:
  /// **'Share statement'**
  String get actionShareStatement;

  /// No description provided for @statementCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Account statement'**
  String get statementCardTitle;

  /// No description provided for @shareOpeningWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Opening WhatsApp with your bill…'**
  String get shareOpeningWhatsApp;

  /// No description provided for @shareSheetOpened.
  ///
  /// In en, this message translates to:
  /// **'Share options opened.'**
  String get shareSheetOpened;

  /// No description provided for @billImageSaved.
  ///
  /// In en, this message translates to:
  /// **'Bill image saved to Photos (Pictures/SmartKhata).'**
  String get billImageSaved;

  /// No description provided for @billImageSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save bill image right now.'**
  String get billImageSaveFailed;

  /// No description provided for @reportsPaymentSplitTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash vs. Online register'**
  String get reportsPaymentSplitTitle;

  /// No description provided for @reportsMoneyIn.
  ///
  /// In en, this message translates to:
  /// **'Money received'**
  String get reportsMoneyIn;

  /// No description provided for @reportsMoneyOut.
  ///
  /// In en, this message translates to:
  /// **'Money paid out'**
  String get reportsMoneyOut;

  /// No description provided for @reportsChannelCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get reportsChannelCash;

  /// No description provided for @reportsChannelUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get reportsChannelUpi;

  /// No description provided for @reportsChannelBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get reportsChannelBank;

  /// No description provided for @reportsShareSummary.
  ///
  /// In en, this message translates to:
  /// **'Share report'**
  String get reportsShareSummary;

  /// No description provided for @shopUpiIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop UPI ID'**
  String get shopUpiIdLabel;

  /// No description provided for @shopUpiIdHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional (e.g. yourshop@upi). Adds a scan-to-pay QR on unpaid bills & standee.'**
  String get shopUpiIdHelper;

  /// No description provided for @shopUpiIdInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid UPI ID like name@bank.'**
  String get shopUpiIdInvalid;

  /// No description provided for @shopUpiQrActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'UPI QR ready on bills & counter standee'**
  String get shopUpiQrActiveBadge;

  /// No description provided for @upiQrTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop UPI QR'**
  String get upiQrTitle;

  /// No description provided for @upiQrActionPill.
  ///
  /// In en, this message translates to:
  /// **'UPI QR'**
  String get upiQrActionPill;

  /// No description provided for @upiQrPayPill.
  ///
  /// In en, this message translates to:
  /// **'Pay QR'**
  String get upiQrPayPill;

  /// No description provided for @upiQrScanToPay.
  ///
  /// In en, this message translates to:
  /// **'Scan to pay via UPI'**
  String get upiQrScanToPay;

  /// No description provided for @upiQrScanToPayAmount.
  ///
  /// In en, this message translates to:
  /// **'Scan to pay {amount} via UPI'**
  String upiQrScanToPayAmount(String amount);

  /// No description provided for @upiQrSetPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your shop UPI ID'**
  String get upiQrSetPromptTitle;

  /// No description provided for @upiQrSetPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Save your shop UPI ID once to show a counter QR standee and print scan-to-pay codes on unpaid credit bills.'**
  String get upiQrSetPromptBody;

  /// No description provided for @upiQrSetNow.
  ///
  /// In en, this message translates to:
  /// **'Add UPI ID'**
  String get upiQrSetNow;

  /// No description provided for @upiQrAmountHint.
  ///
  /// In en, this message translates to:
  /// **'Custom amount (optional)'**
  String get upiQrAmountHint;

  /// No description provided for @upiQrClearAmount.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get upiQrClearAmount;

  /// No description provided for @upiQrCopied.
  ///
  /// In en, this message translates to:
  /// **'UPI ID copied.'**
  String get upiQrCopied;

  /// No description provided for @upiQrRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record UPI payment'**
  String get upiQrRecordPayment;

  /// No description provided for @upiQrShareCaption.
  ///
  /// In en, this message translates to:
  /// **'Pay {shopName} via UPI ({upiId})'**
  String upiQrShareCaption(String shopName, String upiId);

  /// No description provided for @upiQrShareCaptionAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} to {shopName} via UPI ({upiId})'**
  String upiQrShareCaptionAmount(String amount, String shopName, String upiId);

  /// No description provided for @upiQrSaved.
  ///
  /// In en, this message translates to:
  /// **'UPI QR card saved to Photos (Pictures/SmartKhata).'**
  String get upiQrSaved;

  /// No description provided for @vaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & export vault'**
  String get vaultTitle;

  /// No description provided for @vaultSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Offline backups, verified restore & CSV'**
  String get vaultSubtitle;

  /// No description provided for @vaultHealthNever.
  ///
  /// In en, this message translates to:
  /// **'No backup created yet'**
  String get vaultHealthNever;

  /// No description provided for @vaultHealthNeverHint.
  ///
  /// In en, this message translates to:
  /// **'Create an offline backup file so your ledger stays safe if you change phones.'**
  String get vaultHealthNeverHint;

  /// No description provided for @vaultHealthBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Last backed up {date}'**
  String vaultHealthBackedUp(String date);

  /// No description provided for @vaultRecordsSummary.
  ///
  /// In en, this message translates to:
  /// **'{parties} parties · {entries} entries · {closings} closings'**
  String vaultRecordsSummary(int parties, int entries, int closings);

  /// No description provided for @vaultActionBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up shop now'**
  String get vaultActionBackupNow;

  /// No description provided for @vaultActionShareLast.
  ///
  /// In en, this message translates to:
  /// **'Share backup file'**
  String get vaultActionShareLast;

  /// No description provided for @vaultActionRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get vaultActionRestore;

  /// No description provided for @vaultActionExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV for accountant'**
  String get vaultActionExportCsv;

  /// No description provided for @vaultCsvSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Excel & Tally-ready register with UTRs, modes & exact rupees'**
  String get vaultCsvSubtitle;

  /// No description provided for @vaultHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Backup history'**
  String get vaultHistoryHeading;

  /// No description provided for @vaultHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your verified local backups will appear here.'**
  String get vaultHistoryEmpty;

  /// No description provided for @vaultChecksumTag.
  ///
  /// In en, this message translates to:
  /// **'Check {code}'**
  String vaultChecksumTag(String code);

  /// No description provided for @vaultBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved to Downloads/SmartKhata ({fileName}).'**
  String vaultBackupSaved(String fileName);

  /// No description provided for @vaultBackupReadyShare.
  ///
  /// In en, this message translates to:
  /// **'Backup ready — choose where to save or share.'**
  String get vaultBackupReadyShare;

  /// No description provided for @vaultCsvSaved.
  ///
  /// In en, this message translates to:
  /// **'Accountant CSV saved to Downloads/SmartKhata ({count} rows).'**
  String vaultCsvSaved(int count);

  /// No description provided for @vaultCsvEmpty.
  ///
  /// In en, this message translates to:
  /// **'No entries found to export yet.'**
  String get vaultCsvEmpty;

  /// No description provided for @vaultRestoreInvalid.
  ///
  /// In en, this message translates to:
  /// **'That file is not a valid Smart Khata backup.'**
  String get vaultRestoreInvalid;

  /// No description provided for @vaultRestorePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this shop backup?'**
  String get vaultRestorePreviewTitle;

  /// No description provided for @vaultRestorePreviewBody.
  ///
  /// In en, this message translates to:
  /// **'This replaces all current data on this phone with the backup below and restarts the app.'**
  String get vaultRestorePreviewBody;

  /// No description provided for @vaultRestoreShopLabel.
  ///
  /// In en, this message translates to:
  /// **'Shop in backup'**
  String get vaultRestoreShopLabel;

  /// No description provided for @vaultRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get vaultRestoreConfirm;

  /// No description provided for @vaultRestoreDone.
  ///
  /// In en, this message translates to:
  /// **'Backup restored.'**
  String get vaultRestoreDone;

  /// No description provided for @auditTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop audit trail'**
  String get auditTitle;

  /// No description provided for @auditSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reversals, cash adjustments & ledger log'**
  String get auditSubtitle;

  /// No description provided for @auditEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No audit events yet'**
  String get auditEmptyTitle;

  /// No description provided for @auditEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Reversals, cash adjustments, opening balances, and shop changes are logged here permanently.'**
  String get auditEmptyBody;

  /// No description provided for @auditActionShopCreated.
  ///
  /// In en, this message translates to:
  /// **'Shop created'**
  String get auditActionShopCreated;

  /// No description provided for @auditActionShopUpdated.
  ///
  /// In en, this message translates to:
  /// **'Shop profile updated'**
  String get auditActionShopUpdated;

  /// No description provided for @auditActionPartyCreated.
  ///
  /// In en, this message translates to:
  /// **'Party added'**
  String get auditActionPartyCreated;

  /// No description provided for @auditActionPartyUpdated.
  ///
  /// In en, this message translates to:
  /// **'Party updated'**
  String get auditActionPartyUpdated;

  /// No description provided for @auditActionPartyArchived.
  ///
  /// In en, this message translates to:
  /// **'Party archived'**
  String get auditActionPartyArchived;

  /// No description provided for @auditActionPartyReactivated.
  ///
  /// In en, this message translates to:
  /// **'Party reactivated'**
  String get auditActionPartyReactivated;

  /// No description provided for @auditActionOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance posted'**
  String get auditActionOpeningBalance;

  /// No description provided for @auditActionReversed.
  ///
  /// In en, this message translates to:
  /// **'Entry reversed'**
  String get auditActionReversed;

  /// No description provided for @auditActionCashAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Cash drawer adjusted'**
  String get auditActionCashAdjusted;

  /// No description provided for @auditActionCategoryArchived.
  ///
  /// In en, this message translates to:
  /// **'Expense category archived'**
  String get auditActionCategoryArchived;

  /// No description provided for @auditActionOther.
  ///
  /// In en, this message translates to:
  /// **'Recorded action'**
  String get auditActionOther;

  /// No description provided for @searchUniversalHint.
  ///
  /// In en, this message translates to:
  /// **'Search party, UTR, bill no., note or ₹…'**
  String get searchUniversalHint;

  /// No description provided for @searchTabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchTabAll;

  /// No description provided for @searchTabParties.
  ///
  /// In en, this message translates to:
  /// **'Parties'**
  String get searchTabParties;

  /// No description provided for @searchTabBills.
  ///
  /// In en, this message translates to:
  /// **'Bills & UTRs'**
  String get searchTabBills;

  /// No description provided for @searchSectionParties.
  ///
  /// In en, this message translates to:
  /// **'Parties'**
  String get searchSectionParties;

  /// No description provided for @searchSectionBills.
  ///
  /// In en, this message translates to:
  /// **'Matching bills & payments'**
  String get searchSectionBills;

  /// No description provided for @searchNoBillsHint.
  ///
  /// In en, this message translates to:
  /// **'Try a UTR number, bill ref (e.g. BILL-104), note, or rupee amount.'**
  String get searchNoBillsHint;

  /// No description provided for @closingProofTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily closing slip'**
  String get closingProofTitle;

  /// No description provided for @closingShareProof.
  ///
  /// In en, this message translates to:
  /// **'Share closing slip'**
  String get closingShareProof;

  /// No description provided for @closingStampTallied.
  ///
  /// In en, this message translates to:
  /// **'TALLIED'**
  String get closingStampTallied;

  /// No description provided for @closingStampShort.
  ///
  /// In en, this message translates to:
  /// **'CASH SHORT'**
  String get closingStampShort;

  /// No description provided for @closingStampOver.
  ///
  /// In en, this message translates to:
  /// **'CASH OVER'**
  String get closingStampOver;

  /// No description provided for @closingDenominationsHeading.
  ///
  /// In en, this message translates to:
  /// **'Cash count breakdown'**
  String get closingDenominationsHeading;

  /// No description provided for @closingCoinsLine.
  ///
  /// In en, this message translates to:
  /// **'Coins'**
  String get closingCoinsLine;

  /// No description provided for @closingTapToViewProof.
  ///
  /// In en, this message translates to:
  /// **'Tap any closing to view & share proof slip'**
  String get closingTapToViewProof;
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
      <String>['en', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
