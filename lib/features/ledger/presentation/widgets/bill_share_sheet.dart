import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_khata/app/theme/bill_style_cubit.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/platform/share_service.dart';
import 'package:smart_khata/core/theme/app_bill_template.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/dialogs.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/ledger/domain/ledger.dart';
import 'package:smart_khata/features/ledger/presentation/widgets/digital_bill_card.dart';

/// Shared 3-way bill template selector (`Invoice` | `Thermal` | `Khata`).
class BillStyleSelector extends StatelessWidget {
  const BillStyleSelector({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final BillTemplateStyle selected;
  final ValueChanged<BillTemplateStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final options = [
      (BillTemplateStyle.executive, l10n.billStyleExecutive),
      (BillTemplateStyle.thermal, l10n.billStyleThermal),
      (BillTemplateStyle.heritage, l10n.billStyleHeritage),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(
          alpha: isDark ? 0.10 : 0.06,
        ),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        children: [
          for (final (style, label) in options)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  AppHaptics.selection();
                  onChanged(style);
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: AppDurations.fast,
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: selected == style
                        ? (isDark
                              ? Colors.white.withValues(alpha: 0.16)
                              : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected == style
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                      fontWeight: selected == style
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Shared WhatsApp + System Share + Save Gallery + Copy Text action deck
/// bound to a rendered [RepaintBoundary] bill or statement key.
class BillShareActionDeck extends StatefulWidget {
  const BillShareActionDeck({
    required this.boundaryKey,
    required this.fileName,
    required this.captionText,
    this.phone,
    super.key,
  });

  final GlobalKey boundaryKey;
  final String fileName;
  final String captionText;
  final String? phone;

  @override
  State<BillShareActionDeck> createState() => _BillShareActionDeckState();
}

class _BillShareActionDeckState extends State<BillShareActionDeck> {
  bool _busy = false;

  Future<void> _share({required bool preferWhatsApp}) async {
    if (_busy) return;
    setState(() => _busy = true);
    AppHaptics.confirm();
    try {
      final png = await captureBoundaryPng(widget.boundaryKey);
      if (!mounted) return;
      final outcome = png != null
          ? await PlatformShareService.shareImage(
              pngBytes: png,
              fileName: widget.fileName,
              text: widget.captionText,
              phone: widget.phone,
              preferWhatsApp: preferWhatsApp,
            )
          : await PlatformShareService.shareText(
              text: widget.captionText,
              phone: widget.phone,
              preferWhatsApp: preferWhatsApp,
            );
      if (!mounted) return;
      final l10n = context.l10n;
      switch (outcome) {
        case ShareOutcome.whatsappOpened:
          showSavedMessage(context, l10n.shareOpeningWhatsApp);
        case ShareOutcome.chooserOpened:
          showSavedMessage(context, l10n.shareSheetOpened);
        case ShareOutcome.copiedFallback:
          showSavedMessage(context, l10n.receiptCopied);
        case ShareOutcome.unavailable:
          showSavedMessage(context, l10n.receiptCopied);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveToPhotos() async {
    if (_busy) return;
    setState(() => _busy = true);
    AppHaptics.confirm();
    try {
      final png = await captureBoundaryPng(widget.boundaryKey);
      if (!mounted) return;
      final saved =
          png != null &&
          await PlatformShareService.saveImageToGallery(
            pngBytes: png,
            fileName: widget.fileName,
          );
      if (!mounted) return;
      final l10n = context.l10n;
      showSavedMessage(
        context,
        saved ? l10n.billImageSaved : l10n.billImageSaveFailed,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyText() async {
    AppHaptics.confirm();
    await Clipboard.setData(ClipboardData(text: widget.captionText));
    if (!mounted) return;
    showSavedMessage(context, context.l10n.receiptCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Primary WhatsApp emerald CTA.
        SizedBox(
          height: AppSizes.buttonHeight,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF159A52),
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.control,
              ),
            ),
            onPressed: _busy
                ? null
                : () => unawaited(_share(preferWhatsApp: true)),
            icon: _busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(AppIcons.remind, size: 18),
            label: Text(
              l10n.actionSendWhatsApp,
              style: theme.textTheme.labelLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _UtilityActionPill(
                icon: AppIcons.remind,
                label: l10n.actionShareBill,
                tint: scheme.primary,
                onTap: _busy
                    ? null
                    : () => unawaited(_share(preferWhatsApp: false)),
              ),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            Expanded(
              child: _UtilityActionPill(
                icon: AppIcons.checkCircle,
                label: l10n.actionSaveBillImage,
                tint: context.semanticColors.receivable,
                onTap: _busy ? null : () => unawaited(_saveToPhotos()),
              ),
            ),
            const SizedBox(width: AppSpacing.xs + 2),
            Expanded(
              child: _UtilityActionPill(
                icon: AppIcons.copy,
                label: l10n.actionCopyText,
                tint: scheme.onSurface,
                onTap: _busy ? null : () => unawaited(_copyText()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _UtilityActionPill extends StatelessWidget {
  const _UtilityActionPill({
    required this.icon,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassPill(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: tint),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Instant Post-Save Proof Bill Sheet shown immediately after committing a
/// credit, payment, purchase, supplier payment, or shop expense.
Future<void> showPostSaveBillSheet(
  BuildContext context, {
  required String transactionId,
  required LedgerRepository ledger,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => GlassSheetFrame(
      child: _PostSaveBillSheet(transactionId: transactionId, ledger: ledger),
    ),
  );
}

class _PostSaveBillSheet extends StatefulWidget {
  const _PostSaveBillSheet({
    required this.transactionId,
    required this.ledger,
  });

  final String transactionId;
  final LedgerRepository ledger;

  @override
  State<_PostSaveBillSheet> createState() => _PostSaveBillSheetState();
}

class _PostSaveBillSheetState extends State<_PostSaveBillSheet> {
  final GlobalKey _billKey = GlobalKey();
  LoadState<TransactionDetail?> _state = const Loading();
  BillTemplateStyle _localStyle = BillTemplateStyle.executive;

  @override
  void initState() {
    super.initState();
    final cubit = _maybeBillStyleCubit(context);
    if (cubit != null) _localStyle = cubit.state;
    unawaited(_load());
  }

  BillStyleCubit? _maybeBillStyleCubit(BuildContext context) {
    try {
      return context.read<BillStyleCubit>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _load() async {
    final res = await widget.ledger.getTransactionDetail(widget.transactionId);
    if (!mounted) return;
    setState(() => _state = LoadState.from(res));
  }

  void _setStyle(BillTemplateStyle style) {
    setState(() => _localStyle = style);
    final cubit = _maybeBillStyleCubit(context);
    if (cubit != null) unawaited(cubit.setBillStyle(style));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final tag = Localizations.localeOf(context).toLanguageTag();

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
          child: switch (_state) {
            Loading() => const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: LoadingView(),
            ),
            LoadFailed() || Loaded(value: null) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.errorLoadFailed),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.actionDone),
                  ),
                ],
              ),
            ),
            Loaded(value: final detail?) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: semantic.receivable.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        AppIcons.check,
                        size: 16,
                        color: semantic.receivable,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.billReadyTitle,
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
                BillStyleSelector(
                  selected: _localStyle,
                  onChanged: _setStyle,
                ),
                const SizedBox(height: AppSpacing.md),
                DigitalBillCard(
                  detail: detail,
                  style: _localStyle,
                  captureKey: _billKey,
                ),
                const SizedBox(height: AppSpacing.md),
                BillShareActionDeck(
                  boundaryKey: _billKey,
                  fileName: 'SmartKhata_${detail.voucherCode}.png',
                  captionText: BillTextFormatter.buildCaption(
                    l10n: l10n,
                    detail: detail,
                    localeTag: tag,
                  ),
                  phone: detail.partyPhone,
                ),
              ],
            ),
          },
        ),
      ),
    );
  }
}
