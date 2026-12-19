import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/platform/share_service.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/l10n/generated/app_localizations.dart';

/// Pure localized plain-text formatters for WhatsApp/SMS clipboard handoffs.
///
/// Honors Invariant 13: never claims "delivered" or "sent", and never emits
/// forbidden V1 terms ("Profit", "Net worth", "GST-compliant").
abstract final class ShopShareFormatter {
  /// Builds a concise bilingual payment reminder ready to paste into WhatsApp.
  static String paymentReminder({
    required AppLocalizations l10n,
    required String partyName,
    required String shopName,
    required Money amount,
  }) => l10n.reminderTemplate(
    partyName,
    shopName.trim().isEmpty ? l10n.appTitle : shopName,
    MoneyFormatter.format(amount.abs()),
  );

  /// Builds an End-of-Day Kirana shop brief from a live [DashboardSummary].
  static String dailyBrief({
    required AppLocalizations l10n,
    required DashboardSummary summary,
    required String localeTag,
  }) {
    final date = DateFormat.yMMMd(localeTag).format(
      DateTime(summary.today.year, summary.today.month, summary.today.day),
    );
    final buf = StringBuffer()
      ..writeln(l10n.homeBriefHeader(summary.shopName, date))
      ..writeln(
        l10n.homeBriefTodayLine(
          MoneyFormatter.format(summary.todayCredit),
          MoneyFormatter.format(summary.todayCollections),
          MoneyFormatter.format(summary.todayExpenses),
        ),
      )
      ..writeln(
        l10n.homeBriefBalancesLine(
          MoneyFormatter.format(summary.customers.owed),
          MoneyFormatter.format(summary.suppliers.owed),
        ),
      )
      ..writeln(
        l10n.homeBriefDrawerLine(
          MoneyFormatter.format(summary.cashBalance),
          MoneyFormatter.format(summary.bankBalance),
        ),
      );
    if (summary.overdueCount > 0) {
      buf.writeln(
        l10n.homeBriefOverdueLine(
          summary.overdueCount,
          MoneyFormatter.format(summary.overdueTotal),
        ),
      );
    }
    return buf.toString().trimRight();
  }

  /// Copies a payment reminder and opens WhatsApp / Share Sheet offline when
  /// available, falling back seamlessly to clipboard feedback.
  static Future<void> copyPaymentReminder(
    BuildContext context, {
    required String partyName,
    required String shopName,
    required Money amount,
    String? phone,
    bool openWhatsApp = true,
  }) async {
    final l10n = context.l10n;
    AppHaptics.confirm();
    final text = paymentReminder(
      l10n: l10n,
      partyName: partyName,
      shopName: shopName,
      amount: amount,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (openWhatsApp) {
      final outcome = await PlatformShareService.shareText(
        text: text,
        phone: phone,
        preferWhatsApp: true,
      );
      if (!context.mounted) return;
      if (outcome == ShareOutcome.whatsappOpened) {
        showSavedMessage(context, l10n.shareOpeningWhatsApp);
        return;
      }
      if (outcome == ShareOutcome.chooserOpened) {
        showSavedMessage(context, l10n.shareSheetOpened);
        return;
      }
    }
    if (!context.mounted) return;
    showSavedMessage(context, l10n.reminderCopied);
  }

  /// Copies today's shop brief and opens Android Share Sheet when available.
  static Future<void> copyDailyBrief(
    BuildContext context, {
    required DashboardSummary summary,
    bool openShareSheet = true,
  }) async {
    final l10n = context.l10n;
    final tag = Localizations.localeOf(context).toLanguageTag();
    AppHaptics.confirm();
    final text = dailyBrief(l10n: l10n, summary: summary, localeTag: tag);
    await Clipboard.setData(ClipboardData(text: text));
    if (openShareSheet) {
      final outcome = await PlatformShareService.shareText(
        text: text,
        preferWhatsApp: true,
      );
      if (!context.mounted) return;
      if (outcome == ShareOutcome.whatsappOpened) {
        showSavedMessage(context, l10n.shareOpeningWhatsApp);
        return;
      }
      if (outcome == ShareOutcome.chooserOpened) {
        showSavedMessage(context, l10n.shareSheetOpened);
        return;
      }
    }
    if (!context.mounted) return;
    showSavedMessage(context, l10n.homeDailyBriefCopied);
  }
}
