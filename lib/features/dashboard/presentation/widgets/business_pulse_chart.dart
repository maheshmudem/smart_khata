import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';
import 'package:smart_khata/features/dashboard/presentation/widgets/shop_share_formatter.dart';

enum _PulseChartMode { creditAndCollected, expenses }

/// Interactive 7-day Business Pulse card with custom-painted 120fps capsule
/// bars, tap-to-inspect day breakdown, and 1-tap End-of-Day shop brief copy.
///
/// All values originate from integer-paise [DailyPulsePoint] rows; no
/// `MaskFilter.blur` is used so Impeller Vulkan stays locked at 120fps.
class BusinessPulseCard extends StatefulWidget {
  const BusinessPulseCard({
    required this.summary,
    required this.privacyHidden,
    super.key,
  });

  final DashboardSummary summary;
  final bool privacyHidden;

  @override
  State<BusinessPulseCard> createState() => _BusinessPulseCardState();
}

class _BusinessPulseCardState extends State<BusinessPulseCard> {
  int _selectedIndex = 6;
  _PulseChartMode _mode = _PulseChartMode.creditAndCollected;

  static const String _masked = '₹ •••••';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final isGlass = context.isLiquidGlass;
    final isDark = theme.brightness == Brightness.dark;
    final tag = Localizations.localeOf(context).toLanguageTag();

    final points = widget.summary.weeklyPulse;
    final hasPoints = points.isNotEmpty;
    final safeIndex = hasPoints
        ? _selectedIndex.clamp(0, points.length - 1)
        : 0;
    final activePoint = hasPoints
        ? points[safeIndex]
        : DailyPulsePoint(
            date: widget.summary.today,
            credit: widget.summary.todayCredit,
            collected: widget.summary.todayCollections,
            expenses: widget.summary.todayExpenses,
            purchases: widget.summary.todayCredit,
          );
    final isTodaySelected = activePoint.date == widget.summary.today;
    final selectedDateLabel = isTodaySelected
        ? l10n.homeToday
        : DateFormat.MMMd(tag).format(
            DateTime(
              activePoint.date.year,
              activePoint.date.month,
              activePoint.date.day,
            ),
          );

    // Pure integer percentage for selected day's collection share.
    final creditPaise = activePoint.credit.paise;
    final collectedPaise = activePoint.collected.paise;
    final flowTotal = creditPaise + collectedPaise;
    final collectedPct = flowTotal > 0
        ? (collectedPaise * 100) ~/ flowTotal
        : 0;

    final maxPaise = _maxScalePaise(points, _mode);

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isTodaySelected
                          ? semantic.receivable
                          : scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    selectedDateLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              _ModeSegmentedPill(
                mode: _mode,
                onChanged: (next) {
                  AppHaptics.selection();
                  setState(() => _mode = next);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Selected day's 3-column KPI strip.
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _DayKpiCell(
                    label: l10n.todayCredit,
                    amount: widget.privacyHidden
                        ? _masked
                        : MoneyFormatter.format(activePoint.credit),
                    dotColor: scheme.primary,
                  ),
                ),
                VerticalDivider(
                  width: 14,
                  thickness: 1,
                  indent: 3,
                  endIndent: 3,
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
                Expanded(
                  child: _DayKpiCell(
                    label: l10n.todayCollected,
                    amount: widget.privacyHidden
                        ? _masked
                        : MoneyFormatter.format(activePoint.collected),
                    dotColor: semantic.receivable,
                  ),
                ),
                VerticalDivider(
                  width: 14,
                  thickness: 1,
                  indent: 3,
                  endIndent: 3,
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
                Expanded(
                  child: _DayKpiCell(
                    label: l10n.todayExpenses,
                    amount: widget.privacyHidden
                        ? _masked
                        : MoneyFormatter.format(activePoint.expenses),
                    dotColor: semantic.payable,
                  ),
                ),
              ],
            ),
          ),
          if (hasPoints) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 92,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < points.length; i++)
                    Expanded(
                      child: _DayBarColumn(
                        point: points[i],
                        mode: _mode,
                        maxPaise: maxPaise,
                        selected: i == safeIndex,
                        isToday: points[i].date == widget.summary.today,
                        weekdayLabel: _shortDayLabel(points[i], tag),
                        creditColor: scheme.primary,
                        collectedColor: semantic.receivable,
                        expenseColor: semantic.payable,
                        onTap: () {
                          AppHaptics.selection();
                          setState(() => _selectedIndex = i);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (flowTotal > 0 && isTodaySelected) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: SizedBox(
                      height: 5,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(
                            color: scheme.primary.withValues(
                              alpha: isDark ? 0.24 : 0.14,
                            ),
                          ),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (collectedPct / 100.0).clamp(
                              0.04,
                              1.0,
                            ),
                            child: ColoredBox(color: semantic.receivable),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    l10n.homeTodayCollectedPct(collectedPct),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: semantic.receivable,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            Text(l10n.homePulseTitle, style: theme.textTheme.titleMedium),
            GlassPill(
              onTap: () => unawaited(
                ShopShareFormatter.copyDailyBrief(
                  context,
                  summary: widget.summary,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.copy, size: 13, color: scheme.primary),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      l10n.homePulseCopyBrief,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (isGlass)
          GlassSurface(padding: EdgeInsets.zero, child: content)
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: AppRadius.card,
              border: Border.all(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? 0.55 : 0.72,
                ),
              ),
              boxShadow: AppShadows.card,
            ),
            child: content,
          ),
      ],
    );
  }

  static int _maxScalePaise(
    List<DailyPulsePoint> points,
    _PulseChartMode mode,
  ) {
    var peak = 0;
    for (final p in points) {
      final candidate = switch (mode) {
        _PulseChartMode.creditAndCollected => math.max(
          p.credit.paise,
          p.collected.paise,
        ),
        _PulseChartMode.expenses => p.expenses.paise,
      };
      if (candidate > peak) peak = candidate;
    }
    return peak;
  }

  static String _shortDayLabel(DailyPulsePoint p, String tag) {
    final full = DateFormat.E(tag).format(
      DateTime(p.date.year, p.date.month, p.date.day),
    );
    return full.length > 3 ? full.substring(0, 3) : full;
  }
}

class _ModeSegmentedPill extends StatelessWidget {
  const _ModeSegmentedPill({required this.mode, required this.onChanged});

  final _PulseChartMode mode;
  final ValueChanged<_PulseChartMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(
          alpha: isDark ? 0.10 : 0.06,
        ),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SegmentChip(
                label: l10n.homePulseCreditAndCollected,
                selected: mode == _PulseChartMode.creditAndCollected,
                onTap: () => onChanged(_PulseChartMode.creditAndCollected),
              ),
              _SegmentChip(
                label: l10n.homePulseExpenses,
                selected: mode == _PulseChartMode.expenses,
                onTap: () => onChanged(_PulseChartMode.expenses),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentChip extends StatelessWidget {
  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? (isDark
                    ? Colors.white.withValues(alpha: 0.16)
                    : Colors.white.withValues(alpha: 0.92))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DayKpiCell extends StatelessWidget {
  const _DayKpiCell({
    required this.label,
    required this.amount,
    required this.dotColor,
  });

  final String label;
  final String amount;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            amount,
            style: AppTheme.amountStyle(
              theme.textTheme.titleSmall,
            )?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _DayBarColumn extends StatelessWidget {
  const _DayBarColumn({
    required this.point,
    required this.mode,
    required this.maxPaise,
    required this.selected,
    required this.isToday,
    required this.weekdayLabel,
    required this.creditColor,
    required this.collectedColor,
    required this.expenseColor,
    required this.onTap,
  });

  final DailyPulsePoint point;
  final _PulseChartMode mode;
  final int maxPaise;
  final bool selected;
  final bool isToday;
  final String weekdayLabel;
  final Color creditColor;
  final Color collectedColor;
  final Color expenseColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Normalized heights computed from integer paise strictly for layout paint.
    double ratio(int paise) {
      if (paise <= 0 || maxPaise <= 0) return 0;
      return (paise / maxPaise).clamp(0.12, 1.0);
    }

    final primaryRatio = mode == _PulseChartMode.creditAndCollected
        ? ratio(point.credit.paise)
        : ratio(point.expenses.paise);
    final secondaryRatio = mode == _PulseChartMode.creditAndCollected
        ? ratio(point.collected.paise)
        : 0.0;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: isDark ? 0.16 : 0.10)
              : Colors.transparent,
          borderRadius: AppRadius.control,
        ),
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(
                painter: _PulseCapsulePainter(
                  primaryRatio: primaryRatio,
                  secondaryRatio: secondaryRatio,
                  dualBar: mode == _PulseChartMode.creditAndCollected,
                  primaryColor: mode == _PulseChartMode.creditAndCollected
                      ? creditColor
                      : expenseColor,
                  secondaryColor: collectedColor,
                  trackColor: scheme.onSurface.withValues(
                    alpha: isDark ? 0.14 : 0.08,
                  ),
                  emphasized: selected,
                ),
                size: Size.infinite,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              weekdayLabel,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                color: selected || isToday
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
                fontWeight: selected || isToday
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PulseCapsulePainter extends CustomPainter {
  const _PulseCapsulePainter({
    required this.primaryRatio,
    required this.secondaryRatio,
    required this.dualBar,
    required this.primaryColor,
    required this.secondaryColor,
    required this.trackColor,
    required this.emphasized,
  });

  final double primaryRatio;
  final double secondaryRatio;
  final bool dualBar;
  final Color primaryColor;
  final Color secondaryColor;
  final Color trackColor;
  final bool emphasized;

  @override
  void paint(Canvas canvas, Size size) {
    final maxH = math.max<double>(8, size.height - 6);
    final bottom = size.height - 2;
    final centerX = size.width / 2;

    if (dualBar) {
      const barW = 7.0;
      const gap = 3.0;
      _drawBar(
        canvas,
        left: centerX - barW - gap / 2,
        width: barW,
        bottom: bottom,
        maxH: maxH,
        ratio: primaryRatio,
        color: primaryColor,
      );
      _drawBar(
        canvas,
        left: centerX + gap / 2,
        width: barW,
        bottom: bottom,
        maxH: maxH,
        ratio: secondaryRatio,
        color: secondaryColor,
      );
    } else {
      const barW = 12.0;
      _drawBar(
        canvas,
        left: centerX - barW / 2,
        width: barW,
        bottom: bottom,
        maxH: maxH,
        ratio: primaryRatio,
        color: primaryColor,
      );
    }
  }

  void _drawBar(
    Canvas canvas, {
    required double left,
    required double width,
    required double bottom,
    required double maxH,
    required double ratio,
    required Color color,
  }) {
    final radius = Radius.circular(width / 2);
    if (ratio <= 0) {
      final dotRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, bottom - width, width, width),
        radius,
      );
      canvas.drawRRect(dotRect, Paint()..color = trackColor);
      return;
    }
    final h = math.max(width, maxH * ratio);
    final rect = Rect.fromLTWH(left, bottom - h, width, h);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: emphasized ? 1.0 : 0.88),
          color.withValues(alpha: emphasized ? 0.78 : 0.60),
        ],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), paint);
  }

  @override
  bool shouldRepaint(covariant _PulseCapsulePainter old) =>
      old.primaryRatio != primaryRatio ||
      old.secondaryRatio != secondaryRatio ||
      old.dualBar != dualBar ||
      old.primaryColor != primaryColor ||
      old.secondaryColor != secondaryColor ||
      old.trackColor != trackColor ||
      old.emphasized != emphasized;
}
