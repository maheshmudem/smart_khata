import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/app/theme/shop_upi_cubit.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/qr/upi_uri.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/qr_code_box.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/bill_share_sheet.dart';
import 'package:smart_khata/features/parties/domain/party.dart';

/// Opens a branded visual Mini-Statement PNG share sheet for one party account
/// (strictly one role — customer or supplier, never netted).
Future<void> showStatementShareSheet(
  BuildContext context, {
  required String shopName,
  required PartyDetails party,
  required PartyAccountSummary account,
  required List<LedgerLine> lines,
  required String plainTextStatement,
  String? shopPhone,
  String? shopUpiId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => GlassSheetFrame(
      child: _StatementShareSheet(
        shopName: shopName,
        shopPhone: shopPhone,
        shopUpiId: shopUpiId,
        party: party,
        account: account,
        lines: lines,
        plainTextStatement: plainTextStatement,
      ),
    ),
  );
}

class _StatementShareSheet extends StatefulWidget {
  const _StatementShareSheet({
    required this.shopName,
    required this.party,
    required this.account,
    required this.lines,
    required this.plainTextStatement,
    this.shopPhone,
    this.shopUpiId,
  });

  final String shopName;
  final String? shopPhone;
  final String? shopUpiId;
  final PartyDetails party;
  final PartyAccountSummary account;
  final List<LedgerLine> lines;
  final String plainTextStatement;

  @override
  State<_StatementShareSheet> createState() => _StatementShareSheetState();
}

class _StatementShareSheetState extends State<_StatementShareSheet> {
  final GlobalKey _cardKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tag = Localizations.localeOf(context).toLanguageTag();
    final kind = BalanceKind.of(widget.account.role, widget.account.balance);
    final roleLabel = widget.account.role == PartyRole.supplier
        ? l10n.billSupplierAccount
        : l10n.billCustomerAccount;
    const ink = Color(0xFF14213D);
    const muted = Color(0xFF5B6B82);
    const border = Color(0xFFE1E9F4);

    var resolvedUpi = widget.shopUpiId;
    if (resolvedUpi == null) {
      try {
        resolvedUpi = context.watch<ShopUpiCubit>().state;
      } on ProviderNotFoundException {
        resolvedUpi = null;
      }
    }
    final upiPayUri =
        widget.account.role == PartyRole.customer &&
            widget.account.balance.paise > 0
        ? UpiUriBuilder.build(
            vpa: resolvedUpi,
            payeeName: widget.shopName,
            amount: widget.account.balance,
            note: widget.party.name,
          )
        : null;

    final cleanedParty = widget.party.name
        .replaceAll(RegExp('[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '')
        .toLowerCase();
    final safePartyFile = cleanedParty.isEmpty ? 'account' : cleanedParty;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.statementCardTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.actionDone),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              RepaintBoundary(
                key: _cardKey,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppRadius.card,
                    border: Border.all(color: border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x160D2B5E),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: AppRadius.card,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF0A5FE0), Color(0xFF0D2B5E)],
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.shopName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.16,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                    ),
                                    child: Text(
                                      roleLabel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.shopPhone case final p?
                                  when p.trim().isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  ContactText.displayPhone(p.trim()),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.84),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                widget.party.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: ink,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F8FF),
                                  borderRadius: AppRadius.control,
                                  border: Border.all(color: border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.balanceLabel(kind),
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: muted,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              MoneyFormatter.format(
                                                widget.account.balance.abs(),
                                              ),
                                              style:
                                                  AppTheme.amountStyle(
                                                    theme
                                                        .textTheme
                                                        .headlineSmall,
                                                  )?.copyWith(
                                                    color: ink,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      AppIcons.shieldOk,
                                      size: 20,
                                      color: Color(0xFF0D9668),
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.lines.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(
                                  l10n.statementRecentHeading,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: muted,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                for (final (idx, line)
                                    in widget.lines.take(6).indexed) ...[
                                  if (idx > 0)
                                    const Divider(height: 1, color: border),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l10n.transactionLabel(
                                                  line.type,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: ink,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              Text(
                                                DateFormat.MMMd(tag).format(
                                                  line.effectiveAt.toLocal(),
                                                ),
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: muted,
                                                      fontSize: 10.5,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '${line.signedAmount.isNegative ? '−' : '+'}'
                                              '${MoneyFormatter.format(line.signedAmount.abs())}',
                                              style:
                                                  AppTheme.amountStyle(
                                                    theme.textTheme.bodySmall,
                                                  )?.copyWith(
                                                    color:
                                                        line
                                                            .signedAmount
                                                            .isNegative
                                                        ? const Color(
                                                            0xFF0D9668,
                                                          )
                                                        : const Color(
                                                            0xFFC96A10,
                                                          ),
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            Text(
                                              MoneyFormatter.format(
                                                line.runningBalance.abs(),
                                              ),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: muted,
                                                    fontSize: 10.5,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                              if (upiPayUri != null && resolvedUpi != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F8FD),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: border),
                                  ),
                                  child: Row(
                                    children: [
                                      QrCodeBox(
                                        data: upiPayUri,
                                        size: 76,
                                        padding: 5,
                                        borderRadius: 8,
                                        borderColor: border,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              l10n.upiQrScanToPayAmount(
                                                MoneyFormatter.format(
                                                  widget.account.balance,
                                                ),
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                    color: ink,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              resolvedUpi,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: const Color(
                                                      0xFF0A5FE0,
                                                    ),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              const Divider(height: 1, color: border),
                              const SizedBox(height: 6),
                              Text(
                                l10n.billFooterVerified,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              BillShareActionDeck(
                boundaryKey: _cardKey,
                fileName: 'SmartKhata_Statement_$safePartyFile.png',
                captionText: widget.plainTextStatement,
                phone: widget.party.phone,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
