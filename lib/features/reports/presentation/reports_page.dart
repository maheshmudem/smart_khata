import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_khata/app/router/app_routes.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/load_state.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/core/money/money_formatter.dart';
import 'package:smart_khata/core/theme/app_colors.dart';
import 'package:smart_khata/core/theme/app_haptics.dart';
import 'package:smart_khata/core/theme/app_icons.dart';
import 'package:smart_khata/core/theme/app_theme.dart';
import 'package:smart_khata/core/theme/app_tokens.dart';
import 'package:smart_khata/core/theme/app_ui_style.dart';
import 'package:smart_khata/core/widgets/app_cards.dart';
import 'package:smart_khata/core/widgets/l10n_extensions.dart';
import 'package:smart_khata/core/widgets/liquid_glass.dart';
import 'package:smart_khata/core/widgets/money_text.dart';
import 'package:smart_khata/core/widgets/state_views.dart';
import 'package:smart_khata/features/reports/domain/reports.dart';
import 'package:smart_khata/features/reports/presentation/reports_cubit.dart';

/// WF-070: Offline Business Reports — Overview flow bars, Outstanding dues vs
/// advances (never netted), Charge-Level Aging buckets with drill-down, and
/// Expense category breakdown. Never computes or displays "Profit" (Rule 13).
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ReportsCubit>();

    return BlocBuilder<ReportsCubit, ReportsState>(
      builder: (context, state) {
        return AppScaffold(
          appBar: AppBar(
            title: Text(l10n.reportsTitle),
            actions: [
              IconButton(
                tooltip: l10n.navCashBook,
                onPressed: () {
                  AppHaptics.selection();
                  unawaited(context.push(AppRoutes.cashBook));
                },
                icon: const Icon(AppIcons.cashBook, size: AppSizes.iconMd),
              ),
            ],
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TabStrip(
                selected: state.tab,
                onSelected: (tab) {
                  AppHaptics.selection();
                  cubit.selectTab(tab);
                },
              ),
              if (state.tab == ReportsTab.overview ||
                  state.tab == ReportsTab.expenses)
                _PeriodStrip(
                  selected: state.period,
                  onSelected: (period) {
                    AppHaptics.selection();
                    cubit.selectPeriod(period);
                  },
                ),
              Expanded(
                child: switch (state.snapshot) {
                  Loading() => const LoadingView(),
                  LoadFailed(:final failure) => ErrorView(
                    message: l10n.failureMessage(failure),
                    onRetry: cubit.retry,
                  ),
                  Loaded(value: final snapshot) => switch (state.tab) {
                    ReportsTab.overview => _OverviewView(
                      snapshot: snapshot,
                      onOpenExpenses: () =>
                          cubit.selectTab(ReportsTab.expenses),
                    ),
                    ReportsTab.outstanding => _OutstandingView(
                      snapshot: snapshot,
                      role: state.role,
                      onRoleChanged: cubit.selectRole,
                    ),
                    ReportsTab.aging => _AgingView(
                      snapshot: snapshot,
                      role: state.role,
                      onRoleChanged: cubit.selectRole,
                    ),
                    ReportsTab.expenses => _ExpensesView(snapshot: snapshot),
                  },
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TabStrip extends StatelessWidget {
  const _TabStrip({required this.selected, required this.onSelected});

  final ReportsTab selected;
  final ValueChanged<ReportsTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final highScale = MediaQuery.textScalerOf(context).scale(1) > 1.35;
    final items = [
      (ReportsTab.overview, l10n.reportsTabOverview),
      (ReportsTab.outstanding, l10n.reportsTabOutstanding),
      (ReportsTab.aging, l10n.reportsTabAging),
      (ReportsTab.expenses, l10n.reportsTabExpenses),
    ];

    final isGlass = context.isLiquidGlass;
    final isLight = theme.brightness == Brightness.light;
    Widget buildTab(ReportsTab tab, String label) {
      final isSelected = selected == tab;
      return Material(
        color: isSelected
            ? (isGlass
                  ? (isLight
                        ? Colors.white.withValues(alpha: 0.78)
                        : Colors.white.withValues(alpha: 0.18))
                  : scheme.surfaceContainerLowest)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(
          isGlass ? AppRadius.pill : AppRadius.sm,
        ),
        child: InkWell(
          onTap: () => onSelected(tab),
          borderRadius: BorderRadius.circular(
            isGlass ? AppRadius.pill : AppRadius.sm,
          ),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            decoration: isSelected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      isGlass ? AppRadius.pill : AppRadius.sm,
                    ),
                    border: Border.all(
                      color: isGlass
                          ? Colors.white.withValues(
                              alpha: isLight ? 0.95 : 0.36,
                            )
                          : scheme.outlineVariant,
                    ),
                  )
                : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (highScale) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            for (final (index, (tab, label)) in items.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpacing.xs),
              buildTab(tab, label),
            ],
          ],
        ),
      );
    }

    final tabRow = Row(
      children: [
        for (final (tab, label) in items) Expanded(child: buildTab(tab, label)),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: isGlass
          ? GlassSurface(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              padding: const EdgeInsets.all(4),
              blurSigma: 20,
              chrome: true,
              child: tabRow,
            )
          : Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh.withValues(alpha: 0.7),
                borderRadius: AppRadius.control,
              ),
              child: tabRow,
            ),
    );
  }
}

class _PeriodStrip extends StatelessWidget {
  const _PeriodStrip({required this.selected, required this.onSelected});

  final ReportPeriod selected;
  final ValueChanged<ReportPeriod> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final options = [
      (ReportPeriod.today, l10n.reportsPeriodToday),
      (ReportPeriod.last7Days, l10n.reportsPeriod7d),
      (ReportPeriod.last30Days, l10n.reportsPeriod30d),
      (ReportPeriod.thisMonth, l10n.reportsPeriodThisMonth),
      (ReportPeriod.all, l10n.reportsPeriodAll),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          for (final (index, (period, label)) in options.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.xs + 2),
            ChoiceChip(
              label: Text(label),
              selected: selected == period,
              showCheckmark: false,
              onSelected: (_) => onSelected(period),
            ),
          ],
        ],
      ),
    );
  }
}

class _OverviewView extends StatelessWidget {
  const _OverviewView({
    required this.snapshot,
    required this.onOpenExpenses,
  });

  final ReportsSnapshot snapshot;
  final VoidCallback onOpenExpenses;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        shellBottomPadding(context),
      ),
      children: [
        _FlowComparisonCard(
          icon: AppIcons.customer,
          title: l10n.reportsCustomersFlow,
          accent: scheme.primary,
          firstLabel: l10n.reportsCreditGiven,
          firstAmount: snapshot.creditGiven,
          firstColor: semantic.warning,
          secondLabel: l10n.reportsCollected,
          secondAmount: snapshot.customerCollections,
          secondColor: semantic.receivable,
        ),
        const SizedBox(height: AppSpacing.md),
        _FlowComparisonCard(
          icon: AppIcons.supplier,
          title: l10n.reportsSuppliersFlow,
          accent: scheme.secondary,
          firstLabel: l10n.reportsPurchases,
          firstAmount: snapshot.supplierPurchases,
          firstColor: scheme.secondary,
          secondLabel: l10n.reportsPaid,
          secondAmount: snapshot.supplierPayments,
          secondColor: semantic.payable,
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          onTap: () {
            AppHaptics.selection();
            onOpenExpenses();
          },
          child: Row(
            children: [
              IconMedallion(
                icon: AppIcons.expense,
                tint: semantic.warning,
                size: 40,
                iconSize: AppSizes.iconMd,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.reportsShopExpenses,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    MoneyText(
                      snapshot.totalExpenses,
                      style: theme.textTheme.titleLarge,
                      color: scheme.onSurface,
                    ),
                  ],
                ),
              ),
              Icon(
                AppIcons.chevronRight,
                size: AppSizes.iconSm,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FlowComparisonCard extends StatelessWidget {
  const _FlowComparisonCard({
    required this.icon,
    required this.title,
    required this.accent,
    required this.firstLabel,
    required this.firstAmount,
    required this.firstColor,
    required this.secondLabel,
    required this.secondAmount,
    required this.secondColor,
  });

  final IconData icon;
  final String title;
  final Color accent;
  final String firstLabel;
  final Money firstAmount;
  final Color firstColor;
  final String secondLabel;
  final Money secondAmount;
  final Color secondColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final maxPaise = math.max(
      1,
      math.max(firstAmount.paise.abs(), secondAmount.paise.abs()),
    );
    final firstRatio = firstAmount.isZero
        ? 0.0
        : (firstAmount.paise.abs() / maxPaise).clamp(0.04, 1.0);
    final secondRatio = secondAmount.isZero
        ? 0.0
        : (secondAmount.paise.abs() / maxPaise).clamp(0.04, 1.0);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: AppSizes.iconSm, color: accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(title, style: theme.textTheme.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _BarMetricRow(
            label: firstLabel,
            amount: firstAmount,
            ratio: firstRatio,
            barColor: firstColor,
            trackColor: scheme.surfaceContainerHigh,
          ),
          const SizedBox(height: AppSpacing.md),
          _BarMetricRow(
            label: secondLabel,
            amount: secondAmount,
            ratio: secondRatio,
            barColor: secondColor,
            trackColor: scheme.surfaceContainerHigh,
          ),
        ],
      ),
    );
  }
}

class _BarMetricRow extends StatelessWidget {
  const _BarMetricRow({
    required this.label,
    required this.amount,
    required this.ratio,
    required this.barColor,
    required this.trackColor,
  });

  final String label;
  final Money amount;
  final double ratio;
  final Color barColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            MoneyText(
              amount,
              style: theme.textTheme.titleSmall,
              color: scheme.onSurface,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 8,
          child: CustomPaint(
            painter: _SingleBarPainter(
              ratio: ratio,
              color: barColor,
              trackColor: trackColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _SingleBarPainter extends CustomPainter {
  const _SingleBarPainter({
    required this.ratio,
    required this.color,
    required this.trackColor,
  });

  final double ratio;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(track, Paint()..color = trackColor);
    if (ratio <= 0) return;
    final fillWidth = (size.width * ratio).clamp(size.height, size.width);
    final fill = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, fillWidth, size.height),
      radius,
    );
    canvas.drawRRect(fill, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SingleBarPainter old) =>
      old.ratio != ratio || old.color != color || old.trackColor != trackColor;
}

class _RoleSwitcher extends StatelessWidget {
  const _RoleSwitcher({required this.role, required this.onChanged});

  final PartyRole role;
  final ValueChanged<PartyRole> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SegmentedButton<PartyRole>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: PartyRole.customer,
          label: Text(l10n.roleCustomers),
        ),
        ButtonSegment(
          value: PartyRole.supplier,
          label: Text(l10n.roleSuppliers),
        ),
      ],
      selected: {role},
      onSelectionChanged: (set) {
        AppHaptics.selection();
        onChanged(set.first);
      },
    );
  }
}

class _OutstandingView extends StatelessWidget {
  const _OutstandingView({
    required this.snapshot,
    required this.role,
    required this.onRoleChanged,
  });

  final ReportsSnapshot snapshot;
  final PartyRole role;
  final ValueChanged<PartyRole> onRoleChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final isCustomer = role == PartyRole.customer;
    final dues = isCustomer ? snapshot.customerDues : snapshot.supplierDues;
    final advances = isCustomer
        ? snapshot.customerAdvances
        : snapshot.supplierAdvances;
    final totalDue = isCustomer
        ? snapshot.totalCustomerDue
        : snapshot.totalSupplierDue;
    final totalAdvance = isCustomer
        ? snapshot.totalCustomerAdvance
        : snapshot.totalSupplierAdvance;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        shellBottomPadding(context),
      ),
      children: [
        _RoleSwitcher(role: role, onChanged: onRoleChanged),
        const SizedBox(height: AppSpacing.md),
        if (dues.isEmpty && advances.isEmpty)
          EmptyState(
            icon: AppIcons.settled,
            title: l10n.balanceSettled,
            message: l10n.reportsOutstandingNone,
          )
        else ...[
          if (dues.isNotEmpty) ...[
            _OutstandingSectionCard(
              heading: isCustomer
                  ? l10n.reportsCustomerDuesHeading
                  : l10n.reportsSupplierDuesHeading,
              total: totalDue,
              color: isCustomer ? semantic.receivable : semantic.payable,
              items: dues,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (advances.isNotEmpty)
            _OutstandingSectionCard(
              heading: isCustomer
                  ? l10n.reportsCustomerAdvancesHeading
                  : l10n.reportsSupplierAdvancesHeading,
              total: totalAdvance,
              color: semantic.advance,
              items: advances,
            ),
        ],
      ],
    );
  }
}

class _OutstandingSectionCard extends StatelessWidget {
  const _OutstandingSectionCard({
    required this.heading,
    required this.total,
    required this.color,
    required this.items,
  });

  final String heading;
  final Money total;
  final Color color;
  final List<OutstandingPartyItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Text(heading, style: theme.textTheme.titleSmall),
                MoneyText(
                  total,
                  style: theme.textTheme.titleMedium,
                  color: color,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          for (final (index, item) in items.indexed) ...[
            if (index > 0) const Divider(height: 1, indent: AppSpacing.lg),
            InkWell(
              onTap: () {
                AppHaptics.selection();
                unawaited(context.push(AppRoutes.partyDetail(item.partyId)));
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    PartyAvatar(name: item.partyName),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      flex: 3,
                      child: Text(
                        item.partyName,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: MoneyText(
                            item.balance.abs(),
                            style: theme.textTheme.titleSmall,
                            color: color,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      AppIcons.chevronRight,
                      size: AppSizes.iconXs,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AgingView extends StatefulWidget {
  const _AgingView({
    required this.snapshot,
    required this.role,
    required this.onRoleChanged,
  });

  final ReportsSnapshot snapshot;
  final PartyRole role;
  final ValueChanged<PartyRole> onRoleChanged;

  @override
  State<_AgingView> createState() => _AgingViewState();
}

class _AgingViewState extends State<_AgingView> {
  AgingBucketKind? _expanded;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = context.semanticColors;
    final buckets = widget.role == PartyRole.customer
        ? widget.snapshot.customerAging
        : widget.snapshot.supplierAging;
    final totalOpen = Money.sum(buckets.map((b) => b.total));

    Color bucketColor(AgingBucketKind kind) => switch (kind) {
      AgingBucketKind.current0To7 => semantic.receivable,
      AgingBucketKind.days8To15 => scheme.secondary,
      AgingBucketKind.days16To30 => semantic.warning,
      AgingBucketKind.over30Days => semantic.payable,
    };

    String bucketLabel(AgingBucketKind kind) => switch (kind) {
      AgingBucketKind.current0To7 => l10n.reportsAgingBucket0To7,
      AgingBucketKind.days8To15 => l10n.reportsAgingBucket8To15,
      AgingBucketKind.days16To30 => l10n.reportsAgingBucket16To30,
      AgingBucketKind.over30Days => l10n.reportsAgingBucketOver30,
    };

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        shellBottomPadding(context),
      ),
      children: [
        _RoleSwitcher(role: widget.role, onChanged: widget.onRoleChanged),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.reportsAgingSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (totalOpen.isZero)
          EmptyState(
            icon: AppIcons.settled,
            title: l10n.balanceSettled,
            message: l10n.reportsAgingEmpty,
          )
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 14,
                  child: CustomPaint(
                    painter: _StackedAgingPainter(
                      segments: [
                        for (final b in buckets)
                          (b.total.paise, bucketColor(b.kind)),
                      ],
                      trackColor: scheme.surfaceContainerHigh,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final b in buckets)
                      Text.rich(
                        TextSpan(
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  right: AppSpacing.xs,
                                ),
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: bucketColor(b.kind),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                            TextSpan(text: bucketLabel(b.kind)),
                          ],
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final bucket in buckets) ...[
            _AgingBucketCard(
              label: bucketLabel(bucket.kind),
              color: bucketColor(bucket.kind),
              bucket: bucket,
              expanded: _expanded == bucket.kind,
              onToggle: bucket.chargeCount == 0
                  ? null
                  : () {
                      AppHaptics.selection();
                      setState(() {
                        _expanded = _expanded == bucket.kind
                            ? null
                            : bucket.kind;
                      });
                    },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}

class _StackedAgingPainter extends CustomPainter {
  const _StackedAgingPainter({
    required this.segments,
    required this.trackColor,
  });

  final List<(int, Color)> segments;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );
    canvas
      ..save()
      ..clipRRect(rrect)
      ..drawRect(Offset.zero & size, Paint()..color = trackColor);
    final total = segments.fold<int>(0, (sum, s) => sum + s.$1);
    if (total > 0) {
      var x = 0.0;
      for (final (value, color) in segments) {
        if (value <= 0) continue;
        final w = size.width * (value / total);
        canvas.drawRect(
          Rect.fromLTWH(x, 0, w, size.height),
          Paint()..color = color,
        );
        x += w;
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StackedAgingPainter old) =>
      old.segments != segments || old.trackColor != trackColor;
}

class _AgingBucketCard extends StatelessWidget {
  const _AgingBucketCard({
    required this.label,
    required this.color,
    required this.bucket,
    required this.expanded,
    required this.onToggle,
  });

  final String label;
  final Color color;
  final AgingBucketSummary bucket;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: AppRadius.card,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 34,
                    decoration: BoxDecoration(
                      color: bucket.chargeCount == 0
                          ? scheme.outlineVariant
                          : color,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          l10n.reportsAgingChargesCount(bucket.chargeCount),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: MoneyText(
                          bucket.total,
                          style: theme.textTheme.titleMedium,
                          color: bucket.chargeCount == 0
                              ? scheme.onSurfaceVariant
                              : color,
                        ),
                      ),
                    ),
                  ),
                  if (bucket.chargeCount > 0) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: AppSizes.iconSm,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (expanded && bucket.charges.isNotEmpty) ...[
            const Divider(height: 1),
            for (final (index, charge) in bucket.charges.indexed) ...[
              if (index > 0) const Divider(height: 1, indent: AppSpacing.lg),
              InkWell(
                onTap: () {
                  AppHaptics.selection();
                  unawaited(
                    context.push(AppRoutes.partyDetail(charge.partyId)),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm + AppSpacing.xxs,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              charge.partyName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              charge.referenceDate.toIso(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        MoneyFormatter.format(charge.openAmount),
                        style: AppTheme.amountStyle(
                          theme.textTheme.titleSmall,
                        )?.copyWith(color: scheme.onSurface),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        AppIcons.chevronRight,
                        size: AppSizes.iconXs,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ExpensesView extends StatelessWidget {
  const _ExpensesView({required this.snapshot});

  final ReportsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final totalPaise = math.max(1, snapshot.totalExpenses.paise);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        shellBottomPadding(context),
      ),
      children: [
        AppCard(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.reportsShopExpenses,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  MoneyText(
                    snapshot.totalExpenses,
                    style: theme.textTheme.headlineSmall,
                    color: scheme.onSurface,
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                onPressed: () {
                  AppHaptics.selection();
                  unawaited(context.push(AppRoutes.expenseNew));
                },
                icon: const Icon(AppIcons.add, size: AppSizes.iconSm),
                label: Text(l10n.actionAddExpense),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (snapshot.expenseCategories.isEmpty)
          EmptyState(
            icon: AppIcons.expense,
            title: l10n.reportsShopExpenses,
            message: l10n.reportsExpensesEmpty,
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (index, cat)
                    in snapshot.expenseCategories.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  Builder(
                    builder: (context) {
                      final catIcon = AppIcons.forExpenseCategory(
                        cat.categoryName,
                      );
                      final catTint = AppIcons.expenseCategoryTint(
                        cat.categoryName,
                        theme.brightness,
                      );
                      return Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IconMedallion(
                              icon: catIcon,
                              tint: catTint,
                              size: 36,
                              iconSize: 18,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacing.sm,
                                    children: [
                                      Text(
                                        cat.categoryName,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      MoneyText(
                                        cat.total,
                                        style: theme.textTheme.titleSmall,
                                        color: scheme.onSurface,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacing.sm,
                                    children: [
                                      Text(
                                        l10n.reportsExpenseEntriesCount(
                                          cat.entryCount,
                                        ),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                      Text(
                                        '${(cat.total.paise * 100 / totalPaise).round()}%',
                                        style: AppTheme.amountStyle(
                                          theme.textTheme.labelSmall,
                                        )?.copyWith(color: catTint),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(
                                    height: AppSpacing.xs + AppSpacing.xxs,
                                  ),
                                  SizedBox(
                                    height: 7,
                                    child: CustomPaint(
                                      painter: _SingleBarPainter(
                                        ratio: (cat.total.paise / totalPaise)
                                            .clamp(0.04, 1.0),
                                        color: catTint,
                                        trackColor: scheme.surfaceContainerHigh,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
