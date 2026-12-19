import 'package:smart_khata/core/database/daos/dashboard_dao.dart';
import 'package:smart_khata/core/database/daos/shop_dao.dart';
import 'package:smart_khata/core/date_time/business_date.dart';
import 'package:smart_khata/core/date_time/clock.dart';
import 'package:smart_khata/core/date_time/shop_time_zone.dart';
import 'package:smart_khata/core/domain/ledger_enums.dart';
import 'package:smart_khata/core/errors/failure.dart';
import 'package:smart_khata/core/errors/failure_mapper.dart';
import 'package:smart_khata/core/errors/result.dart';
import 'package:smart_khata/core/logging/app_logger.dart';
import 'package:smart_khata/core/money/money.dart';
import 'package:smart_khata/features/dashboard/domain/dashboard.dart';

/// [DashboardRepository] built from derived ledger and transaction totals.
final class DriftDashboardRepository implements DashboardRepository {
  const DriftDashboardRepository({
    required this._dashboard,
    required this._shops,
    required this._clock,
    required this._logger,
  });

  static const int recentLimit = 12;

  final DashboardDao _dashboard;
  final ShopDao _shops;
  final Clock _clock;
  final AppLogger _logger;

  @override
  Stream<Result<DashboardSummary>> watchSummary() => guardStream(
    _dashboard.changes().asyncMap((_) => _load()),
    logger: _logger,
    operation: 'dashboard.watch',
  );

  Future<DashboardSummary> _load() async {
    final shop = await _shops.currentShop();
    if (shop == null) throw const FailureException(NotFoundFailure('shop'));

    // "Today" is the shop's business date, not the UTC date (PRD 9.5).
    final zone = ShopTimeZone.resolve(shop.timeZone);
    final today = BusinessDate.fromInstant(_clock.nowUtc(), zone);
    final todayStartMs = today.startUtc(zone).millisecondsSinceEpoch;
    final supplierAlertCutoffMs = today
        .addDays(4)
        .startUtc(zone)
        .millisecondsSinceEpoch;
    final weekStart = today.addDays(-6);

    final totals = await _dashboard.roleTotals(shop.id);
    final day = await _dashboard.dayTotals(shop.id, today.toIso());
    final recent = await _dashboard.recentActivity(shop.id, recentLimit);
    final money = await _dashboard.moneyAccountBalances(shop.id);
    final overdue = await _dashboard.overdueCustomerCharges(
      shop.id,
      todayStartMs,
    );
    final supplierOverdue = await _dashboard.overdueSupplierCharges(
      shop.id,
      todayStartMs,
    );
    final customerAlerts = await _dashboard.duePartyAlerts(
      shop.id,
      role: PartyRole.customer,
      cutoffUtcMs: todayStartMs,
    );
    final supplierAlerts = await _dashboard.duePartyAlerts(
      shop.id,
      role: PartyRole.supplier,
      cutoffUtcMs: supplierAlertCutoffMs,
      limit: 3,
    );
    final limitAlerts = await _dashboard.nearCreditLimitCustomers(shop.id);
    final rangeRows = await _dashboard.dailyTotalsRange(
      shop.id,
      weekStart.toIso(),
      today.toIso(),
    );
    final closingRow = await _dashboard.todayLatestClosing(
      shop.id,
      today.toIso(),
    );

    RoleTotals totalsFor(PartyRole role) {
      for (final row in totals) {
        if (row.role == role) {
          return RoleTotals(
            owed: Money.fromPaise(row.owedPaise),
            advance: Money.fromPaise(row.advancePaise),
            accountsWithDues: row.accountsWithDues,
            accounts: row.accounts,
          );
        }
      }
      return RoleTotals.empty;
    }

    Money dayTotal(TransactionType type) => Money.fromPaise(day[type] ?? 0);

    final cashPaise = money[MoneyAccountType.cash] ?? 0;
    final bankPaise =
        (money[MoneyAccountType.bank] ?? 0) +
        (money[MoneyAccountType.upiSettlement] ?? 0);

    // Build 7 consecutive business-day pulse buckets (oldest -> today).
    final byDate = <String, Map<TransactionType, int>>{};
    for (final row in rangeRows) {
      (byDate[row.businessDate] ??= <TransactionType, int>{})[row.type] =
          row.totalPaise;
    }
    final weeklyPulse = <DailyPulsePoint>[
      for (var i = 0; i < 7; i++)
        () {
          final date = weekStart.addDays(i);
          final map = byDate[date.toIso()];
          return DailyPulsePoint(
            date: date,
            credit: Money.fromPaise(map?[TransactionType.customerCredit] ?? 0),
            collected: Money.fromPaise(
              map?[TransactionType.customerPayment] ?? 0,
            ),
            expenses: Money.fromPaise(map?[TransactionType.expense] ?? 0),
            purchases: Money.fromPaise(
              map?[TransactionType.supplierPurchase] ?? 0,
            ),
          );
        }(),
    ];

    // Assemble prioritized actionable alerts (customers & suppliers never netted).
    final alerts = <ActionableAlert>[
      for (final row in customerAlerts)
        ActionableAlert(
          kind: ActionableAlertKind.overdueCustomer,
          partyId: row.partyId,
          partyName: row.partyName,
          role: PartyRole.customer,
          amount: Money.fromPaise(row.openPaise),
          daysCount: today.differenceInDays(
            BusinessDate.fromInstant(row.earliestDueAt, zone),
          ),
          billCount: row.billCount,
          phone: row.phone,
        ),
      for (final row in supplierAlerts)
        ActionableAlert(
          kind: ActionableAlertKind.overdueSupplier,
          partyId: row.partyId,
          partyName: row.partyName,
          role: PartyRole.supplier,
          amount: Money.fromPaise(row.openPaise),
          daysCount: today.differenceInDays(
            BusinessDate.fromInstant(row.earliestDueAt, zone),
          ),
          billCount: row.billCount,
          phone: row.phone,
        ),
      for (final row in limitAlerts)
        ActionableAlert(
          kind: ActionableAlertKind.nearCreditLimit,
          partyId: row.partyId,
          partyName: row.partyName,
          role: PartyRole.customer,
          amount: Money.fromPaise(row.balancePaise),
          secondaryAmount: Money.fromPaise(row.limitPaise),
          phone: row.phone,
        ),
    ];

    final todayClosing = closingRow == null
        ? TodayClosingStatus.notClosed
        : TodayClosingStatus(
            state: closingRow.variancePaise == 0
                ? TodayClosingState.tallied
                : closingRow.variancePaise < 0
                ? TodayClosingState.short
                : TodayClosingState.excess,
            variance: Money.fromPaise(closingRow.variancePaise.abs()),
            counted: Money.fromPaise(closingRow.countedPaise),
            revisionNumber: closingRow.revisionNumber,
          );

    return DashboardSummary(
      shopName: shop.name,
      today: today,
      customers: totalsFor(PartyRole.customer),
      suppliers: totalsFor(PartyRole.supplier),
      todayCredit: dayTotal(TransactionType.customerCredit),
      todayCollections: dayTotal(TransactionType.customerPayment),
      todayExpenses: dayTotal(TransactionType.expense),
      cashBalance: Money.fromPaise(cashPaise),
      bankBalance: Money.fromPaise(bankPaise),
      overdueCount: overdue.count,
      overdueTotal: Money.fromPaise(overdue.totalPaise),
      supplierOverdueCount: supplierOverdue.count,
      supplierOverdueTotal: Money.fromPaise(supplierOverdue.totalPaise),
      alerts: alerts,
      weeklyPulse: weeklyPulse,
      todayClosing: todayClosing,
      recent: [
        for (final row in recent)
          ActivityItem(
            transactionId: row.transactionId,
            partyId: row.partyId,
            partyName: row.partyName,
            role: row.role,
            type: row.type,
            signedAmount: Money.fromPaise(row.signedPaise),
            effectiveAt: row.effectiveAt,
            description: row.description,
            paymentMethod: row.paymentMethod,
            isExpense: row.isExpense,
          ),
      ],
    );
  }
}
