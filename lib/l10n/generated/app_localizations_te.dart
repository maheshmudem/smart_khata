// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class AppLocalizationsTe extends AppLocalizations {
  AppLocalizationsTe([String locale = 'te']) : super(locale);

  @override
  String get appTitle => 'స్మార్ట్ ఖాతా';

  @override
  String get navHome => 'హోమ్';

  @override
  String get navParties => 'ఖాతాలు';

  @override
  String get navQuickAdd => 'జోడించు';

  @override
  String get navReports => 'రిపోర్టులు';

  @override
  String get navMore => 'మరిన్ని';

  @override
  String get actionSave => 'సేవ్ చేయి';

  @override
  String get actionCancel => 'రద్దు';

  @override
  String get actionRetry => 'మళ్లీ ప్రయత్నించు';

  @override
  String get actionContinue => 'కొనసాగించు';

  @override
  String get actionClose => 'మూసివేయి';

  @override
  String get actionDiscard => 'వదిలేయి';

  @override
  String get actionKeepEditing => 'మార్పులు కొనసాగించు';

  @override
  String get balanceCustomerOwes => 'కస్టమర్ బాకీ';

  @override
  String get balanceCustomerAdvance => 'కస్టమర్ అడ్వాన్స్';

  @override
  String get balanceYouOweSupplier => 'సరఫరాదారుకు మీరు చెల్లించాల్సింది';

  @override
  String get balanceSupplierAdvance => 'సరఫరాదారు వద్ద మీ అడ్వాన్స్';

  @override
  String get balanceSettled => 'బాకీ లేదు';

  @override
  String get amountLabel => 'మొత్తం';

  @override
  String amountSemantics(String label, String amount) {
    return '$label: $amount';
  }

  @override
  String get validationRequired => 'ఇది తప్పనిసరి.';

  @override
  String get validationAmountPositive =>
      'సున్నా కంటే ఎక్కువ మొత్తం నమోదు చేయండి.';

  @override
  String get validationAmountInvalid =>
      'రూపాయల్లో మొత్తం నమోదు చేయండి, అవసరమైతే పైసలతో. ఉదాహరణ: 150.50';

  @override
  String get validationAmountTooLarge => 'ఈ మొత్తం చాలా ఎక్కువ.';

  @override
  String get validationInvalidPhone => 'సరైన మొబైల్ నంబర్ నమోదు చేయండి.';

  @override
  String get validationSplitMismatch =>
      'చెల్లింపు భాగాల మొత్తం అందిన మొత్తానికి సమానంగా ఉండాలి.';

  @override
  String get validationEndBeforeStart =>
      'ముగింపు తేదీ ప్రారంభ తేదీ కంటే ముందు ఉండకూడదు.';

  @override
  String get errorSaveFailed =>
      'ఈ ఎంట్రీ సేవ్ కాలేదు. మీరు నమోదు చేసిన వివరాలు ఇక్కడే ఉన్నాయి. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorLoadFailed =>
      'మీ రికార్డులు చూపించలేకపోయాం. ఏదీ మారలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorStorageFull =>
      'ఈ ఫోన్‌లో ఖాళీ స్థలం లేదు. ఏదీ సేవ్ కాలేదు. కొంత స్థలం ఖాళీ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorAlreadySaved => 'ఈ ఎంట్రీ ఇప్పటికే సేవ్ అయింది.';

  @override
  String get errorNotFound => 'ఈ రికార్డు ఇప్పుడు అందుబాటులో లేదు.';

  @override
  String get errorUnexpected =>
      'ఏదో పొరపాటు జరిగింది. ఏదీ మారలేదు. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get errorSectionUnavailable => 'స్క్రీన్‌లోని ఈ భాగం చూపించలేకపోయాం.';

  @override
  String get errorStartupTitle => 'స్మార్ట్ ఖాతా మీ రికార్డులను తెరవలేకపోయింది';

  @override
  String get errorStartupBody =>
      'మీ రికార్డులు మారలేదు. యాప్‌ను మూసి మళ్లీ తెరవండి. యాప్‌ను అన్‌ఇన్‌స్టాల్ చేయవద్దు: బ్యాకప్ చేయని రికార్డులు పోతాయి.';

  @override
  String get discardTitle => 'నమోదు చేసినది వదిలేయాలా?';

  @override
  String get discardBody => 'ఇది ఇంకా సేవ్ కాలేదు.';

  @override
  String get loadingLabel => 'లోడ్ అవుతోంది';

  @override
  String get offlineReady => 'ఇంటర్నెట్ లేకుండా పనిచేస్తుంది';

  @override
  String get languageTitle => 'మీ భాషను ఎంచుకోండి';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTelugu => 'తెలుగు';

  @override
  String get settingsLanguage => 'భాష';

  @override
  String get quickAddTitle => 'ఎంట్రీ జోడించండి';

  @override
  String get quickAddGiveCredit => 'కస్టమర్‌కు అప్పు ఇవ్వండి';

  @override
  String get quickAddGiveCreditHint =>
      'కస్టమర్ సరుకు తీసుకుని తర్వాత చెల్లిస్తారు';

  @override
  String get quickAddReceivePayment => 'కస్టమర్ చెల్లింపు తీసుకోండి';

  @override
  String get quickAddReceivePaymentHint => 'కస్టమర్ మీకు డబ్బు చెల్లిస్తారు';

  @override
  String get quickAddSupplierPurchase => 'సరఫరాదారు కొనుగోలు జోడించండి';

  @override
  String get quickAddSupplierPurchaseHint =>
      'మీరు సరఫరాదారు నుంచి సరుకు తీసుకుని తర్వాత చెల్లిస్తారు';

  @override
  String get quickAddPaySupplier => 'సరఫరాదారుకు చెల్లించండి';

  @override
  String get quickAddPaySupplierHint => 'మీరు సరఫరాదారుకు డబ్బు చెల్లిస్తారు';

  @override
  String get quickAddExpense => 'దుకాణం ఖర్చు జోడించండి';

  @override
  String get quickAddExpenseHint => 'అద్దె, కరెంటు, రవాణా మరియు ఇతర ఖర్చులు';

  @override
  String get quickAddCashCount => 'నగదు లెక్క / రోజు ముగింపు';

  @override
  String get quickAddCashCountHint =>
      'గల్లాలోని నగదు లెక్కించి రోజును ముగించండి';

  @override
  String get featureNotReadyTitle => 'ఈ బిల్డ్‌లో అందుబాటులో లేదు';

  @override
  String get featureNotReadyBody => 'ఈ స్క్రీన్ తర్వాతి బిల్డ్‌లో వస్తుంది.';

  @override
  String get badgeComingSoon => 'త్వరలో';

  @override
  String get comingSoonMessage =>
      'ఇది తర్వాతి అప్‌డేట్‌లో వస్తుంది. ఏదీ నమోదు కాలేదు.';

  @override
  String get actionClearSearch => 'వెతుకుట తొలగించు';

  @override
  String get actionEdit => 'మార్చు';

  @override
  String get actionSaveAnyway => 'అయినా సేవ్ చేయి';

  @override
  String get actionOpenDashboard => 'డాష్‌బోర్డ్ తెరవండి';

  @override
  String get tooltipMoreActions => 'మరిన్ని చర్యలు';

  @override
  String get errorPartyArchived =>
      'ఈ ఖాతాదారు ఆర్కైవ్ చేయబడ్డారు. ఎంట్రీలు జోడించడానికి మళ్లీ యాక్టివ్ చేయండి.';

  @override
  String get errorOpeningBalanceExists =>
      'ఈ ఖాతాకు ప్రారంభ బాకీ ఇప్పటికే నమోదైంది.';

  @override
  String onboardingStep(int current, int total) {
    return '$total లో దశ $current';
  }

  @override
  String get languageSubtitle => 'దీన్ని తర్వాత \'మరిన్ని\' నుండి మార్చవచ్చు.';

  @override
  String get shopSetupTitle => 'మీ దుకాణం వివరాలు';

  @override
  String get shopSetupSubtitle =>
      'దుకాణం పేరు మాత్రమే అవసరం. మిగతావి తర్వాత జోడించవచ్చు.';

  @override
  String get shopContactSection => 'సంప్రదింపు వివరాలు (ఐచ్ఛికం)';

  @override
  String get shopNameLabel => 'దుకాణం పేరు';

  @override
  String get ownerNameLabel => 'యజమాని పేరు';

  @override
  String get phoneLabel => 'మొబైల్ నంబర్';

  @override
  String get addressLabel => 'చిరునామా';

  @override
  String get localityLabel => 'ప్రాంతం';

  @override
  String get currencyLabel => 'కరెన్సీ';

  @override
  String get currencyValue => 'భారతీయ రూపాయి (₹)';

  @override
  String get openingCashLabel => 'ఇప్పుడు గల్లాలో ఉన్న నగదు';

  @override
  String get openingCashHelper => 'ఐచ్ఛికం. మీ నగదు పుస్తకానికి ప్రారంభ నగదు.';

  @override
  String get setupCompleteTitle => 'మీ దుకాణం సిద్ధం';

  @override
  String get setupCompleteStorage =>
      'మీ రికార్డులు ఈ ఫోన్‌లో మాత్రమే ఉంటాయి, ఇంకెక్కడికీ కాపీ కావు.';

  @override
  String get setupCompleteBackup =>
      'ఫైల్‌కు బ్యాకప్ తర్వాతి అప్‌డేట్‌లో వస్తుంది. అప్పటివరకు ఈ ఫోన్ పోయినా లేదా రీసెట్ అయినా రికార్డులు తిరిగి రావు.';

  @override
  String get setupCompleteOffline => 'అన్నీ ఇంటర్నెట్ లేకుండానే పనిచేస్తాయి.';

  @override
  String get homeWelcome => 'స్వాగతం';

  @override
  String get homeCustomersOweYou => 'కస్టమర్లు మీకు బాకీ';

  @override
  String get homeYouOweSuppliers => 'మీరు సరఫరాదారులకు బాకీ';

  @override
  String homeAdvanceNote(String amount) {
    return 'అడ్వాన్స్ $amount';
  }

  @override
  String get roleCustomers => 'కస్టమర్లు';

  @override
  String get roleSuppliers => 'సరఫరాదారులు';

  @override
  String get roleCustomer => 'కస్టమర్';

  @override
  String get roleSupplier => 'సరఫరాదారు';

  @override
  String get statAdvance => 'అడ్వాన్స్';

  @override
  String get statWithDues => 'బాకీ ఉన్నవారు';

  @override
  String get homeToday => 'ఈ రోజు';

  @override
  String get todayCredit => 'ఇచ్చిన అప్పు';

  @override
  String get todayCollected => 'వసూలైనది';

  @override
  String get todayExpenses => 'ఖర్చులు';

  @override
  String get homeQuickActions => 'త్వరిత పనులు';

  @override
  String get homeRecentActivity => 'ఇటీవలి ఎంట్రీలు';

  @override
  String get homeNoActivity =>
      'ఇంకా ఎంట్రీలు లేవు. ప్రారంభ బాకీలు ఇక్కడ కనిపిస్తాయి; అప్పు, చెల్లింపులు తర్వాతి అప్‌డేట్‌లో వస్తాయి.';

  @override
  String get homeEmptyTitle => 'మీ మొదటి కస్టమర్‌ను జోడించండి';

  @override
  String get homeEmptyBody =>
      'అప్పుపై కొనేవారిని, మీరు కొనే సరఫరాదారులను జోడించండి. వారి బాకీలు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get backupWarningTitle => 'ఇంకా బ్యాకప్ ఎగుమతి చేయలేదు';

  @override
  String get backupWarningBody =>
      'రికార్డులు ఈ ఫోన్‌లో మాత్రమే ఉన్నాయి. ఫైల్‌కు బ్యాకప్ తర్వాతి అప్‌డేట్‌లో వస్తుంది.';

  @override
  String get actionAddCustomer => 'కస్టమర్‌ను జోడించు';

  @override
  String get actionAddSupplier => 'సరఫరాదారును జోడించు';

  @override
  String get actionGiveCredit => 'అప్పు ఇవ్వండి';

  @override
  String get actionReceivePayment => 'చెల్లింపు తీసుకోండి';

  @override
  String get actionAddPurchase => 'కొనుగోలు జోడించు';

  @override
  String get actionPaySupplier => 'సరఫరాదారుకు చెల్లించండి';

  @override
  String get txnOpeningBalance => 'ప్రారంభ బాకీ';

  @override
  String get txnCustomerCredit => 'ఇచ్చిన అప్పు';

  @override
  String get txnCustomerPayment => 'వచ్చిన చెల్లింపు';

  @override
  String get txnSupplierPurchase => 'కొనుగోలు';

  @override
  String get txnSupplierPayment => 'చేసిన చెల్లింపు';

  @override
  String get txnOther => 'ఎంట్రీ';

  @override
  String get partiesSearchHint => 'పేరు లేదా ఫోన్‌తో వెతకండి';

  @override
  String get filterAll => 'అన్నీ';

  @override
  String get filterHasDues => 'బాకీ ఉన్నవి';

  @override
  String get filterAdvance => 'అడ్వాన్స్';

  @override
  String get filterArchived => 'ఆర్కైవ్';

  @override
  String get partiesEmptyCustomers => 'ఇంకా కస్టమర్లు లేరు';

  @override
  String get partiesEmptySuppliers => 'ఇంకా సరఫరాదారులు లేరు';

  @override
  String get partiesEmptyBody => 'వారి ఖాతా ప్రారంభించడానికి ఒకరిని జోడించండి.';

  @override
  String partiesNoMatch(String query) {
    return '“$query” కు సరిపోయే ఖాతాదారు లేరు';
  }

  @override
  String get partiesNoFilterMatch => 'ఈ ఫిల్టర్‌లో ఖాతాదారులు లేరు.';

  @override
  String get actionLoadMore => 'మరిన్ని చూపు';

  @override
  String get partyArchivedTag => 'ఆర్కైవ్';

  @override
  String get partyBothRoles => 'కస్టమర్ మరియు సరఫరాదారు';

  @override
  String get partyFormAddTitle => 'ఖాతాదారును జోడించు';

  @override
  String get partyFormEditTitle => 'ఖాతాదారు వివరాలు మార్చు';

  @override
  String get partyNameLabel => 'పేరు';

  @override
  String get partyRolesLabel => 'ఈ ఖాతాదారు';

  @override
  String get partyRolesRequired => 'కస్టమర్, సరఫరాదారు లేదా రెండూ ఎంచుకోండి.';

  @override
  String get partyRoleLocked => 'ఖాతా ఉన్న పాత్రను తీసివేయలేరు.';

  @override
  String get partyAltPhoneLabel => 'మరో ఫోన్';

  @override
  String get partyNotesLabel => 'గమనికలు';

  @override
  String get partyCreditLimitLabel => 'అప్పు పరిమితి';

  @override
  String get partyCreditLimitHelper => 'ఐచ్ఛికం. మీ సూచన కోసం.';

  @override
  String get partyOpeningHint =>
      'సేవ్ చేసిన తర్వాత ఖాతాదారు పేజీ నుండి ప్రారంభ బాకీ జోడించండి.';

  @override
  String get partySaved => 'ఖాతాదారు సేవ్ అయ్యారు';

  @override
  String get duplicatePhoneTitle => 'ఈ నంబర్ ఇప్పటికే సేవ్ అయింది';

  @override
  String duplicatePhoneBody(String names) {
    return '$names ఇప్పటికే ఈ నంబర్ వాడుతున్నారు. అయినా వేరే ఖాతాదారుగా సేవ్ చేయాలా?';
  }

  @override
  String get partyContactSection => 'సంప్రదింపు';

  @override
  String partyCreditLimitValue(String amount) {
    return 'అప్పు పరిమితి $amount';
  }

  @override
  String get partyComingSoonEntries =>
      'అప్పు, చెల్లింపులు, కొనుగోళ్లు తర్వాతి అప్‌డేట్‌లో వస్తాయి.';

  @override
  String get partyNoContact => 'సంప్రదింపు వివరాలు సేవ్ చేయలేదు.';

  @override
  String get archivedBanner =>
      'ఈ ఖాతాదారు ఆర్కైవ్‌లో ఉన్నారు. వారి చరిత్ర, బాకీ అలాగే ఉంటాయి.';

  @override
  String get actionArchive => 'ఆర్కైవ్ చేయి';

  @override
  String get actionReactivate => 'మళ్లీ యాక్టివ్ చేయి';

  @override
  String get archiveTitle => 'ఈ ఖాతాదారును ఆర్కైవ్ చేయాలా?';

  @override
  String get archiveBody =>
      'వారి చరిత్ర, బాకీ అలాగే ఉంటాయి. మళ్లీ యాక్టివ్ చేసే వరకు కొత్త ఎంట్రీలు చేయలేరు.';

  @override
  String get openingBalanceAction => 'ప్రారంభ బాకీ జోడించు';

  @override
  String get openingBalanceTitle => 'ప్రారంభ బాకీ';

  @override
  String get openingBalanceIntro =>
      'స్మార్ట్ ఖాతా వాడకముందు ఉన్న బాకీ. ఇది ఒక్కసారే నమోదవుతుంది, నగదు కదలదు.';

  @override
  String get openingBalanceRecorded => 'ప్రారంభ బాకీ నమోదైంది';

  @override
  String get openingBalanceSaved => 'ప్రారంభ బాకీ సేవ్ అయింది';

  @override
  String get openingCustomerOwes => 'కస్టమర్ మీకు బాకీ';

  @override
  String get openingCustomerAdvance => 'కస్టమర్ అడ్వాన్స్ మీ వద్ద ఉంది';

  @override
  String get openingSupplierOwed => 'మీరు సరఫరాదారుకు బాకీ';

  @override
  String get openingSupplierAdvance => 'మీ అడ్వాన్స్ సరఫరాదారు వద్ద ఉంది';

  @override
  String get reviewTitle => 'సమీక్ష';

  @override
  String get reviewCurrent => 'ప్రస్తుత బాకీ';

  @override
  String get reviewAfter => 'సేవ్ తర్వాత బాకీ';

  @override
  String get moreSectionShop => 'దుకాణం';

  @override
  String get moreSectionApp => 'యాప్';

  @override
  String get moreSectionDanger => 'ప్రమాదకర చర్యలు';

  @override
  String get shopProfileTitle => 'దుకాణం వివరాలు';

  @override
  String get shopProfileSaved => 'దుకాణం వివరాలు సేవ్ అయ్యాయి';

  @override
  String get resetTitle => 'యాప్ డేటా రీసెట్';

  @override
  String get resetSubtitle => 'ఈ ఫోన్‌లోని అన్నీ తొలగించి మళ్లీ ప్రారంభించండి';

  @override
  String get resetStep1Title => 'అన్ని రికార్డులు తొలగించాలా?';

  @override
  String get resetStep1Body =>
      'ఈ ఫోన్‌లోని ప్రతి కస్టమర్, సరఫరాదారు, బాకీ, సెట్టింగ్ శాశ్వతంగా తొలగిపోతాయి. ఇంకా బ్యాకప్ లేదు, కాబట్టి దీన్ని వెనక్కి తీసుకోలేరు.';

  @override
  String get resetStep2Title => 'నిర్ధారించడానికి దుకాణం పేరు టైప్ చేయండి';

  @override
  String resetStep2Body(String shopName) {
    return 'అన్నీ తొలగించడానికి కింద $shopName అని టైప్ చేయండి.';
  }

  @override
  String get actionEraseEverything => 'అన్నీ తొలగించు';

  @override
  String get resetInProgress => 'రికార్డులు తొలగిస్తోంది…';

  @override
  String get reportsComingTitle => 'రిపోర్టులు వస్తున్నాయి';

  @override
  String get reportsComingBody =>
      'బాకీలు, వయస్సు వారీ జాబితా, స్టేట్‌మెంట్లు అప్పు, చెల్లింపుల తర్వాత వస్తాయి.';

  @override
  String get quickAddSectionPeople => 'వ్యక్తులు';

  @override
  String get quickAddSectionEntries => 'ఎంట్రీలు';

  @override
  String get quickAddAddCustomerHint => 'మీ దగ్గర కొనేవారు';

  @override
  String get quickAddAddSupplierHint => 'మీరు ఎవరి దగ్గర కొంటారో';

  @override
  String get entryChooseCustomer => 'కస్టమర్‌ను ఎంచుకోండి';

  @override
  String get entryChooseSupplier => 'సరఫరాదారును ఎంచుకోండి';

  @override
  String get entryPartyRequired => 'ఈ ఎంట్రీ ఎవరిదో ఎంచుకోండి.';

  @override
  String get entryChangeParty => 'మార్చు';

  @override
  String get entryNoMatch => 'ఎవరూ సరిపోలలేదు. కొత్తగా జోడించండి.';

  @override
  String get entryMethodLabel => 'చెల్లింపు విధానం';

  @override
  String get methodCash => 'నగదు';

  @override
  String get methodUpi => 'యూపీఐ';

  @override
  String get methodBankTransfer => 'బ్యాంక్ బదిలీ';

  @override
  String get entryDueDate => 'చెల్లించాల్సిన తేదీ';

  @override
  String get entryAddDueDate => 'చెల్లించాల్సిన తేదీ జోడించు (ఐచ్ఛికం)';

  @override
  String get entryRemoveDueDate => 'తేదీ తొలగించు';

  @override
  String get entryNoteLabel => 'గమనిక (ఐచ్ఛికం)';

  @override
  String get entryNoteHint => 'ఉదా. బియ్యం, నూనె, నెల సరుకులు';

  @override
  String get reviewThisEntry => 'ఈ ఎంట్రీ';

  @override
  String entryExcessAdvance(String amount) {
    return 'ఇది బాకీ కంటే ఎక్కువ. అదనపు $amount అడ్వాన్స్‌గా ఉంచబడుతుంది.';
  }

  @override
  String entrySaved(String balance) {
    return 'సేవ్ అయింది. $balance';
  }

  @override
  String get ledgerTitle => 'ఎంట్రీలు';

  @override
  String get ledgerEmpty =>
      'ఇంకా ఎంట్రీలు లేవు. ప్రారంభించడానికి అప్పు ఇవ్వండి లేదా చెల్లింపు నమోదు చేయండి.';

  @override
  String ledgerDue(String date) {
    return 'చెల్లించాల్సిన తేదీ $date';
  }

  @override
  String ledgerBalanceAfter(String amount) {
    return 'బాకీ $amount';
  }

  @override
  String get settingsAppearance => 'రూపం';

  @override
  String get themeSystem => 'ఫోన్ సెట్టింగ్';

  @override
  String get themeLight => 'లైట్';

  @override
  String get themeDark => 'డార్క్';

  @override
  String get homeCashInDrawer => 'డ్రాయర్‌లో నగదు';

  @override
  String get homeBankAndUpi => 'బ్యాంక్ మరియు యూపీఐ';

  @override
  String homeAccountsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ఖాతాలు',
      one: '1 ఖాతా',
    );
    return '$_temp0';
  }

  @override
  String get homeSeeAll => 'ఖాతాలు చూడండి';

  @override
  String get sortLabel => 'క్రమం';

  @override
  String get sortAuto => 'సాధారణం';

  @override
  String get sortHighestDue => 'ఎక్కువ బాకీ ముందుగా';

  @override
  String get sortNameAZ => 'పేరు క్రమం';

  @override
  String get sortRecent => 'ఇటీవలి లావాదేవీలు';

  @override
  String get quickFullDue => 'పూర్తి బాకీ';

  @override
  String get dueTomorrow => 'రేపు';

  @override
  String dueInDays(int days) {
    return '$days రోజుల్లో';
  }

  @override
  String get duePickDate => 'తేదీ ఎంచుకోండి';

  @override
  String get creditLimitLabel => 'అప్పు పరిమితి';

  @override
  String creditLimitExceeded(String amount) {
    return 'పరిమితి మించింది $amount';
  }

  @override
  String get phoneCopied => 'ఫోన్ నంబర్ కాపీ అయింది';

  @override
  String get actionCopyNumber => 'నంబర్ కాపీ చేయి';

  @override
  String get moreSectionBooks => 'దుకాణ ఖాతాలు';

  @override
  String get navCashBook => 'నగదు పుస్తకం';

  @override
  String get navCashBookSubtitle => 'నగదు, బ్యాంక్, యూపీఐ రాబడి మరియు ఖర్చులు';

  @override
  String get actionDailyClose => 'రోజువారీ నగదు లెక్క';

  @override
  String get actionDailyCloseSubtitle => 'నోట్లు, నాణేలు లెక్కించి సరిపోల్చండి';

  @override
  String get actionAddExpense => 'ఖర్చు జోడించు';

  @override
  String get moreVaultTitle => 'ఆఫ్‌లైన్ ఖాతా భద్రత';

  @override
  String get moreVaultSubtitle =>
      'ఈ ఫోన్‌లో మాత్రమే సురక్షితంగా ఉంటుంది. ఇంటర్నెట్ అవసరం లేదు.';

  @override
  String get partiesSwipeHint =>
      'చెల్లింపుకు కుడివైపు, అప్పుకు ఎడమవైపు స్వైప్ చేయండి';

  @override
  String partiesAccountSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ఖాతాలు',
      one: '1 ఖాతా',
    );
    return '$_temp0';
  }

  @override
  String get ledgerReversedBadge => 'రద్దు చేయబడింది';

  @override
  String get txnExpense => 'దుకాణ ఖర్చు';

  @override
  String get txnReversal => 'రద్దు ఎంట్రీ';

  @override
  String get txnCashAdjustment => 'నగదు సర్దుబాటు';

  @override
  String get txnBankAdjustment => 'బ్యాంక్ సర్దుబాటు';

  @override
  String get txnDetailTitle => 'ఎంట్రీ వివరాలు';

  @override
  String get txnEffectiveDate => 'ఎంట్రీ తేదీ';

  @override
  String get txnRecordedAt => 'నమోదైన సమయం';

  @override
  String get txnAccount => 'ఖాతా';

  @override
  String get txnParty => 'వ్యక్తి';

  @override
  String get txnNote => 'గమనిక';

  @override
  String get txnAllocations => 'బిల్లులకు సర్దుబాటు';

  @override
  String get txnReversedBanner =>
      'ఈ ఎంట్రీ రద్దు చేయబడింది. లెక్కల భద్రత కోసం అసలు రికార్డ్ అలాగే ఉంటుంది.';

  @override
  String get txnReversalNotice => 'ఇది మునుపటి ఎంట్రీకి రద్దు నమోదు.';

  @override
  String get actionReverseEntry => 'ఈ ఎంట్రీని రద్దు చేయి';

  @override
  String get reverseTitle => 'ఎంట్రీని రద్దు చేయాలా?';

  @override
  String get reverseSubtitle =>
      'నమోదైన ఎంట్రీలు తొలగించబడవు. రద్దు చేస్తే సమాన వ్యతిరేక ఎంట్రీ జోడించబడి, బిల్లుల సర్దుబాట్లు విడుదల అవుతాయి.';

  @override
  String get reverseReasonLabel => 'రద్దు చేయడానికి కారణం';

  @override
  String get reverseReasonHint => 'ఉదా. తప్పు మొత్తం నమోదైంది';

  @override
  String get reversePresetWrongAmount => 'తప్పు మొత్తం';

  @override
  String get reversePresetWrongParty => 'తప్పు వ్యక్తి';

  @override
  String get reversePresetDuplicate => 'రెండుసార్లు నమోదైంది';

  @override
  String get reversePresetCancelled => 'ఆర్డర్ రద్దు అయింది';

  @override
  String get reverseConfirmAction => 'రద్దు నిర్ధారించు';

  @override
  String get reverseSaved => 'ఎంట్రీ రద్దు అయింది. బాకీలు అప్‌డేట్ అయ్యాయి.';

  @override
  String get errorAlreadyReversed => 'ఈ ఎంట్రీ ఇప్పటికే రద్దు చేయబడింది.';

  @override
  String get errorCannotReverseReversal =>
      'రద్దు ఎంట్రీని మళ్లీ రద్దు చేయలేరు.';

  @override
  String get errorReasonRequired => 'దయచేసి కారణం నమోదు చేయండి.';

  @override
  String get expenseFormTitle => 'దుకాణ ఖర్చు జోడించు';

  @override
  String get expenseCategoryLabel => 'విభాగం';

  @override
  String get expenseCategoryRequired => 'విభాగాన్ని ఎంచుకోండి.';

  @override
  String get expenseAddCategory => 'కొత్త విభాగం';

  @override
  String get expenseNewCategoryTitle => 'ఖర్చు విభాగం జోడించు';

  @override
  String get expenseNewCategoryHint => 'ఉదా. ఇంటర్నెట్, పెట్రోల్, శుభ్రత';

  @override
  String get expensePayeeLabel => 'ఎవరికి చెల్లించారు (ఐచ్ఛికం)';

  @override
  String get expensePayeeHint => 'ఉదా. ఇంటి యజమాని, కరెంట్ బిల్లు';

  @override
  String get expenseSaved => 'ఖర్చు సేవ్ అయింది.';

  @override
  String get cashBookTitle => 'నగదు పుస్తకం';

  @override
  String get cashBookOpening => 'ప్రారంభ నిల్వ';

  @override
  String get cashBookInflows => 'వచ్చిన డబ్బు';

  @override
  String get cashBookOutflows => 'వెళ్లిన డబ్బు';

  @override
  String get cashBookEmpty => 'ఈ కాలంలో నగదు లేదా బ్యాంక్ లావాదేవీలు లేవు.';

  @override
  String get cashBookPeriodToday => 'ఈ రోజు';

  @override
  String get cashBookPeriod7d => '7 రోజులు';

  @override
  String get cashBookPeriod30d => '30 రోజులు';

  @override
  String get cashBookPeriodAll => 'అన్నీ';

  @override
  String get actionCashAdjustment => 'సర్దుబాటు';

  @override
  String get cashAdjustmentTitle => 'నగదు సర్దుబాటు నమోదు';

  @override
  String get cashAdjustmentSubtitle =>
      'సాధారణ బిల్లులు లేదా ఖర్చులు కాకుండా నగదు జమ లేదా ఉపసంహరణ జరిగినప్పుడు కారణంతో నమోదు చేయండి.';

  @override
  String get cashAdjustmentDirectionLabel => 'దిశ';

  @override
  String get cashAdjustmentInflow => 'డబ్బు జమ (లోపలికి)';

  @override
  String get cashAdjustmentOutflow => 'డబ్బు ఉపసంహరణ (బయటకు)';

  @override
  String get cashAdjustmentReasonLabel => 'కారణం';

  @override
  String get cashAdjustmentReasonHint => 'ఉదా. యజమాని పెట్టుబడి, డ్రాయర్ సవరణ';

  @override
  String get cashAdjustmentSaved => 'సర్దుబాటు నమోదైంది.';

  @override
  String get dailyCloseTitle => 'రోజువారీ నగదు ముగింపు';

  @override
  String get dailyCloseExpected => 'ఉండాల్సిన నగదు';

  @override
  String get dailyCloseCounted => 'లెక్కించిన నగదు';

  @override
  String get dailyCloseVarianceMatched => 'సరిగ్గా సరిపోయింది';

  @override
  String get dailyCloseVarianceExcess => 'అదనంగా ఉంది';

  @override
  String get dailyCloseVarianceShort => 'తక్కువగా ఉంది';

  @override
  String get dailyCloseDenominationsHeading => 'నోట్లు & నాణేలు';

  @override
  String get dailyCloseClear => 'క్లియర్';

  @override
  String get dailyCloseNoteLabel => 'ముగింపు గమనిక (ఐచ్ఛికం)';

  @override
  String get dailyCloseNoteHint =>
      'ఉదా. రాత్రి 9 గంటలకు దుకాణం మూసేటప్పుడు తనిఖీ';

  @override
  String get dailyCloseSaveAction => 'నగదు ముగింపు సేవ్ చేయి';

  @override
  String get dailyCloseSaved => 'రోజువారీ నగదు ముగింపు సేవ్ అయింది.';

  @override
  String get dailyCloseDisclaimer =>
      'నగదు లెక్కింపు రోజువారీ నివేదిక మాత్రమే. ఇది మీ నగదు పుస్తకం నిల్వను మార్చదు.';

  @override
  String get dailyCloseRecordAdjustment => 'నగదు సర్దుబాటు నమోదు చేయి';

  @override
  String dailyCloseRevision(int number) {
    return 'రివిజన్ #$number';
  }

  @override
  String get dailyCloseHistoryTitle => 'ఇటీవలి ముగింపులు';

  @override
  String get dailyCloseHistoryEmpty => 'ఇంకా సేవ్ చేసిన ముగింపులు లేవు.';

  @override
  String get reportsTitle => 'నివేదికలు';

  @override
  String get reportsTabOverview => 'సారాంశం';

  @override
  String get reportsTabOutstanding => 'బాకీలు';

  @override
  String get reportsTabAging => 'గడువు';

  @override
  String get reportsTabExpenses => 'ఖర్చులు';

  @override
  String get reportsPeriodToday => 'ఈ రోజు';

  @override
  String get reportsPeriod7d => '7 రోజులు';

  @override
  String get reportsPeriod30d => '30 రోజులు';

  @override
  String get reportsPeriodThisMonth => 'ఈ నెల';

  @override
  String get reportsPeriodAll => 'అన్నీ';

  @override
  String get reportsCustomersFlow => 'కస్టమర్ అప్పు & వసూళ్లు';

  @override
  String get reportsSuppliersFlow => 'సప్లయర్ కొనుగోళ్లు & చెల్లింపులు';

  @override
  String get reportsCreditGiven => 'ఇచ్చిన అప్పు';

  @override
  String get reportsCollected => 'వసూలైంది';

  @override
  String get reportsPurchases => 'కొనుగోళ్లు';

  @override
  String get reportsPaid => 'చెల్లించింది';

  @override
  String get reportsShopExpenses => 'దుకాణ ఖర్చులు';

  @override
  String get reportsOutstandingNone => 'ప్రస్తుతం అందరి ఖాతాలు సరిపోయాయి.';

  @override
  String get reportsCustomerDuesHeading => 'కస్టమర్లు ఇవ్వాల్సింది';

  @override
  String get reportsCustomerAdvancesHeading => 'కస్టమర్ అడ్వాన్సులు';

  @override
  String get reportsSupplierDuesHeading => 'సప్లయర్లకు ఇవ్వాల్సింది';

  @override
  String get reportsSupplierAdvancesHeading => 'సప్లయర్ అడ్వాన్సులు';

  @override
  String get reportsAgingBucket0To7 => '0–7 రోజులు';

  @override
  String get reportsAgingBucket8To15 => '8–15 రోజులు';

  @override
  String get reportsAgingBucket16To30 => '16–30 రోజులు';

  @override
  String get reportsAgingBucketOver30 => '30 రోజులకు పైగా';

  @override
  String reportsAgingChargesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count బిల్లులు',
      one: '1 బిల్లు',
    );
    return '$_temp0';
  }

  @override
  String get reportsAgingSubtitle =>
      'బిల్లు గడువు తేదీ ఆధారంగా లెక్కించబడింది (గడువు లేకపోతే ఎంట్రీ తేదీ).';

  @override
  String get reportsAgingEmpty => 'చెల్లించాల్సిన పాత బిల్లులు లేవు.';

  @override
  String get reportsExpensesEmpty => 'ఈ కాలంలో ఖర్చులు ఏవీ నమోదు కాలేదు.';

  @override
  String reportsExpenseEntriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ఎంట్రీలు',
      one: '1 ఎంట్రీ',
    );
    return '$_temp0';
  }

  @override
  String get receiptStampPaid => 'చెల్లించబడింది';

  @override
  String get receiptStampCredit => 'అప్పు బిల్లు';

  @override
  String get receiptStampPurchase => 'కొనుగోలు';

  @override
  String get receiptStampExpense => 'ఖర్చు';

  @override
  String get receiptStampReversed => 'రద్దు';

  @override
  String get receiptStampOpening => 'ప్రారంభం';

  @override
  String get receiptStampAdjusted => 'సర్దుబాటు';

  @override
  String get receiptStampTallied => 'సరిపోయింది';

  @override
  String get receiptStampExcess => 'అదనం';

  @override
  String get receiptStampShort => 'తక్కువ';

  @override
  String get receiptHeaderSlip => 'డిజిటల్ బిల్లు రసీదు';

  @override
  String receiptNumberLabel(String id) {
    return 'రసీదు #$id';
  }

  @override
  String get actionCopyReceipt => 'బిల్లు రసీదు కాపీ';

  @override
  String get receiptCopied =>
      'బిల్లు రసీదు కాపీ అయింది — వాట్సాప్ లేదా SMS లో పంపండి.';

  @override
  String get actionCopyReminder => 'రిమైండర్ కాపీ';

  @override
  String get reminderCopied =>
      'చెల్లింపు రిమైండర్ కాపీ అయింది — వాట్సాప్ లేదా SMS లో పంపండి.';

  @override
  String reminderTemplate(String partyName, String shopName, String amount) {
    return 'నమస్తే $partyName గారు, $shopName లో మీ బాకీ $amount ఉంది. ధన్యవాదాలు!';
  }

  @override
  String get tooltipHideBalances => 'మొత్తాలను దాచు';

  @override
  String get tooltipShowBalances => 'మొత్తాలను చూపు';

  @override
  String homeOverdueTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count గడువు దాటిన బిల్లులు',
      one: '1 గడువు దాటిన బిల్లు',
    );
    return '$_temp0';
  }

  @override
  String get homeOverdueAction => 'చూడండి';

  @override
  String get calculatorTitle => 'బిల్లు క్యాలిక్యులేటర్';

  @override
  String get calculatorTooltip => 'బిల్లు క్యాలిక్యులేటర్ తెరువు';

  @override
  String get calculatorIncludeBreakdown => 'లెక్క వివరాలను గమనికలో చేర్చు';

  @override
  String calculatorUseAmount(String amount) {
    return '$amount వాడు';
  }

  @override
  String get calculatorEmptyHint =>
      'బిల్లు మొత్తం లెక్కించడానికి సంఖ్యలను నొక్కండి';

  @override
  String get khataBookLabel => 'ఖాతా పుస్తకం';

  @override
  String get khataSupplierBookLabel => 'సప్లయర్ పుస్తకం';

  @override
  String get zReportTitle => 'రోజు ముగింపు నగదు రసీదు';

  @override
  String get settingsVisualStyle => 'డిజైన్ శైలి';

  @override
  String get visualStyleNormal => 'సాధారణం';

  @override
  String get visualStyleNormalHint => 'స్పష్టమైన కార్డులు మరియు సులభమైన దృశ్యం';

  @override
  String get visualStyleGlass => 'లిక్విడ్ గ్లాస్';

  @override
  String get visualStyleGlassHint =>
      'గాజు మెరుపు కార్డులు మరియు ఫ్లోటింగ్ బార్';

  @override
  String get sampleDataTryAction => 'నమూనా షాప్ డేటాతో ప్రయత్నించండి';

  @override
  String get sampleDataLoadTitle => 'నమూనా షాప్ డేటా లోడ్ చేయి';

  @override
  String get sampleDataLoadSubtitle =>
      'ఉదాహరణ కస్టమర్లు, బిల్లులు, ఖర్చులు మరియు నగదు లెక్క జోడించు';

  @override
  String get sampleDataConfirmTitle => 'నమూనా షాప్ డేటా లోడ్ చేయాలా?';

  @override
  String get sampleDataConfirmBody =>
      'అన్ని స్క్రీన్లను ఆఫ్‌లైన్‌లో చూడటానికి ఇది ఉదాహరణ కస్టమర్లు, సప్లయర్లు, బిల్లులు, ఖర్చులు మరియు రోజువారీ నగదు లెక్కను జోడిస్తుంది. మీరు ఎప్పుడైనా రీసెట్ ద్వారా మొత్తం డేటాను తొలగించవచ్చు.';

  @override
  String get sampleDataConfirmAction => 'నమూనా డేటా లోడ్ చేయి';

  @override
  String get sampleDataLoadedMessage =>
      'నమూనా షాప్ డేటా లోడ్ అయింది — హోమ్, పార్టీలు, క్యాష్ బుక్ మరియు రిపోర్టులు చూడండి.';

  @override
  String get sampleDataLoading => 'నమూనా షాప్ సిద్ధం అవుతోంది…';

  @override
  String get settingsThemeStudio => 'థీమ్ & రూపం';

  @override
  String get settingsBackground => 'నేపథ్యం';

  @override
  String get bgThemeStudio => 'స్టూడియో';

  @override
  String get bgThemePlain => 'సాదా';

  @override
  String get bgThemeOcean => 'సముద్రం';

  @override
  String get bgThemeEmerald => 'పచ్చ';

  @override
  String get bgThemeSunset => 'సూర్యాస్తమయం';

  @override
  String get bgThemeIris => 'ఐరిస్';

  @override
  String get bgThemeTitanium => 'టైటానియం';

  @override
  String get actionEditProfile => 'మార్చు';

  @override
  String get badgeOfflineOnly => 'ఆఫ్‌లైన్';

  @override
  String get shopPreviewLabel => 'షాప్ కార్డ్ ప్రివ్యూ';

  @override
  String get shopPreviewPlaceholder => 'మీ షాప్ పేరు';

  @override
  String get actionCopyStatement => 'స్టేట్‌మెంట్ కాపీ';

  @override
  String get statementCopied =>
      'ఖాతా స్టేట్‌మెంట్ కాపీ అయింది — వాట్సాప్ లేదా SMS లో పంపండి.';

  @override
  String statementHeader(String partyName) {
    return '$partyName — ఖాతా వివరాలు';
  }

  @override
  String statementBalanceLine(String amount, String direction) {
    return 'ప్రస్తుత బాకీ: $amount ($direction)';
  }

  @override
  String get statementRecentHeading => 'ఇటీవలి ఎంట్రీలు:';

  @override
  String get actionCopyShopCard => 'కార్డ్ కాపీ';

  @override
  String get shopCardCopied =>
      'షాప్ కార్డ్ కాపీ అయింది — వాట్సాప్ లేదా SMS లో పంపండి.';

  @override
  String profileDetailsProgress(int filled, int total) {
    return '$total లో $filled వివరాలు';
  }

  @override
  String get profileSectionIdentity => 'షాప్ గుర్తింపు';

  @override
  String get spotlightTitle => 'త్వరిత శోధన';

  @override
  String get spotlightSearchHint => 'కస్టమర్లు లేదా సప్లయర్లను వెతకండి…';

  @override
  String get spotlightTooltip => 'పార్టీలను వెతకండి';

  @override
  String get spotlightNoMatches => 'సరిపోయే కస్టమర్ లేదా సప్లయర్ లేరు';

  @override
  String get spotlightEmpty =>
      'ఇక్కడ వెతకడానికి మీ మొదటి కస్టమర్ లేదా సప్లయర్‌ను జోడించండి.';

  @override
  String get quickAddCalculatorHint => 'కౌంటర్ వద్ద ఐటెమ్స్ లెక్కించు';

  @override
  String get calculatorCopyTotal => 'మొత్తం కాపీ';

  @override
  String get calculatorCopied =>
      'బిల్లు మొత్తం కాపీ అయింది — ఎక్కడైనా పేస్ట్ చేయండి.';

  @override
  String get dailyCloseMatchExpected => 'అంచనాకు సరిపోల్చు';

  @override
  String get dailyCloseCopySlip => 'నగదు స్లిప్ కాపీ';

  @override
  String get dailyCloseSlipCopied =>
      'రోజు ముగింపు నగదు స్లిప్ కాపీ అయింది — వాట్సాప్ లేదా SMS లో పంపండి.';

  @override
  String get reportsCopySummary => 'రిపోర్ట్ కాపీ';

  @override
  String get reportsSummaryCopied =>
      'రిపోర్ట్ సారాంశం కాపీ అయింది — వాట్సాప్ లేదా SMS లో పంపండి.';

  @override
  String get quickNoteGroceries => 'కిరాణా సరుకులు';

  @override
  String get quickNoteRiceDal => 'బియ్యం & పప్పు';

  @override
  String get quickNoteOilSpices => 'నూనె & మసాలాలు';

  @override
  String get quickNoteMonthlyRation => 'నెలసరి సరుకులు';

  @override
  String get quickNoteCounterCash => 'కౌంటర్ నగదు';

  @override
  String get quickNoteUpiPayment => 'UPI చెల్లింపు';

  @override
  String get quickNotePartPayment => 'పాక్షిక చెల్లింపు';

  @override
  String get quickNoteFullSettlement => 'పూర్తి సెటిల్‌మెంట్';

  @override
  String get quickNoteWholesaleStock => 'హోల్‌సేల్ సరుకు';

  @override
  String get quickNoteBeverages => 'పానీయాలు & స్నాక్స్';

  @override
  String get quickNoteBankTransfer => 'బ్యాంక్ ట్రాన్స్‌ఫర్';

  @override
  String get homeReceiptAction => 'రసీదు';

  @override
  String homeTodayCollectedPct(int percent) {
    return 'ఈరోజు $percent% వసూలైంది';
  }

  @override
  String get homeDrawerTallied => 'సరిపోయింది';

  @override
  String homeDrawerShort(String amount) {
    return '$amount తక్కువ';
  }

  @override
  String homeDrawerExcess(String amount) {
    return '$amount ఎక్కువ';
  }

  @override
  String get homeDrawerNotClosed => 'నగదు లెక్కించు';

  @override
  String get homeNeedsAttention => 'తక్షణ శ్రద్ధ';

  @override
  String homeAttentionCount(int count) {
    return '$count అంశాలు';
  }

  @override
  String homeAlertOverdueDays(int days) {
    return '$days రోజులు దాటింది';
  }

  @override
  String get homeAlertDueToday => 'ఈరోజు గడువు';

  @override
  String homeAlertDueInDays(int days) {
    return '$days రోజుల్లో గడువు';
  }

  @override
  String homeAlertCreditLimitUsed(int percent) {
    return 'పరిమితిలో $percent%';
  }

  @override
  String homeAlertBillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count బిల్లులు',
      one: '1 బిల్లు',
    );
    return '$_temp0';
  }

  @override
  String get homeActionRemind => 'గుర్తుచేయి';

  @override
  String get homeActionCollect => 'వసూలు';

  @override
  String get homeActionPayNow => 'చెల్లించు';

  @override
  String get homeActionOpenKhata => 'ఖాతా తెరువు';

  @override
  String get homePulseTitle => '7 రోజుల సారాంశం';

  @override
  String get homePulseCreditAndCollected => 'అప్పు & వసూలు';

  @override
  String get homePulseExpenses => 'ఖర్చులు';

  @override
  String get homePulseCopyBrief => 'సారాంశం కాపీ';

  @override
  String get homeDailyBriefCopied =>
      'రోజువారీ షాప్ సారాంశం కాపీ అయింది — వాట్సాప్ లేదా SMS లో పంపండి.';

  @override
  String get homeFilterAll => 'అన్నీ';

  @override
  String get homeFilterCredit => 'అప్పు';

  @override
  String get homeFilterPayments => 'చెల్లింపులు';

  @override
  String get homeFilterPurchases => 'కొనుగోళ్లు';

  @override
  String get homeFilterExpenses => 'ఖర్చులు';

  @override
  String get homeFilterEmpty => 'సరిపోయే ఇటీవలి ఎంట్రీలు లేవు';

  @override
  String homeHeroPartiesDue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count పార్టీలు బాకీ',
      one: '1 పార్టీ బాకీ',
      zero: 'అన్నీ క్లియర్',
    );
    return '$_temp0';
  }

  @override
  String get homeHeroCashLabel => 'నగదు';

  @override
  String get homeHeroBankLabel => 'బ్యాంక్ & UPI';

  @override
  String homeBriefHeader(String shopName, String date) {
    return '$shopName — రోజువారీ సారాంశం ($date)';
  }

  @override
  String homeBriefTodayLine(String credit, String collected, String expenses) {
    return 'ఈరోజు: అప్పు $credit | వసూలు $collected | ఖర్చులు $expenses';
  }

  @override
  String homeBriefBalancesLine(String customersOwed, String suppliersOwed) {
    return 'కస్టమర్ల బాకీ: $customersOwed | సప్లయర్ల బాకీ: $suppliersOwed';
  }

  @override
  String homeBriefDrawerLine(String cash, String bank) {
    return 'డ్రాయర్ నగదు: $cash | బ్యాంక్ & UPI: $bank';
  }

  @override
  String homeBriefOverdueLine(int count, String amount) {
    return 'గడువు దాటిన కస్టమర్ బిల్లులు: $count ($amount)';
  }

  @override
  String reportsCollectionRate(int percent) {
    return '$percent% వసూలైంది';
  }

  @override
  String moreCustomersCount(int count) {
    return '$count కస్టమర్లు';
  }

  @override
  String moreSuppliersCount(int count) {
    return '$count సప్లయర్లు';
  }

  @override
  String get moreActionDailyBrief => 'రోజువారీ సారాంశం';

  @override
  String get billStyleTitle => 'బిల్లు శైలి';

  @override
  String get billStyleThermal => 'థర్మల్';

  @override
  String get billStyleExecutive => 'ఇన్వాయిస్';

  @override
  String get billStyleHeritage => 'ఖాతా';

  @override
  String get billReadyTitle => 'బిల్లు షేర్ చేయడానికి సిద్ధంగా ఉంది';

  @override
  String get billTypeCredit => 'అప్పు బిల్లు';

  @override
  String get billTypePaymentReceipt => 'చెల్లింపు రసీదు';

  @override
  String get billTypePurchase => 'కొనుగోలు వోచర్';

  @override
  String get billTypeSupplierPayment => 'సప్లయర్ చెల్లింపు స్లిప్';

  @override
  String get billTypeExpense => 'ఖర్చు వోచర్';

  @override
  String get billTypeOpening => 'ప్రారంభ నిల్వ స్లిప్';

  @override
  String get billTypeReversal => 'రద్దు వోచర్';

  @override
  String get billVoucherLabel => 'వోచర్';

  @override
  String get billCustomerAccount => 'కస్టమర్ ఖాతా';

  @override
  String get billSupplierAccount => 'సప్లయర్ ఖాతా';

  @override
  String get billModeCash => 'నగదు చెల్లింపు';

  @override
  String get billModeUpi => 'ఆన్‌లైన్ · UPI';

  @override
  String get billModeBank => 'ఆన్‌లైన్ · బ్యాంక్';

  @override
  String get billModeCredit => 'అప్పుపై';

  @override
  String get billRefLabel => 'రెఫ్ / UTR';

  @override
  String get billRefHintPayment => 'UTR / UPI ట్రాన్సాక్షన్ ID (ఐచ్ఛికం)';

  @override
  String get billRefHintCharge => 'బిల్లు / స్లిప్ నంబర్ (ఐచ్ఛికం)';

  @override
  String get billPreviousBalance => 'మునుపటి నిల్వ';

  @override
  String get billThisEntry => 'ఈ ఎంట్రీ';

  @override
  String get billClosingBalance => 'ప్రస్తుత నిల్వ';

  @override
  String billSettledBills(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count బాకీ బిల్లులు సెటిల్ ($amount)',
      one: '1 బాకీ బిల్లు సెటిల్ ($amount)',
    );
    return '$_temp0';
  }

  @override
  String get billStampPaidCash => 'చెల్లించబడింది · నగదు';

  @override
  String get billStampPaidOnline => 'చెల్లించబడింది · ఆన్‌లైన్';

  @override
  String get billStampCreditDue => 'అప్పు బిల్లు';

  @override
  String get billStampSettled => 'సెటిల్ అయింది';

  @override
  String get billStampReversed => 'రద్దు చేయబడింది';

  @override
  String get billItemsHeading => 'వివరాలు';

  @override
  String get billFooterThanks => 'మీ వ్యాపారానికి ధన్యవాదాలు!';

  @override
  String get billFooterVerified => 'Smart Khata లో స్థానికంగా నమోదైంది';

  @override
  String billAuthorizedBy(String owner) {
    return 'ధృవీకరణ: $owner';
  }

  @override
  String get actionSendWhatsApp => 'వాట్సాప్‌లో పంపు';

  @override
  String get actionShareBill => 'షేర్';

  @override
  String get actionSaveBillImage => 'సేవ్';

  @override
  String get actionCopyText => 'టెక్స్ట్ కాపీ';

  @override
  String get actionDone => 'పూర్తయింది';

  @override
  String get actionCall => 'కాల్';

  @override
  String get actionShareStatement => 'స్టేట్‌మెంట్ షేర్';

  @override
  String get statementCardTitle => 'ఖాతా స్టేట్‌మెంట్';

  @override
  String get shareOpeningWhatsApp => 'మీ బిల్లుతో వాట్సాప్ తెరుస్తోంది…';

  @override
  String get shareSheetOpened => 'షేర్ ఎంపికలు తెరవబడ్డాయి.';

  @override
  String get billImageSaved => 'బిల్లు చిత్రం ఫోటోలలో సేవ్ అయింది.';

  @override
  String get billImageSaveFailed =>
      'ప్రస్తుతం బిల్లు చిత్రం సేవ్ చేయలేకపోయింది.';

  @override
  String get reportsPaymentSplitTitle => 'నగదు vs ఆన్‌లైన్ రిజిస్టర్';

  @override
  String get reportsMoneyIn => 'వచ్చిన డబ్బు';

  @override
  String get reportsMoneyOut => 'చెల్లించిన డబ్బు';

  @override
  String get reportsChannelCash => 'నగదు';

  @override
  String get reportsChannelUpi => 'యూపీఐ (UPI)';

  @override
  String get reportsChannelBank => 'బ్యాంక్';

  @override
  String get reportsShareSummary => 'రిపోర్ట్ షేర్';

  @override
  String get shopUpiIdLabel => 'షాప్ UPI ID';

  @override
  String get shopUpiIdHelper =>
      'ఐచ్ఛికం (ఉదా. yourshop@upi). బాకీ బిల్లులు & కౌంటర్ స్టాండీపై UPI QR చూపిస్తుంది.';

  @override
  String get shopUpiIdInvalid => 'సరైన UPI ID నమోదు చేయండి (ఉదా. name@bank).';

  @override
  String get shopUpiQrActiveBadge =>
      'బిల్లులు & కౌంటర్ స్టాండీపై UPI QR సిద్ధంగా ఉంది';

  @override
  String get upiQrTitle => 'షాప్ UPI QR';

  @override
  String get upiQrActionPill => 'యూపీఐ QR';

  @override
  String get upiQrPayPill => 'పే QR';

  @override
  String get upiQrScanToPay => 'UPI ద్వారా స్కాన్ చేసి చెల్లించండి';

  @override
  String upiQrScanToPayAmount(String amount) {
    return 'UPI లో $amount స్కాన్ చేసి చెల్లించండి';
  }

  @override
  String get upiQrSetPromptTitle => 'మీ షాప్ UPI ID జోడించండి';

  @override
  String get upiQrSetPromptBody =>
      'కౌంటర్ QR స్టాండీ చూపించడానికి మరియు బాకీ బిల్లులపై స్కాన్-టు-పే కోడ్ జోడించడానికి ఒకసారి షాప్ UPI ID సేవ్ చేయండి.';

  @override
  String get upiQrSetNow => 'UPI ID జోడించు';

  @override
  String get upiQrAmountHint => 'మొత్తం నమోదు చేయండి (ఐచ్ఛికం)';

  @override
  String get upiQrClearAmount => 'క్లియర్';

  @override
  String get upiQrCopied => 'UPI ID కాపీ అయింది.';

  @override
  String get upiQrRecordPayment => 'UPI చెల్లింపు నమోదు చేయి';

  @override
  String upiQrShareCaption(String shopName, String upiId) {
    return '$shopName కు UPI ($upiId) ద్వారా చెల్లించండి';
  }

  @override
  String upiQrShareCaptionAmount(String amount, String shopName, String upiId) {
    return '$shopName కు $amount UPI ($upiId) ద్వారా చెల్లించండి';
  }

  @override
  String get upiQrSaved => 'UPI QR కార్డ్ ఫోటోలలో సేవ్ అయింది.';

  @override
  String get vaultTitle => 'బ్యాకప్ & ఎక్స్‌పోర్ట్ వాల్ట్';

  @override
  String get vaultSubtitle => 'ఆఫ్‌లైన్ బ్యాకప్, రీస్టోర్ & CSV';

  @override
  String get vaultHealthNever => 'ఇంకా బ్యాకప్ సృష్టించలేదు';

  @override
  String get vaultHealthNeverHint =>
      'ఫోన్ మార్చినప్పుడు మీ ఖాతా భద్రంగా ఉండటానికి ఆఫ్‌లైన్ బ్యాకప్ ఫైల్ సేవ్ చేయండి.';

  @override
  String vaultHealthBackedUp(String date) {
    return 'చివరి బ్యాకప్: $date';
  }

  @override
  String vaultRecordsSummary(int parties, int entries, int closings) {
    return '$parties పార్టీలు · $entries ఎంట్రీలు · $closings క్లోజింగ్‌లు';
  }

  @override
  String get vaultActionBackupNow => 'ఇప్పుడే షాప్ బ్యాకప్ చేయి';

  @override
  String get vaultActionShareLast => 'బ్యాకప్ ఫైల్ షేర్ చేయి';

  @override
  String get vaultActionRestore => 'బ్యాకప్ నుండి రీస్టోర్ చేయి';

  @override
  String get vaultActionExportCsv => 'అకౌంటెంట్ కోసం CSV ఎక్స్‌పోర్ట్';

  @override
  String get vaultCsvSubtitle =>
      'UTRలు, చెల్లింపు విధానం & ఖచ్చితమైన రూపాయలతో Excel/Tally రిజిస్టర్';

  @override
  String get vaultHistoryHeading => 'బ్యాకప్ చరిత్ర';

  @override
  String get vaultHistoryEmpty =>
      'ధృవీకరించిన మీ స్థానిక బ్యాకప్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String vaultChecksumTag(String code) {
    return 'చెక్ $code';
  }

  @override
  String vaultBackupSaved(String fileName) {
    return 'బ్యాకప్ Downloads/SmartKhata ($fileName) లో సేవ్ అయింది.';
  }

  @override
  String get vaultBackupReadyShare =>
      'బ్యాకప్ సిద్ధంగా ఉంది — సేవ్ లేదా షేర్ ఎంపిక చేయండి.';

  @override
  String vaultCsvSaved(int count) {
    return 'అకౌంటెంట్ CSV Downloads/SmartKhata లో సేవ్ అయింది ($count వరుసలు).';
  }

  @override
  String get vaultCsvEmpty => 'ఎక్స్‌పోర్ట్ చేయడానికి ఇంకా ఎంట్రీలు లేవు.';

  @override
  String get vaultRestoreInvalid => 'ఈ ఫైల్ సరైన Smart Khata బ్యాకప్ కాదు.';

  @override
  String get vaultRestorePreviewTitle => 'ఈ షాప్ బ్యాకప్ రీస్టోర్ చేయాలా?';

  @override
  String get vaultRestorePreviewBody =>
      'ఇది ఈ ఫోన్‌లోని ప్రస్తుత డేటాను కింది బ్యాకప్‌తో మార్చి యాప్‌ను రీస్టార్ట్ చేస్తుంది.';

  @override
  String get vaultRestoreShopLabel => 'బ్యాకప్‌లోని షాప్';

  @override
  String get vaultRestoreConfirm => 'బ్యాకప్ రీస్టోర్ చేయి';

  @override
  String get vaultRestoreDone => 'బ్యాకప్ రీస్టోర్ అయింది.';

  @override
  String get auditTitle => 'షాప్ ఆడిట్ ట్రెయిల్';

  @override
  String get auditSubtitle => 'రద్దులు, నగదు సర్దుబాట్లు & ఖాతా లాగ్';

  @override
  String get auditEmptyTitle => 'ఇంకా ఆడిట్ నమోదులు లేవు';

  @override
  String get auditEmptyBody =>
      'రద్దులు, నగదు సర్దుబాట్లు, ప్రారంభ నిల్వలు మరియు షాప్ మార్పులు ఇక్కడ శాశ్వతంగా నమోదవుతాయి.';

  @override
  String get auditActionShopCreated => 'షాప్ సృష్టించబడింది';

  @override
  String get auditActionShopUpdated => 'షాప్ ప్రొఫైల్ అప్‌డేట్';

  @override
  String get auditActionPartyCreated => 'పార్టీ జోడించబడింది';

  @override
  String get auditActionPartyUpdated => 'పార్టీ అప్‌డేట్ చేయబడింది';

  @override
  String get auditActionPartyArchived => 'పార్టీ ఆర్కైవ్ చేయబడింది';

  @override
  String get auditActionPartyReactivated => 'పార్టీ మళ్లీ యాక్టివ్ అయింది';

  @override
  String get auditActionOpeningBalance => 'ప్రారంభ నిల్వ నమోదైంది';

  @override
  String get auditActionReversed => 'ఎంట్రీ రద్దు చేయబడింది';

  @override
  String get auditActionCashAdjusted => 'నగదు సర్దుబాటు చేయబడింది';

  @override
  String get auditActionCategoryArchived => 'ఖర్చు వర్గం ఆర్కైవ్ అయింది';

  @override
  String get auditActionOther => 'నమోదైన చర్య';

  @override
  String get searchUniversalHint =>
      'పార్టీ, UTR, బిల్లు నం., నోట్ లేదా ₹ వెతకండి…';

  @override
  String get searchTabAll => 'అన్నీ';

  @override
  String get searchTabParties => 'పార్టీలు';

  @override
  String get searchTabBills => 'బిల్లులు & UTRలు';

  @override
  String get searchSectionParties => 'పార్టీలు';

  @override
  String get searchSectionBills => 'సరిపోలిన బిల్లులు & చెల్లింపులు';

  @override
  String get searchNoBillsHint =>
      'UTR నంబర్, బిల్లు రెఫ్ (ఉదా. BILL-104), నోట్ లేదా రూపాయల మొత్తం ప్రయత్నించండి.';

  @override
  String get closingProofTitle => 'రోజువారీ క్లోజింగ్ స్లిప్';

  @override
  String get closingShareProof => 'క్లోజింగ్ స్లిప్ షేర్ చేయి';

  @override
  String get closingStampTallied => 'సరిపోయింది';

  @override
  String get closingStampShort => 'నగదు తక్కువ';

  @override
  String get closingStampOver => 'నగదు ఎక్కువ';

  @override
  String get closingDenominationsHeading => 'నగదు లెక్కింపు వివరాలు';

  @override
  String get closingCoinsLine => 'నాణేలు';

  @override
  String get closingTapToViewProof =>
      'ప్రూఫ్ స్లిప్ చూడటానికి & షేర్ చేయడానికి ఏదైనా క్లోజింగ్ నొక్కండి';
}
