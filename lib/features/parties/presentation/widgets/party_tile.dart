import 'package:flutter/material.dart';
import 'package:smart_khata/core/domain/balance_kind.dart';
import 'package:smart_khata/core/domain/contact_text.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/features/parties/domain/party.dart';

/// One party row in the directory: monogram avatar, name, phone, and balance
/// with its direction explicitly named in words (never colour or sign alone).
class PartyTile extends StatelessWidget {
  const PartyTile({
    required this.item,
    required this.onTap,
    this.inSheet = false,
    super.key,
  });

  final PartyListItem item;
  final VoidCallback onTap;

  /// When `true`, renders as a flat hairline row inside a parent [AppCard]
  /// sheet rather than wrapping itself in another card.
  final bool inSheet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final kind = BalanceKind.of(item.role, item.balance);
    final label = l10n.balanceLabel(kind);
    final phone = item.phone;
    final color = balanceColor(context, kind);

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 2,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        children: [
          PartyAvatar(name: item.name),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: theme.textTheme.titleSmall),
                if (phone != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    ContactText.displayPhone(phone),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (item.isArchived) ...[
                  const SizedBox(height: AppSpacing.xs),
                  StatusPill(
                    label: l10n.partyArchivedTag,
                    backgroundColor: scheme.surfaceContainerHigh,
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: MoneyText(
                    item.balance.abs(),
                    style: theme.textTheme.titleSmall,
                    color: item.balance.isZero
                        ? scheme.onSurfaceVariant
                        : color,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final isGlass = context.isLiquidGlass;
    final interactive = inSheet
        ? Material(
            type: isGlass ? MaterialType.transparency : MaterialType.canvas,
            color: isGlass ? null : scheme.surfaceContainerLowest,
            child: InkWell(onTap: onTap, child: rowContent),
          )
        : AppCard(
            onTap: onTap,
            padding: EdgeInsets.zero,
            child: rowContent,
          );

    return Semantics(
      button: true,
      label:
          '${item.name}, '
          '${l10n.amountSemantics(label, MoneyFormatter.format(item.balance.abs()))}',
      excludeSemantics: true,
      child: interactive,
    );
  }
}
