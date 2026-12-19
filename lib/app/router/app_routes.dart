import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';

/// Route paths. Navigate with these constants, never with string literals.
abstract final class AppRoutes {
  // First run (WF-001, WF-002, WF-004).
  static const String onboardingLanguage = '/onboarding/language';
  static const String onboardingShop = '/onboarding/shop';
  static const String onboardingDone = '/onboarding/done';

  // Shell tabs.
  static const String home = '/home';
  static const String parties = '/parties';
  static const String reports = '/reports';
  static const String more = '/more';

  // Full-screen pages above the shell, so the bottom bar never competes
  // with a form's Save button.
  static const String partyNew = '/new-party';
  static const String partyDetailPattern = '/party/:id';
  static const String partyEditPattern = '/party/:id/edit';
  static const String shopProfile = '/shop-profile';
  static const String expenseNew = '/expense/new';
  static const String cashBook = '/cash-book';
  static const String dailyClose = '/daily-close';
  static const String backupVault = '/vault';
  static const String auditTrail = '/audit-trail';

  /// Debug builds only.
  static const String gallery = '/gallery';

  static const String _onboardingPrefix = '/onboarding';

  /// The Parties tab opened on [role].
  static String partiesFor(PartyRole role) => '$parties?role=${role.code}';

  /// The Reports tab opened directly on a sub-tab (`overview`, `outstanding`,
  /// `aging`, or `expenses`).
  static String reportsFor(String tab) => '$reports?tab=$tab';

  /// The add-party form, with [role] already ticked.
  static String partyNewFor(PartyRole role) => '$partyNew?role=${role.code}';

  /// The add-party form opened from inside an entry: on save it returns to
  /// the entry with the new party's ID instead of opening its page.
  static String partyNewToPick(PartyRole role) =>
      '$partyNew?role=${role.code}&$pickParam=1';

  static const String pickParam = 'pick';

  /// Give credit / receive payment / purchase / pay supplier (WF-030..033),
  /// optionally pre-filled with a party, integer-paise amount, and note.
  static const String entryPattern = '/entry/:type';

  static String entry(
    EntryType type, {
    String? partyId,
    int? amountPaise,
    String? note,
    PaymentMethod? method,
  }) {
    final params = <String, String>{
      if (partyId != null && partyId.isNotEmpty) 'party': partyId,
      if (amountPaise != null && amountPaise > 0) 'amount': '$amountPaise',
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      if (method != null) 'method': method.code,
    };
    return Uri(
      path: '/entry/${type.code}',
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }

  /// Parses an optional `method` query parameter (`cash`, `upi`, `bank_transfer`).
  static PaymentMethod? methodFrom(Map<String, String> query) {
    final code = query['method'];
    if (code == null || code.isEmpty) return null;
    for (final m in PaymentMethod.values) {
      if (m.code == code) return m;
    }
    return null;
  }

  /// Opens the shop expense form, optionally pre-filled from the calculator.
  static String expenseNewWith({int? amountPaise, String? note}) {
    final params = <String, String>{
      if (amountPaise != null && amountPaise > 0) 'amount': '$amountPaise',
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    };
    return Uri(
      path: expenseNew,
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }

  /// Parses an optional positive integer-paise `amount` query parameter.
  static int? amountPaiseFrom(Map<String, String> query) {
    final raw = query['amount'];
    if (raw == null || raw.isEmpty) return null;
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  /// Parses an optional `note` query parameter (trimmed, capped at 200 chars).
  static String? noteFrom(Map<String, String> query) {
    final raw = query['note']?.trim();
    if (raw == null || raw.isEmpty) return null;
    return raw.length > 200 ? raw.substring(0, 200) : raw;
  }

  static String partyDetail(String partyId) => '/party/$partyId';

  static String partyEdit(String partyId) => '/party/$partyId/edit';

  /// Reads a `role` query parameter written by the helpers above.
  static PartyRole? roleFrom(Map<String, String> query) {
    final code = query['role'];
    for (final role in PartyRole.values) {
      if (role.code == code) return role;
    }
    return null;
  }

  /// Where to send the owner instead of [location], or `null` to stay.
  ///
  /// Until first-run setup is finished every route leads to onboarding;
  /// afterwards onboarding routes lead home.
  static String? redirect({
    required bool onboardingComplete,
    required String location,
  }) {
    final inOnboarding = location.startsWith(_onboardingPrefix);
    if (!onboardingComplete) return inOnboarding ? null : onboardingLanguage;
    return inOnboarding ? home : null;
  }
}
