import 'package:smart_khata/core/database/daos/reports_dao.dart';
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
import 'package:smart_khata/features/reports/domain/reports.dart';

/// [ReportsRepository] computing live period totals, separate customer and
/// supplier outstandings, charge-level aging (schema §5.4), and expense
/// breakdowns offline in the shop's business time zone.
final class DriftReportsRepository implements ReportsRepository {
  const DriftReportsRepository({
    required this._reports,
    required this._shops,
    required this._clock,
    required this._logger,
  });

  final ReportsDao _reports;
  final ShopDao _shops;
  final Clock _clock;
  final AppLogger _logger;

  @override
  Stream<Result<ReportsSnapshot>> watchReports(ReportPeriod period) =>
      guardStream(
        _reports.changes().asyncMap((_) async {
          final shop = await _shops.currentShop();
          if (shop == null) {
            throw const FailureException(NotFoundFailure('shop'));
          }

          final zone = ShopTimeZone.resolve(shop.timeZone);
          final today = BusinessDate.fromInstant(_clock.nowUtc(), zone);

          final (fromDate, toDate) = switch (period) {
            ReportPeriod.today => (today.toIso(), today.toIso()),
            ReportPeriod.last7Days => (
              today.addDays(-6).toIso(),
              today.toIso(),
            ),
            ReportPeriod.last30Days => (
              today.addDays(-29).toIso(),
              today.toIso(),
            ),
            ReportPeriod.thisMonth => (
              BusinessDate(today.year, today.month, 1).toIso(),
              today.toIso(),
            ),
            ReportPeriod.all => ('', ''),
          };

          final totals = await _reports.periodTotals(
            shopId: shop.id,
            fromDate: fromDate,
            toDate: toDate,
          );
          final accounts = await _reports.outstandingAccounts(shop.id);
          final customerCharges = await _reports.openChargesForAging(
            shop.id,
            PartyRole.customer,
          );
          final supplierCharges = await _reports.openChargesForAging(
            shop.id,
            PartyRole.supplier,
          );
          final expenseRows = await _reports.expenseBreakdown(
            shopId: shop.id,
            fromDate: fromDate,
            toDate: toDate,
          );
          final channelRows = await _reports.paymentChannelTotals(
            shopId: shop.id,
            fromDate: fromDate,
            toDate: toDate,
          );

          final customerDues = <OutstandingPartyItem>[];
          final customerAdvances = <OutstandingPartyItem>[];
          final supplierDues = <OutstandingPartyItem>[];
          final supplierAdvances = <OutstandingPartyItem>[];

          for (final a in accounts) {
            final item = OutstandingPartyItem(
              partyId: a.partyId,
              accountId: a.accountId,
              partyName: a.partyName,
              role: a.role,
              balance: Money.fromPaise(a.balancePaise),
              phone: a.phone,
            );
            switch ((a.role, a.balancePaise > 0)) {
              case (PartyRole.customer, true):
                customerDues.add(item);
              case (PartyRole.customer, false):
                customerAdvances.add(item);
              case (PartyRole.supplier, true):
                supplierDues.add(item);
              case (PartyRole.supplier, false):
                supplierAdvances.add(item);
            }
          }

          List<OpenChargeForAging> mapCharges(List<AgingChargeRow> rows) => [
            for (final r in rows)
              OpenChargeForAging(
                entryId: r.entryId,
                partyId: r.partyId,
                partyName: r.partyName,
                openAmount: Money.fromPaise(r.openPaise),
                referenceDate: BusinessDate.fromInstant(
                  r.dueAt ?? r.effectiveAt,
                  zone,
                ),
              ),
          ];

          Money totalOf(TransactionType type) =>
              Money.fromPaise(totals[type] ?? 0);

          var cashIn = 0;
          var upiIn = 0;
          var bankIn = 0;
          var cashOut = 0;
          var upiOut = 0;
          var bankOut = 0;
          for (final row in channelRows) {
            final isIn = row.direction == MovementDirection.inflow;
            switch (row.method) {
              case PaymentMethod.cash:
                if (isIn) {
                  cashIn += row.totalPaise;
                } else {
                  cashOut += row.totalPaise;
                }
              case PaymentMethod.upi:
                if (isIn) {
                  upiIn += row.totalPaise;
                } else {
                  upiOut += row.totalPaise;
                }
              case PaymentMethod.bankTransfer ||
                  PaymentMethod.cheque ||
                  PaymentMethod.other:
                if (isIn) {
                  bankIn += row.totalPaise;
                } else {
                  bankOut += row.totalPaise;
                }
            }
          }

          return ReportsSnapshot(
            today: today,
            period: period,
            creditGiven: totalOf(TransactionType.customerCredit),
            customerCollections: totalOf(TransactionType.customerPayment),
            supplierPurchases: totalOf(TransactionType.supplierPurchase),
            supplierPayments: totalOf(TransactionType.supplierPayment),
            totalExpenses: totalOf(TransactionType.expense),
            customerDues: customerDues,
            customerAdvances: customerAdvances,
            supplierDues: supplierDues,
            supplierAdvances: supplierAdvances,
            customerAging: computeAgingBuckets(
              today: today,
              charges: mapCharges(customerCharges),
            ),
            supplierAging: computeAgingBuckets(
              today: today,
              charges: mapCharges(supplierCharges),
            ),
            expenseCategories: [
              for (final row in expenseRows)
                ExpenseCategorySummary(
                  categoryName: row.categoryName,
                  total: Money.fromPaise(row.totalPaise),
                  entryCount: row.entryCount,
                ),
            ],
            paymentChannels: PaymentChannelSummary(
              cashIn: Money.fromPaise(cashIn),
              upiIn: Money.fromPaise(upiIn),
              bankIn: Money.fromPaise(bankIn),
              cashOut: Money.fromPaise(cashOut),
              upiOut: Money.fromPaise(upiOut),
              bankOut: Money.fromPaise(bankOut),
            ),
          );
        }),
        logger: _logger,
        operation: 'reports.watch',
      );
}
