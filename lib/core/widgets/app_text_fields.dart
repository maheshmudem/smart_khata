import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/tactile_scale.dart';

/// A modern labelled text field with optional tinted icon badge and the app's
/// validation presentation.
///
/// [errorText] comes from BLoC state, so the entered text survives a failed
/// validation or save.
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.initialValue,
    this.onChanged,
    this.errorText,
    this.helperText,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
    this.isRequired = false,
    this.autofocus = false,
    this.prefixIcon,
    this.leadingIcon,
    this.leadingTint,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final String? helperText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final int? maxLength;
  final bool enabled;
  final bool isRequired;
  final bool autofocus;
  final Widget? prefixIcon;

  /// Optional Lucide icon rendered inside a crisp tinted micro-badge.
  final IconData? leadingIcon;
  final Color? leadingTint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tint = leadingTint ?? scheme.primary;
    final resolvedPrefix =
        prefixIcon ??
        (leadingIcon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.sm + 2,
                  right: AppSpacing.xs,
                ),
                child: Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.11),
                    borderRadius: AppRadius.badge,
                  ),
                  child: Icon(leadingIcon, size: AppSizes.iconSm, color: tint),
                ),
              ));

    return TextFormField(
      controller: controller,
      initialValue: controller == null ? initialValue : null,
      onChanged: onChanged,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      maxLength: maxLength,
      enabled: enabled,
      autofocus: autofocus,
      decoration: InputDecoration(
        labelText: isRequired ? '$label *' : label,
        errorText: errorText,
        helperText: helperText,
        prefixIcon: resolvedPrefix,
        prefixIconConstraints: leadingIcon != null && prefixIcon == null
            ? const BoxConstraints(minWidth: 44, minHeight: 38)
            : null,
        counterText: '',
      ),
    );
  }
}

/// Amount entry in rupees and paise.
///
/// Opens the numeric keypad, accepts at most two decimal places and reports
/// the value as [Money] (integer paise). `null` means the field is empty or
/// not yet a valid amount. No `double` is involved at any point.
class MoneyAmountField extends StatefulWidget {
  const MoneyAmountField({
    required this.label,
    required this.onChanged,
    this.controller,
    this.initialValue,
    this.errorText,
    this.helperText,
    this.isRequired = true,
    this.enabled = true,
    this.autofocus = false,
    this.hero = false,
    this.stage = false,
    this.onCalculatorTap,
    this.textInputAction,
    super.key,
  });

  final String label;
  final ValueChanged<Money?> onChanged;
  final TextEditingController? controller;
  final Money? initialValue;
  final String? errorText;
  final String? helperText;

  /// Adds `*` to the label. Most amounts are required; an optional one
  /// (opening cash) must not look required.
  final bool isRequired;
  final bool enabled;
  final bool autofocus;

  /// Uses oversized display numerals for primary financial posting screens.
  final bool hero;

  /// Renders borderless centered display numerals inside [HeroAmountStage].
  final bool stage;

  /// Optional inline trigger for the counter bill calculator sheet.
  final VoidCallback? onCalculatorTap;
  final TextInputAction? textInputAction;

  @override
  State<MoneyAmountField> createState() => _MoneyAmountFieldState();
}

class _MoneyAmountFieldState extends State<MoneyAmountField> {
  TextEditingController? _ownedController;

  TextEditingController get _controller {
    if (widget.controller != null) return widget.controller!;
    return _ownedController ??= TextEditingController(
      text: widget.initialValue == null
          ? ''
          : MoneyFormatter.toInputText(widget.initialValue!),
    );
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (widget.stage) {
      final stageStyle = AppTheme.amountStyle(
        theme.textTheme.displaySmall?.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
          color: scheme.onSurface,
        ),
      );
      final labelText = widget.isRequired ? '${widget.label} *' : widget.label;
      return TextFormField(
        controller: _controller,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        textAlign: TextAlign.center,
        textInputAction: widget.textInputAction,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: const [AmountInputFormatter()],
        style: stageStyle,
        onChanged: (text) => widget.onChanged(Money.tryParse(text)),
        decoration: InputDecoration(
          filled: false,
          isDense: true,
          label: SizedBox(
            height: 0,
            child: Text(
              labelText,
              style: const TextStyle(color: Colors.transparent, fontSize: 1),
            ),
          ),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
          hintText: '0',
          hintStyle: stageStyle?.copyWith(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.34),
          ),
          prefixText: '${MoneyFormatter.rupeeSymbol} ',
          prefixStyle: stageStyle?.copyWith(
            fontSize: 25,
            color: scheme.primary,
          ),
          errorText: widget.errorText,
        ),
      );
    }

    final baseStyle = widget.hero
        ? theme.textTheme.headlineMedium
        : theme.textTheme.headlineSmall;
    final amountStyle = AppTheme.amountStyle(baseStyle);
    return TextFormField(
      controller: _controller,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      textInputAction: widget.textInputAction,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: const [AmountInputFormatter()],
      style: amountStyle,
      onChanged: (text) => widget.onChanged(Money.tryParse(text)),
      decoration: InputDecoration(
        labelText: widget.isRequired ? '${widget.label} *' : widget.label,
        prefixText: '${MoneyFormatter.rupeeSymbol} ',
        prefixStyle: amountStyle?.copyWith(color: scheme.primary),
        errorText: widget.errorText,
        helperText: widget.helperText,
        suffixIcon: widget.onCalculatorTap == null
            ? null
            : IconButton(
                tooltip: context.l10n.calculatorTooltip,
                onPressed: widget.enabled
                    ? () {
                        AppHaptics.selection();
                        widget.onCalculatorTap!();
                      }
                    : null,
                icon: Icon(
                  AppIcons.dailyClose,
                  size: AppSizes.iconMd,
                  color: scheme.primary,
                ),
              ),
      ),
    );
  }
}

/// Flagship fintech hero amount input centerpiece: oversized centered rupee
/// stage, 1-tap Bill Calculator pill, and integrated quick-amount strip.
class HeroAmountStage extends StatelessWidget {
  const HeroAmountStage({
    required this.label,
    required this.onChanged,
    this.controller,
    this.initialValue,
    this.errorText,
    this.autofocus = true,
    this.accentColor,
    this.onCalculatorTap,
    this.bottom,
    super.key,
  });

  final String label;
  final ValueChanged<Money?> onChanged;
  final TextEditingController? controller;
  final Money? initialValue;
  final String? errorText;
  final bool autofocus;
  final Color? accentColor;
  final VoidCallback? onCalculatorTap;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGlass = context.isLiquidGlass;
    final accent = accentColor ?? scheme.primary;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.sm + 2,
        AppSpacing.md + 2,
        AppSpacing.md,
      ),
      borderColor: errorText != null
          ? scheme.error
          : (isGlass ? accent.withValues(alpha: 0.35) : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Flexible(
                    child: Text(
                      '$label *',
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (onCalculatorTap != null)
                Tooltip(
                  message: context.l10n.calculatorTooltip,
                  child: TactileScale(
                    child: Material(
                      color: scheme.primaryContainer.withValues(
                        alpha: isGlass ? 0.78 : 1,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          AppHaptics.selection();
                          onCalculatorTap!();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 4,
                            vertical: AppSpacing.xs + 1,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                AppIcons.dailyClose,
                                size: AppSizes.iconXs,
                                color: scheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: AppSpacing.xs + 1),
                              Flexible(
                                child: Text(
                                  context.l10n.calculatorTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          MoneyAmountField(
            controller: controller,
            initialValue: initialValue,
            label: label,
            autofocus: autofocus,
            stage: true,
            errorText: errorText,
            onChanged: onChanged,
          ),
          if (bottom != null) ...[
            const SizedBox(height: AppSpacing.xs + 2),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            bottom!,
          ],
        ],
      ),
    );
  }
}

/// Keeps amount input to digits with an optional two-digit decimal part and
/// a rupee part of at most nine digits. An edit that would break that is
/// rejected, leaving the previous text in place.
class AmountInputFormatter extends TextInputFormatter {
  const AmountInputFormatter();

  static final RegExp _allowed = RegExp(r'^\d{0,9}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => _allowed.hasMatch(newValue.text) ? newValue : oldValue;
}
