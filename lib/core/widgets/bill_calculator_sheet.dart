import 'package:flutter/material.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/widgets/app_buttons.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/receipt_paper.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';

/// Destination chosen from the standalone Bill Calculator sheet.
enum BillCalculatorTarget {
  /// Use/copy the computed amount only (default for in-form calculator).
  copyOnly,

  /// Open Give Credit pre-filled with the computed total and breakdown.
  customerCredit,

  /// Open Add Purchase pre-filled with the computed total and breakdown.
  supplierPurchase,

  /// Open Add Expense pre-filled with the computed total and breakdown.
  expense,
}

/// Result returned when the merchant taps an action in [showBillCalculatorSheet].
final class BillCalculatorResult {
  const BillCalculatorResult({
    required this.amount,
    this.breakdown,
    this.target = BillCalculatorTarget.copyOnly,
  });

  final Money amount;

  /// Human-readable itemized expression (e.g. `120 + 45 × 2`), or `null` if
  /// the owner opted out or entered only a single number.
  final String? breakdown;

  /// Where to route the calculated bill (defaults to [BillCalculatorTarget.copyOnly]).
  final BillCalculatorTarget target;
}

/// Pure integer-paise expression evaluator for the counter bill calculator.
///
/// Uses integer arithmetic exclusively (never floating point) and respects
/// standard `×` precedence before `+` and `−` so `120 + 45 × 2 = ₹210`.
abstract final class BillCalculatorEngine {
  static const int _maxPaise = 99999999999; // ₹99,99,99,999.99

  /// Evaluates [expression] (tokens separated by `+`, `-`, `×`) into exact
  /// integer-paise [Money], or `null` if invalid/empty.
  static Money? evaluate(String expression) {
    final trimmed = expression.trim();
    if (trimmed.isEmpty) return Money.zero;

    final values = <int>[];
    final ops = <String>[];
    final buf = StringBuffer();

    void flushNumber() {
      final token = buf.toString().trim();
      buf.clear();
      if (token.isEmpty) return;
      final parsed = Money.tryParse(token);
      if (parsed == null) return;
      values.add(parsed.paise);
    }

    for (var i = 0; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if (ch == '+' || ch == '-' || ch == '−' || ch == '×' || ch == '*') {
        flushNumber();
        if (values.isNotEmpty) {
          // Replace trailing operator if user tapped two operators in a row.
          if (ops.length == values.length) {
            ops[ops.length - 1] = ch == '*' ? '×' : (ch == '−' ? '-' : ch);
          } else {
            ops.add(ch == '*' ? '×' : (ch == '−' ? '-' : ch));
          }
        }
      } else if (ch != ' ') {
        buf.write(ch);
      }
    }
    flushNumber();

    if (values.isEmpty) return Money.zero;

    // Pass 1: Resolve exact integer multiplications (`paise * quantity`).
    // When multiplying two rupee inputs represented in paise (e.g. ₹45.00 × 2.00),
    // `a * b` has scale 100*100 = 10000, so divide by 100 with half-up rounding.
    final reducedValues = <int>[values.first];
    final reducedOps = <String>[];
    final opCount = ops.length < values.length - 1
        ? ops.length
        : values.length - 1;
    for (var i = 0; i < opCount; i++) {
      final op = ops[i];
      final next = values[i + 1];
      if (op == '×') {
        final prev = reducedValues.removeLast();
        final product = (prev * next + 50) ~/ 100;
        reducedValues.add(product.clamp(-_maxPaise, _maxPaise));
      } else {
        reducedOps.add(op);
        reducedValues.add(next);
      }
    }

    // Pass 2: Sum & subtract in exact integer paise.
    var total = reducedValues.first;
    for (var i = 0; i < reducedOps.length; i++) {
      final next = reducedValues[i + 1];
      total = reducedOps[i] == '+' ? total + next : total - next;
      total = total.clamp(-_maxPaise, _maxPaise);
    }
    return Money.fromPaise(total);
  }
}

/// Opens a fast, offline, integer-paise counter bill calculator sheet.
///
/// When [showDirectActions] is true (standalone counter mode), also renders
/// 1-tap handoff pills to start Give Credit, Add Purchase, or Add Expense
/// directly with the computed total and itemized breakdown pre-filled.
Future<BillCalculatorResult?> showBillCalculatorSheet(
  BuildContext context, {
  Money? initialAmount,
  bool showDirectActions = false,
}) {
  return showModalBottomSheet<BillCalculatorResult>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => GlassSheetFrame(
      child: _BillCalculatorSheet(
        initialAmount: initialAmount,
        showDirectActions: showDirectActions,
      ),
    ),
  );
}

class _BillCalculatorSheet extends StatefulWidget {
  const _BillCalculatorSheet({
    this.initialAmount,
    this.showDirectActions = false,
  });

  final Money? initialAmount;
  final bool showDirectActions;

  @override
  State<_BillCalculatorSheet> createState() => _BillCalculatorSheetState();
}

class _BillCalculatorSheetState extends State<_BillCalculatorSheet> {
  late String _expr;
  bool _includeBreakdown = true;

  @override
  void initState() {
    super.initState();
    final start = widget.initialAmount;
    _expr = start != null && start.isPositive
        ? MoneyFormatter.toInputText(start)
        : '';
  }

  Money get _total => BillCalculatorEngine.evaluate(_expr) ?? Money.zero;

  bool get _hasOperators =>
      _expr.contains('+') || _expr.contains('−') || _expr.contains('×');

  String get _currentNumberSegment {
    final parts = _expr.split(RegExp('[+−×]'));
    return parts.isEmpty ? '' : parts.last.trim();
  }

  void _tapDigit(String digit) {
    AppHaptics.selection();
    final seg = _currentNumberSegment;
    if (digit == '.') {
      if (seg.contains('.')) return;
      setState(() => _expr += seg.isEmpty ? '0.' : '.');
      return;
    }
    if (seg.contains('.')) {
      final decimals = seg.split('.').last;
      if (decimals.length >= 2) return;
    } else if (seg.length >= 7) {
      return;
    }
    setState(() => _expr += digit);
  }

  void _tapOperator(String op) {
    AppHaptics.selection();
    final trimmed = _expr.trimRight();
    if (trimmed.isEmpty) return;
    final last = trimmed[trimmed.length - 1];
    if (last == '+' || last == '−' || last == '×') {
      setState(
        () => _expr = '${trimmed.substring(0, trimmed.length - 1)}$op ',
      );
      return;
    }
    setState(() => _expr = '$trimmed $op ');
  }

  void _backspace() {
    AppHaptics.selection();
    if (_expr.isEmpty) return;
    setState(() {
      var trimmed = _expr.trimRight();
      if (trimmed.isNotEmpty) {
        trimmed = trimmed.substring(0, trimmed.length - 1).trimRight();
      }
      _expr = trimmed;
    });
  }

  void _clear() {
    AppHaptics.light();
    setState(() => _expr = '');
  }

  void _apply([BillCalculatorTarget target = BillCalculatorTarget.copyOnly]) {
    final total = _total;
    if (!total.isPositive) return;
    AppHaptics.confirm();
    final cleanExpr = _expr.trim().replaceAll(RegExp(r'\s*[+−×]\s*$'), '');
    Navigator.of(context).pop(
      BillCalculatorResult(
        amount: total,
        breakdown: _includeBreakdown && _hasOperators && cleanExpr.isNotEmpty
            ? cleanExpr
            : null,
        target: target,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = _total;
    final canUse = total.isPositive;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    AppIcons.dailyClose,
                    size: AppSizes.iconMd,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.calculatorTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(AppIcons.close, size: AppSizes.iconSm),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              // Live thermal receipt tape display.
              ReceiptPaperCard(
                topAccentColor: scheme.primary,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md + 2,
                  AppSpacing.md,
                  AppSpacing.md + 2,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _expr.isEmpty ? l10n.calculatorEmptyHint : _expr,
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const ReceiptDashedDivider(verticalPadding: AppSpacing.sm),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        MoneyFormatter.format(total),
                        style:
                            AppTheme.amountStyle(
                              theme.textTheme.displaySmall,
                            )?.copyWith(
                              color: total.isNegative
                                  ? scheme.error
                                  : scheme.onSurface,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_hasOperators) ...[
                const SizedBox(height: AppSpacing.xs),
                InkWell(
                  borderRadius: AppRadius.badge,
                  onTap: () {
                    AppHaptics.selection();
                    setState(() => _includeBreakdown = !_includeBreakdown);
                  },
                  child: Row(
                    children: [
                      Checkbox(
                        value: _includeBreakdown,
                        visualDensity: VisualDensity.compact,
                        onChanged: (v) {
                          AppHaptics.selection();
                          setState(() => _includeBreakdown = v ?? true);
                        },
                      ),
                      Expanded(
                        child: Text(
                          l10n.calculatorIncludeBreakdown,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else
                const SizedBox(height: AppSpacing.sm),
              // 4-column tactile counter keypad.
              _KeypadGrid(
                onDigit: _tapDigit,
                onOperator: _tapOperator,
                onBackspace: _backspace,
                onClear: _clear,
              ),
              const SizedBox(height: AppSpacing.md),
              if (widget.showDirectActions) ...[
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs + 2,
                  children: [
                    _DirectHandoffChip(
                      icon: AppIcons.creditGiven,
                      label: l10n.actionGiveCredit,
                      tint: scheme.primary,
                      enabled: canUse,
                      onTap: () => _apply(BillCalculatorTarget.customerCredit),
                    ),
                    _DirectHandoffChip(
                      icon: AppIcons.supplierPurchase,
                      label: l10n.actionAddPurchase,
                      tint: scheme.secondary,
                      enabled: canUse,
                      onTap: () =>
                          _apply(BillCalculatorTarget.supplierPurchase),
                    ),
                    _DirectHandoffChip(
                      icon: AppIcons.expense,
                      label: l10n.quickAddExpense,
                      tint: scheme.error,
                      enabled: canUse,
                      onTap: () => _apply(BillCalculatorTarget.expense),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppPrimaryButton(
                label: l10n.calculatorUseAmount(
                  MoneyFormatter.format(canUse ? total : Money.zero),
                ),
                icon: AppIcons.check,
                onPressed: canUse ? _apply : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeypadGrid extends StatelessWidget {
  const _KeypadGrid({
    required this.onDigit,
    required this.onOperator,
    required this.onBackspace,
    required this.onClear,
  });

  final ValueChanged<String> onDigit;
  final ValueChanged<String> onOperator;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = [
      [
        ('7', () => onDigit('7'), false),
        ('8', () => onDigit('8'), false),
        ('9', () => onDigit('9'), false),
        ('×', () => onOperator('×'), true),
      ],
      [
        ('4', () => onDigit('4'), false),
        ('5', () => onDigit('5'), false),
        ('6', () => onDigit('6'), false),
        ('−', () => onOperator('−'), true),
      ],
      [
        ('1', () => onDigit('1'), false),
        ('2', () => onDigit('2'), false),
        ('3', () => onDigit('3'), false),
        ('+', () => onOperator('+'), true),
      ],
      [
        ('C', onClear, true),
        ('0', () => onDigit('0'), false),
        ('.', () => onDigit('.'), false),
        ('⌫', onBackspace, true),
      ],
    ];

    return Column(
      children: [
        for (final (r, row) in rows.indexed) ...[
          if (r > 0) const SizedBox(height: AppSpacing.xs + 2),
          Row(
            children: [
              for (final (c, (label, onTap, isOp)) in row.indexed) ...[
                if (c > 0) const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: TactileScale(
                    scale: 0.94,
                    child: Material(
                      color: isOp
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerLowest,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.control,
                        side: BorderSide(
                          color: isOp
                              ? scheme.primary.withValues(alpha: 0.25)
                              : scheme.outlineVariant,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onTap,
                        child: SizedBox(
                          height: 46,
                          child: Center(
                            child: label == '⌫'
                                ? Icon(
                                    AppIcons.backspace,
                                    size: AppSizes.iconSm + 2,
                                    color: scheme.onPrimaryContainer,
                                  )
                                : Text(
                                    label,
                                    style:
                                        AppTheme.amountStyle(
                                          Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        )?.copyWith(
                                          color: isOp
                                              ? scheme.onPrimaryContainer
                                              : scheme.onSurface,
                                        ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _DirectHandoffChip extends StatelessWidget {
  const _DirectHandoffChip({
    required this.icon,
    required this.label,
    required this.tint,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveTint = enabled
        ? tint
        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45);
    return GlassPill(
      onTap: enabled ? onTap : null,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 2,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: effectiveTint),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: enabled
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.55),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
