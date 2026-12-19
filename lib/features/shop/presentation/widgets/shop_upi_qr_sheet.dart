import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/app/theme/shop_upi_cubit.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/qr/upi_uri.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/app_text_fields.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/qr_code_box.dart';
import 'package:smart_khata/features/ledger/domain/entry_type.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/bill_share_sheet.dart';

/// Opens a branded, 100% offline NPCI Shop UPI QR Standee sheet.
///
/// Works in two modes:
/// - **Counter Standee** (from Home or More): shows the shop's open-amount QR
///   with instant custom-amount input (`+₹100`, `+₹500`, `Clear`).
/// - **Customer Due Pay QR** (from Party Detail): pre-fills the customer's
///   exact due so GPay/PhonePe/Paytm auto-populate the amount, with a 1-tap
///   "Record UPI payment" handoff once paid.
Future<void> showShopUpiQrSheet(
  BuildContext context, {
  required String shopName,
  String? shopPhone,
  String? shopLocality,
  String? partyId,
  String? partyName,
  String? partyPhone,
  Money? initialAmount,
  String? referenceNote,
  String? overrideUpiId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => GlassSheetFrame(
      child: _ShopUpiQrSheet(
        shopName: shopName,
        shopPhone: shopPhone,
        shopLocality: shopLocality,
        partyId: partyId,
        partyName: partyName,
        partyPhone: partyPhone,
        initialAmount: initialAmount,
        referenceNote: referenceNote,
        overrideUpiId: overrideUpiId,
      ),
    ),
  );
}

class _ShopUpiQrSheet extends StatefulWidget {
  const _ShopUpiQrSheet({
    required this.shopName,
    this.shopPhone,
    this.shopLocality,
    this.partyId,
    this.partyName,
    this.partyPhone,
    this.initialAmount,
    this.referenceNote,
    this.overrideUpiId,
  });

  final String shopName;
  final String? shopPhone;
  final String? shopLocality;
  final String? partyId;
  final String? partyName;
  final String? partyPhone;
  final Money? initialAmount;
  final String? referenceNote;
  final String? overrideUpiId;

  @override
  State<_ShopUpiQrSheet> createState() => _ShopUpiQrSheetState();
}

class _ShopUpiQrSheetState extends State<_ShopUpiQrSheet> {
  final GlobalKey _cardKey = GlobalKey();
  late final TextEditingController _amountController;
  final TextEditingController _vpaController = TextEditingController();
  Money? _amount;
  String? _vpaError;
  bool _editingVpa = false;

  @override
  void initState() {
    super.initState();
    _amount = (widget.initialAmount != null && widget.initialAmount!.paise > 0)
        ? widget.initialAmount
        : null;
    _amountController = TextEditingController(
      text: _amount == null ? '' : MoneyFormatter.toInputText(_amount!),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _vpaController.dispose();
    super.dispose();
  }

  ShopUpiCubit? _maybeCubit(BuildContext context) {
    try {
      return context.watch<ShopUpiCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _setAmount(Money? next) {
    final positive = (next != null && next.paise > 0) ? next : null;
    final text = positive == null ? '' : MoneyFormatter.toInputText(positive);
    setState(() {
      _amount = positive;
      _amountController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  void _addStep(int rupees) {
    AppHaptics.selection();
    final base = _amount?.paise ?? 0;
    final next = base + rupees * Money.paisePerRupee;
    if (next <= Money.maxPaise) {
      _setAmount(Money.fromPaise(next));
    }
  }

  Future<void> _saveInlineVpa(ShopUpiCubit? cubit) async {
    final l10n = context.l10n;
    final raw = UpiUriBuilder.normalizeVpa(_vpaController.text);
    if (!UpiUriBuilder.isValidVpa(raw)) {
      setState(() => _vpaError = l10n.shopUpiIdInvalid);
      return;
    }
    AppHaptics.confirm();
    setState(() {
      _vpaError = null;
      _editingVpa = false;
    });
    if (cubit != null) {
      await cubit.setUpiId(raw);
    }
  }

  void _recordPayment(BuildContext context) {
    final router = GoRouter.of(context);
    AppHaptics.confirm();
    final location = AppRoutes.entry(
      EntryType.customerPayment,
      partyId: widget.partyId,
      amountPaise: _amount?.paise,
      method: PaymentMethod.upi,
    );
    Navigator.of(context).pop();
    unawaited(router.push(location));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cubit = _maybeCubit(context);
    final upiId = widget.overrideUpiId ?? cubit?.state;
    final hasValidUpi = UpiUriBuilder.isValidVpa(upiId);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.92,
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
                        l10n.upiQrTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (hasValidUpi && !_editingVpa && cubit != null)
                      IconButton(
                        tooltip: l10n.shopUpiIdLabel,
                        onPressed: () {
                          _vpaController.text = upiId ?? '';
                          setState(() {
                            _editingVpa = true;
                            _vpaError = null;
                          });
                        },
                        icon: const Icon(AppIcons.edit, size: 18),
                      ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.actionDone),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                if (!hasValidUpi || _editingVpa)
                  _InlineUpiSetupCard(
                    controller: _vpaController,
                    errorText: _vpaError,
                    onSave: () => _saveInlineVpa(cubit),
                    onCancel: hasValidUpi
                        ? () => setState(() => _editingVpa = false)
                        : null,
                  )
                else
                  _buildStandeeBody(context, upiId!),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStandeeBody(BuildContext context, String upiId) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final uri = UpiUriBuilder.build(
      vpa: upiId,
      payeeName: widget.shopName,
      amount: _amount,
      note: widget.referenceNote ?? widget.partyName,
    )!;
    final formattedAmount = _amount == null
        ? null
        : MoneyFormatter.format(_amount!);
    final scanHeadline = formattedAmount == null
        ? l10n.upiQrScanToPay
        : l10n.upiQrScanToPayAmount(formattedAmount);
    final caption = formattedAmount == null
        ? l10n.upiQrShareCaption(widget.shopName, upiId)
        : l10n.upiQrShareCaptionAmount(formattedAmount, widget.shopName, upiId);
    final cleanedShop = widget.shopName
        .replaceAll(RegExp('[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '')
        .toLowerCase();
    final safeShop = cleanedShop.isEmpty ? 'shop' : cleanedShop;
    final fileName = 'SmartKhata_UPI_$safeShop.png';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _cardKey,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadius.card,
              border: Border.all(color: const Color(0xFFDCE6F4)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x180D2B5E),
                  blurRadius: 18,
                  offset: Offset(0, 8),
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
                        colors: [Color(0xFF0A5FE0), Color(0xFF0F274F)],
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          widget.shopName,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            upiId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                    child: Column(
                      children: [
                        if (widget.partyName case final p?
                            when p.trim().isNotEmpty) ...[
                          Text(
                            p.trim(),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: const Color(0xFF475569),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        QrCodeBox(
                          data: uri,
                          size: 204,
                          padding: 10,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          scanHeadline,
                          textAlign: TextAlign.center,
                          style:
                              AppTheme.amountStyle(
                                theme.textTheme.titleSmall,
                              )?.copyWith(
                                color: const Color(0xFF0F172A),
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.billFooterVerified,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: const Color(0xFF64748B),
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
        // Counter quick-amount selector & Copy UPI ID row.
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'^\d{0,7}(\.\d{0,2})?$'),
                  ),
                ],
                decoration: InputDecoration(
                  isDense: true,
                  prefixText: '₹ ',
                  hintText: l10n.upiQrAmountHint,
                ),
                onChanged: (raw) {
                  final parsed = _parseRupees(raw);
                  setState(() => _amount = parsed);
                },
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            IconButton.filledTonal(
              tooltip: l10n.actionCopyText,
              onPressed: () async {
                AppHaptics.selection();
                await Clipboard.setData(ClipboardData(text: upiId));
                if (context.mounted) {
                  showSavedMessage(context, l10n.upiQrCopied);
                }
              },
              icon: const Icon(AppIcons.copy, size: 18),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ActionChip(
              label: const Text('+₹100'),
              onPressed: () => _addStep(100),
            ),
            ActionChip(
              label: const Text('+₹500'),
              onPressed: () => _addStep(500),
            ),
            if (_amount != null)
              ActionChip(
                label: Text(l10n.upiQrClearAmount),
                onPressed: () {
                  AppHaptics.selection();
                  _setAmount(null);
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        BillShareActionDeck(
          boundaryKey: _cardKey,
          fileName: fileName,
          captionText: caption,
          phone: widget.partyPhone,
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: () => _recordPayment(context),
          style: OutlinedButton.styleFrom(
            foregroundColor: context.semanticColors.receivable,
            side: BorderSide(
              color: context.semanticColors.receivable.withValues(alpha: 0.45),
            ),
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          icon: const Icon(AppIcons.moneyIn, size: 18),
          label: Text(
            l10n.upiQrRecordPayment,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  static Money? _parseRupees(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(trimmed)) return null;
    final parts = trimmed.split('.');
    final rupees = int.tryParse(parts[0]) ?? 0;
    final paise = parts.length == 2
        ? int.tryParse(parts[1].padRight(2, '0')) ?? 0
        : 0;
    final total = rupees * 100 + paise;
    if (total <= 0 || total > Money.maxPaise) return null;
    return Money.fromPaise(total);
  }
}

class _InlineUpiSetupCard extends StatelessWidget {
  const _InlineUpiSetupCard({
    required this.controller,
    required this.errorText,
    required this.onSave,
    this.onCancel,
  });

  final TextEditingController controller;
  final String? errorText;
  final VoidCallback onSave;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.08),
            borderRadius: AppRadius.card,
          ),
          child: Row(
            children: [
              Icon(AppIcons.upi, size: 28, color: scheme.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.upiQrSetPromptTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.upiQrSetPromptBody,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: l10n.shopUpiIdLabel,
          helperText: l10n.shopUpiIdHelper,
          leadingIcon: AppIcons.upi,
          leadingTint: scheme.primary,
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          errorText: errorText,
        ),
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          label: l10n.upiQrSetNow,
          icon: AppIcons.upi,
          onPressed: onSave,
        ),
        if (onCancel != null) ...[
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: onCancel,
            child: Text(l10n.actionCancel),
          ),
        ],
      ],
    );
  }
}
